BEGIN;

CREATE TABLE alembic_version (
    version_num VARCHAR(32) NOT NULL,
    CONSTRAINT alembic_version_pkc PRIMARY KEY (version_num)
);

-- Running upgrade  -> 20261218_01

CREATE TABLE profiles (
    id UUID NOT NULL,
    display_name VARCHAR(200),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    PRIMARY KEY (id)
);

COMMENT ON TABLE profiles IS 'The profile ID is the verified Supabase authentication subject.';

CREATE TABLE pharmacies (
    id UUID DEFAULT gen_random_uuid() NOT NULL,
    name_en VARCHAR(200) NOT NULL,
    name_ar VARCHAR(200),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT ck_pharmacy_name_en CHECK (length(btrim(name_en)) > 0)
);

CREATE TABLE pharmacy_memberships (
    pharmacy_id UUID NOT NULL,
    profile_id UUID NOT NULL,
    role VARCHAR(32) NOT NULL,
    is_active BOOLEAN DEFAULT false NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    PRIMARY KEY (pharmacy_id, profile_id),
    CONSTRAINT ck_pharmacy_membership_role CHECK (role IN ('owner', 'pharmacist', 'cashier', 'warehouse_employee', 'delivery_employee')),
    FOREIGN KEY(pharmacy_id) REFERENCES pharmacies (id) ON DELETE RESTRICT,
    FOREIGN KEY(profile_id) REFERENCES profiles (id) ON DELETE RESTRICT
);

COMMENT ON TABLE pharmacy_memberships IS 'Membership activation and role changes require backend authorization.';

CREATE INDEX ix_pharmacy_memberships_profile_id ON pharmacy_memberships (profile_id);

INSERT INTO alembic_version (version_num) VALUES ('20261218_01') RETURNING alembic_version.version_num;

-- Running upgrade 20261218_01 -> 20261218_02

CREATE TABLE categories (
    id UUID DEFAULT gen_random_uuid() NOT NULL,
    pharmacy_id UUID NOT NULL,
    parent_id UUID,
    slug VARCHAR(140) NOT NULL,
    name_en VARCHAR(120) NOT NULL,
    name_ar VARCHAR(120),
    description_en VARCHAR(500),
    description_ar VARCHAR(500),
    display_order INTEGER DEFAULT '0' NOT NULL,
    is_visible BOOLEAN DEFAULT true NOT NULL,
    archived_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_categories_id_pharmacy UNIQUE (id, pharmacy_id),
    CONSTRAINT uq_category_tenant_slug UNIQUE (pharmacy_id, slug),
    CONSTRAINT fk_categories_parent_same_pharmacy FOREIGN KEY(parent_id, pharmacy_id) REFERENCES categories (id, pharmacy_id) ON DELETE RESTRICT,
    CONSTRAINT ck_category_name_en CHECK (length(btrim(name_en)) > 0),
    CONSTRAINT ck_category_display_order CHECK (display_order >= 0),
    FOREIGN KEY(pharmacy_id) REFERENCES pharmacies (id) ON DELETE RESTRICT
);

COMMENT ON TABLE categories IS 'Categories are owned by one pharmacy; parent links cannot cross tenants.';

CREATE INDEX ix_categories_pharmacy_parent ON categories (pharmacy_id, parent_id);

CREATE TABLE global_products (
    id UUID DEFAULT gen_random_uuid() NOT NULL,
    name_en VARCHAR(200) NOT NULL,
    name_ar VARCHAR(200),
    active_ingredient VARCHAR(200),
    manufacturer VARCHAR(200),
    product_kind VARCHAR(24) NOT NULL,
    verification_status VARCHAR(24) NOT NULL,
    source_label VARCHAR(100) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT ck_global_product_name_en CHECK (length(btrim(name_en)) > 0),
    CONSTRAINT ck_global_product_kind CHECK (product_kind IN ('medicine', 'health_product', 'device')),
    CONSTRAINT ck_global_product_verification CHECK (verification_status IN ('unverified', 'verified'))
);

COMMENT ON TABLE global_products IS 'Reference catalog only; pharmacy price and stock belong to pharmacy_products.';

