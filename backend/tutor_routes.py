
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from google import genai
from config import settings

from database import get_db
from models import TutorConversation, User
from security import get_current_user

router = APIRouter(
    prefix="/tutor",
    tags=["AI Engineering Tutor"]
)


# ASK AI TUTOR
@router.post("/ask")
def ask_tutor(
    data: dict,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    question = data.get("question")

    if not question or not question.strip():
        raise HTTPException(
            status_code=400,
            detail="Question is required"
        )

    if not settings.GEMINI_API_KEY:
        raise HTTPException(
            status_code=500,
            detail="Gemini API Key is missing"
        )

    try:
        client = genai.Client(
            api_key=settings.GEMINI_API_KEY
        )

        response = client.models.generate_content(
            model="gemini-3.8-flash",
            contents=(
                "You are an Engineering Tutor for engineering students. "
                "Explain concepts in simple English. "
                "Give step-by-step explanations and examples wherever useful.\n\n"
                f"Student Question: {question}"
            )
        )

        answer = response.text or "No answer generated."

    except Exception as e:
        raise HTTPException(
            status_code=502,
            detail=f"Gemini AI Error: {str(e)}"
        )

    conversation = TutorConversation(
        user_id=user.id,
        question=question,
        answer=answer
    )

    db.add(conversation)
    db.commit()
    db.refresh(conversation)

    return {
        "message": "Question answered successfully",
        "conversation_id": conversation.id,
        "question": question,
        "answer": answer
    }


# USER'S OWN CHAT HISTORY
@router.get("/history")
def tutor_history(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    return db.query(TutorConversation).filter(
        TutorConversation.user_id == user.id
    ).order_by(
        TutorConversation.created_at.desc()
    ).all()
