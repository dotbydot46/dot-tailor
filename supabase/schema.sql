-- Legacy standalone schema for test/sql/workflow.sql only.
-- This is not the mobile v03 bootstrap. Never apply it over the pilot.
-- See docs/database-pilot.md for the active workflow.
begin;
create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated;
create table public.shops (
 id uuid primary key default gen_random_uuid(), name text not null check (length(trim(name)) between 1 and 120),
 currency text not null default 'AFN' check(currency ~ '^[A-Z]{3}$'), unit text not null default 'in' check(unit in ('in','cm')),
 created_at timestamptz not null default now()
);
create table public.memberships (
 shop_id uuid not null references public.shops(id), user_id uuid not null references auth.users(id) on delete cascade,
 role text not null check(role in ('owner','manager','employee')), name text not null check(length(trim(name))>0),
 primary key(shop_id,user_id)
);
create table public.employees (
 id uuid primary key default gen_random_uuid(), shop_id uuid not null references public.shops(id), name text not null check(length(trim(name))>0),
 phone text not null default '', role_name text not null default 'Tailor', active boolean not null default true,
 pay_method text not null default 'piece' check(pay_method in ('piece','salary')), rate numeric(12,2) not null default 0 check(rate>=0),
 user_id uuid, unique(shop_id,id), unique(shop_id,user_id), foreign key(shop_id,user_id) references public.memberships(shop_id,user_id)
);
create table private.invitations (
 token uuid primary key default gen_random_uuid(), shop_id uuid not null, employee_id uuid not null,
 expires_at timestamptz not null default now()+interval '24 hours', used_at timestamptz,
 foreign key(shop_id,employee_id) references public.employees(shop_id,id)
);
create table public.customers (
 id uuid primary key default gen_random_uuid(), shop_id uuid not null references public.shops(id), name text not null check(length(trim(name))>0),
 phone text not null default '', notes text not null default '', archived boolean not null default false,
 created_at timestamptz not null default now(), unique(shop_id,id)
);
create table public.measurements (
 id uuid primary key default gen_random_uuid(), shop_id uuid not null, customer_id uuid not null, garment text not null check(length(trim(garment))>0),
 unit text not null check(unit in ('in','cm')), "values" jsonb not null check(jsonb_typeof("values")='object' and "values" <> '{}'::jsonb), notes text not null default '',
 recorded_by uuid not null default auth.uid() references auth.users(id), created_at timestamptz not null default now(),
 unique(shop_id,id), foreign key(shop_id,customer_id) references public.customers(shop_id,id)
);
create table public.orders (
 id uuid primary key default gen_random_uuid(), number bigint generated always as identity unique,
 shop_id uuid not null, customer_id uuid not null, garment text not null check(length(trim(garment))>0), quantity integer not null check(quantity>0),
 due_date date not null, employee_id uuid, price numeric(12,2) not null check(price>=0), fabric text not null check(fabric in ('Customer','Shop')),
 notes text not null default '', snapshot jsonb, status text not null default 'New' check(status in ('New','Assigned','Cutting','Stitching','Trouser stitching','Finishing','Quality check','Ready','Delivered','Cancelled')),
 contacted_at timestamptz, created_at timestamptz not null default now(),
 unique(shop_id,id), foreign key(shop_id,customer_id) references public.customers(shop_id,id), foreign key(shop_id,employee_id) references public.employees(shop_id,id)
);
create table public.payments (
 id uuid primary key default gen_random_uuid(), shop_id uuid not null, order_id uuid not null, amount numeric(12,2) not null check(amount>0),
 method text not null check(method in ('Cash','Transfer','Other')), created_at timestamptz not null default now(),
 foreign key(shop_id,order_id) references public.orders(shop_id,id)
);
create table public.order_events (
 id bigint generated always as identity primary key, shop_id uuid not null, order_id uuid not null, actor uuid not null default auth.uid() references auth.users(id),
 event text not null, created_at timestamptz not null default now(), foreign key(shop_id,order_id) references public.orders(shop_id,id)
);
create table public.feedback (
 id uuid primary key default gen_random_uuid(), shop_id uuid not null references public.shops(id), user_id uuid not null default auth.uid() references auth.users(id),
 message text not null check(length(trim(message)) between 1 and 3000), created_at timestamptz not null default now()
);
create index on public.memberships(user_id);
create index on public.employees(shop_id);
create index on public.customers(shop_id,name);
create index on public.measurements(shop_id,customer_id,created_at desc);
create index on public.orders(shop_id,status,due_date);
create index on public.orders(shop_id,employee_id);
create index on public.payments(shop_id,order_id);
create index on public.order_events(shop_id,order_id);
create function private.member_role(s uuid) returns text language sql stable security definer set search_path='' as $$
 select role from public.memberships where shop_id=s and user_id=(select auth.uid())
