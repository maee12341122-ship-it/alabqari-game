-- AL ABQARI | Migration 0043
-- Include the actual foreign-key identifiers used by level_content and
-- related admin-managed tables in the audit trail. Existing audit rows remain
-- untouched; new rows receive the correct entity_id.

create or replace function public.audit_admin_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row jsonb;
  v_id text;
begin
  if tg_op = 'DELETE' then
    v_row := to_jsonb(old);
  else
    v_row := to_jsonb(new);
  end if;

  v_id := coalesce(
    v_row ->> 'id',
    v_row ->> 'level_id',
    v_row ->> 'world_id',
    v_row ->> 'player_id',
    v_row ->> 'user_id',
    v_row ->> 'code',
    v_row ->> 'slug',
    v_row ->> 'product_key'
  );

  insert into public.admin_audit_logs(actor_user_id, action, entity_type, entity_id, details)
  values (
    auth.uid(),
    lower(tg_op),
    tg_table_name,
    v_id,
    jsonb_build_object(
      'status', v_row ->> 'status',
      'title_ar', v_row ->> 'title_ar',
      'level_number', v_row ->> 'level_number',
      'world_slug', v_row ->> 'world_slug'
    )
  );

  if tg_op = 'DELETE' then return old; end if;
  return new;
end;
$$;

revoke all on function public.audit_admin_change() from public, anon, authenticated;
