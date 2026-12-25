-- AL ABQARI | Migration 0025
-- Admin-only player profile suspension/reactivation through the trusted API.

begin;

create or replace function public.admin_set_player_active(
  p_actor_user_id uuid,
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
  v_player public.player_profiles%rowtype;
  v_reason text;
begin
  v_reason := btrim(coalesce(p_reason, ''));
  if p_actor_user_id is null or p_player_id is null or p_is_active is null
     or char_length(v_reason) < 3 or char_length(v_reason) > 250 then
    raise exception 'invalid_player_admin_request' using errcode = '22023';
  end if;
  if not exists (
    select 1 from public.admin_members a
    where a.user_id = p_actor_user_id and a.is_active = true
      and a.role in ('owner'::public.admin_role, 'admin'::public.admin_role)
  ) then
    raise exception 'admin_permission_required' using errcode = '42501';
  end if;

  select * into v_player from public.player_profiles p
    where p.id = p_player_id for update;
  if not found then
    raise exception 'player_profile_not_found' using errcode = 'P0002';
  end if;

  if v_player.is_active is distinct from p_is_active then
    update public.player_profiles
      set is_active = p_is_active, updated_at = now()
      where id = p_player_id;
    insert into public.admin_audit_logs(actor_user_id, action, entity_type, entity_id, details)
    values (
      p_actor_user_id,
      case when p_is_active then 'reactivate' else 'suspend' end,
      'player_profile',
      p_player_id::text,
      jsonb_build_object('reason', v_reason, 'player_kind', v_player.player_kind)
    );
  end if;

  return jsonb_build_object(
    'player_id', p_player_id,
    'is_active', p_is_active,
    'changed', v_player.is_active is distinct from p_is_active
  );
end;
$$;

revoke all on function public.admin_set_player_active(uuid,uuid,boolean,text) from public, anon, authenticated;
grant execute on function public.admin_set_player_active(uuid,uuid,boolean,text) to service_role;

commit;
