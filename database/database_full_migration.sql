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


-- Source: supabase/migrations/20261219004950_pharmacy_pricing_offers.sql

begin;

-- مراجعة مستقلة عن السعر الذي يدخله الموظف؛ لا يستطيع العميل منح نفسه موافقة تنظيمية.
create table greencare.product_pricing_reviews (
 pharmacy_id uuid not null,
 product_id uuid not null,
 rule text not null check(rule in ('unreviewed','unregulated','fixed_price')),
 official_price numeric(12,2) check(official_price >= 0),
 currency text not null default 'EGP' check(currency='EGP'),
 package_description text not null check(length(btrim(package_description))>0),
 evidence_url text,
 reviewed_at timestamptz,
 primary key(pharmacy_id,product_id),
 foreign key(pharmacy_id,product_id) references greencare.products(pharmacy_id,id),
 check(rule='unreviewed' or (evidence_url is not null and reviewed_at is not null)),
 check(rule<>'fixed_price' or official_price is not null)
);
create table greencare.product_offers (
 id uuid primary key default gen_random_uuid(),
 pharmacy_id uuid not null,
 product_id uuid not null,
 regular_price numeric(12,2) not null check(regular_price>0),
 promotional_price numeric(12,2) not null check(promotional_price>=0 and promotional_price<regular_price),
 currency text not null default 'EGP' check(currency='EGP'),
 starts_at timestamptz not null default now(),
 ends_at timestamptz,
 enabled boolean not null default true,
 created_by uuid not null references auth.users(id),
 updated_by uuid not null references auth.users(id),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 foreign key(pharmacy_id,product_id) references greencare.products(pharmacy_id,id),
 check(ends_at is null or ends_at>starts_at)
);
create index offers_product_window on greencare.product_offers(pharmacy_id,product_id,starts_at,ends_at) where enabled;
create table greencare.price_change_audit (
 id uuid primary key default gen_random_uuid(), pharmacy_id uuid not null,
 product_id uuid not null, actor_id uuid not null references auth.users(id),
 action text not null, before_value jsonb, after_value jsonb not null,
 request_id uuid not null, created_at timestamptz not null default now(),
 foreign key(pharmacy_id,product_id) references greencare.products(pharmacy_id,id)
);
create index price_audit_tenant on greencare.price_change_audit(pharmacy_id,created_at desc);
create table greencare.pricing_requests (
 pharmacy_id uuid not null references greencare.pharmacies(id),
 request_id uuid not null, actor_id uuid not null references auth.users(id),
 payload jsonb not null, response jsonb not null, created_at timestamptz not null default now(),
 primary key(pharmacy_id,request_id)
);

alter table greencare.product_pricing_reviews enable row level security;
alter table greencare.product_offers enable row level security;
alter table greencare.price_change_audit enable row level security;
alter table greencare.pricing_requests enable row level security;
revoke all on greencare.product_pricing_reviews,greencare.product_offers,greencare.price_change_audit,greencare.pricing_requests from public,anon,authenticated;
grant select on greencare.product_pricing_reviews,greencare.product_offers,greencare.price_change_audit to authenticated;
create policy pricing_review_member on greencare.product_pricing_reviews for select to authenticated
using(greencare_private.has_pharmacy_role(pharmacy_id,array['owner','pharmacist']));
create policy offers_member on greencare.product_offers for select to authenticated
using(greencare_private.has_pharmacy_role(pharmacy_id,array['owner','pharmacist']));
create policy price_audit_member on greencare.price_change_audit for select to authenticated
using(greencare_private.has_pharmacy_role(pharmacy_id,array['owner','pharmacist']));

-- لا نشر لدواء بسعر غير مثبت؛ إدخال مسودة لا يعد موافقة على البيع.
create function greencare_private.guard_regulated_publication() returns trigger
language plpgsql security definer set search_path='' as $f$
begin
 if new.product_kind='medicine' and new.listing_status='published' and not exists(
  select 1 from greencare.product_pricing_reviews r
  where r.pharmacy_id=new.pharmacy_id and r.product_id=new.id and r.rule='fixed_price'
   and r.official_price=new.selling_price and r.reviewed_at is not null
 ) then raise exception using errcode='23514',message='Verified regulated package price required'; end if;
 return new;
