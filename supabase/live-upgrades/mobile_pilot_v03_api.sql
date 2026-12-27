
-- Mobile pilot API for the existing multi-item schema. All customer data remains in the original tables.
alter table public.employees add column if not exists role_name text not null default 'Tailor';
grant insert(role_name),update(role_name) on public.employees to authenticated;
alter table public.shop_members add column if not exists display_name text not null default '';
grant update(display_name) on public.shop_members to authenticated;

create table public.feedback (
 id uuid primary key default gen_random_uuid(), shop_id uuid not null references public.shops(id),
 user_id uuid not null default auth.uid() references auth.users(id),
 message text not null check(length(trim(message)) between 1 and 3000), created_at timestamptz not null default now()
);
alter table public.feedback enable row level security;
revoke all on public.feedback from public,anon,authenticated;
grant select on public.feedback to authenticated;
grant insert(shop_id,message) on public.feedback to authenticated;
create policy feedback_insert on public.feedback for insert to authenticated with check
(user_id=auth.uid() and (public.is_staff(shop_id) or exists(select 1 from public.employees e where e.shop_id=feedback.shop_id and e.user_id=auth.uid() and e.active)));
create policy feedback_read on public.feedback for select to authenticated using(user_id=auth.uid());

create function public.v03_create_shop(n text, person text, currency_code text, measurement_unit text)
returns uuid language plpgsql security invoker set search_path='' as $$
declare s uuid;
begin
 if auth.uid() is null or length(trim(coalesce(person,''))) not between 1 and 120 or currency_code !~ '^[A-Z]{3}$' or measurement_unit not in ('in','cm') then raise exception 'Invalid shop details'; end if;
 s:=public.create_shop(n);
 update public.shops set currency=currency_code,unit=measurement_unit where id=s;
 return s;
end $$;

create function private.v03_garment(s uuid,g text) returns uuid language plpgsql security invoker set search_path='' as $$
declare gid uuid;
begin
 if not public.is_staff(s) or length(trim(coalesce(g,''))) not between 1 and 120 then raise exception 'Invalid garment or access';end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(s::text,0));
 select id into gid from public.garment_types where shop_id=s and lower(names->>'en')=lower(trim(g)) and not archived limit 1;
 if gid is null then insert into public.garment_types(shop_id,names) values(s,jsonb_build_object('en',trim(g))) returning id into gid;end if;
 return gid;
end $$;

create function public.v03_save_measurement(s uuid,c uuid,g text,u text,v jsonb,n text) returns uuid
language plpgsql security invoker set search_path='' as $$
declare mid uuid;gid uuid;
begin
 if auth.uid() is null or not public.is_staff(s) or u not in ('in','cm') or jsonb_typeof(v) is distinct from 'object' or v='{}'::jsonb then raise exception 'Invalid measurement'; end if;
 if not exists(select 1 from public.customers where shop_id=s and id=c and not archived) then raise exception 'Customer unavailable';end if;
 if exists(select 1 from jsonb_each(v) x where case when jsonb_typeof(x.value)='number' then (x.value::text)::numeric<=0 else true end) then raise exception 'Measurements must be positive numbers'; end if;
 gid:=private.v03_garment(s,g);
 insert into public.measurement_records(shop_id,customer_id,garment_type_id,unit,vals,note) values(s,c,gid,u,v,n) returning id into mid;
 return mid;
end $$;

create function public.v03_measurements(s uuid,c uuid)
returns table(id uuid,garment text,unit text,"values" jsonb,notes text,created_at timestamptz)
language sql stable security invoker set search_path='' as $$
 select m.id,coalesce(g.names->>'en',g.names->>'ps',g.names->>'fa','Garment'),m.unit,m.vals,coalesce(m.note,''),m.created_at
 from public.measurement_records m join public.garment_types g on g.id=m.garment_type_id and g.shop_id=m.shop_id where m.shop_id=s and m.customer_id=c order by m.created_at desc
$$;

