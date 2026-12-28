-- AL ABQARI | Migration 0047
-- Authenticated, audited admin RPC wrappers for the Flutter-only admin console.
-- The legacy service-role functions remain unchanged for compatibility, while
-- Flutter calls only these wrappers through the user's Supabase session.

begin;

create or replace function public.alabqari_admin_set_player_active(
  p_player_id uuid,
  p_is_active boolean,
  p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := auth.uid();
  v_result jsonb;
begin
  if v_actor is null then
    raise exception 'authentication_required' using errcode = '28000';
  end if;
  if not exists (
    select 1 from public.admin_members a
    where a.user_id = v_actor and a.is_active = true
      and a.role in ('owner'::public.admin_role, 'admin'::public.admin_role)
  ) then
    raise exception 'admin_permission_required' using errcode = '42501';
  end if;

  v_result := public.admin_set_player_active(v_actor, p_player_id, p_is_active, p_reason);
  return v_result;
end;
$$;

create or replace function public.alabqari_admin_adjust_player_wallet(
  p_player_id uuid,
  p_currency text,
  p_amount bigint,
  p_reason text,
  p_request_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := auth.uid();
  v_result jsonb;
begin
  if v_actor is null then
    raise exception 'authentication_required' using errcode = '28000';
  end if;
  if not exists (
    select 1 from public.admin_members a
    where a.user_id = v_actor and a.is_active = true
      and a.role in ('owner'::public.admin_role, 'admin'::public.admin_role)
  ) then
    raise exception 'admin_permission_required' using errcode = '42501';
  end if;

  v_result := public.admin_adjust_player_wallet(
    v_actor, p_player_id, p_currency, p_amount, p_reason, p_request_id
  );
  return v_result;
end;
$$;

create or replace function public.alabqari_admin_schedule_notification_job(
  p_title_ar text,
  p_body_ar text,
  p_audience text,
  p_selected_player_ids uuid[],
  p_scheduled_at timestamptz,
  p_request_id uuid,
  p_image_url text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := auth.uid();
  v_result jsonb;
begin
  if v_actor is null then
    raise exception 'authentication_required' using errcode = '28000';
  end if;
  if not exists (
    select 1 from public.admin_members a
    where a.user_id = v_actor and a.is_active = true
      and a.role in ('owner'::public.admin_role, 'admin'::public.admin_role)
  ) then
    raise exception 'admin_permission_required' using errcode = '42501';
  end if;

  v_result := public.admin_schedule_notification_job(
    v_actor, p_title_ar, p_body_ar, p_audience, p_selected_player_ids,
    p_scheduled_at, p_request_id, p_image_url
  );
  return v_result;
end;
$$;

create or replace function public.alabqari_admin_notification_summary(p_job_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := auth.uid();
  v_job public.admin_notification_jobs%rowtype;
  v_pending bigint := 0;
  v_sending bigint := 0;
  v_sent bigint := 0;
  v_failed bigint := 0;
  v_skipped bigint := 0;
begin
  if v_actor is null then
    raise exception 'authentication_required' using errcode = '28000';
  end if;
  if not exists (
    select 1 from public.admin_members a
    where a.user_id = v_actor and a.is_active = true
      and a.role in (
        'owner'::public.admin_role, 'admin'::public.admin_role,
        'support'::public.admin_role, 'analyst'::public.admin_role
      )
  ) then
    raise exception 'admin_permission_required' using errcode = '42501';
  end if;

  select * into v_job
  from public.admin_notification_jobs j
  where j.id = p_job_id;
  if not found then
    raise exception 'notification_job_not_found' using errcode = 'P0002';
  end if;

  select
    count(*) filter (where d.status = 'pending'),
    count(*) filter (where d.status = 'sending'),
    count(*) filter (where d.status = 'sent'),
    count(*) filter (where d.status = 'failed'),
    count(*) filter (where d.status = 'skipped')
  into v_pending, v_sending, v_sent, v_failed, v_skipped
  from public.player_notifications n
  join public.player_push_deliveries d on d.notification_id = n.id
  where n.job_id = p_job_id;

  return jsonb_build_object(
    'job', jsonb_build_object('id', v_job.id, 'status', v_job.status),
    'inboxRecipients', v_job.recipient_count,
    'push', jsonb_build_object(
      'pending', v_pending,
      'sending', v_sending,
      'sent', v_sent,
      'failed', v_failed,
      'skipped', v_skipped
    )
  );
end;
$$;

revoke all on function public.alabqari_admin_set_player_active(uuid, boolean, text)
  from public, anon, authenticated;
revoke all on function public.alabqari_admin_adjust_player_wallet(uuid, text, bigint, text, uuid)
  from public, anon, authenticated;
revoke all on function public.alabqari_admin_schedule_notification_job(text, text, text, uuid[], timestamptz, uuid, text)
  from public, anon, authenticated;
revoke all on function public.alabqari_admin_notification_summary(uuid)
  from public, anon, authenticated;

grant execute on function public.alabqari_admin_set_player_active(uuid, boolean, text) to authenticated;
grant execute on function public.alabqari_admin_adjust_player_wallet(uuid, text, bigint, text, uuid) to authenticated;
grant execute on function public.alabqari_admin_schedule_notification_job(text, text, text, uuid[], timestamptz, uuid, text) to authenticated;
grant execute on function public.alabqari_admin_notification_summary(uuid) to authenticated;

commit;
