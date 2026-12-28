-- AL ABQARI | In-app notifications only (Supabase Realtime).
-- Preserve player_notifications and all existing inbox history. Stop creating
-- Firebase push-delivery jobs for future notifications.

begin;

drop trigger if exists player_notifications_enqueue_push
  on public.player_notifications;

-- Supabase Realtime must publish inbox inserts/updates for connected clients.
do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'player_notifications'
  ) then
    alter publication supabase_realtime
      add table public.player_notifications;
  end if;
end;
$$;

update public.player_push_deliveries
set status = 'skipped',
    locked_until = null,
    last_error_code = 'push_delivery_disabled_in_app_only_mode',
    updated_at = now()
where status in ('pending', 'sending');

commit;
