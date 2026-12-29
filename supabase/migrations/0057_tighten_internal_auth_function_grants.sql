-- AL ABQARI 0057: tighten internal SECURITY DEFINER function grants.
-- Trigger functions do not need direct RPC EXECUTE grants. Ownership/admin
-- predicates remain executable by authenticated users for RLS evaluation;
-- is_active_admin() remains public because published-content policies use it
-- for anonymous reads. Existing policy predicates are unchanged.

begin;

-- Internal trigger entry points: only the database owner should invoke them
-- directly. PostgreSQL trigger execution continues to work after this revoke.
revoke all on function public.apply_friend_challenge_result()
  from public, anon, authenticated;
revoke all on function public.apply_level_engagement()
  from public, anon, authenticated;
revoke all on function public.bootstrap_player_profile()
  from public, anon, authenticated;
revoke all on function public.handle_new_auth_user()
  from public, anon, authenticated;
revoke all on function public.seed_level_hints_for_new_content()
  from public, anon, authenticated;

-- RLS-only predicates. Keep authenticated execution for RLS policies and
-- nested SECURITY DEFINER RPCs; anonymous clients do not use these predicates.
revoke all on function public.has_admin_role(public.admin_role[])
  from public, anon;
grant execute on function public.has_admin_role(public.admin_role[])
  to authenticated;

revoke all on function public.owns_player(uuid)
  from public, anon;
grant execute on function public.owns_player(uuid)
  to authenticated;

-- RLS performance: evaluate auth.uid() once per statement, not once per row.
drop policy if exists player_hint_unlocks_owner_read on public.player_hint_unlocks;
create policy player_hint_unlocks_owner_read on public.player_hint_unlocks
  for select to authenticated
  using (exists (
    select 1 from public.player_profiles p
    where p.id = player_hint_unlocks.player_id
      and p.parent_user_id = (select auth.uid())
  ));

drop policy if exists player_hint_wallets_owner_read on public.player_hint_wallets;
create policy player_hint_wallets_owner_read on public.player_hint_wallets
  for select to authenticated
  using (exists (
    select 1 from public.player_profiles p
    where p.id = player_hint_wallets.player_id
      and p.parent_user_id = (select auth.uid())
  ));

drop policy if exists purchases_read_owner on public.purchases;
create policy purchases_read_owner on public.purchases
  for select to authenticated
  using ((parent_user_id = (select auth.uid())) or is_active_admin());

drop policy if exists subscriptions_read_owner on public.subscriptions;
create policy subscriptions_read_owner on public.subscriptions
  for select to authenticated
  using ((parent_user_id = (select auth.uid())) or is_active_admin());

commit;
