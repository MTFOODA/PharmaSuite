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


-- Source: supabase/migrations/20261219185648_accounts_business_runtime.sql

begin;

-- الهوية وكلمة المرور ملك Supabase Auth؛ لا نخزن نسخة أخرى من كلمة المرور أو هاشها.
create table greencare.accounts (
 user_id uuid primary key references auth.users(id) on delete restrict,
 username text not null unique check(username=lower(username) and username ~ '^[a-z0-9][a-z0-9_.-]{2,31}$'),
 email text not null unique check(email=lower(email) and length(email) between 3 and 254),
 active boolean not null default true,
 password_change_required boolean not null default true,
 password_changed_at timestamptz,
 created_by uuid references auth.users(id),
 created_at timestamptz not null default now()
);
create index accounts_created_by_idx on greencare.accounts(created_by);
create table greencare.platform_admins (
 user_id uuid primary key references greencare.accounts(user_id) on delete restrict,
 active boolean not null default true,
 created_at timestamptz not null default now()
);
create table greencare.account_provisioning_requests (
 request_id uuid primary key,
 actor_id uuid not null references greencare.accounts(user_id),
 username text not null unique,
 email text not null unique,
 pharmacy_id uuid not null,
 pharmacy_name text,
 member_role text not null check(member_role in ('owner','pharmacist','cashier','warehouse')),
 payload jsonb not null,
 user_id uuid references auth.users(id),
 completed_at timestamptz,
 created_at timestamptz not null default now()
);
create index account_provision_actor_idx on greencare.account_provisioning_requests(actor_id);
create index account_provision_user_idx on greencare.account_provisioning_requests(user_id);
create table greencare.account_audit (
 id bigint generated always as identity primary key,
 actor_id uuid not null references auth.users(id),
 subject_id uuid references auth.users(id),
 pharmacy_id uuid references greencare.pharmacies(id),
 action text not null,
 created_at timestamptz not null default now()
);
create index account_audit_actor_idx on greencare.account_audit(actor_id,created_at desc);
create index account_audit_subject_idx on greencare.account_audit(subject_id);
create index account_audit_tenant_idx on greencare.account_audit(pharmacy_id,created_at desc);
create table greencare.login_throttles (
 bucket text primary key,
 window_start timestamptz not null default now(),
 attempts integer not null default 0 check(attempts>=0)
);

create function greencare_private.actor_is_platform_admin(p_actor uuid) returns boolean
language sql stable security definer set search_path='' as $$
 select exists(select 1 from greencare.platform_admins a join greencare.accounts u on u.user_id=a.user_id
 where a.user_id=p_actor and a.active and u.active and not u.password_change_required)
$$;
revoke all on function greencare_private.actor_is_platform_admin(uuid) from public,anon,authenticated;
grant execute on function greencare_private.actor_is_platform_admin(uuid) to service_role;

create function greencare_private.is_platform_admin() returns boolean
language sql stable security definer set search_path='' as $$
 select auth.uid() is not null and greencare_private.actor_is_platform_admin(auth.uid())
$$;
revoke all on function greencare_private.is_platform_admin() from public,anon;
grant execute on function greencare_private.is_platform_admin() to authenticated;

-- إيقاف الحساب وفرض تغيير كلمة البداية يعملان في الخادم، وليس بإخفاء الأزرار فقط.
create or replace function greencare_private.has_pharmacy_role(p_pharmacy_id uuid,p_roles text[]) returns boolean
language sql stable security definer set search_path='' as $$
 select exists(select 1 from greencare.pharmacy_memberships m join greencare.accounts a on a.user_id=m.user_id
 where m.pharmacy_id=p_pharmacy_id and m.user_id=auth.uid() and m.status='active'
 and m.role=any(p_roles) and a.active and not a.password_change_required)
$$;
create or replace function greencare_private.has_any_pharmacy_role(p_roles text[]) returns boolean
language sql stable security definer set search_path='' as $$
 select exists(select 1 from greencare.pharmacy_memberships m join greencare.accounts a on a.user_id=m.user_id
 where m.user_id=auth.uid() and m.status='active' and m.role=any(p_roles)
 and a.active and not a.password_change_required)
$$;

create function greencare_private.account_context() returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 if auth.uid() is null then raise insufficient_privilege using message='Authentication required'; end if;
 select jsonb_build_object('user_id',a.user_id,'username',a.username,'active',a.active,
  'password_change_required',a.password_change_required,'is_platform_admin',greencare_private.is_platform_admin(),
  'memberships',coalesce((select jsonb_agg(jsonb_build_object('pharmacy_id',m.pharmacy_id,'name',p.name,'role',m.role))
  from greencare.pharmacy_memberships m join greencare.pharmacies p on p.id=m.pharmacy_id
  where m.user_id=a.user_id and m.status='active'),'[]'::jsonb)) into result
 from greencare.accounts a where a.user_id=auth.uid();
 if result is null then raise insufficient_privilege using message='Account has not been provisioned'; end if;
 return result;
end $$;
create function greencare.account_context() returns jsonb language sql security invoker set search_path=''
as $$ select greencare_private.account_context() $$;
revoke all on function greencare_private.account_context(),greencare.account_context() from public,anon;
grant execute on function greencare_private.account_context(),greencare.account_context() to authenticated;

-- وظائف الخدمة التالية لا تقبل هوية الفاعل من Flutter؛ تستخرجها Edge Function من JWT موثَّق.
create function greencare_private.reserve_account_provision(
 p_actor uuid,p_request_id uuid,p_username text,p_email text,p_role text,
 p_pharmacy_id uuid default null,p_pharmacy_name text default null
) returns jsonb language plpgsql security definer set search_path='' as $$
declare request greencare.account_provisioning_requests; data jsonb; tenant uuid;
begin
 p_username:=lower(btrim(p_username)); p_email:=lower(btrim(p_email));
 if p_username is null or p_username !~ '^[a-z0-9][a-z0-9_.-]{2,31}$'
 or p_email is null or length(p_email)>254 or p_email !~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'
 or p_request_id is null then raise invalid_parameter_value using message='Invalid account details'; end if;
 if p_role is null or p_role not in ('owner','pharmacist','cashier','warehouse') then raise invalid_parameter_value using message='Invalid role'; end if;
 if p_pharmacy_id is null then
  if not greencare_private.actor_is_platform_admin(p_actor) or p_role<>'owner'
    or p_pharmacy_name is null or length(btrim(p_pharmacy_name)) not between 1 and 200 then
   raise insufficient_privilege using message='Only a platform administrator can provision a pharmacy owner'; end if;
 elsif not greencare_private.actor_is_platform_admin(p_actor) and not exists(
  select 1 from greencare.pharmacy_memberships m join greencare.accounts a on a.user_id=m.user_id
  where m.pharmacy_id=p_pharmacy_id and m.user_id=p_actor and m.role='owner' and m.status='active'
  and a.active and not a.password_change_required and p_role in ('pharmacist','cashier','warehouse')) then
  raise insufficient_privilege using message='Only this pharmacy owner can provision its staff';
 end if;
 if p_pharmacy_id is not null and not exists(select 1 from greencare.pharmacies where id=p_pharmacy_id) then
  raise invalid_parameter_value using message='Unknown pharmacy'; end if;
 data:=jsonb_build_object('username',p_username,'email',p_email,'role',p_role,'pharmacy_id',p_pharmacy_id,'pharmacy_name',p_pharmacy_name);
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_request_id::text,0));
 select * into request from greencare.account_provisioning_requests where request_id=p_request_id for update;
 if found then
  if request.actor_id<>p_actor or request.payload<>data then raise invalid_parameter_value using message='Request key conflict'; end if;
 else
  if exists(select 1 from greencare.accounts where username=p_username or email=p_email) then
   raise unique_violation using message='Username or email already exists'; end if;
  tenant:=coalesce(p_pharmacy_id,gen_random_uuid());
  insert into greencare.account_provisioning_requests(request_id,actor_id,username,email,member_role,pharmacy_id,pharmacy_name,payload)
  values(p_request_id,p_actor,p_username,p_email,p_role,tenant,case when p_pharmacy_id is null then btrim(p_pharmacy_name) end,data) returning * into request;
 end if;
 return jsonb_build_object('request_id',request.request_id,'user_id',request.user_id,'pharmacy_id',request.pharmacy_id,'completed',request.completed_at is not null);
end $$;

create function greencare_private.find_provisioned_identity(p_request_id uuid) returns uuid
language sql stable security definer set search_path='' as $$
 select u.id from auth.users u join greencare.account_provisioning_requests r on lower(u.email)=r.email
 where r.request_id=p_request_id and u.raw_app_meta_data->>'greencare_provisioning_request'=p_request_id::text
$$;