end;
$f$;
revoke all on function greencare_private.guard_regulated_publication() from public,anon,authenticated;
create trigger guard_regulated_publication before insert or update on greencare.products
for each row execute function greencare_private.guard_regulated_publication();

create function greencare_private.pricing_audit_immutable() returns trigger
language plpgsql set search_path='' as $f$
begin raise exception using errcode='55000',message='Price history is append-only'; end;
$f$;
revoke all on function greencare_private.pricing_audit_immutable() from public,anon,authenticated;
create trigger pricing_audit_immutable before update or delete on greencare.price_change_audit
for each row execute function greencare_private.pricing_audit_immutable();

-- قفل المنتج يسلسل التسعير والعروض؛ الطلب المكرر يجب أن يطابق صاحبه ومحتواه.
create function greencare.set_pharmacy_price(p_pharmacy_id uuid,p_product_id uuid,p_price numeric,p_request_id uuid)
returns jsonb language plpgsql security definer set search_path='' as $f$
declare item greencare.products; review greencare.product_pricing_reviews;
 previous greencare.pricing_requests; body jsonb; result jsonb;
begin
 if not greencare_private.has_pharmacy_role(p_pharmacy_id,array['owner','pharmacist']) then
  raise exception using errcode='42501',message='Not authorized'; end if;
 if p_request_id is null or p_price is null or p_price<0 or p_price<>round(p_price,2) then
  raise exception using errcode='22023',message='Invalid price or request'; end if;
 select * into item from greencare.products where pharmacy_id=p_pharmacy_id and id=p_product_id for update;
 if not found then raise exception using errcode='P0002',message='Product unavailable'; end if;
 body:=jsonb_build_object('action','price','product',p_product_id,'price',p_price);
 select * into previous from greencare.pricing_requests where pharmacy_id=p_pharmacy_id and request_id=p_request_id;
 if found then
  if previous.actor_id<>auth.uid() or previous.payload<>body then
   raise exception using errcode='22023',message='Request key already used'; end if;
  return previous.response;
 end if;
 select * into review from greencare.product_pricing_reviews where pharmacy_id=p_pharmacy_id and product_id=p_product_id for share;
 if not found or review.rule='unreviewed' then raise exception using errcode='42501',message='Pricing requires authorized regulatory review'; end if;
 if (item.product_kind='medicine' and review.rule<>'fixed_price') or
    (review.rule='fixed_price' and p_price<>review.official_price) then
  raise exception using errcode='42501',message='Regulated price cannot be changed'; end if;
 if exists(select 1 from greencare.product_offers where pharmacy_id=p_pharmacy_id and product_id=p_product_id and enabled and (ends_at is null or ends_at>statement_timestamp())) then
  raise exception using errcode='22023',message='Disable existing offers before repricing'; end if;
 update greencare.products set selling_price=p_price,updated_at=now() where pharmacy_id=p_pharmacy_id and id=p_product_id;
 result:=jsonb_build_object('product_id',p_product_id,'regular_price',p_price,'currency','EGP');
 insert into greencare.price_change_audit(pharmacy_id,product_id,actor_id,action,before_value,after_value,request_id)
 values(p_pharmacy_id,p_product_id,auth.uid(),'regular_price',jsonb_build_object('price',item.selling_price),result,p_request_id);
 insert into greencare.pricing_requests values(p_pharmacy_id,p_request_id,auth.uid(),body,result,now());
 return result;
end;
$f$;

create function greencare.save_product_offer(p_pharmacy_id uuid,p_product_id uuid,p_request_id uuid,
 p_promotional_price numeric,p_start_local timestamp default null,p_end_local timestamp default null,
 p_enabled boolean default true,p_offer_id uuid default null)
