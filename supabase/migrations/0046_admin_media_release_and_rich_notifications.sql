-- AL ABQARI | Migration 0046
-- Admin media library, scheduled content publishing, and image-enabled inbox campaigns.
-- Does not delete or rewrite player progress, level IDs, worlds, or existing notification records.

begin;

-- Approved game art is stored separately from the private working-assets bucket.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'alabqari-public-media',
  'alabqari-public-media',
  true,
  10485760,
  array['image/png','image/jpeg','image/webp','image/gif','audio/mpeg','audio/ogg','audio/wav']
)
on conflict (id) do update set
  public = true,
  file_size_limit = 10485760,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists alabqari_public_media_read on storage.objects;
create policy alabqari_public_media_read
on storage.objects for select to anon, authenticated
using (bucket_id = 'alabqari-public-media');

drop policy if exists alabqari_public_media_insert on storage.objects;
create policy alabqari_public_media_insert
on storage.objects for insert to authenticated
with check (
  bucket_id = 'alabqari-public-media'
  and public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[])
);

drop policy if exists alabqari_public_media_update on storage.objects;
create policy alabqari_public_media_update
on storage.objects for update to authenticated
using (
  bucket_id = 'alabqari-public-media'
  and public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[])
)
with check (
  bucket_id = 'alabqari-public-media'
  and public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[])
);

drop policy if exists alabqari_public_media_delete on storage.objects;
create policy alabqari_public_media_delete
on storage.objects for delete to authenticated
using (
  bucket_id = 'alabqari-public-media'
  and public.has_admin_role(array['owner','admin']::public.admin_role[])
);

create table if not exists public.admin_media_assets (
  id uuid primary key default gen_random_uuid(),
  bucket_id text not null default 'alabqari-public-media'
    check (bucket_id = 'alabqari-public-media'),
  object_path text not null,
  file_name text not null check (char_length(file_name) between 1 and 240),
  category text not null check (category in (
    'world-covers','characters','level-images','backgrounds','banners','icons','audio','other'
  )),
  mime_type text not null check (mime_type in (
    'image/png','image/jpeg','image/webp','image/gif','audio/mpeg','audio/ogg','audio/wav'
  )),
  file_size bigint not null check (file_size between 1 and 10485760),
  alt_text text check (alt_text is null or char_length(alt_text) <= 240),
  status text not null default 'active' check (status in ('active','archived')),
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(bucket_id, object_path)
);
create index if not exists admin_media_assets_category_created_idx
  on public.admin_media_assets(category, created_at desc);
create index if not exists admin_media_assets_status_idx
  on public.admin_media_assets(status, created_at desc);
alter table public.admin_media_assets enable row level security;
revoke all on public.admin_media_assets from anon, authenticated;
grant select, insert, delete on public.admin_media_assets to authenticated;
grant update(status,alt_text) on public.admin_media_assets to authenticated;
create policy admin_media_assets_read on public.admin_media_assets
  for select to authenticated
  using (public.has_admin_role(array['owner','admin','content_editor','analyst','support']::public.admin_role[]));
create policy admin_media_assets_insert on public.admin_media_assets
  for insert to authenticated
  with check (
    created_by = (select auth.uid())
    and public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[])
  );
create policy admin_media_assets_update on public.admin_media_assets
  for update to authenticated
  using (public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]))
  with check (public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]));
create policy admin_media_assets_delete on public.admin_media_assets
  for delete to authenticated
  using (public.has_admin_role(array['owner','admin']::public.admin_role[]));

drop trigger if exists admin_media_assets_set_updated_at on public.admin_media_assets;
create trigger admin_media_assets_set_updated_at
before update on public.admin_media_assets
for each row execute function public.set_updated_at();