$$;
revoke all on function private.member_role(uuid) from public;
grant execute on function private.member_role(uuid) to authenticated;
do $$declare t text; begin foreach t in array array['shops','memberships','employees','customers','measurements','orders','payments','order_events','feedback'] loop
 execute format('alter table public.%I enable row level security',t);
 execute format('revoke all on public.%I from anon, authenticated',t);
 end loop; end$$;
alter table private.invitations enable row level security;
grant select on public.shops,public.memberships,public.employees,public.customers,public.measurements,public.orders,public.payments,public.order_events,public.feedback to authenticated;
grant insert (shop_id,name,phone,role_name,pay_method,rate) on public.employees to authenticated;
grant update(name,phone,role_name,pay_method,rate,active) on public.employees to authenticated;
grant insert(shop_id,name,phone,notes) on public.customers to authenticated;
grant update(name,phone,notes,archived) on public.customers to authenticated;
grant insert(shop_id,customer_id,garment,unit,"values",notes) on public.measurements to authenticated;
grant insert(shop_id,message) on public.feedback to authenticated;
create policy shop_read on public.shops for select to authenticated using(private.member_role(id) is not null);
create policy member_read on public.memberships for select to authenticated using(user_id=(select auth.uid()) or private.member_role(shop_id)='owner');
create policy employees_read on public.employees for select to authenticated using(private.member_role(shop_id) in ('owner','manager') or user_id=(select auth.uid()));
create policy employees_insert on public.employees for insert to authenticated with check(private.member_role(shop_id)='owner');
create policy employees_update on public.employees for update to authenticated using(private.member_role(shop_id)='owner') with check(private.member_role(shop_id)='owner');
create policy customers_read on public.customers for select to authenticated using(private.member_role(shop_id) in ('owner','manager'));
create policy customers_insert on public.customers for insert to authenticated with check(private.member_role(shop_id) in ('owner','manager'));
create policy customers_update on public.customers for update to authenticated using(private.member_role(shop_id) in ('owner','manager')) with check(private.member_role(shop_id) in ('owner','manager'));
create policy measurements_read on public.measurements for select to authenticated using(private.member_role(shop_id) in ('owner','manager'));
create policy measurements_insert on public.measurements for insert to authenticated with check(private.member_role(shop_id) in ('owner','manager') and recorded_by=(select auth.uid()));
create policy orders_read on public.orders for select to authenticated using(private.member_role(shop_id)='owner');
create policy payments_read on public.payments for select to authenticated using(private.member_role(shop_id)='owner');
create policy events_read on public.order_events for select to authenticated using(private.member_role(shop_id) in ('owner','manager'));
create policy feedback_read on public.feedback for select to authenticated using(user_id=(select auth.uid()) and private.member_role(shop_id) is not null);
create policy feedback_insert on public.feedback for insert to authenticated with check(user_id=(select auth.uid()) and private.member_role(shop_id) is not null);
create function private.create_shop(n text, person text, currency_code text, measurement_unit text) returns uuid language plpgsql security definer set search_path='' as $$declare s uuid; begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 insert into public.shops(name,currency,unit) values(trim(n),currency_code,measurement_unit) returning id into s;
 insert into public.memberships(shop_id,user_id,role,name) values(s,auth.uid(),'owner',trim(person)); return s;
end$$;
create function private.invite_employee(s uuid,e uuid) returns uuid language plpgsql security definer set search_path='' as $$declare t uuid;begin
 if auth.uid() is null or private.member_role(s) is distinct from 'owner' then raise exception 'Not authorized'; end if;
 perform 1 from public.employees where shop_id=s and id=e and user_id is null and active for update;
 if not found then raise exception 'Employee unavailable'; end if;
 update private.invitations set expires_at=now() where shop_id=s and employee_id=e and used_at is null;
 insert into private.invitations(shop_id,employee_id) values(s,e) returning token into t; return t;
