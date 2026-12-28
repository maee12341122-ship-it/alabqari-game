-- AL ABQARI | Migration 0048
-- Use real FCM registration tokens for HTTP v1 sends. Firebase Installation IDs
-- identify an installation but are not valid FCM message targets.
-- Existing FID-only rows are retained; new app builds register a sendable token.

begin;

create or replace function public.alabqari_register_push_token(
  p_player_id uuid,
  p_device_id uuid,
  p_platform text,
  p_fcm_token text
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid;
  v_id uuid;
begin
  v_user := public.alabqari_assert_owned_player(p_player_id);
  if p_device_id is null or p_platform is null or p_platform not in ('android','web')
     or p_fcm_token is null or char_length(p_fcm_token) not between 20 and 4096 then
    raise exception 'invalid_push_device' using errcode='22023';
  end if;

  if exists (
    select 1 from public.player_push_devices d
    where d.fcm_token = p_fcm_token and d.parent_user_id <> v_user
  ) then
    raise exception 'push_token_already_bound' using errcode='23505';
  end if;

  -- Rebind this physical device atomically, replacing its older FID-only row.
  delete from public.player_push_devices d
  where (d.parent_user_id = v_user and d.device_id = p_device_id)
     or d.fcm_token = p_fcm_token;

  insert into public.player_push_devices(
    parent_user_id, player_id, device_id, platform, fcm_token, fcm_fid,
    is_active, last_seen_at, updated_at
  ) values (
    v_user, p_player_id, p_device_id, p_platform, p_fcm_token, null,
    true, now(), now()
  ) returning id into v_id;

  insert into public.player_push_deliveries(notification_id, player_id, device_registration_id)
  select n.id, n.player_id, v_id
  from public.player_notifications n
  where n.player_id = p_player_id
    and n.read_at is null
    and n.created_at >= now() - interval '30 days'
  on conflict(notification_id, device_registration_id) do nothing;

  return v_id;
end;
$$;

create or replace function public.alabqari_unregister_push_token(
  p_player_id uuid,
  p_device_id uuid,
  p_fcm_token text
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid;
  v_count integer;
begin
  v_user := public.alabqari_assert_owned_player(p_player_id);
  if p_device_id is null or p_fcm_token is null then
    raise exception 'invalid_push_device' using errcode='22023';
  end if;

  update public.player_push_devices d
  set is_active = false, updated_at = now()
  where d.parent_user_id = v_user and d.player_id = p_player_id
    and d.device_id = p_device_id and d.fcm_token = p_fcm_token
    and d.is_active = true;
  get diagnostics v_count = row_count;

  if v_count > 0 then
    update public.player_push_deliveries d
    set status = 'skipped', locked_until = null,
        last_error_code = 'device_unregistered', updated_at = now()
    from public.player_push_devices pd
    where d.device_registration_id = pd.id
      and pd.parent_user_id = v_user and pd.player_id = p_player_id
      and pd.device_id = p_device_id and pd.fcm_token = p_fcm_token
      and d.status in ('pending','sending');
  end if;

  return v_count > 0;
end;
$$;

-- The dispatcher only claims FCM registration tokens. FID-only records from
-- older app builds are retained but cannot be sent to by the FCM HTTP v1 API.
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
  body_ar text,
  image_url text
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
  set status = 'skipped', locked_until = null,
      last_error_code = 'device_unregistered', updated_at = now()
  from public.player_push_devices pd
  where d.device_registration_id = pd.id and pd.is_active = false
    and d.status in ('pending','sending');

  update public.player_push_deliveries d
  set status = 'skipped', locked_until = null,
      last_error_code = 'fcm_registration_token_required', updated_at = now()
  from public.player_push_devices pd
  where d.device_registration_id = pd.id and pd.is_active = true
    and pd.fcm_token is null and pd.fcm_fid is not null
    and d.status in ('pending','sending');

  return query
  with due as (
    select d.id
    from public.player_push_deliveries d
    join public.player_push_devices pd
      on pd.id = d.device_registration_id and pd.is_active = true
    where pd.fcm_token is not null
      and d.attempt_count < 12
      and (
        (d.status = 'pending' and d.next_attempt_at <= now())
        or (d.status = 'sending' and d.locked_until <= now())
      )
    order by d.next_attempt_at, d.created_at
    limit p_limit
    for update of d skip locked
  ), claimed as (
    update public.player_push_deliveries d
    set status = 'sending', attempt_count = d.attempt_count + 1,
        locked_until = now() + interval '2 minutes', updated_at = now()
    from due
    where d.id = due.id
    returning d.id, d.notification_id, d.player_id, d.device_registration_id
  )
  select c.id, c.notification_id, c.player_id, pd.id,
         pd.fcm_token, 'token'::text, pd.platform,
         n.title_ar, n.body_ar, n.image_url
  from claimed c
  join public.player_notifications n on n.id = c.notification_id
  join public.player_push_devices pd
    on pd.id = c.device_registration_id and pd.is_active = true
  where pd.fcm_token is not null;
end;
$$;

revoke all on function public.alabqari_register_push_token(uuid,uuid,text,text)
  from public, anon, authenticated;
revoke all on function public.alabqari_unregister_push_token(uuid,uuid,text)
  from public, anon, authenticated;
revoke all on function public.claim_due_player_push_deliveries(integer)
  from public, anon, authenticated;
grant execute on function public.alabqari_register_push_token(uuid,uuid,text,text)
  to authenticated;
grant execute on function public.alabqari_unregister_push_token(uuid,uuid,text)
  to authenticated;
grant execute on function public.claim_due_player_push_deliveries(integer)
  to service_role;

commit;
