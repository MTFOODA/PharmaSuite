"""Add tenant-scoped suppliers and auditable purchase receiving.

Revision ID: 20261218_06
"""

from alembic import op
import sqlalchemy as sa

revision = "20261218_06"
down_revision = "20261218_05"
branch_labels = None
depends_on = None


def upgrade() -> None:
    """أضف الموردين والمشتريات مع مفاتيح خارجية تحفظ عزل الصيدليات."""
    op.create_table(
        "suppliers",
        sa.Column(
            "id", sa.Uuid(), primary_key=True, server_default=sa.text("gen_random_uuid()")
        ),
        sa.Column("pharmacy_id", sa.Uuid(), nullable=False),
        sa.Column("company_name", sa.String(200), nullable=False),
        sa.Column("contact_name", sa.String(200), nullable=True),
        sa.Column("phone", sa.String(40), nullable=True),
        sa.Column("email", sa.String(254), nullable=True),
        sa.Column("address", sa.String(500), nullable=True),
        sa.Column("payment_terms", sa.String(500), nullable=True),
        sa.Column("notes", sa.String(1000), nullable=True),
        sa.Column("is_active", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column("created_by", sa.Uuid(), nullable=False),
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
        sa.UniqueConstraint("id", "pharmacy_id", name="uq_suppliers_id_pharmacy"),
        sa.ForeignKeyConstraint(
            ["pharmacy_id"],
            ["pharmacies.id"],
            name="fk_suppliers_pharmacy",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["created_by"],
            ["profiles.id"],
            name="fk_suppliers_created_by",
            ondelete="RESTRICT",
        ),
        sa.CheckConstraint(
            "length(btrim(company_name)) > 0",
            name="ck_supplier_company_name",
        ),
        comment="Supplier contact and payment terms are private to the owning pharmacy.",
    )
    op.create_index(
        "ix_suppliers_pharmacy_active_name",
        "suppliers",
        ["pharmacy_id", "is_active", "company_name"],
    )

    op.create_table(
        "supplier_categories",
        sa.Column("pharmacy_id", sa.Uuid(), nullable=False),
        sa.Column("supplier_id", sa.Uuid(), nullable=False),
        sa.Column("category_id", sa.Uuid(), nullable=False),
        sa.PrimaryKeyConstraint(
            "pharmacy_id",
            "supplier_id",
            "category_id",
            name="pk_supplier_categories",
        ),
        sa.ForeignKeyConstraint(
            ["supplier_id", "pharmacy_id"],
            ["suppliers.id", "suppliers.pharmacy_id"],
            name="fk_supplier_categories_supplier_same_pharmacy",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["category_id", "pharmacy_id"],
            ["categories.id", "categories.pharmacy_id"],
            name="fk_supplier_categories_category_same_pharmacy",
            ondelete="RESTRICT",
        ),
    )

    op.create_table(
        "purchases",
        sa.Column(
            "id", sa.Uuid(), primary_key=True, server_default=sa.text("gen_random_uuid()")
        ),
        sa.Column("pharmacy_id", sa.Uuid(), nullable=False),
        sa.Column("supplier_id", sa.Uuid(), nullable=False),
        sa.Column("supplier_invoice_number", sa.String(120), nullable=False),
        sa.Column("purchase_date", sa.Date(), nullable=False),
        sa.Column("location_id", sa.Uuid(), nullable=False),
        sa.Column("idempotency_key", sa.Uuid(), nullable=False),
        sa.Column("request_hash", sa.String(64), nullable=False),
        sa.Column("subtotal", sa.Numeric(14, 2), nullable=False),
        sa.Column("created_by", sa.Uuid(), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("now()"),
        ),
        sa.UniqueConstraint(
            "id",
            "pharmacy_id",
            "location_id",
            name="uq_purchases_id_pharmacy_location",
        ),
        sa.UniqueConstraint(
            "pharmacy_id",
            "idempotency_key",
            name="uq_purchases_idempotency",
        ),
        sa.ForeignKeyConstraint(
            ["supplier_id", "pharmacy_id"],
            ["suppliers.id", "suppliers.pharmacy_id"],
            name="fk_purchases_supplier_same_pharmacy",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["location_id", "pharmacy_id"],
            ["stock_locations.id", "stock_locations.pharmacy_id"],
            name="fk_purchases_location_same_pharmacy",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["created_by"],
            ["profiles.id"],
            name="fk_purchases_created_by",
            ondelete="RESTRICT",
        ),
        sa.CheckConstraint(
            "length(btrim(supplier_invoice_number)) > 0",
            name="ck_purchase_invoice_number",
        ),
        sa.CheckConstraint("subtotal >= 0", name="ck_purchase_subtotal"),
        comment="Posted purchase totals and idempotency are immutable financial history.",
    )
    op.create_index(
        "ix_purchases_pharmacy_date",
        "purchases",
        ["pharmacy_id", "purchase_date", "created_at"],
    )
    op.create_index(
        "uq_purchase_supplier_invoice_lower",
        "purchases",
        [
            "pharmacy_id",
            "supplier_id",
            sa.text("lower(supplier_invoice_number)"),
        ],
        unique=True,
    )

    op.create_table(
        "purchase_items",
        sa.Column("purchase_id", sa.Uuid(), nullable=False),
        sa.Column("pharmacy_id", sa.Uuid(), nullable=False),
        sa.Column("location_id", sa.Uuid(), nullable=False),
        sa.Column("line_number", sa.Integer(), nullable=False),
        sa.Column("batch_id", sa.Uuid(), nullable=False),
        sa.Column("storage_position_id", sa.Uuid(), nullable=True),
        sa.Column("quantity", sa.Integer(), nullable=False),
        sa.Column("unit_cost", sa.Numeric(12, 2), nullable=False),
        sa.Column("line_total", sa.Numeric(14, 2), nullable=False),
        sa.PrimaryKeyConstraint(
            "purchase_id", "line_number", name="pk_purchase_items"
        ),
        sa.UniqueConstraint(
            "pharmacy_id", "batch_id", name="uq_purchase_item_batch"
        ),
        sa.ForeignKeyConstraint(
            ["purchase_id", "pharmacy_id", "location_id"],
            ["purchases.id", "purchases.pharmacy_id", "purchases.location_id"],
            name="fk_purchase_items_purchase_context",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["batch_id", "pharmacy_id"],
            ["inventory_batches.id", "inventory_batches.pharmacy_id"],
            name="fk_purchase_items_batch_same_pharmacy",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["storage_position_id", "pharmacy_id", "location_id"],
            [
                "storage_positions.id",
                "storage_positions.pharmacy_id",
                "storage_positions.location_id",
            ],
            name="fk_purchase_items_position_same_location",
            ondelete="RESTRICT",
        ),
        sa.CheckConstraint("line_number >= 0", name="ck_purchase_item_line_number"),
        sa.CheckConstraint("quantity > 0", name="ck_purchase_item_quantity"),
        sa.CheckConstraint("unit_cost >= 0", name="ck_purchase_item_unit_cost"),
        sa.CheckConstraint(
            "line_total = quantity * unit_cost",
            name="ck_purchase_item_exact_line_total",
        ),
    )


def downgrade() -> None:
    """احمِ سجل الاستلام المالي من الحذف عبر تراجع غير آمن."""
    op.execute(
        sa.text(
            """
            DO $$
            BEGIN
                IF EXISTS (SELECT 1 FROM purchases) THEN
                    RAISE EXCEPTION
                        'Cannot downgrade after purchase history exists';
                END IF;
            END
            $$;
            """
        )
    )
    op.drop_table("purchase_items")
    op.drop_index("ix_purchases_pharmacy_date", table_name="purchases")
    op.drop_table("purchases")
    op.drop_table("supplier_categories")
    op.drop_index("ix_suppliers_pharmacy_active_name", table_name="suppliers")
    op.drop_table("suppliers")