create function greencare_private.finish_account_provision(p_actor uuid,p_request_id uuid,p_user_id uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare request greencare.account_provisioning_requests;
begin
 select * into strict request from greencare.account_provisioning_requests where request_id=p_request_id for update;
 if request.actor_id<>p_actor then raise insufficient_privilege; end if;
 -- يعيد فحص الصلاحية بعد استدعاء Auth حتى لا يكمل موظف سُحبت صلاحيته أثناء الطلب.
 perform greencare_private.reserve_account_provision(p_actor,p_request_id,request.username,request.email,request.member_role,
  case when request.pharmacy_name is null then request.pharmacy_id end,request.pharmacy_name);
 if request.completed_at is not null then return jsonb_build_object('user_id',request.user_id,'pharmacy_id',request.pharmacy_id); end if;
 if not exists(select 1 from auth.users u where u.id=p_user_id and lower(u.email)=request.email
  and u.raw_app_meta_data->>'greencare_provisioning_request'=p_request_id::text) then raise insufficient_privilege using message='Identity does not belong to this request'; end if;
 if request.pharmacy_name is not null then insert into greencare.pharmacies(id,name) values(request.pharmacy_id,request.pharmacy_name); end if;
 insert into greencare.accounts(user_id,username,email,created_by) values(p_user_id,request.username,request.email,p_actor);
 insert into greencare.profiles(id,display_name) values(p_user_id,request.username);
 insert into greencare.pharmacy_memberships(pharmacy_id,user_id,role) values(request.pharmacy_id,p_user_id,request.member_role);
 insert into greencare.account_audit(actor_id,subject_id,pharmacy_id,action) values(p_actor,p_user_id,request.pharmacy_id,'account_provisioned');
 update greencare.account_provisioning_requests set user_id=p_user_id,completed_at=now() where request_id=p_request_id;
 return jsonb_build_object('user_id',p_user_id,'pharmacy_id',request.pharmacy_id);
end $$;

create function greencare_private.resolve_account_login(p_username text,p_bucket text) returns text
language plpgsql security definer set search_path='' as $$
declare count_attempts integer; result text;
begin
 insert into greencare.login_throttles(bucket,attempts) values(p_bucket,1)
 on conflict(bucket) do update set attempts=case when greencare.login_throttles.window_start<now()-interval '15 minutes' then 1 else greencare.login_throttles.attempts+1 end,
 window_start=case when greencare.login_throttles.window_start<now()-interval '15 minutes' then now() else greencare.login_throttles.window_start end
 returning attempts into count_attempts;
 if count_attempts>15 then return null; end if;
 select email into result from greencare.accounts where username=lower(btrim(p_username)) and active;
 return result;
end $$;
create function greencare_private.finish_password_change(p_user_id uuid) returns void
language plpgsql security definer set search_path='' as $$
begin
 update greencare.accounts set password_change_required=false,password_changed_at=now() where user_id=p_user_id and active;
 if not found then raise insufficient_privilege; end if;
 insert into greencare.account_audit(actor_id,subject_id,action) values(p_user_id,p_user_id,'password_changed');
end $$;

-- بوابات الخدمة مكشوفة كأغلفة invoker فقط، وتنفيذها ممنوع على المستخدمين العاديين.
create function greencare.reserve_account_provision(p_actor uuid,p_request_id uuid,p_username text,p_email text,p_role text,p_pharmacy_id uuid default null,p_pharmacy_name text default null)
returns jsonb language sql security invoker set search_path='' as $$select greencare_private.reserve_account_provision(p_actor,p_request_id,p_username,p_email,p_role,p_pharmacy_id,p_pharmacy_name)$$;
create function greencare.find_provisioned_identity(p_request_id uuid) returns uuid language sql security invoker set search_path='' as $$select greencare_private.find_provisioned_identity(p_request_id)$$;
create function greencare.finish_account_provision(p_actor uuid,p_request_id uuid,p_user_id uuid) returns jsonb language sql security invoker set search_path='' as $$select greencare_private.finish_account_provision(p_actor,p_request_id,p_user_id)$$;
create function greencare.resolve_account_login(p_username text,p_bucket text) returns text language sql security invoker set search_path='' as $$select greencare_private.resolve_account_login(p_username,p_bucket)$$;
create function greencare.finish_password_change(p_user_id uuid) returns void language sql security invoker set search_path='' as $$select greencare_private.finish_password_change(p_user_id)$$;
do $$ declare item record; begin
 for item in select n.nspname,p.proname,pg_get_function_identity_arguments(p.oid) args from pg_proc p join pg_namespace n on n.oid=p.pronamespace
 where n.nspname in ('greencare','greencare_private') and p.proname in ('reserve_account_provision','find_provisioned_identity','finish_account_provision','resolve_account_login','finish_password_change') loop
 execute format('revoke all on function %I.%I(%s) from public,anon,authenticated',item.nspname,item.proname,item.args);
 execute format('grant execute on function %I.%I(%s) to service_role',item.nspname,item.proname,item.args);
 end loop;
end $$;
grant usage on schema greencare,greencare_private to service_role;

do $$ declare item text; begin
 foreach item in array array['accounts','platform_admins','account_provisioning_requests','account_audit','login_throttles'] loop
 execute format('alter table greencare.%I enable row level security',item);
 execute format('revoke all on greencare.%I from public,anon,authenticated,service_role',item);
 end loop;
end $$;
grant select on greencare.accounts,greencare.platform_admins,greencare.account_audit to authenticated;
create policy accounts_read on greencare.accounts for select to authenticated
 using(user_id=(select auth.uid()) or (select greencare_private.is_platform_admin()) or exists(
 select 1 from greencare.pharmacy_memberships m where m.user_id=accounts.user_id
 and greencare_private.has_pharmacy_role(m.pharmacy_id,array['owner'])));
create policy admins_read_self on greencare.platform_admins for select to authenticated using(user_id=(select auth.uid()));
create policy account_audit_read on greencare.account_audit for select to authenticated using((select greencare_private.is_platform_admin()) or greencare_private.has_pharmacy_role(pharmacy_id,array['owner']));
create policy pharmacies_admin_read on greencare.pharmacies for select to authenticated using((select greencare_private.is_platform_admin()));
create policy memberships_admin_read on greencare.pharmacy_memberships for select to authenticated using((select greencare_private.is_platform_admin()));
create trigger account_audit_immutable before update or delete on greencare.account_audit for each row execute function greencare_private.pricing_audit_immutable();

commit;


-- Source: supabase/migrations/20261219190105_pharmacy_operations.sql

begin;

-- كل علاقة تشغيلية تربط هوية الصيدلية مع هوية السجل لمنع الربط بين مستأجرين.
create table greencare.stock_locations (
 id uuid primary key default gen_random_uuid(), pharmacy_id uuid not null references greencare.pharmacies(id),
 name text not null check(length(btrim(name)) between 1 and 200), location_type text not null check(location_type in ('store','warehouse')),
 active boolean not null default true, unique(pharmacy_id,id)
);
create table greencare.storage_units (
 id uuid primary key default gen_random_uuid(), pharmacy_id uuid not null, location_id uuid not null, parent_id uuid,
 code text not null check(length(btrim(code)) between 1 and 80), name_en text not null check(length(btrim(name_en)) between 1 and 200), name_ar text,
 kind text not null check(kind in ('cabinet','shelf','drawer')), classification text not null default '',
 unique(pharmacy_id,id), unique(pharmacy_id,location_id,id), unique(pharmacy_id,location_id,code),
 foreign key(pharmacy_id,location_id) references greencare.stock_locations(pharmacy_id,id),
 foreign key(pharmacy_id,location_id,parent_id) references greencare.storage_units(pharmacy_id,location_id,id),
 check((kind='cabinet' and parent_id is null) or (kind in ('shelf','drawer') and parent_id is not null))
);
create index storage_parent_idx on greencare.storage_units(pharmacy_id,location_id,parent_id);
create table greencare.suppliers (
 id uuid primary key default gen_random_uuid(), pharmacy_id uuid not null references greencare.pharmacies(id),
 name text not null check(length(btrim(name)) between 1 and 200), phone text, email text, address text, notes text,
 active boolean not null default true, created_at timestamptz not null default now(), unique(pharmacy_id,id)
);
create table greencare.purchases (
 id uuid primary key default gen_random_uuid(), pharmacy_id uuid not null, supplier_id uuid not null,
 reference text, purchase_date date not null default ((now() at time zone 'Africa/Cairo')::date),
 total numeric(14,2) not null check(total>=0), currency text not null default 'EGP' check(currency='EGP'),
 posted_by uuid not null references auth.users(id), posted_at timestamptz not null default now(), unique(pharmacy_id,id),
 foreign key(pharmacy_id,supplier_id) references greencare.suppliers(pharmacy_id,id)
);
create index purchases_supplier_idx on greencare.purchases(pharmacy_id,supplier_id,posted_at desc);
create index purchases_actor_idx on greencare.purchases(posted_by);
create unique index purchase_invoice_unique on greencare.purchases(pharmacy_id,supplier_id,reference) where reference is not null;
create table greencare.stock_batches (
 id uuid primary key default gen_random_uuid(), pharmacy_id uuid not null, product_id uuid not null,
 lot_number text not null check(length(btrim(lot_number)) between 1 and 100), expires_on date,
 unit_cost numeric(12,2) not null check(unit_cost>=0), status text not null default 'available' check(status in ('available','quarantined','recalled')),
 received_at timestamptz not null default now(), unique(pharmacy_id,id),
 foreign key(pharmacy_id,product_id) references greencare.products(pharmacy_id,id)
);
create index batches_product_expiry_idx on greencare.stock_batches(pharmacy_id,product_id,expires_on);
create table greencare.purchase_lines (
 id uuid primary key default gen_random_uuid(), pharmacy_id uuid not null, purchase_id uuid not null, product_id uuid not null, batch_id uuid not null,
 quantity integer not null check(quantity>0), unit_cost numeric(12,2) not null check(unit_cost>=0),
 foreign key(pharmacy_id,purchase_id) references greencare.purchases(pharmacy_id,id),
 foreign key(pharmacy_id,product_id) references greencare.products(pharmacy_id,id),
 foreign key(pharmacy_id,batch_id) references greencare.stock_batches(pharmacy_id,id)
);
create index purchase_lines_parent_idx on greencare.purchase_lines(pharmacy_id,purchase_id);
create index purchase_lines_product_idx on greencare.purchase_lines(pharmacy_id,product_id);
create index purchase_lines_batch_idx on greencare.purchase_lines(pharmacy_id,batch_id);
create table greencare.stock_balances (
 id uuid primary key default gen_random_uuid(), pharmacy_id uuid not null, batch_id uuid not null, location_id uuid not null, storage_unit_id uuid,
 quantity_on_hand integer not null default 0 check(quantity_on_hand>=0), quantity_reserved integer not null default 0 check(quantity_reserved>=0 and quantity_reserved<=quantity_on_hand),
 unique(pharmacy_id,id), unique nulls not distinct(pharmacy_id,batch_id,location_id,storage_unit_id),
 foreign key(pharmacy_id,batch_id) references greencare.stock_batches(pharmacy_id,id),
 foreign key(pharmacy_id,location_id) references greencare.stock_locations(pharmacy_id,id),
 foreign key(pharmacy_id,location_id,storage_unit_id) references greencare.storage_units(pharmacy_id,location_id,id)
);
create index balances_location_idx on greencare.stock_balances(pharmacy_id,location_id,storage_unit_id);
create table greencare.business_requests (
 pharmacy_id uuid not null references greencare.pharmacies(id), request_id uuid not null,
 actor_id uuid not null references auth.users(id), operation text not null, payload jsonb not null, response jsonb not null,
 created_at timestamptz not null default now(), primary key(pharmacy_id,request_id)
);
create index business_requests_actor_idx on greencare.business_requests(actor_id);
create table greencare.stock_movements (
 id bigint generated always as identity primary key, pharmacy_id uuid not null, balance_id uuid not null,
 quantity_delta integer not null, reserved_delta integer not null default 0,
 reason text not null check(reason in ('purchase','transfer','sale','reservation','release','adjustment','return')),
 reference_id uuid not null, actor_id uuid not null references auth.users(id), created_at timestamptz not null default now(),
 foreign key(pharmacy_id,balance_id) references greencare.stock_balances(pharmacy_id,id)
);
create index movements_balance_idx on greencare.stock_movements(pharmacy_id,balance_id,created_at desc);
create index movements_actor_idx on greencare.stock_movements(actor_id);
create table greencare.pharmacy_settings (
 pharmacy_id uuid primary key references greencare.pharmacies(id), address text, phone text,
 timezone text not null default 'Africa/Cairo' check(timezone='Africa/Cairo'),
 currency text not null default 'EGP' check(currency='EGP'), delivery_enabled boolean not null default false,
 delivery_fee numeric(12,2) not null default 0 check(delivery_fee>=0), updated_at timestamptz not null default now()
);
create table greencare.customer_addresses (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id),
 label text not null, address text not null check(length(btrim(address)) between 1 and 1000), phone text,
 created_at timestamptz not null default now(), unique(user_id,id)
);
create table greencare.favorites (
 user_id uuid not null references auth.users(id), pharmacy_id uuid not null, product_id uuid not null,
 created_at timestamptz not null default now(), primary key(user_id,pharmacy_id,product_id),
 foreign key(pharmacy_id,product_id) references greencare.products(pharmacy_id,id)
);
create index favorites_product_idx on greencare.favorites(pharmacy_id,product_id);
create table greencare.carts (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id), pharmacy_id uuid not null references greencare.pharmacies(id),
 updated_at timestamptz not null default now(), unique(user_id,pharmacy_id), unique(pharmacy_id,id)
);
create index carts_pharmacy_idx on greencare.carts(pharmacy_id,id);
create table greencare.cart_lines (
 pharmacy_id uuid not null, cart_id uuid not null, product_id uuid not null,
 quantity integer not null check(quantity between 1 and 999), primary key(cart_id,product_id),
 foreign key(pharmacy_id,cart_id) references greencare.carts(pharmacy_id,id),
 foreign key(pharmacy_id,product_id) references greencare.products(pharmacy_id,id)
);
create index cart_lines_tenant_idx on greencare.cart_lines(pharmacy_id,cart_id);
create index cart_lines_product_idx on greencare.cart_lines(pharmacy_id,product_id);
create table greencare.orders (
 id uuid primary key default gen_random_uuid(), pharmacy_id uuid not null references greencare.pharmacies(id),
 customer_id uuid references auth.users(id), created_by uuid not null references auth.users(id),
 channel text not null check(channel in ('pos','customer')),
 status text not null check(status in ('confirmed','processing','dispatched','completed','cancelled')),
 payment_status text not null default 'unpaid' check(payment_status in ('unpaid','cash_received','provider_verified','refunded')),
 currency text not null default 'EGP' check(currency='EGP'), subtotal numeric(14,2) not null check(subtotal>=0),
 delivery_fee numeric(12,2) not null default 0 check(delivery_fee>=0), total numeric(14,2) not null check(total=subtotal+delivery_fee),
 delivery_address_snapshot jsonb, created_at timestamptz not null default now(), unique(pharmacy_id,id)
);
create index orders_customer_idx on greencare.orders(customer_id,created_at desc);
create index orders_tenant_status_idx on greencare.orders(pharmacy_id,status,created_at desc);
create index orders_actor_idx on greencare.orders(created_by);
create table greencare.order_lines (
 id uuid primary key default gen_random_uuid(), pharmacy_id uuid not null, order_id uuid not null, product_id uuid not null,
 product_name_snapshot text not null, quantity integer not null check(quantity>0),
 regular_unit_price numeric(12,2) not null check(regular_unit_price>=0), discount_unit_amount numeric(12,2) not null check(discount_unit_amount>=0),
 final_unit_price numeric(12,2) not null check(final_unit_price>=0 and final_unit_price=regular_unit_price-discount_unit_amount),
 offer_id uuid, unique(pharmacy_id,id),
 foreign key(pharmacy_id,order_id) references greencare.orders(pharmacy_id,id),
 foreign key(pharmacy_id,product_id) references greencare.products(pharmacy_id,id)
);
create index order_lines_parent_idx on greencare.order_lines(pharmacy_id,order_id);
create index order_lines_product_idx on greencare.order_lines(pharmacy_id,product_id);
create table greencare.order_allocations (
 pharmacy_id uuid not null, order_line_id uuid not null, balance_id uuid not null, quantity integer not null check(quantity>0),
 primary key(order_line_id,balance_id),
 foreign key(pharmacy_id,order_line_id) references greencare.order_lines(pharmacy_id,id),
 foreign key(pharmacy_id,balance_id) references greencare.stock_balances(pharmacy_id,id)
);
create index allocations_balance_idx on greencare.order_allocations(pharmacy_id,balance_id);
create table greencare.order_events (
 id bigint generated always as identity primary key, pharmacy_id uuid not null, order_id uuid not null,
 actor_id uuid not null references auth.users(id), status text not null, created_at timestamptz not null default now(),
 foreign key(pharmacy_id,order_id) references greencare.orders(pharmacy_id,id)
);
create index order_events_parent_idx on greencare.order_events(pharmacy_id,order_id,created_at);
create index order_events_actor_idx on greencare.order_events(actor_id);
create table greencare.payment_attempts (
 id uuid primary key default gen_random_uuid(), pharmacy_id uuid not null, order_id uuid not null,
 provider text not null, external_id text, status text not null default 'pending' check(status in ('pending','verified','failed','refunded')),
 amount numeric(14,2) not null check(amount>=0), currency text not null default 'EGP' check(currency='EGP'),
 verified_at timestamptz, created_at timestamptz not null default now(),
 unique(provider,external_id), foreign key(pharmacy_id,order_id) references greencare.orders(pharmacy_id,id)
);
create index payment_order_idx on greencare.payment_attempts(pharmacy_id,order_id);
create table greencare.receipts (
 id uuid primary key default gen_random_uuid(), pharmacy_id uuid not null, order_id uuid not null,
 number bigint generated always as identity unique, snapshot jsonb not null, created_at timestamptz not null default now(),
 unique(pharmacy_id,order_id), foreign key(pharmacy_id,order_id) references greencare.orders(pharmacy_id,id)
);
create table greencare.prescription_submissions (
 id uuid primary key default gen_random_uuid(), pharmacy_id uuid not null references greencare.pharmacies(id),
 customer_id uuid not null references auth.users(id), order_id uuid, private_object_path text,
 status text not null default 'pending' check(status in ('pending','approved','rejected')),
 reviewed_by uuid references auth.users(id), reviewed_at timestamptz, created_at timestamptz not null default now(),
 foreign key(pharmacy_id,order_id) references greencare.orders(pharmacy_id,id)
);
create index prescriptions_customer_idx on greencare.prescription_submissions(customer_id,created_at desc);
create index prescriptions_tenant_idx on greencare.prescription_submissions(pharmacy_id,status);
create index prescriptions_order_idx on greencare.prescription_submissions(pharmacy_id,order_id);
create index prescriptions_reviewer_idx on greencare.prescription_submissions(reviewed_by);
create table greencare.catalog_reviews (
 id uuid primary key default gen_random_uuid(), global_product_id uuid references greencare.global_products(id),
 pharmacy_id uuid references greencare.pharmacies(id), product_id uuid,
 status text not null check(status in ('unverified','pending','verified','rejected')),
 evidence_url text, notes text, reviewer_id uuid references auth.users(id), created_at timestamptz not null default now(),
 foreign key(pharmacy_id,product_id) references greencare.products(pharmacy_id,id),
 check(global_product_id is not null or product_id is not null)
);
create index catalog_review_global_idx on greencare.catalog_reviews(global_product_id);
create index catalog_review_tenant_idx on greencare.catalog_reviews(pharmacy_id,product_id,created_at desc);
create index catalog_review_actor_idx on greencare.catalog_reviews(reviewer_id);
create table greencare.notifications (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id), pharmacy_id uuid references greencare.pharmacies(id),
 kind text not null, payload jsonb not null default '{}', read_at timestamptz, created_at timestamptz not null default now()
);
create index notifications_user_idx on greencare.notifications(user_id,created_at desc);
create index notifications_tenant_idx on greencare.notifications(pharmacy_id);

