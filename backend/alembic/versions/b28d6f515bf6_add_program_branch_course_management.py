"""add_program_branch_course_management

Revision ID: b28d6f515bf6
Revises: e9f0f07cf67c
"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


revision: str = "b28d6f515bf6"
down_revision: Union[str, Sequence[str], None] = "e9f0f07cf67c"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


EXPECTED_BRANCHES = {
    1: "Computer Engineering",
    2: "Mechanical Engineering",
    3: "Civil Engineering",
    4: "Electrical Engineering",
    5: "Information Technology",
}


def get_columns(connection, table_name):
    return {
        column["name"]: column
        for column in sa.inspect(connection).get_columns(table_name)
    }


def get_index_names(connection, table_name):
    result = connection.execute(
        sa.text(f"SHOW INDEX FROM `{table_name}`")
    )
    return {row._mapping["Key_name"] for row in result}


def ensure_index(connection, table_name, index_name, columns, unique=False):
    if index_name not in get_index_names(connection, table_name):
        op.create_index(
            index_name,
            table_name,
            columns,
            unique=unique
        )


def preflight_checks(connection):
    inspector = sa.inspect(connection)

    if not inspector.has_table("branches"):
        raise RuntimeError("branches table does not exist")

    if not inspector.has_table("courses"):
        raise RuntimeError("courses table does not exist")

    branch_columns = get_columns(connection, "branches")
    course_columns = get_columns(connection, "courses")

    required_branch_columns = {"id", "name", "code"}
    required_course_columns = {"id", "branch_id"}

    if not required_branch_columns.issubset(branch_columns):
        raise RuntimeError("Unexpected branches table structure")

    if not required_course_columns.issubset(course_columns):
        raise RuntimeError("Unexpected courses table structure")

    # Verify the existing Engineering branches before any DDL.
    rows = connection.execute(
        sa.text("SELECT id, name FROM branches ORDER BY id")
    ).all()

    actual = {row.id: row.name for row in rows}

    if actual != EXPECTED_BRANCHES:
        raise RuntimeError(
            "Existing branches do not match the expected Engineering "
            f"records. Found: {actual}"
        )

    # Verify the existing Program table if it is already present.
    if inspector.has_table("programs"):
        program_columns = get_columns(connection, "programs")

        required_program_columns = {
            "id",
            "name",
            "code",
            "description",
            "is_active",
            "created_at",
        }

        if not required_program_columns.issubset(program_columns):
            raise RuntimeError(
                "Existing programs table has an unexpected structure"
            )

        # Do not silently overwrite an existing Program.
        existing = connection.execute(
            sa.text("""
                SELECT id, name, code
                FROM programs
                WHERE name = 'Engineering' OR code = 'ENG'
            """)
        ).all()

        for row in existing:
            if row.name != "Engineering" or row.code != "ENG":
                raise RuntimeError(
                    "A conflicting Program name or code already exists"
                )


def upgrade() -> None:

    connection = op.get_bind()

    # Perform all data checks before changing the schema.
    preflight_checks(connection)

    inspector = sa.inspect(connection)

    # 1. Create programs only if it does not already exist.
    if not inspector.has_table("programs"):
        op.create_table(
            "programs",
            sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
            sa.Column("name", sa.String(120), nullable=False),
            sa.Column("code", sa.String(30), nullable=False),
            sa.Column("description", sa.String(500), nullable=True),
            sa.Column(
                "is_active",
                sa.Boolean(),
                nullable=False,
                server_default=sa.text("1")
            ),
            sa.Column(
                "created_at",
                sa.DateTime(),
                nullable=True,
                server_default=sa.func.current_timestamp()
            ),
        )

    # 2. Normalize Program unique indexes.
    program_indexes = get_index_names(connection, "programs")

    for old_index in ("name", "code"):
        if old_index in program_indexes:
            op.drop_index(old_index, table_name="programs")

    ensure_index(
        connection, "programs",
        "uq_programs_name", ["name"], unique=True
    )

    ensure_index(
        connection, "programs",
        "uq_programs_code", ["code"], unique=True
    )

    # 3. Add Branch columns only when missing.
    branch_columns = get_columns(connection, "branches")

    if "program_id" not in branch_columns:
        op.add_column(
            "branches",
            sa.Column("program_id", sa.Integer(), nullable=True)
        )

    branch_columns = get_columns(connection, "branches")

    if "is_active" not in branch_columns:
        op.add_column(
            "branches",
            sa.Column(
                "is_active",
                sa.Boolean(),
                nullable=False,
                server_default=sa.text("1")
            )
        )

    # 4. Add Course active status only when missing.
    course_columns = get_columns(connection, "courses")

    if "is_active" not in course_columns:
        op.add_column(
            "courses",
            sa.Column(
                "is_active",
                sa.Boolean(),
                nullable=False,
                server_default=sa.text("1")
            )
        )

    # 5. Find or create Engineering Program.
    program = connection.execute(
        sa.text("""
            SELECT id
            FROM programs
            WHERE code = 'ENG'
        """)
    ).first()

    if program:
        program_id = program.id
    else:
        result = connection.execute(
            sa.text("""
                INSERT INTO programs
                (name, code, description, is_active)
                VALUES
                ('Engineering', 'ENG',
                 'Engineering Programs', 1)
            """)
        )

        program_id = result.lastrowid

    if not program_id:
        raise RuntimeError("Engineering Program creation failed")

    # 6. Map existing Engineering branches.
    for branch_id, branch_name in EXPECTED_BRANCHES.items():

        connection.execute(
            sa.text("""
                UPDATE branches
                SET program_id = :program_id
                WHERE id = :branch_id
                AND name = :branch_name
            """),
            {
                "program_id": program_id,
                "branch_id": branch_id,
                "branch_name": branch_name,
            }
        )

    # 7. Verify every branch is mapped.
    unmapped = connection.execute(
        sa.text("""
            SELECT COUNT(*)
            FROM branches
            WHERE program_id IS NULL
        """)
    ).scalar()

    if unmapped:
        raise RuntimeError(
            f"{unmapped} branches are not mapped to a Program"
        )

    # 8. Ensure Branch Program foreign key.
    foreign_keys = sa.inspect(connection).get_foreign_keys("branches")

    matching_fk = any(
        fk.get("constrained_columns") == ["program_id"]
        and fk.get("referred_table") == "programs"
        for fk in foreign_keys
    )

    if not matching_fk:
        op.create_foreign_key(
            "fk_branches_program_id_programs",
            "branches",
            "programs",
            ["program_id"],
            ["id"]
        )

    # 9. Ensure Program ID index.
    ensure_index(
        connection,
        "branches",
        "ix_branches_program_id",
        ["program_id"]
    )

    # 10. Make Program ID mandatory.
    branch_columns = get_columns(connection, "branches")

    if branch_columns["program_id"]["nullable"]:
        op.alter_column(
            "branches",
            "program_id",
            existing_type=sa.Integer(),
            existing_nullable=True,
            nullable=False
        )

    # 11. Remove old global unique indexes.
    branch_indexes = get_index_names(connection, "branches")

    for old_index in ("name", "code"):
        if old_index in branch_indexes:
            op.drop_index(old_index, table_name="branches")

    # 12. Create Program-wise unique indexes.
    ensure_index(
        connection,
        "branches",
        "uq_branches_program_name",
        ["program_id", "name"],
        unique=True
    )

    ensure_index(
        connection,
        "branches",
        "uq_branches_program_code",
        ["program_id", "code"],
        unique=True
    )


def downgrade() -> None:

    connection = op.get_bind()

    # Never remove the pre-existing programs table or its data.

    branch_columns = get_columns(connection, "branches")
    course_columns = get_columns(connection, "courses")

    # Check whether old global uniqueness can be restored.
    duplicate_name = connection.execute(
        sa.text("""
            SELECT name
            FROM branches
            GROUP BY name
            HAVING COUNT(*) > 1
            LIMIT 1
        """)
    ).first()

    duplicate_code = connection.execute(
        sa.text("""
            SELECT code
            FROM branches
            WHERE code IS NOT NULL
            GROUP BY code
            HAVING COUNT(*) > 1
            LIMIT 1
        """)
    ).first()

    if duplicate_name or duplicate_code:
        raise RuntimeError(
            "Downgrade blocked: duplicate branch names or codes exist"
        )

    branch_indexes = get_index_names(connection, "branches")

    for index_name in (
        "uq_branches_program_name",
        "uq_branches_program_code",
    ):
        if index_name in branch_indexes:
            op.drop_index(index_name, table_name="branches")

    # Restore old global unique indexes.
    ensure_index(
        connection, "branches",
        "name", ["name"], unique=True
    )

    ensure_index(
        connection, "branches",
        "code", ["code"], unique=True
    )

    # Remove Branch foreign key.
    foreign_keys = sa.inspect(connection).get_foreign_keys("branches")

    for fk in foreign_keys:
        if (
            fk.get("constrained_columns") == ["program_id"]
            and fk.get("referred_table") == "programs"
        ):
            op.drop_constraint(
                fk["name"],
                "branches",
                type_="foreignkey"
            )
            break

    # Remove Branch Program index.
    if "ix_branches_program_id" in get_index_names(
        connection, "branches"
    ):
        op.drop_index(
            "ix_branches_program_id",
            table_name="branches"
        )

    # Remove columns introduced by this migration.
    branch_columns = get_columns(connection, "branches")
    course_columns = get_columns(connection, "courses")

    if "program_id" in branch_columns:
        op.drop_column("branches", "program_id")

    if "is_active" in branch_columns:
        op.drop_column("branches", "is_active")

    if "is_active" in course_columns:
        op.drop_column("courses", "is_active")

    # Programs table is intentionally preserved.