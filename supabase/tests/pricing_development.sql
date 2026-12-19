-- سجلات معزولة تلغى بالكامل؛ لا مستخدم Auth أو عضويات أو موافقات وهمية.
begin;
set local statement_timeout='15s';
do $test$
declare name text;
begin
 foreach name in array array['product_pricing_reviews','product_offers','price_change_audit','pricing_requests'] loop
  if not exists(select 1 from pg_class c join pg_namespace n on n.oid=c.relnamespace
   where n.nspname='greencare' and c.relname=name and c.relrowsecurity) then raise exception 'Missing pricing RLS'; end if;
  if has_table_privilege('authenticated','greencare.'||name,'INSERT,UPDATE,DELETE,TRUNCATE')
    or has_table_privilege('anon','greencare.'||name,'INSERT,UPDATE,DELETE,TRUNCATE') then raise exception 'Direct pricing writes granted'; end if;
 end loop;
 if ('2026-07-01 12:00'::timestamp at time zone 'Africa/Cairo') <> '2026-07-01 09:00Z'::timestamptz then
  raise exception 'Cairo daylight-saving conversion failed'; end if;
end;
$test$;
insert into greencare.pharmacies(id,name) values('f2026121-9000-4000-8000-000000000001','Pricing rollback test');
insert into greencare.products(id,pharmacy_id,name_en,product_kind,selling_price)
 values('f2026121-9000-4000-8000-000000000002','f2026121-9000-4000-8000-000000000001','Pricing fixture','medicine',150);
do $test$
begin
 begin
  update greencare.products set verification_status='verified',compliance_status='approved',listing_status='published'
  where id='f2026121-9000-4000-8000-000000000002';
  raise exception 'Medicine published without reviewed package price';
 exception when check_violation then null; end;
 begin
  insert into greencare.product_pricing_reviews(pharmacy_id,product_id,rule,package_description)
  values('f2026121-9000-4000-8000-000000000001','f2026121-9000-4000-8000-000000000002','unregulated','fixture');
  raise exception 'Unsubstantiated regulatory review accepted';
 exception when check_violation then null; end;
end;
$test$;
select set_config('request.jwt.claim.sub','f2026121-9000-4000-8000-000000000099',true);
set local role authenticated;
do $test$
begin
 if exists(select 1 from greencare.price_change_audit where pharmacy_id='f2026121-9000-4000-8000-000000000001') then raise exception 'Private price audit visible'; end if;
 begin
  perform greencare.set_pharmacy_price('f2026121-9000-4000-8000-000000000001','f2026121-9000-4000-8000-000000000002',120,'f2026121-9000-4000-8000-000000000003');
  raise exception 'Non-member repricing accepted';
 exception when insufficient_privilege then null; end;
 begin
  perform greencare.save_product_offer('f2026121-9000-4000-8000-000000000001','f2026121-9000-4000-8000-000000000002','f2026121-9000-4000-8000-000000000003',120);
  raise exception 'Non-member promotion accepted';
 exception when insufficient_privilege then null; end;
 if exists(select 1 from greencare.quote_pharmacy_prices('f2026121-9000-4000-8000-000000000001',array['f2026121-9000-4000-8000-000000000002'::uuid])) then
  raise exception 'Private draft price disclosed'; end if;
end;
$test$;
reset role;
rollback;
select 'PASS: pricing RLS/grants, non-member RPC denial, draft quote privacy, regulated publication guard, review evidence and Cairo DST; fixtures rolled back' as result;
