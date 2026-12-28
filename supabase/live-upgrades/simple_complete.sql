-- Additive shortcut for mobile orders with a single garment line and job.
-- Staff pass an order ID. Assigned workers pass only their job ID.
create function private.simple_complete(s uuid, o uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := auth.uid();
  staff boolean;
  target uuid;
  job public.jobs%rowtype;
begin
  if actor is null then raise exception 'Authentication required'; end if;
  staff := public.is_staff(s);
  if staff then
    target := o;
  else
    select i.order_id into target
    from public.jobs j
    join public.order_items i on i.shop_id=j.shop_id and i.id=j.order_item_id
    join public.employees e on e.shop_id=j.shop_id and e.id=j.employee_id
    where j.shop_id=s and j.id=o and e.user_id=actor and e.active;
  end if;
  perform 1 from public.orders where shop_id=s and id=target and status='open' for update;
  if not found then raise exception 'Order unavailable'; end if;
  select j.* into strict job
  from public.order_items i join public.jobs j on j.shop_id=i.shop_id and j.order_item_id=i.id
  where i.shop_id=s and i.order_id=target and not i.cancelled and j.state<>'cancelled'
    and (select count(*) from public.order_items where shop_id=s and order_id=target and not cancelled)=1
  for update of j,i;
  if not staff then
    perform 1 from public.employees
    where id=job.employee_id and shop_id=s and active and user_id=actor for share;
    if not found or job.id<>o or job.state not in ('assigned','in_progress','returned') then
      raise exception 'Job unavailable';
    end if;
  end if;
  if job.state not in ('new','assigned','in_progress','returned','submitted','approved')
     or job.stage not in ('whole','cutting','stitching','trouser_stitching','finishing') then
    raise exception 'Job unavailable';
  end if;
  update public.jobs set state='approved' where shop_id=s and id=job.id;
  update public.orders set status='ready' where shop_id=s and id=target;
end $$;

create function public.simple_complete(s uuid,o uuid)
returns void language sql security invoker set search_path='' as $$
  select private.simple_complete(s,o)
$$;
revoke all on function private.simple_complete(uuid,uuid), public.simple_complete(uuid,uuid) from public, anon;
grant execute on function private.simple_complete(uuid,uuid), public.simple_complete(uuid,uuid) to authenticated;
