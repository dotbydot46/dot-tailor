-- Run after the desktop monitor migration in a test database.
begin;
insert into auth.users(id) values ('10101010-9999-4999-8999-000000000077'),('10101010-9999-4999-8999-000000000078');
set local role authenticated;
do $$
declare a uuid:='10101010-9999-4999-8999-000000000077'; b uuid:='10101010-9999-4999-8999-000000000078'; s uuid:=gen_random_uuid(); r uuid:=gen_random_uuid(); v uuid:=gen_random_uuid(); d jsonb:='{"orders":[]}';
begin
 perform set_config('request.jwt.claim.sub',a::text,true);
 assert public.publish_desktop(a,s,null,r,d);
 assert public.publish_desktop(a,s,null,r,d);
 assert public.publish_desktop(a,s,r,v,d);
 assert not public.publish_desktop(a,s,r,gen_random_uuid(),d);
 assert (select count(*) from public.desktop_monitors where source_id=s)=1;
 perform set_config('request.jwt.claim.sub',b::text,true);
 assert (select count(*) from public.desktop_monitors where source_id=s)=0;
 begin perform public.publish_desktop(a,s,v,r,d); raise exception 'unexpected access'; exception when insufficient_privilege then null; end;
 perform set_config('request.jwt.claim.sub',a::text,true);
 assert public.publish_desktop(a,s,v,r,null);
 assert not public.publish_desktop(a,s,v,r,d);
 assert not public.publish_desktop(a,s,null,r,d);
end $$;
select 'monitor verified' as result;
rollback;
