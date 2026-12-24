-- اختبارات بسجلات معزولة داخل معاملة تلغى بالكامل؛ لا تغيير في Auth أو الأدوار.
begin;
set local statement_timeout = '20s';
do $test$
declare item record;
begin
  for item in select c.relname, c.relrowsecurity from pg_class c
    join pg_namespace n on n.oid=c.relnamespace
    where n.nspname='greencare' and c.relkind='r'
  loop
    if not item.relrowsecurity then raise exception 'RLS absent: %', item.relname; end if;
    if has_table_privilege('anon','greencare.' || item.relname,'INSERT,UPDATE,DELETE,TRUNCATE')
       or has_table_privilege('authenticated','greencare.' || item.relname,'INSERT,UPDATE,DELETE,TRUNCATE') then
       raise exception 'Unexpected direct writes: %', item.relname;
    end if;
  end loop;
  if has_function_privilege('anon','greencare.select_global_product(uuid,uuid,uuid,numeric,numeric,integer)','EXECUTE') then
    raise exception 'Anonymous management RPC execution granted';
  end if;
end;
$test$;

insert into greencare.pharmacies(id,name)
values ('f2026121-8000-4000-8000-000000000001','GreenCare rollback test only');
insert into greencare.categories(id,pharmacy_id,slug,name_en)
values ('f2026121-8000-4000-8000-000000000002','f2026121-8000-4000-8000-000000000001','rollback-test','Rollback test');
insert into greencare.global_products(id,provider_id,provider_product_id,name_en,product_kind,source_url)
select fixture.id::uuid, provider.id, fixture.code, fixture.name, fixture.kind, 'https://example.invalid/transaction-test'
from greencare.catalog_providers provider cross join (values
 ('f2026121-8000-4000-8000-000000000003','greencare-rollback-reference','GreenCare rollback reference only','skincare'),
 ('f2026121-8000-4000-8000-000000000004','greencare-rollback-medicine','GreenCare rollback medicine only','medicine')
) fixture(id,code,name,kind) where provider.slug='open-beauty-facts';

set local role anon;
do $test$
declare results integer;
begin
  select count(*) into results from greencare.browse_reference_catalog(p_query=>'GreenCare rollback');
  if results <> 1 then raise exception 'Public reference filter failed: %',results; end if;
  begin
    perform * from greencare.browse_reference_catalog(p_limit=>null);
    raise exception 'NULL limit accepted';
  exception when invalid_parameter_value then null; end;
  begin
    perform * from greencare.browse_reference_catalog(p_offset=>-1);
    raise exception 'Negative offset accepted';
  exception when invalid_parameter_value then null; end;
  begin
    perform * from greencare.products;
    raise exception 'Anonymous pharmacy products visible';
  exception when insufficient_privilege then null; end;
end;
$test$;
reset role;

select set_config('request.jwt.claim.sub','f2026121-8000-4000-8000-000000000099',true);
set local role authenticated;
do $test$
begin
  if exists(select 1 from greencare.pharmacies where id='f2026121-8000-4000-8000-000000000001')
     or exists(select 1 from greencare.categories where id='f2026121-8000-4000-8000-000000000002') then
    raise exception 'Non-member sees private tenant rows';
  end if;
  begin
    perform greencare.create_category('f2026121-8000-4000-8000-000000000001','Forbidden');
    raise exception 'Non-member category creation accepted';
  exception when insufficient_privilege then null; end;
  begin
    perform * from greencare.search_global_catalog('f2026121-8000-4000-8000-000000000001');
    raise exception 'Non-member protected search accepted';
  exception when insufficient_privilege then null; end;
end;
$test$;
reset role;

do $test$
begin
  begin
    insert into greencare.products(pharmacy_id,name_en,product_kind,listing_status)
    values('f2026121-8000-4000-8000-000000000001','Invalid unpublished medicine','medicine','published');
    raise exception 'Unverified publication accepted';
  exception when check_violation then null; end;
  begin
    insert into greencare.products(pharmacy_id,name_en,product_kind,selling_price)
    values('f2026121-8000-4000-8000-000000000001','Negative price','other',-0.01);
    raise exception 'Negative price accepted';
  exception when check_violation then null; end;
end;
$test$;
rollback;
select 'PASS: RLS/grants, anonymous non-medicine browse, bounds, tenant denial, publication and price checks; fixtures rolled back' as result;