-- لا يوجد GRANT INSERT/UPDATE مباشر للمخزون أو المبيعات؛ الكتابة من RPC معاملاتي فقط.
do $$ declare name text; begin
 foreach name in array array['stock_locations','storage_units','suppliers','purchases','stock_batches','purchase_lines','stock_balances','business_requests','stock_movements','pharmacy_settings','customer_addresses','favorites','carts','cart_lines','orders','order_lines','order_allocations','order_events','payment_attempts','receipts','prescription_submissions','catalog_reviews','notifications'] loop
 execute format('alter table greencare.%I enable row level security',name);
 execute format('revoke all on greencare.%I from public,anon,authenticated,service_role',name);
 if name<>'business_requests' then execute format('grant select on greencare.%I to authenticated',name); end if;
 end loop;
 foreach name in array array['stock_locations','storage_units','stock_balances'] loop
 execute format('create policy tenant_read on greencare.%I for select to authenticated using(greencare_private.has_pharmacy_role(pharmacy_id,array[''owner'',''pharmacist'',''cashier'',''warehouse'']))',name);
 end loop;
 foreach name in array array['suppliers','purchases','stock_batches','purchase_lines','stock_movements','pharmacy_settings'] loop
 execute format('create policy tenant_read on greencare.%I for select to authenticated using(greencare_private.has_pharmacy_role(pharmacy_id,array[''owner'',''pharmacist'',''warehouse'']))',name);
 end loop;
 foreach name in array array['customer_addresses','favorites','carts','notifications'] loop
 execute format('create policy self_read on greencare.%I for select to authenticated using(user_id=(select auth.uid()))',name);
 end loop;
end $$;
create policy cart_lines_self on greencare.cart_lines for select to authenticated using(exists(select 1 from greencare.carts c where c.id=cart_id and c.user_id=(select auth.uid())));
create policy orders_read on greencare.orders for select to authenticated using(customer_id=(select auth.uid()) or greencare_private.has_pharmacy_role(pharmacy_id,array['owner','pharmacist','cashier']));
create policy order_lines_read on greencare.order_lines for select to authenticated using(exists(select 1 from greencare.orders o where o.id=order_id));
create policy allocations_read on greencare.order_allocations for select to authenticated using(greencare_private.has_pharmacy_role(pharmacy_id,array['owner','pharmacist','warehouse']));
create policy order_events_read on greencare.order_events for select to authenticated using(exists(select 1 from greencare.orders o where o.id=order_id));
create policy payments_read on greencare.payment_attempts for select to authenticated using(exists(select 1 from greencare.orders o where o.id=order_id));
create policy receipts_read on greencare.receipts for select to authenticated using(exists(select 1 from greencare.orders o where o.id=order_id));
create policy prescriptions_read on greencare.prescription_submissions for select to authenticated using(customer_id=(select auth.uid()) or greencare_private.has_pharmacy_role(pharmacy_id,array['owner','pharmacist']));
create policy catalog_reviews_read on greencare.catalog_reviews for select to authenticated using((select greencare_private.is_platform_admin()) or greencare_private.has_pharmacy_role(pharmacy_id,array['owner','pharmacist']));
do $$ declare name text; begin
 foreach name in array array['stock_movements','order_lines','order_events','receipts','purchase_lines','purchases','catalog_reviews'] loop
 execute format('create trigger immutable_records before update or delete on greencare.%I for each row execute function greencare_private.pricing_audit_immutable()',name);
 end loop;
end $$;

-- تغييرات التشغيل تضيف لاحقاً دوال الكتابة؛ غياب الدالة لا يُعالج بفتح الجدول.
commit;


-- Source: supabase/migrations/20261220052253_business_workflows.sql

begin;

-- فحص الهوية والدور يسبق كل كتابة؛ لا يمكن استخدام RPC بمستخدم عابر للصيدليات.
create function greencare_private.require_pharmacy_role(p_pharmacy_id uuid,p_roles text[]) returns void
language plpgsql stable security definer set search_path='' as $$ begin
 if auth.uid() is null or not greencare_private.has_pharmacy_role(p_pharmacy_id,p_roles) then
  raise insufficient_privilege using message='Pharmacy role required'; end if;
end $$;
revoke all on function greencare_private.require_pharmacy_role(uuid,text[]) from public,anon,authenticated;

create function greencare_private.begin_business_request(p_pharmacy_id uuid,p_request_id uuid,p_operation text,p_payload jsonb) returns jsonb
language plpgsql security definer set search_path='' as $$
declare existing greencare.business_requests;
begin
 if auth.uid() is null or p_request_id is null then raise insufficient_privilege; end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_pharmacy_id::text||p_request_id::text,0));
 select * into existing from greencare.business_requests where pharmacy_id=p_pharmacy_id and request_id=p_request_id;
 if found then
  if existing.actor_id<>auth.uid() or existing.operation<>p_operation or existing.payload<>p_payload then
   raise invalid_parameter_value using message='Request key conflict'; end if;
  return existing.response;
 end if;
 return null;
end $$;
revoke all on function greencare_private.begin_business_request(uuid,uuid,text,jsonb) from public,anon,authenticated;

