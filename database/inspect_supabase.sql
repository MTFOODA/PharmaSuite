-- قراءة بيانات وصفية فقط؛ لا تقرأ سجلات المستخدمين أو الأسرار ولا تغير المخطط.
select json_build_object(
  'application_schemas', (
    select json_agg(nspname order by nspname)
    from pg_namespace where nspname in ('greencare', 'greencare_private')
  ),
  'public_tables', (
    select json_agg(tablename order by tablename)
    from pg_tables where schemaname = 'public'
  ),
  'extensions', (
    select json_agg(extname order by extname) from pg_extension
  ),
  'public_schema_grants', (
    select nspacl::text from pg_namespace where nspname = 'public'
  ),
  'public_default_grants', (
    select json_agg(json_build_object(
      'owner', pg_get_userbyid(d.defaclrole),
      'type', d.defaclobjtype,
      'acl', d.defaclacl::text
    ))
    from pg_default_acl d
    join pg_namespace n on n.oid = d.defaclnamespace
    where n.nspname = 'public'
  ),
  'migration_history_table', (
    select to_regclass('supabase_migrations.schema_migrations')::text
  )
) as metadata;