returns jsonb language plpgsql security definer set search_path='' as $f$
declare item greencare.products; review greencare.product_pricing_reviews;
 previous greencare.pricing_requests; offer greencare.product_offers; old_offer jsonb;
 body jsonb; result jsonb; start_time timestamptz; end_time timestamptz;
begin
 if not greencare_private.has_pharmacy_role(p_pharmacy_id,array['owner','pharmacist']) then
  raise exception using errcode='42501',message='Not authorized'; end if;
 if p_request_id is null or p_enabled is null then raise exception using errcode='22023',message='Invalid request'; end if;
 select * into item from greencare.products where pharmacy_id=p_pharmacy_id and id=p_product_id for update;
 if not found then raise exception using errcode='P0002',message='Product unavailable'; end if;
 body:=jsonb_build_object('action','offer','product',p_product_id,'price',p_promotional_price,
 'start',p_start_local,'end',p_end_local,'enabled',p_enabled,'offer',p_offer_id);
 select * into previous from greencare.pricing_requests where pharmacy_id=p_pharmacy_id and request_id=p_request_id;
 if found then
  if previous.actor_id<>auth.uid() or previous.payload<>body then raise exception using errcode='22023',message='Request key already used'; end if;
  return previous.response;
 end if;
 if p_offer_id is not null then
  select * into offer from greencare.product_offers where pharmacy_id=p_pharmacy_id and product_id=p_product_id and id=p_offer_id for update;
  if not found then raise exception using errcode='P0002',message='Offer unavailable'; end if;
  old_offer:=to_jsonb(offer);
 end if;
 -- تعطيل عرض قائم متاح دائماً للمخول حتى عند سحب الموافقة التنظيمية.
 if p_enabled or p_offer_id is null then
  select * into review from greencare.product_pricing_reviews where pharmacy_id=p_pharmacy_id and product_id=p_product_id for share;
  if not found or review.rule<>'unregulated' or item.product_kind='medicine' then
   raise exception using errcode='42501',message='Promotion not approved for this product'; end if;
  if p_promotional_price is null or p_promotional_price<0 or p_promotional_price>=item.selling_price or p_promotional_price<>round(p_promotional_price,2) then
   raise exception using errcode='22023',message='Invalid promotional price'; end if;
  start_time:=coalesce(p_start_local at time zone 'Africa/Cairo',statement_timestamp());
  end_time:=p_end_local at time zone 'Africa/Cairo';
  if end_time is not null and (end_time<=start_time or end_time<=statement_timestamp()) then
   raise exception using errcode='22023',message='Invalid offer dates'; end if;
  if p_enabled and exists(select 1 from greencare.product_offers o where o.pharmacy_id=p_pharmacy_id and o.product_id=p_product_id
   and o.enabled and (p_offer_id is null or o.id<>p_offer_id)
   and tstzrange(o.starts_at,o.ends_at,'[)') && tstzrange(start_time,end_time,'[)')) then
   raise exception using errcode='23505',message='Conflicting offer period'; end if;
 end if;
 if p_offer_id is null then
  insert into greencare.product_offers(pharmacy_id,product_id,regular_price,promotional_price,starts_at,ends_at,enabled,created_by,updated_by)
  values(p_pharmacy_id,p_product_id,item.selling_price,p_promotional_price,start_time,end_time,p_enabled,auth.uid(),auth.uid()) returning * into offer;
 elsif not p_enabled then
  update greencare.product_offers set enabled=false,updated_by=auth.uid(),updated_at=now() where id=p_offer_id returning * into offer;
 else
  update greencare.product_offers set regular_price=item.selling_price,promotional_price=p_promotional_price,starts_at=start_time,ends_at=end_time,
   enabled=true,updated_by=auth.uid(),updated_at=now() where id=p_offer_id returning * into offer;
 end if;
 result:=to_jsonb(offer);
 insert into greencare.price_change_audit(pharmacy_id,product_id,actor_id,action,before_value,after_value,request_id)
 values(p_pharmacy_id,p_product_id,auth.uid(),'offer',old_offer,result,p_request_id);
 insert into greencare.pricing_requests values(p_pharmacy_id,p_request_id,auth.uid(),body,result,now());
 return result;
