
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from database import get_db

from models import (
    User,
    StudentProfile,
    Branch,
    Course
)

from schemas import (
    RegisterIn,
    LoginIn,
    UserOut,
    TokenOut
)

from security import (
    hash_password,
    verify_password,
    create_access_token,
    get_current_user
)


router = APIRouter(
    prefix="/auth",
    tags=["Authentication"]
)


# =====================================
# STUDENT REGISTRATION
# =====================================

@router.post(
    "/register",
    response_model=UserOut,
    status_code=status.HTTP_201_CREATED
)
def register_student(
    data: RegisterIn,
    db: Session = Depends(get_db)
):

    if data.role != "student":
        raise HTTPException(
            status_code=403,
            detail="Public registration is available for students only"
        )

    # CHECK BRANCH
    branch = db.query(Branch).filter(
        Branch.name == data.branch
    ).first()

    if not branch:
        raise HTTPException(
            status_code=404,
            detail="Selected branch not found"
        )

    # CHECK COURSE
    course = db.query(Course).filter(
        Course.name == data.course,
        Course.branch_id == branch.id
    ).first()

    if not course:
        raise HTTPException(
            status_code=404,
            detail="Selected course does not belong to this branch"
        )

    # CHECK ACADEMIC YEAR
    if data.academic_year > course.duration_years:
        raise HTTPException(
            status_code=400,
            detail="Invalid academic year"
        )

    # CHECK SEMESTER
    if data.semester > course.duration_years * 2:
        raise HTTPException(
            status_code=400,
            detail="Invalid semester"
        )

    # CHECK EMAIL
    existing_user = db.query(User).filter(
        User.email == data.email
    ).first()

    if existing_user:
        raise HTTPException(
            status_code=400,
            detail="Email already registered"
        )

    # CHECK MOBILE
    if data.mobile:
        existing_mobile = db.query(User).filter(
            User.mobile == data.mobile
        ).first()

        if existing_mobile:
            raise HTTPException(
                status_code=400,
                detail="Mobile number already registered"
            )

    # CREATE USER
    new_user = User(
        full_name=data.full_name,
        email=data.email,
        mobile=data.mobile,
        password_hash=hash_password(data.password),
        role="student",
        is_active=True
    )

    try:
        db.add(new_user)
        db.flush()

        # SAVE STUDENT ACADEMIC PROFILE
        student_profile = StudentProfile(
            user_id=new_user.id,
            branch=branch.name,
            course=course.name,
            academic_year=data.academic_year,
            semester=data.semester
        )

        db.add(student_profile)

        db.commit()
        db.refresh(new_user)

        return new_user

    except Exception:
        db.rollback()

        raise HTTPException(
            status_code=500,
            detail="Registration failed"
        )


# =====================================
# LOGIN
# =====================================

@router.post(
    "/login",
    response_model=TokenOut
)
def login(
    data: LoginIn,
    db: Session = Depends(get_db)
):

    user = db.query(User).filter(
        User.email == data.email
    ).first()

    if not user:
        raise HTTPException(
            status_code=401,
            detail="Invalid email or password"
        )

    if not verify_password(
        data.password,
        user.password_hash
    ):
        raise HTTPException(
            status_code=401,
            detail="Invalid email or password"
        )

    if not user.is_active:
        raise HTTPException(
            status_code=403,
            detail="Your account is inactive"
        )

    access_token = create_access_token(user)

    return {
        "access_token": access_token,
        "token_type": "bearer",
        "user": user
    }


# =====================================
# CURRENT USER PROFILE
# =====================================

@router.get(
    "/me",
    response_model=UserOut
)
def get_my_profile(
    current_user: User = Depends(get_current_user)
):

    return current_user
