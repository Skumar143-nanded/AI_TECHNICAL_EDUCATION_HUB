"""add student profile hierarchy links

Revision ID: a25b2e3cfb87
Revises: c91a8d2e7f41
"""
from alembic import op
import sqlalchemy as sa

revision = "a25b2e3cfb87"
down_revision = "c91a8d2e7f41"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column(
        "student_profiles",
        sa.Column("branch_id", sa.Integer(), nullable=True)
    )
    op.add_column(
        "student_profiles",
        sa.Column("course_id", sa.Integer(), nullable=True)
    )

    op.create_index(
        "ix_student_profiles_branch_id",
        "student_profiles",
        ["branch_id"],
        unique=False
    )
    op.create_index(
        "ix_student_profiles_course_id",
        "student_profiles",
        ["course_id"],
        unique=False
    )

    op.create_foreign_key(
        "fk_student_profiles_branch_id_branches",
        "student_profiles",
        "branches",
        ["branch_id"],
        ["id"]
    )
    op.create_foreign_key(
        "fk_student_profiles_course_id_courses",
        "student_profiles",
        "courses",
        ["course_id"],
        ["id"]
    )


def downgrade() -> None:
    op.drop_constraint(
        "fk_student_profiles_course_id_courses",
        "student_profiles",
        type_="foreignkey"
    )
    op.drop_constraint(
        "fk_student_profiles_branch_id_branches",
        "student_profiles",
        type_="foreignkey"
    )

    op.drop_index(
        "ix_student_profiles_course_id",
        table_name="student_profiles"
    )
    op.drop_index(
        "ix_student_profiles_branch_id",
        table_name="student_profiles"
    )

    op.drop_column("student_profiles", "course_id")
    op.drop_column("student_profiles", "branch_id")
