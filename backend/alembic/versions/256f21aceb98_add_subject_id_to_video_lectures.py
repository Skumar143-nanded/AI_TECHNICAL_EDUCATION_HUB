"""add subject id to video lectures

Revision ID: 256f21aceb98
Revises: 10cd901c1aca
"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = '256f21aceb98'
down_revision: Union[str, Sequence[str], None] = '10cd901c1aca'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    # Add subject_id column
    op.add_column(
        'video_lectures',
        sa.Column('subject_id', sa.Integer(), nullable=True)
    )

    # Add foreign key
    op.create_foreign_key(
        'fk_video_lectures_subject_id',
        'video_lectures',
        'subjects',
        ['subject_id'],
        ['id']
    )

    # Add index
    op.create_index(
        'ix_video_lectures_subject_id',
        'video_lectures',
        ['subject_id'],
        unique=False
    )

    # Map existing Computer Engineering video
    op.execute(
        """
        UPDATE video_lectures
        SET subject_id = 1
        WHERE id = 1
          AND subject_name = 'Programming in C'
          AND subject_id IS NULL
        """
    )


def downgrade() -> None:
    op.drop_index(
        'ix_video_lectures_subject_id',
        table_name='video_lectures'
    )

    op.drop_constraint(
        'fk_video_lectures_subject_id',
        'video_lectures',
        type_='foreignkey'
    )

    op.drop_column('video_lectures', 'subject_id')