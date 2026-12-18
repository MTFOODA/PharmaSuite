"""Add tenant-scoped catalog and auditable inventory foundations.

Revision ID: 20261218_02
"""

from alembic import op
import sqlalchemy as sa

revision = "20261218_02"
down_revision = "20261218_01"
branch_labels = None
depends_on = None


def upgrade() -> None:
    """Create catalog and inventory tables with tenant-preserving foreign keys."""
    op.create_table(
        "categories",
        sa.Column(
            "id", sa.Uuid(), primary_key=True, server_default=sa.text("gen_random_uuid()")
        ),
        sa.Column(
            "pharmacy_id",
            sa.Uuid(),
            sa.ForeignKey("pharmacies.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("parent_id", sa.Uuid(), nullable=True),
        sa.Column("slug", sa.String(140), nullable=False),
        sa.Column("name_en", sa.String(120), nullable=False),
        sa.Column("name_ar", sa.String(120), nullable=True),
        sa.Column("description_en", sa.String(500), nullable=True),
        sa.Column("description_ar", sa.String(500), nullable=True),
        sa.Column("display_order", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("is_visible", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column("archived_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("now()"),
        ),
        sa.UniqueConstraint("id", "pharmacy_id", name="uq_categories_id_pharmacy"),
        sa.UniqueConstraint("pharmacy_id", "slug", name="uq_category_tenant_slug"),
        sa.ForeignKeyConstraint(
            ["parent_id", "pharmacy_id"],
            ["categories.id", "categories.pharmacy_id"],
            name="fk_categories_parent_same_pharmacy",
            ondelete="RESTRICT",
        ),
        sa.CheckConstraint("length(btrim(name_en)) > 0", name="ck_category_name_en"),
        sa.CheckConstraint("display_order >= 0", name="ck_category_display_order"),
        comment="Categories are owned by one pharmacy; parent links cannot cross tenants.",
    )
    op.create_index("ix_categories_pharmacy_parent", "categories", ["pharmacy_id", "parent_id"])

    op.create_table(
        "global_products",
        sa.Column(
            "id", sa.Uuid(), primary_key=True, server_default=sa.text("gen_random_uuid()")
        ),
        sa.Column("name_en", sa.String(200), nullable=False),
        sa.Column("name_ar", sa.String(200), nullable=True),
        sa.Column("active_ingredient", sa.String(200), nullable=True),
        sa.Column("manufacturer", sa.String(200), nullable=True),
        sa.Column("product_kind", sa.String(24), nullable=False),
        sa.Column("verification_status", sa.String(24), nullable=False),
        sa.Column("source_label", sa.String(100), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("now()"),
        ),
        sa.CheckConstraint("length(btrim(name_en)) > 0", name="ck_global_product_name_en"),
        sa.CheckConstraint(
            "product_kind IN ('medicine', 'health_product', 'device')",
            name="ck_global_product_kind",
        ),
        sa.CheckConstraint(
            "verification_status IN ('unverified', 'verified')",
            name="ck_global_product_verification",
        ),
        comment="Reference catalog only; pharmacy price and stock belong to pharmacy_products.",
    )

    op.create_table(
        "global_product_sources",
        sa.Column(
            "id", sa.Uuid(), primary_key=True, server_default=sa.text("gen_random_uuid()")
        ),
        sa.Column(
            "global_product_id",
            sa.Uuid(),
            sa.ForeignKey("global_products.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("provider_name", sa.String(120), nullable=False),
        sa.Column("external_reference", sa.String(240), nullable=False),
        sa.Column(
            "recorded_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("now()"),
        ),
        sa.UniqueConstraint(
            "provider_name", "external_reference", name="uq_global_product_source_external"
        ),
    )

    op.create_table(
        "pharmacy_products",
        sa.Column(
            "id", sa.Uuid(), primary_key=True, server_default=sa.text("gen_random_uuid()")
        ),
        sa.Column(
            "pharmacy_id",
            sa.Uuid(),
            sa.ForeignKey("pharmacies.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("global_product_id", sa.Uuid(), nullable=True),
        sa.Column("category_id", sa.Uuid(), nullable=True),
        sa.Column("name_en", sa.String(200), nullable=False),
        sa.Column("name_ar", sa.String(200), nullable=True),
        sa.Column("description_en", sa.String(1000), nullable=True),
        sa.Column("description_ar", sa.String(1000), nullable=True),
        sa.Column("product_kind", sa.String(24), nullable=False),
        sa.Column("verification_status", sa.String(24), nullable=False, server_default="unverified"),
        sa.Column("listing_status", sa.String(24), nullable=False, server_default="draft"),
        sa.Column("selling_price", sa.Numeric(12, 2), nullable=False),
        sa.Column("minimum_stock", sa.Integer(), nullable=False, server_default="0"),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("now()"),
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("now()"),
        ),
        sa.UniqueConstraint("id", "pharmacy_id", name="uq_pharmacy_products_id_pharmacy"),
        sa.ForeignKeyConstraint(
            ["category_id", "pharmacy_id"],
            ["categories.id", "categories.pharmacy_id"],
            name="fk_pharmacy_products_category_same_tenant",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["global_product_id"],
            ["global_products.id"],
            name="fk_pharmacy_products_global_product",
            ondelete="RESTRICT",
        ),
        sa.CheckConstraint("length(btrim(name_en)) > 0", name="ck_pharmacy_product_name_en"),
        sa.CheckConstraint("selling_price >= 0", name="ck_pharmacy_product_selling_price"),
        sa.CheckConstraint("minimum_stock >= 0", name="ck_pharmacy_product_minimum_stock"),
        sa.CheckConstraint(
            "product_kind IN ('medicine', 'health_product', 'device')",
            name="ck_pharmacy_product_kind",
        ),
        sa.CheckConstraint(
            "verification_status IN ('unverified', 'verified')",
            name="ck_pharmacy_product_verification",
        ),
        sa.CheckConstraint(
            "listing_status IN ('draft', 'published', 'unpublished', 'archived')",
            name="ck_pharmacy_product_listing_status",
        ),
        sa.CheckConstraint(
            "listing_status <> 'published' OR product_kind <> 'medicine' "
            "OR verification_status = 'verified'",
            name="ck_unverified_medicine_not_published",
        ),
        comment="Tenant-owned price, stock policy, and listing; medicine drafts need verification.",
    )
    op.create_index(
        "ix_pharmacy_products_tenant_status",
        "pharmacy_products",
        ["pharmacy_id", "listing_status"],
    )
    op.create_index(
        "ix_pharmacy_products_category",
        "pharmacy_products",
        ["pharmacy_id", "category_id"],
    )

    op.create_table(
        "global_product_barcodes",
        sa.Column(
            "id", sa.Uuid(), primary_key=True, server_default=sa.text("gen_random_uuid()")
        ),
        sa.Column(
            "global_product_id",
            sa.Uuid(),
            sa.ForeignKey("global_products.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("barcode", sa.String(64), nullable=False),
        sa.Column("format", sa.String(16), nullable=False),
        sa.UniqueConstraint("barcode", name="uq_global_product_barcode"),
        sa.CheckConstraint(
            "format IN ('ean8', 'ean13', 'upca', 'upce', 'code128', 'gs1')",
            name="ck_global_product_barcode_format",
        ),
        sa.CheckConstraint("length(barcode) BETWEEN 4 AND 64", name="ck_global_product_barcode_length"),
    )

    op.create_table(
        "product_barcodes",
        sa.Column(
            "id", sa.Uuid(), primary_key=True, server_default=sa.text("gen_random_uuid()")
        ),
        sa.Column("pharmacy_id", sa.Uuid(), nullable=False),
        sa.Column("pharmacy_product_id", sa.Uuid(), nullable=False),
        sa.Column("barcode", sa.String(64), nullable=False),
        sa.Column("format", sa.String(16), nullable=False),
        sa.UniqueConstraint("pharmacy_id", "barcode", name="uq_product_barcode_tenant"),
        sa.ForeignKeyConstraint(
            ["pharmacy_product_id", "pharmacy_id"],
            ["pharmacy_products.id", "pharmacy_products.pharmacy_id"],
            name="fk_product_barcode_same_tenant",
            ondelete="CASCADE",
        ),
        sa.CheckConstraint(
            "format IN ('ean8', 'ean13', 'upca', 'upce', 'code128', 'gs1')",
            name="ck_product_barcode_format",
        ),
        sa.CheckConstraint("length(barcode) BETWEEN 4 AND 64", name="ck_product_barcode_length"),
    )
    op.create_index("ix_product_barcodes_product", "product_barcodes", ["pharmacy_product_id"])

    op.create_table(
        "stock_locations",
        sa.Column(
            "id", sa.Uuid(), primary_key=True, server_default=sa.text("gen_random_uuid()")
        ),
        sa.Column(
            "pharmacy_id",
            sa.Uuid(),
            sa.ForeignKey("pharmacies.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("name", sa.String(120), nullable=False),
        sa.Column("location_type", sa.String(24), nullable=False),
        sa.Column("is_active", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("now()"),
        ),
        sa.UniqueConstraint("id", "pharmacy_id", name="uq_stock_locations_id_pharmacy"),
        sa.UniqueConstraint("pharmacy_id", "name", name="uq_stock_locations_tenant_name"),
        sa.CheckConstraint("length(btrim(name)) > 0", name="ck_stock_location_name"),
        sa.CheckConstraint(
            "location_type IN ('warehouse', 'store', 'other')",
            name="ck_stock_location_type",
        ),
    )

    op.create_table(
        "storage_positions",
        sa.Column(
            "id", sa.Uuid(), primary_key=True, server_default=sa.text("gen_random_uuid()")
        ),
        sa.Column("pharmacy_id", sa.Uuid(), nullable=False),
        sa.Column("location_id", sa.Uuid(), nullable=False),
        sa.Column("code", sa.String(40), nullable=False),
        sa.Column("description", sa.String(200), nullable=True),
        sa.Column("is_active", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.UniqueConstraint("id", "pharmacy_id", name="uq_storage_positions_id_pharmacy"),
        sa.UniqueConstraint(
            "id", "pharmacy_id", "location_id", name="uq_storage_position_location_scope"
        ),
        sa.UniqueConstraint("location_id", "code", name="uq_storage_positions_location_code"),
        sa.ForeignKeyConstraint(
            ["location_id", "pharmacy_id"],
            ["stock_locations.id", "stock_locations.pharmacy_id"],
            name="fk_storage_positions_same_tenant",
            ondelete="RESTRICT",
        ),
        sa.CheckConstraint("length(btrim(code)) > 0", name="ck_storage_position_code"),
    )

    op.create_table(
        "inventory_batches",
        sa.Column(
            "id", sa.Uuid(), primary_key=True, server_default=sa.text("gen_random_uuid()")
        ),
        sa.Column("pharmacy_id", sa.Uuid(), nullable=False),
        sa.Column("pharmacy_product_id", sa.Uuid(), nullable=False),
        sa.Column("lot_number", sa.String(100), nullable=False),
        sa.Column("expires_on", sa.Date(), nullable=True),
        sa.Column("received_quantity", sa.Integer(), nullable=False),
        sa.Column("unit_cost", sa.Numeric(12, 2), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("now()"),
        ),
        sa.UniqueConstraint("id", "pharmacy_id", name="uq_inventory_batches_id_pharmacy"),
        sa.UniqueConstraint(
            "pharmacy_id",
            "pharmacy_product_id",
            "lot_number",
            "expires_on",
            name="uq_inventory_batch_lot",
            postgresql_nulls_not_distinct=True,
        ),
        sa.ForeignKeyConstraint(
            ["pharmacy_product_id", "pharmacy_id"],
            ["pharmacy_products.id", "pharmacy_products.pharmacy_id"],
            name="fk_inventory_batches_same_tenant",
            ondelete="RESTRICT",
        ),
        sa.CheckConstraint("length(btrim(lot_number)) > 0", name="ck_inventory_batch_lot"),
        sa.CheckConstraint("received_quantity > 0", name="ck_inventory_batch_received_quantity"),
        sa.CheckConstraint("unit_cost >= 0", name="ck_inventory_batch_unit_cost"),
    )
    op.create_index(
        "ix_inventory_batches_fefo",
        "inventory_batches",
        ["pharmacy_id", "pharmacy_product_id", "expires_on"],
    )

    op.create_table(
        "inventory_balances",
        sa.Column(
            "id", sa.Uuid(), primary_key=True, server_default=sa.text("gen_random_uuid()")
        ),
        sa.Column("pharmacy_id", sa.Uuid(), nullable=False),
        sa.Column("batch_id", sa.Uuid(), nullable=False),
        sa.Column("location_id", sa.Uuid(), nullable=False),
        sa.Column("storage_position_id", sa.Uuid(), nullable=True),
        sa.Column("quantity_on_hand", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("quantity_reserved", sa.Integer(), nullable=False, server_default="0"),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("now()"),
        ),
        sa.UniqueConstraint(
            "pharmacy_id", "batch_id", "location_id", name="uq_inventory_balance_batch_location"
        ),
        sa.ForeignKeyConstraint(
            ["batch_id", "pharmacy_id"],
            ["inventory_batches.id", "inventory_batches.pharmacy_id"],
            name="fk_inventory_balances_batch_same_tenant",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["location_id", "pharmacy_id"],
            ["stock_locations.id", "stock_locations.pharmacy_id"],
            name="fk_inventory_balances_location_same_tenant",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["storage_position_id", "pharmacy_id", "location_id"],
            [
                "storage_positions.id",
                "storage_positions.pharmacy_id",
                "storage_positions.location_id",
            ],
            name="fk_inventory_balances_position_same_tenant",
            ondelete="RESTRICT",
        ),
        sa.CheckConstraint("quantity_on_hand >= 0", name="ck_inventory_balance_on_hand_nonnegative"),
        sa.CheckConstraint("quantity_reserved >= 0", name="ck_inventory_balance_reserved_nonnegative"),
        sa.CheckConstraint(
            "quantity_reserved <= quantity_on_hand",
            name="ck_inventory_balance_reserved_not_overdrawn",
        ),
        comment="Available quantity is on-hand minus reservations; expired batches are excluded by queries.",
    )
    op.create_index(
        "ix_inventory_balances_product_location",
        "inventory_balances",
        ["pharmacy_id", "location_id"],
    )

    op.create_table(
        "stock_movements",
        sa.Column(
            "id", sa.Uuid(), primary_key=True, server_default=sa.text("gen_random_uuid()")
        ),
        sa.Column("pharmacy_id", sa.Uuid(), nullable=False),
        sa.Column("batch_id", sa.Uuid(), nullable=False),
        sa.Column("location_id", sa.Uuid(), nullable=False),
        sa.Column("movement_type", sa.String(24), nullable=False),
        sa.Column("quantity_delta", sa.Integer(), nullable=False),
        sa.Column("idempotency_key", sa.Uuid(), nullable=False),
        sa.Column("line_number", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("actor_profile_id", sa.Uuid(), sa.ForeignKey("profiles.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("reference", sa.String(120), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
        sa.UniqueConstraint(
            "pharmacy_id",
            "idempotency_key",
            "line_number",
            name="uq_stock_movement_idempotency_line",
        ),
        sa.ForeignKeyConstraint(
            ["batch_id", "pharmacy_id"],
            ["inventory_batches.id", "inventory_batches.pharmacy_id"],
            name="fk_stock_movements_batch_same_tenant",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["location_id", "pharmacy_id"],
            ["stock_locations.id", "stock_locations.pharmacy_id"],
            name="fk_stock_movements_location_same_tenant",
            ondelete="RESTRICT",
        ),
        sa.CheckConstraint(
            "movement_type IN ('receipt', 'adjustment', 'transfer', 'sale', 'return')",
            name="ck_stock_movement_type",
        ),
        sa.CheckConstraint("quantity_delta <> 0", name="ck_stock_movement_nonzero"),
        sa.CheckConstraint("line_number >= 0", name="ck_stock_movement_line_number"),
        comment="Append-only inventory audit ledger; application APIs never update or delete movement rows.",
    )
    op.create_index(
        "ix_stock_movements_batch_created", "stock_movements", ["pharmacy_id", "batch_id", "created_at"]
    )

    op.create_table(
        "stock_transfers",
        sa.Column(
            "id", sa.Uuid(), primary_key=True, server_default=sa.text("gen_random_uuid()")
        ),
        sa.Column("pharmacy_id", sa.Uuid(), nullable=False),
        sa.Column("source_location_id", sa.Uuid(), nullable=False),
        sa.Column("destination_location_id", sa.Uuid(), nullable=False),
        sa.Column("status", sa.String(20), nullable=False, server_default="draft"),
        sa.Column("idempotency_key", sa.Uuid(), nullable=False),
        sa.Column("created_by", sa.Uuid(), sa.ForeignKey("profiles.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
        sa.Column("received_at", sa.DateTime(timezone=True), nullable=True),
        sa.UniqueConstraint("pharmacy_id", "idempotency_key", name="uq_stock_transfer_idempotency"),
        sa.UniqueConstraint("id", "pharmacy_id", name="uq_stock_transfers_id_pharmacy"),
        sa.ForeignKeyConstraint(
            ["source_location_id", "pharmacy_id"],
            ["stock_locations.id", "stock_locations.pharmacy_id"],
            name="fk_stock_transfer_source_same_tenant",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["destination_location_id", "pharmacy_id"],
            ["stock_locations.id", "stock_locations.pharmacy_id"],
            name="fk_stock_transfer_destination_same_tenant",
            ondelete="RESTRICT",
        ),
        sa.CheckConstraint(
            "source_location_id <> destination_location_id",
            name="ck_stock_transfer_distinct_locations",
        ),
        sa.CheckConstraint(
            "status IN ('draft', 'in_transit', 'received', 'cancelled')",
            name="ck_stock_transfer_status",
        ),
    )

    op.create_table(
        "stock_transfer_items",
        sa.Column("pharmacy_id", sa.Uuid(), nullable=False),
        sa.Column("transfer_id", sa.Uuid(), primary_key=True),
        sa.Column("batch_id", sa.Uuid(), primary_key=True),
        sa.Column("quantity", sa.Integer(), nullable=False),
        sa.ForeignKeyConstraint(
            ["transfer_id", "pharmacy_id"],
            ["stock_transfers.id", "stock_transfers.pharmacy_id"],
            name="fk_stock_transfer_items_transfer_same_tenant",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["batch_id", "pharmacy_id"],
            ["inventory_batches.id", "inventory_batches.pharmacy_id"],
            name="fk_stock_transfer_items_batch_same_tenant",
            ondelete="RESTRICT",
        ),
        sa.CheckConstraint("quantity > 0", name="ck_stock_transfer_item_quantity"),
    )

    op.create_table(
        "stock_alerts",
        sa.Column(
            "id", sa.Uuid(), primary_key=True, server_default=sa.text("gen_random_uuid()")
        ),
        sa.Column("pharmacy_id", sa.Uuid(), nullable=False),
        sa.Column("location_id", sa.Uuid(), nullable=True),
        sa.Column("pharmacy_product_id", sa.Uuid(), nullable=False),
        sa.Column("alert_type", sa.String(20), nullable=False),
        sa.Column("condition_key", sa.String(240), nullable=False),
        sa.Column("message", sa.String(500), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
        sa.Column("resolved_at", sa.DateTime(timezone=True), nullable=True),
        sa.ForeignKeyConstraint(
            ["location_id", "pharmacy_id"],
            ["stock_locations.id", "stock_locations.pharmacy_id"],
            name="fk_stock_alert_location_same_tenant",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["pharmacy_product_id", "pharmacy_id"],
            ["pharmacy_products.id", "pharmacy_products.pharmacy_id"],
            name="fk_stock_alert_product_same_tenant",
            ondelete="RESTRICT",
        ),
        sa.CheckConstraint(
            "alert_type IN ('low_stock', 'out_of_stock', 'near_expiry', 'expired')",
            name="ck_stock_alert_type",
        ),
        sa.CheckConstraint("length(btrim(condition_key)) > 0", name="ck_stock_alert_condition"),
    )
    op.create_index(
        "uq_stock_alert_active_condition",
        "stock_alerts",
        ["pharmacy_id", "pharmacy_product_id", "condition_key"],
        unique=True,
        postgresql_where=sa.text("resolved_at IS NULL"),
    )
    op.create_index(
        "ix_stock_alerts_tenant_created", "stock_alerts", ["pharmacy_id", "created_at"]
    )

    op.execute(
        """
        CREATE FUNCTION reject_stock_movement_mutation() RETURNS trigger
        LANGUAGE plpgsql AS $$
        BEGIN
            RAISE EXCEPTION 'stock movement rows are append-only';
        END;
        $$
        """
    )
    op.execute(
        """
        CREATE TRIGGER trg_stock_movements_append_only
        BEFORE UPDATE OR DELETE ON stock_movements
        FOR EACH ROW EXECUTE FUNCTION reject_stock_movement_mutation()
        """
    )


def downgrade() -> None:
    """Remove only objects introduced by this migration in dependency order."""
    op.execute("DROP TRIGGER trg_stock_movements_append_only ON stock_movements")
    op.execute("DROP FUNCTION reject_stock_movement_mutation()")
    op.drop_index("ix_stock_alerts_tenant_created", table_name="stock_alerts")
    op.drop_index("uq_stock_alert_active_condition", table_name="stock_alerts")
    op.drop_table("stock_alerts")
    op.drop_table("stock_transfer_items")
    op.drop_table("stock_transfers")
    op.drop_index("ix_stock_movements_batch_created", table_name="stock_movements")
    op.drop_table("stock_movements")
    op.drop_index("ix_inventory_balances_product_location", table_name="inventory_balances")
    op.drop_table("inventory_balances")
    op.drop_index("ix_inventory_batches_fefo", table_name="inventory_batches")
    op.drop_table("inventory_batches")
    op.drop_table("storage_positions")
    op.drop_table("stock_locations")
    op.drop_index("ix_product_barcodes_product", table_name="product_barcodes")
    op.drop_table("product_barcodes")
    op.drop_table("global_product_barcodes")
    op.drop_index("ix_pharmacy_products_category", table_name="pharmacy_products")
    op.drop_index("ix_pharmacy_products_tenant_status", table_name="pharmacy_products")
    op.drop_table("pharmacy_products")
    op.drop_table("global_product_sources")
    op.drop_table("global_products")
    op.drop_index("ix_categories_pharmacy_parent", table_name="categories")
    op.drop_table("categories")
