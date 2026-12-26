"""add hod branch assignments

Revision ID: 10cd901c1aca
Revises: e31a6cb539a5
"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = '10cd901c1aca'
down_revision: Union[str, Sequence[str], None] = 'e31a6cb539a5'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        'hod_branch_assignments',
        sa.Column('id', sa.Integer(), nullable=False),
        sa.Column('hod_user_id', sa.Integer(), nullable=False),
        sa.Column('branch_id', sa.Integer(), nullable=False),
        sa.Column('assigned_by', sa.Integer(), nullable=False),
        sa.Column('assigned_at', sa.DateTime(), nullable=False),
        sa.ForeignKeyConstraint(['hod_user_id'], ['users.id']),
        sa.ForeignKeyConstraint(['branch_id'], ['branches.id']),
        sa.ForeignKeyConstraint(['assigned_by'], ['users.id']),
        sa.PrimaryKeyConstraint('id'),
        sa.UniqueConstraint('hod_user_id', name='uq_hod_branch_hod'),
        sa.UniqueConstraint('branch_id', name='uq_hod_branch_branch')
    )

    op.create_index(
        'ix_hod_branch_assignments_id',
        'hod_branch_assignments',
        ['id'],
        unique=False
    )

    op.create_index(
        'ix_hod_branch_assignments_hod_user_id',
        'hod_branch_assignments',
        ['hod_user_id'],
        unique=False
    )

    op.create_index(
        'ix_hod_branch_assignments_branch_id',
        'hod_branch_assignments',
        ['branch_id'],
        unique=False
    )


def downgrade() -> None:
    op.drop_index('ix_hod_branch_assignments_id', table_name='hod_branch_assignments')
    op.drop_index(
        'ix_hod_branch_assignments_branch_id',
        table_name='hod_branch_assignments'
    )
    op.drop_index(
        'ix_hod_branch_assignments_hod_user_id',
        table_name='hod_branch_assignments'
    )
    op.drop_table('hod_branch_assignments')
