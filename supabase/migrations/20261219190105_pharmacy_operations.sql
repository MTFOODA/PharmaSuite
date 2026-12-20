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