CREATE TABLE global_product_sources (
    id UUID DEFAULT gen_random_uuid() NOT NULL,
    global_product_id UUID NOT NULL,
    provider_name VARCHAR(120) NOT NULL,
    external_reference VARCHAR(240) NOT NULL,
    recorded_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_global_product_source_external UNIQUE (provider_name, external_reference),
    FOREIGN KEY(global_product_id) REFERENCES global_products (id) ON DELETE CASCADE
);

CREATE TABLE pharmacy_products (
    id UUID DEFAULT gen_random_uuid() NOT NULL,
    pharmacy_id UUID NOT NULL,
    global_product_id UUID,
    category_id UUID,
    name_en VARCHAR(200) NOT NULL,
    name_ar VARCHAR(200),
    description_en VARCHAR(1000),
    description_ar VARCHAR(1000),
    product_kind VARCHAR(24) NOT NULL,
    verification_status VARCHAR(24) DEFAULT 'unverified' NOT NULL,
    listing_status VARCHAR(24) DEFAULT 'draft' NOT NULL,
    selling_price NUMERIC(12, 2) NOT NULL,
    minimum_stock INTEGER DEFAULT '0' NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_pharmacy_products_id_pharmacy UNIQUE (id, pharmacy_id),
    CONSTRAINT fk_pharmacy_products_category_same_tenant FOREIGN KEY(category_id, pharmacy_id) REFERENCES categories (id, pharmacy_id) ON DELETE RESTRICT,
    CONSTRAINT fk_pharmacy_products_global_product FOREIGN KEY(global_product_id) REFERENCES global_products (id) ON DELETE RESTRICT,
    CONSTRAINT ck_pharmacy_product_name_en CHECK (length(btrim(name_en)) > 0),
    CONSTRAINT ck_pharmacy_product_selling_price CHECK (selling_price >= 0),
    CONSTRAINT ck_pharmacy_product_minimum_stock CHECK (minimum_stock >= 0),
    CONSTRAINT ck_pharmacy_product_kind CHECK (product_kind IN ('medicine', 'health_product', 'device')),
    CONSTRAINT ck_pharmacy_product_verification CHECK (verification_status IN ('unverified', 'verified')),
    CONSTRAINT ck_pharmacy_product_listing_status CHECK (listing_status IN ('draft', 'published', 'unpublished', 'archived')),
    CONSTRAINT ck_unverified_medicine_not_published CHECK (listing_status <> 'published' OR product_kind <> 'medicine' OR verification_status = 'verified'),
    FOREIGN KEY(pharmacy_id) REFERENCES pharmacies (id) ON DELETE RESTRICT
);

COMMENT ON TABLE pharmacy_products IS 'Tenant-owned price, stock policy, and listing; medicine drafts need verification.';

CREATE INDEX ix_pharmacy_products_tenant_status ON pharmacy_products (pharmacy_id, listing_status);

CREATE INDEX ix_pharmacy_products_category ON pharmacy_products (pharmacy_id, category_id);

CREATE TABLE global_product_barcodes (
    id UUID DEFAULT gen_random_uuid() NOT NULL,
    global_product_id UUID NOT NULL,
    barcode VARCHAR(64) NOT NULL,
    format VARCHAR(16) NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_global_product_barcode UNIQUE (barcode),
    CONSTRAINT ck_global_product_barcode_format CHECK (format IN ('ean8', 'ean13', 'upca', 'upce', 'code128', 'gs1')),
    CONSTRAINT ck_global_product_barcode_length CHECK (length(barcode) BETWEEN 4 AND 64),
    FOREIGN KEY(global_product_id) REFERENCES global_products (id) ON DELETE CASCADE
);

CREATE TABLE product_barcodes (
    id UUID DEFAULT gen_random_uuid() NOT NULL,
    pharmacy_id UUID NOT NULL,
    pharmacy_product_id UUID NOT NULL,
    barcode VARCHAR(64) NOT NULL,
    format VARCHAR(16) NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_product_barcode_tenant UNIQUE (pharmacy_id, barcode),
    CONSTRAINT fk_product_barcode_same_tenant FOREIGN KEY(pharmacy_product_id, pharmacy_id) REFERENCES pharmacy_products (id, pharmacy_id) ON DELETE CASCADE,
    CONSTRAINT ck_product_barcode_format CHECK (format IN ('ean8', 'ean13', 'upca', 'upce', 'code128', 'gs1')),
    CONSTRAINT ck_product_barcode_length CHECK (length(barcode) BETWEEN 4 AND 64)
);

