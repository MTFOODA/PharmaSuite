"""Add per-product, per-location minimum-stock threshold overrides.

Revision ID: 20261218_04
"""

from alembic import op
import sqlalchemy as sa

revision = "20261218_04"
down_revision = "20261218_03"
branch_labels = None
depends_on = None


def upgrade() -> None:
    """Create tenant-scoped minimum-stock overrides for alert calculation."""
    op.create_table(
        "product_location_thresholds",
        sa.Column(
            "id", sa.Uuid(), primary_key=True, server_default=sa.text("gen_random_uuid()")
        ),
        sa.Column("pharmacy_id", sa.Uuid(), nullable=False),
        sa.Column("pharmacy_product_id", sa.Uuid(), nullable=False),
        sa.Column("location_id", sa.Uuid(), nullable=False),
        sa.Column("minimum_stock", sa.Integer(), nullable=False),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("now()"),
        ),
        sa.UniqueConstraint(
            "pharmacy_id",
            "pharmacy_product_id",
            "location_id",
            name="uq_product_location_threshold",
        ),
        sa.ForeignKeyConstraint(
            ["pharmacy_product_id", "pharmacy_id"],
            ["pharmacy_products.id", "pharmacy_products.pharmacy_id"],
            name="fk_product_location_threshold_product",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["location_id", "pharmacy_id"],
            ["stock_locations.id", "stock_locations.pharmacy_id"],
            name="fk_product_location_threshold_location",
            ondelete="RESTRICT",
        ),
        sa.CheckConstraint("minimum_stock >= 0", name="ck_product_location_threshold_nonnegative"),
        comment="Optional location override; otherwise pharmacy_products.minimum_stock applies.",
    )
    op.create_index(
        "ix_product_location_threshold_location",
        "product_location_thresholds",
        ["pharmacy_id", "location_id"],
    )


def downgrade() -> None:
    """Remove location-specific threshold overrides."""
    op.drop_index(
        "ix_product_location_threshold_location",
        table_name="product_location_thresholds",
    )
    op.drop_table("product_location_thresholds")
