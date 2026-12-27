
create function private.v03_create_shop_named(n text,person text,currency_code text,measurement_unit text)
returns uuid language plpgsql security definer set search_path='' as $$
declare s uuid;
begin
 if auth.uid() is null or length(trim(coalesce(n,''))) not between 1 and 120 or length(trim(coalesce(person,''))) not between 1 and 120 or coalesce(currency_code,'') !~ '^[A-Z]{3}$' or coalesce(measurement_unit,'') not in ('in','cm') then raise exception 'Invalid shop details';end if;
 insert into public.shops(name,currency,unit) values(trim(n),currency_code,measurement_unit) returning id into s;
 insert into public.shop_members(shop_id,user_id,role,display_name) values(s,auth.uid(),'owner',trim(person));
 return s;
end $$;
revoke all on function private.v03_create_shop_named(text,text,text,text) from public,anon;
grant execute on function private.v03_create_shop_named(text,text,text,text) to authenticated;
create or replace function public.v03_create_shop(n text, person text, currency_code text, measurement_unit text)
returns uuid language sql security invoker set search_path='' as $$select private.v03_create_shop_named(n,person,currency_code,measurement_unit)$$;
revoke all on function public.v03_create_shop(text,text,text,text) from public,anon;
grant execute on function public.v03_create_shop(text,text,text,text) to authenticated;
