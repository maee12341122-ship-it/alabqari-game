-- AL ABQARI | Migration 0040
-- Move new clients to Firebase Installation IDs while retaining legacy tokens
-- until old app installations age out. No player progress or notification rows
-- are deleted by this migration.

alter table public.player_push_devices
  add column if not exists fcm_fid text;

alter table public.player_push_devices
  alter column fcm_token drop not null;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.player_push_devices'::regclass
      and conname = 'player_push_devices_identifier_check'
  ) then
    alter table public.player_push_devices
      add constraint player_push_devices_identifier_check
      check (
        (fcm_fid is null and fcm_token is not null
          and char_length(fcm_token) between 20 and 4096)
        or
        (fcm_fid is not null and fcm_token is null
          and char_length(fcm_fid) between 10 and 256)
      );
  end if;
end;
$$;

create unique index if not exists player_push_devices_fid_uidx
  on public.player_push_devices(fcm_fid) where fcm_fid is not null;

comment on column public.player_push_devices.fcm_fid is
  'Firebase Installation ID for current clients. Legacy fcm_token rows remain deliverable during migration.';

create or replace function public.register_player_push_fid(
  p_parent_user_id uuid,
  p_player_id uuid,
  p_device_id uuid,
  p_platform text,
  p_fcm_fid text
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
begin
  if coalesce(auth.role(), '') <> 'service_role' then
    raise exception 'service_role_required' using errcode='42501';
  end if;
  if p_parent_user_id is null or p_player_id is null or p_device_id is null
     or p_platform is null or p_platform not in ('android','web')
     or p_fcm_fid is null or char_length(p_fcm_fid) not between 10 and 256 then
    raise exception 'invalid_push_device' using errcode='22023';
  end if;
  if not exists (
    select 1 from public.player_profiles p
    where p.id=p_player_id and p.parent_user_id=p_parent_user_id and p.is_active=true
  ) then
    raise exception 'player_not_owned' using errcode='42501';
  end if;

  -- A physical device/FID can be attached to one player at a time. Remove stale
  -- registrations before writing the current owner; cascade clears only jobs
  -- bound to the obsolete device registration.
  delete from public.player_push_devices
  where (parent_user_id=p_parent_user_id and device_id=p_device_id)
     or fcm_fid=p_fcm_fid;

  insert into public.player_push_devices(
    parent_user_id,player_id,device_id,platform,fcm_token,fcm_fid,
    is_active,last_seen_at,updated_at
  ) values (
    p_parent_user_id,p_player_id,p_device_id,p_platform,null,p_fcm_fid,
    true,now(),now()
  ) returning id into v_id;

  insert into public.player_push_deliveries(notification_id,player_id,device_registration_id)
  select n.id,n.player_id,v_id
  from public.player_notifications n
  where n.player_id=p_player_id
    and n.read_at is null
    and n.created_at >= now()-interval '30 days'
  on conflict(notification_id,device_registration_id) do nothing;
  return v_id;
end;
$$;
revoke all on function public.register_player_push_fid(uuid,uuid,uuid,text,text) from public, anon, authenticated;
grant execute on function public.register_player_push_fid(uuid,uuid,uuid,text,text) to service_role;

create or replace function public.unregister_player_push_fid(
  p_parent_user_id uuid,
  p_player_id uuid,
  p_device_id uuid,
  p_fcm_fid text
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer;
begin
  if coalesce(auth.role(), '') <> 'service_role' then
    raise exception 'service_role_required' using errcode='42501';
  end if;
  update public.player_push_devices
  set is_active=false,updated_at=now()
  where parent_user_id=p_parent_user_id
    and player_id=p_player_id
    and device_id=p_device_id
    and fcm_fid=p_fcm_fid
    and is_active=true;
  get diagnostics v_count = row_count;
  if v_count > 0 then
    update public.player_push_deliveries d
    set status='skipped',locked_until=null,last_error_code='device_unregistered',updated_at=now()
    from public.player_push_devices pd
    where d.device_registration_id=pd.id
      and pd.parent_user_id=p_parent_user_id
      and pd.player_id=p_player_id
      and pd.device_id=p_device_id
      and pd.fcm_fid=p_fcm_fid
      and d.status in ('pending','sending');
  end if;
  return v_count > 0;
end;
$$;
revoke all on function public.unregister_player_push_fid(uuid,uuid,uuid,text) from public, anon, authenticated;
grant execute on function public.unregister_player_push_fid(uuid,uuid,uuid,text) to service_role;

-- The return shape changes to carry the identifier type. No other SQL function
-- depends on this RPC; it is called only from trusted Backend code.
drop function if exists public.claim_due_player_push_deliveries(integer);
create function public.claim_due_player_push_deliveries(p_limit integer default 20)
returns table(
  delivery_id uuid,
  notification_id uuid,
  player_id uuid,
  device_registration_id uuid,
  device_identifier text,
  identifier_kind text,
  platform text,
  title_ar text,
  body_ar text
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if coalesce(auth.role(), '') <> 'service_role' then
    raise exception 'service_role_required' using errcode='42501';
  end if;
  if p_limit is null or p_limit < 1 or p_limit > 100 then
    raise exception 'invalid_claim_limit' using errcode='22023';
  end if;

  update public.player_push_deliveries d
  set status='skipped',locked_until=null,last_error_code='device_unregistered',updated_at=now()
  from public.player_push_devices pd
  where d.device_registration_id=pd.id and pd.is_active=false
    and d.status in ('pending','sending');

  return query
  with due as (
    select d.id
    from public.player_push_deliveries d
    join public.player_push_devices pd on pd.id=d.device_registration_id and pd.is_active=true
    where d.attempt_count < 12
      and (
        (d.status='pending' and d.next_attempt_at <= now())
        or (d.status='sending' and d.locked_until <= now())
      )
    order by d.next_attempt_at,d.created_at
    limit p_limit
    for update of d skip locked
  ), claimed as (
    update public.player_push_deliveries d
    set status='sending',
        attempt_count=d.attempt_count+1,
        locked_until=now()+interval '2 minutes',
        updated_at=now()
    from due
    where d.id=due.id
    returning d.id,d.notification_id,d.player_id,d.device_registration_id
  )
  select c.id,c.notification_id,c.player_id,pd.id,
         coalesce(pd.fcm_fid,pd.fcm_token),
         case when pd.fcm_fid is not null then 'fid' else 'token' end,
         pd.platform,n.title_ar,n.body_ar
  from claimed c
  join public.player_notifications n on n.id=c.notification_id
  join public.player_push_devices pd on pd.id=c.device_registration_id and pd.is_active=true;
end;
$$;
revoke all on function public.claim_due_player_push_deliveries(integer) from public, anon, authenticated;
grant execute on function public.claim_due_player_push_deliveries(integer) to service_role;
