
"""Create multi-college core tables and migrate legacy data.

Revision ID: fef0646bcee0
Revises: c1d6de54bf0f
"""

from alembic import op
import sqlalchemy as sa


revision = "fef0646bcee0"
down_revision = "c1d6de54bf0f"
branch_labels = None
depends_on = None


def upgrade():

    # 1. COLLEGES TABLE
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
            server_default=sa.true()
        ),
        sa.Column(
            "created_at",
            sa.DateTime(),
            nullable=False,
            server_default=sa.text("CURRENT_TIMESTAMP")
        ),
        sa.UniqueConstraint("college_code", name="uq_college_code"),
    )

    # 2. COLLEGE MEMBERSHIPS TABLE
    op.create_table(
        "college_memberships",
        sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column(
            "college_id",
            sa.Integer(),
            sa.ForeignKey("colleges.id"),
            nullable=False
        ),
        sa.Column(
            "user_id",
            sa.Integer(),
            sa.ForeignKey("users.id"),
            nullable=False
        ),
        sa.Column("role", sa.String(30), nullable=False),
        sa.Column(
            "membership_status",
            sa.String(30),
            nullable=False,
            server_default="active"
        ),
        sa.Column(
            "created_at",
            sa.DateTime(),
            nullable=False,
            server_default=sa.text("CURRENT_TIMESTAMP")
        ),
        sa.UniqueConstraint(
            "college_id",
            "user_id",
            name="uq_college_user_membership"
        ),
    )

    # 3. COLLEGE STUDENTS TABLE
    op.create_table(
        "college_students",
        sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column(
            "college_id",
            sa.Integer(),
            sa.ForeignKey("colleges.id"),
            nullable=False
        ),
        sa.Column(
            "membership_id",
            sa.Integer(),
            sa.ForeignKey("college_memberships.id"),
            nullable=False
        ),
        sa.Column(
            "student_profile_id",
            sa.Integer(),
            sa.ForeignKey("student_profiles.id"),
            nullable=False
        ),
        sa.Column("prn", sa.String(60), nullable=True),
        sa.Column(
            "registration_status",
            sa.String(30),
            nullable=False,
            server_default="approved"
        ),
        sa.Column(
            "created_at",
            sa.DateTime(),
            nullable=False,
            server_default=sa.text("CURRENT_TIMESTAMP")
        ),
        sa.UniqueConstraint(
            "membership_id",
            name="uq_college_student_membership"
        ),
        sa.UniqueConstraint(
            "student_profile_id",
            name="uq_college_student_profile"
        ),
        sa.UniqueConstraint(
            "college_id",
            "prn",
            name="uq_college_prn"
        ),
    )

    # 4. STUDENT REGISTRATION REQUESTS TABLE
    op.create_table(
        "student_registration_requests",
        sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column(
            "college_id",
            sa.Integer(),
            sa.ForeignKey("colleges.id"),
            nullable=False
        ),
        sa.Column(
            "user_id",
            sa.Integer(),
            sa.ForeignKey("users.id"),
            nullable=False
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
            server_default="pending"
        ),
        sa.Column(
            "reviewed_by",
            sa.Integer(),
            sa.ForeignKey("users.id"),
            nullable=True
        ),
        sa.Column("reviewed_at", sa.DateTime(), nullable=True),
        sa.Column("review_note", sa.Text(), nullable=True),
        sa.Column(
            "created_at",
            sa.DateTime(),
            nullable=False,
            server_default=sa.text("CURRENT_TIMESTAMP")
        ),
    )

    connection = op.get_bind()

    # 5. CREATE FIRST LEGACY COLLEGE
    connection.execute(
        sa.text("""
            INSERT INTO colleges
                (college_name, college_code, city, state, is_active)
            VALUES
                (:name, :code, :city, :state, 1)
        """),
        {
            "name": "Gramin Technical Management College",
            "code": "GTMC-NND",
            "city": "Nanded",
            "state": "Maharashtra",
        }
    )

    college_id = connection.execute(
        sa.text("""
            SELECT id
            FROM colleges
            WHERE college_code = :code
        """),
        {"code": "GTMC-NND"}
    ).scalar_one()

    # 6. MAP ALL EXISTING USERS TO LEGACY COLLEGE
    connection.execute(
        sa.text("""
            INSERT INTO college_memberships
                (college_id, user_id, role, membership_status)
            SELECT
                :college_id,
                id,
                role,
                CASE
                    WHEN is_active = 1 THEN 'active'
                    ELSE 'inactive'
                END
            FROM users
        """),
        {"college_id": college_id}
    )

    # 7. MAP ONLY ACTUAL STUDENT USERS
    # Admin's placeholder student profile is intentionally excluded.
    connection.execute(
        sa.text("""
            INSERT INTO college_students
                (
                    college_id,
                    membership_id,
                    student_profile_id,
                    prn,
                    registration_status
                )
            SELECT
                :college_id,
                cm.id,
                sp.id,
                NULLIF(TRIM(sp.enrollment_no), ''),
                'approved'
            FROM student_profiles sp
            INNER JOIN users u
                ON u.id = sp.user_id
            INNER JOIN college_memberships cm
                ON cm.user_id = u.id
                AND cm.college_id = :college_id
            WHERE u.role = 'student'
        """),
        {"college_id": college_id}
    )


def downgrade():

    # Removes only the tables created by this migration.
    # Existing legacy tables and their records are not dropped.

    op.drop_table("student_registration_requests")
    op.drop_table("college_students")
    op.drop_table("college_memberships")
    op.drop_table("colleges")
