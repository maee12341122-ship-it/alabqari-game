-- AL ABQARI | Migration 0005
-- Row Level Security and helper functions.
-- Security-definer helpers use a fixed empty search_path and fully qualified names.

create or replace function public.is_active_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.admin_members a
    where a.user_id = (select auth.uid())
      and a.is_active = true
  );
$$;

create or replace function public.has_admin_role(allowed_roles public.admin_role[])
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.admin_members a
    where a.user_id = (select auth.uid())
      and a.is_active = true
      and a.role = any(allowed_roles)
  );
$$;

create or replace function public.owns_player(target_player_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.player_profiles p
    where p.id = target_player_id
      and p.parent_user_id = (select auth.uid())
  );
$$;

-- Profiles
alter table public.profiles enable row level security;
create policy profiles_select_self on public.profiles
for select to authenticated
using (user_id = (select auth.uid()) or public.is_active_admin());

create policy profiles_update_self on public.profiles
for update to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

-- Player profiles
alter table public.player_profiles enable row level security;
create policy player_profiles_select_owner on public.player_profiles
for select to authenticated
using (parent_user_id = (select auth.uid()) or public.is_active_admin());

create policy player_profiles_insert_owner on public.player_profiles
for insert to authenticated
with check (parent_user_id = (select auth.uid()));

create policy player_profiles_update_owner on public.player_profiles
for update to authenticated
using (parent_user_id = (select auth.uid()))
with check (parent_user_id = (select auth.uid()));

create policy player_profiles_delete_owner on public.player_profiles
for delete to authenticated
using (parent_user_id = (select auth.uid()));

-- Settings
alter table public.player_settings enable row level security;
create policy player_settings_select_owner on public.player_settings
for select to authenticated
using (public.owns_player(player_id) or public.is_active_admin());

create policy player_settings_insert_owner on public.player_settings
for insert to authenticated
with check (public.owns_player(player_id));

create policy player_settings_update_owner on public.player_settings
for update to authenticated
using (public.owns_player(player_id))
with check (public.owns_player(player_id));

alter table public.parental_settings enable row level security;
create policy parental_settings_select_owner on public.parental_settings
for select to authenticated
using (public.owns_player(player_id) or public.is_active_admin());

create policy parental_settings_insert_owner on public.parental_settings
for insert to authenticated
with check (public.owns_player(player_id));

create policy parental_settings_update_owner on public.parental_settings
for update to authenticated
using (public.owns_player(player_id))
with check (public.owns_player(player_id));

alter table public.player_devices enable row level security;
create policy player_devices_owner_all on public.player_devices
for all to authenticated
using (parent_user_id = (select auth.uid()))
with check (parent_user_id = (select auth.uid()));

-- Admin tables: only active administrators can read audit log.
alter table public.admin_members enable row level security;
create policy admin_members_read_admins on public.admin_members
for select to authenticated
using (public.is_active_admin());

alter table public.admin_audit_logs enable row level security;
create policy admin_audit_logs_read_admins on public.admin_audit_logs
for select to authenticated
using (public.is_active_admin());

-- Public game content: published content is available to guests and accounts.
alter table public.game_worlds enable row level security;
create policy game_worlds_read_published on public.game_worlds
for select to anon, authenticated
using (status = 'published' or public.is_active_admin());

create policy game_worlds_admin_manage on public.game_worlds
for all to authenticated
using (public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]))
with check (public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]));

alter table public.game_modes enable row level security;
create policy game_modes_read_published on public.game_modes
for select to anon, authenticated
using (
  status = 'published'
  and exists (
    select 1 from public.game_worlds w
    where w.id = world_id and w.status = 'published'
  )
  or public.is_active_admin()
);

create policy game_modes_admin_manage on public.game_modes
for all to authenticated
using (public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]))
with check (public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]));

alter table public.game_levels enable row level security;
create policy game_levels_read_published on public.game_levels
for select to anon, authenticated
using (
  status = 'published'
  and exists (
    select 1
    from public.game_modes m
    join public.game_worlds w on w.id = m.world_id
    where m.id = mode_id and m.status = 'published' and w.status = 'published'
  )
  or public.is_active_admin()
);

create policy game_levels_admin_manage on public.game_levels
for all to authenticated
using (public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]))
with check (public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]));

