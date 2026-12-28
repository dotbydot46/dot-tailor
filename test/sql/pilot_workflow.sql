-- Pilot only. Run as postgres in one session. Fictional fixtures roll back.
begin;
do $test$
declare
  boss uuid:=gen_random_uuid(); worker uuid:=gen_random_uuid(); outsider uuid:=gen_random_uuid();
  s uuid; c uuid; e uuid; m uuid; ord uuid:=gen_random_uuid(); j uuid;
  payment uuid:=gen_random_uuid(); token text; step text; denied boolean;
begin
  insert into auth.users(id) values(boss),(worker),(outsider);
  set local role authenticated;
  perform set_config('request.jwt.claim.sub',boss::text,true);
  s:=public.v03_create_shop('Workflow test '||ord,'Test owner','AFN','in');
  insert into public.customers(shop_id,full_name) values(s,'Test customer') returning id into c;
  insert into public.employees(shop_id,name,role_name) values(s,'Test worker','Tailor') returning id into e;
  token:=public.create_invite(e);
  m:=public.v03_save_measurement(s,c,'Perahan Tunban','in','{"qad":40,"astin":23.5}','');
  if not exists(select from public.v03_measurements(s,c) where id=m and "values"->>'astin'='23.5') then raise exception 'Measurement read failed';end if;
  perform public.v03_create_order(s,c,'Perahan Tunban',1,current_date,null,1000,300,'Customer','',m,ord);
  perform public.v03_create_order(s,c,'Perahan Tunban',1,current_date,null,1000,300,'Customer','',m,ord);
  perform public.v03_assign(s,ord,e);
  perform public.v03_save_measurement(s,c,'Perahan Tunban','in','{"qad":41,"astin":24}','');
  if not exists(select from public.v03_orders(s) where id=ord and snapshot->'values'->>'astin'='23.5') then raise exception 'Original order measurements lost';end if;
  perform public.v03_payment(s,ord,700,'Cash',payment);
  perform public.v03_payment(s,ord,700,'Cash',payment);
  if (select sum(amount) from public.payments where order_id=ord) is distinct from 1000 then raise exception 'Payment retry failed'; end if;
  denied:=false;
  begin perform public.v03_payment(s,ord,1,'Cash',gen_random_uuid()); exception when raise_exception then denied:=true; end;
  if not denied then raise exception 'Overpayment allowed'; end if;
  perform set_config('request.jwt.claim.sub',worker::text,true);
  perform public.accept_invite(token);
  select id into strict j from public.v03_worker_jobs(s) where status='Assigned';
  if exists(select from public.payments where shop_id=s) or exists(select from public.customers where shop_id=s) then raise exception 'Worker can see private data';end if;
  foreach step in array array['Cutting','Stitching','Trouser stitching','Finishing','Quality check'] loop
    if step='Trouser stitching' then
      denied:=false;
      begin perform public.v03_advance(s,j,'Finishing'); exception when raise_exception then denied:=true; end;
      if not denied then raise exception 'Skipped trousers'; end if;
    end if;
    perform public.v03_advance(s,j,step);
    if not exists(select from public.v03_worker_jobs(s) where id=j and status=step and simple) then raise exception 'Worker stage %',step; end if;
    perform set_config('request.jwt.claim.sub',boss::text,true);
    if not exists(select from public.v03_orders(s) where id=ord and status=step and simple) then raise exception 'Owner stage %',step; end if;
    perform set_config('request.jwt.claim.sub',worker::text,true);
  end loop;
  denied:=false;
  begin perform public.v03_advance(s,j,'Ready'); exception when raise_exception then denied:=true; end;
  if not denied then raise exception 'Worker approved';end if;
  perform set_config('request.jwt.claim.sub',outsider::text,true);
  if exists(select from public.v03_worker_jobs(s)) or exists(select from public.v03_orders(s)) then raise exception 'Outsider can read orders';end if;
  perform set_config('request.jwt.claim.sub',boss::text,true);
  perform public.v03_advance(s,ord,'Finishing');
  perform public.v03_advance(s,ord,'Quality check');
  perform public.v03_advance(s,ord,'Ready');
  perform public.v03_contact(s,ord);
  perform public.v03_advance(s,ord,'Delivered');
  if not exists(select from public.v03_orders(s) where id=ord and status='Delivered' and contacted_at is not null) then raise exception 'Delivery failed';end if;
  raise sqlstate 'ZT001' using message='discard fixtures';
exception when sqlstate 'ZT001' then
  if exists(select from auth.users where id in (boss,worker,outsider)) or exists(select from public.shops where id=s) then raise exception 'Fixture cleanup failed';end if;
end $test$;
select 'passed and rolled back' as pilot_test;
rollback;