create function greencare_private.save_stock_location(p_pharmacy_id uuid,p_name text,p_type text,p_id uuid default null) returns jsonb
language plpgsql security definer set search_path='' as $$
declare result_id uuid;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner']);
 if p_id is null then
  insert into greencare.stock_locations(pharmacy_id,name,location_type) values(p_pharmacy_id,btrim(p_name),p_type) returning id into result_id;
 else
  update greencare.stock_locations set name=btrim(p_name) where pharmacy_id=p_pharmacy_id and id=p_id returning id into result_id;
  if not found then raise invalid_parameter_value using message='Unknown location'; end if;
 end if;
 return jsonb_build_object('id',result_id);
end $$;

create function greencare_private.save_storage_unit(p_pharmacy_id uuid,p_location_id uuid,p_name_en text,p_code text,p_kind text,
 p_parent_id uuid default null,p_name_ar text default null,p_classification text default '',p_id uuid default null) returns jsonb
language plpgsql security definer set search_path='' as $$
declare result_id uuid; parent_kind text;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','warehouse']);
 if p_kind<>'cabinet' then
  select kind into parent_kind from greencare.storage_units where pharmacy_id=p_pharmacy_id and location_id=p_location_id and id=p_parent_id for share;
  if parent_kind is null or (p_kind='shelf' and parent_kind<>'cabinet') or (p_kind='drawer' and parent_kind<>'shelf') then
   raise invalid_parameter_value using message='Invalid storage hierarchy'; end if;
 elsif p_parent_id is not null then raise invalid_parameter_value using message='Cabinet cannot have a parent'; end if;
 if p_id is null then
  insert into greencare.storage_units(pharmacy_id,location_id,parent_id,name_en,name_ar,code,kind,classification)
  values(p_pharmacy_id,p_location_id,p_parent_id,btrim(p_name_en),p_name_ar,btrim(p_code),p_kind,p_classification) returning id into result_id;
 else
  update greencare.storage_units set name_en=btrim(p_name_en),name_ar=p_name_ar,classification=p_classification
  where pharmacy_id=p_pharmacy_id and location_id=p_location_id and id=p_id and code=p_code and kind=p_kind
   and parent_id is not distinct from p_parent_id returning id into result_id;
  if not found then raise invalid_parameter_value using message='Storage identity is immutable'; end if;
 end if;
 return jsonb_build_object('id',result_id);
end $$;

create function greencare_private.save_supplier(p_pharmacy_id uuid,p_name text,p_phone text default null,p_email text default null,p_contact text default null) returns jsonb
language plpgsql security definer set search_path='' as $$
declare row greencare.suppliers;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist']);
 insert into greencare.suppliers(pharmacy_id,name,phone,email,notes) values(p_pharmacy_id,btrim(p_name),p_phone,p_email,p_contact) returning * into row;
 return jsonb_build_object('id',row.id,'company_name',row.name,'phone',row.phone,'email',row.email,'contact_name',row.notes,'is_active',row.active);
end $$;

create function greencare_private.receive_purchase(p_pharmacy_id uuid,p_request_id uuid,p_supplier_id uuid,p_location_id uuid,p_reference text,p_lines jsonb,p_purchase_date date default null) returns jsonb
language plpgsql security definer set search_path='' as $$
declare payload jsonb; result jsonb; line jsonb; total numeric(14,2):=0; quantity integer; cost numeric; purchase_id uuid;
 product_id uuid; batch_id uuid; balance_id uuid; expires date; kind text;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist']);
 if p_lines is null or jsonb_typeof(p_lines)<>'array' or jsonb_array_length(p_lines) not between 1 and 100 then raise invalid_parameter_value; end if;
 if not exists(select 1 from greencare.suppliers where pharmacy_id=p_pharmacy_id and id=p_supplier_id and active)
  or not exists(select 1 from greencare.stock_locations where pharmacy_id=p_pharmacy_id and id=p_location_id and active) then
  raise invalid_parameter_value using message='Invalid supplier or location'; end if;
 p_purchase_date:=coalesce(p_purchase_date,(now() at time zone 'Africa/Cairo')::date);
 if p_purchase_date>(now() at time zone 'Africa/Cairo')::date then raise invalid_parameter_value using message='Future purchase date'; end if;
 payload:=jsonb_build_object('supplier',p_supplier_id,'location',p_location_id,'reference',p_reference,'lines',p_lines,'purchase_date',p_purchase_date);
 result:=greencare_private.begin_business_request(p_pharmacy_id,p_request_id,'purchase',payload);
 if result is not null then return result; end if;
 for line in select value from jsonb_array_elements(p_lines) loop
  quantity:=(line->>'quantity')::integer; cost:=(line->>'unit_cost')::numeric;
  if quantity is null or quantity<=0 or cost is null or cost<0 or cost<>round(cost,2) then raise invalid_parameter_value using message='Invalid quantity or cost'; end if;
  total:=total+quantity*cost;
 end loop;
 insert into greencare.purchases(pharmacy_id,supplier_id,reference,purchase_date,total,posted_by) values(p_pharmacy_id,p_supplier_id,p_reference,p_purchase_date,total,auth.uid()) returning id into purchase_id;
 for line in select value from jsonb_array_elements(p_lines) loop
  product_id:=(line->>'product_id')::uuid; quantity:=(line->>'quantity')::integer; cost:=(line->>'unit_cost')::numeric; expires:=(line->>'expires_on')::date;
  select product_kind into kind from greencare.products where pharmacy_id=p_pharmacy_id and id=product_id for share;
  if not found or (kind='medicine' and expires is null) or (expires is not null and expires<=(now() at time zone 'Africa/Cairo')::date) then raise invalid_parameter_value using message='Invalid product or expiry'; end if;
  insert into greencare.stock_batches(pharmacy_id,product_id,lot_number,expires_on,unit_cost)
   values(p_pharmacy_id,product_id,line->>'lot_number',expires,cost) returning id into batch_id;
  insert into greencare.purchase_lines(pharmacy_id,purchase_id,product_id,batch_id,quantity,unit_cost)
   values(p_pharmacy_id,purchase_id,product_id,batch_id,quantity,cost);
  insert into greencare.stock_balances(pharmacy_id,batch_id,location_id,quantity_on_hand)
   values(p_pharmacy_id,batch_id,p_location_id,quantity) returning id into balance_id;
  insert into greencare.stock_movements(pharmacy_id,balance_id,quantity_delta,reason,reference_id,actor_id)
   values(p_pharmacy_id,balance_id,quantity,'purchase',purchase_id,auth.uid());
 end loop;
 result:=jsonb_build_object('id',purchase_id,'supplier_invoice_number',coalesce(p_reference,purchase_id::text),'purchase_date',p_purchase_date,'subtotal',total::text);
 insert into greencare.business_requests(pharmacy_id,request_id,actor_id,operation,payload,response)
  values(p_pharmacy_id,p_request_id,auth.uid(),'purchase',payload,result);
 return result;
end $$;

create function greencare_private.inventory_page(p_pharmacy_id uuid,p_location_id uuid default null,p_query text default '',p_limit integer default 100,p_offset integer default 0)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','cashier','warehouse']);
 if p_limit not between 1 and 100 or p_offset<0 then raise invalid_parameter_value; end if;
 select coalesce(jsonb_agg(to_jsonb(rows)),'[]'::jsonb) into result from (
  select p.id product_id,p.name_en,p.name_ar,p.product_kind,p.verification_status,p.listing_status,p.selling_price::text,
   c.name_en category_name_en,c.name_ar category_name_ar,b.id batch_id,b.lot_number,b.expires_on,
   case when greencare_private.has_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','warehouse']) then b.unit_cost::text end unit_cost,
   l.id location_id,l.name location_name,l.location_type,u.id storage_position_id,u.code storage_position_code,
   s.quantity_on_hand,s.quantity_reserved,s.quantity_on_hand-s.quantity_reserved available_quantity,p.minimum_stock
  from greencare.stock_balances s join greencare.stock_batches b on b.id=s.batch_id and b.pharmacy_id=s.pharmacy_id
  join greencare.products p on p.id=b.product_id and p.pharmacy_id=b.pharmacy_id
  join greencare.stock_locations l on l.id=s.location_id and l.pharmacy_id=s.pharmacy_id
  left join greencare.categories c on c.id=p.category_id and c.pharmacy_id=p.pharmacy_id
  left join greencare.storage_units u on u.id=s.storage_unit_id and u.pharmacy_id=s.pharmacy_id
  where s.pharmacy_id=p_pharmacy_id and (p_location_id is null or s.location_id=p_location_id)
   and (coalesce(p_query,'')='' or p.name_en ilike '%'||p_query||'%' or p.name_ar ilike '%'||p_query||'%' or b.lot_number ilike '%'||p_query||'%'
    or u.code ilike '%'||p_query||'%' or exists(select 1 from greencare.product_barcodes codes where codes.pharmacy_id=p.pharmacy_id and codes.product_id=p.id and codes.gtin=p_query))
  order by p.name_en,b.expires_on nulls last,s.id limit p_limit offset p_offset
 ) rows;
 return result;
end $$;

-- جدول المنتجات يحتوي تكلفة الشراء؛ قراءة المتجر تمر على إسقاط آمن بدلاً من كشف كل أعمدته.
drop policy products_read_member_or_storefront on greencare.products;
create policy products_read_member_or_storefront on greencare.products for select to authenticated
 using(greencare_private.has_pharmacy_role(pharmacy_id,array['owner','pharmacist','cashier','warehouse']));
create function greencare_private.browse_storefront_products(p_pharmacy_id uuid,p_query text default '',p_limit integer default 40,p_offset integer default 0) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 if p_limit not between 1 and 100 or p_offset<0 then raise invalid_parameter_value; end if;
 select coalesce(jsonb_agg(to_jsonb(rows)),'[]'::jsonb) into result from (
  select p.id,p.name_en,p.name_ar,p.product_kind,p.image_url,p.package_size,p.category_id,
   prices.regular_price::text,prices.effective_price::text,prices.currency,prices.ends_at,
   (select coalesce(sum(s.quantity_on_hand-s.quantity_reserved),0) from greencare.stock_balances s
    join greencare.stock_batches b on b.id=s.batch_id and b.pharmacy_id=s.pharmacy_id
    where b.pharmacy_id=p.pharmacy_id and b.product_id=p.id and b.status='available' and (b.expires_on is null or b.expires_on>(now() at time zone 'Africa/Cairo')::date)) as available_quantity
  from greencare.products p join greencare.effective_product_prices prices on prices.pharmacy_id=p.pharmacy_id and prices.product_id=p.id
  where p.pharmacy_id=p_pharmacy_id and p.listing_status='published' and p.verification_status='verified'
   and (p.product_kind<>'medicine' or p.compliance_status='approved')
   and (coalesce(p_query,'')='' or p.name_en ilike '%'||p_query||'%' or p.name_ar ilike '%'||p_query||'%')
  order by p.name_en,p.id limit p_limit offset p_offset
 ) rows;
 return result;
end $$;

