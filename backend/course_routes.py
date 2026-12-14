from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from database import get_db
from models import Course, Branch, User
from security import get_current_user, require_roles

router = APIRouter(
    prefix="/courses",
    tags=["Courses"]
)



# VIEW ALL COURSES
@router.get("/")
def get_courses(
    db: Session = Depends(get_db)
):
    return db.query(Course).all()



# ADD COURSE
@router.post("/")
def add_course(
    data: dict,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):

    if not data.get("name"):
        raise HTTPException(
            status_code=400,
            detail="Course name is required"
        )

    branch_id = data.get("branch_id")

    if branch_id is not None:
        branch = db.query(Branch).filter(
            Branch.id == branch_id
        ).first()

        if not branch:
            raise HTTPException(
                status_code=404,
                detail="Branch not found"
            )

    course = Course(
        name=data["name"],
        level=data.get("level", "BE"),
        duration_years=data.get("duration_years", 4),
        branch_id=branch_id
    )

    db.add(course)
    db.commit()
    db.refresh(course)

    return {
        "message": "Course added successfully",
        "course": course
    }


# DELETE COURSE
@router.delete("/{course_id}")
def delete_course(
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

    db.delete(course)
    db.commit()

    return {
        "message": "Course deleted successfully"
    }