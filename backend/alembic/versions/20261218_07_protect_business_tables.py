"""Protect business tables from direct Supabase Data API access.

Revision ID: 20261218_07
"""

from alembic import op

revision = "20261218_07"
down_revision = "20261218_06"
branch_labels = None
depends_on = None

TABLES = (
    "alembic_version",
    "categories",
    "global_product_barcodes",
    "global_product_sources",
    "global_products",
    "inventory_balances",
    "inventory_batches",
    "pharmacies",
    "pharmacy_memberships",
    "pharmacy_products",
    "product_barcodes",
    "product_location_thresholds",
    "profiles",
    "purchase_items",
    "purchases",
    "stock_alerts",
    "stock_locations",
    "stock_movements",
    "stock_transfer_items",
    "stock_transfers",
    "storage_positions",
    "supplier_categories",
    "suppliers",
)


def upgrade() -> None:
    """اقصر الوصول إلى بيانات العمل على الأدوار المصرح بها في الخادم."""
    for table in TABLES:
        op.execute(f'ALTER TABLE public."{table}" ENABLE ROW LEVEL SECURITY')

    tables = ", ".join(f'public."{table}"' for table in TABLES)
    op.execute(f"REVOKE ALL PRIVILEGES ON TABLE {tables} FROM PUBLIC")
    op.execute(
        f"""
        DO $$
        DECLARE api_role text;
        BEGIN
            FOREACH api_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
                IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = api_role) THEN
                    EXECUTE 'REVOKE ALL PRIVILEGES ON TABLE {tables} FROM '
                        || quote_ident(api_role);
                END IF;
            END LOOP;
        END $$;
        """
    )


def downgrade() -> None:
    """Keep protections in place when reverting the revision marker."""
    pass
