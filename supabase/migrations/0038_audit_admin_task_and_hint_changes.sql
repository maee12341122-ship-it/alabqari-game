-- AL ABQARI | Migration 0038
-- Audit direct Admin changes to task definitions and level hint content.
-- Existing worlds, modes, levels, content, achievements, daily challenges and
-- store products already use audit_admin_change() from migration 0009.

do $$
begin
  if to_regclass('public.task_definitions') is not null
    and not exists (
      select 1 from pg_trigger
      where tgname='audit_task_definitions'
        and tgrelid='public.task_definitions'::regclass
        and not tgisinternal
    ) then
    create trigger audit_task_definitions
      after insert or update or delete on public.task_definitions
      for each row execute function public.audit_admin_change();
  end if;

  if to_regclass('public.level_hints') is not null
    and not exists (
      select 1 from pg_trigger
      where tgname='audit_level_hints'
        and tgrelid='public.level_hints'::regclass
        and not tgisinternal
    ) then
    create trigger audit_level_hints
      after insert or update or delete on public.level_hints
      for each row execute function public.audit_admin_change();
  end if;
end;
$$;