create function public.v03_create_order(s uuid,c uuid,g text,q integer,d date,e uuid,p numeric,a numeric,f text,n text,m uuid,request_id uuid)
returns uuid language plpgsql security invoker set search_path='' as $$
declare gid uuid; item_id uuid;
begin
 if auth.uid() is null or not public.is_owner(s) then raise exception 'Not authorized';end if;
 if q is null or q<=0 or q>1000 or p is null or a is null or p<0 or a<0 or a>p or d is null or lower(f) not in ('customer','shop') or request_id is null then raise exception 'Invalid order details';end if;
 if exists(select 1 from public.orders where id=request_id and shop_id=s) then return request_id;end if;
 if not exists(select 1 from public.customers where shop_id=s and id=c and not archived) then raise exception 'Customer unavailable';end if;
 if e is not null and not exists(select 1 from public.employees where shop_id=s and id=e and active) then raise exception 'Employee unavailable';end if;
 if m is not null then
 select r.garment_type_id into gid from public.measurement_records r join public.garment_types gt on gt.id=r.garment_type_id and gt.shop_id=r.shop_id where r.id=m and r.shop_id=s and r.customer_id=c and lower(gt.names->>'en')=lower(trim(g));
 if gid is null then raise exception 'Measurement does not match the garment or customer';end if;
 else gid:=private.v03_garment(s,g);end if;
 insert into public.orders(id,shop_id,customer_id,due_date) values(request_id,s,c,d);
 insert into public.order_items(shop_id,order_id,garment_type_id,quantity,measurement_id,instructions,fabric_from) values(s,request_id,gid,q,m,n,lower(f)) returning id into item_id;
 insert into public.jobs(shop_id,order_item_id,employee_id,state,due_date) values(s,item_id,e,case when e is null then 'new'::public.job_state else 'assigned'::public.job_state end,d);
 insert into public.order_prices(shop_id,order_id,total) values(s,request_id,p);
 if a>0 then insert into public.payments(shop_id,order_id,amount,method) values(s,request_id,a,'cash');end if;
 return request_id;
end $$;

create function private.v03_label(st public.job_state,stage public.job_stage)
returns text language sql immutable security invoker set search_path='' as $$
 select case st when 'new' then 'New' when 'assigned' then 'Assigned' when 'submitted' then 'Quality check' when 'approved' then 'Quality check' when 'returned' then 'Finishing' when 'on_hold' then 'On hold' when 'cancelled' then 'Cancelled' when 'in_progress' then case stage when 'stitching' then 'Stitching' when 'finishing' then 'Finishing' else 'Cutting' end else 'New' end
$$;

create function public.v03_orders(s uuid)
returns table(id uuid,number integer,customer_id uuid,garment text,quantity integer,due_date date,employee_id uuid,price numeric,notes text,snapshot jsonb,status text,contacted_at timestamptz,created_at timestamptz,simple boolean)
language sql stable security invoker set search_path='' as $$
 select o.id,o.number,o.customer_id,case when items.n=1 then coalesce(g.names->>'en','Garment') else items.n||' garment types' end,
 coalesce(items.qty,0)::integer,o.due_date,j.employee_id,coalesce(b.due,0),coalesce(i.instructions,''),i.snapshot,
 case o.status when 'ready' then 'Ready' when 'delivered' then 'Delivered' when 'cancelled' then 'Cancelled' when 'on_hold' then 'On hold' else private.v03_label(j.state,j.stage) end,
 o.customer_contacted_at,o.created_at,(items.n=1 and jobs.n=1)
 from public.orders o
 left join lateral(select count(*) n,sum(quantity) qty from public.order_items x where x.order_id=o.id and x.shop_id=o.shop_id and not x.cancelled) items on true
 left join lateral(select * from public.order_items x where x.order_id=o.id and x.shop_id=o.shop_id and not x.cancelled order by x.id limit 1) i on true
 left join public.garment_types g on g.id=i.garment_type_id and g.shop_id=o.shop_id
 left join lateral(select count(*) n from public.jobs x where x.order_item_id=i.id and x.shop_id=o.shop_id and x.state<>'cancelled') jobs on true
 left join lateral(select * from public.jobs x where x.order_item_id=i.id and x.shop_id=o.shop_id and x.state<>'cancelled' order by x.id limit 1) j on true
 left join public.order_balances b on b.order_id=o.id and b.shop_id=o.shop_id
 where o.shop_id=s order by o.created_at