CREATE INDEX ix_product_barcodes_product ON product_barcodes (pharmacy_product_id);

CREATE TABLE stock_locations (
    id UUID DEFAULT gen_random_uuid() NOT NULL,
    pharmacy_id UUID NOT NULL,
    name VARCHAR(120) NOT NULL,
    location_type VARCHAR(24) NOT NULL,
    is_active BOOLEAN DEFAULT true NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_stock_locations_id_pharmacy UNIQUE (id, pharmacy_id),
    CONSTRAINT uq_stock_locations_tenant_name UNIQUE (pharmacy_id, name),
    CONSTRAINT ck_stock_location_name CHECK (length(btrim(name)) > 0),
    CONSTRAINT ck_stock_location_type CHECK (location_type IN ('warehouse', 'store', 'other')),
    FOREIGN KEY(pharmacy_id) REFERENCES pharmacies (id) ON DELETE RESTRICT
);

CREATE TABLE storage_positions (
    id UUID DEFAULT gen_random_uuid() NOT NULL,
    pharmacy_id UUID NOT NULL,
    location_id UUID NOT NULL,
    code VARCHAR(40) NOT NULL,
    description VARCHAR(200),
    is_active BOOLEAN DEFAULT true NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_storage_positions_id_pharmacy UNIQUE (id, pharmacy_id),
    CONSTRAINT uq_storage_position_location_scope UNIQUE (id, pharmacy_id, location_id),
    CONSTRAINT uq_storage_positions_location_code UNIQUE (location_id, code),
    CONSTRAINT fk_storage_positions_same_tenant FOREIGN KEY(location_id, pharmacy_id) REFERENCES stock_locations (id, pharmacy_id) ON DELETE RESTRICT,
    CONSTRAINT ck_storage_position_code CHECK (length(btrim(code)) > 0)
);

CREATE TABLE inventory_batches (
    id UUID DEFAULT gen_random_uuid() NOT NULL,
    pharmacy_id UUID NOT NULL,
    pharmacy_product_id UUID NOT NULL,
    lot_number VARCHAR(100) NOT NULL,
    expires_on DATE,
    received_quantity INTEGER NOT NULL,
    unit_cost NUMERIC(12, 2) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_inventory_batches_id_pharmacy UNIQUE (id, pharmacy_id),
    CONSTRAINT uq_inventory_batch_lot UNIQUE NULLS NOT DISTINCT (pharmacy_id, pharmacy_product_id, lot_number, expires_on),
    CONSTRAINT fk_inventory_batches_same_tenant FOREIGN KEY(pharmacy_product_id, pharmacy_id) REFERENCES pharmacy_products (id, pharmacy_id) ON DELETE RESTRICT,
    CONSTRAINT ck_inventory_batch_lot CHECK (length(btrim(lot_number)) > 0),
    CONSTRAINT ck_inventory_batch_received_quantity CHECK (received_quantity > 0),
    CONSTRAINT ck_inventory_batch_unit_cost CHECK (unit_cost >= 0)
);

CREATE INDEX ix_inventory_batches_fefo ON inventory_batches (pharmacy_id, pharmacy_product_id, expires_on);

