"""Support auditable transfers across locations and storage positions.

Revision ID: 20261218_05
"""

from alembic import op
import sqlalchemy as sa

revision = "20261218_05"
down_revision = "20261218_04"
branch_labels = None
depends_on = None


def upgrade() -> None:
    """وسّع أرصدة المواقع وسجلات التحويل لدعم النقل الذري بين الرفوف."""
    op.drop_constraint(
        "uq_inventory_balance_batch_location",
        "inventory_balances",
        type_="unique",
    )
    op.create_unique_constraint(
        "uq_inventory_balance_batch_location_position",
        "inventory_balances",
        ["pharmacy_id", "batch_id", "location_id", "storage_position_id"],
        postgresql_nulls_not_distinct=True,
    )

    op.drop_constraint(
        "ck_stock_transfer_distinct_locations",
        "stock_transfers",
        type_="check",
    )
    op.add_column(
        "stock_transfers",
        sa.Column("note", sa.String(length=500), nullable=True),
    )
    op.add_column(
        "stock_transfers",
        sa.Column("request_hash", sa.String(length=64), nullable=True),
    )
    op.create_unique_constraint(
        "uq_stock_transfers_transfer_context",
        "stock_transfers",
        ["id", "pharmacy_id", "source_location_id", "destination_location_id"],
    )

    op.add_column(
        "stock_transfer_items",
        sa.Column("line_number", sa.Integer(), nullable=True),
    )
    op.add_column(
        "stock_transfer_items",
        sa.Column("source_location_id", sa.Uuid(), nullable=True),
    )
    op.add_column(
        "stock_transfer_items",
        sa.Column("destination_location_id", sa.Uuid(), nullable=True),
    )
    op.add_column(
        "stock_transfer_items",
        sa.Column("source_storage_position_id", sa.Uuid(), nullable=True),
    )
    op.add_column(
        "stock_transfer_items",
        sa.Column("destination_storage_position_id", sa.Uuid(), nullable=True),
    )
    op.execute(
        sa.text(
            """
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
              AND item.batch_id = numbered.batch_id
            """
        )
    )
    op.alter_column("stock_transfer_items", "line_number", nullable=False)
    op.alter_column("stock_transfer_items", "source_location_id", nullable=False)
    op.alter_column("stock_transfer_items", "destination_location_id", nullable=False)
    op.drop_constraint(
        "stock_transfer_items_pkey",
        "stock_transfer_items",
        type_="primary",
    )
    op.create_primary_key(
        "stock_transfer_items_pkey",
        "stock_transfer_items",
        ["transfer_id", "line_number"],
    )
    op.drop_constraint(
        "fk_stock_transfer_items_transfer_same_tenant",
        "stock_transfer_items",
        type_="foreignkey",
    )
    op.create_foreign_key(
        "fk_stock_transfer_items_transfer_context",
        "stock_transfer_items",
        "stock_transfers",
        [
            "transfer_id",
            "pharmacy_id",
            "source_location_id",
            "destination_location_id",
        ],
        ["id", "pharmacy_id", "source_location_id", "destination_location_id"],
        ondelete="CASCADE",
    )
    op.create_foreign_key(
        "fk_stock_transfer_items_source_position",
        "stock_transfer_items",
        "storage_positions",
        ["source_storage_position_id", "pharmacy_id", "source_location_id"],
        ["id", "pharmacy_id", "location_id"],
        ondelete="RESTRICT",
    )
    op.create_foreign_key(
        "fk_stock_transfer_items_destination_position",
        "stock_transfer_items",
        "storage_positions",
        ["destination_storage_position_id", "pharmacy_id", "destination_location_id"],
        ["id", "pharmacy_id", "location_id"],
        ondelete="RESTRICT",
    )
    op.create_check_constraint(
        "ck_stock_transfer_item_line_number_nonnegative",
        "stock_transfer_items",
        "line_number >= 0",
    )
    op.create_check_constraint(
        "ck_stock_transfer_item_position_move_distinct",
        "stock_transfer_items",
        """
        source_location_id <> destination_location_id
        OR (
            source_storage_position_id IS NOT NULL
            AND destination_storage_position_id IS NOT NULL
            AND source_storage_position_id <> destination_storage_position_id
        )
        """,
    )


def downgrade() -> None:
    """لا تسمح بالتراجع الذي سيحذف أرصدة الرفوف أو سجل التحويلات."""
    op.execute(
        sa.text(
            """
            DO $$
            BEGIN
                IF EXISTS (
                    SELECT 1
                    FROM inventory_balances
                    GROUP BY pharmacy_id, batch_id, location_id
                    HAVING count(*) > 1
                ) THEN
                    RAISE EXCEPTION
                        'Cannot downgrade position-level inventory balances';
                END IF;
                IF EXISTS (SELECT 1 FROM stock_transfers) THEN
                    RAISE EXCEPTION
                        'Cannot downgrade after stock-transfer history exists';
                END IF;
            END
            $$
            """
        )
    )
    op.drop_constraint(
        "ck_stock_transfer_item_position_move_distinct",
        "stock_transfer_items",
        type_="check",
    )
    op.drop_constraint(
        "ck_stock_transfer_item_line_number_nonnegative",
        "stock_transfer_items",
        type_="check",
    )
    op.drop_constraint(
        "fk_stock_transfer_items_destination_position",
        "stock_transfer_items",
        type_="foreignkey",
    )
    op.drop_constraint(
        "fk_stock_transfer_items_source_position",
        "stock_transfer_items",
        type_="foreignkey",
    )
    op.drop_constraint(
        "fk_stock_transfer_items_transfer_context",
        "stock_transfer_items",
        type_="foreignkey",
    )
    op.drop_constraint(
        "stock_transfer_items_pkey",
        "stock_transfer_items",
        type_="primary",
    )
    op.create_primary_key(
        "stock_transfer_items_pkey",
        "stock_transfer_items",
        ["transfer_id", "batch_id"],
    )
    op.create_foreign_key(
        "fk_stock_transfer_items_transfer_same_tenant",
        "stock_transfer_items",
        "stock_transfers",
        ["transfer_id", "pharmacy_id"],
        ["id", "pharmacy_id"],
        ondelete="CASCADE",
    )
    op.drop_column("stock_transfer_items", "destination_storage_position_id")
    op.drop_column("stock_transfer_items", "source_storage_position_id")
    op.drop_column("stock_transfer_items", "destination_location_id")
    op.drop_column("stock_transfer_items", "source_location_id")
    op.drop_column("stock_transfer_items", "line_number")

    op.drop_constraint(
        "uq_stock_transfers_transfer_context",
        "stock_transfers",
        type_="unique",
    )
    op.create_check_constraint(
        "ck_stock_transfer_distinct_locations",
        "stock_transfers",
        "source_location_id <> destination_location_id",
    )
    op.drop_column("stock_transfers", "request_hash")
    op.drop_column("stock_transfers", "note")
    op.drop_constraint(
        "uq_inventory_balance_batch_location_position",
        "inventory_balances",
        type_="unique",
    )
    op.create_unique_constraint(
        "uq_inventory_balance_batch_location",
        "inventory_balances",
        ["pharmacy_id", "batch_id", "location_id"],
    )