end$$;
create function private.join_shop(t uuid) returns uuid language plpgsql security definer set search_path='' as $$declare i private.invitations%rowtype; e public.employees%rowtype; begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 select * into i from private.invitations where token=t and used_at is null and expires_at>now() for update;
 if not found then raise exception 'Invitation invalid or expired'; end if;
 select * into e from public.employees where id=i.employee_id and shop_id=i.shop_id and user_id is null and active for update;
 if not found then raise exception 'Employee unavailable'; end if;
 insert into public.memberships(shop_id,user_id,role,name) values(i.shop_id,auth.uid(),'employee',e.name);
 update public.employees set user_id=auth.uid() where id=e.id;
 update private.invitations set used_at=now() where token=t; return i.shop_id;
end$$;
create function private.create_order(s uuid,c uuid,g text,q integer,d date,e uuid,p numeric,a numeric,f text,n text,m uuid,request_id uuid) returns uuid language plpgsql security definer set search_path='' as $$declare snap jsonb; oid uuid; begin
 if auth.uid() is null or coalesce(private.member_role(s),'') <> 'owner' then raise exception 'Not authorized'; end if;
 if a<0 or a>p then raise exception 'Invalid advance'; end if;
 if exists(select 1 from public.orders where id=request_id and shop_id=s) then return request_id; end if;
 if not exists(select 1 from public.customers where id=c and shop_id=s and not archived) then raise exception 'Customer unavailable'; end if;
 if e is not null and not exists(select 1 from public.employees where id=e and shop_id=s and active) then raise exception 'Employee unavailable'; end if;
 if m is not null then select jsonb_build_object('id',id,'unit',unit,'garment',garment,'values',"values",'notes',notes,'created_at',created_at) into snap from public.measurements where id=m and customer_id=c and shop_id=s;
 if not found then raise exception 'Measurement unavailable'; end if; end if;
 insert into public.orders(id,shop_id,customer_id,garment,quantity,due_date,employee_id,price,fabric,notes,snapshot,status) values(request_id,s,c,trim(g),q,d,e,p,f,n,snap,case when e is null then 'New' else 'Assigned' end) returning id into oid;
 insert into public.order_events(shop_id,order_id,event) values(s,oid,'Order created');
 if a>0 then insert into public.payments(shop_id,order_id,amount,method) values(s,oid,a,'Cash'); end if;
 return oid;
end$$;
create function private.assign_order(s uuid,o uuid,e uuid) returns void language plpgsql security definer set search_path='' as $$begin
 if auth.uid() is null or coalesce(private.member_role(s),'') not in ('owner','manager') then raise exception 'Not authorized'; end if;
 if not exists(select 1 from public.employees where id=e and shop_id=s and active) then raise exception 'Employee unavailable'; end if;
 update public.orders set employee_id=e,status=case when status='New' then 'Assigned' else status end where id=o and shop_id=s and status not in ('Ready','Delivered','Cancelled');
 if not found then raise exception 'Order unavailable'; end if;
 insert into public.order_events(shop_id,order_id,event) values(s,o,'Job assigned');
end$$;
create function private.change_status(s uuid,o uuid,n text) returns void language plpgsql security definer set search_path='' as $$declare r public.orders%rowtype; role_name text; expected text;begin
 if auth.uid() is null then raise exception 'Authentication required';end if;
 role_name:=private.member_role(s); if role_name is null then raise exception 'Not authorized';end if;
 select * into r from public.orders where id=o and shop_id=s for update; if not found then raise exception 'Order unavailable';end if;
 if role_name='employee' and (not exists(select 1 from public.employees where id=r.employee_id and shop_id=s and user_id=auth.uid() and active) or n not in ('Cutting','Stitching','Trouser stitching','Finishing','Quality check')) then raise exception 'Not authorized'; end if;
 expected:=case r.status when 'Assigned' then 'Cutting' when 'Cutting' then 'Stitching' when 'Stitching' then 'Trouser stitching' when 'Trouser stitching' then 'Finishing' when 'Finishing' then 'Quality check' when 'Quality check' then 'Ready' when 'Ready' then 'Delivered' else null end;
 if n is null or (n is distinct from expected and not (r.status='Quality check' and n='Finishing' and role_name in ('owner','manager')) and not (n='Cancelled' and r.status not in ('Delivered','Cancelled') and role_name='owner' and not exists(select 1 from public.payments where order_id=o))) then raise exception 'Invalid status transition'; end if;
 update public.orders set status=n where id=o;insert into public.order_events(shop_id,order_id,event) values(s,o,n);