create function greencare_private.pharmacy_overview(p_pharmacy_id uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$ begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','cashier','warehouse']);
 return jsonb_build_object('products',(select count(*) from greencare.products where pharmacy_id=p_pharmacy_id),
  'locations',(select count(*) from greencare.stock_locations where pharmacy_id=p_pharmacy_id),
  'staff',(select count(*) from greencare.pharmacy_memberships where pharmacy_id=p_pharmacy_id and status='active'),
  'available_units',(select coalesce(sum(quantity_on_hand-quantity_reserved),0) from greencare.stock_balances where pharmacy_id=p_pharmacy_id),
  'orders',(select count(*) from greencare.orders where pharmacy_id=p_pharmacy_id));
end $$;

-- إنشاء أغلفة API محدودة التنفيذ، مع بقاء جسم SECURITY DEFINER داخل المخطط الخاص.
do $$ declare item record; parameters text; begin
 for item in select p.proname,p.pronargs,p.proargnames,pg_get_function_arguments(p.oid) declaration,
  pg_get_function_identity_arguments(p.oid) identity,pg_get_function_result(p.oid) result_type
  from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='greencare_private' and p.proname in
  ('save_stock_location','save_storage_unit','save_supplier','receive_purchase','inventory_page','pharmacy_overview','browse_storefront_products') loop
  select string_agg(format('%I',item.proargnames[i]),',' order by i) into parameters from generate_series(1,item.pronargs) i;
  execute format('create function greencare.%I(%s) returns %s language sql security invoker set search_path=%L as %L',
    item.proname,item.declaration,item.result_type,'',format('select greencare_private.%I(%s)',item.proname,parameters));
  execute format('revoke all on function greencare.%I(%s) from public,anon',item.proname,item.identity);
  execute format('revoke all on function greencare_private.%I(%s) from public,anon',item.proname,item.identity);
  execute format('grant execute on function greencare.%I(%s) to authenticated',item.proname,item.identity);
  execute format('grant execute on function greencare_private.%I(%s) to authenticated',item.proname,item.identity);
 end loop;
end $$;
commit;


-- Source: supabase/migrations/20261221050402_development_scenario_operations.sql

begin;
-- وسم تجريبي صريح؛ لا تتحول البيانات المصطنعة إلى تحقق سوقي أو سعر رسمي.
alter table greencare.pharmacies add column name_ar text;
alter table greencare.products add column sku text, add column demo_scenario text;
create unique index products_sku_unique on greencare.products(pharmacy_id,sku) where sku is not null;
alter table greencare.orders add column is_demo boolean not null default false;
create index products_demo_idx on greencare.products(pharmacy_id,demo_scenario) where demo_scenario is not null;

create function greencare_private.transfer_stock(p_pharmacy_id uuid,p_request_id uuid,p_balance_id uuid,
 p_destination_location uuid,p_destination_unit uuid,p_quantity integer) returns jsonb
language plpgsql security definer set search_path='' as $$
declare source greencare.stock_balances; destination uuid; payload jsonb; result jsonb;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','warehouse']);
 if p_quantity is null or p_quantity<=0 then raise invalid_parameter_value; end if;
 payload:=jsonb_build_object('balance',p_balance_id,'location',p_destination_location,'unit',p_destination_unit,'quantity',p_quantity);
 result:=greencare_private.begin_business_request(p_pharmacy_id,p_request_id,'transfer',payload);
 if result is not null then return result; end if;
 -- ترتيب موحد لكل حركات الصيدلية؛ الأرصدة نفسها مقفلة قبل الخصم.
 perform pg_advisory_xact_lock(hashtextextended(p_pharmacy_id::text||':stock',0));
 select * into source from greencare.stock_balances where pharmacy_id=p_pharmacy_id and id=p_balance_id for update;
 if not found or source.quantity_on_hand-source.quantity_reserved<p_quantity then
  raise invalid_parameter_value using message='insufficient_stock'; end if;
 if source.location_id=p_destination_location and source.storage_unit_id is not distinct from p_destination_unit then
  raise invalid_parameter_value using message='Same stock position'; end if;
 if not exists(select 1 from greencare.stock_locations where pharmacy_id=p_pharmacy_id and id=p_destination_location and active)
 or (p_destination_unit is not null and not exists(select 1 from greencare.storage_units where pharmacy_id=p_pharmacy_id
  and location_id=p_destination_location and id=p_destination_unit and kind='drawer')) then raise invalid_parameter_value; end if;
 update greencare.stock_balances set quantity_on_hand=quantity_on_hand-p_quantity where id=source.id;
 insert into greencare.stock_balances(pharmacy_id,batch_id,location_id,storage_unit_id,quantity_on_hand)
 values(p_pharmacy_id,source.batch_id,p_destination_location,p_destination_unit,p_quantity)
 on conflict(pharmacy_id,batch_id,location_id,storage_unit_id) do update
 set quantity_on_hand=greencare.stock_balances.quantity_on_hand+excluded.quantity_on_hand returning id into destination;
 insert into greencare.stock_movements(pharmacy_id,balance_id,quantity_delta,reason,reference_id,actor_id)
 values(p_pharmacy_id,source.id,-p_quantity,'transfer',p_request_id,auth.uid()),
 (p_pharmacy_id,destination,p_quantity,'transfer',p_request_id,auth.uid());
 result:=jsonb_build_object('source',source.id,'destination',destination,'quantity',p_quantity);
 insert into greencare.business_requests(pharmacy_id,request_id,actor_id,operation,payload,response)
 values(p_pharmacy_id,p_request_id,auth.uid(),'transfer',payload,result);
 return result;
end $$;

create function greencare_private.pos_products(p_pharmacy_id uuid,p_query text default '',p_demo boolean default false,
 p_offset integer default 0) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','cashier']);
 if p_offset<0 or length(coalesce(p_query,''))>200 then raise invalid_parameter_value; end if;
 select coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) into result from (
 select p.id,p.name_en,p.name_ar,p.sku,p.image_url,p.product_kind,p.demo_scenario,
  price.regular_price::text,price.effective_price::text,price.offer_id,
  coalesce((select sum(s.quantity_on_hand-s.quantity_reserved) from greencare.stock_balances s
   join greencare.stock_batches b on b.pharmacy_id=s.pharmacy_id and b.id=s.batch_id
   join greencare.stock_locations l on l.pharmacy_id=s.pharmacy_id and l.id=s.location_id
   where b.product_id=p.id and b.pharmacy_id=p.pharmacy_id and l.location_type='store' and l.active
   and b.status='available' and (b.expires_on is null or b.expires_on>(now() at time zone 'Africa/Cairo')::date)),0) available_quantity
 from greencare.products p join greencare.effective_product_prices price on price.pharmacy_id=p.pharmacy_id and price.product_id=p.id
 where p.pharmacy_id=p_pharmacy_id and ((p_demo and p.demo_scenario is not null) or
  (not p_demo and p.demo_scenario is null and p.listing_status='published' and p.verification_status='verified' and p.product_kind<>'medicine'))
 and (coalesce(p_query,'')='' or p.name_en ilike '%'||p_query||'%' or p.name_ar ilike '%'||p_query||'%' or p.sku ilike '%'||p_query||'%')
 order by lower(p.name_en),p.id limit 40 offset p_offset) x;
 return result;
end $$;

create function greencare_private.confirm_pos_sale(p_pharmacy_id uuid,p_request_id uuid,p_lines jsonb,
 p_demo boolean default false,p_cash numeric default null) returns jsonb
language plpgsql security definer set search_path='' as $$
declare payload jsonb; result jsonb; item jsonb; product greencare.products; price record; balance record;
 order_id uuid; line_id uuid; requested integer; remaining integer; take integer; total numeric(14,2):=0;
 receipt_lines jsonb:='[]'; receipt_snapshot jsonb; moment timestamptz:=now();
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','cashier']);
 if p_demo is null or p_lines is null or jsonb_typeof(p_lines)<>'array' or jsonb_array_length(p_lines) not between 1 and 100
 then raise invalid_parameter_value; end if;
 if (select count(distinct value->>'product_id') from jsonb_array_elements(p_lines))<>jsonb_array_length(p_lines)
 then raise invalid_parameter_value using message='Duplicate product'; end if;
 payload:=jsonb_build_object('lines',p_lines,'demo',p_demo,'cash',p_cash);
 result:=greencare_private.begin_business_request(p_pharmacy_id,p_request_id,'pos_sale',payload);
 if result is not null then return result; end if;
 perform pg_advisory_xact_lock(hashtextextended(p_pharmacy_id::text||':stock',0));
 -- قفل المنتجات بترتيب ثابت يجعل إعادة التسعير المتزامنة آمنة.
 perform p.id from greencare.products p where p.pharmacy_id=p_pharmacy_id
 and p.id in(select (value->>'product_id')::uuid from jsonb_array_elements(p_lines)) order by p.id for update;
 for item in select value from jsonb_array_elements(p_lines) loop
  requested:=(item->>'quantity')::integer;
  if requested is null or requested not between 1 and 999 then raise invalid_parameter_value; end if;
  select * into product from greencare.products where pharmacy_id=p_pharmacy_id and id=(item->>'product_id')::uuid;
  if not found or (p_demo and product.demo_scenario is null) or (not p_demo and
   (product.demo_scenario is not null or product.listing_status<>'published' or product.verification_status<>'verified' or product.product_kind='medicine'))
   then raise insufficient_privilege using message='Product requires sale eligibility review'; end if;
  select * into price from greencare.effective_product_prices where pharmacy_id=p_pharmacy_id and product_id=product.id;
  if not found or price.effective_price<=0 or (item->>'expected_price') is null or
    (item->>'expected_price')::numeric<>price.effective_price then raise invalid_parameter_value using message='price_changed'; end if;
  total:=total+requested*price.effective_price;
 end loop;
 if p_cash is not null and (p_cash<total or p_cash<>round(p_cash,2)) then raise invalid_parameter_value using message='Invalid cash amount'; end if;
 insert into greencare.orders(pharmacy_id,created_by,channel,status,payment_status,subtotal,total,is_demo)
 values(p_pharmacy_id,auth.uid(),'pos','completed','cash_received',total,total,p_demo) returning id into order_id;
 for item in select value from jsonb_array_elements(p_lines) loop
  select * into product from greencare.products where pharmacy_id=p_pharmacy_id and id=(item->>'product_id')::uuid;
  select * into price from greencare.effective_product_prices where pharmacy_id=p_pharmacy_id and product_id=product.id;
  requested:=(item->>'quantity')::integer; remaining:=requested;
  insert into greencare.order_lines(pharmacy_id,order_id,product_id,product_name_snapshot,quantity,regular_unit_price,discount_unit_amount,final_unit_price,offer_id)
  values(p_pharmacy_id,order_id,product.id,product.name_en,requested,price.regular_price,price.regular_price-price.effective_price,price.effective_price,price.offer_id)
  returning id into line_id;
  -- FEFO: الأقدم صلاحية أولاً، مع استبعاد المخزن والمحجوز والمنتهي والمحجور.
  for balance in select s.id,s.quantity_on_hand-s.quantity_reserved available from greencare.stock_balances s
   join greencare.stock_batches b on b.pharmacy_id=s.pharmacy_id and b.id=s.batch_id
   join greencare.stock_locations l on l.pharmacy_id=s.pharmacy_id and l.id=s.location_id
   where b.pharmacy_id=p_pharmacy_id and b.product_id=product.id and l.location_type='store' and l.active
   and b.status='available' and (b.expires_on is null or b.expires_on>(moment at time zone 'Africa/Cairo')::date)
   and s.quantity_on_hand>s.quantity_reserved order by b.expires_on nulls last,b.received_at,s.id for update of s
  loop
   take:=least(remaining,balance.available);
   update greencare.stock_balances set quantity_on_hand=quantity_on_hand-take where id=balance.id;
   insert into greencare.order_allocations(pharmacy_id,order_line_id,balance_id,quantity) values(p_pharmacy_id,line_id,balance.id,take);
   insert into greencare.stock_movements(pharmacy_id,balance_id,quantity_delta,reason,reference_id,actor_id)
   values(p_pharmacy_id,balance.id,-take,'sale',order_id,auth.uid());
   remaining:=remaining-take; exit when remaining=0;
  end loop;
  if remaining<>0 then raise invalid_parameter_value using message='insufficient_stock'; end if;
  receipt_lines:=receipt_lines||jsonb_build_array(jsonb_build_object('product_id',product.id,'name_en',product.name_en,'name_ar',product.name_ar,
   'quantity',requested,'regular_price',price.regular_price::text,'discount', (price.regular_price-price.effective_price)::text,'unit_price',price.effective_price::text));
 end loop;
 receipt_snapshot:=jsonb_build_object('order_id',order_id,'is_demo',p_demo,'created_at',moment,'currency','EGP',
  'total',total::text,'cash',coalesce(p_cash,total)::text,'change',(coalesce(p_cash,total)-total)::text,'lines',receipt_lines);
 insert into greencare.receipts(pharmacy_id,order_id,snapshot) values(p_pharmacy_id,order_id,receipt_snapshot);
 insert into greencare.order_events(pharmacy_id,order_id,actor_id,status) values(p_pharmacy_id,order_id,auth.uid(),'completed');
 result:=receipt_snapshot;
 insert into greencare.business_requests(pharmacy_id,request_id,actor_id,operation,payload,response)
 values(p_pharmacy_id,p_request_id,auth.uid(),'pos_sale',payload,result);
 return result;
