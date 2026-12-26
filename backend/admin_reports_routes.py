
from datetime import datetime

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import func

from database import get_db
from security import get_current_user

from models import (
    User,
    StudentProfile,
    Branch,
    Course,
    Program,
    Subject,
    StudentModuleProgress,
    ExamResult,
    LearningResource,
    Practical,
    CodingExercise,
    MCQQuestion,
    VideoLecture,
    Project,
    VivaQuestion,
)


router = APIRouter(
    prefix="/admin/reports",
    tags=["Admin Reports"]
)


# =====================================================
# ADMIN ACCESS
# =====================================================

def verify_admin(current_user):

    if not current_user or current_user.role != "admin":
        raise HTTPException(
            status_code=403,
            detail="Only Admin can access these reports."
        )

    return current_user


# =====================================================
# STUDENT PROFILE HELPER
# =====================================================

def get_student_profile_query(db):

    return (
        db.query(User, StudentProfile)
        .join(
            StudentProfile,
            StudentProfile.user_id == User.id
        )
        .filter(User.role == "student")
    )


# =====================================================
# 1. OVERALL REPORT
# =====================================================

@router.get("/overview")
def admin_report_overview(
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):

    verify_admin(current_user)

    total_students = (
        db.query(User)
        .filter(User.role == "student")
        .count()
    )

    total_lecturers = (
        db.query(User)
        .filter(User.role == "lecturer")
        .count()
    )

    total_hods = (
        db.query(User)
        .filter(User.role == "hod")
        .count()
    )

    total_branches = db.query(Branch).count()
    total_courses = db.query(Course).count()

    return {
        "total_students": total_students,
        "total_lecturers": total_lecturers,
        "total_hods": total_hods,
        "total_branches": total_branches,
        "total_courses": total_courses,
    }


# =====================================================
# 2. STUDENT REGISTRATION REPORT
# =====================================================

@router.get("/students")
def admin_student_report(
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):

    verify_admin(current_user)

    student_rows = (
        db.query(User, StudentProfile, Branch, Course, Program)
        .join(
            StudentProfile,
            StudentProfile.user_id == User.id
        )
        .outerjoin(
            Course,
            Course.id == StudentProfile.course_id
        )
        .outerjoin(
            Branch,
            Branch.id == func.coalesce(
                StudentProfile.branch_id,
                Course.branch_id
            )
        )
        .outerjoin(
            Program,
            Program.id == Branch.program_id
        )
        .filter(User.role == "student")
        .all()
    )

    student_list = []

    for user, profile, branch_record, course_record, program_record in student_rows:

        student_list.append({
            "student_id": user.id,
            "name": user.full_name,
            "email": user.email,
            "mobile": user.mobile,
            "program_id": program_record.id if program_record else None,
            "program": program_record.name if program_record else None,
            "branch_id": branch_record.id if branch_record else profile.branch_id,
            "branch": branch_record.name if branch_record else profile.branch,
            "course_id": course_record.id if course_record else profile.course_id,
            "course": course_record.name if course_record else profile.course,
            "course_duration_years": course_record.duration_years if course_record else None,
            "academic_year": profile.academic_year,
            "semester": profile.semester,
            "registered_at": (
                user.created_at.isoformat()
                if user.created_at else None
            ),
            "is_active": user.is_active,
        })
    branch_counts = (
        db.query(
            StudentProfile.branch,
            func.count(StudentProfile.id)
        )
        .join(User, User.id == StudentProfile.user_id)
        .filter(User.role == "student")
        .group_by(StudentProfile.branch)
        .all()
    )

    course_counts = (
        db.query(
            StudentProfile.course,
            func.count(StudentProfile.id)
        )
        .join(User, User.id == StudentProfile.user_id)
        .filter(User.role == "student")
        .group_by(StudentProfile.course)
        .all()
    )

    return {
        "total_students": len(student_list),
        "students": student_list,
        "branch_wise": [
            {
                "branch": branch or "Not Assigned",
                "total_students": count
            }
            for branch, count in branch_counts
        ],
        "course_wise": [
            {
                "course": course or "Not Assigned",
                "total_students": count
            }
            for course, count in course_counts
        ],
    }


# =====================================================
# 3. STUDENT PROGRESS REPORT
# =====================================================

