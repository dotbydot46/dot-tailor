-- An operation and its acknowledgement commit together. RLS still governs shop data.
create table public.offline_receipts(
 shop_id uuid not null references public.shops(id) on delete cascade,
 actor uuid not null default auth.uid(),
 token uuid not null,
 primary key(shop_id,actor,token)
);
alter table public.offline_receipts enable row level security;
revoke all on public.offline_receipts from public,anon,authenticated;
grant select,insert on public.offline_receipts to authenticated;
create policy offline_owner on public.offline_receipts to authenticated
 using(actor=auth.uid() and public.is_owner(shop_id)) with check(actor=auth.uid() and public.is_owner(shop_id));

-- Only the server can set an explicit employee ID. Never accept a user_id from the cache.
create function private.offline_worker(s uuid,k uuid,n text,p text,r text)
returns void language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null or public.is_owner(s) is not true then raise insufficient_privilege; end if;
 insert into public.employees(shop_id,id,name,phone,role_name) values(s,k,n,p,r);
end $$;
revoke all on function private.offline_worker(uuid,uuid,text,text,text) from public,anon;
grant execute on function private.offline_worker(uuid,uuid,text,text,text) to authenticated;

create function public.owner_exchange(s uuid,actor_id uuid,edits jsonb)
returns jsonb language plpgsql security invoker set search_path='' as $$
declare
 op jsonb; v jsonb; oldrow jsonb; k uuid; kind text; j public.jobs%rowtype; gid uuid; result jsonb;