-- Release queue only changes the publication state of existing content entities.
-- It never deletes a level or changes a level/world identifier.
create table if not exists public.admin_release_items (
  id uuid primary key default gen_random_uuid(),
  title_ar text not null check (char_length(trim(title_ar)) between 2 and 120),
  notes text check (notes is null or char_length(notes) <= 1000),
  target_type text not null check (target_type in ('world','mode','level')),
  target_id uuid not null,
  target_status text not null check (target_status in ('published','draft')),
  scheduled_at timestamptz not null,
  status text not null default 'scheduled'
    check (status in ('scheduled','completed','failed','cancelled')),
  error_code text,
  created_by uuid not null references auth.users(id) on delete restrict,
  processed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists admin_release_items_due_idx
  on public.admin_release_items(status, scheduled_at, created_at)
  where status = 'scheduled';
create index if not exists admin_release_items_target_idx
  on public.admin_release_items(target_type, target_id, created_at desc);
alter table public.admin_release_items enable row level security;
revoke all on public.admin_release_items from anon, authenticated;
grant select, insert on public.admin_release_items to authenticated;
grant update(status) on public.admin_release_items to authenticated;
create policy admin_release_items_read on public.admin_release_items
  for select to authenticated
  using (public.has_admin_role(array['owner','admin','content_editor','analyst']::public.admin_role[]));
create policy admin_release_items_insert on public.admin_release_items
  for insert to authenticated
  with check (
    created_by = (select auth.uid())
    and public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[])
  );
create policy admin_release_items_update on public.admin_release_items
  for update to authenticated
  using (
    status='scheduled'
    and public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[])
  )
  with check (
    status='cancelled'
    and public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[])
  );

drop trigger if exists admin_release_items_set_updated_at on public.admin_release_items;
create trigger admin_release_items_set_updated_at
before update on public.admin_release_items
for each row execute function public.set_updated_at();

-- Keep a durable audit trail for media changes and release scheduling/cancellation.
create or replace function public.admin_audit_control_plane_mutation()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row jsonb;
  v_actor uuid;
  v_action text;
  v_entity_type text;
  v_entity_id text;
  v_details jsonb;
begin
  if tg_op = 'DELETE' then
    v_row := to_jsonb(old);
  else
    v_row := to_jsonb(new);
  end if;
  v_actor := auth.uid();
  v_entity_id := v_row ->> 'id';

  if tg_table_name = 'admin_media_assets' then
    v_entity_type := 'admin_media_asset';
    v_action := case tg_op
      when 'INSERT' then 'media.created'
      when 'UPDATE' then 'media.updated'
      else 'media.deleted'
    end;
    v_details := jsonb_build_object(
      'file_name',v_row ->> 'file_name',
      'object_path',v_row ->> 'object_path',
      'category',v_row ->> 'category',
      'mime_type',v_row ->> 'mime_type',
      'file_size',v_row ->> 'file_size',
      'status',v_row ->> 'status'
    );
  elsif tg_table_name = 'admin_release_items' then
    v_entity_type := 'admin_release_item';
    if tg_op = 'INSERT' then
      v_action := 'release.scheduled';
      v_details := jsonb_build_object(
        'title_ar',v_row ->> 'title_ar',
        'target_type',v_row ->> 'target_type',
        'target_id',v_row ->> 'target_id',
        'target_status',v_row ->> 'target_status',
        'scheduled_at',v_row ->> 'scheduled_at'
      );
      v_actor := coalesce(v_actor, nullif(v_row ->> 'created_by','')::uuid);
    elsif tg_op = 'UPDATE' and (new.status is distinct from old.status) and new.status = 'cancelled' then
      v_action := 'release.cancelled';
      v_details := jsonb_build_object(
        'title_ar',new.title_ar,
        'target_type',new.target_type,
        'target_id',new.target_id,
        'target_status',new.target_status,
        'scheduled_at',new.scheduled_at
      );
    else
      return new;
    end if;
  else
    if tg_op = 'DELETE' then return old; end if;
    return new;
  end if;

  insert into public.admin_audit_logs(actor_user_id,action,entity_type,entity_id,details)
  values(v_actor,v_action,v_entity_type,v_entity_id,coalesce(v_details,'{}'::jsonb));
  if tg_op = 'DELETE' then return old; end if;
  return new;
