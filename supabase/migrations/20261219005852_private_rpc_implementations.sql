begin;
-- تبقى عقود RPC وأسماؤها ثابتة؛ التنفيذ المرتفع الصلاحية لا يعيش في مخطط API.
do $migration$
declare item record; parameters text; wrapper_body text;
begin
 for item in
  select p.oid,p.proname,p.pronargs,p.proargnames,
   pg_get_function_arguments(p.oid) as declaration,
   pg_get_function_identity_arguments(p.oid) as identity,
   pg_get_function_result(p.oid) as result_type
  from pg_proc p join pg_namespace n on n.oid=p.pronamespace
  where n.nspname='greencare' and p.prosecdef and p.proname in
   ('create_category','create_custom_product','select_global_product','search_global_catalog',
    'set_pharmacy_price','save_product_offer','quote_pharmacy_prices')
 loop
  select string_agg(format('%I',item.proargnames[i]),',' order by i)
   into parameters from generate_series(1,item.pronargs) i;
  execute format('alter function greencare.%I(%s) set schema greencare_private',item.proname,item.identity);
  wrapper_body:=format('select * from greencare_private.%I(%s)',item.proname,parameters);
  execute format('create function greencare.%I(%s) returns %s language sql security invoker set search_path=%L as %L',
   item.proname,item.declaration,item.result_type,'',wrapper_body);
  execute format('revoke all on function greencare.%I(%s) from public,anon',item.proname,item.identity);
  execute format('grant execute on function greencare.%I(%s) to authenticated',item.proname,item.identity);
  execute format('revoke all on function greencare_private.%I(%s) from public,anon',item.proname,item.identity);
 end loop;
end;
$migration$;
commit;
