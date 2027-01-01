-- AL ABQARI 0060: align the authoritative server attempt lock with the 10-second client rule.
-- This is an additive function-body update. Existing player cooldown rows and progress are preserved.
begin;

do $migration$
declare
  v_definition text;
  v_updated text;
  v_old_interval text := 'interval ''30 seconds''';
  v_new_interval text := 'interval ''10 seconds''';
  v_occurrences integer;
begin
  select pg_get_functiondef(
    to_regprocedure('public.alabqari_record_failed_attempt(uuid,uuid,uuid,timestamptz)')
  )
  into v_definition;

  if v_definition is null then
    raise exception 'required_function_missing: public.alabqari_record_failed_attempt';
  end if;

  v_occurrences := (
    length(v_definition) - length(replace(v_definition, v_old_interval, ''))
  ) / length(v_old_interval);

  if v_occurrences = 0 and position(v_new_interval in v_definition) > 0 then
    raise notice 'The server cooldown already uses 10 seconds; no change required.';
    return;
  end if;

  if v_occurrences <> 1 then
    raise exception 'unexpected_cooldown_definition: expected one 30-second interval, found %', v_occurrences;
  end if;

  v_updated := replace(v_definition, v_old_interval, v_new_interval);
  execute v_updated;
end;
$migration$;

commit;