alter table public.level_content enable row level security;
create policy level_content_read_published on public.level_content
for select to anon, authenticated
using (
  exists (
    select 1 from public.game_levels l
    where l.id = level_id and l.status = 'published'
  )
  or public.is_active_admin()
);

create policy level_content_admin_manage on public.level_content
for all to authenticated
using (public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]))
with check (public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]));

alter table public.content_versions enable row level security;
create policy content_versions_read_admins on public.content_versions
for select to authenticated
using (public.is_active_admin());

create policy content_versions_admin_manage on public.content_versions
for all to authenticated
using (public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]))
with check (public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]));

-- Player progress: owner can read. Writes intentionally server-only.
alter table public.player_progress enable row level security;
create policy player_progress_read_owner on public.player_progress
for select to authenticated
using (public.owns_player(player_id) or public.is_active_admin());

alter table public.level_attempts enable row level security;
create policy level_attempts_read_owner on public.level_attempts
for select to authenticated
using (public.owns_player(player_id) or public.is_active_admin());

alter table public.achievements enable row level security;
create policy achievements_read_published on public.achievements
for select to anon, authenticated
using (status = 'published' or public.is_active_admin());

create policy achievements_admin_manage on public.achievements
for all to authenticated
using (public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]))
with check (public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]));

alter table public.player_achievements enable row level security;
create policy player_achievements_read_owner on public.player_achievements
for select to authenticated
using (public.owns_player(player_id) or public.is_active_admin());

alter table public.daily_challenges enable row level security;
create policy daily_challenges_read_published on public.daily_challenges
for select to anon, authenticated
using (status = 'published' or public.is_active_admin());

create policy daily_challenges_admin_manage on public.daily_challenges
for all to authenticated
using (public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]))
with check (public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]));

alter table public.challenge_results enable row level security;
create policy challenge_results_read_owner on public.challenge_results
for select to authenticated
using (public.owns_player(player_id) or public.is_active_admin());

-- Economy and commerce: read-only ownership visibility; mutations via trusted backend.
alter table public.player_wallets enable row level security;
create policy player_wallets_read_owner on public.player_wallets
for select to authenticated
using (public.owns_player(player_id) or public.is_active_admin());

alter table public.wallet_transactions enable row level security;
create policy wallet_transactions_read_owner on public.wallet_transactions
for select to authenticated
using (public.owns_player(player_id) or public.is_active_admin());

alter table public.store_products enable row level security;
create policy store_products_read_active on public.store_products
for select to anon, authenticated
using (is_active = true or public.is_active_admin());

create policy store_products_admin_manage on public.store_products
for all to authenticated
using (public.has_admin_role(array['owner','admin']::public.admin_role[]))
with check (public.has_admin_role(array['owner','admin']::public.admin_role[]));

alter table public.purchases enable row level security;
create policy purchases_read_parent on public.purchases
for select to authenticated
using (parent_user_id = (select auth.uid()) or public.is_active_admin());

alter table public.subscriptions enable row level security;
create policy subscriptions_read_parent on public.subscriptions
for select to authenticated
using (parent_user_id = (select auth.uid()) or public.is_active_admin());

-- Revoke direct mutation rights for sensitive tables from client roles.
revoke insert, update, delete on public.player_progress from anon, authenticated;
revoke insert, update, delete on public.level_attempts from anon, authenticated;
revoke insert, update, delete on public.player_achievements from anon, authenticated;
revoke insert, update, delete on public.challenge_results from anon, authenticated;
revoke insert, update, delete on public.player_wallets from anon, authenticated;
revoke insert, update, delete on public.wallet_transactions from anon, authenticated;
revoke insert, update, delete on public.purchases from anon, authenticated;
revoke insert, update, delete on public.subscriptions from anon, authenticated;
revoke insert, update, delete on public.admin_members from anon, authenticated;
revoke insert, update, delete on public.admin_audit_logs from anon, authenticated;

-- Client can read only its own records; writes to profile settings remain constrained by RLS.
grant select on all tables in schema public to anon, authenticated;
grant insert, update, delete on
  public.player_profiles, public.player_settings, public.parental_settings, public.player_devices
to authenticated;
grant update on public.profiles to authenticated;