$$;

create function private.v03_worker_jobs(s uuid)
returns table(id uuid,number integer,garment text,quantity integer,due_date date,notes text,snapshot jsonb,status text,simple boolean)
language sql stable security definer set search_path='' as $$
 select j.id,o.number,coalesce(g.names->>'en','Garment'),i.quantity,coalesce(j.due_date,o.due_date),coalesce(i.instructions,''),i.snapshot,
 case when o.status='delivered' then 'Delivered' when o.status='ready' or j.state='approved' then 'Ready' when o.status='on_hold' then 'On hold' else private.v03_label(j.state,j.stage) end,
 (j.stage in ('whole','cutting','stitching','finishing') and not exists(select 1 from public.jobs other where other.order_item_id=i.id and other.shop_id=s and other.id<>j.id and other.state<>'cancelled'))
 from public.jobs j join public.employees e on e.id=j.employee_id and e.shop_id=j.shop_id
 join public.order_items i on i.id=j.order_item_id and i.shop_id=j.shop_id
 join public.orders o on o.id=i.order_id and o.shop_id=j.shop_id
 join public.garment_types g on g.id=i.garment_type_id and g.shop_id=j.shop_id
 where auth.uid() is not null and e.user_id=auth.uid() and e.active and j.shop_id=s and not i.cancelled and o.status<>'cancelled' and j.state<>'cancelled' order by o.due_date
$$;
create function public.v03_worker_jobs(s uuid)
returns table(id uuid,number integer,garment text,quantity integer,due_date date,notes text,snapshot jsonb,status text,simple boolean)
language sql stable security invoker set search_path='' as $$ select * from private.v03_worker_jobs(s) $$;

create function public.v03_assign(s uuid,o uuid,e uuid) returns void language plpgsql security invoker set search_path='' as $$
declare jid uuid;
begin
 if not public.is_staff(s) or not exists(select 1 from public.employees where shop_id=s and id=e and active) then raise exception 'Employee unavailable or access denied';end if;
 perform 1 from public.orders where shop_id=s and id=o and status='open' for update;
 if not found then raise exception 'Order unavailable';end if;
 select j.id into jid from public.jobs j join public.order_items i on i.id=j.order_item_id and i.shop_id=j.shop_id where i.order_id=o and j.shop_id=s and not i.cancelled and j.state<>'cancelled' and (select count(*) from public.order_items where order_id=o and not cancelled)=1 and (select count(*) from public.jobs where order_item_id=i.id and state<>'cancelled')=1;
 if jid is null then raise exception 'Multi-job order requires a later client';end if;
 update public.jobs set employee_id=e,state=case when state='new' then 'assigned'::public.job_state else state end where id=jid and shop_id=s and state not in ('approved','cancelled','submitted');
 if not found then raise exception 'Job unavailable';end if;
end $$;

