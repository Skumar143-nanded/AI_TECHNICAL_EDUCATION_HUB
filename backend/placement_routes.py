from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from database import get_db
from models import PlacementOpportunity, User
from security import get_current_user, require_roles

router = APIRouter(
    prefix="/placements",
    tags=["Internship and Placement"]
)


# VIEW INTERNSHIP AND PLACEMENTS
@router.get("/")
def get_opportunities(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    return db.query(PlacementOpportunity).all()


# ADD OPPORTUNITY
@router.post("/")
def add_opportunity(
    data: dict,
    lecturer: User = Depends(require_roles("lecturer", "admin")),
    db: Session = Depends(get_db)
):
    if not data.get("title"):
        raise HTTPException(400, "Opportunity title is required")

    opportunity = PlacementOpportunity(
        title=data["title"],
        company=data.get("company"),
        opportunity_type=data.get("opportunity_type", "internship"),
        description=data.get("description"),
        apply_url=data.get("apply_url"),
        created_by=lecturer.id
    )

    db.add(opportunity)
    db.commit()
    db.refresh(opportunity)

    return {
        "message": "Opportunity added successfully",
        "opportunity_id": opportunity.id
    }


# DELETE OPPORTUNITY
@router.delete("/{opportunity_id}")
def delete_opportunity(
    opportunity_id: int,
    current_user: User = Depends(require_roles("lecturer", "admin")),
    db: Session = Depends(get_db)
):
    opportunity = db.query(PlacementOpportunity).filter(
        PlacementOpportunity.id == opportunity_id
    ).first()

    if not opportunity:
        raise HTTPException(404, "Opportunity not found")

    if current_user.role != "admin" and opportunity.created_by != current_user.id:
        raise HTTPException(403, "You can delete only your own opportunities")

    db.delete(opportunity)
    db.commit()

    return {"message": "Opportunity deleted successfully"}