end;
$f$;

-- السعر الفعلي مشتق من ساعة الخادم؛ انتهاء العرض يعيد السعر العادي دون مهمة مجدولة.
create view greencare.effective_product_prices with(security_invoker=true) as
select p.pharmacy_id,p.id as product_id,p.selling_price as regular_price,
 coalesce(o.promotional_price,p.selling_price) as effective_price,'EGP'::text as currency,
 o.id as offer_id,o.ends_at
from greencare.products p left join lateral(
 select offer.id,offer.promotional_price,offer.ends_at from greencare.product_offers offer
 join greencare.product_pricing_reviews r on r.pharmacy_id=offer.pharmacy_id and r.product_id=offer.product_id
 where offer.pharmacy_id=p.pharmacy_id and offer.product_id=p.id and offer.enabled
 and r.rule='unregulated' and p.product_kind<>'medicine' and offer.regular_price=p.selling_price
 and offer.starts_at<=statement_timestamp() and (offer.ends_at is null or offer.ends_at>statement_timestamp())
 order by offer.starts_at desc limit 1
) o on true;
revoke all on greencare.effective_product_prices from public,anon,authenticated;
grant select on greencare.effective_product_prices to authenticated;
revoke all on function greencare.set_pharmacy_price(uuid,uuid,numeric,uuid) from public,anon;
revoke all on function greencare.save_product_offer(uuid,uuid,uuid,numeric,timestamp,timestamp,boolean,uuid) from public,anon;
grant execute on function greencare.set_pharmacy_price(uuid,uuid,numeric,uuid) to authenticated;
grant execute on function greencare.save_product_offer(uuid,uuid,uuid,numeric,timestamp,timestamp,boolean,uuid) to authenticated;
comment on table greencare.product_pricing_reviews is 'Server-reviewed product/package-specific pricing evidence; no client approval writes.';
comment on table greencare.price_change_audit is 'Append-only actor-derived EGP price and promotion history.';
commit;


-- Source: supabase/migrations/20261219005209_server_price_quote.sql

begin;
-- لا يقرأ العميل جدول العروض الداخلي؛ تعاد أسعار فعالة موحدة من ساعة الخادم.
revoke select on greencare.effective_product_prices from authenticated;
create function greencare.quote_pharmacy_prices(p_pharmacy_id uuid,p_product_ids uuid[])
returns table(product_id uuid,regular_price numeric,effective_price numeric,currency text,offer_id uuid,ends_at timestamptz)
language plpgsql stable security definer set search_path='' as $f$
begin
 if auth.uid() is null then raise exception using errcode='42501',message='Authenticated identity required'; end if;
 if p_product_ids is null or cardinality(p_product_ids)>100 then
  raise exception using errcode='22023',message='Invalid quote bounds'; end if;
 return query select prices.product_id,prices.regular_price,prices.effective_price,prices.currency,prices.offer_id,prices.ends_at
 from greencare.effective_product_prices prices
 join greencare.products p on p.id=prices.product_id and p.pharmacy_id=prices.pharmacy_id
 where p.pharmacy_id=p_pharmacy_id and p.id=any(p_product_ids) and (
  greencare_private.has_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','cashier','warehouse'])
  or (p.listing_status='published' and p.verification_status='verified'
   and (p.product_kind<>'medicine' or p.compliance_status='approved'))
 );
end;
$f$;
revoke all on function greencare.quote_pharmacy_prices(uuid,uuid[]) from public,anon;
grant execute on function greencare.quote_pharmacy_prices(uuid,uuid[]) to authenticated;
commit;


-- Source: supabase/migrations/20261219005635_community_catalog_provenance.sql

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


-- Source: supabase/migrations/20261219005852_private_rpc_implementations.sql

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