CREATE TABLE inventory_balances (
    id UUID DEFAULT gen_random_uuid() NOT NULL,
    pharmacy_id UUID NOT NULL,
    batch_id UUID NOT NULL,
    location_id UUID NOT NULL,
    storage_position_id UUID,
    quantity_on_hand INTEGER DEFAULT '0' NOT NULL,
    quantity_reserved INTEGER DEFAULT '0' NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_inventory_balance_batch_location UNIQUE (pharmacy_id, batch_id, location_id),
    CONSTRAINT fk_inventory_balances_batch_same_tenant FOREIGN KEY(batch_id, pharmacy_id) REFERENCES inventory_batches (id, pharmacy_id) ON DELETE RESTRICT,
    CONSTRAINT fk_inventory_balances_location_same_tenant FOREIGN KEY(location_id, pharmacy_id) REFERENCES stock_locations (id, pharmacy_id) ON DELETE RESTRICT,
    CONSTRAINT fk_inventory_balances_position_same_tenant FOREIGN KEY(storage_position_id, pharmacy_id, location_id) REFERENCES storage_positions (id, pharmacy_id, location_id) ON DELETE RESTRICT,
    CONSTRAINT ck_inventory_balance_on_hand_nonnegative CHECK (quantity_on_hand >= 0),
    CONSTRAINT ck_inventory_balance_reserved_nonnegative CHECK (quantity_reserved >= 0),
    CONSTRAINT ck_inventory_balance_reserved_not_overdrawn CHECK (quantity_reserved <= quantity_on_hand)
);

COMMENT ON TABLE inventory_balances IS 'Available quantity is on-hand minus reservations; expired batches are excluded by queries.';

CREATE INDEX ix_inventory_balances_product_location ON inventory_balances (pharmacy_id, location_id);

CREATE TABLE stock_movements (
    id UUID DEFAULT gen_random_uuid() NOT NULL,
    pharmacy_id UUID NOT NULL,
    batch_id UUID NOT NULL,
    location_id UUID NOT NULL,
    movement_type VARCHAR(24) NOT NULL,
    quantity_delta INTEGER NOT NULL,
    idempotency_key UUID NOT NULL,
    line_number INTEGER DEFAULT '0' NOT NULL,
    actor_profile_id UUID NOT NULL,
    reference VARCHAR(120),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_stock_movement_idempotency_line UNIQUE (pharmacy_id, idempotency_key, line_number),
    CONSTRAINT fk_stock_movements_batch_same_tenant FOREIGN KEY(batch_id, pharmacy_id) REFERENCES inventory_batches (id, pharmacy_id) ON DELETE RESTRICT,
    CONSTRAINT fk_stock_movements_location_same_tenant FOREIGN KEY(location_id, pharmacy_id) REFERENCES stock_locations (id, pharmacy_id) ON DELETE RESTRICT,
    CONSTRAINT ck_stock_movement_type CHECK (movement_type IN ('receipt', 'adjustment', 'transfer', 'sale', 'return')),
    CONSTRAINT ck_stock_movement_nonzero CHECK (quantity_delta <> 0),
    CONSTRAINT ck_stock_movement_line_number CHECK (line_number >= 0),
    FOREIGN KEY(actor_profile_id) REFERENCES profiles (id) ON DELETE RESTRICT
);

COMMENT ON TABLE stock_movements IS 'Append-only inventory audit ledger; application APIs never update or delete movement rows.';

CREATE INDEX ix_stock_movements_batch_created ON stock_movements (pharmacy_id, batch_id, created_at);

CREATE TABLE stock_transfers (
    id UUID DEFAULT gen_random_uuid() NOT NULL,
    pharmacy_id UUID NOT NULL,
    source_location_id UUID NOT NULL,
    destination_location_id UUID NOT NULL,
    status VARCHAR(20) DEFAULT 'draft' NOT NULL,
    idempotency_key UUID NOT NULL,
    created_by UUID NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    received_at TIMESTAMP WITH TIME ZONE,
    PRIMARY KEY (id),
    CONSTRAINT uq_stock_transfer_idempotency UNIQUE (pharmacy_id, idempotency_key),
    CONSTRAINT uq_stock_transfers_id_pharmacy UNIQUE (id, pharmacy_id),
    CONSTRAINT fk_stock_transfer_source_same_tenant FOREIGN KEY(source_location_id, pharmacy_id) REFERENCES stock_locations (id, pharmacy_id) ON DELETE RESTRICT,
    CONSTRAINT fk_stock_transfer_destination_same_tenant FOREIGN KEY(destination_location_id, pharmacy_id) REFERENCES stock_locations (id, pharmacy_id) ON DELETE RESTRICT,
    CONSTRAINT ck_stock_transfer_distinct_locations CHECK (source_location_id <> destination_location_id),
    CONSTRAINT ck_stock_transfer_status CHECK (status IN ('draft', 'in_transit', 'received', 'cancelled')),
    FOREIGN KEY(created_by) REFERENCES profiles (id) ON DELETE RESTRICT
);

