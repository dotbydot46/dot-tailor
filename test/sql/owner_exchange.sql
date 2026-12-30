begin;
insert into auth.users(id) values('23142222-9999-4888-8877-100000000089');
set local role authenticated;
do $$
declare a uuid:='23142222-9999-4888-8877-100000000089'; s uuid;c uuid:=gen_random_uuid();e uuid:=gen_random_uuid();m uuid:=gen_random_uuid();o uuid:=gen_random_uuid(); ops jsonb; snap jsonb;
begin
 perform set_config('request.jwt.claim.sub',a::text,true);
 s:=public.v03_create_shop('Offline QA','Test','AFN','in');
 ops:=jsonb_build_array(
 jsonb_build_object('id',gen_random_uuid(),'kind','customers','target',c,'data',jsonb_build_object('full_name','Test','phone','0700000010','notes','')),
 jsonb_build_object('id',gen_random_uuid(),'kind','employees','target',e,'data',jsonb_build_object('name','Worker','role_name','Tailor','phone','')),
 jsonb_build_object('id',gen_random_uuid(),'kind','measurements','target',m,'data',jsonb_build_object('customer_id',c,'garment','Perahan Tunban','unit','in','values','{"qad":42}'::jsonb,'notes','','created_at',now())),
 jsonb_build_object('id',gen_random_uuid(),'kind','order','target',o,'data',jsonb_build_object('customer',c,'g','Perahan Tunban','m',m,'q',2,'d',current_date+5,'f','Customer','p',1000,'a',250,'n','')),
 jsonb_build_object('id',gen_random_uuid(),'kind','cut','target',o,'before',jsonb_build_object('state','new','stage','whole','due_date',current_date+5)),
 jsonb_build_object('id',gen_random_uuid(),'kind','assign','target',o,'before',jsonb_build_object('state','new','stage','stitching','due_date',current_date+5),'data',jsonb_build_object('employee_id',e,'due_date',current_date+2)),
 jsonb_build_object('id',gen_random_uuid(),'kind','pay','target',o,'data',jsonb_build_object('balance',750,'request',gen_random_uuid(),'amount',750,'method','Cash')),
 jsonb_build_object('id',gen_random_uuid(),'kind','complete','target',o,'before',jsonb_build_object('state','assigned','stage','stitching','employee_id',e,'due_date',current_date+2)),
 jsonb_build_object('id',gen_random_uuid(),'kind','contact','target',o),
 jsonb_build_object('id',gen_random_uuid(),'kind','deliver','target',o));
 snap:=public.owner_exchange(s,a,ops);
 snap:=public.owner_exchange(s,a,ops);
 snap:=public.owner_exchange(s,a,jsonb_build_array(
 jsonb_build_object('id',gen_random_uuid(),'kind','customers','target',c,'before',snap#>'{customers,0}','data',jsonb_build_object('full_name','Changed','phone','0700012345','notes','new')),
 jsonb_build_object('id',gen_random_uuid(),'kind','employees','target',e,'before',snap#>'{employees,0}','data',jsonb_build_object('name','Worker 2','phone','','role_name','Tailor')),
 jsonb_build_object('id',gen_random_uuid(),'kind','shop','target',s,'before',snap#>'{shop,0}','data',jsonb_build_object('name','New shop','unit','cm'))));
 assert snap#>>'{shop,0,unit}'='cm';
 assert snap#>>'{customers,0,full_name}'='Changed';
 assert snap#>>'{employees,0,name}'='Worker 2';
 assert jsonb_array_length(snap->'payments')=2;
 assert jsonb_array_length(snap->'orders')=1;
 assert snap#>>'{orders,0,status}'='Delivered';
 assert snap#>>'{items,0,jobs,0,state}'='approved';
 begin perform public.owner_exchange(s,a,jsonb_build_array(jsonb_build_object('id',gen_random_uuid(),'kind','customers','target',c,'before','{"full_name":"stale"}'::jsonb,'data','{"full_name":"edit"}'::jsonb)));raise exception 'missed conflict';exception when others then if sqlerrm not like 'Offline conflict%' then raise;end if;end;
 begin perform public.owner_exchange(s,gen_random_uuid(),'[]');raise exception 'missed account';exception when insufficient_privilege then null;end;
end$$;
select 'ok' as result;
rollback;
