
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import func

from database import get_db
from models import (
    VideoLecture,
    User,
    StudentProfile,
    Branch,
    Course,
    Subject,
    LecturerSubjectAssignment,
    HODBranchAssignment,
)
from security import get_current_user

router = APIRouter(prefix="/videos", tags=["Video Lectures"])


# =====================================
# COMMON ACCESS HELPERS
# =====================================

def get_hod_branch_id(user: User, db: Session):
    assignment = db.query(HODBranchAssignment).filter(
        HODBranchAssignment.hod_user_id == user.id
    ).first()

    if not assignment:
        raise HTTPException(403, "No branch assigned to this HOD")

    return assignment.branch_id


def get_subject(subject_id: int, db: Session):
    subject = db.query(Subject).filter(
        Subject.id == subject_id
    ).first()

    if not subject:
        raise HTTPException(404, "Subject not found")

    return subject


def check_subject_access(user: User, subject: Subject, db: Session):
    role = (user.role or "").lower()

    if role == "admin":
        return True

    course = db.query(Course).filter(
        Course.id == subject.course_id
    ).first()

    if not course:
        raise HTTPException(404, "Course not found")

    if role == "hod":
        branch_id = get_hod_branch_id(user, db)

        if course.branch_id != branch_id:
            raise HTTPException(
                403,
                "You can access subjects only in your assigned branch"
            )

        return True

    if role == "lecturer":
        assignment = db.query(LecturerSubjectAssignment).filter(
            LecturerSubjectAssignment.lecturer_id == user.id,
            LecturerSubjectAssignment.subject_id == subject.id
        ).first()

        if not assignment:
            raise HTTPException(
                403,
                "This subject is not assigned to you"
            )

        return True

    raise HTTPException(403, "You do not have permission")


# =====================================
# VIEW VIDEOS
# =====================================

@router.get("/")
def get_videos(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    role = (user.role or "").lower()

    query = db.query(VideoLecture)

    # ADMIN: All videos
    if role == "admin":
        return query.all()

    # HOD: Only assigned branch videos
    if role == "hod":
        branch_id = get_hod_branch_id(user, db)

        return (
            query
            .join(Subject, VideoLecture.subject_id == Subject.id)
            .join(Course, Subject.course_id == Course.id)
            .filter(Course.branch_id == branch_id)
            .all()
        )

    # LECTURER: Only assigned subject videos
    if role == "lecturer":
        assigned_subject_ids = db.query(
            LecturerSubjectAssignment.subject_id
        ).filter(
            LecturerSubjectAssignment.lecturer_id == user.id
        )

        return query.filter(
            VideoLecture.subject_id.in_(assigned_subject_ids)
        ).all()

    # STUDENT: Only own branch, course, year and semester
    if role == "student":
        profile = db.query(StudentProfile).filter(
            StudentProfile.user_id == user.id
        ).first()

        if not profile:
            raise HTTPException(403, "Student profile not found")

        if not all([
            profile.branch,
            profile.course,
            profile.academic_year,
            profile.semester
        ]):
            raise HTTPException(
                403,
                "Complete your academic profile to view videos"
            )

        return (
            query
            .join(Subject, VideoLecture.subject_id == Subject.id)
            .join(Course, Subject.course_id == Course.id)
            .join(Branch, Course.branch_id == Branch.id)
            .filter(
                func.lower(func.trim(Branch.name))
                == profile.branch.strip().lower(),
                func.lower(func.trim(Course.name))
                == profile.course.strip().lower(),
                Subject.academic_year == profile.academic_year,
                Subject.semester == profile.semester
            )
            .all()
        )

    raise HTTPException(403, "Access denied")


# =====================================
# ADD VIDEO
# =====================================

@router.post("/")
def add_video(
    data: dict,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    role = (user.role or "").lower()

    if role not in ["admin", "hod", "lecturer"]:
        raise HTTPException(403, "You cannot add videos")

    if not data.get("title") or not data.get("video_url"):
        raise HTTPException(
            400,
            "Video title and URL are required"
        )

    subject_id = data.get("subject_id")

    if not subject_id:
        raise HTTPException(
            400,
            "Subject ID is required"
        )

    subject = get_subject(subject_id, db)

    check_subject_access(user, subject, db)

    video = VideoLecture(
        title=data["title"],
        description=data.get("description"),
        video_url=data["video_url"],
        subject_id=subject.id,
        subject_name=subject.name,
        uploaded_by=user.id
    )

    db.add(video)
    db.commit()
    db.refresh(video)

    return {
        "message": "Video added successfully",
        "video_id": video.id
    }


# =====================================
# DELETE VIDEO
# =====================================

@router.delete("/{video_id}")
def delete_video(
    video_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    role = (user.role or "").lower()

    if role not in ["admin", "hod", "lecturer"]:
        raise HTTPException(403, "You cannot delete videos")

    video = db.query(VideoLecture).filter(
        VideoLecture.id == video_id
    ).first()

    if not video:
        raise HTTPException(404, "Video not found")

    if role == "admin":
        pass

    else:
        if not video.subject_id:
            raise HTTPException(
                403,
                "This legacy video has no subject mapping"
            )

        subject = get_subject(video.subject_id, db)

        check_subject_access(user, subject, db)

        if role == "lecturer" and video.uploaded_by != user.id:
            raise HTTPException(
                403,
                "Lecturers can delete only their own videos"
            )

    db.delete(video)
    db.commit()

    return {"message": "Video deleted successfully"}
