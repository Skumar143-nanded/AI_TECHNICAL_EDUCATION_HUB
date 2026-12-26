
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
    # Public registration is restricted to students.
    if data.role != "student":
        raise HTTPException(
            status_code=403,
            detail="Public registration is available for students only"
        )

    # Resolve Branch and Course using IDs wherever possible.
    if data.branch_id is not None or data.course_id is not None:
        if data.branch_id is None or data.course_id is None:
            raise HTTPException(
                status_code=400,
                detail="Both branch_id and course_id are required"
            )

        branch = db.query(Branch).filter(
            Branch.id == data.branch_id
        ).first()

        course = db.query(Course).filter(
            Course.id == data.course_id
        ).first()

        if not branch:
            raise HTTPException(status_code=404, detail="Branch not found")

        if not course:
            raise HTTPException(status_code=404, detail="Course not found")

        if course.branch_id != branch.id:
            raise HTTPException(
                status_code=400,
                detail="Selected Course does not belong to the selected Branch"
            )

    else:
        # Legacy name-based registration compatibility.
        if not data.branch or not data.course:
            raise HTTPException(
                status_code=400,
                detail="Select both Branch and Course"
            )

        matching_branches = db.query(Branch).filter(
            Branch.name == data.branch
        ).all()

        if not matching_branches:
            raise HTTPException(status_code=404, detail="Branch not found")

        if len(matching_branches) > 1:
            raise HTTPException(
                status_code=400,
                detail="Branch name is ambiguous. Please register using branch_id and course_id."
            )

        branch = matching_branches[0]

        matching_courses = db.query(Course).filter(
            Course.name == data.course,
            Course.branch_id == branch.id
        ).all()

        if not matching_courses:
            raise HTTPException(status_code=404, detail="Course not found")

        if len(matching_courses) > 1:
            raise HTTPException(
                status_code=400,
                detail="Course name is ambiguous. Please register using course_id."
            )

        course = matching_courses[0]

    # Validate active academic hierarchy.
    if not branch.is_active:
        raise HTTPException(
            status_code=400,
            detail="Selected Branch is inactive"
        )

    if not course.is_active:
        raise HTTPException(
            status_code=400,
            detail="Selected Course is inactive"
        )

    program = branch.program

    if not program or not program.is_active:
        raise HTTPException(
            status_code=400,
            detail="Selected Program is inactive or unavailable"
        )

    # Validate Year and Semester against Course duration.
    if data.academic_year > course.duration_years:
        raise HTTPException(
            status_code=400,
            detail=f"Academic year cannot exceed {course.duration_years}"
        )

    max_semester = course.duration_years * 2

    if data.semester > max_semester:
        raise HTTPException(
            status_code=400,
            detail=f"Semester cannot exceed {max_semester}"
        )

    # Check duplicate email.
    existing_email = db.query(User).filter(
        User.email == data.email
    ).first()

    if existing_email:
        raise HTTPException(
            status_code=400,
            detail="Email already registered"
        )

    # Check duplicate mobile when provided.
    if data.mobile:
        existing_mobile = db.query(User).filter(
            User.mobile == data.mobile
        ).first()

        if existing_mobile:
            raise HTTPException(
                status_code=400,
                detail="Mobile number already registered"
            )

    # Create User and Student Profile in one transaction.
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

        student_profile = StudentProfile(
            user_id=new_user.id,
            branch_id=branch.id,
            course_id=course.id,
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
            detail="Registration failed. Please try again."
        )


@router.post(
    "/login",
    response_model=TokenOut
)
def login(
    data: LoginIn,
    db: Session = Depends(get_db)
):
    identifier = data.identifier.strip()

    # Find user using Email OR Mobile Number
    user = db.query(User).filter(
        (User.email == identifier) |
        (User.mobile == identifier)
    ).first()

    if not user:
        raise HTTPException(
            status_code=401,
            detail="Invalid email/mobile number or password"
        )

    # Verify password
    if not verify_password(
        data.password,
        user.password_hash
    ):
        raise HTTPException(
            status_code=401,
            detail="Invalid email/mobile number or password"
        )

    # Check account status
    if not user.is_active:
        raise HTTPException(
            status_code=403,
            detail="Your account is inactive"
        )

    # Generate access token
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
