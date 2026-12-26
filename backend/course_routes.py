
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy.exc import IntegrityError, SQLAlchemyError
from sqlalchemy import func
from models import StudentProfile

from database import get_db
from models import Course, Branch, Program, Subject, User, StudentProfile
from security import require_roles

router = APIRouter(
    prefix="/courses",
    tags=["Courses"]
)


# --------------------------------------------------
# HELPER: VALIDATE ACTIVE BRANCH AND PROGRAM
# --------------------------------------------------

def validate_branch(db: Session, branch_id: int):
    branch = db.query(Branch).filter(
        Branch.id == branch_id,
        Branch.is_active == True
    ).first()

    if not branch:
        raise HTTPException(
            status_code=404,
            detail="Active branch not found"
        )

    program = db.query(Program).filter(
        Program.id == branch.program_id,
        Program.is_active == True
    ).first()

    if not program:
        raise HTTPException(
            status_code=400,
            detail="The branch belongs to an inactive program"
        )

    return branch


# --------------------------------------------------
# HELPER: CHECK SUBJECT MAPPINGS
# --------------------------------------------------

def course_has_dependencies(db: Session, course_id: int) -> bool:

    has_subjects = db.query(Subject.id).filter(
        Subject.course_id == course_id
    ).first() is not None

    has_students = db.query(StudentProfile.id).filter(
        StudentProfile.course_id == course_id
    ).first() is not None

    return has_subjects or has_students


# --------------------------------------------------
# VIEW ACTIVE COURSES
# --------------------------------------------------

@router.get("/")
def get_courses(
    branch_id: int = None,
    db: Session = Depends(get_db)
):
    query = db.query(Course).filter(
        Course.is_active == True
    )

    if branch_id is not None:
        query = query.filter(
            Course.branch_id == branch_id
        )

    return query.order_by(Course.id).all()


# --------------------------------------------------
# VIEW ALL COURSES - ADMIN ONLY
# --------------------------------------------------

