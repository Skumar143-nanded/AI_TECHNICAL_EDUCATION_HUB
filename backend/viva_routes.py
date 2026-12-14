from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from database import get_db
from models import VivaQuestion, User
from security import get_current_user, require_roles

router = APIRouter(prefix="/viva", tags=["Viva Questions"])


# VIEW VIVA QUESTIONS
@router.get("/")
def get_viva_questions(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    return db.query(VivaQuestion).all()


# ADD VIVA QUESTION
@router.post("/")
def add_viva_question(
    data: dict,
    lecturer: User = Depends(require_roles("lecturer", "admin")),
    db: Session = Depends(get_db)
):
    if not data.get("question"):
        raise HTTPException(400, "Viva question is required")

    viva = VivaQuestion(
        question=data["question"],
        answer=data.get("answer"),
        subject_name=data.get("subject_name"),
        created_by=lecturer.id
    )

    db.add(viva)
    db.commit()
    db.refresh(viva)

    return {"message": "Viva question added", "viva_id": viva.id}


# DELETE VIVA QUESTION
@router.delete("/{viva_id}")
def delete_viva_question(
    viva_id: int,
    current_user: User = Depends(require_roles("lecturer", "admin")),
    db: Session = Depends(get_db)
):
    viva = db.query(VivaQuestion).filter(
        VivaQuestion.id == viva_id
    ).first()

    if not viva:
        raise HTTPException(404, "Viva question not found")

    if current_user.role != "admin" and viva.created_by != current_user.id:
        raise HTTPException(403, "You can delete only your own questions")

    db.delete(viva)
    db.commit()

    return {"message": "Viva question deleted"}