-- Applied to the v03 pilot on 2026-12-28. Do not replay on the upgraded pilot.
-- Run each numbered section in a separate committed transaction.
-- 20261228231448 add_trouser_stitching_job_stage
ALTER TYPE public.job_stage ADD VALUE IF NOT EXISTS 'trouser_stitching';

-- 20261228231456 enable_trouser_stitching_in_mobile_workflow
-- The guard checks the original PostgreSQL 17 definitions before replacing them.
-- Stop and compare functions if the baseline differs.
do $$begin if (select count(*) from pg_proc where pronamespace='private'::regnamespace and (proname,md5(pg_get_functiondef(oid))) in (('v03_advance','1c77db401f9a869ae3f8981c7a7c75b7'),('v03_label','cd867ec5db53e13bda67f8c01bd58314'),('v03_worker_jobs','083c93e45be921d570097c77ca5dc4fd')))<>3 then raise exception 'Unexpected function version'; end if;end $$;
CREATE OR REPLACE FUNCTION private.v03_advance(s uuid, o uuid, n text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
 elsif n='Trouser stitching' and old_label='Stitching' then update public.jobs set stage='trouser_stitching' where id=j.id;
 elsif n='Finishing' and old_label='Trouser stitching' then update public.jobs set stage='finishing' where id=j.id;
 elsif n='Quality check' and old_label='Finishing' then update public.jobs set state='submitted' where id=j.id;
 elsif n='Finishing' and old_label='Quality check' and staff and j.state='submitted' then update public.jobs set state='in_progress',stage='finishing' where id=j.id;
 elsif n='Ready' and old_label='Quality check' and staff and j.state in ('submitted','approved') then
 update public.jobs set state='approved' where id=j.id;update public.orders set status='ready' where id=oid;
 else raise exception 'Invalid or unauthorized transition';end if;
end $function$;

CREATE OR REPLACE FUNCTION private.v03_label(st public.job_state, stage public.job_stage)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
 select case st when 'new' then 'New' when 'assigned' then 'Assigned' when 'submitted' then 'Quality check' when 'approved' then 'Quality check' when 'returned' then 'Finishing' when 'on_hold' then 'On hold' when 'cancelled' then 'Cancelled' when 'in_progress' then case stage when 'stitching' then 'Stitching' when 'trouser_stitching' then 'Trouser stitching' when 'finishing' then 'Finishing' else 'Cutting' end else 'New' end
$function$;

CREATE OR REPLACE FUNCTION private.v03_worker_jobs(s uuid)
 RETURNS TABLE(id uuid, number integer, garment text, quantity integer, due_date date, notes text, snapshot jsonb, status text, simple boolean)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select j.id,o.number,coalesce(g.names->>'en','Garment'),i.quantity,coalesce(j.due_date,o.due_date),coalesce(i.instructions,''),i.snapshot,
 case when o.status='delivered' then 'Delivered' when o.status='ready' or j.state='approved' then 'Ready' when o.status='on_hold' then 'On hold' else private.v03_label(j.state,j.stage) end,
 (j.stage in ('whole','cutting','stitching','trouser_stitching','finishing') and not exists(select 1 from public.jobs other where other.order_item_id=i.id and other.shop_id=s and other.id<>j.id and other.state<>'cancelled'))
 from public.jobs j join public.employees e on e.id=j.employee_id and e.shop_id=j.shop_id
 join public.order_items i on i.id=j.order_item_id and i.shop_id=j.shop_id
 join public.orders o on o.id=i.order_id and o.shop_id=j.shop_id
 join public.garment_types g on g.id=i.garment_type_id and g.shop_id=j.shop_id
 where auth.uid() is not null and e.user_id=auth.uid() and e.active and j.shop_id=s and not i.cancelled and o.status<>'cancelled' and j.state<>'cancelled' order by o.due_date
$function$;
