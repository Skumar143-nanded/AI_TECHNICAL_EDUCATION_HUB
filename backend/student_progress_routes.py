
from datetime import datetime

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import func, or_

from database import get_db
from models import (
    User,
    StudentProfile,
    StudentModuleProgress,
    StudentReadingSession,
    LearningResource,
    Practical,
    CodingExercise,
    ExamResult,
    MCQQuestion,
    Project,
    VideoLecture,
    QuestionPaper,
    VivaQuestion,
    Subject,
    Course,
    Branch
)
from security import get_current_user


router = APIRouter(
    prefix="/student-progress",
    tags=["Student Progress"]
)

REQUIRED_READING_SECONDS = 120
MAX_HEARTBEAT_GAP = 30


MODULES = {
    "theory_notes": LearningResource,
    "practicals": Practical,
    "coding_lab": CodingExercise,
    "projects": Project,
    "video_lectures": VideoLecture,
    "previous_papers": QuestionPaper,
    "viva": VivaQuestion
}


def get_student_profile(db, current_user):
    if current_user.role != "student":
        raise HTTPException(
            status_code=403,
            detail="Only students can access this feature"
        )

    profile = db.query(StudentProfile).filter(
        StudentProfile.user_id == current_user.id
    ).first()

    if not profile:
        raise HTTPException(
            status_code=404,
            detail="Student profile not found"
        )

    return profile


def get_student_subjects(db, profile):
    if not profile.course or not profile.semester or not profile.academic_year:
        raise HTTPException(
            status_code=400,
            detail="Student course, academic year or semester is missing"
        )

    query = db.query(Subject).join(
        Course,
        Subject.course_id == Course.id
    ).filter(
        Course.name == profile.course,
        Subject.academic_year == profile.academic_year,
        Subject.semester == profile.semester
    )

    if profile.branch:
        query = query.join(
            Branch,
            Course.branch_id == Branch.id
        ).filter(
            Branch.name == profile.branch
        )

    subjects = query.all()

    subject_ids = [s.id for s in subjects]
    subject_names = list(set(s.name for s in subjects))

    return subject_ids, subject_names


def get_module_query(db, module_name, subject_ids, subject_names, semester):
    model = MODULES[module_name]

    if module_name == "theory_notes":
        return db.query(model).filter(
            or_(
                model.subject_id.in_(subject_ids) if subject_ids else False,
                (
                    model.subject_id.is_(None)
                    & model.subject_name.in_(subject_names)
                ) if subject_names else False
            )
        )

    if module_name == "previous_papers":
        return db.query(model).filter(
            model.semester == semester,
            model.subject_name.in_(subject_names)
        )

    if hasattr(model, "subject_name"):
        if not subject_names:
            return db.query(model).filter(model.id == -1)

        return db.query(model).filter(
            model.subject_name.in_(subject_names)
        )

    return db.query(model).filter(model.id == -1)


def get_valid_content(
    db,
    current_user,
    module_name,
    content_id
):
    if module_name not in MODULES:
        raise HTTPException(
            status_code=400,
            detail="Invalid module name"
        )

    profile = get_student_profile(db, current_user)

    subject_ids, subject_names = get_student_subjects(db, profile)

    query = get_module_query(
        db,
        module_name,
        subject_ids,
        subject_names,
        profile.semester
    )

    content = query.filter(
        MODULES[module_name].id == content_id
    ).first()

    if not content:
        raise HTTPException(
            status_code=404,
            detail="Content not found in your course and semester"
        )

    return content


def get_completed_progress(db, student_id, module_name, content_id):
    return db.query(StudentModuleProgress).filter(
        StudentModuleProgress.student_id == student_id,
        StudentModuleProgress.module_name == module_name,
        StudentModuleProgress.content_id == content_id,
        StudentModuleProgress.status == "completed"
    ).first()


def save_completed_progress(db, student_id, module_name, content_id):
    existing = db.query(StudentModuleProgress).filter(
        StudentModuleProgress.student_id == student_id,
        StudentModuleProgress.module_name == module_name,
        StudentModuleProgress.content_id == content_id
    ).first()

    if existing:
        existing.status = "completed"
        existing.completed_at = datetime.utcnow()
    else:
        db.add(
            StudentModuleProgress(
                student_id=student_id,
                module_name=module_name,
                content_id=content_id,
                status="completed"
            )
        )


