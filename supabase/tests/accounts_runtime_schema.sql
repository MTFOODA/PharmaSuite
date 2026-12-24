-- فحص غير هدّام: يُنفّذ داخل معاملة يعقبها ROLLBACK، ولا ينشئ هوية Auth وهمية.
do $$
declare failures integer;
begin
 select count(*) into failures from pg_class c join pg_namespace n on n.oid=c.relnamespace
 where n.nspname='greencare' and c.relkind='r' and not c.relrowsecurity;
 if failures<>0 then raise exception 'Application tables without RLS: %',failures; end if;
 if has_table_privilege('anon','greencare.accounts','select') or has_table_privilege('authenticated','greencare.accounts','insert')
 or has_table_privilege('authenticated','greencare.platform_admins','insert')
 or has_table_privilege('authenticated','greencare.stock_balances','update')
 or has_table_privilege('authenticated','greencare.order_lines','update') then raise exception 'Unexpected direct grants'; end if;
 select count(*) into failures from pg_proc p join pg_namespace n on n.oid=p.pronamespace
 where n.nspname='greencare' and p.prosecdef;
 if failures<>0 then raise exception 'Exposed privileged RPC body'; end if;
 if has_function_privilege('authenticated','greencare.finish_password_change(uuid)','execute')
 or has_function_privilege('anon','greencare.account_context()','execute')
 or has_function_privilege('authenticated','greencare.resolve_account_login(text,text)','execute')
 or has_function_privilege('authenticated','greencare.reserve_account_provision(uuid,uuid,text,text,text,uuid,text)','execute')
 then raise exception 'Account service RPC exposed to ordinary clients'; end if;
 if not has_function_privilege('service_role','greencare.reserve_account_provision(uuid,uuid,text,text,text,uuid,text)','execute')
 then raise exception 'Provisioning service grant missing'; end if;
 if greencare_private.is_platform_admin() or greencare_private.has_pharmacy_role(gen_random_uuid(),array['owner']) then
  raise exception 'Anonymous identity acquired a management role'; end if;
 begin
  perform greencare_private.account_context();
  raise exception 'Anonymous account context accepted';
 exception when insufficient_privilege then null; end;
end $$;
select 'accounts/runtime schema and privilege checks passed' as result;
