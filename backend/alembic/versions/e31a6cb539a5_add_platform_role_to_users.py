
"""add platform role to users

Revision ID: e31a6cb539a5
Revises: fef0646bcee0
"""

from alembic import op
import sqlalchemy as sa


revision = "e31a6cb539a5"
down_revision = "fef0646bcee0"
branch_labels = None
depends_on = None


def upgrade() -> None:

    op.add_column(
        "users",
        sa.Column(
            "platform_role",
            sa.String(30),
            nullable=False,
            server_default="user"
        )
    )


def downgrade() -> None:

    op.drop_column("users", "platform_role")