end$$;
create function private.record_payment(s uuid,o uuid,a numeric,m text,request_id uuid) returns void language plpgsql security definer set search_path='' as $$declare r public.orders%rowtype; received numeric;begin
 if auth.uid() is null or private.member_role(s) is distinct from 'owner' then raise exception 'Not authorized';end if;
 select * into r from public.orders where id=o and shop_id=s for update; if not found or r.status='Cancelled' then raise exception 'Order unavailable';end if;
 if exists(select 1 from public.payments where id=request_id and shop_id=s and order_id=o) then return;end if;
 select coalesce(sum(amount),0) into received from public.payments where order_id=o;
 if a<=0 or a>r.price-received then raise exception 'Invalid payment amount';end if;
 insert into public.payments(id,shop_id,order_id,amount,method) values(request_id,s,o,a,m);
 insert into public.order_events(shop_id,order_id,event) values(s,o,'Payment recorded');
end$$;
create function private.record_contact(s uuid,o uuid) returns void language plpgsql security definer set search_path='' as $$begin
 if auth.uid() is null or coalesce(private.member_role(s),'') not in ('owner','manager') then raise exception 'Not authorized';end if;
 update public.orders set contacted_at=now() where id=o and shop_id=s and status='Ready' and contacted_at is null;
 if found then insert into public.order_events(shop_id,order_id,event) values(s,o,'Customer contact recorded manually');end if;
end$$;
create function private.my_jobs(s uuid) returns table(id uuid,number bigint,garment text,quantity integer,due_date date,notes text,snapshot jsonb,status text) language sql stable security definer set search_path='' as $$
 select o.id,o.number,o.garment,o.quantity,o.due_date,o.notes,o.snapshot,o.status from public.orders o join public.employees e on e.id=o.employee_id and e.shop_id=o.shop_id
 where o.shop_id=s and auth.uid() is not null and private.member_role(s)='employee' and e.user_id=auth.uid() and e.active order by o.due_date
$$;
create function public.create_shop(n text,person text,currency_code text,measurement_unit text) returns uuid language sql security invoker set search_path='' as $$select private.create_shop(n,person,currency_code,measurement_unit)$$;
create function public.invite_employee(s uuid,e uuid) returns uuid language sql security invoker set search_path='' as $$select private.invite_employee(s,e)$$;
create function public.join_shop(t uuid) returns uuid language sql security invoker set search_path='' as $$select private.join_shop(t)$$;
create function public.create_order(s uuid,c uuid,g text,q integer,d date,e uuid,p numeric,a numeric,f text,n text,m uuid,request_id uuid) returns uuid language sql security invoker set search_path='' as $$select private.create_order(s,c,g,q,d,e,p,a,f,n,m,request_id)$$;
create function public.assign_order(s uuid,o uuid,e uuid) returns void language sql security invoker set search_path='' as $$select private.assign_order(s,o,e)$$;
create function public.change_status(s uuid,o uuid,n text) returns void language sql security invoker set search_path='' as $$select private.change_status(s,o,n)$$;
create function public.record_payment(s uuid,o uuid,a numeric,m text,request_id uuid) returns void language sql security invoker set search_path='' as $$select private.record_payment(s,o,a,m,request_id)$$;
create function public.record_contact(s uuid,o uuid) returns void language sql security invoker set search_path='' as $$select private.record_contact(s,o)$$;
create function public.my_jobs(s uuid) returns table(id uuid,number bigint,garment text,quantity integer,due_date date,notes text,snapshot jsonb,status text) language sql security invoker set search_path='' as $$select * from private.my_jobs(s)$$;
do $$declare f record; begin for f in select p.oid::regprocedure as sig from pg_proc p join pg_namespace n on p.pronamespace=n.oid where n.nspname in ('private','public') and p.proname in ('create_shop','invite_employee','join_shop','create_order','assign_order','change_status','record_payment','record_contact','my_jobs') loop
 execute format('revoke all on function %s from public, anon',f.sig);
 execute format('grant execute on function %s to authenticated',f.sig);
end loop;end$$;
commit;
