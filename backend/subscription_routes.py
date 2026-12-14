from datetime import datetime, timedelta

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from database import get_db
from models import Subscription, User
from security import get_current_user, require_roles

router = APIRouter(
    prefix="/subscriptions",
    tags=["Paid Subscription System"]
)


# AVAILABLE PLANS
PLANS = {
    "monthly": {
        "amount": 299,
        "days": 30
    },
    "half_yearly": {
        "amount": 1499,
        "days": 180
    },
    "yearly": {
        "amount": 2499,
        "days": 365
    }
}


# VIEW SUBSCRIPTION PLANS
@router.get("/plans")
def get_plans(
    user: User = Depends(get_current_user)
):
    return {
        "available_plans": PLANS
    }


# REQUEST SUBSCRIPTION
@router.post("/subscribe")
def subscribe(
    data: dict,
    student: User = Depends(require_roles("student")),
    db: Session = Depends(get_db)
):
    plan_name = data.get("plan_name")

    if plan_name not in PLANS:
        raise HTTPException(
            400,
            "Invalid plan. Select monthly, half_yearly or yearly"
        )

    plan = PLANS[plan_name]

    subscription = Subscription(
        user_id=student.id,
        plan_name=plan_name,
        amount=plan["amount"],
        status="pending"
    )

    db.add(subscription)
    db.commit()
    db.refresh(subscription)

    return {
        "message": "Subscription request created. Payment is pending.",
        "subscription_id": subscription.id,
        "plan": plan_name,
        "amount": plan["amount"],
        "status": "pending"
    }


# STUDENT'S OWN SUBSCRIPTION HISTORY
@router.get("/my-subscriptions")
def my_subscriptions(
    student: User = Depends(require_roles("student")),
    db: Session = Depends(get_db)
):
    return db.query(Subscription).filter(
        Subscription.user_id == student.id
    ).order_by(Subscription.id.desc()).all()


# ADMIN: VIEW ALL SUBSCRIPTIONS
@router.get("/admin/all")
def all_subscriptions(
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    return db.query(Subscription).all()


# ADMIN: ACTIVATE SUBSCRIPTION
# Use this only after verifying payment with a trusted payment provider.
@router.put("/admin/{subscription_id}/activate")
def activate_subscription(
    subscription_id: int,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    subscription = db.query(Subscription).filter(
        Subscription.id == subscription_id
    ).first()

    if not subscription:
        raise HTTPException(404, "Subscription not found")

    if subscription.status == "active":
        raise HTTPException(400, "Subscription is already active")

    plan = PLANS.get(subscription.plan_name)

    if not plan:
        raise HTTPException(400, "Invalid subscription plan")

    now = datetime.utcnow()

    subscription.status = "active"
    subscription.start_date = now
    subscription.end_date = now + timedelta(days=plan["days"])

    db.commit()
    db.refresh(subscription)

    return {
        "message": "Subscription activated",
        "subscription_id": subscription.id,
        "status": subscription.status,
        "start_date": subscription.start_date,
        "end_date": subscription.end_date
    }