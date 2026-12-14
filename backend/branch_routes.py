from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from database import get_db
from models import Branch, User
from security import get_current_user, require_roles

router = APIRouter(
    prefix="/branches",
    tags=["Engineering Branches"]
)


# VIEW ALL BRANCHES
@router.get("/")
def get_branches(
    db: Session = Depends(get_db)
):
    return db.query(Branch).all()


# ADD NEW BRANCH
@router.post("/")
def add_branch(
    data: dict,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):

    if not data.get("name"):
        raise HTTPException(
            status_code=400,
            detail="Branch name is required"
        )

    existing = db.query(Branch).filter(
        Branch.name == data["name"]
    ).first()

    if existing:
        raise HTTPException(
            status_code=400,
            detail="Branch already exists"
        )

    branch = Branch(
        name=data["name"],
        code=data.get("code"),
        description=data.get("description")
    )

    db.add(branch)
    db.commit()
    db.refresh(branch)

    return {
        "message": "Branch added successfully",
        "branch": branch
    }


# DELETE BRANCH
@router.delete("/{branch_id}")
def delete_branch(
    branch_id: int,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):

    branch = db.query(Branch).filter(
        Branch.id == branch_id
    ).first()

    if not branch:
        raise HTTPException(
            status_code=404,
            detail="Branch not found"
        )

    db.delete(branch)
    db.commit()

    return {
        "message": "Branch deleted successfully"
    }