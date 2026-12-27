-- AL ABQARI | Migration 0039
-- Secure device registration and one durable FCM delivery per device/token.
-- Firebase Admin credentials remain server-side; the app submits only its FCM token.

create table if not exists public.player_push_devices (
  id uuid primary key default gen_random_uuid(),
  parent_user_id uuid not null references auth.users(id) on delete cascade,
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  device_id uuid not null,
  platform text not null check (platform in ('android','web')),
  fcm_token text not null unique check (char_length(fcm_token) between 20 and 4096),
  is_active boolean not null default true,
  last_seen_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(parent_user_id, player_id, device_id)
);
create index if not exists player_push_devices_player_active_idx
  on public.player_push_devices(player_id, is_active) where is_active=true;
create index if not exists player_push_devices_parent_device_idx
  on public.player_push_devices(parent_user_id, device_id);

create table if not exists public.player_push_deliveries (
  id uuid primary key default gen_random_uuid(),
  notification_id uuid not null references public.player_notifications(id) on delete cascade,
  player_id uuid not null references public.player_profiles(id) on delete cascade,
  device_registration_id uuid not null references public.player_push_devices(id) on delete cascade,
  status text not null default 'pending'
    check (status in ('pending','sending','sent','failed','skipped')),
  attempt_count integer not null default 0 check (attempt_count >= 0),
  next_attempt_at timestamptz not null default now(),
  locked_until timestamptz,
  sent_count integer not null default 0 check (sent_count >= 0),
  failed_count integer not null default 0 check (failed_count >= 0),
  last_error_code text,
  last_message_id text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(notification_id, device_registration_id)
);
create index if not exists player_push_deliveries_due_idx
  on public.player_push_deliveries(status, next_attempt_at, created_at)
  where status in ('pending','sending');

alter table public.player_push_devices enable row level security;
alter table public.player_push_deliveries enable row level security;
revoke all on public.player_push_devices from public, anon, authenticated;
revoke all on public.player_push_deliveries from public, anon, authenticated;
grant all on public.player_push_devices to service_role;
grant all on public.player_push_deliveries to service_role;

create or replace function public.enqueue_player_push_delivery()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.player_push_deliveries(notification_id, player_id, device_registration_id)
  select new.id, new.player_id, pd.id
  from public.player_push_devices pd
  where pd.player_id=new.player_id and pd.is_active=true
  on conflict(notification_id,device_registration_id) do nothing;
  return new;
end;
$$;
revoke all on function public.enqueue_player_push_delivery() from public, anon, authenticated;

drop trigger if exists player_notifications_enqueue_push on public.player_notifications;
create trigger player_notifications_enqueue_push
after insert on public.player_notifications
for each row execute function public.enqueue_player_push_delivery();