@router.get("/student-progress")
def admin_student_progress_report(
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):

    verify_admin(current_user)

    students = (
        db.query(User, StudentProfile, Branch, Course, Program)
        .join(StudentProfile, StudentProfile.user_id == User.id)
        .outerjoin(Course, Course.id == StudentProfile.course_id)
        .outerjoin(
            Branch,
            Branch.id == func.coalesce(
                StudentProfile.branch_id,
                Course.branch_id
            )
        )
        .outerjoin(Program, Program.id == Branch.program_id)
        .filter(User.role == "student")
        .all()
    )

    module_names = [
        "theory_notes",
        "practicals",
        "coding_lab",
        "video_lectures",
    ]

    report = []

    for user, profile, branch_obj, course_obj, program_obj in students:

        progress_data = {}

        completed_total = 0

        for module in module_names:

            completed = (
                db.query(StudentModuleProgress)
                .filter(
                    StudentModuleProgress.student_id == user.id,
                    StudentModuleProgress.module_name == module,
                    StudentModuleProgress.status == "completed"
                )
                .count()
            )

            completed_total += completed

            progress_data[module] = {
                "completed": completed
            }

        exam_results = (
            db.query(ExamResult)
            .filter(ExamResult.student_id == user.id)
            .all()
        )

        total_attempts = len(exam_results)

        average_marks = (
            round(
                sum(
                    result.obtained_marks or 0
                    for result in exam_results
                ) / total_attempts,
                2
            )
            if total_attempts else 0
        )

        progress_data["mcq"] = {
            "attempts": total_attempts,
            "average_obtained_marks": average_marks,
        }

        report.append({
            "student_id": user.id,
            "student_name": user.full_name,
            "program_id": program_obj.id if program_obj else None,
            "program": program_obj.name if program_obj else None,
            "branch_id": branch_obj.id if branch_obj else profile.branch_id,
            "branch": branch_obj.name if branch_obj else profile.branch,
            "course_id": course_obj.id if course_obj else profile.course_id,
            "course": course_obj.name if course_obj else profile.course,
            "course_duration_years": course_obj.duration_years if course_obj else None,
            "academic_year": profile.academic_year,
            "semester": profile.semester,
            "progress": progress_data,
            "total_completed_items": completed_total,
        })

    return {
        "total_students": len(report),
        "students": report,
        "note": (
            "MCQ is reported using exam attempts and average marks. "
            "Completion percentages require module-wise total content "
            "mapping and are not calculated from completed records alone."
        ),
    }


# =====================================================
# 4. LECTURER-WISE CONTENT REPORT
# =====================================================

@router.get("/lecturer-uploads")
def admin_lecturer_upload_report(
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):

    verify_admin(current_user)

    uploads = []

    def add_upload(
        content_type,
        content_id,
        title,
        lecturer_id,
        subject_id=None,
        subject_name=None,
        uploaded_at=None
    ):

        lecturer = (
            db.query(User)
            .filter(User.id == lecturer_id)
            .first()
        )

        if not lecturer:
            return

        subject = None
        course = None
        branch = None

        if subject_id:

            subject = (
                db.query(Subject)
                .filter(Subject.id == subject_id)
                .first()
            )

        if subject:

            course = (
                db.query(Course)
                .filter(Course.id == subject.course_id)
                .first()
            )

            if course and course.branch_id:
                branch = (
                    db.query(Branch)
                    .filter(Branch.id == course.branch_id)
                    .first()
                )

        uploads.append({
            "content_id": content_id,
            "content_type": content_type,
            "title": title,
            "lecturer_id": lecturer.id,
            "lecturer_name": lecturer.full_name,
            "subject": (
                subject.name if subject else subject_name
            ),
            "subject_id": subject_id,
            "course": course.name if course else None,
            "branch": branch.name if branch else None,
            "academic_year": (
                subject.academic_year if subject else None
            ),
            "semester": (
                subject.semester if subject else None
            ),
            "uploaded_at": (
                uploaded_at.isoformat()
                if uploaded_at else None
            ),
        })

    # Theory Notes
    for item in db.query(LearningResource).all():

        if item.uploaded_by:
            add_upload(
                "Theory Notes",
                item.id,
                item.title,
                item.uploaded_by,
                item.subject_id,
                item.subject_name,
                getattr(item, "created_at", None)
            )

    # Practicals
    for item in db.query(Practical).all():

        add_upload(
            "Practical",
            item.id,
            item.title,
            item.created_by,
            item.subject_id,
            item.subject_name,
            getattr(item, "created_at", None)
        )

    # Coding Exercises
    for item in db.query(CodingExercise).all():

        add_upload(
            "Coding Lab",
            item.id,
            item.title,
            item.created_by,
            item.subject_id,
            item.subject_name,
            getattr(item, "created_at", None)
        )

    # MCQ Questions
    for item in db.query(MCQQuestion).all():

        add_upload(
            "MCQ",
            item.id,
            item.question[:100],
            item.created_by,
            item.subject_id,
            item.subject_name,
            getattr(item, "created_at", None)
        )

    # Video Lectures
    for item in db.query(VideoLecture).all():

        add_upload(
            "Video Lecture",
            item.id,
            item.title,
            item.uploaded_by,
            item.subject_id,
            item.subject_name,
            getattr(item, "created_at", None)
        )

    # Projects
    for item in db.query(Project).all():

        if item.created_by:
            add_upload(
                "Project",
                item.id,
                item.title,
                item.created_by,
                None,
                item.subject_name,
                getattr(item, "created_at", None)
            )

    # Viva Questions
    for item in db.query(VivaQuestion).all():

        add_upload(
            "Viva",
            item.id,
            item.question[:100],
            item.created_by,
            None,
            item.subject_name,
            getattr(item, "created_at", None)
        )

    return {
        "total_uploads": len(uploads),
        "uploads": uploads,
        "note": (
            "Upload dates are returned only where the database "
            "model has a created_at field."
        ),
    }