CREATE TABLE stock_transfer_items (
    pharmacy_id UUID NOT NULL,
    transfer_id UUID NOT NULL,
    batch_id UUID NOT NULL,
    quantity INTEGER NOT NULL,
    PRIMARY KEY (transfer_id, batch_id),
    CONSTRAINT fk_stock_transfer_items_transfer_same_tenant FOREIGN KEY(transfer_id, pharmacy_id) REFERENCES stock_transfers (id, pharmacy_id) ON DELETE CASCADE,
    CONSTRAINT fk_stock_transfer_items_batch_same_tenant FOREIGN KEY(batch_id, pharmacy_id) REFERENCES inventory_batches (id, pharmacy_id) ON DELETE RESTRICT,
    CONSTRAINT ck_stock_transfer_item_quantity CHECK (quantity > 0)
);

CREATE TABLE stock_alerts (
    id UUID DEFAULT gen_random_uuid() NOT NULL,
    pharmacy_id UUID NOT NULL,
    location_id UUID,
    pharmacy_product_id UUID NOT NULL,
    alert_type VARCHAR(20) NOT NULL,
    condition_key VARCHAR(240) NOT NULL,
    message VARCHAR(500),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    resolved_at TIMESTAMP WITH TIME ZONE,
    PRIMARY KEY (id),
    CONSTRAINT fk_stock_alert_location_same_tenant FOREIGN KEY(location_id, pharmacy_id) REFERENCES stock_locations (id, pharmacy_id) ON DELETE RESTRICT,
    CONSTRAINT fk_stock_alert_product_same_tenant FOREIGN KEY(pharmacy_product_id, pharmacy_id) REFERENCES pharmacy_products (id, pharmacy_id) ON DELETE RESTRICT,
    CONSTRAINT ck_stock_alert_type CHECK (alert_type IN ('low_stock', 'out_of_stock', 'near_expiry', 'expired')),
    CONSTRAINT ck_stock_alert_condition CHECK (length(btrim(condition_key)) > 0)
);

CREATE UNIQUE INDEX uq_stock_alert_active_condition ON stock_alerts (pharmacy_id, pharmacy_product_id, condition_key) WHERE resolved_at IS NULL;

CREATE INDEX ix_stock_alerts_tenant_created ON stock_alerts (pharmacy_id, created_at);

CREATE FUNCTION reject_stock_movement_mutation() RETURNS trigger
        LANGUAGE plpgsql AS $$
        BEGIN
            RAISE EXCEPTION 'stock movement rows are append-only';
        END;
        $$;

CREATE TRIGGER trg_stock_movements_append_only
        BEFORE UPDATE OR DELETE ON stock_movements
        FOR EACH ROW EXECUTE FUNCTION reject_stock_movement_mutation();

UPDATE alembic_version SET version_num='20261218_02' WHERE alembic_version.version_num = '20261218_01';

-- Running upgrade 20261218_02 -> 20261218_03

ALTER TABLE inventory_batches DROP CONSTRAINT uq_inventory_batch_lot;

UPDATE alembic_version SET version_num='20261218_03' WHERE alembic_version.version_num = '20261218_02';

-- Running upgrade 20261218_03 -> 20261218_04

CREATE TABLE product_location_thresholds (
    id UUID DEFAULT gen_random_uuid() NOT NULL,
    pharmacy_id UUID NOT NULL,
    pharmacy_product_id UUID NOT NULL,
    location_id UUID NOT NULL,
    minimum_stock INTEGER NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_product_location_threshold UNIQUE (pharmacy_id, pharmacy_product_id, location_id),
    CONSTRAINT fk_product_location_threshold_product FOREIGN KEY(pharmacy_product_id, pharmacy_id) REFERENCES pharmacy_products (id, pharmacy_id) ON DELETE RESTRICT,
    CONSTRAINT fk_product_location_threshold_location FOREIGN KEY(location_id, pharmacy_id) REFERENCES stock_locations (id, pharmacy_id) ON DELETE RESTRICT,
    CONSTRAINT ck_product_location_threshold_nonnegative CHECK (minimum_stock >= 0)
);

