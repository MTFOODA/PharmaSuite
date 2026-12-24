begin;
-- اختبار معزول للعضويات والتدقيق فقط؛ لا إنشاء/تغيير لحساب Auth أو كلمة مرور حقيقية.
create temporary table switch_test_context as select gen_random_uuid() tenant,gen_random_uuid() other,
 (select user_id from greencare.accounts where username='hussam' and active and not password_change_required) owner_id,
 (select user_id from greencare.accounts where username='elshaab' and active) target_id;
do $$ begin
 if exists(select 1 from switch_test_context where owner_id is null or target_id is null) then
  raise exception 'Required approved development identities unavailable; do not alter them'; end if;
end $$;
grant select on switch_test_context to authenticated;
insert into greencare.pharmacies(id,name) select tenant,'SWITCH-ROLLBACK-A' from switch_test_context
union all select other,'SWITCH-ROLLBACK-B' from switch_test_context;
insert into greencare.pharmacy_memberships(pharmacy_id,user_id,role)
 select tenant,owner_id,'owner' from switch_test_context
 union all select tenant,target_id,'cashier' from switch_test_context
 union all select other,target_id,'warehouse' from switch_test_context;
select set_config('request.jwt.claims',jsonb_build_object('sub',owner_id,'role','authenticated')::text,true) from switch_test_context;
set local role authenticated;
do $$ declare c record; rows jsonb; begin
 select * into c from switch_test_context;
 rows:=greencare.staff_switch_directory(c.tenant);
 if jsonb_array_length(rows)<>2 then raise exception 'Wrong tenant directory'; end if;
 if exists(select 1 from jsonb_array_elements(rows) r where r ? 'email' or r ? 'refresh_token' or r ? 'password') then
  raise exception 'Directory exposes unnecessary private data'; end if;
 if not exists(select 1 from jsonb_array_elements(rows) r where r->>'user_id'=c.target_id::text and r->>'role'='cashier') then
  raise exception 'Shared-device coworker missing'; end if;
 begin perform greencare.staff_switch_directory(c.other);raise exception 'Cross-tenant directory allowed';exception when insufficient_privilege then null;end;
 begin perform greencare.authorize_staff_switch(c.owner_id,c.tenant,c.target_id,true);raise exception 'Client forged actor allowed';exception when insufficient_privilege then null;end;
end $$;
reset role;
do $$ declare c record; target_name text; begin
 select * into c from switch_test_context;
 target_name:=greencare.authorize_staff_switch(c.owner_id,c.tenant,c.target_id,true);
 if target_name is distinct from 'elshaab' then raise exception 'Target lookup failed'; end if;
 if not exists(select 1 from greencare.account_audit where actor_id=c.owner_id and subject_id=c.target_id
  and pharmacy_id=c.tenant and action='staff_switch_authenticated') then raise exception 'Switch audit missing'; end if;
 begin perform greencare.authorize_staff_switch(c.owner_id,c.other,c.target_id);raise exception 'Cross-tenant switch allowed';exception when insufficient_privilege then null;end;
 update greencare.pharmacy_memberships set status='suspended' where pharmacy_id=c.tenant and user_id=c.target_id;
 begin perform greencare.authorize_staff_switch(c.owner_id,c.tenant,c.target_id);raise exception 'Suspended target allowed';exception when insufficient_privilege then null;end;
 update greencare.pharmacy_memberships set status='active' where pharmacy_id=c.tenant and user_id=c.target_id;
 update greencare.pharmacy_memberships set status='suspended' where pharmacy_id=c.tenant and user_id=c.owner_id;
 begin perform greencare.authorize_staff_switch(c.owner_id,c.tenant,c.target_id);raise exception 'Suspended actor allowed';exception when insufficient_privilege then null;end;
 if has_function_privilege('anon','greencare.staff_switch_directory(uuid)','execute')
  or has_function_privilege('authenticated','greencare.authorize_staff_switch(uuid,uuid,uuid,boolean)','execute')
  or not has_function_privilege('service_role','greencare.authorize_staff_switch(uuid,uuid,uuid,boolean)','execute') then
  raise exception 'Unsafe execution grants'; end if;
end $$;
select 'Same-tenant directory, minimal fields, forged actor denial, cross-tenant denial, suspended memberships and audited service-only authorization passed; fixtures rolled back' result;
rollback;
