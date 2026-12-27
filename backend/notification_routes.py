from pydantic import BaseModel
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session
from sqlalchemy import or_

from database import get_db
from models import (
    Notification,
    User,
    StudentProfile,
    Course,
    Subject,
    LecturerSubjectAssignment,
    HODBranchAssignment,
)
from security import get_current_user, require_roles


router = APIRouter(
    prefix="/notifications",
    tags=["Notifications"]
)


class NotificationSendRequest(BaseModel):
    user_ids: list[int]
    title: str
    message: str


def get_allowed_recipients(
    sender: User,
    db: Session,
    role_filter: str | None = None,
):
    """Return only recipients the sender is authorized to contact."""

    if sender.role == "admin":
        query = db.query(User).filter(User.is_active.is_(True))

        if role_filter:
            allowed_roles = {"admin", "hod", "lecturer", "student"}

            if role_filter not in allowed_roles:
                raise HTTPException(
                    status_code=400,
                    detail="Invalid recipient role"
                )

            query = query.filter(User.role == role_filter)

        return query.order_by(User.full_name.asc()).all()

    if role_filter and role_filter != "student":
        raise HTTPException(
            status_code=403,
            detail="You can send notifications only to students"
        )

    if sender.role == "hod":
        assignment = db.query(HODBranchAssignment).filter(
            HODBranchAssignment.hod_user_id == sender.id
        ).first()

        if not assignment:
            raise HTTPException(
                status_code=403,
                detail="No branch is assigned to this HOD"
            )

        recipients = (
            db.query(User)
            .join(StudentProfile, StudentProfile.user_id == User.id)
            .outerjoin(Course, Course.id == StudentProfile.course_id)
            .filter(
                User.role == "student",
                User.is_active.is_(True),
                or_(
                    StudentProfile.branch_id == assignment.branch_id,
                    Course.branch_id == assignment.branch_id,
                )
            )
            .distinct()
            .order_by(User.full_name.asc())
            .all()
        )

        return recipients

    if sender.role == "lecturer":
        recipients = (
            db.query(User)
            .join(StudentProfile, StudentProfile.user_id == User.id)
            .join(
                Subject,
                Subject.course_id == StudentProfile.course_id
            )
            .join(
                LecturerSubjectAssignment,
                LecturerSubjectAssignment.subject_id == Subject.id
            )
            .filter(
                User.role == "student",
                User.is_active.is_(True),
                Subject.is_active.is_(True),
                LecturerSubjectAssignment.lecturer_id == sender.id,
                or_(
                    Subject.semester.is_(None),
                    StudentProfile.semester.is_(None),
                    Subject.semester == StudentProfile.semester,
                ),
                or_(
                    Subject.academic_year.is_(None),
                    StudentProfile.academic_year.is_(None),
                    Subject.academic_year == StudentProfile.academic_year,
                ),
            )
            .distinct()
            .order_by(User.full_name.asc())
            .all()
        )

        return recipients

    raise HTTPException(
        status_code=403,
        detail="You are not authorized to send notifications"
    )


# =====================================
# VIEW MY NOTIFICATIONS
# =====================================

@router.get("/")
def get_my_notifications(
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return (
        db.query(Notification)
        .filter(Notification.user_id == current_user.id)
        .order_by(Notification.created_at.desc())
        .all()
    )


# =====================================
# GET AUTHORIZED RECIPIENTS
# =====================================

@router.get("/recipients")
def get_notification_recipients(
    role: str | None = Query(default=None),
    current_user: User = Depends(
        require_roles("admin", "hod", "lecturer")
    ),
    db: Session = Depends(get_db),
):
    recipients = get_allowed_recipients(
        current_user,
        db,
        role_filter=role,
    )

    return [
        {
            "id": user.id,
            "full_name": user.full_name,
            "email": user.email,
            "role": user.role,
        }
        for user in recipients
    ]


# =====================================
# SEND NOTIFICATION TO MULTIPLE USERS
# =====================================

@router.post("/send")
def send_notification(
    data: NotificationSendRequest,
    sender: User = Depends(
        require_roles("admin", "hod", "lecturer")
    ),
    db: Session = Depends(get_db),
):
    title = data.title.strip()
    message = data.message.strip()
    user_ids = list(dict.fromkeys(data.user_ids))

    if not title or not message:
        raise HTTPException(
            status_code=400,
            detail="Title and message are required"
        )

    if len(title) > 200:
        raise HTTPException(
            status_code=400,
            detail="Title cannot exceed 200 characters"
        )

    if len(user_ids) == 0:
        raise HTTPException(
            status_code=400,
            detail="Select at least one recipient"
        )

    if len(user_ids) > 1000:
        raise HTTPException(
            status_code=400,
            detail="You cannot select more than 1000 recipients at once"
        )

    if any(user_id <= 0 for user_id in user_ids):
        raise HTTPException(
            status_code=400,
            detail="Invalid recipient ID"
        )

    allowed_recipients = get_allowed_recipients(sender, db)
    allowed_ids = {user.id for user in allowed_recipients}

    unauthorized_ids = set(user_ids) - allowed_ids

    if unauthorized_ids:
        raise HTTPException(
            status_code=403,
            detail="One or more recipients are outside your authorized scope"
        )

    notifications = [
        Notification(
            user_id=user_id,
            title=title,
            message=message,
        )
        for user_id in user_ids
    ]

    try:
        db.add_all(notifications)
        db.commit()
    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=500,
            detail="Unable to send notifications"
        )

    return {
        "message": "Notifications sent successfully",
        "recipient_count": len(notifications),
    }


# =====================================
# GET UNREAD NOTIFICATION COUNT
# =====================================

@router.get("/unread-count")
def get_unread_count(
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    count = db.query(Notification).filter(
        Notification.user_id == current_user.id,
        Notification.is_read.is_(False),
    ).count()

    return {"unread_count": count}


# =====================================
# MARK ALL NOTIFICATIONS AS READ
# =====================================

@router.put("/read-all")
def mark_all_as_read(
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    updated_count = (
        db.query(Notification)
        .filter(
            Notification.user_id == current_user.id,
            Notification.is_read.is_(False),
        )
        .update(
            {Notification.is_read: True},
            synchronize_session=False,
        )
    )

    db.commit()

    return {
        "message": "All notifications marked as read",
        "updated_count": updated_count,
    }


# =====================================
# MARK ONE NOTIFICATION AS READ
# =====================================

@router.put("/{notification_id}/read")
def mark_as_read(
    notification_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    notification = db.query(Notification).filter(
        Notification.id == notification_id,
        Notification.user_id == current_user.id,
    ).first()

    if not notification:
        raise HTTPException(
            status_code=404,
            detail="Notification not found"
        )

    notification.is_read = True
    db.commit()

    return {"message": "Notification marked as read"}


# =====================================
# DELETE MY NOTIFICATION
# =====================================

@router.delete("/{notification_id}")
def delete_notification(
    notification_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    notification = db.query(Notification).filter(
        Notification.id == notification_id,
        Notification.user_id == current_user.id,
    ).first()

    if not notification:
        raise HTTPException(
            status_code=404,
            detail="Notification not found"
        )

    db.delete(notification)
    db.commit()

    return {"message": "Notification deleted successfully"}
