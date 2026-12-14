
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

    return {
        "student_id": current_user.id,
        "full_name": current_user.full_name,
        "email": current_user.email,
        "enrollment_no": profile.enrollment_no,
        "branch": profile.branch,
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

    if not all([
        data.branch,
        data.course,
        data.academic_year,
        data.semester
    ]):
        raise HTTPException(
            status_code=400,
            detail="Branch, course, academic year and semester are required"
        )

    branch = db.query(Branch).filter(
        Branch.name == data.branch
    ).first()

    if not branch:
        raise HTTPException(
            status_code=404,
            detail="Selected branch not found"
        )

    course = db.query(Course).filter(
        Course.name == data.course,
        Course.branch_id == branch.id
    ).first()

    if not course:
        raise HTTPException(
            status_code=404,
            detail="Selected course does not belong to this branch"
        )

    if data.academic_year < 1 or data.academic_year > course.duration_years:
        raise HTTPException(
            status_code=400,
            detail="Invalid academic year for selected course"
        )

    if data.semester < 1 or data.semester > course.duration_years * 2:
        raise HTTPException(
            status_code=400,
            detail="Invalid semester for selected course"
        )

    profile = db.query(StudentProfile).filter(
        StudentProfile.user_id == current_user.id
    ).first()

    if not profile:
        profile = StudentProfile(
            user_id=current_user.id
        )
        db.add(profile)

    profile.enrollment_no = data.enrollment_no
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
            "branch": profile.branch,
            "course": profile.course,
            "academic_year": profile.academic_year,
            "semester": profile.semester,
            "enrollment_no": profile.enrollment_no
        }
    }
