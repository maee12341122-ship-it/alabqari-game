-- AL ABQARI 0058: cover every public foreign key with a left-prefix index.
-- Safe, additive and idempotent: no rows, IDs, constraints, or RLS policies change.
-- This migration mirrors the 43 missing-FK-index findings from Supabase Performance Advisor.
begin;

do $$
declare
  fk record;
  index_name text;
  column_list text;
begin
  for fk in
    select
      c.oid as constraint_oid,
      c.conrelid,
      c.conname,
      array_agg(a.attname order by k.ord) as column_names,
      array_agg(quote_ident(a.attname) order by k.ord) as quoted_columns
    from pg_constraint c
    join pg_class tbl on tbl.oid = c.conrelid
    join pg_namespace ns on ns.oid = tbl.relnamespace
    cross join lateral unnest(c.conkey) with ordinality as k(attnum, ord)
    join pg_attribute a on a.attrelid = c.conrelid and a.attnum = k.attnum
    where c.contype = 'f'
      and ns.nspname = 'public'
      and not exists (
        select 1
        from pg_index i
        where i.indrelid = c.conrelid
          and i.indisvalid
          and i.indisready
          and (
            select array_agg(key_column order by key_position)
            from unnest(i.indkey) with ordinality as indexed(key_column, key_position)
            where key_position <= cardinality(c.conkey)
          ) = c.conkey
      )
    group by c.oid, c.conrelid, c.conname
  loop
    column_list := array_to_string(fk.quoted_columns, ', ');
    index_name := left(
      regexp_replace(
        (fk.conrelid::regclass::text || '_' || array_to_string(fk.column_names, '_') || '_fk_idx'),
        '[^a-zA-Z0-9_]+', '_', 'g'
      ),
      63
    );
    execute format(
      'create index if not exists %I on %s (%s)',
      index_name,
      fk.conrelid::regclass,
      column_list
    );
  end loop;
end
$$;

commit;
