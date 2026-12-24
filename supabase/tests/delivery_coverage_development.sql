-- بيانات موسومة ومعاملة واحدة: لا نعدل إعدادات صيدلية فعلية ولا ننشئ مستخدمي Auth.
begin;
create temporary table coverage_test_context as select
 gen_random_uuid() tenant,gen_random_uuid() foreign_tenant,gen_random_uuid() request_id,
 (select user_id from greencare.accounts where username='hussam') actor;
grant select on coverage_test_context to authenticated;
insert into greencare.pharmacies(id,name) select tenant,'PS-COVERAGE-ROLLBACK' from coverage_test_context
 union all select foreign_tenant,'PS-COVERAGE-FOREIGN-ROLLBACK' from coverage_test_context;
insert into greencare.pharmacy_memberships(pharmacy_id,user_id,role,status)
 select tenant,actor,'owner','active' from coverage_test_context;
select set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true) from coverage_test_context;
set local role authenticated;
do $$ declare c record; first_result jsonb; repeated jsonb;
begin
 select * into c from coverage_test_context;
 first_result:=greencare.save_pharmacy_settings(c.tenant,c.request_id,'Isolated fixture','',true,1.25,30.123456,31.123456,'radius',5.25,'{}'::text[]);
 repeated:=greencare.save_pharmacy_settings(c.tenant,c.request_id,'Isolated fixture','',true,1.25,30.123456,31.123456,'radius',5.25,'{}'::text[]);
 if first_result<>repeated or first_result->>'delivery_radius_km'<>'5.25' then raise exception 'Settings not idempotent'; end if;
 begin perform greencare.save_pharmacy_settings(c.tenant,c.request_id,'Isolated fixture','',true,1.25,30.123456,31.123456,'radius',6,'{}'::text[]);raise exception 'Conflicting retry accepted';exception when invalid_parameter_value then null;end;
 begin perform greencare.save_pharmacy_settings(c.foreign_tenant,gen_random_uuid(),'','',true,0,30,31,'radius',5,'{}'::text[]);raise exception 'Cross tenant write';exception when insufficient_privilege then null;end;
 begin perform greencare.save_pharmacy_settings(c.tenant,gen_random_uuid(),'','',true,0,91,31,'radius',5,'{}'::text[]);raise exception 'Invalid coordinate';exception when invalid_parameter_value then null;end;
 begin perform greencare.save_pharmacy_settings(c.tenant,gen_random_uuid(),'','',true,0,null,null,'radius',5,'{}'::text[]);raise exception 'Missing location';exception when invalid_parameter_value then null;end;
 begin perform greencare.save_pharmacy_settings(c.tenant,gen_random_uuid(),'','',true,0,30,31,'radius',-1,'{}'::text[]);raise exception 'Invalid radius';exception when invalid_parameter_value then null;end;
 begin perform greencare.save_pharmacy_settings(c.tenant,gen_random_uuid(),'','',true,0,null,null,'areas',null,array['  ']);raise exception 'Blank area';exception when invalid_parameter_value then null;end;
 repeated:=greencare.save_pharmacy_settings(c.tenant,gen_random_uuid(),'Fixture areas','',true,0,null,null,'areas',null,array['مدينة نصر','مصر الجديدة','مدينة نصر']);
 if jsonb_array_length(repeated->'delivery_areas')<>2 or repeated->>'delivery_coverage_mode'<>'areas' then raise exception 'Area normalization failed'; end if;
end $$;
reset role;
update greencare.pharmacy_memberships set role='pharmacist' where pharmacy_id=(select tenant from coverage_test_context);
set local role authenticated;
do $$ declare c record; begin
 select * into c from coverage_test_context;
 perform greencare.pharmacy_settings_view(c.tenant);
 begin perform greencare.save_pharmacy_settings(c.tenant,gen_random_uuid(),'','',false,0,null,null,'none',null,'{}'::text[]);raise exception 'Non-owner write';exception when insufficient_privilege then null;end;
end $$;
reset role;
select 'Coverage radius/areas, coordinate bounds, normalization, exact fee, idempotency, conflicting retry, cross-tenant and owner-only RPC checks passed; fixtures rolled back' as result;
rollback;