end $$;

create function greencare_private.pharmacy_workspace(p_pharmacy_id uuid,p_days integer default 7) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare result jsonb; today date:=(now() at time zone 'Africa/Cairo')::date;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','cashier','warehouse']);
 if p_days not between 1 and 90 then raise invalid_parameter_value; end if;
 select jsonb_build_object('name',p.name,'name_ar',p.name_ar,'products',(select count(*) from greencare.products where pharmacy_id=p.id),
 'demo_products',(select count(*) from greencare.products where pharmacy_id=p.id and demo_scenario is not null),
 'units',(select coalesce(sum(quantity_on_hand-quantity_reserved),0) from greencare.stock_balances where pharmacy_id=p.id),
 'staff',(select count(*) from greencare.pharmacy_memberships where pharmacy_id=p.id and status='active'),
 'orders',(select count(*) from greencare.orders where pharmacy_id=p.id),
 'revenue',(select coalesce(sum(total),0)::text from greencare.orders where pharmacy_id=p.id and not is_demo and status='completed'
  and (created_at at time zone 'Africa/Cairo')::date>=today-p_days+1),
 'demo_revenue',(select coalesce(sum(total),0)::text from greencare.orders where pharmacy_id=p.id and is_demo and status='completed'
  and (created_at at time zone 'Africa/Cairo')::date>=today-p_days+1),
 'series',(select jsonb_agg(jsonb_build_object('date',d::date,'revenue',coalesce((select sum(o.total) from greencare.orders o
  where o.pharmacy_id=p.id and not o.is_demo and o.status='completed' and (o.created_at at time zone 'Africa/Cairo')::date=d::date),0)::text,
  'demo_revenue',coalesce((select sum(o.total) from greencare.orders o where o.pharmacy_id=p.id and o.is_demo and o.status='completed'
  and (o.created_at at time zone 'Africa/Cairo')::date=d::date),0)::text)) from generate_series(today-p_days+1,today,interval '1 day') d),
 'recent_orders',(select coalesce(jsonb_agg(x),'[]'::jsonb) from (select o.id,o.status,o.is_demo,o.created_at,o.total::text,
  r.number receipt_number,r.snapshot receipt from greencare.orders o left join greencare.receipts r on r.pharmacy_id=o.pharmacy_id and r.order_id=o.id
  where o.pharmacy_id=p.id order by o.created_at desc,o.id limit 50) x),
 'alerts',(select coalesce(jsonb_agg(x),'[]'::jsonb) from (select t.id,t.name_en,t.name_ar,t.minimum_stock,t.demo_scenario,
  coalesce(sum(s.quantity_on_hand-s.quantity_reserved) filter(where b.status='available'
   and (b.expires_on is null or b.expires_on>today)),0) available,
  min(b.expires_on) filter(where s.quantity_on_hand>0) expires_on
  from greencare.products t left join greencare.stock_batches b on b.product_id=t.id and b.pharmacy_id=t.pharmacy_id
  left join greencare.stock_balances s on s.batch_id=b.id and s.pharmacy_id=b.pharmacy_id
  where t.pharmacy_id=p.id group by t.id having coalesce(sum(s.quantity_on_hand-s.quantity_reserved) filter(where b.status='available'
   and (b.expires_on is null or b.expires_on>today)),0)<=t.minimum_stock
   or min(b.expires_on) filter(where s.quantity_on_hand>0)<=today+90 order by lower(t.name_en) limit 100) x))
 into result from greencare.pharmacies p where p.id=p_pharmacy_id;
 return result;
end $$;

-- ترقية الإسقاط القائم دون تغيير توقيعه أو صلاحياته؛ SKU والوسم التجريبي وFEFO.
create or replace function greencare_private.inventory_page(p_pharmacy_id uuid,p_location_id uuid default null,p_query text default '',p_limit integer default 100,p_offset integer default 0)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','cashier','warehouse']);
 if p_limit not between 1 and 100 or p_offset<0 then raise invalid_parameter_value; end if;
 select coalesce(jsonb_agg(to_jsonb(rows)),'[]'::jsonb) into result from (
 select s.id balance_id,p.id product_id,p.name_en,p.name_ar,p.sku,p.demo_scenario,p.product_kind,p.verification_status,p.listing_status,p.selling_price::text,
 c.name_en category_name_en,c.name_ar category_name_ar,b.id batch_id,b.lot_number,b.expires_on,
 case when greencare_private.has_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','warehouse']) then b.unit_cost::text end unit_cost,
 l.id location_id,l.name location_name,l.location_type,u.id storage_position_id,u.code storage_position_code,
 s.quantity_on_hand,s.quantity_reserved,s.quantity_on_hand-s.quantity_reserved available_quantity,p.minimum_stock
 from greencare.stock_balances s join greencare.stock_batches b on b.id=s.batch_id and b.pharmacy_id=s.pharmacy_id
 join greencare.products p on p.id=b.product_id and p.pharmacy_id=b.pharmacy_id
 join greencare.stock_locations l on l.id=s.location_id and l.pharmacy_id=s.pharmacy_id
 left join greencare.categories c on c.id=p.category_id and c.pharmacy_id=p.pharmacy_id
 left join greencare.storage_units u on u.id=s.storage_unit_id and u.pharmacy_id=s.pharmacy_id
 where s.pharmacy_id=p_pharmacy_id and (p_location_id is null or s.location_id=p_location_id)
 and (coalesce(p_query,'')='' or p.name_en ilike '%'||p_query||'%' or p.name_ar ilike '%'||p_query||'%' or p.sku ilike '%'||p_query||'%'
  or b.lot_number ilike '%'||p_query||'%' or u.code ilike '%'||p_query||'%' or exists(select 1 from greencare.product_barcodes codes
   where codes.pharmacy_id=p.pharmacy_id and codes.product_id=p.id and codes.gtin=p_query))
 order by lower(coalesce(nullif(p.name_en,''),p.name_ar)),b.expires_on nulls last,s.id limit p_limit offset p_offset) rows;
 return result;
end $$;

do $$ declare f record; params text; begin
 for f in select p.proname,p.pronargs,p.proargnames,pg_get_function_arguments(p.oid) declaration,
  pg_get_function_identity_arguments(p.oid) identity,pg_get_function_result(p.oid) result
  from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='greencare_private'
  and p.proname in('transfer_stock','pos_products','confirm_pos_sale','pharmacy_workspace') loop
  select string_agg(format('%I',f.proargnames[i]),',' order by i) into params from generate_series(1,f.pronargs) i;
  execute format('create function greencare.%I(%s) returns %s language sql security invoker set search_path=%L as %L',
   f.proname,f.declaration,f.result,'',format('select greencare_private.%I(%s)',f.proname,params));
  execute format('revoke all on function greencare.%I(%s) from public,anon',f.proname,f.identity);
  execute format('revoke all on function greencare_private.%I(%s) from public,anon',f.proname,f.identity);
  execute format('grant execute on function greencare.%I(%s) to authenticated',f.proname,f.identity);
  execute format('grant execute on function greencare_private.%I(%s) to authenticated',f.proname,f.identity);
 end loop;
end $$;
commit;


-- Source: supabase/migrations/20261221051515_operation_settings_and_role_scope.sql

begin;
-- تقارير الطلبات تتبع نفس نطاق RLS: صاحب الصيدلية والصيدلي والكاشير فقط.
do $$ declare definition text; begin
 select pg_get_functiondef('greencare_private.pharmacy_workspace(uuid,integer)'::regprocedure) into definition;
 if position('array[''owner'',''pharmacist'',''cashier'',''warehouse'']' in definition)=0 then raise exception 'Unexpected workspace definition'; end if;
 execute replace(definition,'array[''owner'',''pharmacist'',''cashier'',''warehouse'']','array[''owner'',''pharmacist'',''cashier'']');
end $$;

-- الرصيد الفيزيائي محفوظ؛ المتاح للبيع يساوي صفراً للدفعات المنتهية أو المحجورة.
do $$ declare definition text; begin
 select pg_get_functiondef('greencare_private.inventory_page(uuid,uuid,text,integer,integer)'::regprocedure) into definition;
 execute replace(definition,'s.quantity_on_hand-s.quantity_reserved available_quantity',
 'case when b.status=''available'' and (b.expires_on is null or b.expires_on>(now() at time zone ''Africa/Cairo'')::date) then s.quantity_on_hand-s.quantity_reserved else 0 end available_quantity');
end $$;

