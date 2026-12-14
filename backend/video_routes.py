from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from database import get_db
from models import VideoLecture, User
from security import get_current_user, require_roles

router = APIRouter(prefix="/videos", tags=["Video Lectures"])


# VIEW VIDEOS
@router.get("/")
def get_videos(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    return db.query(VideoLecture).all()


# ADD VIDEO
@router.post("/")
def add_video(
    data: dict,
    lecturer: User = Depends(require_roles("lecturer", "admin")),
    db: Session = Depends(get_db)
):
    if not data.get("title") or not data.get("video_url"):
        raise HTTPException(400, "Video title and URL are required")

    video = VideoLecture(
        title=data["title"],
        description=data.get("description"),
        video_url=data["video_url"],
        subject_name=data.get("subject_name"),
        uploaded_by=lecturer.id
    )

    db.add(video)
    db.commit()
    db.refresh(video)

    return {"message": "Video added successfully", "video_id": video.id}


# DELETE VIDEO
@router.delete("/{video_id}")
def delete_video(
    video_id: int,
    current_user: User = Depends(require_roles("lecturer", "admin")),
    db: Session = Depends(get_db)
):
    video = db.query(VideoLecture).filter(
        VideoLecture.id == video_id
    ).first()

    if not video:
        raise HTTPException(404, "Video not found")

    if current_user.role != "admin" and video.uploaded_by != current_user.id:
        raise HTTPException(403, "You can delete only your own videos")

    db.delete(video)
    db.commit()

    return {"message": "Video deleted successfully"}