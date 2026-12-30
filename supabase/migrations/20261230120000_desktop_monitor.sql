-- Read-only mobile projection. Never write to shared shop/order tables.
create table public.desktop_monitors (
 owner_id uuid not null references auth.users(id) on delete cascade,
 source_id uuid not null,
 revision uuid not null,
 snapshot jsonb not null check (jsonb_typeof(snapshot)='object' and jsonb_typeof(snapshot->'orders')='array' and snapshot ? 'orders'),
 revoked boolean not null default false,
 published_at timestamptz not null default clock_timestamp(),
 primary key(owner_id, source_id)
);
alter table public.desktop_monitors enable row level security;
revoke all on public.desktop_monitors from public, anon, authenticated;
grant select on public.desktop_monitors to authenticated;
create policy monitor_owner on public.desktop_monitors for select to authenticated using (owner_id=(select auth.uid()));

create function public.publish_desktop(p_owner uuid,p_source uuid,p_previous uuid,p_revision uuid,p_data jsonb)
returns boolean language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null or auth.uid() is distinct from p_owner then
   raise exception 'Account mismatch' using errcode='42501';
 end if;
 if p_data is null then
   -- Retain an empty tombstone so delayed first uploads cannot recreate a removed view.
   insert into public.desktop_monitors(owner_id,source_id,revision,snapshot,revoked)
   values(p_owner,p_source,gen_random_uuid(),'{"orders":[]}',true)
   on conflict(owner_id,source_id) do update set snapshot='{"orders":[]}',revoked=true,revision=gen_random_uuid()
   where desktop_monitors.revision in (p_previous,p_revision);
   return exists(select 1 from public.desktop_monitors where owner_id=p_owner and source_id=p_source and revoked);
 end if;
 if p_previous is null then
   insert into public.desktop_monitors(owner_id,source_id,revision,snapshot)
   values(p_owner,p_source,p_revision,p_data) on conflict do nothing;
 else
   update public.desktop_monitors set revision=p_revision,snapshot=p_data,published_at=clock_timestamp()
    where owner_id=p_owner and source_id=p_source and not revoked and revision=p_previous and p_previous<>p_revision;
 end if;
 return exists(select 1 from public.desktop_monitors where owner_id=p_owner and source_id=p_source and not revoked and revision=p_revision and snapshot=p_data);
end $$;
revoke all on function public.publish_desktop(uuid,uuid,uuid,uuid,jsonb) from public,anon,authenticated;
grant execute on function public.publish_desktop(uuid,uuid,uuid,uuid,jsonb) to authenticated;
