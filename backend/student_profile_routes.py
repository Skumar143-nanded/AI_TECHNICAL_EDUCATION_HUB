from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from database import get_db
from models import User, StudentProfile, Branch, Course
from schemas import StudentProfileIn
from security import get_current_user

router = APIRouter(
    prefix="/student-profile",
    tags=["Student Profile"]
)


def resolve_student_hierarchy(data: StudentProfileIn, db: Session):
    # Prefer IDs when supplied.
    if data.branch_id is not None or data.course_id is not None:
        if data.branch_id is None or data.course_id is None:
            raise HTTPException(
                status_code=400,
                detail="Both branch_id and course_id are required"
            )

        branch = db.query(Branch).filter(
            Branch.id == data.branch_id
        ).first()

        course = db.query(Course).filter(
            Course.id == data.course_id
        ).first()

        if not branch:
            raise HTTPException(status_code=404, detail="Branch not found")

        if not course:
            raise HTTPException(status_code=404, detail="Course not found")

        if course.branch_id != branch.id:
            raise HTTPException(
                status_code=400,
                detail="Selected Course does not belong to the selected Branch"
            )

    else:
        # Legacy name-based compatibility.
        if not data.branch or not data.course:
            raise HTTPException(
                status_code=400,
                detail="Select both Branch and Course"
            )

        branches = db.query(Branch).filter(
            Branch.name == data.branch
        ).all()

        if not branches:
            raise HTTPException(status_code=404, detail="Branch not found")

        if len(branches) > 1:
            raise HTTPException(
                status_code=400,
                detail="Branch name is ambiguous. Please use branch_id and course_id."
            )

        branch = branches[0]

        courses = db.query(Course).filter(
            Course.name == data.course,
            Course.branch_id == branch.id
        ).all()

        if not courses:
            raise HTTPException(status_code=404, detail="Course not found")

        if len(courses) > 1:
            raise HTTPException(
                status_code=400,
                detail="Course name is ambiguous. Please use course_id."
            )

        course = courses[0]

    if not branch.is_active:
        raise HTTPException(
            status_code=400,
            detail="Selected Branch is inactive"
        )

    if not course.is_active:
        raise HTTPException(
            status_code=400,
            detail="Selected Course is inactive"
        )

    program = branch.program

    if not program or not program.is_active:
        raise HTTPException(
            status_code=400,
            detail="Selected Program is inactive or unavailable"
        )

    if data.academic_year is None or data.semester is None:
        raise HTTPException(
            status_code=400,
            detail="Academic year and semester are required"
        )

    if data.academic_year > course.duration_years:
        raise HTTPException(
            status_code=400,
            detail=f"Academic year cannot exceed {course.duration_years}"
        )

    max_semester = course.duration_years * 2

    if data.semester > max_semester:
        raise HTTPException(
            status_code=400,
            detail=f"Semester cannot exceed {max_semester}"
        )

    return branch, course, program


# =====================================
# VIEW MY STUDENT PROFILE
# =====================================

@router.get("/")
def get_student_profile(
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    if current_user.role != "student":
        raise HTTPException(
            status_code=403,
            detail="Only students can access this profile"
        )

    profile = db.query(StudentProfile).filter(
        StudentProfile.user_id == current_user.id
    ).first()

    if not profile:
        raise HTTPException(
            status_code=404,
            detail="Student profile not found"
        )

    branch = None
    course = None
    program = None

    if profile.branch_id:
        branch = db.query(Branch).filter(
            Branch.id == profile.branch_id
        ).first()

    if not branch and profile.branch:
        matching_branches = db.query(Branch).filter(
            Branch.name == profile.branch
        ).all()

        if len(matching_branches) == 1:
            branch = matching_branches[0]

    if profile.course_id:
        course = db.query(Course).filter(
            Course.id == profile.course_id
        ).first()

    if not course and branch and profile.course:
        course = db.query(Course).filter(
            Course.name == profile.course,
            Course.branch_id == branch.id
        ).first()

    if branch:
        program = branch.program

    return {
        "student_id": current_user.id,
        "full_name": current_user.full_name,
        "email": current_user.email,
        "enrollment_no": profile.enrollment_no,

        "program_id": program.id if program else None,
        "program": program.name if program else None,

        "branch_id": profile.branch_id or (branch.id if branch else None),
        "branch": profile.branch,

        "course_id": profile.course_id or (course.id if course else None),
        "course": profile.course,

        "academic_year": profile.academic_year,
        "semester": profile.semester
    }


# =====================================
# UPDATE MY STUDENT PROFILE
# =====================================

@router.put("/")
def update_student_profile(
    data: StudentProfileIn,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    if current_user.role != "student":
        raise HTTPException(
            status_code=403,
            detail="Only students can update this profile"
        )

    branch, course, program = resolve_student_hierarchy(data, db)

    profile = db.query(StudentProfile).filter(
        StudentProfile.user_id == current_user.id
    ).first()

    if not profile:
        profile = StudentProfile(
            user_id=current_user.id
        )
        db.add(profile)

    profile.enrollment_no = data.enrollment_no
    profile.branch_id = branch.id
    profile.course_id = course.id

    # Keep legacy text fields for existing modules.
    profile.branch = branch.name
    profile.course = course.name

    profile.academic_year = data.academic_year
    profile.semester = data.semester

    try:
        db.commit()
        db.refresh(profile)

    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=500,
            detail="Student profile update failed"
        )

    return {
        "message": "Student profile updated successfully",
        "profile": {
            "program_id": program.id,
            "program": program.name,
            "branch_id": profile.branch_id,
            "branch": profile.branch,
            "course_id": profile.course_id,
            "course": profile.course,
            "academic_year": profile.academic_year,
            "semester": profile.semester,
            "enrollment_no": profile.enrollment_no
        }
    }
