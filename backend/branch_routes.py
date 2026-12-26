from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy.exc import IntegrityError
from sqlalchemy import func, or_
from models import StudentProfile

from database import get_db
from models import (
    Branch,
    Program,
    Course,
    User,
    HODBranchAssignment,
    StudentProfile
)
from security import require_roles


router = APIRouter(
    prefix="/branches",
    tags=["Branches"]
)


def get_program(db: Session, program_id: int):
    program = db.query(Program).filter(
        Program.id == program_id
    ).first()

    if not program:
        raise HTTPException(
            status_code=404,
            detail="Program not found"
        )

    return program


def validate_active_program(db: Session, program_id: int):
    program = get_program(db, program_id)

    if not program.is_active:
        raise HTTPException(
            status_code=400,
            detail="Selected program is inactive"
        )

    return program


def validate_branch_duplicates(
    db: Session,
    program_id: int,
    name: str,
    code: str | None = None,
    exclude_branch_id: int | None = None
):
    query = db.query(Branch).filter(
        Branch.program_id == program_id
    )

    if exclude_branch_id is not None:
        query = query.filter(Branch.id != exclude_branch_id)

    if query.filter(Branch.name == name).first():
        raise HTTPException(
            status_code=400,
            detail="This branch name already exists in this program"
        )

    if code and query.filter(Branch.code == code).first():
        raise HTTPException(
            status_code=400,
            detail="This branch code already exists in this program"
        )


def validate_branch_has_no_dependencies(db, branch_id):
    course_ids = db.query(Course.id).filter(
        Course.branch_id == branch_id
    )

    courses = db.query(Course).filter(
        Course.branch_id == branch_id
    ).count()

    students = db.query(StudentProfile).filter(
        or_(
            StudentProfile.branch_id == branch_id,
            StudentProfile.course_id.in_(course_ids)
        )
    ).count()

    hod_assignment = db.query(HODBranchAssignment).filter(
        HODBranchAssignment.branch_id == branch_id
    ).first()

    if courses:
        raise HTTPException(
            status_code=400,
            detail="This branch has courses. Reassign or safely handle course dependencies before changing its program."
        )

    if students:
        raise HTTPException(
            status_code=400,
            detail="This branch has registered students. Reassign students before changing its program."
        )

    if hod_assignment:
        raise HTTPException(
            status_code=400,
            detail="This branch has an assigned HOD. Reassign the HOD before changing its program."
        )

def validate_branch_can_be_deactivated(db, branch_id):

    course_ids = db.query(Course.id).filter(
        Course.branch_id == branch_id
    )

    active_courses = db.query(Course).filter(
        Course.branch_id == branch_id,
        Course.is_active == True
    ).count()

    students = db.query(StudentProfile).filter(
        or_(
            StudentProfile.branch_id == branch_id,
            StudentProfile.course_id.in_(course_ids)
        )
    ).count()

    hod_assignment = db.query(HODBranchAssignment).filter(
        HODBranchAssignment.branch_id == branch_id
    ).first()

    if active_courses:
        raise HTTPException(
            status_code=400,
            detail="Deactivate or reassign this branch's active courses first."
        )

    if students:
        raise HTTPException(
            status_code=400,
            detail="This branch has registered students. Reassign students before deactivating the branch."
        )

    if hod_assignment:
        raise HTTPException(
            status_code=400,
            detail="Reassign the HOD before deactivating this branch."
        )

# =====================================
# VIEW ACTIVE BRANCHES
# =====================================

@router.get("/")
def get_branches(
    program_id: int | None = None,
    db: Session = Depends(get_db)
):
    query = db.query(Branch).join(
        Program,
        Branch.program_id == Program.id
    ).filter(
        Branch.is_active == True,
        Program.is_active == True
    )

    if program_id is not None:
        query = query.filter(
            Branch.program_id == program_id
        )

    return query.order_by(Branch.id).all()

# =====================================
# VIEW ALL BRANCHES - ADMIN ONLY
# =====================================

