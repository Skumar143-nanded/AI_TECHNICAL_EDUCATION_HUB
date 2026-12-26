
"""Remove multi-college tables for the single-college platform.

Revision ID: e9f0f07cf67c
Revises: 256f21aceb98
"""

from alembic import op
import sqlalchemy as sa


revision = "e9f0f07cf67c"
down_revision = "256f21aceb98"
branch_labels = None
depends_on = None


def upgrade() -> None:
    """Remove the four multi-college tables."""

    # Drop child tables first to respect foreign-key dependencies.
    op.drop_table("student_registration_requests")
    op.drop_table("college_students")
    op.drop_table("college_memberships")
    op.drop_table("colleges")


def downgrade() -> None:
    """
    Recreate the original four table structures.

    WARNING:
    This recreates empty tables. Deleted records cannot be recovered
    through this downgrade.
    """

    # 1. Colleges
    op.create_table(
        "colleges",
        sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column("college_name", sa.String(200), nullable=False),
        sa.Column("college_code", sa.String(40), nullable=False),
        sa.Column("city", sa.String(120), nullable=True),
        sa.Column("state", sa.String(120), nullable=True),
        sa.Column("university", sa.String(200), nullable=True),
        sa.Column(
            "is_active",
            sa.Boolean(),
            nullable=False,
            server_default=sa.true(),
        ),
        sa.Column(
            "created_at",
            sa.DateTime(),
            nullable=False,
            server_default=sa.text("CURRENT_TIMESTAMP"),
        ),
        sa.UniqueConstraint("college_code", name="uq_college_code"),
    )

    # 2. College memberships
    op.create_table(
        "college_memberships",
        sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column(
            "college_id",
            sa.Integer(),
            sa.ForeignKey("colleges.id"),
            nullable=False,
        ),
        sa.Column(
            "user_id",
            sa.Integer(),
            sa.ForeignKey("users.id"),
            nullable=False,
        ),
        sa.Column("role", sa.String(30), nullable=False),
        sa.Column(
            "membership_status",
            sa.String(30),
            nullable=False,
            server_default="active",
        ),
        sa.Column(
            "created_at",
            sa.DateTime(),
            nullable=False,
            server_default=sa.text("CURRENT_TIMESTAMP"),
        ),
        sa.UniqueConstraint(
            "college_id",
            "user_id",
            name="uq_college_user_membership",
        ),
    )

    # 3. College students
    op.create_table(
        "college_students",
        sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column(
            "college_id",
            sa.Integer(),
            sa.ForeignKey("colleges.id"),
            nullable=False,
        ),
        sa.Column(
            "membership_id",
            sa.Integer(),
            sa.ForeignKey("college_memberships.id"),
            nullable=False,
        ),
        sa.Column(
            "student_profile_id",
            sa.Integer(),
            sa.ForeignKey("student_profiles.id"),
            nullable=False,
        ),
        sa.Column("prn", sa.String(60), nullable=True),
        sa.Column(
            "registration_status",
            sa.String(30),
            nullable=False,
            server_default="approved",
        ),
        sa.Column(
            "created_at",
            sa.DateTime(),
            nullable=False,
            server_default=sa.text("CURRENT_TIMESTAMP"),
        ),
        sa.UniqueConstraint(
            "membership_id",
            name="uq_college_student_membership",
        ),
        sa.UniqueConstraint(
            "student_profile_id",
            name="uq_college_student_profile",
        ),
        sa.UniqueConstraint(
            "college_id",
            "prn",
            name="uq_college_prn",
        ),
    )

    # 4. Student registration requests
    op.create_table(
        "student_registration_requests",
        sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column(
            "college_id",
            sa.Integer(),
            sa.ForeignKey("colleges.id"),
            nullable=False,
        ),
        sa.Column(
            "user_id",
            sa.Integer(),
            sa.ForeignKey("users.id"),
            nullable=False,
        ),
        sa.Column("requested_prn", sa.String(60), nullable=False),
        sa.Column("branch", sa.String(120), nullable=True),
        sa.Column("course", sa.String(120), nullable=True),
        sa.Column("academic_year", sa.Integer(), nullable=True),
        sa.Column("semester", sa.Integer(), nullable=True),
        sa.Column(
            "status",
            sa.String(30),
            nullable=False,
            server_default="pending",
        ),
        sa.Column(
            "reviewed_by",
            sa.Integer(),
            sa.ForeignKey("users.id"),
            nullable=True,
        ),
        sa.Column("reviewed_at", sa.DateTime(), nullable=True),
        sa.Column("review_note", sa.Text(), nullable=True),
        sa.Column(
            "created_at",
            sa.DateTime(),
            nullable=False,
            server_default=sa.text("CURRENT_TIMESTAMP"),
        ),
    )