COMMENT ON TABLE product_location_thresholds IS 'Optional location override; otherwise pharmacy_products.minimum_stock applies.';

CREATE INDEX ix_product_location_threshold_location ON product_location_thresholds (pharmacy_id, location_id);

UPDATE alembic_version SET version_num='20261218_04' WHERE alembic_version.version_num = '20261218_03';

-- Running upgrade 20261218_04 -> 20261218_05

ALTER TABLE inventory_balances DROP CONSTRAINT uq_inventory_balance_batch_location;

ALTER TABLE inventory_balances ADD CONSTRAINT uq_inventory_balance_batch_location_position UNIQUE NULLS NOT DISTINCT (pharmacy_id, batch_id, location_id, storage_position_id);

ALTER TABLE stock_transfers DROP CONSTRAINT ck_stock_transfer_distinct_locations;

ALTER TABLE stock_transfers ADD COLUMN note VARCHAR(500);

ALTER TABLE stock_transfers ADD COLUMN request_hash VARCHAR(64);

ALTER TABLE stock_transfers ADD CONSTRAINT uq_stock_transfers_transfer_context UNIQUE (id, pharmacy_id, source_location_id, destination_location_id);

ALTER TABLE stock_transfer_items ADD COLUMN line_number INTEGER;

ALTER TABLE stock_transfer_items ADD COLUMN source_location_id UUID;

ALTER TABLE stock_transfer_items ADD COLUMN destination_location_id UUID;

ALTER TABLE stock_transfer_items ADD COLUMN source_storage_position_id UUID;

ALTER TABLE stock_transfer_items ADD COLUMN destination_storage_position_id UUID;

WITH numbered AS (
                SELECT transfer_id, pharmacy_id, batch_id,
                       row_number() OVER (
                           PARTITION BY transfer_id ORDER BY batch_id
                       ) - 1 AS line_number
                FROM stock_transfer_items
            )
            UPDATE stock_transfer_items AS item
            SET line_number = numbered.line_number,
                source_location_id = transfer.source_location_id,
                destination_location_id = transfer.destination_location_id
            FROM numbered
            JOIN stock_transfers AS transfer
              ON transfer.id = numbered.transfer_id
             AND transfer.pharmacy_id = numbered.pharmacy_id
            WHERE item.transfer_id = numbered.transfer_id
              AND item.batch_id = numbered.batch_id;

ALTER TABLE stock_transfer_items ALTER COLUMN line_number SET NOT NULL;

ALTER TABLE stock_transfer_items ALTER COLUMN source_location_id SET NOT NULL;

ALTER TABLE stock_transfer_items ALTER COLUMN destination_location_id SET NOT NULL;

ALTER TABLE stock_transfer_items DROP CONSTRAINT stock_transfer_items_pkey;

ALTER TABLE stock_transfer_items ADD CONSTRAINT stock_transfer_items_pkey PRIMARY KEY (transfer_id, line_number);

ALTER TABLE stock_transfer_items DROP CONSTRAINT fk_stock_transfer_items_transfer_same_tenant;

ALTER TABLE stock_transfer_items ADD CONSTRAINT fk_stock_transfer_items_transfer_context FOREIGN KEY(transfer_id, pharmacy_id, source_location_id, destination_location_id) REFERENCES stock_transfers (id, pharmacy_id, source_location_id, destination_location_id) ON DELETE CASCADE;

ALTER TABLE stock_transfer_items ADD CONSTRAINT fk_stock_transfer_items_source_position FOREIGN KEY(source_storage_position_id, pharmacy_id, source_location_id) REFERENCES storage_positions (id, pharmacy_id, location_id) ON DELETE RESTRICT;

ALTER TABLE stock_transfer_items ADD CONSTRAINT fk_stock_transfer_items_destination_position FOREIGN KEY(destination_storage_position_id, pharmacy_id, destination_location_id) REFERENCES storage_positions (id, pharmacy_id, location_id) ON DELETE RESTRICT;

ALTER TABLE stock_transfer_items ADD CONSTRAINT ck_stock_transfer_item_line_number_nonnegative CHECK (line_number >= 0);

