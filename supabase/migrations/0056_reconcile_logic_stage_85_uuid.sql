-- AL ABQARI 0056: reconcile Logic stage 85 to its seeded UUID.
-- The bundled catalog and migration 0044 are authoritative for this stable ID.
-- Existing content and hints are copied intact; other FK references must be zero.

begin;

do $migration$
declare
  v_canonical_id constant uuid := 'f41737d3-fa9c-5dac-a4a8-44a5704b01e1'::uuid;
  v_live_id constant uuid := 'f41737d3-9ca9-5dac-a4a8-44a5704b01e1'::uuid;
  v_level_mode uuid;
  v_content_row public.level_content%rowtype;
  v_hint_row public.level_hints%rowtype;
  v_fk record;
  v_reference_count bigint;
begin
  if exists (select 1 from public.game_levels where id=v_canonical_id)
     and exists (select 1 from public.game_levels where id=v_live_id) then
    raise exception 'logic_stage_85_both_uuid_rows_exist';
  end if;

  if exists (select 1 from public.game_levels where id=v_live_id) then
    select l.mode_id into v_level_mode
    from public.game_levels l
    join public.game_modes m on m.id=l.mode_id
    join public.game_worlds w on w.id=m.world_id
    where l.id=v_live_id and l.level_number=85 and w.slug='logic';

    if v_level_mode is null then
      raise exception 'logic_stage_85_live_uuid_not_the_expected_level';
    end if;

    select * into v_content_row
    from public.level_content where level_id=v_live_id;
    if not found or v_content_row.content->>'kind'<>'code_breaker'
       or v_content_row.content->>'answer'<>'3789' then
      raise exception 'logic_stage_85_content_does_not_match_catalog';
    end if;

    select * into v_hint_row
    from public.level_hints where level_id=v_live_id;
    if not found then
      raise exception 'logic_stage_85_hint_row_missing';
    end if;

    for v_fk in
      select c.conrelid::regclass as table_name,
             a.attname as column_name
      from pg_constraint c
      join pg_attribute a
        on a.attrelid=c.conrelid and a.attnum=c.conkey[1]
      where c.contype='f'
        and c.confrelid='public.game_levels'::regclass
        and cardinality(c.conkey)=1
        and c.conrelid not in (
          'public.level_content'::regclass,
          'public.level_hints'::regclass
        )
    loop
      execute format(
        'select count(*) from %s where %I = $1',
        v_fk.table_name,
        v_fk.column_name
      ) into v_reference_count using v_live_id;

      if v_reference_count>0 then
        raise exception 'logic_stage_85_has_existing_references:%:%:%',
          v_fk.table_name,v_fk.column_name,v_reference_count;
      end if;
    end loop;

    delete from public.level_hints where level_id=v_live_id;
    delete from public.level_content where level_id=v_live_id;

    update public.game_levels
    set id=v_canonical_id,
        title_ar='شفرة الكنز 85',
        updated_at=now()
    where id=v_live_id;

    insert into public.level_content(
      level_id,schema_version,content,asset_manifest,checksum,updated_at
    ) values (
      v_canonical_id,
      v_content_row.schema_version,
      v_content_row.content,
      v_content_row.asset_manifest,
      v_content_row.checksum,
      v_content_row.updated_at
    );

    insert into public.level_hints(level_id,hint_one,hint_two,hint_three,updated_at)
    values(
      v_canonical_id,
      v_hint_row.hint_one,
      v_hint_row.hint_two,
      v_hint_row.hint_three,
      v_hint_row.updated_at
    )
    on conflict(level_id) do update set
      hint_one=excluded.hint_one,
      hint_two=excluded.hint_two,
      hint_three=excluded.hint_three,
      updated_at=excluded.updated_at;

  elsif exists (select 1 from public.game_levels where id=v_canonical_id) then
    update public.game_levels
    set title_ar='شفرة الكنز 85',
        updated_at=now()
    where id=v_canonical_id
      and level_number=85
      and mode_id in (
        select m.id from public.game_modes m
        join public.game_worlds w on w.id=m.world_id
        where w.slug='logic'
      );
    if not found then
      raise exception 'logic_stage_85_canonical_uuid_not_the_expected_level';
    end if;
  else
    raise exception 'logic_stage_85_level_row_missing';
  end if;
end;
$migration$;

commit;
