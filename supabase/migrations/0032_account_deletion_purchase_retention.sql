-- AL ABQARI | Migration 0032
-- Allow verified self-service account deletion without deleting the minimal
-- purchase ledger needed for transaction reconciliation and support.
-- Player progress and profile rows still cascade with auth.users.

begin;

alter table public.purchases
  alter column parent_user_id drop not null;

alter table public.purchases
  drop constraint if exists purchases_parent_user_id_fkey;

alter table public.purchases
  add constraint purchases_parent_user_id_fkey
  foreign key (parent_user_id) references auth.users(id) on delete set null;

create or replace function public.prepare_account_deletion_before_auth_user_delete()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_active_owner_count integer;
begin
  -- Serialize owner deletions so two simultaneous requests cannot both
  -- observe two owners and leave the platform without an active owner.
  if exists (
    select 1 from public.admin_members
    where user_id = old.id
      and role = 'owner'::public.admin_role
      and is_active = true
  ) then
    perform pg_advisory_xact_lock(187312, 1);
    select count(*) into v_active_owner_count
    from public.admin_members
    where role = 'owner'::public.admin_role
      and is_active = true;
    if v_active_owner_count <= 1 then
      raise exception using
        errcode = '23514',
        message = 'transfer_owner_role_before_deleting_account';
    end if;
  end if;

  -- Keep stable processor transaction identifiers and accounting fields,
  -- but remove the account link and provider payload that may contain PII.
  update public.purchases
  set parent_user_id = null,
      provider_payload = '{}'::jsonb
  where parent_user_id = old.id;
  return old;
end;
$$;

revoke all on function public.prepare_account_deletion_before_auth_user_delete()
  from public, anon, authenticated;

drop trigger if exists prepare_account_deletion_before_auth_user_delete on auth.users;
create trigger prepare_account_deletion_before_auth_user_delete
before delete on auth.users
for each row execute function public.prepare_account_deletion_before_auth_user_delete();

comment on column public.purchases.parent_user_id is
  'Null after account deletion; retained transaction ledger rows are anonymized.';

commit;
