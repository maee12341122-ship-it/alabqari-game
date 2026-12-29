-- AL ABQARI 0053: standalone player experience (no guardian workflow).
-- Existing level IDs, player progress, hints, wallets and challenge records are preserved.
-- The account UUID remains the private owner key used by RLS; it is not a guardian role.
begin;

-- Make all existing social and purchase actions available without a guardian toggle.
-- Keep personalized_ads_disabled=true as a privacy default for this child-focused game.
insert into public.parental_settings(
  player_id,
  purchases_require_approval,
  external_links_disabled,
  social_features_disabled,
  personalized_ads_disabled,
  daily_play_limit_minutes
)
select p.id, false, false, false, true, null
from public.player_profiles p
where p.is_active = true
on conflict (player_id) do update set
  purchases_require_approval = false,
  external_links_disabled = false,
  social_features_disabled = false,
  personalized_ads_disabled = true,
  daily_play_limit_minutes = null,
  updated_at = now();

-- New and returning signed-in players receive the same no-guardian defaults.
create or replace function public.ensure_single_player_profile_secure(
  p_preferred_player_id uuid default null
) returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_email text;
  v_name text;
  v_player_id uuid;
begin
  if v_user is null then
    raise exception 'authentication_required' using errcode = '28000';
  end if;

  select email, nullif(trim(raw_user_meta_data ->> 'display_name'), '')
    into v_email, v_name
  from auth.users
  where id = v_user;

  v_name := left(coalesce(v_name, nullif(split_part(coalesce(v_email, ''), '@', 1), ''), 'اللاعب'), 40);

  insert into public.profiles(user_id, display_name)
  values (v_user, v_name)
  on conflict (user_id) do update
    set display_name = coalesce(public.profiles.display_name, excluded.display_name);

  perform 1 from public.profiles where user_id = v_user for update;

  if p_preferred_player_id is not null then
    select id into v_player_id
    from public.player_profiles
    where id = p_preferred_player_id
      and parent_user_id = v_user
      and is_active = true
    limit 1;
  end if;

  if v_player_id is null then
    select id into v_player_id
    from public.player_profiles
    where parent_user_id = v_user and is_active = true
    order by created_at asc, id asc
    limit 1;
  end if;

  if v_player_id is null then
    insert into public.player_profiles(
      parent_user_id, player_kind, display_name, age_band, is_active
    ) values (
      v_user, 'child', v_name, 'early_school', true
    ) returning id into v_player_id;
  end if;

  insert into public.parental_settings(
    player_id,
    purchases_require_approval,
    external_links_disabled,
    social_features_disabled,
    personalized_ads_disabled,
    daily_play_limit_minutes
  ) values (v_player_id, false, false, false, true, null)
  on conflict (player_id) do update set
    purchases_require_approval = false,
    external_links_disabled = false,
    social_features_disabled = false,
    personalized_ads_disabled = true,
    daily_play_limit_minutes = null,
    updated_at = now();

  return v_player_id;
end;
$$;

revoke all on function public.ensure_single_player_profile_secure(uuid)
  from public, anon;
grant execute on function public.ensure_single_player_profile_secure(uuid)
  to authenticated;

-- Friendship APIs still validate that both player profiles are active,
-- but no longer consult a guardian approval setting.
create or replace function public.alabqari_assert_social_allowed(p_player_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_player_id is null or not exists (
    select 1 from public.player_profiles p
    where p.id = p_player_id and p.is_active = true
  ) then
    raise exception 'player_not_found' using errcode = 'P0002';
  end if;
end;
$$;
revoke all on function public.alabqari_assert_social_allowed(uuid)
  from public, anon, authenticated;

-- The second hint remains account-authenticated and level-bound, but no longer
-- requires a separate guardian re-authentication step.
create or replace function public.approve_second_hint_secure(
  p_player_id uuid,
  p_level_id uuid
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_hint text;
  v_rows integer := 0;
begin
  if v_user is null then
    return jsonb_build_object('ok', false, 'code', 'auth_required');
  end if;
  if p_player_id is null or p_level_id is null or not exists (
    select 1 from public.player_profiles p
    where p.id = p_player_id
      and p.parent_user_id = v_user
      and p.is_active = true
  ) then
    return jsonb_build_object('ok', false, 'code', 'player_not_owned');
  end if;
  if not exists (
    select 1 from public.game_levels l
    join public.game_modes m on m.id = l.mode_id and m.status = 'published'
    join public.game_worlds w on w.id = m.world_id and w.status = 'published'
    where l.id = p_level_id and l.status = 'published'
  ) then
    return jsonb_build_object('ok', false, 'code', 'level_not_found');
  end if;
  if not exists (
    select 1 from public.player_hint_unlocks u
    where u.player_id = p_player_id
      and u.level_id = p_level_id
      and u.hint_index = 1
  ) then
    return jsonb_build_object('ok', false, 'code', 'first_hint_required');
  end if;

  select h.hint_two into v_hint
  from public.level_hints h
  where h.level_id = p_level_id;
  if v_hint is null or length(trim(v_hint)) = 0 then
    return jsonb_build_object('ok', false, 'code', 'hint_not_found');
  end if;

  insert into public.player_hint_unlocks(player_id, level_id, hint_index)
  values (p_player_id, p_level_id, 2)
  on conflict (player_id, level_id, hint_index) do nothing;
  get diagnostics v_rows = row_count;

  return jsonb_build_object(
    'ok', true,
    'already_unlocked', v_rows = 0,
    'hint_text', v_hint
  );
end;
$$;
revoke all on function public.approve_second_hint_secure(uuid, uuid)
  from public, anon;
grant execute on function public.approve_second_hint_secure(uuid, uuid)
  to authenticated;

-- Rename owner-read policies so database metadata no longer labels the
-- authenticated account as a guardian. The predicate is unchanged.
drop policy if exists player_hint_wallets_parent_read on public.player_hint_wallets;
drop policy if exists player_hint_wallets_owner_read on public.player_hint_wallets;
create policy player_hint_wallets_owner_read on public.player_hint_wallets
  for select to authenticated
  using (exists (
    select 1 from public.player_profiles p
    where p.id = player_id and p.parent_user_id = auth.uid()
  ));

drop policy if exists player_hint_unlocks_parent_read on public.player_hint_unlocks;
drop policy if exists player_hint_unlocks_owner_read on public.player_hint_unlocks;
create policy player_hint_unlocks_owner_read on public.player_hint_unlocks
  for select to authenticated
  using (exists (
    select 1 from public.player_profiles p
    where p.id = player_id and p.parent_user_id = auth.uid()
  ));

drop policy if exists purchases_read_parent on public.purchases;
drop policy if exists purchases_read_owner on public.purchases;
create policy purchases_read_owner on public.purchases
  for select to authenticated
  using (parent_user_id = auth.uid() or public.is_active_admin());

drop policy if exists subscriptions_read_parent on public.subscriptions;
drop policy if exists subscriptions_read_owner on public.subscriptions;
create policy subscriptions_read_owner on public.subscriptions
  for select to authenticated
  using (parent_user_id = auth.uid() or public.is_active_admin());

commit;
