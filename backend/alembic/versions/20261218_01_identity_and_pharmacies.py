"""Create identity profiles, pharmacies and staff memberships.

Revision ID: 20261218_01
"""

from alembic import op
import sqlalchemy as sa

revision = "20261218_01"
down_revision = None
branch_labels = None
depends_on = None


def upgrade() -> None:
    """Create the initial tenant and identity relationships."""
    op.create_table(
        "profiles",
        sa.Column("id", sa.Uuid(), primary_key=True),
        sa.Column("display_name", sa.String(200), nullable=True),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("now()"),
        ),
        comment="The profile ID is the verified Supabase authentication subject.",
    )
    op.create_table(
        "pharmacies",
        sa.Column(
            "id",
            sa.Uuid(),
            primary_key=True,
            server_default=sa.text("gen_random_uuid()"),
        ),
        sa.Column("name_en", sa.String(200), nullable=False),
        sa.Column("name_ar", sa.String(200), nullable=True),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("now()"),
        ),
        sa.CheckConstraint("length(btrim(name_en)) > 0", name="ck_pharmacy_name_en"),
    )
    op.create_table(
        "pharmacy_memberships",
        sa.Column(
            "pharmacy_id",
            sa.Uuid(),
            sa.ForeignKey("pharmacies.id", ondelete="RESTRICT"),
            primary_key=True,
        ),
        sa.Column(
            "profile_id",
            sa.Uuid(),
            sa.ForeignKey("profiles.id", ondelete="RESTRICT"),
            primary_key=True,
        ),
        sa.Column("role", sa.String(32), nullable=False),
        sa.Column(
            "is_active", sa.Boolean(), nullable=False, server_default=sa.false()
        ),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("now()"),
        ),
        sa.CheckConstraint(
            "role IN ('owner', 'pharmacist', 'cashier', "
            "'warehouse_employee', 'delivery_employee')",
            name="ck_pharmacy_membership_role",
        ),
        comment="Membership activation and role changes require backend authorization.",
    )
    op.create_index(
        "ix_pharmacy_memberships_profile_id", "pharmacy_memberships", ["profile_id"]
    )


def downgrade() -> None:
    """Remove only the objects introduced by this migration."""
    op.drop_index("ix_pharmacy_memberships_profile_id", "pharmacy_memberships")
    op.drop_table("pharmacy_memberships")
    op.drop_table("pharmacies")
    op.drop_table("profiles")
