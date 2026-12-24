-- AL ABQARI | Migration 0006
-- Private admin-managed assets bucket.
-- Public game assets can be served via signed URLs or a separate public bucket
-- after the asset review process is finalized.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'alabqari-game-assets',
  'alabqari-game-assets',
  false,
  10485760,
  array['image/png','image/jpeg','image/webp','audio/mpeg','audio/ogg','audio/wav']
)
on conflict (id) do nothing;

create policy game_assets_admin_read
on storage.objects for select to authenticated
using (
  bucket_id = 'alabqari-game-assets'
  and public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[])
);

create policy game_assets_admin_insert
on storage.objects for insert to authenticated
with check (
  bucket_id = 'alabqari-game-assets'
  and public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[])
);

create policy game_assets_admin_update
on storage.objects for update to authenticated
using (
  bucket_id = 'alabqari-game-assets'
  and public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[])
)
with check (
  bucket_id = 'alabqari-game-assets'
  and public.has_admin_role(array['owner','admin','content_editor']::public.admin_role[])
);

create policy game_assets_admin_delete
on storage.objects for delete to authenticated
using (
  bucket_id = 'alabqari-game-assets'
  and public.has_admin_role(array['owner','admin']::public.admin_role[])
);