def get_reading_session(db, student_id, module_name, content_id):
    return db.query(StudentReadingSession).filter(
        StudentReadingSession.student_id == student_id,
        StudentReadingSession.module_name == module_name,
        StudentReadingSession.content_id == content_id
    ).first()


# =========================================
# STUDENT PROGRESS SUMMARY
# =========================================

@router.get("/")
def get_student_progress(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    profile = get_student_profile(db, current_user)

    subject_ids, subject_names = get_student_subjects(db, profile)

    result = {}

    for module_name, model in MODULES.items():

        query = get_module_query(
            db,
            module_name,
            subject_ids,
            subject_names,
            profile.semester
        )

        content_ids = [
            item[0]
            for item in query.with_entities(model.id).all()
        ]

        total = len(content_ids)

        if content_ids:
            completed = db.query(
                func.count(func.distinct(StudentModuleProgress.content_id))
            ).filter(
                StudentModuleProgress.student_id == current_user.id,
                StudentModuleProgress.module_name == module_name,
                StudentModuleProgress.status == "completed",
                StudentModuleProgress.content_id.in_(content_ids)
            ).scalar() or 0
        else:
            completed = 0

        pending = max(total - completed, 0)

        percentage = (
            round((completed / total) * 100, 2)
            if total else 0
        )

        result[module_name] = {
            "total": total,
            "completed": completed,
            "pending": pending,
            "percentage": percentage
        }

    exam_query = db.query(ExamResult).filter(
        ExamResult.student_id == current_user.id,
        ExamResult.subject_name.in_(subject_names)
    )

    exam_attempts = exam_query.count()

    average_marks = db.query(
        func.avg(ExamResult.obtained_marks)
    ).filter(
        ExamResult.student_id == current_user.id,
        ExamResult.subject_name.in_(subject_names)
    ).scalar()

    result["mcq_exams"] = {
        "attempts": exam_attempts,
        "average_marks": (
            round(float(average_marks), 2)
            if average_marks is not None else 0
        ),
        "total": None,
        "completed": exam_attempts,
        "pending": None,
        "percentage": None
    }

    return {
        "student_id": current_user.id,
        "student_name": current_user.full_name,
        "branch": profile.branch,
        "course": profile.course,
        "academic_year": profile.academic_year,
        "semester": profile.semester,
        "subjects": subject_names,
        "modules": result
    }


# =========================================
# GET COMPLETED CONTENT IDS
# Restores Read / Completed status after login
# =========================================

@router.get("/completed")
def get_completed_content_ids(
    module_name: str,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    profile = get_student_profile(db, current_user)

    if module_name not in MODULES:
        raise HTTPException(
            status_code=400,
            detail="Invalid module name"
        )

    subject_ids, subject_names = get_student_subjects(db, profile)

    query = get_module_query(
        db,
        module_name,
        subject_ids,
        subject_names,
        profile.semester
    )

    valid_ids = [
        item[0]
        for item in query.with_entities(MODULES[module_name].id).all()
    ]

    if not valid_ids:
        return {"completed_ids": []}

    completed_rows = db.query(
        StudentModuleProgress.content_id
    ).filter(
        StudentModuleProgress.student_id == current_user.id,
        StudentModuleProgress.module_name == module_name,
        StudentModuleProgress.status == "completed",
        StudentModuleProgress.content_id.in_(valid_ids)
    ).all()

    return {
        "completed_ids": [row[0] for row in completed_rows]
    }


# =========================================
# READING TIMER STATUS
# =========================================

@router.get("/reading/status")
def get_reading_status(
    module_name: str,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    profile = get_student_profile(db, current_user)

    if module_name not in ("theory_notes", "practicals"):
        raise HTTPException(
            status_code=400,
            detail="Invalid reading module"
        )

    subject_ids, subject_names = get_student_subjects(db, profile)

    query = get_module_query(
        db,
        module_name,
        subject_ids,
        subject_names,
        profile.semester
    )

    valid_ids = [
        item[0]
        for item in query.with_entities(MODULES[module_name].id).all()
    ]

    if not valid_ids:
        return {
            "completed_ids": [],
            "active_seconds": {},
            "required_seconds": REQUIRED_READING_SECONDS
        }

    completed_rows = db.query(
        StudentModuleProgress.content_id
    ).filter(
        StudentModuleProgress.student_id == current_user.id,
        StudentModuleProgress.module_name == module_name,
        StudentModuleProgress.status == "completed",
        StudentModuleProgress.content_id.in_(valid_ids)
    ).all()

    session_rows = db.query(StudentReadingSession).filter(
        StudentReadingSession.student_id == current_user.id,
        StudentReadingSession.module_name == module_name,
        StudentReadingSession.content_id.in_(valid_ids)
    ).all()

    return {
        "completed_ids": [row[0] for row in completed_rows],
        "active_seconds": {
            str(row.content_id): row.active_seconds
            for row in session_rows
        },
        "required_seconds": REQUIRED_READING_SECONDS
    }


# =========================================
# START READING SESSION
# =========================================

@router.post("/reading/start")
def start_reading(
    module_name: str,
    content_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    get_valid_content(
        db,
        current_user,
        module_name,
        content_id
    )

    completed = get_completed_progress(
        db,
        current_user.id,
        module_name,
        content_id
    )

    if completed:
        return {
            "completed": True,
            "active_seconds": REQUIRED_READING_SECONDS,
            "remaining_seconds": 0
        }

    session = get_reading_session(
        db,
        current_user.id,
        module_name,
        content_id
    )

    now = datetime.utcnow()

    if not session:
        session = StudentReadingSession(
            student_id=current_user.id,
            module_name=module_name,
            content_id=content_id,
            active_seconds=0,
            last_heartbeat_at=now,
            is_completed=False
        )
        db.add(session)
    else:
        session.last_heartbeat_at = now

    db.commit()
    db.refresh(session)

    return {
        "completed": False,
        "active_seconds": session.active_seconds,
        "remaining_seconds": max(
            REQUIRED_READING_SECONDS - session.active_seconds,
            0
        ),
        "required_seconds": REQUIRED_READING_SECONDS
    }


# =========================================
# READING HEARTBEAT
# Client should call every 10-15 seconds
# =========================================

@router.post("/reading/heartbeat")
def reading_heartbeat(
    module_name: str,
    content_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    get_valid_content(
        db,
        current_user,
        module_name,
        content_id
    )

    completed = get_completed_progress(
        db,
        current_user.id,
        module_name,
        content_id
    )

    if completed:
        return {
            "completed": True,
            "active_seconds": REQUIRED_READING_SECONDS,
            "remaining_seconds": 0
        }

    session = get_reading_session(
        db,
        current_user.id,
        module_name,
        content_id
    )

    if not session:
        raise HTTPException(
            status_code=400,
            detail="Reading session not started"
        )

    now = datetime.utcnow()

    if session.last_heartbeat_at:
        elapsed = (
            now - session.last_heartbeat_at
        ).total_seconds()

        if 0 < elapsed <= MAX_HEARTBEAT_GAP:
            session.active_seconds += int(elapsed)

    session.last_heartbeat_at = now

    if session.active_seconds >= REQUIRED_READING_SECONDS:
        session.active_seconds = REQUIRED_READING_SECONDS
        session.is_completed = True

        save_completed_progress(
            db,
            current_user.id,
            module_name,
            content_id
        )

    db.commit()
    db.refresh(session)

    return {
        "completed": session.is_completed,
        "active_seconds": session.active_seconds,
        "remaining_seconds": max(
            REQUIRED_READING_SECONDS - session.active_seconds,
            0
        ),
        "required_seconds": REQUIRED_READING_SECONDS
    }


# =========================================
# STOP READING SESSION
# =========================================

@router.post("/reading/stop")
def stop_reading(
    module_name: str,
    content_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    get_valid_content(
        db,
        current_user,
        module_name,
        content_id
    )

    session = get_reading_session(
        db,
        current_user.id,
        module_name,
        content_id
    )

    if session:
        session.last_heartbeat_at = None
        db.commit()

    return {"message": "Reading session stopped"}


# =========================================
# MANUAL COMPLETE
# Kept for practicals and other modules
# =========================================

@router.post("/complete")
def mark_module_completed(
    module_name: str,
    content_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    get_valid_content(
        db,
        current_user,
        module_name,
        content_id
    )

    save_completed_progress(
        db,
        current_user.id,
        module_name,
        content_id
    )

    if module_name == "theory_notes":
        session = get_reading_session(
            db,
            current_user.id,
            module_name,
            content_id
        )

        if session:
            session.active_seconds = REQUIRED_READING_SECONDS
            session.is_completed = True
            session.last_heartbeat_at = None

    db.commit()

    return {
        "message": "Progress updated successfully",
        "module": module_name,
        "content_id": content_id,
        "status": "completed"
    }
