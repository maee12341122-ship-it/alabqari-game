-- AL ABQARI | Migration 0009
-- Audit content and commerce administration changes.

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
  v_id := coalesce(v_row ->> 'id', v_row ->> 'code', v_row ->> 'slug', v_row ->> 'product_key');
  insert into public.admin_audit_logs(actor_user_id, action, entity_type, entity_id, details)
  values (
    auth.uid(),
    lower(tg_op),
    tg_table_name,
    v_id,
    jsonb_build_object('status', v_row ->> 'status', 'title_ar', v_row ->> 'title_ar')
  );
  if tg_op = 'DELETE' then return old; end if;
  return new;
end;
$$;

revoke all on function public.audit_admin_change() from public, anon, authenticated;

create trigger audit_game_worlds
after insert or update or delete on public.game_worlds
for each row execute function public.audit_admin_change();
create trigger audit_game_modes
after insert or update or delete on public.game_modes
for each row execute function public.audit_admin_change();
create trigger audit_game_levels
after insert or update or delete on public.game_levels
for each row execute function public.audit_admin_change();
create trigger audit_level_content
after insert or update or delete on public.level_content
for each row execute function public.audit_admin_change();
create trigger audit_achievements
after insert or update or delete on public.achievements
for each row execute function public.audit_admin_change();
create trigger audit_daily_challenges
after insert or update or delete on public.daily_challenges
for each row execute function public.audit_admin_change();
create trigger audit_store_products
after insert or update or delete on public.store_products
for each row execute function public.audit_admin_change();
create trigger audit_subscriptions
 after insert or update or delete on public.subscriptions
for each row execute function public.audit_admin_change();