ALTER TABLE stock_transfer_items ADD CONSTRAINT ck_stock_transfer_item_position_move_distinct CHECK (
        source_location_id <> destination_location_id
        OR (
            source_storage_position_id IS NOT NULL
            AND destination_storage_position_id IS NOT NULL
            AND source_storage_position_id <> destination_storage_position_id
        )
        );

UPDATE alembic_version SET version_num='20261218_05' WHERE alembic_version.version_num = '20261218_04';

-- Running upgrade 20261218_05 -> 20261218_06

CREATE TABLE suppliers (
    id UUID DEFAULT gen_random_uuid() NOT NULL,
    pharmacy_id UUID NOT NULL,
    company_name VARCHAR(200) NOT NULL,
    contact_name VARCHAR(200),
    phone VARCHAR(40),
    email VARCHAR(254),
    address VARCHAR(500),
    payment_terms VARCHAR(500),
    notes VARCHAR(1000),
    is_active BOOLEAN DEFAULT true NOT NULL,
    created_by UUID NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_suppliers_id_pharmacy UNIQUE (id, pharmacy_id),
    CONSTRAINT fk_suppliers_pharmacy FOREIGN KEY(pharmacy_id) REFERENCES pharmacies (id) ON DELETE RESTRICT,
    CONSTRAINT fk_suppliers_created_by FOREIGN KEY(created_by) REFERENCES profiles (id) ON DELETE RESTRICT,
    CONSTRAINT ck_supplier_company_name CHECK (length(btrim(company_name)) > 0)
);

COMMENT ON TABLE suppliers IS 'Supplier contact and payment terms are private to the owning pharmacy.';

CREATE INDEX ix_suppliers_pharmacy_active_name ON suppliers (pharmacy_id, is_active, company_name);

CREATE TABLE supplier_categories (
    pharmacy_id UUID NOT NULL,
    supplier_id UUID NOT NULL,
    category_id UUID NOT NULL,
    CONSTRAINT pk_supplier_categories PRIMARY KEY (pharmacy_id, supplier_id, category_id),
    CONSTRAINT fk_supplier_categories_supplier_same_pharmacy FOREIGN KEY(supplier_id, pharmacy_id) REFERENCES suppliers (id, pharmacy_id) ON DELETE CASCADE,
    CONSTRAINT fk_supplier_categories_category_same_pharmacy FOREIGN KEY(category_id, pharmacy_id) REFERENCES categories (id, pharmacy_id) ON DELETE RESTRICT
);

CREATE TABLE purchases (
    id UUID DEFAULT gen_random_uuid() NOT NULL,
    pharmacy_id UUID NOT NULL,
    supplier_id UUID NOT NULL,
    supplier_invoice_number VARCHAR(120) NOT NULL,
    purchase_date DATE NOT NULL,
    location_id UUID NOT NULL,
    idempotency_key UUID NOT NULL,
    request_hash VARCHAR(64) NOT NULL,
    subtotal NUMERIC(14, 2) NOT NULL,
    created_by UUID NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_purchases_id_pharmacy_location UNIQUE (id, pharmacy_id, location_id),
    CONSTRAINT uq_purchases_idempotency UNIQUE (pharmacy_id, idempotency_key),
    CONSTRAINT fk_purchases_supplier_same_pharmacy FOREIGN KEY(supplier_id, pharmacy_id) REFERENCES suppliers (id, pharmacy_id) ON DELETE RESTRICT,
    CONSTRAINT fk_purchases_location_same_pharmacy FOREIGN KEY(location_id, pharmacy_id) REFERENCES stock_locations (id, pharmacy_id) ON DELETE RESTRICT,
    CONSTRAINT fk_purchases_created_by FOREIGN KEY(created_by) REFERENCES profiles (id) ON DELETE RESTRICT,
    CONSTRAINT ck_purchase_invoice_number CHECK (length(btrim(supplier_invoice_number)) > 0),
    CONSTRAINT ck_purchase_subtotal CHECK (subtotal >= 0)
);

COMMENT ON TABLE purchases IS 'Posted purchase totals and idempotency are immutable financial history.';

