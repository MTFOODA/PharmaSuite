begin;
-- بيانات المصدر المدعاة منفصلة عن المكونات والأسعار الرسمية الموثقة.
alter table greencare.global_products add column source_claims jsonb not null default '{}'::jsonb
check(jsonb_typeof(source_claims)='object');
insert into greencare.catalog_providers(slug,name,integration_status,terms_url,last_reviewed_at)
values('eg-drugs-community','Egyptian Drug Database · Mahmoud Mohamed','authorized',
 'https://github.com/mahmoudfalous/eg-drugs/blob/main/LICENSE-DATA',now());
comment on column greencare.global_products.source_claims is
'Unverified provider claims; never official prices, dispensing eligibility, registration or independently verified ingredients.';
commit;
