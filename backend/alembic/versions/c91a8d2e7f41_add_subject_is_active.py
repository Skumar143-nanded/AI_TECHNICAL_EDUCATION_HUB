"""add is_active column to subjects"""

from alembic import op
import sqlalchemy as sa


revision = "c91a8d2e7f41"
down_revision = "b28d6f515bf6"
branch_labels = None
depends_on = None


def upgrade():
    conn = op.get_bind()
    columns = {
        column["name"]
        for column in sa.inspect(conn).get_columns("subjects")
    }

    if "is_active" not in columns:
        op.add_column(
            "subjects",
            sa.Column(
                "is_active",
                sa.Boolean(),
                nullable=False,
                server_default=sa.text("1")
            )
        )


def downgrade():
    # Preserve subject status data; do not automatically drop this column.
    pass