CREATE INDEX ix_purchases_pharmacy_date ON purchases (pharmacy_id, purchase_date, created_at);

CREATE UNIQUE INDEX uq_purchase_supplier_invoice_lower ON purchases (pharmacy_id, supplier_id, lower(supplier_invoice_number));

CREATE TABLE purchase_items (
    purchase_id UUID NOT NULL,
    pharmacy_id UUID NOT NULL,
    location_id UUID NOT NULL,
    line_number INTEGER NOT NULL,
    batch_id UUID NOT NULL,
    storage_position_id UUID,
    quantity INTEGER NOT NULL,
    unit_cost NUMERIC(12, 2) NOT NULL,
    line_total NUMERIC(14, 2) NOT NULL,
    CONSTRAINT pk_purchase_items PRIMARY KEY (purchase_id, line_number),
    CONSTRAINT uq_purchase_item_batch UNIQUE (pharmacy_id, batch_id),
    CONSTRAINT fk_purchase_items_purchase_context FOREIGN KEY(purchase_id, pharmacy_id, location_id) REFERENCES purchases (id, pharmacy_id, location_id) ON DELETE CASCADE,
    CONSTRAINT fk_purchase_items_batch_same_pharmacy FOREIGN KEY(batch_id, pharmacy_id) REFERENCES inventory_batches (id, pharmacy_id) ON DELETE RESTRICT,
    CONSTRAINT fk_purchase_items_position_same_location FOREIGN KEY(storage_position_id, pharmacy_id, location_id) REFERENCES storage_positions (id, pharmacy_id, location_id) ON DELETE RESTRICT,
    CONSTRAINT ck_purchase_item_line_number CHECK (line_number >= 0),
    CONSTRAINT ck_purchase_item_quantity CHECK (quantity > 0),
    CONSTRAINT ck_purchase_item_unit_cost CHECK (unit_cost >= 0),
    CONSTRAINT ck_purchase_item_exact_line_total CHECK (line_total = quantity * unit_cost)
);

UPDATE alembic_version SET version_num='20261218_06' WHERE alembic_version.version_num = '20261218_05';

-- Running upgrade 20261218_06 -> 20261218_07

ALTER TABLE public."alembic_version" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."categories" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."global_product_barcodes" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."global_product_sources" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."global_products" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."inventory_balances" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."inventory_batches" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."pharmacies" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."pharmacy_memberships" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."pharmacy_products" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."product_barcodes" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."product_location_thresholds" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."profiles" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."purchase_items" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."purchases" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."stock_alerts" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."stock_locations" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."stock_movements" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."stock_transfer_items" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."stock_transfers" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."storage_positions" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."supplier_categories" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."suppliers" ENABLE ROW LEVEL SECURITY;

REVOKE ALL PRIVILEGES ON TABLE public."alembic_version", public."categories", public."global_product_barcodes", public."global_product_sources", public."global_products", public."inventory_balances", public."inventory_batches", public."pharmacies", public."pharmacy_memberships", public."pharmacy_products", public."product_barcodes", public."product_location_thresholds", public."profiles", public."purchase_items", public."purchases", public."stock_alerts", public."stock_locations", public."stock_movements", public."stock_transfer_items", public."stock_transfers", public."storage_positions", public."supplier_categories", public."suppliers" FROM PUBLIC;

DO $$
        DECLARE api_role text;
        BEGIN
            FOREACH api_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
                IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = api_role) THEN
                    EXECUTE 'REVOKE ALL PRIVILEGES ON TABLE public."alembic_version", public."categories", public."global_product_barcodes", public."global_product_sources", public."global_products", public."inventory_balances", public."inventory_batches", public."pharmacies", public."pharmacy_memberships", public."pharmacy_products", public."product_barcodes", public."product_location_thresholds", public."profiles", public."purchase_items", public."purchases", public."stock_alerts", public."stock_locations", public."stock_movements", public."stock_transfer_items", public."stock_transfers", public."storage_positions", public."supplier_categories", public."suppliers" FROM '
                        || quote_ident(api_role);
                END IF;
            END LOOP;
        END $$;;

UPDATE alembic_version SET version_num='20261218_07' WHERE alembic_version.version_num = '20261218_06';

COMMIT;
