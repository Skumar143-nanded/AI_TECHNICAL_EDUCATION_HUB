
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from database import get_db

from models import (
    User,
    LecturerProfile,
    LecturerSubjectAssignment,
    Subject,
    Course,
    Branch,
    Program
)

from security import require_roles


router = APIRouter(
    prefix="/lecturer",
    tags=["Lecturer Dashboard"]
)


# =====================================
# LECTURER PROFILE
# =====================================

@router.get("/profile")
def lecturer_profile(
    current_user: User = Depends(require_roles("lecturer")),
    db: Session = Depends(get_db)
):
    profile = db.query(LecturerProfile).filter(
        LecturerProfile.user_id == current_user.id
    ).first()

    return {
        "lecturer_id": current_user.id,
        "name": current_user.full_name,
        "email": current_user.email,
        "mobile": current_user.mobile,
        "profile": profile
    }


# =====================================
# UPDATE LECTURER PROFILE
# =====================================

@router.put("/profile")
def update_lecturer_profile(
    data: dict,
    current_user: User = Depends(require_roles("lecturer")),
    db: Session = Depends(get_db)
):
    profile = db.query(LecturerProfile).filter(
        LecturerProfile.user_id == current_user.id
    ).first()

    if not profile:
        profile = LecturerProfile(user_id=current_user.id)
        db.add(profile)

    allowed_fields = [
        "employee_id",
        "department",
        "designation",
        "qualification",
        "experience",
        "profile_photo"
    ]

    for field in allowed_fields:
        if field in data:
            setattr(profile, field, data[field])

    db.commit()
    db.refresh(profile)

    return {
        "message": "Lecturer profile updated successfully",
        "profile": {
            "employee_id": profile.employee_id,
            "department": profile.department,
            "designation": profile.designation,
            "qualification": profile.qualification,
            "experience": profile.experience,
            "profile_photo": profile.profile_photo
        }
    }


# =====================================
# LECTURER - VIEW ONLY ASSIGNED SUBJECTS
# =====================================

@router.get("/subjects")
def get_my_assigned_subjects(
    current_user: User = Depends(require_roles("lecturer")),
    db: Session = Depends(get_db)
):
    assignments = (
        db.query(
            LecturerSubjectAssignment,
            Subject,
            Course,
            Branch,
            Program
        )
        .join(
            Subject,
            LecturerSubjectAssignment.subject_id == Subject.id
        )
        .join(
            Course,
            Subject.course_id == Course.id
        )
        .join(
            Branch,
            Course.branch_id == Branch.id
        )
        .join(
             Program,
             Branch.program_id == Program.id
        )
        .filter(
            LecturerSubjectAssignment.lecturer_id == current_user.id
        )
        .order_by(
            Branch.name,
            Course.name,
            Subject.academic_year,
            Subject.semester,
            Subject.name
        )
        .all()
    )

    return [
        {
            "assignment_id": assignment.id,
            "subject_id": subject.id,
            "subject_name": subject.name,
            "subject_code": subject.code,
            "program_id": program.id,
        "program_name": program.name,
            "course_id": course.id,
            "course_name": course.name,
            "branch_id": branch.id,
            "branch_name": branch.name,
            "academic_year": subject.academic_year,
            "semester": subject.semester
        }
        for assignment, subject, course, branch, program in assignments
    ]


# =====================================
# LECTURER DASHBOARD
# =====================================

@router.get("/dashboard")
def lecturer_dashboard(
    current_user: User = Depends(require_roles("lecturer")),
    db: Session = Depends(get_db)
):
    profile = db.query(LecturerProfile).filter(
        LecturerProfile.user_id == current_user.id
    ).first()

    assigned_subject_count = db.query(
        LecturerSubjectAssignment
    ).filter(
        LecturerSubjectAssignment.lecturer_id == current_user.id
    ).count()

    return {
        "lecturer_id": current_user.id,
        "name": current_user.full_name,
        "email": current_user.email,
        "mobile": current_user.mobile,
        "assigned_subject_count": assigned_subject_count,
        "profile": {
            "employee_id": profile.employee_id if profile else None,
            "department": profile.department if profile else None,
            "designation": profile.designation if profile else None,
            "qualification": profile.qualification if profile else None,
            "experience": profile.experience if profile else None,
            "profile_photo": profile.profile_photo if profile else None
        }
    }
