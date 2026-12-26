
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy.exc import IntegrityError
from sqlalchemy import func, or_
from models import StudentProfile, HODBranchAssignment, Course

from database import get_db
from models import Program, Branch, User
from security import require_roles


router = APIRouter(
    prefix="/programs",
    tags=["Programs"]
)
def check_active_branches(db: Session, program_id: int):

    branch_ids = db.query(Branch.id).filter(
        Branch.program_id == program_id
    )

    course_ids = db.query(Course.id).join(
        Branch,
        Course.branch_id == Branch.id
    ).filter(
        Branch.program_id == program_id
    )

    active_branches = db.query(Branch).filter(
        Branch.program_id == program_id,
        Branch.is_active == True
    ).count()

    students = db.query(StudentProfile).filter(
        or_(
            StudentProfile.branch_id.in_(branch_ids),
            StudentProfile.course_id.in_(course_ids)
        )
    ).count()

    hod_assignments = db.query(HODBranchAssignment).filter(
        HODBranchAssignment.branch_id.in_(branch_ids)
    ).count()

    if active_branches:
        raise HTTPException(
            status_code=400,
            detail="Deactivate or reassign the program's active branches first."
        )

    if students:
        raise HTTPException(
            status_code=400,
            detail="This program has registered students. Reassign them before deactivating the program."
        )

    if hod_assignments:
        raise HTTPException(
            status_code=400,
            detail="This program has assigned HODs. Reassign them before deactivating the program."
        )


# =====================================
# VIEW ACTIVE PROGRAMS
# =====================================

@router.get("/")
def get_programs(db: Session = Depends(get_db)):
    return db.query(Program).filter(
        Program.is_active == True
    ).order_by(Program.id).all()


# =====================================
# VIEW ALL PROGRAMS - ADMIN ONLY
# =====================================

@router.get("/admin/all")
def get_all_programs(
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    return db.query(Program).order_by(Program.id).all()


# =====================================
# ADD PROGRAM - ADMIN ONLY
# =====================================

@router.post("/")
def add_program(
    data: dict,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    name = (data.get("name") or "").strip()
    code = (data.get("code") or "").strip().upper()

    if not name or not code:
        raise HTTPException(
            status_code=400,
            detail="Program name and code are required"
        )

    existing = db.query(Program).filter(
        (Program.name == name) | (Program.code == code)
    ).first()

    if existing:
        raise HTTPException(
            status_code=409,
            detail="Program name or code already exists"
        )

    program = Program(
        name=name,
        code=code,
        description=data.get("description"),
        is_active=True
    )

    try:
        db.add(program)
        db.commit()
        db.refresh(program)

    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=409,
            detail="Program name or code already exists"
        )

    return {
        "message": "Program added successfully",
        "program": program
    }


# =====================================
# UPDATE PROGRAM - ADMIN ONLY
# =====================================

@router.put("/{program_id}")
def update_program(
    program_id: int,
    data: dict,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    program = db.query(Program).filter(
        Program.id == program_id
    ).first()

    if not program:
        raise HTTPException(
            status_code=404,
            detail="Program not found"
        )

    name = program.name
    code = program.code

    if "name" in data:
        name = (data.get("name") or "").strip()

        if not name:
            raise HTTPException(
                status_code=400,
                detail="Program name is required"
            )

    if "code" in data:
        code = (data.get("code") or "").strip().upper()

        if not code:
            raise HTTPException(
                status_code=400,
                detail="Program code is required"
            )

    duplicate = db.query(Program).filter(
        Program.id != program_id,
        (Program.name == name) | (Program.code == code)
    ).first()

    if duplicate:
        raise HTTPException(
            status_code=409,
            detail="Program name or code already exists"
        )

    if "is_active" in data:
        new_status = bool(data["is_active"])

        if not new_status and program.is_active:
            check_active_branches(db, program_id)

        program.is_active = new_status

    program.name = name
    program.code = code

    if "description" in data:
        program.description = data["description"]

    try:
        db.commit()
        db.refresh(program)

    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=409,
            detail="Program name or code already exists"
        )

    return {
        "message": "Program updated successfully",
        "program": program
    }


# =====================================
# DEACTIVATE PROGRAM - NO HARD DELETE
# =====================================

@router.delete("/{program_id}")
def deactivate_program(
    program_id: int,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    program = db.query(Program).filter(
        Program.id == program_id
    ).first()

    if not program:
        raise HTTPException(
            status_code=404,
            detail="Program not found"
        )

    check_active_branches(db, program_id)

    program.is_active = False

    try:
        db.commit()

    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=409,
            detail="Unable to deactivate program"
        )

    return {
        "message": "Program deactivated successfully"
    }
# =====================================
# PROGRAM DEPENDENCY PREVIEW - ADMIN
# READ ONLY
# =====================================

@router.get("/admin/{program_id}/dependencies")
def get_program_dependencies(
    program_id: int,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    program = db.query(Program).filter(
        Program.id == program_id
    ).first()

    if not program:
        raise HTTPException(status_code=404, detail="Program not found")

    branch_ids = db.query(Branch.id).filter(
        Branch.program_id == program_id
    )

    course_ids = db.query(Course.id).join(
        Branch, Course.branch_id == Branch.id
    ).filter(
        Branch.program_id == program_id
    )

    total_branches = db.query(Branch).filter(
        Branch.program_id == program_id
    ).count()

    active_branches = db.query(Branch).filter(
        Branch.program_id == program_id,
        Branch.is_active == True
    ).count()

    total_courses = db.query(Course).join(
        Branch, Course.branch_id == Branch.id
    ).filter(
        Branch.program_id == program_id
    ).count()

    total_students = db.query(
        func.count(func.distinct(StudentProfile.id))
    ).filter(
        or_(
            StudentProfile.branch_id.in_(branch_ids),
            StudentProfile.course_id.in_(course_ids)
        )
    ).scalar() or 0

    total_hod_assignments = db.query(HODBranchAssignment).filter(
        HODBranchAssignment.branch_id.in_(branch_ids)
    ).count()


    can_deactivate = (
        active_branches == 0
        and total_students == 0
        and total_hod_assignments == 0
    )

    return {
        "entity": "program",
        "id": program.id,
        "name": program.name,
        "is_active": program.is_active,
        "dependencies": {
            "branches": total_branches,
            "active_branches": active_branches,
            "courses": total_courses,
            "students": total_students,
            "hod_assignments": total_hod_assignments
        },
        "can_deactivate": can_deactivate,
        "can_hard_delete": False,
        "message": (
            "Program can be deactivated. Existing academic records will be preserved."
            if can_deactivate
            else (
                "Cannot deactivate: active branches, students, or HOD assignments "
                "must be reassigned or safely handled first."
            )
        )
    }
