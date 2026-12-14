from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from database import get_db
from models import Project, User
from security import get_current_user, require_roles

router = APIRouter(prefix="/projects", tags=["Mini and Major Projects"])


# VIEW PROJECTS
@router.get("/")
def get_projects(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    return db.query(Project).all()


# ADD PROJECT
@router.post("/")
def add_project(
    data: dict,
    lecturer: User = Depends(require_roles("lecturer", "admin")),
    db: Session = Depends(get_db)
):
    if not data.get("title"):
        raise HTTPException(400, "Project title is required")

    project = Project(
    title=data["title"],
    description=data.get("description"),
    technology=data.get("technology"),
    difficulty=data.get("difficulty", "beginner"),
   project_type=data.get("project_type", "mini"),
subject_name=data.get("subject_name"),
file_url=data.get("file_url"),
created_by=lecturer.id
)

    db.add(project)
    db.commit()
    db.refresh(project)

    return {"message": "Project added successfully", "project_id": project.id}


# DELETE PROJECT
@router.delete("/{project_id}")
def delete_project(
    project_id: int,
    current_user: User = Depends(require_roles("lecturer", "admin")),
    db: Session = Depends(get_db)
):
    project = db.query(Project).filter(
        Project.id == project_id
    ).first()

    if not project:
        raise HTTPException(404, "Project not found")

    if current_user.role != "admin" and project.created_by != current_user.id:
        raise HTTPException(403, "You can delete only your own projects")

    db.delete(project)
    db.commit()

    return {"message": "Project deleted successfully"}