end;
$$;
revoke all on function public.admin_audit_control_plane_mutation() from public,anon,authenticated;

drop trigger if exists admin_media_assets_audit on public.admin_media_assets;
create trigger admin_media_assets_audit
after insert or update or delete on public.admin_media_assets
for each row execute function public.admin_audit_control_plane_mutation();

drop trigger if exists admin_release_items_audit on public.admin_release_items;
create trigger admin_release_items_audit
after insert or update of status on public.admin_release_items
for each row execute function public.admin_audit_control_plane_mutation();

-- Manual world publishing uses one transaction so its world/mode chain cannot be half-updated.
create or replace function public.admin_set_world_publication(
  p_world_id uuid,
  p_status text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_world public.game_worlds%rowtype;
begin
  if v_user is null or not public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[]) then
    raise exception 'admin_permission_required' using errcode='42501';
  end if;
  if p_status not in ('published','draft') then
    raise exception 'invalid_content_status' using errcode='22023';
  end if;
  select * into v_world from public.game_worlds where id=p_world_id for update;
  if not found then raise exception 'world_not_found' using errcode='P0002'; end if;

  if p_status='draft' then
    if exists(select 1 from public.game_modes m where m.world_id=p_world_id and m.status='published')
       or exists(
         select 1 from public.game_levels l
         join public.game_modes m on m.id=l.mode_id
         where m.world_id=p_world_id and l.status='published'
       ) then
      raise exception 'world_has_published_children' using errcode='22023';
    end if;
  end if;

  update public.game_worlds set status=p_status::public.content_status where id=p_world_id;
  if p_status='published' then
    -- Publish draft modes with the world, but preserve intentionally archived modes.
    update public.game_modes set status='published'::public.content_status
    where world_id=p_world_id and status='draft'::public.content_status;
  end if;
  insert into public.admin_audit_logs(actor_user_id,action,entity_type,entity_id,details)
  values(v_user,'world.publication.changed','game_world',p_world_id::text,
    jsonb_build_object('old_status',v_world.status,'new_status',p_status));
  return jsonb_build_object('ok',true,'world_id',p_world_id,'status',p_status);
end;
$$;
revoke all on function public.admin_set_world_publication(uuid,text) from public,anon;
grant execute on function public.admin_set_world_publication(uuid,text) to authenticated;

-- Admin notifications may now include an optional, public game-media image.
alter table public.admin_notification_jobs
  add column if not exists image_url text;
alter table public.player_notifications
  add column if not exists image_url text;

alter table public.admin_notification_jobs
  drop constraint if exists admin_notification_jobs_image_url_https;
alter table public.admin_notification_jobs
  add constraint admin_notification_jobs_image_url_https
  check (image_url is null or (char_length(image_url) <= 2048 and image_url ~ '^https://'));
alter table public.player_notifications
  drop constraint if exists player_notifications_image_url_https;
alter table public.player_notifications
  add constraint player_notifications_image_url_https
  check (image_url is null or (char_length(image_url) <= 2048 and image_url ~ '^https://'));