create or replace function public.register_player_push_device(
  p_parent_user_id uuid,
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
  v_id uuid;
begin
  if coalesce(auth.role(), '') <> 'service_role' then
    raise exception 'service_role_required' using errcode='42501';
  end if;
  if p_parent_user_id is null or p_player_id is null or p_device_id is null
     or p_platform is null or p_platform not in ('android','web')
     or p_fcm_token is null or char_length(p_fcm_token) not between 20 and 4096 then
    raise exception 'invalid_push_device' using errcode='22023';
  end if;
  if not exists (
    select 1 from public.player_profiles p
    where p.id=p_player_id and p.parent_user_id=p_parent_user_id and p.is_active=true
  ) then
    raise exception 'player_not_owned' using errcode='42501';
  end if;

  -- Remove stale registrations for the same physical device or reused token.
  -- Cascading deletion also removes undelivered jobs for those obsolete tokens.
  delete from public.player_push_devices
  where (parent_user_id=p_parent_user_id and device_id=p_device_id)
     or fcm_token=p_fcm_token;

  insert into public.player_push_devices(
    parent_user_id,player_id,device_id,platform,fcm_token,is_active,last_seen_at,updated_at
  ) values (
    p_parent_user_id,p_player_id,p_device_id,p_platform,p_fcm_token,true,now(),now()
  ) returning id into v_id;

  -- A newly registered device receives recent unread inbox entries as well.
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
revoke all on function public.register_player_push_device(uuid,uuid,uuid,text,text) from public, anon, authenticated;
grant execute on function public.register_player_push_device(uuid,uuid,uuid,text,text) to service_role;

create or replace function public.unregister_player_push_device(
  p_parent_user_id uuid,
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
  v_count integer;
begin
  if coalesce(auth.role(), '') <> 'service_role' then
    raise exception 'service_role_required' using errcode='42501';
  end if;
  update public.player_push_devices
  set is_active=false, updated_at=now()
  where parent_user_id=p_parent_user_id
    and player_id=p_player_id
    and device_id=p_device_id
    and fcm_token=p_fcm_token
    and is_active=true;
  get diagnostics v_count = row_count;
  if v_count > 0 then
    update public.player_push_deliveries d
    set status='skipped',locked_until=null,last_error_code='device_unregistered',updated_at=now()
    from public.player_push_devices pd
    where d.device_registration_id=pd.id and pd.parent_user_id=p_parent_user_id
      and pd.player_id=p_player_id and pd.device_id=p_device_id and pd.fcm_token=p_fcm_token
      and d.status in ('pending','sending');
  end if;
  return v_count > 0;
end;
$$;
revoke all on function public.unregister_player_push_device(uuid,uuid,uuid,text) from public, anon, authenticated;
grant execute on function public.unregister_player_push_device(uuid,uuid,uuid,text) to service_role;

create or replace function public.claim_due_player_push_deliveries(p_limit integer default 20)
returns table(
  delivery_id uuid,
  notification_id uuid,
  player_id uuid,
  device_registration_id uuid,
  device_token text,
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
  select c.id,c.notification_id,c.player_id,pd.id,pd.fcm_token,pd.platform,n.title_ar,n.body_ar
  from claimed c
  join public.player_notifications n on n.id=c.notification_id
  join public.player_push_devices pd on pd.id=c.device_registration_id and pd.is_active=true;
end;
$$;
revoke all on function public.claim_due_player_push_deliveries(integer) from public, anon, authenticated;
grant execute on function public.claim_due_player_push_deliveries(integer) to service_role;

create or replace function public.finish_player_push_delivery(
  p_delivery_id uuid,
  p_sent_count integer,
  p_failed_count integer,
  p_error_code text default null,
  p_message_id text default null
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_delivery public.player_push_deliveries%rowtype;
  v_status text;
  v_delay_seconds integer;
begin
  if coalesce(auth.role(), '') <> 'service_role' then
    raise exception 'service_role_required' using errcode='42501';
  end if;
  if p_sent_count is null or p_failed_count is null
     or p_sent_count not between 0 and 1 or p_failed_count not between 0 and 1 then
    raise exception 'invalid_push_result' using errcode='22023';
  end if;
  select * into v_delivery from public.player_push_deliveries
  where id=p_delivery_id for update;
  if not found then
    raise exception 'push_delivery_not_found' using errcode='P0002';
  end if;
  if v_delivery.status in ('sent','failed','skipped') then
    return v_delivery.status;
  end if;

  if p_sent_count = 1 then
    v_status := 'sent';
  elsif p_error_code in ('no_active_device','invalid_device_token') then
    v_status := 'skipped';
  elsif v_delivery.attempt_count >= 12 then
    v_status := 'failed';
  else
    v_status := 'pending';
  end if;

  v_delay_seconds := least(900, (5 * power(2, greatest(v_delivery.attempt_count-1,0)))::integer);
  update public.player_push_deliveries
  set status=v_status,
      next_attempt_at=case when v_status='pending' then now()+make_interval(secs=>v_delay_seconds) else next_attempt_at end,
      locked_until=null,
      sent_count=sent_count+p_sent_count,
      failed_count=failed_count+p_failed_count,
      last_error_code=left(coalesce(p_error_code,''),100),
      last_message_id=left(coalesce(p_message_id,''),200),
      updated_at=now()
  where id=p_delivery_id;
  return v_status;
end;
$$;
revoke all on function public.finish_player_push_delivery(uuid,integer,integer,text,text) from public, anon, authenticated;
grant execute on function public.finish_player_push_delivery(uuid,integer,integer,text,text) to service_role;