create function private.v03_advance(s uuid,o uuid,n text) returns void language plpgsql security definer set search_path='' as $$
declare j public.jobs%rowtype; ord public.orders%rowtype; oid uuid; staff boolean; old_label text;
begin
 if auth.uid() is null then raise exception 'Authentication required';end if;
 staff:=public.is_staff(s);
 if staff then oid:=o;
 else select i.order_id into oid from public.jobs x join public.order_items i on i.id=x.order_item_id and i.shop_id=x.shop_id join public.employees e on e.id=x.employee_id and e.shop_id=x.shop_id where x.id=o and x.shop_id=s and e.user_id=auth.uid() and e.active and not i.cancelled;
 end if;
 select * into ord from public.orders where id=oid and shop_id=s for update;
 if not found then raise exception 'Order unavailable';end if;
 if n='Delivered' and staff and ord.status='ready' then
 update public.orders set status='delivered',delivered_at=now() where id=oid and shop_id=s;return;
 end if;
 if ord.status<>'open' then raise exception 'Order not open';end if;
 select x.* into j from public.jobs x join public.order_items i on i.id=x.order_item_id and i.shop_id=x.shop_id where i.order_id=oid and x.shop_id=s and not i.cancelled and x.state<>'cancelled' and (staff or x.id=o) and (select count(*) from public.order_items where order_id=oid and not cancelled)=1 and (select count(*) from public.jobs where order_item_id=i.id and state<>'cancelled')=1 for update of x;
 if not found then raise exception 'Multi-job order requires a later client';end if;
 if not staff and not exists(select 1 from public.employees where id=j.employee_id and shop_id=s and user_id=auth.uid() and active) then raise exception 'Not authorized';end if;
 old_label:=private.v03_label(j.state,j.stage);
 if n='Cutting' and old_label='Assigned' then update public.jobs set stage='cutting',state='in_progress' where id=j.id;
 elsif n='Stitching' and old_label='Cutting' then update public.jobs set stage='stitching' where id=j.id;
 elsif n='Finishing' and old_label='Stitching' then update public.jobs set stage='finishing' where id=j.id;
 elsif n='Quality check' and old_label='Finishing' then update public.jobs set state='submitted' where id=j.id;
 elsif n='Finishing' and old_label='Quality check' and staff and j.state='submitted' then update public.jobs set state='in_progress',stage='finishing' where id=j.id;
 elsif n='Ready' and old_label='Quality check' and staff and j.state in ('submitted','approved') then
 update public.jobs set state='approved' where id=j.id;update public.orders set status='ready' where id=oid;
 else raise exception 'Invalid or unauthorized transition';end if;
end $$;
create function public.v03_advance(s uuid,o uuid,n text) returns void language sql security invoker set search_path='' as $$select private.v03_advance(s,o,n)$$;

create function public.v03_payment(s uuid,o uuid,a numeric,m text,request_id uuid) returns void language plpgsql security invoker set search_path='' as $$
begin
 if not public.is_owner(s) or a is null or a<=0 or lower(m) not in ('cash','transfer','other') then raise exception 'Invalid payment or access';end if;
 if exists(select 1 from public.payments where shop_id=s and order_id=o and id=request_id) then return;end if;
 insert into public.payments(id,shop_id,order_id,amount,method) values(request_id,s,o,a,lower(m));
end $$;
create function private.v03_payment_guard() returns trigger language plpgsql security invoker set search_path='' as $$
declare due numeric;received numeric;
begin
 if new.amount<=0 then raise exception 'Payment must be positive';end if;
 select total-discount into due from public.order_prices where shop_id=new.shop_id and order_id=new.order_id for update;
 if not found or not exists(select 1 from public.orders where shop_id=new.shop_id and id=new.order_id and status<>'cancelled') then raise exception 'Order price unavailable';end if;
 select coalesce(sum(amount),0) into received from public.payments where shop_id=new.shop_id and order_id=new.order_id;
 if new.amount>due-received then raise exception 'Payment exceeds balance';end if;
 return new;
end $$;
create trigger v03_payment_guard before insert on public.payments for each row execute function private.v03_payment_guard();
create function public.v03_contact(s uuid,o uuid) returns void language plpgsql security invoker set search_path='' as $$
begin
 if not public.is_staff(s) then raise exception 'Not authorized';end if;
 update public.orders set customer_contacted_at=now() where shop_id=s and id=o and status='ready' and customer_contacted_at is null;
 if not found then raise exception 'Order is not ready or contact was already recorded';end if;
end $$;
do $$declare f record;begin
 for f in select p.oid::regprocedure sig from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname in ('public','private') and p.proname like 'v03_%' loop
 execute format('revoke all on function %s from public,anon',f.sig);
 execute format('grant execute on function %s to authenticated',f.sig);
 end loop;
end$$;
