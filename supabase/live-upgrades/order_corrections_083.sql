-- Live pilot schema only. Never mutate a frozen measurement snapshot.
create table private.order_changes (
 seq bigint generated always as identity primary key,
 shop_id uuid not null, order_id uuid not null,
 actor uuid not null default auth.uid(), changed_at timestamptz not null default now(),
 kind text not null, reason text, prior jsonb not null, revised jsonb not null,
 foreign key(shop_id,order_id) references public.orders(shop_id,id)
);
create index order_changes_lookup on private.order_changes(shop_id,order_id,seq desc);
alter table private.order_changes enable row level security;
revoke all on private.order_changes from public, anon, authenticated;

create function public.order_history_083(s uuid, target uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null or not coalesce(public.is_owner(s),false) then raise insufficient_privilege; end if;
 return coalesce((select jsonb_agg(jsonb_build_object('at',changed_at,'kind',kind,'reason',reason,
  'before',prior,'after',revised) order by seq desc)
  from private.order_changes where shop_id=s and order_id=target),'[]'::jsonb);
end $$;

create function public.correct_order_083(s uuid,target uuid,expected jsonb,patch jsonb)
returns void language plpgsql security definer set search_path='' as $$
declare
 ord public.orders%rowtype; item public.order_items%rowtype; job public.jobs%rowtype;
 current_row jsonb; revised jsonb; paid numeric; mid uuid; iid uuid;
 kind text:=patch->>'kind'; reason text:=btrim(patch->>'reason');
 fit jsonb:=patch->'fit'; qty int; price numeric; due date;
begin
 if auth.uid() is null or not coalesce(public.is_owner(s),false) then raise insufficient_privilege; end if;
 select * into strict ord from public.orders where shop_id=s and id=target for update;
 if ord.status<>'open' then raise exception 'Order changed'; end if;
 select * into strict item from public.order_items where shop_id=s and order_id=target and not cancelled for update;
 select * into strict job from public.jobs where shop_id=s and order_item_id=item.id and state<>'cancelled' for update;
 perform 1 from public.order_prices where shop_id=s and order_id=target for update;
 select b.paid into strict paid from public.order_balances b where b.shop_id=s and b.order_id=target;
 select to_jsonb(x)||jsonb_build_object('worker_due',job.due_date,'paid',paid)
 into strict current_row from public.v03_orders(s) x where x.id=target;
 if (current_row - array['id','number','customer_id','simple','created_at','contacted_at']) is distinct from expected
   or current_row->>'status' in ('Ready','Delivered','Cancelled') then raise exception 'Order changed'; end if;
 if kind='cancel' then
   if coalesce(length(reason),0) not between 1 and 500 then raise exception 'Reason required'; end if;
   update public.orders set status='cancelled' where shop_id=s and id=target;
   update public.jobs set state='cancelled' where shop_id=s and id=job.id;
 elsif kind='reassign' then
   if job.employee_id is null or not exists(select 1 from public.employees where shop_id=s and id=(patch->>'employee_id')::uuid and active)
      or patch->>'worker_due' is null then raise exception 'Invalid assignment'; end if;
   update public.jobs set employee_id=(patch->>'employee_id')::uuid,due_date=(patch->>'worker_due')::date where shop_id=s and id=job.id;
 elsif kind='edit' then
   qty:=(patch->>'quantity')::int; price:=(patch->>'price')::numeric; due:=(patch->>'due_date')::date;
   if qty is null or qty not between 1 and 1000 or due is null or price is null or price<greatest(0,paid)
      or price<>round(price,2) or price>999999999999 or (job.employee_id is not null and due<job.due_date and due<>ord.due_date)
      then raise exception 'Invalid order correction'; end if;
   if fit is not null then
     if jsonb_typeof(fit->'values') is distinct from 'object' or fit->'values'='{}'::jsonb
       or coalesce(fit->>'unit','') not in ('in','cm') or exists(
         select 1 from jsonb_each(fit->'values') x where case when jsonb_typeof(x.value)='number' then x.value::text::numeric<=0 else true end)
       then raise exception 'Invalid measurements'; end if;
     insert into public.measurement_records(shop_id,customer_id,garment_type_id,unit,vals,note)
       values(s,ord.customer_id,item.garment_type_id,fit->>'unit',fit->'values',fit->>'notes') returning id into mid;
     insert into public.order_items(shop_id,order_id,garment_type_id,quantity,measurement_id,instructions,fabric_from)
       values(s,target,item.garment_type_id,qty,mid,fit->>'notes',item.fabric_from) returning id into iid;
     update public.jobs set order_item_id=iid where shop_id=s and id=job.id;
     update public.order_items set cancelled=true where shop_id=s and id=item.id;
   else
     if item.snapshot is null then raise exception 'Measurements required'; end if;
     update public.order_items set quantity=qty where shop_id=s and id=item.id;
   end if;
   update public.orders set due_date=due where shop_id=s and id=target;
   update public.order_prices set total=price+discount where shop_id=s and order_id=target;
 else raise exception 'Invalid correction'; end if;
 select to_jsonb(x)||jsonb_build_object('worker_due',j.due_date,'paid',paid)
 into strict revised from public.v03_orders(s) x join public.jobs j on j.shop_id=s and j.id=job.id where x.id=target;
 insert into private.order_changes(shop_id,order_id,kind,reason,prior,revised)
 values(s,target,kind,reason,current_row,revised);
end $$;
revoke all on function public.order_history_083(uuid,uuid),public.correct_order_083(uuid,uuid,jsonb,jsonb) from public,anon;
grant execute on function public.order_history_083(uuid,uuid),public.correct_order_083(uuid,uuid,jsonb,jsonb) to authenticated;
