-- Source: supabase/migrations/202612180001_catalog_foundation.sql

-- GreenCare business data is isolated from Supabase-managed and public schemas.
begin;

create schema greencare;
create schema greencare_private;

revoke all on schema greencare from public, anon;
revoke all on schema greencare_private from public, anon, authenticated;
grant usage on schema greencare to authenticated;
grant usage on schema greencare_private to authenticated;

create table greencare.profiles (
    id uuid primary key references auth.users (id) on delete cascade,
    display_name text,
    preferred_locale text not null default 'en'
        check (preferred_locale in ('en', 'ar')),
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

create table greencare.pharmacies (
    id uuid primary key default gen_random_uuid(),
    name text not null check (length(btrim(name)) between 1 and 200),
    created_at timestamptz not null default now()
);

create table greencare.pharmacy_memberships (
    pharmacy_id uuid not null references greencare.pharmacies (id) on delete restrict,
    user_id uuid not null references auth.users (id) on delete restrict,
    role text not null check (role in ('owner', 'pharmacist', 'cashier', 'warehouse')),
    status text not null default 'active'
        check (status in ('active', 'suspended', 'removed')),
    created_at timestamptz not null default now(),
    primary key (pharmacy_id, user_id)
);

create index pharmacy_memberships_user_status_idx
    on greencare.pharmacy_memberships (user_id, status, pharmacy_id);

create table greencare.catalog_providers (
    id uuid primary key default gen_random_uuid(),
    slug text not null unique check (slug ~ '^[a-z0-9][a-z0-9_-]{1,79}$'),
    name text not null check (length(btrim(name)) between 1 and 200),
    integration_status text not null default 'evaluating'
        check (integration_status in (
            'evaluating', 'authorized', 'active', 'blocked', 'retired'
        )),
    terms_url text,
    last_reviewed_at timestamptz,
    created_at timestamptz not null default now()
);

create table greencare.global_products (
    id uuid primary key default gen_random_uuid(),
    provider_id uuid not null references greencare.catalog_providers (id)
        on delete restrict,
    provider_product_id text not null,
    name_en text not null check (length(btrim(name_en)) between 1 and 300),
    name_ar text,
    product_kind text not null check (product_kind in (
        'medicine', 'vitamin', 'skincare', 'haircare', 'oral_care',
        'personal_hygiene', 'baby_care', 'sweetener', 'first_aid',
        'medical_device', 'orthopedic_support', 'medical_dressing', 'other'
    )),
    country_of_origin text check (
        country_of_origin is null or country_of_origin ~ '^[A-Z]{2}$'
    ),
    origin_classification text not null default 'unknown'
        check (origin_classification in (
            'locally_manufactured', 'imported', 'unknown'
        )),
    manufacturer text,
    brand text,
    dosage_form text,
    strength text,
    package_size text,
    image_url text,
    image_license text,
    image_attribution text,
    source_url text not null,
    provider_categories text[] not null default '{}',
    verification_status text not null default 'unverified'
        check (verification_status in (
            'unverified', 'pending', 'verified', 'rejected', 'restricted'
        )),
    egyptian_market_status text not null default 'unknown'
        check (egyptian_market_status in (
            'unknown', 'unverified', 'available', 'not_available'
        )),
    market_evidence_url text,
    market_verified_at timestamptz,
    registration_number text,
    registration_verified_at timestamptz,
    verified_at timestamptz,
    last_synced_at timestamptz,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    unique (provider_id, provider_product_id),
    unique (id, provider_id),
    unique (id, provider_id, provider_product_id),
    check (
        verification_status <> 'verified'
        or (verified_at is not null and source_url <> '')
    ),
    check (
        (
            market_verified_at is null
            and egyptian_market_status in ('unknown', 'unverified')
        )
        or (
            market_verified_at is not null
            and egyptian_market_status in ('available', 'not_available')
            and market_evidence_url is not null
        )
    ),
    check (
        registration_verified_at is null
        or (
            registration_number is not null
            and verification_status = 'verified'
        )
    )
);

create table greencare.global_product_ingredients (
    id uuid primary key default gen_random_uuid(),
    global_product_id uuid not null references greencare.global_products (id)
        on delete cascade,
    name_en text not null check (length(btrim(name_en)) between 1 and 200),
    name_ar text,
    strength text,
    created_at timestamptz not null default now(),
    unique (global_product_id, name_en, strength)
);

create table greencare.global_product_variants (
    id uuid primary key default gen_random_uuid(),
    global_product_id uuid not null references greencare.global_products (id)
        on delete cascade,
    provider_variant_id text,
    name_en text not null check (length(btrim(name_en)) between 1 and 300),
    name_ar text,
    dosage_form text,
    strength text,
    package_size text,
    gtin text unique check (gtin is null or gtin ~ '^[0-9]{8,14}$'),
    created_at timestamptz not null default now()
);

create table greencare.global_product_barcodes (
    id uuid primary key default gen_random_uuid(),
    global_product_id uuid not null references greencare.global_products (id)
        on delete cascade,
    gtin text not null unique check (gtin ~ '^[0-9]{8,14}$'),
    created_at timestamptz not null default now()
);

create table greencare.categories (
    id uuid primary key default gen_random_uuid(),
    pharmacy_id uuid not null references greencare.pharmacies (id)
        on delete restrict,
    parent_id uuid,
    slug text not null,
    name_en text not null check (length(btrim(name_en)) between 1 and 120),
    name_ar text,
    is_active boolean not null default true,
    created_at timestamptz not null default now(),
    unique (pharmacy_id, id),
    unique (pharmacy_id, slug),
    foreign key (pharmacy_id, parent_id)
        references greencare.categories (pharmacy_id, id)
        on delete restrict
);

create table greencare.products (
    id uuid primary key default gen_random_uuid(),
    pharmacy_id uuid not null references greencare.pharmacies (id)
        on delete restrict,
    category_id uuid,
    global_product_id uuid references greencare.global_products (id)
        on delete restrict,
    name_en text not null check (length(btrim(name_en)) between 1 and 300),
    name_ar text,
    description_en text,
    description_ar text,
    product_kind text not null check (product_kind in (
        'medicine', 'vitamin', 'skincare', 'haircare', 'oral_care',
        'personal_hygiene', 'baby_care', 'sweetener', 'first_aid',
        'medical_device', 'orthopedic_support', 'medical_dressing', 'other'
    )),
    country_of_origin text check (
        country_of_origin is null or country_of_origin ~ '^[A-Z]{2}$'
    ),
    origin_classification text not null default 'unknown'
        check (origin_classification in (
            'locally_manufactured', 'imported', 'unknown'
        )),
    manufacturer text,
    brand text,
    dosage_form text,
    strength text,
    package_size text,
    image_url text,
    egyptian_market_status text not null default 'unknown'
        check (egyptian_market_status in (
            'unknown', 'unverified', 'available', 'not_available'
        )),
    market_evidence_url text,
    market_verified_at timestamptz,
    registration_number text,
    registration_verified_at timestamptz,
    selling_price numeric(12, 2) not null default 0
        check (selling_price >= 0),
    purchase_cost numeric(12, 2) check (purchase_cost >= 0),
    minimum_stock integer not null default 0 check (minimum_stock >= 0),
    verification_status text not null default 'unverified'
        check (verification_status in (
            'unverified', 'pending', 'verified', 'rejected', 'restricted'
        )),
    compliance_status text not null default 'not_required'
        check (compliance_status in (
            'not_required', 'pending', 'approved', 'restricted'
        )),
    listing_status text not null default 'draft'
        check (listing_status in ('draft', 'published', 'archived')),
    source_provider_id uuid references greencare.catalog_providers (id)
        on delete restrict,
    source_product_id text,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    unique (pharmacy_id, id),
    unique (pharmacy_id, global_product_id),
    foreign key (pharmacy_id, category_id)
        references greencare.categories (pharmacy_id, id)
        on delete restrict,
    foreign key (global_product_id, source_provider_id, source_product_id)
        references greencare.global_products (id, provider_id, provider_product_id)
        on delete restrict,
    check (
        listing_status <> 'published'
        or (
            verification_status = 'verified'
            and (product_kind <> 'medicine' or compliance_status = 'approved')
        )
    ),
    check (
        (
            market_verified_at is null
            and egyptian_market_status in ('unknown', 'unverified')
        )
        or (
            market_verified_at is not null
            and egyptian_market_status in ('available', 'not_available')
            and market_evidence_url is not null
        )
    ),
    check (
        registration_verified_at is null
        or (
            registration_number is not null
            and verification_status = 'verified'
        )
    ),
    check (
        (global_product_id is null
         and source_provider_id is null
         and source_product_id is null)
        or (global_product_id is not null
            and source_provider_id is not null
            and source_product_id is not null)
    )
);

create index products_pharmacy_category_idx
    on greencare.products (pharmacy_id, category_id, created_at desc);
create index products_public_catalog_idx
    on greencare.products (listing_status, verification_status, product_kind)
    where listing_status = 'published';

create table greencare.product_barcodes (
    id uuid primary key default gen_random_uuid(),
    pharmacy_id uuid not null,
    product_id uuid not null,
    gtin text not null unique check (gtin ~ '^[0-9]{8,14}$'),
    created_at timestamptz not null default now(),
    foreign key (pharmacy_id, product_id)
        references greencare.products (pharmacy_id, id)
        on delete cascade
);

create function greencare_private.has_pharmacy_role(
    p_pharmacy_id uuid,
    p_roles text[]
) returns boolean
language sql
stable
security definer
set search_path = ''
as $function$
    select exists (
        select 1
        from greencare.pharmacy_memberships as membership
        where membership.pharmacy_id = p_pharmacy_id
          and membership.user_id = auth.uid()
          and membership.status = 'active'
          and membership.role = any (p_roles)
    );
$function$;

create function greencare_private.has_any_pharmacy_role(
    p_roles text[]
) returns boolean
language sql
stable
security definer
set search_path = ''
as $function$
    select exists (
        select 1
        from greencare.pharmacy_memberships as membership
        where membership.user_id = auth.uid()
          and membership.status = 'active'
          and membership.role = any (p_roles)
    );
$function$;

revoke all on function greencare_private.has_pharmacy_role(uuid, text[])
    from public, anon;
grant execute on function greencare_private.has_pharmacy_role(uuid, text[])
    to authenticated;
revoke all on function greencare_private.has_any_pharmacy_role(text[])
    from public, anon;
grant execute on function greencare_private.has_any_pharmacy_role(text[])
    to authenticated;

alter table greencare.profiles enable row level security;
alter table greencare.pharmacies enable row level security;
alter table greencare.pharmacy_memberships enable row level security;
alter table greencare.catalog_providers enable row level security;
alter table greencare.global_products enable row level security;
alter table greencare.global_product_ingredients enable row level security;
alter table greencare.global_product_variants enable row level security;
alter table greencare.global_product_barcodes enable row level security;
alter table greencare.categories enable row level security;
alter table greencare.products enable row level security;
alter table greencare.product_barcodes enable row level security;

create policy profiles_read_self on greencare.profiles
    for select to authenticated
    using (id = (select auth.uid()));

create policy pharmacies_read_member on greencare.pharmacies
    for select to authenticated
    using (
        greencare_private.has_pharmacy_role(
            id, array['owner', 'pharmacist', 'cashier', 'warehouse']
        )
    );

create policy memberships_read_self_or_owner on greencare.pharmacy_memberships
    for select to authenticated
    using (
        user_id = (select auth.uid())
        or greencare_private.has_pharmacy_role(pharmacy_id, array['owner'])
    );

create policy providers_read_verified_source on greencare.catalog_providers
    for select to authenticated
    using (integration_status in ('authorized', 'active'));

create policy global_products_read_verified on greencare.global_products
    for select to authenticated
    using (
        (
            verification_status = 'verified'
            or greencare_private.has_any_pharmacy_role(
                array['owner', 'pharmacist']
            )
        )
        and exists (
            select 1
            from greencare.catalog_providers as provider
            where provider.id = provider_id
              and provider.integration_status in ('authorized', 'active')
        )
    );

create policy global_barcodes_read_verified on greencare.global_product_barcodes
    for select to authenticated
    using (
        exists (
            select 1
            from greencare.global_products as product
            where product.id = global_product_id
              and (
                  product.verification_status = 'verified'
                  or greencare_private.has_any_pharmacy_role(
                      array['owner', 'pharmacist']
                  )
              )
        )
    );

create policy global_ingredients_read_verified
    on greencare.global_product_ingredients
    for select to authenticated
    using (
        exists (
            select 1
            from greencare.global_products as product
            where product.id = global_product_id
              and (
                  product.verification_status = 'verified'
                  or greencare_private.has_any_pharmacy_role(
                      array['owner', 'pharmacist']
                  )
              )
        )
    );

create policy global_variants_read_verified
    on greencare.global_product_variants
    for select to authenticated
    using (
        exists (
            select 1
            from greencare.global_products as product
            where product.id = global_product_id
              and (
                  product.verification_status = 'verified'
                  or greencare_private.has_any_pharmacy_role(
                      array['owner', 'pharmacist']
                  )
              )
        )
    );

create policy categories_read_member_or_storefront on greencare.categories
    for select to authenticated
    using (
        greencare_private.has_pharmacy_role(
            pharmacy_id, array['owner', 'pharmacist', 'cashier', 'warehouse']
        )
        or exists (
            select 1
            from greencare.products as product
            -- ربط صريح بالصف الخارجي يمنع تفسير الاسم كعمود في المنتج الداخلي.
            where product.pharmacy_id = categories.pharmacy_id
              and product.category_id = categories.id
              and product.listing_status = 'published'
              and product.verification_status = 'verified'
              and (product.product_kind <> 'medicine'
                   or product.compliance_status = 'approved')
        )
    );

create policy products_read_member_or_storefront on greencare.products
    for select to authenticated
    using (
        greencare_private.has_pharmacy_role(
            pharmacy_id, array['owner', 'pharmacist', 'cashier', 'warehouse']
        )
        or (
            listing_status = 'published'
            and verification_status = 'verified'
            and (product_kind <> 'medicine' or compliance_status = 'approved')
        )
    );

create policy product_barcodes_read_member on greencare.product_barcodes
    for select to authenticated
    using (
        greencare_private.has_pharmacy_role(
            pharmacy_id, array['owner', 'pharmacist', 'cashier', 'warehouse']
        )
    );

revoke all on all tables in schema greencare from public, anon, authenticated;
grant select on all tables in schema greencare to authenticated;

create function greencare.create_category(
    p_pharmacy_id uuid,
    p_name_en text,
    p_name_ar text default null,
    p_parent_id uuid default null,
    p_slug text default null
) returns greencare.categories
language plpgsql
security definer
set search_path = ''
as $function$
declare
    created_category greencare.categories;
    category_slug text;
begin
    if not greencare_private.has_pharmacy_role(
        p_pharmacy_id, array['owner', 'pharmacist']
    ) then
        raise exception using errcode = '42501', message = 'Not authorized';
    end if;

    if p_name_en is null or length(btrim(p_name_en)) not between 1 and 120 then
        raise exception using errcode = '22023', message = 'Invalid category name';
    end if;

    category_slug := nullif(btrim(p_slug), '');
    if category_slug is null then
        category_slug := trim(both '-' from regexp_replace(
            lower(btrim(p_name_en)), '[^a-z0-9]+', '-', 'g'
        ));
        if category_slug = '' then
            category_slug := 'custom-' || replace(gen_random_uuid()::text, '-', '');
        end if;
    end if;
    if category_slug !~ '^[a-z0-9]+(?:-[a-z0-9]+)*$' then
        raise exception using errcode = '22023', message = 'Invalid category slug';
    end if;

    insert into greencare.categories (
        pharmacy_id, parent_id, slug, name_en, name_ar
    ) values (
        p_pharmacy_id, p_parent_id, category_slug, btrim(p_name_en),
        nullif(btrim(p_name_ar), '')
    )
    returning * into created_category;

    return created_category;
end;
$function$;

create function greencare.create_custom_product(
    p_pharmacy_id uuid,
    p_name_en text,
    p_name_ar text,
    p_description_en text,
    p_description_ar text,
    p_product_kind text,
    p_category_id uuid default null,
    p_selling_price numeric default 0,
    p_minimum_stock integer default 0
) returns greencare.products
language plpgsql
security definer
set search_path = ''
as $function$
declare
    created_product greencare.products;
begin
    if not greencare_private.has_pharmacy_role(
        p_pharmacy_id, array['owner', 'pharmacist']
    ) then
        raise exception using errcode = '42501', message = 'Not authorized';
    end if;

    if p_name_en is null or length(btrim(p_name_en)) not between 1 and 300 then
        raise exception using errcode = '22023', message = 'Invalid product name';
    end if;

    insert into greencare.products (
        pharmacy_id, category_id, name_en, name_ar, description_en,
        description_ar, product_kind,
        selling_price, minimum_stock, verification_status,
        compliance_status, listing_status
    ) values (
        p_pharmacy_id, p_category_id, btrim(p_name_en),
        nullif(btrim(p_name_ar), ''), nullif(btrim(p_description_en), ''),
        nullif(btrim(p_description_ar), ''), p_product_kind, p_selling_price,
        p_minimum_stock, 'unverified',
        case when p_product_kind = 'medicine' then 'pending'
             else 'not_required' end,
        'draft'
    )
    returning * into created_product;

    return created_product;
end;
$function$;

create function greencare.select_global_product(
    p_pharmacy_id uuid,
    p_global_product_id uuid,
    p_category_id uuid,
    p_selling_price numeric,
    p_purchase_cost numeric default null,
    p_minimum_stock integer default 0
) returns greencare.products
language plpgsql
security definer
set search_path = ''
as $function$
declare
    catalog_product greencare.global_products;
    selected_product greencare.products;
begin
    if not greencare_private.has_pharmacy_role(
        p_pharmacy_id, array['owner', 'pharmacist']
    ) then
        raise exception using errcode = '42501', message = 'Not authorized';
    end if;

    select product.*
      into catalog_product
      from greencare.global_products as product
      join greencare.catalog_providers as provider
        on provider.id = product.provider_id
     where product.id = p_global_product_id
       and product.verification_status not in ('rejected', 'restricted')
       and provider.integration_status in ('authorized', 'active')
     for share of product, provider;

    if not found then
        raise exception using errcode = 'P0002', message = 'Catalog product unavailable';
    end if;

    insert into greencare.products (
        pharmacy_id, category_id, global_product_id, name_en, name_ar,
        product_kind, country_of_origin, origin_classification, manufacturer,
        brand, dosage_form, strength, package_size, image_url,
        egyptian_market_status, market_evidence_url, market_verified_at,
        registration_number, registration_verified_at, selling_price,
        purchase_cost, minimum_stock, verification_status, compliance_status,
        listing_status,
        source_provider_id, source_product_id
    ) values (
        p_pharmacy_id, p_category_id, catalog_product.id,
        catalog_product.name_en, catalog_product.name_ar,
        catalog_product.product_kind, catalog_product.country_of_origin,
        catalog_product.origin_classification, catalog_product.manufacturer,
        catalog_product.brand, catalog_product.dosage_form,
        catalog_product.strength, catalog_product.package_size,
        catalog_product.image_url, catalog_product.egyptian_market_status,
        catalog_product.market_evidence_url, catalog_product.market_verified_at,
        catalog_product.registration_number,
        catalog_product.registration_verified_at, p_selling_price,
        p_purchase_cost, p_minimum_stock, catalog_product.verification_status,
        case when catalog_product.product_kind = 'medicine'
             then 'pending' else 'not_required' end,
        'draft', catalog_product.provider_id,
        catalog_product.provider_product_id
    )
    returning * into selected_product;

    return selected_product;
end;
$function$;

create function greencare.search_global_catalog(
    p_pharmacy_id uuid,
    p_query text default null,
    p_barcode text default null,
    p_product_kind text default null,
    p_provider_id uuid default null,
    p_limit integer default 50,
    p_offset integer default 0
) returns setof greencare.global_products
language plpgsql
security definer
set search_path = ''
as $function$
begin
    if not greencare_private.has_pharmacy_role(
        p_pharmacy_id, array['owner', 'pharmacist']
    ) then
        raise exception using errcode = '42501', message = 'Not authorized';
    end if;

    -- NULL في LIMIT يلغي الحد؛ يجب رفضه بدلاً من تجاوز سقف الصفحة.
    if p_limit is null or p_offset is null
       or p_limit < 1 or p_limit > 100 or p_offset < 0 or p_offset > 10000 then
        raise exception using errcode = '22023', message = 'Invalid page bounds';
    end if;

    if p_product_kind is not null and p_product_kind not in (
        'medicine', 'vitamin', 'skincare', 'haircare', 'oral_care',
        'personal_hygiene', 'baby_care', 'sweetener', 'first_aid',
        'medical_device', 'orthopedic_support', 'medical_dressing', 'other'
    ) then
        raise exception using errcode = '22023', message = 'Invalid product kind';
    end if;

    return query
    select product.*
      from greencare.global_products as product
      join greencare.catalog_providers as provider
        on provider.id = product.provider_id
     where provider.integration_status in ('authorized', 'active')
       and product.verification_status not in ('rejected', 'restricted')
       and (p_provider_id is null or product.provider_id = p_provider_id)
       and (p_product_kind is null or product.product_kind = p_product_kind)
       and (
           p_barcode is null
           or exists (
               select 1
                 from greencare.global_product_barcodes as barcode
                where barcode.global_product_id = product.id
                  and barcode.gtin = p_barcode
           )
           or exists (
               select 1
                 from greencare.global_product_variants as variant
                where variant.global_product_id = product.id
                  and variant.gtin = p_barcode
           )
       )
       and (
           nullif(btrim(p_query), '') is null
           or product.name_en ilike '%' || btrim(p_query) || '%'
           or product.name_ar ilike '%' || btrim(p_query) || '%'
           or product.brand ilike '%' || btrim(p_query) || '%'
           or product.manufacturer ilike '%' || btrim(p_query) || '%'
           or exists (
               select 1
                 from greencare.global_product_ingredients as ingredient
                where ingredient.global_product_id = product.id
                  and (
                      ingredient.name_en ilike '%' || btrim(p_query) || '%'
                      or ingredient.name_ar ilike '%' || btrim(p_query) || '%'
                  )
           )
       )
     order by product.name_en, product.id
     limit p_limit
    offset p_offset;
end;
$function$;

revoke all on function greencare.create_category(uuid, text, text, uuid, text)
    from public, anon;
revoke all on function greencare.create_custom_product(
    uuid, text, text, text, text, text, uuid, numeric, integer
) from public, anon;
grant execute on function greencare.create_category(uuid, text, text, uuid, text)
    to authenticated;
grant execute on function greencare.create_custom_product(
    uuid, text, text, text, text, text, uuid, numeric, integer
) to authenticated;
revoke all on function greencare.select_global_product(
    uuid, uuid, uuid, numeric, numeric, integer
) from public, anon;
grant execute on function greencare.select_global_product(
    uuid, uuid, uuid, numeric, numeric, integer
) to authenticated;
revoke all on function greencare.search_global_catalog(
    uuid, text, text, text, uuid, integer, integer
) from public, anon;
grant execute on function greencare.search_global_catalog(
    uuid, text, text, text, uuid, integer, integer
) to authenticated;

comment on schema greencare is
    'GreenCare business data, isolated from Supabase-managed schemas.';
comment on table greencare.products is
    'Pharmacy-owned listing and prices; imported catalog data never changes these fields.';
comment on column greencare.products.listing_status is
    'A product is created as draft and can be published only after verification and medicine compliance approval.';

commit;


-- Source: supabase/migrations/20261218205105_reference_catalog_browse.sql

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


-- Source: supabase/migrations/20261218205342_reference_catalog_authenticated_read.sql

begin;
-- تسجيل الدخول لا يحجب المرجع العام؛ تظل كتابة بيانات الصيدلية محمية.
alter policy providers_public_open_data on greencare.catalog_providers to anon, authenticated;
alter policy products_public_open_reference on greencare.global_products to anon, authenticated;
commit;
