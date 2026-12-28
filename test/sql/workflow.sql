\set ON_ERROR_STOP on
begin;
insert into auth.users(id) values ('10000000-0000-4000-8000-000000000001'), ('10000000-0000-4000-8000-000000000002'), ('10000000-0000-4000-8000-000000000003');
create function pg_temp.assert_true(result boolean, label text) returns void language plpgsql as $$begin if result is distinct from true then raise exception 'FAILED: %',label; end if; end$$;
create function pg_temp.assert_denied(statement text, label text) returns void language plpgsql as $$begin
 begin execute statement; exception when insufficient_privilege or raise_exception or check_violation or foreign_key_violation then return; end;
 raise exception 'FAILED: expected denial: %',label;
end$$;
set local role authenticated;
select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000001',true);
select public.create_shop('Test A','Owner A','AFN','in') as shop_a \gset
insert into public.customers(shop_id,name) values (:'shop_a','Fictional customer') returning id as customer \gset
insert into public.employees(shop_id,name,role_name,pay_method,rate) values (:'shop_a','Fictional employee','Tailor','piece',100) returning id as employee \gset
insert into public.measurements(shop_id,customer_id,garment,unit,"values") values (:'shop_a',:'customer','Perahan Tunban','in','{"Chest":40,"Waist":32}') returning id as measurement \gset
select public.create_order(:'shop_a',:'customer','Perahan Tunban',1,current_date,:'employee',1000,300,'Customer','Test',:'measurement','20000000-0000-4000-8000-000000000001') as order_id \gset
select pg_temp.assert_true((select sum(amount)=300 from public.payments where order_id=:'order_id'),'advance');
insert into public.measurements(shop_id,customer_id,garment,unit,"values") values (:'shop_a',:'customer','Perahan Tunban','in','{"Chest":42,"Waist":32}');
select pg_temp.assert_true((select snapshot->'values'->>'Chest'='40' from public.orders where id=:'order_id'),'immutable snapshot');
select public.invite_employee(:'shop_a',:'employee') as token \gset
select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000002',true);
select public.join_shop(:'token');
select pg_temp.assert_true((select count(*)=1 from public.my_jobs(:'shop_a')),'employee assigned work');
select pg_temp.assert_true((select count(*)=0 from public.payments),'employee financial isolation');
select pg_temp.assert_true((select count(*)=0 from public.customers),'employee customer isolation');
select pg_temp.assert_denied(format('select public.change_status(%L,%L,%L)',:'shop_a',:'order_id','Ready'),'employee cannot approve');
select public.change_status(:'shop_a',:'order_id','Cutting');
select public.change_status(:'shop_a',:'order_id','Stitching');
select pg_temp.assert_denied(format('select public.change_status(%L,%L,%L)',:'shop_a',:'order_id','Finishing'),'cannot skip trouser stitching');
select public.change_status(:'shop_a',:'order_id','Trouser stitching');
select pg_temp.assert_true((select status='Trouser stitching' from public.my_jobs(:'shop_a') where id=:'order_id'),'worker sees trouser stitching');
select public.change_status(:'shop_a',:'order_id','Finishing');
select public.change_status(:'shop_a',:'order_id','Quality check');
select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000003',true);
select public.create_shop('Test B','Owner B','AFN','in') as shop_b \gset
select pg_temp.assert_true((select count(*)=0 from public.customers where shop_id=:'shop_a'),'cross-shop read isolation');
select pg_temp.assert_denied(format('insert into public.customers(shop_id,name) values (%L,%L)',:'shop_a','Intruder'),'cross-shop write isolation');
select pg_temp.assert_denied(format('select public.change_status(%L,%L,%L)',:'shop_a',:'order_id','Ready'),'cross-shop RPC isolation');
select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000001',true);
select public.change_status(:'shop_a',:'order_id','Ready');
select public.record_contact(:'shop_a',:'order_id');
select pg_temp.assert_denied(format('select public.record_payment(%L,%L,701,%L,%L)',:'shop_a',:'order_id','Cash','30000000-0000-4000-8000-000000000001'),'reject overpayment');
select public.record_payment(:'shop_a',:'order_id',700,'Cash','30000000-0000-4000-8000-000000000002');
select public.record_payment(:'shop_a',:'order_id',700,'Cash','30000000-0000-4000-8000-000000000002');
select public.change_status(:'shop_a',:'order_id','Delivered');
select pg_temp.assert_true((select sum(amount)=1000 from public.payments where order_id=:'order_id'),'payment retry idempotency');
select pg_temp.assert_true((select status='Delivered' and contacted_at is not null from public.orders where id=:'order_id'),'final status and manual contact');
set local role anon;
select pg_temp.assert_denied('select * from public.customers','anonymous access denied');
rollback;
\echo PASS: database workflow and isolation checks (disposable PostgreSQL auth stub)
