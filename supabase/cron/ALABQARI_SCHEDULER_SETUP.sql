-- AL ABQARI — Supabase-only scheduler setup (one-time configuration)
-- First enable the pg_cron, pg_net, and Vault extensions from Supabase Dashboard.
-- Store the actual Edge Function URL and matching secret in Supabase Vault; do
-- not paste either value into Git or into Flutter/Codemagic build arguments.
-- Replace the two placeholders below with the values from your own project.

select vault.create_secret(
  'https://YOUR_PROJECT_REF.supabase.co/functions/v1/alabqari-push-dispatch',
  'alabqari_push_dispatch_url',
  'AL ABQARI scheduled dispatcher URL'
);

select vault.create_secret(
  'REPLACE_WITH_THE_SAME_LONG_RANDOM_SECRET_AS_ALABQARI_PUSH_DISPATCH_SECRET',
  'alabqari_push_dispatch_secret',
  'AL ABQARI Edge Function authentication secret'
);

-- Remove a previous job with the same name before creating the one-minute job.
do $$
declare
  v_job_id bigint;
begin
  select jobid into v_job_id
  from cron.job
  where jobname = 'alabqari-supabase-dispatch-every-minute'
  limit 1;

  if v_job_id is not null then
    perform cron.unschedule(v_job_id);
  end if;
end;
$$;

select cron.schedule(
  'alabqari-supabase-dispatch-every-minute',
  '* * * * *',
  $$
    select net.http_post(
      url := (
        select decrypted_secret
        from vault.decrypted_secrets
        where name = 'alabqari_push_dispatch_url'
        limit 1
      ),
      headers := jsonb_build_object(
        'Content-Type', 'application/json',
        'x-alabqari-push-secret', (
          select decrypted_secret
          from vault.decrypted_secrets
          where name = 'alabqari_push_dispatch_secret'
          limit 1
        )
      ),
      body := jsonb_build_object('source', 'supabase-cron')
    );
  $$
);