@router.get("/admin/all")
def get_all_branches(
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    return db.query(Branch).order_by(
        Branch.id
    ).all()


# =====================================
# ADD BRANCH - ADMIN ONLY
# =====================================

@router.post("/")
def add_branch(
    data: dict,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    name = (data.get("name") or "").strip()
    code = (data.get("code") or "").strip() or None
    description = data.get("description")
    program_id = data.get("program_id")

    if not name:
        raise HTTPException(
            status_code=400,
            detail="Branch name is required"
        )

    if program_id is None:
        raise HTTPException(
            status_code=400,
            detail="Program selection is required"
        )

    try:
        program_id = int(program_id)
    except (TypeError, ValueError):
        raise HTTPException(
            status_code=400,
            detail="Invalid program ID"
        )

    validate_active_program(db, program_id)

    validate_branch_duplicates(
        db=db,
        program_id=program_id,
        name=name,
        code=code
    )

    branch = Branch(
        name=name,
        code=code,
        description=description,
        program_id=program_id,
        is_active=True
    )

    try:
        db.add(branch)
        db.commit()
        db.refresh(branch)

    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=409,
            detail="Branch name or code already exists in this program"
        )

    return {
        "message": "Branch added successfully",
        "branch": branch
    }


# =====================================
# UPDATE BRANCH - ADMIN ONLY
# =====================================

@router.put("/{branch_id}")
def update_branch(
    branch_id: int,
    data: dict,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    branch = db.query(Branch).filter(
        Branch.id == branch_id
    ).first()

    if not branch:
        raise HTTPException(
            status_code=404,
            detail="Branch not found"
        )

    name = branch.name
    code = branch.code
    program_id = branch.program_id
    was_active = branch.is_active

    if "name" in data:
        name = (data.get("name") or "").strip()

        if not name:
            raise HTTPException(
                status_code=400,
                detail="Branch name is required"
            )

    if "code" in data:
        code = (data.get("code") or "").strip() or None

    if "program_id" in data:
        try:
            program_id = int(data["program_id"])
        except (TypeError, ValueError):
            raise HTTPException(
                status_code=400,
                detail="Invalid program ID"
            )

    program_changed = program_id != branch.program_id

    if program_changed:
        validate_active_program(db, program_id)
        validate_branch_has_no_dependencies(db, branch_id)
    else:
        get_program(db, program_id)

    new_is_active = branch.is_active

    if "is_active" in data:
        requested_status = data["is_active"]

        if not isinstance(requested_status, bool):
            raise HTTPException(
                status_code=400,
                detail="is_active must be true or false"
            )

        new_is_active = requested_status

    if new_is_active and not was_active:
        validate_active_program(db, program_id)

    if was_active and not new_is_active:
        validate_branch_can_be_deactivated(db, branch_id)

    validate_branch_duplicates(
        db=db,
        program_id=program_id,
        name=name,
        code=code,
        exclude_branch_id=branch_id
    )

    branch.name = name
    branch.code = code
    branch.program_id = program_id
    branch.is_active = new_is_active

    if "description" in data:
        branch.description = data["description"]

    try:
        db.commit()
        db.refresh(branch)

    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=409,
            detail="Branch name or code already exists in this program"
        )

    return {
        "message": "Branch updated successfully",
        "branch": branch
    }


# =====================================
# DEACTIVATE BRANCH - NO HARD DELETE
# =====================================

@router.delete("/{branch_id}")
def deactivate_branch(
    branch_id: int,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    branch = db.query(Branch).filter(
        Branch.id == branch_id
    ).first()

    if not branch:
        raise HTTPException(
            status_code=404,
            detail="Branch not found"
        )

    if not branch.is_active:
        return {
            "message": "Branch is already inactive"
        }

    validate_branch_can_be_deactivated(db, branch_id)

    branch.is_active = False
    db.commit()

    return {
        "message": "Branch deactivated successfully"
    }
# =====================================
# BRANCH DEPENDENCY PREVIEW - ADMIN
# READ ONLY
# =====================================

@router.get("/admin/{branch_id}/dependencies")
def get_branch_dependencies(
    branch_id: int,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    branch = db.query(Branch).filter(
        Branch.id == branch_id
    ).first()

    if not branch:
        raise HTTPException(status_code=404, detail="Branch not found")

    course_ids = db.query(Course.id).filter(
        Course.branch_id == branch_id
    )

    total_courses = db.query(Course).filter(
        Course.branch_id == branch_id
    ).count()

    active_courses = db.query(Course).filter(
        Course.branch_id == branch_id,
        Course.is_active == True
    ).count()

    total_students = db.query(
        func.count(func.distinct(StudentProfile.id))
    ).filter(
        or_(
            StudentProfile.branch_id == branch_id,
            StudentProfile.course_id.in_(course_ids)
        )
    ).scalar() or 0

    total_hod_assignments = db.query(HODBranchAssignment).filter(
        HODBranchAssignment.branch_id == branch_id
    ).count()

    can_deactivate = (
        active_courses == 0
        and total_students == 0
        and total_hod_assignments == 0
    )

    return {
        "entity": "branch",
        "id": branch.id,
        "name": branch.name,
        "program_id": branch.program_id,
        "is_active": branch.is_active,
        "dependencies": {
            "courses": total_courses,
            "active_courses": active_courses,
            "students": total_students,
            "hod_assignments": total_hod_assignments
        },
        "can_deactivate": can_deactivate,
        "can_hard_delete": False,
        "message": (
            "Branch can be deactivated. Existing records will be preserved."
            if can_deactivate
            else "Reassign students and HOD, and deactivate active courses before deactivating this branch."
        )
    }