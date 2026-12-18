begin;

-- تصفح مراجع غير دوائية فقط؛ لا يمنح أي صلاحية لإدارة الصيدليات أو المخزون.
create policy providers_public_open_data on greencare.catalog_providers
for select to anon
using (slug in ('open-food-facts', 'open-beauty-facts')
       and integration_status = 'active');

create policy products_public_open_reference on greencare.global_products
for select to anon
using (
    product_kind <> 'medicine'
    and verification_status not in ('rejected', 'restricted')
    and exists (
        select 1 from greencare.catalog_providers provider
        where provider.id = global_products.provider_id
          and provider.slug in ('open-food-facts', 'open-beauty-facts')
          and provider.integration_status = 'active'
    )
);
grant usage on schema greencare to anon;
grant select on greencare.catalog_providers, greencare.global_products to anon;

create function greencare.browse_reference_catalog(
    p_query text default null,
    p_barcode text default null,
    p_product_kind text default null,
    p_limit integer default 25,
    p_offset integer default 0
) returns table (
    id uuid, name_en text, name_ar text, product_kind text,
    verification_status text, egyptian_market_status text,
    origin_classification text, brand text, manufacturer text,
    country_of_origin text, image_url text, source_url text,
    source_name text, source_license text
)
language plpgsql stable security invoker set search_path = ''
as $function$
begin
    if p_limit is null or p_limit < 1 or p_limit > 100
       or p_offset is null or p_offset < 0 or p_offset > 10000
       or length(coalesce(p_query, '')) > 200 then
        raise exception using errcode = '22023', message = 'Invalid search bounds';
    end if;
    return query
    select p.id, p.name_en, p.name_ar, p.product_kind,
           p.verification_status, p.egyptian_market_status,
           p.origin_classification, p.brand, p.manufacturer,
           p.country_of_origin, null::text, p.source_url,
           provider.name, 'ODbL 1.0 / DbCL 1.0'::text
    from greencare.global_products p
    join greencare.catalog_providers provider on provider.id = p.provider_id
    where provider.slug in ('open-food-facts', 'open-beauty-facts')
      and provider.integration_status = 'active'
      and p.product_kind <> 'medicine'
      and p.verification_status not in ('rejected', 'restricted')
      and (nullif(btrim(p_query), '') is null
           or p.name_en ilike '%' || btrim(p_query) || '%'
           or p.name_ar ilike '%' || btrim(p_query) || '%'
           or p.brand ilike '%' || btrim(p_query) || '%')
      and (p_barcode is null or p.provider_product_id = p_barcode)
      and (p_product_kind is null or p.product_kind = p_product_kind)
    order by p.name_en, p.id
    limit p_limit offset p_offset;
end;
$function$;
revoke all on function greencare.browse_reference_catalog(text,text,text,integer,integer) from public;
grant execute on function greencare.browse_reference_catalog(text,text,text,integer,integer) to anon, authenticated;

insert into greencare.catalog_providers(slug,name,integration_status,terms_url,last_reviewed_at)
values
('open-food-facts','Open Food Facts','authorized',
 'https://openfoodfacts.github.io/openfoodfacts-server/api/tutorials/license-be-on-the-legal-side/',now()),
('open-beauty-facts','Open Beauty Facts','active',
 'https://openfoodfacts.github.io/openfoodfacts-server/api/tutorials/license-be-on-the-legal-side/',now());

comment on function greencare.browse_reference_catalog(text,text,text,integer,integer) is
'مراجع مفتوحة غير دوائية؛ بيانات المجتمع لا تثبت التسجيل أو التوفر في السوق المصري. لا أسعار أو مخزون خاص.';
commit;