begin
 if auth.uid() is null or actor_id is distinct from auth.uid() or public.is_owner(s) is not true then raise insufficient_privilege; end if;
 if jsonb_typeof(edits) is distinct from 'array' then raise exception 'Invalid queue'; end if;
 for op in select value from jsonb_array_elements(edits) loop
   insert into public.offline_receipts(shop_id,actor,token) values(s,actor_id,(op->>'id')::uuid) on conflict do nothing;
   if not found then continue; end if;
   v:=op->'data'; oldrow:=nullif(op->'before','null'::jsonb); kind:=op->>'kind'; k:=(op->>'target')::uuid;
   if kind='customers' then
     if oldrow is null then
       insert into public.customers(shop_id,id,full_name,phone,notes) values(s,k,v->>'full_name',v->>'phone',v->>'notes');
     else
       update public.customers c set full_name=v->>'full_name',phone=v->>'phone',notes=v->>'notes'
       where c.shop_id=s and c.id=k and not c.archived and c.full_name=oldrow->>'full_name' and c.phone is not distinct from oldrow->>'phone' and c.notes is not distinct from oldrow->>'notes';
       if not found then raise exception 'Offline conflict: customer'; end if;
     end if;
   elsif kind='employees' then
     if oldrow is null then
       perform private.offline_worker(s,k,v->>'name',v->>'phone',v->>'role_name');
     else
       update public.employees e set name=v->>'name',phone=v->>'phone',role_name=v->>'role_name'
       where e.shop_id=s and e.id=k and e.active and e.name=oldrow->>'name' and e.phone is not distinct from oldrow->>'phone' and e.role_name is not distinct from oldrow->>'role_name';
       if not found then raise exception 'Offline conflict: employee'; end if;
     end if;
   elsif kind='shop' then
     update public.shops h set name=v->>'name',unit=v->>'unit' where h.id=s and h.name=oldrow->>'name' and h.unit=oldrow->>'unit';
     if not found then raise exception 'Offline conflict: settings'; end if;
   elsif kind='measurements' then
     if v->>'unit' not in ('in','cm') or jsonb_typeof(v->'values') is distinct from 'object' or v->'values'='{}'::jsonb
        or exists(select 1 from jsonb_each(v->'values') x where case when jsonb_typeof(x.value)='number' then (x.value::text)::numeric<=0 else true end)
        or not exists(select 1 from public.customers where shop_id=s and id=(v->>'customer_id')::uuid and not archived)
        then raise exception 'Invalid measurement'; end if;
     gid:=private.v03_garment(s,v->>'garment');
     insert into public.measurement_records(id,shop_id,customer_id,garment_type_id,unit,vals,note,created_at)
       values(k,s,(v->>'customer_id')::uuid,gid,v->>'unit',v->'values',v->>'notes',(v->>'created_at')::timestamptz);
   elsif kind='order' then
     if exists(select 1 from public.orders where shop_id=s and id=k) then raise exception 'Offline conflict: order'; end if;
     perform public.v03_create_order(s,(v->>'customer')::uuid,v->>'g',(v->>'q')::int,(v->>'d')::date,(v->>'e')::uuid,(v->>'p')::numeric,(v->>'a')::numeric,v->>'f',v->>'n',(v->>'m')::uuid,k);
   elsif kind='pay' then
     perform 1 from public.orders where id=k and shop_id=s for update;
     if not found or (select balance from public.order_balances where shop_id=s and order_id=k) is distinct from (v->>'balance')::numeric then raise exception 'Offline conflict: payment'; end if;
     perform public.v03_payment(s,k,(v->>'amount')::numeric,v->>'method',(v->>'request')::uuid);
   elsif kind in ('cut','assign','complete') then
     perform 1 from public.orders where id=k and shop_id=s and status='open' for update;
     if not found then raise exception 'Offline conflict: status'; end if;
     select x.* into strict j from public.jobs x join public.order_items i on i.id=x.order_item_id and x.shop_id=i.shop_id
       where i.order_id=k and x.shop_id=s and not i.cancelled and x.state<>'cancelled' for update of x;
     if j.state::text is distinct from oldrow->>'state' or j.stage::text is distinct from oldrow->>'stage'
        or j.employee_id is distinct from (oldrow->>'employee_id')::uuid or j.due_date is distinct from (oldrow->>'due_date')::date then raise exception 'Offline conflict: job'; end if;
     if kind='complete' then perform public.simple_complete(s,k);
     elsif kind='cut' and j.state='new' then update public.jobs set stage='stitching' where shop_id=s and id=j.id;
     elsif kind='assign' and exists(select 1 from public.employees where shop_id=s and id=(v->>'employee_id')::uuid and active) then
       update public.jobs set employee_id=(v->>'employee_id')::uuid,due_date=(v->>'due_date')::date,
          state=case when j.state='new' then 'assigned'::public.job_state else j.state end,
          stage=case when j.state='new' then 'stitching'::public.job_stage else j.stage end where id=j.id and shop_id=s;
     else raise exception 'Offline conflict: assignment';end if;
   elsif kind='contact' then perform public.v03_contact(s,k);
   elsif kind='deliver' then perform public.v03_advance(s,k,'Delivered');
   else raise exception 'Invalid operation';end if;
 end loop;

 select jsonb_build_object(
 'shop',jsonb_build_array(jsonb_build_object('id','local','cloud',s,'account',actor_id,'operator',coalesce(m.display_name,''),'name',h.name,'currency',h.currency,'unit',h.unit)),
 'customers',coalesce((select jsonb_agg(c order by c.created_at desc) from public.customers c where c.shop_id=s),'[]'),
 'employees',coalesce((select jsonb_agg(e order by e.name,e.id) from public.employees e where e.shop_id=s),'[]'),
 'measurements',coalesce((select jsonb_agg(jsonb_build_object('id',r.id,'customer_id',r.customer_id,'garment',coalesce(g.names->>'en',g.names->>'ps',g.names->>'fa','Garment'),'unit',r.unit,'values',r.vals,'notes',coalesce(r.note,''),'created_at',r.created_at) order by r.created_at desc,r.id) from public.measurement_records r join public.garment_types g on g.id=r.garment_type_id and g.shop_id=s where r.shop_id=s),'[]'),
 'payments',coalesce((select jsonb_agg(p order by p.paid_at desc,p.id) from public.payments p where p.shop_id=s),'[]'),
 'orders',coalesce((select jsonb_agg(o order by o.created_at desc,o.id) from public.v03_orders(s) o),'[]'),
 'items',coalesce((select jsonb_agg(jsonb_build_object('order_id',i.order_id,'jobs',coalesce((select jsonb_agg(to_jsonb(x)||jsonb_build_object('job_history',coalesce((select jsonb_agg(jsonb_build_object('state',z.state,'employee_id',z.employee_id,'changed_at',z.changed_at) order by z.changed_at) from public.job_history z where z.shop_id=s and z.job_id=x.id and z.state='approved'),'[]')) order by x.id) from public.jobs x where x.shop_id=s and x.order_item_id=i.id and x.state<>'cancelled'),'[]')) order by i.id) from public.order_items i where i.shop_id=s and not i.cancelled),'[]')
 ) into strict result from public.shops h join public.shop_members m on m.shop_id=h.id where h.id=s and m.user_id=actor_id and m.active and m.role='owner';
 return result;
end $$;
revoke all on function public.owner_exchange(uuid,uuid,jsonb) from public,anon;
grant execute on function public.owner_exchange(uuid,uuid,jsonb) to authenticated;