-- Replace the previous signature so there is one unambiguous RPC contract.
drop function if exists public.admin_schedule_notification_job(uuid,text,text,text,uuid[],timestamptz,uuid);
create or replace function public.admin_schedule_notification_job(
  p_actor_user_id uuid,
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
  v_selected_ids uuid[] := '{}'::uuid[];
  v_job public.admin_notification_jobs%rowtype;
  v_active_count integer;
begin
  if not exists (
    select 1 from public.admin_members a
    where a.user_id=p_actor_user_id and a.is_active=true
      and a.role in ('owner','admin')
  ) then
    raise exception 'admin_permission_required' using errcode='42501';
  end if;
  if p_request_id is null then
    raise exception 'invalid_notification_request' using errcode='22023';
  end if;

  select * into v_job from public.admin_notification_jobs
  where created_by=p_actor_user_id and request_id=p_request_id;
  if found then
    return jsonb_build_object(
      'already_exists',true,
      'job',jsonb_build_object(
        'id',v_job.id,'title_ar',v_job.title_ar,'body_ar',v_job.body_ar,
        'audience',v_job.audience,'scheduled_at',v_job.scheduled_at,
        'status',v_job.status,'created_at',v_job.created_at,'image_url',v_job.image_url
      )
    );
  end if;

  select coalesce(array_agg(distinct selected.id order by selected.id), '{}'::uuid[])
    into v_selected_ids
  from unnest(coalesce(p_selected_player_ids, '{}'::uuid[])) as selected(id);

  if length(trim(coalesce(p_title_ar,''))) not between 1 and 100
    or length(trim(coalesce(p_body_ar,''))) not between 1 and 1000
    or p_audience is null or p_audience not in ('all_active','selected')
    or p_scheduled_at is null
    or p_scheduled_at < now() - interval '1 minute'
    or p_scheduled_at > now() + interval '365 days'
    or cardinality(v_selected_ids) > 1000
    or (p_image_url is not null and (char_length(p_image_url) > 2048 or p_image_url !~ '^https://')) then
    raise exception 'invalid_notification_request' using errcode='22023';
  end if;

  if p_audience='selected' then
    select count(distinct id)::integer into v_active_count
    from public.player_profiles
    where is_active=true and id=any(v_selected_ids);
    if cardinality(v_selected_ids)=0 or v_active_count <> cardinality(v_selected_ids) then
      raise exception 'selected_players_invalid_or_inactive' using errcode='22023';
    end if;
  else
    v_selected_ids := '{}'::uuid[];
  end if;

  insert into public.admin_notification_jobs(
    created_by,request_id,title_ar,body_ar,audience,selected_player_ids,scheduled_at,status,image_url
  ) values (
    p_actor_user_id,p_request_id,trim(p_title_ar),trim(p_body_ar),p_audience,
    v_selected_ids,p_scheduled_at,'queued',nullif(trim(p_image_url),'')
  )
  on conflict(created_by,request_id) do nothing
  returning * into v_job;

  if v_job.id is null then
    select * into v_job from public.admin_notification_jobs
    where created_by=p_actor_user_id and request_id=p_request_id;
    return jsonb_build_object(
      'already_exists',true,
      'job',jsonb_build_object(
        'id',v_job.id,'title_ar',v_job.title_ar,'body_ar',v_job.body_ar,
        'audience',v_job.audience,'scheduled_at',v_job.scheduled_at,
        'status',v_job.status,'created_at',v_job.created_at,'image_url',v_job.image_url
      )
    );
  end if;

  insert into public.admin_audit_logs(actor_user_id,action,entity_type,entity_id,details)
  values(p_actor_user_id,'notification.scheduled','admin_notification_job',v_job.id::text,
    jsonb_build_object(
      'audience',v_job.audience,'scheduled_at',v_job.scheduled_at,
      'image_attached',v_job.image_url is not null,
      'recipient_selection_count',case when v_job.audience='selected' then cardinality(v_selected_ids) else null end,
      'request_id',p_request_id
    ));

  return jsonb_build_object(
    'already_exists',false,
    'job',jsonb_build_object(
      'id',v_job.id,'title_ar',v_job.title_ar,'body_ar',v_job.body_ar,
      'audience',v_job.audience,'scheduled_at',v_job.scheduled_at,
      'status',v_job.status,'created_at',v_job.created_at,'image_url',v_job.image_url
    )
  );
end;
$$;
revoke all on function public.admin_schedule_notification_job(uuid,text,text,text,uuid[],timestamptz,uuid,text)
  from public,anon,authenticated;
grant execute on function public.admin_schedule_notification_job(uuid,text,text,text,uuid[],timestamptz,uuid,text)
  to service_role;

-- Carry the campaign image into each player's inbox entry. The existing unique
-- key keeps scheduled-job expansion idempotent.
create or replace function public.dispatch_due_admin_notification_jobs(p_limit integer default 20)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_job public.admin_notification_jobs%rowtype;
  v_added integer;
  v_total integer := 0;
begin
  if p_limit < 1 or p_limit > 100 then
    raise exception 'invalid_dispatch_limit' using errcode='22023';
  end if;
  for v_job in
    select * from public.admin_notification_jobs
    where status='queued' and scheduled_at <= now()
    order by scheduled_at, created_at
    limit p_limit
    for update skip locked
  loop
    begin
      if v_job.audience='all_active' then
        insert into public.player_notifications(job_id,player_id,title_ar,body_ar,image_url)
        select v_job.id,p.id,v_job.title_ar,v_job.body_ar,v_job.image_url
        from public.player_profiles p
        where p.is_active=true
        on conflict(job_id,player_id) do nothing;
      else
        insert into public.player_notifications(job_id,player_id,title_ar,body_ar,image_url)
        select v_job.id,p.id,v_job.title_ar,v_job.body_ar,v_job.image_url
        from public.player_profiles p
        where p.is_active=true and p.id=any(v_job.selected_player_ids)
        on conflict(job_id,player_id) do nothing;
      end if;
      get diagnostics v_added = row_count;
      update public.admin_notification_jobs
      set status='sent', sent_at=now(), recipient_count=recipient_count+v_added, error_code=null
      where id=v_job.id;
      v_total := v_total + 1;
    exception when others then
      update public.admin_notification_jobs
      set status='failed', error_code='dispatch_failed'
      where id=v_job.id;
    end;
  end loop;
  return v_total;
end;
$$;
revoke all on function public.dispatch_due_admin_notification_jobs(integer) from public, anon, authenticated;
grant execute on function public.dispatch_due_admin_notification_jobs(integer) to service_role;

-- Atomic, service-role-only publisher for scheduled world/mode/level status changes.
create or replace function public.admin_process_due_releases(p_limit integer default 25)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_item public.admin_release_items%rowtype;
  v_updated integer;
  v_processed integer := 0;
begin
  if coalesce(auth.role(), '') <> 'service_role' then
    raise exception 'service_role_required' using errcode='42501';
  end if;
  if p_limit is null or p_limit < 1 or p_limit > 100 then
    raise exception 'invalid_release_limit' using errcode='22023';
  end if;

  for v_item in
    select * from public.admin_release_items
    where status='scheduled' and scheduled_at <= now()
    order by scheduled_at,created_at
    limit p_limit
    for update skip locked
  loop
    begin
      if v_item.target_type='world' then
        if v_item.target_status='draft' and (
          exists (select 1 from public.game_modes m
            where m.world_id=v_item.target_id and m.status='published')
          or exists (select 1 from public.game_levels l
            join public.game_modes m on m.id=l.mode_id
            where m.world_id=v_item.target_id and l.status='published')
        ) then raise exception 'world_has_published_children'; end if;
        update public.game_worlds set status=v_item.target_status::public.content_status
          where id=v_item.target_id;
        if v_item.target_status='published' then
          update public.game_modes set status='published'::public.content_status
          where world_id=v_item.target_id;
        end if;
      elsif v_item.target_type='mode' then
        if v_item.target_status='published' and not exists (
          select 1 from public.game_modes m join public.game_worlds w on w.id=m.world_id
          where m.id=v_item.target_id and w.status='published'
        ) then raise exception 'parent_world_not_published'; end if;
        if v_item.target_status='draft' and exists (
          select 1 from public.game_levels l
          where l.mode_id=v_item.target_id and l.status='published'
        ) then raise exception 'mode_has_published_levels'; end if;
        update public.game_modes set status=v_item.target_status::public.content_status
          where id=v_item.target_id;
      elsif v_item.target_type='level' then
        if v_item.target_status='published' and not exists (
          select 1 from public.game_levels l
          join public.game_modes m on m.id=l.mode_id
          join public.game_worlds w on w.id=m.world_id
          join public.level_content c on c.level_id=l.id
          where l.id=v_item.target_id and m.status='published' and w.status='published'
        ) then raise exception 'level_missing_content_or_published_parent'; end if;
        update public.game_levels
          set status=v_item.target_status::public.content_status,
              published_at=case when v_item.target_status='published' then coalesce(published_at,now()) else published_at end,
              updated_at=now()
          where id=v_item.target_id;
      end if;
      get diagnostics v_updated = row_count;
      if v_updated <> 1 then raise exception 'release_target_not_found'; end if;

      update public.admin_release_items
      set status='completed',processed_at=now(),error_code=null,updated_at=now()
      where id=v_item.id;
      insert into public.admin_audit_logs(actor_user_id,action,entity_type,entity_id,details)
      values(v_item.created_by,'content.release.applied',v_item.target_type,v_item.target_id::text,
        jsonb_build_object('release_id',v_item.id,'target_status',v_item.target_status,
          'scheduled_at',v_item.scheduled_at,'title_ar',v_item.title_ar));
      v_processed := v_processed + 1;
    exception when others then
      update public.admin_release_items
      set status='failed',processed_at=now(),error_code=left(sqlerrm,180),updated_at=now()
      where id=v_item.id;
      insert into public.admin_audit_logs(actor_user_id,action,entity_type,entity_id,details)
      values(v_item.created_by,'content.release.failed',v_item.target_type,v_item.target_id::text,
        jsonb_build_object('release_id',v_item.id,'error_code',left(sqlerrm,180)));
    end;
  end loop;
  return v_processed;
end;
$$;
revoke all on function public.admin_process_due_releases(integer) from public,anon,authenticated;
grant execute on function public.admin_process_due_releases(integer) to service_role;

-- Include the optional image URL in the authenticated player inbox RPC.
create or replace function public.alabqari_notifications(p_player_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_user uuid;
begin
  v_user:=public.alabqari_assert_owned_player(p_player_id);
  return jsonb_build_object('ok',true,'notifications',coalesce((
    select jsonb_agg(x.payload order by x.created_at desc) from (
      select n.id,n.title_ar,n.body_ar,n.image_url,n.created_at,n.read_at,
        jsonb_build_object('id',n.id,'title_ar',n.title_ar,'body_ar',n.body_ar,
          'image_url',n.image_url,'created_at',n.created_at,'read_at',n.read_at) as payload
      from public.player_notifications n
      where n.player_id=p_player_id order by n.created_at desc limit 100
    ) x
  ),'[]'::jsonb));
end;
$$;
revoke all on function public.alabqari_notifications(uuid) from public,anon;
grant execute on function public.alabqari_notifications(uuid) to authenticated;


-- Extend the device queue payload so Firebase can display rich image pushes.
drop function if exists public.claim_due_player_push_deliveries(integer);
create function public.claim_due_player_push_deliveries(p_limit integer default 20)
returns table(
  delivery_id uuid,
  notification_id uuid,
  player_id uuid,
  device_registration_id uuid,
  device_identifier text,
  identifier_kind text,
  platform text,
  title_ar text,
  body_ar text,
  image_url text
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if coalesce(auth.role(), '') <> 'service_role' then
    raise exception 'service_role_required' using errcode='42501';
  end if;
  if p_limit is null or p_limit < 1 or p_limit > 100 then
    raise exception 'invalid_claim_limit' using errcode='22023';
  end if;
  update public.player_push_deliveries d
  set status='skipped',locked_until=null,last_error_code='device_unregistered',updated_at=now()
  from public.player_push_devices pd
  where d.device_registration_id=pd.id and pd.is_active=false
    and d.status in ('pending','sending');
  return query
  with due as (
    select d.id
    from public.player_push_deliveries d
    join public.player_push_devices pd on pd.id=d.device_registration_id and pd.is_active=true
    where d.attempt_count < 12
      and (
        (d.status='pending' and d.next_attempt_at <= now())
        or (d.status='sending' and d.locked_until <= now())
      )
    order by d.next_attempt_at,d.created_at
    limit p_limit
    for update of d skip locked
  ), claimed as (
    update public.player_push_deliveries d
    set status='sending',attempt_count=d.attempt_count+1,
        locked_until=now()+interval '2 minutes',updated_at=now()
    from due
    where d.id=due.id
    returning d.id,d.notification_id,d.player_id,d.device_registration_id
  )
  select c.id,c.notification_id,c.player_id,pd.id,
    coalesce(pd.fcm_fid,pd.fcm_token),
    case when pd.fcm_fid is not null then 'fid' else 'token' end,
    pd.platform,n.title_ar,n.body_ar,n.image_url
  from claimed c
  join public.player_notifications n on n.id=c.notification_id
  join public.player_push_devices pd on pd.id=c.device_registration_id and pd.is_active=true;
end;
$$;
revoke all on function public.claim_due_player_push_deliveries(integer) from public,anon,authenticated;
grant execute on function public.claim_due_player_push_deliveries(integer) to service_role;


-- Owner-only administration team management. Direct table writes stay revoked.
create or replace function public.admin_manage_member(
  p_target_user_id uuid,
  p_role public.admin_role,
  p_is_active boolean
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := auth.uid();
  v_old public.admin_members%rowtype;
  v_exists boolean := false;
  v_active_owners integer;
begin
  if v_actor is null or not public.has_admin_role(array['owner']::public.admin_role[]) then
    raise exception 'owner_permission_required' using errcode='42501';
  end if;
  -- Serialize membership writes so two concurrent changes cannot remove all active owners.
  perform pg_catalog.pg_advisory_xact_lock(4711052701);
  if p_target_user_id is null or p_role is null or p_is_active is null then
    raise exception 'invalid_admin_member' using errcode='22023';
  end if;

  select * into v_old
  from public.admin_members
  where user_id=p_target_user_id
  for update;
  v_exists := found;

  if v_exists and v_old.role='owner'::public.admin_role
    and (p_role <> 'owner'::public.admin_role or not p_is_active) then
    select count(*)::integer into v_active_owners
    from public.admin_members
    where role='owner'::public.admin_role and is_active=true;
    if v_active_owners <= 1 then
      raise exception 'cannot_disable_last_active_owner' using errcode='22023';
    end if;
  end if;

  insert into public.admin_members(user_id,role,is_active)
  values(p_target_user_id,p_role,p_is_active)
  on conflict(user_id) do update
  set role=excluded.role,is_active=excluded.is_active;

  insert into public.admin_audit_logs(actor_user_id,action,entity_type,entity_id,details)
  values(v_actor,case when v_exists then 'admin.member.updated' else 'admin.member.created' end,
    'admin_member',p_target_user_id::text,
    jsonb_build_object(
      'old_role',case when v_exists then v_old.role::text else null end,
      'new_role',p_role::text,
      'old_is_active',case when v_exists then v_old.is_active else null end,
      'new_is_active',p_is_active
    ));

  return jsonb_build_object('ok',true,'user_id',p_target_user_id,'role',p_role,'is_active',p_is_active);
end;
$$;
revoke all on function public.admin_manage_member(uuid,public.admin_role,boolean) from public,anon;
grant execute on function public.admin_manage_member(uuid,public.admin_role,boolean) to authenticated;

commit;