create function greencare_private.pharmacy_settings_view(p_pharmacy_id uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','warehouse']);
 return coalesce((select to_jsonb(s) from greencare.pharmacy_settings s where pharmacy_id=p_pharmacy_id),
  jsonb_build_object('pharmacy_id',p_pharmacy_id,'address','','phone','','timezone','Africa/Cairo','currency','EGP','delivery_enabled',false,'delivery_fee','0.00'));
end $$;
create function greencare_private.save_pharmacy_settings(p_pharmacy_id uuid,p_request_id uuid,p_address text,p_phone text,
 p_delivery_enabled boolean,p_delivery_fee numeric) returns jsonb language plpgsql security definer set search_path='' as $$
declare payload jsonb; result jsonb;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner']);
 if length(coalesce(p_address,''))>1000 or length(coalesce(p_phone,''))>50 or p_delivery_enabled is null
  or p_delivery_fee is null or p_delivery_fee<0 or p_delivery_fee<>round(p_delivery_fee,2) then raise invalid_parameter_value; end if;
 payload:=jsonb_build_object('address',coalesce(p_address,''),'phone',coalesce(p_phone,''),'delivery_enabled',p_delivery_enabled,'delivery_fee',p_delivery_fee);
 result:=greencare_private.begin_business_request(p_pharmacy_id,p_request_id,'settings',payload);
 if result is not null then return result; end if;
 insert into greencare.pharmacy_settings(pharmacy_id,address,phone,delivery_enabled,delivery_fee)
 values(p_pharmacy_id,p_address,p_phone,p_delivery_enabled,p_delivery_fee)
 on conflict(pharmacy_id) do update set address=excluded.address,phone=excluded.phone,delivery_enabled=excluded.delivery_enabled,
 delivery_fee=excluded.delivery_fee,updated_at=now();
 result:=greencare_private.pharmacy_settings_view(p_pharmacy_id);
 insert into greencare.business_requests(pharmacy_id,request_id,actor_id,operation,payload,response)
 values(p_pharmacy_id,p_request_id,auth.uid(),'settings',payload,result);
 return result;
end $$;
create function greencare.pharmacy_settings_view(p_pharmacy_id uuid) returns jsonb language sql security invoker set search_path=''
 as $$select greencare_private.pharmacy_settings_view(p_pharmacy_id)$$;
create function greencare.save_pharmacy_settings(p_pharmacy_id uuid,p_request_id uuid,p_address text,p_phone text,p_delivery_enabled boolean,p_delivery_fee numeric)
returns jsonb language sql security invoker set search_path=''
as $$select greencare_private.save_pharmacy_settings(p_pharmacy_id,p_request_id,p_address,p_phone,p_delivery_enabled,p_delivery_fee)$$;
revoke all on function greencare.pharmacy_settings_view(uuid),greencare_private.pharmacy_settings_view(uuid),
 greencare.save_pharmacy_settings(uuid,uuid,text,text,boolean,numeric),greencare_private.save_pharmacy_settings(uuid,uuid,text,text,boolean,numeric) from public,anon;
grant execute on function greencare.pharmacy_settings_view(uuid),greencare_private.pharmacy_settings_view(uuid),
 greencare.save_pharmacy_settings(uuid,uuid,text,text,boolean,numeric),greencare_private.save_pharmacy_settings(uuid,uuid,text,text,boolean,numeric) to authenticated;
commit;


-- Source: supabase/migrations/20261221052840_prevent_demo_storefront_publication.sql

begin;
-- حتى اعتماد اسم الصنف لاحقاً لا يحول سعر التدريب أو مخزونه إلى عرض تجاري.
alter table greencare.products add constraint demo_inventory_not_published
 check(demo_scenario is null or listing_status<>'published');
comment on column greencare.products.demo_scenario is 'Synthetic development inventory marker; permanent publication is prohibited.';
commit;


-- Source: supabase/migrations/20261221173659_searchable_workspace_lists.sql

begin;
-- قوائم كاملة بصفحات محدودة؛ البحث والتصفية داخل الصيدلية المصرّح بها فقط.
create function greencare_private.workspace_records(p_pharmacy_id uuid,p_kind text,p_query text default '',
 p_filter text default 'all',p_limit integer default 30,p_offset integer default 0) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare result jsonb; today date:=(now() at time zone 'Africa/Cairo')::date;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','cashier']);
 if p_kind is null or p_kind not in('orders','alerts') or p_limit is null or p_limit not between 1 and 100
  or p_offset is null or p_offset<0 or length(coalesce(p_query,''))>200 or p_filter is null then raise invalid_parameter_value; end if;
 if p_kind='orders' then
  if p_filter not in('all','demo','commercial','confirmed','processing','dispatched','completed','cancelled') then raise invalid_parameter_value; end if;
  with matched as (
   select o.id,o.status,o.is_demo,o.created_at,o.total::text,r.number receipt_number,r.snapshot receipt
   from greencare.orders o left join greencare.receipts r on r.pharmacy_id=o.pharmacy_id and r.order_id=o.id
   where o.pharmacy_id=p_pharmacy_id
    and (p_filter='all' or (p_filter='demo' and o.is_demo) or (p_filter='commercial' and not o.is_demo) or o.status=p_filter)
    and (coalesce(p_query,'')='' or o.id::text ilike '%'||p_query||'%' or r.number::text ilike '%'||p_query||'%'
      or exists(select 1 from greencare.order_lines line where line.pharmacy_id=o.pharmacy_id and line.order_id=o.id
       and (line.product_name_snapshot ilike '%'||p_query||'%' or exists(select 1 from greencare.products p
         where p.pharmacy_id=line.pharmacy_id and p.id=line.product_id and p.name_ar ilike '%'||p_query||'%'))))
  ), page as (select * from matched order by created_at desc,id desc limit p_limit offset p_offset)
  select jsonb_build_object('items',coalesce((select jsonb_agg(to_jsonb(page) order by created_at desc,id desc) from page),'[]'::jsonb),
   'total',(select count(*) from matched)) into result;
 else
  if p_filter not in('all','out','low','expiry','demo','commercial') then raise invalid_parameter_value; end if;
  with balances as (
   select p.id,p.name_en,p.name_ar,p.sku,p.minimum_stock,p.demo_scenario,
    coalesce(sum(s.quantity_on_hand-s.quantity_reserved) filter(where b.status='available' and l.active
     and (b.expires_on is null or b.expires_on>today)),0) available,
    min(b.expires_on) filter(where s.quantity_on_hand>0 and l.active and b.status='available') expires_on
   from greencare.products p left join greencare.stock_batches b on b.pharmacy_id=p.pharmacy_id and b.product_id=p.id
   left join greencare.stock_balances s on s.pharmacy_id=b.pharmacy_id and s.batch_id=b.id
   left join greencare.stock_locations l on l.pharmacy_id=s.pharmacy_id and l.id=s.location_id
   where p.pharmacy_id=p_pharmacy_id group by p.id
  ), matched as (select * from balances b where (available<=minimum_stock or expires_on<=today+90)
   and (coalesce(p_query,'')='' or name_en ilike '%'||p_query||'%' or name_ar ilike '%'||p_query||'%' or sku ilike '%'||p_query||'%')
   and (p_filter='all' or (p_filter='out' and available=0) or (p_filter='low' and available>0 and available<=minimum_stock)
    or (p_filter='expiry' and expires_on<=today+90) or (p_filter='demo' and demo_scenario is not null)
    or (p_filter='commercial' and demo_scenario is null))
  ), page as (select * from matched order by lower(name_en),id limit p_limit offset p_offset)
  select jsonb_build_object('items',coalesce((select jsonb_agg(to_jsonb(page) order by lower(name_en),id) from page),'[]'::jsonb),
   'total',(select count(*) from matched)) into result;
 end if;
 return result;
end $$;
create function greencare.workspace_records(p_pharmacy_id uuid,p_kind text,p_query text default '',p_filter text default 'all',
 p_limit integer default 30,p_offset integer default 0) returns jsonb language sql security invoker set search_path=''
as $$select greencare_private.workspace_records(p_pharmacy_id,p_kind,p_query,p_filter,p_limit,p_offset)$$;
revoke all on function greencare.workspace_records(uuid,text,text,text,integer,integer),
 greencare_private.workspace_records(uuid,text,text,text,integer,integer) from public,anon;
grant execute on function greencare.workspace_records(uuid,text,text,text,integer,integer),
 greencare_private.workspace_records(uuid,text,text,text,integer,integer) to authenticated;
commit;


-- Source: supabase/migrations/20261222051131_staff_switch_directory.sql

begin;

-- أسماء وأدوار الفريق فقط، دون البريد أو أسرار Auth، ولأعضاء الصيدلية النشطين فقط.
create function greencare_private.staff_switch_directory(p_pharmacy_id uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner','pharmacist','cashier','warehouse']);
 select coalesce(jsonb_agg(jsonb_build_object('user_id',a.user_id,'username',a.username,'role',m.role)
  order by (m.role='owner') desc,a.username),'[]'::jsonb) into result
 from greencare.pharmacy_memberships m join greencare.accounts a on a.user_id=m.user_id
 where m.pharmacy_id=p_pharmacy_id and m.status='active' and a.active;
 return result;
end $$;
create function greencare.staff_switch_directory(p_pharmacy_id uuid) returns jsonb
language sql security invoker set search_path=''
as $$ select greencare_private.staff_switch_directory(p_pharmacy_id) $$;
revoke all on function greencare_private.staff_switch_directory(uuid),greencare.staff_switch_directory(uuid) from public,anon;
grant execute on function greencare_private.staff_switch_directory(uuid),greencare.staff_switch_directory(uuid) to authenticated;

-- actor يُشتق في Edge من Auth /user؛ لا يحق للعميل اختيار هوية من ينفذ التبديل.
create function greencare_private.authorize_staff_switch(p_actor uuid,p_pharmacy_id uuid,p_target uuid,p_record boolean default false)
returns text language plpgsql security definer set search_path='' as $$
declare target_name text;
begin
 if p_actor is null or p_target is null or p_pharmacy_id is null or p_record is null then raise insufficient_privilege; end if;
 if not exists(select 1 from greencare.accounts a join greencare.pharmacy_memberships m on m.user_id=a.user_id
  where a.user_id=p_actor and a.active and not a.password_change_required
   and m.pharmacy_id=p_pharmacy_id and m.status='active') then raise insufficient_privilege; end if;
 select a.username into target_name from greencare.accounts a
 join greencare.pharmacy_memberships m on m.user_id=a.user_id
 where a.user_id=p_target and a.active and m.pharmacy_id=p_pharmacy_id and m.status='active';
 if target_name is null then raise insufficient_privilege; end if;
 if p_record then
  insert into greencare.account_audit(actor_id,subject_id,pharmacy_id,action)
   values(p_actor,p_target,p_pharmacy_id,'staff_switch_authenticated');
 end if;
 return target_name;
end $$;
create function greencare.authorize_staff_switch(p_actor uuid,p_pharmacy_id uuid,p_target uuid,p_record boolean default false)
returns text language sql security invoker set search_path=''
as $$ select greencare_private.authorize_staff_switch(p_actor,p_pharmacy_id,p_target,p_record) $$;
revoke all on function greencare_private.authorize_staff_switch(uuid,uuid,uuid,boolean),
 greencare.authorize_staff_switch(uuid,uuid,uuid,boolean) from public,anon,authenticated;
grant execute on function greencare_private.authorize_staff_switch(uuid,uuid,uuid,boolean),
 greencare.authorize_staff_switch(uuid,uuid,uuid,boolean) to service_role;
commit;


-- Source: supabase/migrations/20261223050506_delivery_coverage_and_location.sql

begin;
-- بيانات موقع الصيدلية ونطاق التوصيل مستقلة لكل مستأجر ولا تغيّر الإحداثيات تلقائياً.
alter table greencare.pharmacy_settings
 add column latitude numeric(9,6),
 add column longitude numeric(10,6),
 add column delivery_coverage_mode text not null default 'none',
 add column delivery_radius_km numeric(5,2),
 add column delivery_areas text[] not null default '{}',
 add constraint pharmacy_coordinate_pair check ((latitude is null) = (longitude is null)),
 add constraint pharmacy_coordinate_bounds check (latitude between -90 and 90 and longitude between -180 and 180),
 add constraint delivery_coverage_mode_check check (delivery_coverage_mode in ('none','radius','areas')),
 add constraint delivery_radius_bounds check (delivery_radius_km between 0.01 and 500),
 add constraint delivery_coverage_shape check (
  (delivery_coverage_mode='none' and delivery_radius_km is null and cardinality(delivery_areas)=0) or
  (delivery_coverage_mode='radius' and latitude is not null and delivery_radius_km is not null and cardinality(delivery_areas)=0) or
  (delivery_coverage_mode='areas' and delivery_radius_km is null and cardinality(delivery_areas) between 1 and 50)
 );
comment on column greencare.pharmacy_settings.delivery_radius_km is 'نصف قطر توصيل معلن بالكيلومتر، لا يمثل حساب مسافة قيادة ولا تفعيل دفع.';

-- توقيع إضافي يحافظ على توافق العملاء السابقين؛ الطلب الجديد يدقق كل الحقول معاً.
create function greencare_private.save_pharmacy_settings(
 p_pharmacy_id uuid,p_request_id uuid,p_address text,p_phone text,
 p_delivery_enabled boolean,p_delivery_fee numeric,p_latitude numeric,p_longitude numeric,
 p_coverage_mode text,p_radius_km numeric,p_areas text[])
returns jsonb language plpgsql security definer set search_path='' as $$
declare payload jsonb; result jsonb; areas text[];
begin
 perform greencare_private.require_pharmacy_role(p_pharmacy_id,array['owner']);
 if length(coalesce(p_address,''))>1000 or length(coalesce(p_phone,''))>50 or p_delivery_enabled is null
  or p_delivery_fee is null or p_delivery_fee<0 or p_delivery_fee>9999999999.99 or p_delivery_fee<>round(p_delivery_fee,2)
  or p_coverage_mode is null or p_coverage_mode not in ('none','radius','areas')
  or (p_latitude is null)<>(p_longitude is null)
  or (p_latitude is not null and (p_latitude not between -90 and 90 or p_longitude not between -180 and 180))
  or (p_radius_km is not null and (p_radius_km not between 0.01 and 500 or p_radius_km<>round(p_radius_km,2)))
 then raise invalid_parameter_value using message='Invalid pharmacy location or delivery settings'; end if;
 if p_areas is null or cardinality(p_areas)>50 or array_ndims(p_areas)>1
  or exists(select 1 from unnest(p_areas) a where a is null or length(btrim(a)) not between 1 and 120)
 then raise invalid_parameter_value using message='Invalid delivery areas'; end if;
 select coalesce(array_agg(a order by a),'{}'::text[]) into areas from (select distinct btrim(a) a from unnest(p_areas) a) normalized;
 if (p_coverage_mode='none' and (p_radius_km is not null or cardinality(areas)>0))
  or (p_coverage_mode='radius' and (p_latitude is null or p_radius_km is null or cardinality(areas)>0))
  or (p_coverage_mode='areas' and (p_radius_km is not null or cardinality(areas)=0))
 then raise invalid_parameter_value using message='Coverage configuration is incomplete'; end if;
 payload:=jsonb_build_object('address',coalesce(p_address,''),'phone',coalesce(p_phone,''),
  'delivery_enabled',p_delivery_enabled,'delivery_fee',p_delivery_fee,'latitude',p_latitude,'longitude',p_longitude,
  'delivery_coverage_mode',p_coverage_mode,'delivery_radius_km',p_radius_km,'delivery_areas',areas);
 result:=greencare_private.begin_business_request(p_pharmacy_id,p_request_id,'settings',payload);
 if result is not null then return result; end if;
 insert into greencare.pharmacy_settings(pharmacy_id,address,phone,delivery_enabled,delivery_fee,
  latitude,longitude,delivery_coverage_mode,delivery_radius_km,delivery_areas)
 values(p_pharmacy_id,p_address,p_phone,p_delivery_enabled,p_delivery_fee,p_latitude,p_longitude,p_coverage_mode,p_radius_km,areas)
 on conflict(pharmacy_id) do update set address=excluded.address,phone=excluded.phone,
 delivery_enabled=excluded.delivery_enabled,delivery_fee=excluded.delivery_fee,latitude=excluded.latitude,
 longitude=excluded.longitude,delivery_coverage_mode=excluded.delivery_coverage_mode,
 delivery_radius_km=excluded.delivery_radius_km,delivery_areas=excluded.delivery_areas,updated_at=now();
 result:=greencare_private.pharmacy_settings_view(p_pharmacy_id);
 insert into greencare.business_requests(pharmacy_id,request_id,actor_id,operation,payload,response)
 values(p_pharmacy_id,p_request_id,auth.uid(),'settings',payload,result);
 return result;
end $$;
create function greencare.save_pharmacy_settings(
 p_pharmacy_id uuid,p_request_id uuid,p_address text,p_phone text,p_delivery_enabled boolean,p_delivery_fee numeric,
 p_latitude numeric,p_longitude numeric,p_coverage_mode text,p_radius_km numeric,p_areas text[])
returns jsonb language sql security invoker set search_path='' as $$
 select greencare_private.save_pharmacy_settings(p_pharmacy_id,p_request_id,p_address,p_phone,
 p_delivery_enabled,p_delivery_fee,p_latitude,p_longitude,p_coverage_mode,p_radius_km,p_areas)
$$;
revoke all on function greencare.save_pharmacy_settings(uuid,uuid,text,text,boolean,numeric,numeric,numeric,text,numeric,text[]),
 greencare_private.save_pharmacy_settings(uuid,uuid,text,text,boolean,numeric,numeric,numeric,text,numeric,text[]) from public,anon;
grant execute on function greencare.save_pharmacy_settings(uuid,uuid,text,text,boolean,numeric,numeric,numeric,text,numeric,text[]),
 greencare_private.save_pharmacy_settings(uuid,uuid,text,text,boolean,numeric,numeric,numeric,text,numeric,text[]) to authenticated;
commit;


-- Source: supabase/migrations/20261224043348_customer_favorites.sql

begin;
-- المفضلة حسابية لا تعتمد على عضوية إدارة الصيدلية، ولا تكشف السعر الخاص أو المخزون الخام.
create function greencare_private.browse_customer_products(
 p_pharmacy_id uuid,p_query text default '',p_limit integer default 40,p_offset integer default 0,p_saved_only boolean default false)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb; actor uuid:=auth.uid();
begin
 if actor is null or not exists(select 1 from greencare.accounts a where a.user_id=actor and a.active and not a.password_change_required)
 then raise insufficient_privilege using message='Active account required'; end if;
 if p_pharmacy_id is null or p_limit is null or p_limit not between 1 and 100 or p_offset is null or p_offset not between 0 and 100000
  or length(coalesce(p_query,''))>200 or p_saved_only is null then raise invalid_parameter_value; end if;
 select coalesce(jsonb_agg(to_jsonb(rows)),'[]'::jsonb) into result from (
  select p.id,p.name_en,p.name_ar,p.product_kind,p.image_url,p.package_size,p.category_id,
   prices.regular_price::text,prices.effective_price::text,prices.currency,prices.ends_at,
   f.product_id is not null as is_favorite,
   (select coalesce(sum(s.quantity_on_hand-s.quantity_reserved),0) from greencare.stock_balances s
    join greencare.stock_batches b on b.id=s.batch_id and b.pharmacy_id=s.pharmacy_id
    where b.pharmacy_id=p.pharmacy_id and b.product_id=p.id and b.status='available'
     and (b.expires_on is null or b.expires_on>(now() at time zone 'Africa/Cairo')::date)) as available_quantity
  from greencare.products p
  join greencare.effective_product_prices prices on prices.pharmacy_id=p.pharmacy_id and prices.product_id=p.id
  left join greencare.favorites f on f.user_id=actor and f.pharmacy_id=p.pharmacy_id and f.product_id=p.id
  where p.pharmacy_id=p_pharmacy_id and p.demo_scenario is null
   and p.listing_status='published' and p.verification_status='verified'
   and (p.product_kind<>'medicine' or p.compliance_status='approved')
   and (not p_saved_only or f.product_id is not null)
   and (coalesce(p_query,'')='' or p.name_en ilike '%'||p_query||'%' or p.name_ar ilike '%'||p_query||'%')
  order by p.name_en,p.id limit p_limit offset p_offset
 ) rows;
 return result;
end $$;

-- العميل يرسل الحالة المطلوبة لا toggle؛ إعادة طلب مجهول النتيجة لا تعكس الحالة مرتين.
create function greencare_private.set_customer_favorite(p_pharmacy_id uuid,p_product_id uuid,p_saved boolean)
returns jsonb language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid();
begin
 if actor is null or not exists(select 1 from greencare.accounts a where a.user_id=actor and a.active and not a.password_change_required)
 then raise insufficient_privilege using message='Active account required'; end if;
 if p_pharmacy_id is null or p_product_id is null or p_saved is null then raise invalid_parameter_value; end if;
 perform pg_advisory_xact_lock(hashtextextended(actor::text||':'||p_pharmacy_id::text||':'||p_product_id::text,0));
 if p_saved then
  if not exists(select 1 from greencare.products p where p.pharmacy_id=p_pharmacy_id and p.id=p_product_id
   and p.demo_scenario is null and p.listing_status='published' and p.verification_status='verified'
   and (p.product_kind<>'medicine' or p.compliance_status='approved'))
  then raise invalid_parameter_value using message='Product unavailable for favorites'; end if;
  insert into greencare.favorites(user_id,pharmacy_id,product_id) values(actor,p_pharmacy_id,p_product_id)
   on conflict(user_id,pharmacy_id,product_id) do nothing;
 else
  delete from greencare.favorites where user_id=actor and pharmacy_id=p_pharmacy_id and product_id=p_product_id;
 end if;
 return jsonb_build_object('product_id',p_product_id,'saved',p_saved);
end $$;

create function greencare.browse_customer_products(p_pharmacy_id uuid,p_query text default '',p_limit integer default 40,p_offset integer default 0,p_saved_only boolean default false)
returns jsonb language sql stable security invoker set search_path='' as $$
 select greencare_private.browse_customer_products(p_pharmacy_id,p_query,p_limit,p_offset,p_saved_only)
$$;
create function greencare.set_customer_favorite(p_pharmacy_id uuid,p_product_id uuid,p_saved boolean)
returns jsonb language sql security invoker set search_path='' as $$
 select greencare_private.set_customer_favorite(p_pharmacy_id,p_product_id,p_saved)
$$;
-- نحافظ على توقيع المتجر السابق وإسقاط واحد للأسعار والتوفر الحاليين في المسارين.
create or replace function greencare_private.browse_storefront_products(p_pharmacy_id uuid,p_query text default '',p_limit integer default 40,p_offset integer default 0)
returns jsonb language sql stable security definer set search_path='' as $$
 select greencare_private.browse_customer_products(p_pharmacy_id,p_query,p_limit,p_offset,false)
$$;
revoke all on function greencare.browse_customer_products(uuid,text,integer,integer,boolean),greencare_private.browse_customer_products(uuid,text,integer,integer,boolean),
 greencare.set_customer_favorite(uuid,uuid,boolean),greencare_private.set_customer_favorite(uuid,uuid,boolean) from public,anon;
grant execute on function greencare.browse_customer_products(uuid,text,integer,integer,boolean),greencare_private.browse_customer_products(uuid,text,integer,integer,boolean),
 greencare.set_customer_favorite(uuid,uuid,boolean),greencare_private.set_customer_favorite(uuid,uuid,boolean) to authenticated;
commit;
