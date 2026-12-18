"""Allow separate receipts to retain their individual acquisition costs.

Revision ID: 20261218_03
"""

from alembic import op

revision = "20261218_03"
down_revision = "20261218_02"
branch_labels = None
depends_on = None


def upgrade() -> None:
    """Permit distinct receipt batches for repeated product lots."""
    op.drop_constraint(
        "uq_inventory_batch_lot",
        "inventory_batches",
        type_="unique",
    )


def downgrade() -> None:
    """Restore lot uniqueness when no repeated receipt batches exist."""
    op.create_unique_constraint(
        "uq_inventory_batch_lot",
        "inventory_batches",
        [
            "pharmacy_id",
            "pharmacy_product_id",
            "lot_number",
            "expires_on",
        ],
        postgresql_nulls_not_distinct=True,
    )