@router.get("/admin/all")
def get_all_courses(
    branch_id: int = None,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    query = db.query(Course)

    if branch_id is not None:
        query = query.filter(
            Course.branch_id == branch_id
        )

    return query.order_by(Course.id).all()


# --------------------------------------------------
# ADD COURSE - ADMIN ONLY
# --------------------------------------------------

@router.post("/")
def add_course(
    data: dict,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    name = (data.get("name") or "").strip()

    if not name:
        raise HTTPException(
            status_code=400,
            detail="Course name is required"
        )

    branch_id = data.get("branch_id")

    if branch_id is None:
        raise HTTPException(
            status_code=400,
            detail="Branch ID is required"
        )

    try:
        branch_id = int(branch_id)
    except (ValueError, TypeError):
        raise HTTPException(
            status_code=400,
            detail="Invalid branch ID"
        )

    validate_branch(db, branch_id)

    duration = data.get("duration_years", 4)

    if not isinstance(duration, int) or isinstance(duration, bool) or duration < 1:
        raise HTTPException(
            status_code=400,
            detail="Duration must be a positive whole number"
        )

    level = (data.get("level") or "BE").strip()

    if not level:
        raise HTTPException(
            status_code=400,
            detail="Course level is required"
        )

    course = Course(
        name=name,
        level=level,
        duration_years=duration,
        branch_id=branch_id,
        is_active=True
    )

    try:
        db.add(course)
        db.commit()
        db.refresh(course)

    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=409,
            detail="Course could not be added because of a data conflict"
        )

    except SQLAlchemyError:
        db.rollback()
        raise HTTPException(
            status_code=500,
            detail="Database error while adding course"
        )

    return {
        "message": "Course added successfully",
        "course": course
    }

# --------------------------------------------------
# UPDATE COURSE - ADMIN ONLY
# --------------------------------------------------

@router.put("/{course_id}")
def update_course(
    course_id: int,
    data: dict,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    course = db.query(Course).filter(
        Course.id == course_id
    ).first()

    if not course:
        raise HTTPException(
            status_code=404,
            detail="Course not found"
        )

    new_branch_id = course.branch_id

    if "branch_id" in data:
        value = data.get("branch_id")

        if value is None:
            raise HTTPException(
                status_code=400,
                detail="Branch ID cannot be empty"
            )

        try:
            new_branch_id = int(value)
        except (ValueError, TypeError):
            raise HTTPException(
                status_code=400,
                detail="Invalid branch ID"
            )

        validate_branch(db, new_branch_id)

        if new_branch_id != course.branch_id:
            if course_has_dependencies(db, course_id):
                raise HTTPException(
                    status_code=400,
                    detail="Cannot change branch because students or subjects are linked to this course. Reassign them first."
                )

    if "name" in data:
        name = (data.get("name") or "").strip()

        if not name:
            raise HTTPException(
                status_code=400,
                detail="Course name is required"
            )

        course.name = name

    if "level" in data:
        level = (data.get("level") or "").strip()

        if not level:
            raise HTTPException(
                status_code=400,
                detail="Course level is required"
            )

        course.level = level

    if "duration_years" in data:
        duration = data["duration_years"]

        if (
            not isinstance(duration, int)
            or isinstance(duration, bool)
            or duration < 1
        ):
            raise HTTPException(
                status_code=400,
                detail="Duration must be a positive whole number"
            )

        course.duration_years = duration

    course.branch_id = new_branch_id

    if "is_active" in data:
        is_active = data["is_active"]

        if not isinstance(is_active, bool):
            raise HTTPException(
                status_code=400,
                detail="is_active must be true or false"
            )

        if not is_active and course_has_dependencies(db, course_id):
            raise HTTPException(
                status_code=400,
                detail="Cannot deactivate this course because students or subjects are linked to it. Reassign them first."
            )

        course.is_active = is_active

    try:
        db.commit()
        db.refresh(course)

    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=409,
            detail="Course update conflict"
        )

    except SQLAlchemyError:
        db.rollback()
        raise HTTPException(
            status_code=500,
            detail="Database error while updating course"
        )

    return {
        "message": "Course updated successfully",
        "course": course
    }

# --------------------------------------------------
# DEACTIVATE COURSE - NO HARD DELETE
# --------------------------------------------------

@router.delete("/{course_id}")
def deactivate_course(
    course_id: int,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    course = db.query(Course).filter(
        Course.id == course_id
    ).first()

    if not course:
        raise HTTPException(
            status_code=404,
            detail="Course not found"
        )

    if course_has_dependencies(db, course_id):
        raise HTTPException(
            status_code=400,
            detail=(
                "Cannot deactivate this course because students or subjects "
                "are linked to it. Reassign them first."
            )
        )

    course.is_active = False

    try:
        db.commit()
        db.refresh(course)

    except SQLAlchemyError:
        db.rollback()
        raise HTTPException(
            status_code=500,
            detail="Database error while deactivating course"
        )

    return {
        "message": "Course deactivated successfully",
        "course_id": course.id,
        "is_active": course.is_active,
        "records_preserved": True
    }
# =====================================
# COURSE DEPENDENCY PREVIEW - ADMIN
# READ ONLY
# =====================================

@router.get("/admin/{course_id}/dependencies")
def get_course_dependencies(
    course_id: int,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    course = db.query(Course).filter(
        Course.id == course_id
    ).first()

    if not course:
        raise HTTPException(status_code=404, detail="Course not found")

    total_subjects = db.query(Subject).filter(
        Subject.course_id == course_id
    ).count()

    active_subjects = db.query(Subject).filter(
        Subject.course_id == course_id,
        Subject.is_active == True
    ).count()

    total_students = db.query(
        func.count(func.distinct(StudentProfile.id))
    ).filter(
        StudentProfile.course_id == course_id
    ).scalar() or 0

    can_deactivate = (
        total_subjects == 0
        and total_students == 0
    )

    return {
        "entity": "course",
        "id": course.id,
        "name": course.name,
        "branch_id": course.branch_id,
        "is_active": course.is_active,
        "dependencies": {
            "subjects": total_subjects,
            "active_subjects": active_subjects,
            "students": total_students
        },
        "can_deactivate": can_deactivate,
        "can_hard_delete": False,
        "message": (
            "Course can be deactivated. Existing records will be preserved."
            if can_deactivate
            else "Reassign students and subjects before deactivating this course."
        )
    }