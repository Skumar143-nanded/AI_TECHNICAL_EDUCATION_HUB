
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from datetime import datetime, timedelta
import logging

from database import get_db
from models import (
    User,
    StudentProfile,
    PasswordResetOTP,
    LecturerSubjectAssignment,
    Subject,
    Course,
    Branch,
    Program,
    HODBranchAssignment
)

from schemas import (
    ForgotPasswordRequest,
    VerifyOTPRequest,
    ResetPasswordRequest
)

from security import (
    hash_password,
    verify_password,
    require_roles,
    generate_otp,
    hash_otp,
    verify_otp
)

from email_service import send_otp_email


logger = logging.getLogger(__name__)

router = APIRouter(
    prefix="/admin",
    tags=["Admin Dashboard"]
)

# =====================================
# ADMIN - GET ALL ACTIVE PROGRAMS
# =====================================

@router.get("/programs")
def get_active_programs(
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    programs = (
        db.query(Program)
        .filter(Program.is_active == True)
        .order_by(Program.name)
        .all()
    )

    return [
        {
            "id": program.id,
            "name": program.name,
            "code": program.code,
            "description": program.description
        }
        for program in programs
    ]


# =====================================
# ADMIN DASHBOARD
# =====================================

@router.get("/dashboard")
def admin_dashboard(
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    total_users = db.query(User).count()

    total_students = db.query(User).filter(
        User.role == "student"
    ).count()

    total_lecturers = db.query(User).filter(
        User.role == "lecturer"
    ).count()

    total_admins = db.query(User).filter(
        User.role == "admin"
    ).count()

    return {
        "message": "Welcome to Admin Dashboard",
        "admin_name": admin.full_name,
        "total_users": total_users,
        "total_students": total_students,
        "total_lecturers": total_lecturers,
        "total_admins": total_admins
    }


# =====================================
# VIEW ALL USERS
# =====================================

@router.get("/users")
def get_all_users(
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    users = db.query(User).all()

    return [
        {
            "id": user.id,
            "name": user.full_name,
            "email": user.email,
            "role": user.role,
            "active": user.is_active
        }
        for user in users
    ]


# =====================================
# ACTIVATE / DEACTIVATE USER
# =====================================

@router.put("/users/{user_id}/status")
def update_user_status(
    user_id: int,
    data: dict,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    user = db.query(User).filter(
        User.id == user_id
    ).first()

    if not user:
        raise HTTPException(
            status_code=404,
            detail="User not found"
        )

    if "is_active" not in data or not isinstance(
        data["is_active"], bool
    ):
        raise HTTPException(
            status_code=400,
            detail="is_active must be true or false"
        )

    user.is_active = data["is_active"]
    db.commit()

    return {
        "message": "User status updated",
        "user_id": user.id,
        "is_active": user.is_active
    }


# =====================================
# FORGOT PASSWORD - SEND OTP
# =====================================

@router.post("/forgot-password")
def forgot_password(
    data: ForgotPasswordRequest,
    db: Session = Depends(get_db)
):
    message = {
        "message": "If the registered account is eligible, an OTP will be sent to your email."
    }

    user = db.query(User).filter(
        User.email == data.email
    ).first()

    if not user or not user.is_active:
        return message

    now = datetime.utcnow()

    recent_otp = db.query(PasswordResetOTP).filter(
        PasswordResetOTP.user_id == user.id,
        PasswordResetOTP.created_at >= now - timedelta(minutes=1)
    ).first()

    if recent_otp:
        return message

    try:
        db.query(PasswordResetOTP).filter(
            PasswordResetOTP.user_id == user.id,
            PasswordResetOTP.used_at.is_(None)
        ).update(
            {PasswordResetOTP.used_at: now},
            synchronize_session=False
        )

        otp = generate_otp()

        otp_record = PasswordResetOTP(
            user_id=user.id,
            otp_hash=hash_otp(otp),
            expires_at=now + timedelta(minutes=5),
            attempts=0
        )

        db.add(otp_record)
        db.commit()

        try:
            send_otp_email(user.email, otp)

        except Exception:
            logger.exception("Password reset email delivery failed")

            otp_record.used_at = datetime.utcnow()
            db.commit()

            return message

        return message

    except Exception:
        db.rollback()
        logger.exception("Forgot password request failed")
        return message


# =====================================
# VERIFY OTP
# =====================================

@router.post("/verify-otp")
def verify_reset_otp(
    data: VerifyOTPRequest,
    db: Session = Depends(get_db)
):
    user = db.query(User).filter(
        User.email == data.email
    ).first()

    if not user:
        raise HTTPException(
            status_code=400,
            detail="Invalid or expired OTP"
        )

    otp_record = db.query(PasswordResetOTP).filter(
        PasswordResetOTP.user_id == user.id,
        PasswordResetOTP.used_at.is_(None)
    ).order_by(
        PasswordResetOTP.created_at.desc()
    ).first()

    if (
        not otp_record
        or otp_record.expires_at < datetime.utcnow()
        or otp_record.attempts >= 5
    ):
        raise HTTPException(
            status_code=400,
            detail="Invalid or expired OTP"
        )

    if not verify_otp(data.otp, otp_record.otp_hash):
        otp_record.attempts += 1
        db.commit()

        raise HTTPException(
            status_code=400,
            detail="Invalid or expired OTP"
        )

    return {
        "message": "OTP verified successfully"
    }


# =====================================
# RESET PASSWORD
# =====================================

@router.post("/reset-password")
def reset_password(
    data: ResetPasswordRequest,
    db: Session = Depends(get_db)
):
    if data.new_password != data.confirm_password:
        raise HTTPException(
            status_code=400,
            detail="Passwords do not match"
        )

    user = db.query(User).filter(
        User.email == data.email
    ).first()

    if not user:
        raise HTTPException(
            status_code=400,
            detail="Invalid or expired OTP"
        )

    otp_record = db.query(PasswordResetOTP).filter(
        PasswordResetOTP.user_id == user.id,
        PasswordResetOTP.used_at.is_(None)
    ).order_by(
        PasswordResetOTP.created_at.desc()
    ).first()

    if (
        not otp_record
        or otp_record.expires_at < datetime.utcnow()
        or otp_record.attempts >= 5
        or not verify_otp(data.otp, otp_record.otp_hash)
    ):
        if otp_record and otp_record.attempts < 5:
            otp_record.attempts += 1
            db.commit()

        raise HTTPException(
            status_code=400,
            detail="Invalid or expired OTP"
        )

    try:
        user.password_hash = hash_password(data.new_password)
        otp_record.used_at = datetime.utcnow()

        db.commit()

        return {
            "message": "Password reset successfully"
        }

    except Exception:
        db.rollback()

        raise HTTPException(
            status_code=500,
            detail="Password reset failed"
        )


# =====================================
# ADMIN - REGISTER LECTURER
# =====================================

@router.post("/lecturers")
def add_lecturer(
    data: dict,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    full_name = data.get("full_name")
    email = data.get("email")
    mobile = data.get("mobile")
    password = data.get("password")

    if not all([full_name, email, mobile, password]):
        raise HTTPException(
            status_code=400,
            detail="All fields are required"
        )

    existing_user = db.query(User).filter(
        User.email == email
    ).first()

    if existing_user:
        raise HTTPException(
            status_code=400,
            detail="Email already registered"
        )

    try:
        lecturer = User(
            full_name=full_name,
            email=email,
            mobile=mobile,
            password_hash=hash_password(password),
            role="lecturer",
            is_active=True
        )

        db.add(lecturer)
        db.commit()
        db.refresh(lecturer)

        return {
            "message": "Lecturer registered successfully",
            "lecturer_id": lecturer.id,
            "name": lecturer.full_name,
            "email": lecturer.email,
            "role": lecturer.role
        }

    except Exception:
        db.rollback()
        logger.exception("LECTURER REGISTRATION ERROR")

        raise HTTPException(
            status_code=500,
            detail="Lecturer registration failed"
        )


# =====================================
# ADMIN - VIEW ALL LECTURERS
# =====================================

@router.get("/lecturers")
def get_all_lecturers(
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    lecturers = db.query(User).filter(
        User.role == "lecturer"
    ).order_by(User.full_name).all()

    result = []

    for lecturer in lecturers:
        assignments = db.query(
            LecturerSubjectAssignment
        ).filter(
            LecturerSubjectAssignment.lecturer_id == lecturer.id
        ).all()

        result.append({
            "lecturer_id": lecturer.id,
            "name": lecturer.full_name,
            "email": lecturer.email,
            "mobile": lecturer.mobile,
            "is_active": lecturer.is_active,
            "assigned_subject_count": len(assignments),
            "subject_ids": [
                assignment.subject_id
                for assignment in assignments
            ]
        })

    return result


# =====================================
# ADMIN - VIEW ALL SUBJECTS
# =====================================

@router.get("/subjects")
def get_all_subjects_for_assignment(
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    subjects = (
        db.query(Subject, Course, Branch, Program)
        .join(Course, Subject.course_id == Course.id)
        .join(Branch, Course.branch_id == Branch.id)
        .join(Program, Branch.program_id == Program.id)
        .filter(
            Subject.is_active == True,
            Course.is_active == True,
            Branch.is_active == True,
            Program.is_active == True
        )
        .order_by(
            Program.name,
            Branch.name,
            Course.name,
            Subject.semester,
            Subject.name
        )
        .all()
    )

    return [
        {
            "subject_id": subject.id,
            "subject_name": subject.name,
            "subject_code": subject.code,

            "program_id": program.id,
            "program_name": program.name,

            "branch_id": branch.id,
            "branch_name": branch.name,

            "course_id": course.id,
            "course_name": course.name,

            "academic_year": subject.academic_year,
            "semester": subject.semester
        }
        for subject, course, branch, program in subjects
    ]
# =====================================
# ADMIN - VIEW LECTURER ASSIGNED SUBJECTS
# =====================================

@router.get("/lecturers/{lecturer_id}/subjects")
def get_lecturer_subjects(
    lecturer_id: int,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    lecturer = db.query(User).filter(
        User.id == lecturer_id,
        User.role == "lecturer"
    ).first()

    if not lecturer:
        raise HTTPException(
            status_code=404,
            detail="Lecturer not found"
        )

    assignments = (
        db.query(LecturerSubjectAssignment, Subject, Course, Branch)
        .join(
            Subject,
            LecturerSubjectAssignment.subject_id == Subject.id
        )
        .join(Course, Subject.course_id == Course.id)
        .join(Branch, Course.branch_id == Branch.id)
        .filter(
            LecturerSubjectAssignment.lecturer_id == lecturer_id
        )
        .order_by(
            Branch.name,
            Course.name,
            Subject.academic_year,
            Subject.semester,
            Subject.name
        )
        .all()
    )

    return [
        {
            "assignment_id": assignment.id,
            "subject_id": subject.id,
            "subject_name": subject.name,
            "subject_code": subject.code,
            "course_name": course.name,
            "branch_name": branch.name,
            "academic_year": subject.academic_year,
            "semester": subject.semester
        }
        for assignment, subject, course, branch in assignments
    ]


# =====================================
# ADMIN - ASSIGN / REPLACE SUBJECTS
# =====================================

@router.put("/lecturers/{lecturer_id}/subjects")
def assign_subjects_to_lecturer(
    lecturer_id: int,
    data: dict,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    lecturer = db.query(User).filter(
        User.id == lecturer_id,
        User.role == "lecturer"
    ).first()

    if not lecturer:
        raise HTTPException(
            status_code=404,
            detail="Lecturer not found"
        )

    subject_ids = data.get("subject_ids")

    if not isinstance(subject_ids, list):
        raise HTTPException(
            status_code=400,
            detail="subject_ids must be a list"
        )

    if any(
        not isinstance(subject_id, int) or isinstance(subject_id, bool)
        for subject_id in subject_ids
    ):
        raise HTTPException(
            status_code=400,
            detail="Every subject ID must be an integer"
        )

    # Remove duplicate IDs
    subject_ids = list(dict.fromkeys(subject_ids))

    existing_subjects = db.query(Subject.id).filter(
        Subject.id.in_(subject_ids)
    ).all() if subject_ids else []

    existing_ids = {row[0] for row in existing_subjects}

    invalid_ids = [
        subject_id
        for subject_id in subject_ids
        if subject_id not in existing_ids
    ]

    if invalid_ids:
        raise HTTPException(
            status_code=400,
            detail={
                "message": "Some subject IDs do not exist",
                "invalid_subject_ids": invalid_ids
            }
        )

    try:
        # Replace previous assignments
        db.query(LecturerSubjectAssignment).filter(
            LecturerSubjectAssignment.lecturer_id == lecturer_id
        ).delete(synchronize_session=False)

        for subject_id in subject_ids:
            assignment = LecturerSubjectAssignment(
                lecturer_id=lecturer_id,
                subject_id=subject_id,
                assigned_by=admin.id
            )
            db.add(assignment)

        db.commit()

        return {
            "message": "Lecturer subjects assigned successfully",
            "lecturer_id": lecturer_id,
            "assigned_subject_ids": subject_ids,
            "assigned_subject_count": len(subject_ids)
        }

    except Exception:
        db.rollback()
        logger.exception("LECTURER SUBJECT ASSIGNMENT ERROR")

        raise HTTPException(
            status_code=500,
            detail="Subject assignment failed"
        )


# =====================================
# ADMIN - REMOVE ONE SUBJECT
# =====================================

@router.delete("/lecturers/{lecturer_id}/subjects/{subject_id}")
def remove_lecturer_subject(
    lecturer_id: int,
    subject_id: int,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    lecturer = db.query(User).filter(
        User.id == lecturer_id,
        User.role == "lecturer"
    ).first()

    if not lecturer:
        raise HTTPException(
            status_code=404,
            detail="Lecturer not found"
        )

    assignment = db.query(
        LecturerSubjectAssignment
    ).filter(
        LecturerSubjectAssignment.lecturer_id == lecturer_id,
        LecturerSubjectAssignment.subject_id == subject_id
    ).first()

    if not assignment:
        raise HTTPException(
            status_code=404,
            detail="Subject assignment not found"
        )

    try:
        db.delete(assignment)
        db.commit()

        return {
            "message": "Subject removed from lecturer successfully",
            "lecturer_id": lecturer_id,
            "subject_id": subject_id
        }

    except Exception:
        db.rollback()
        logger.exception("REMOVE SUBJECT ASSIGNMENT ERROR")

        raise HTTPException(
            status_code=500,
            detail="Unable to remove subject assignment"
        )


# =====================================
# ADMIN - HOD MANAGEMENT
# One HOD = One Branch
# One Branch = One HOD
# =====================================

@router.post("/hods")
def register_hod(
    data: dict,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    full_name = str(data.get("full_name", "")).strip()
    email = str(data.get("email", "")).strip().lower()
    mobile = str(data.get("mobile") or "").strip() or None
    password = data.get("password")

    if not full_name or not email or not password:
        raise HTTPException(
            status_code=400,
            detail="Full name, email and password are required"
        )

    if len(full_name) < 2 or len(full_name) > 120:
        raise HTTPException(status_code=400, detail="Invalid full name")

    if "@" not in email or len(email) > 180:
        raise HTTPException(status_code=400, detail="Invalid email address")

    if not isinstance(password, str) or len(password) < 8 or len(password) > 128:
        raise HTTPException(
            status_code=400,
            detail="Password must contain 8 to 128 characters"
        )

    if mobile and len(mobile) > 20:
        raise HTTPException(status_code=400, detail="Invalid mobile number")

    existing_email = db.query(User).filter(
        User.email.ilike(email)
    ).first()

    if existing_email:
        raise HTTPException(status_code=409, detail="Email already registered")

    if mobile:
        existing_mobile = db.query(User).filter(
            User.mobile == mobile
        ).first()

        if existing_mobile:
            raise HTTPException(
                status_code=409,
                detail="Mobile number already registered"
            )

    hod = User(
        full_name=full_name,
        email=email,
        mobile=mobile,
        password_hash=hash_password(password),
        role="hod",
        is_active=True
    )

    try:
        db.add(hod)
        db.commit()
        db.refresh(hod)
    except Exception:
        db.rollback()
        logger.exception("HOD REGISTRATION ERROR")
        raise HTTPException(
            status_code=500,
            detail="HOD registration failed"
        )

    return {
        "message": "HOD registered successfully. Assign a branch to activate branch-level access.",
        "hod_id": hod.id,
        "name": hod.full_name,
        "email": hod.email,
        "mobile": hod.mobile,
        "role": hod.role,
        "branch": None
    }


@router.get("/hods")
def get_all_hods(
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    hods = db.query(User).filter(
        User.role == "hod"
    ).order_by(User.full_name).all()

    result = []

    for hod in hods:
        assignment = db.query(HODBranchAssignment).filter(
            HODBranchAssignment.hod_user_id == hod.id
        ).first()

        branch = db.query(Branch).filter(
            Branch.id == assignment.branch_id
        ).first() if assignment else None

        result.append({
            "hod_id": hod.id,
            "name": hod.full_name,
            "email": hod.email,
            "mobile": hod.mobile,
            "is_active": hod.is_active,
            "branch_id": branch.id if branch else None,
            "branch_name": branch.name if branch else None,
            "assigned_at": assignment.assigned_at.isoformat() if assignment else None
        })

    return result


@router.put("/hods/{hod_id}/branch")
def assign_branch_to_hod(
    hod_id: int,
    data: dict,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    hod = db.query(User).filter(
        User.id == hod_id,
        User.role == "hod"
    ).first()

    if not hod:
        raise HTTPException(status_code=404, detail="HOD not found")

    if not hod.is_active:
        raise HTTPException(status_code=400, detail="HOD account is inactive")

    try:
        branch_id = int(data.get("branch_id"))
    except (TypeError, ValueError):
        raise HTTPException(status_code=400, detail="Valid branch_id is required")

    branch = db.query(Branch).filter(
        Branch.id == branch_id
    ).first()

    if not branch:
        raise HTTPException(status_code=404, detail="Branch not found")

    occupied = db.query(HODBranchAssignment).filter(
        HODBranchAssignment.branch_id == branch_id,
        HODBranchAssignment.hod_user_id != hod_id
    ).first()

    if occupied:
        raise HTTPException(
            status_code=409,
            detail="This branch is already assigned to another HOD"
        )

    assignment = db.query(HODBranchAssignment).filter(
        HODBranchAssignment.hod_user_id == hod_id
    ).first()

    try:
        if assignment:
            assignment.branch_id = branch_id
            assignment.assigned_by = admin.id
            assignment.assigned_at = datetime.utcnow()
            message = "HOD branch assignment updated successfully"
        else:
            assignment = HODBranchAssignment(
                hod_user_id=hod_id,
                branch_id=branch_id,
                assigned_by=admin.id,
                assigned_at=datetime.utcnow()
            )
            db.add(assignment)
            message = "Branch assigned to HOD successfully"

        db.commit()
        db.refresh(assignment)

    except Exception:
        db.rollback()
        logger.exception("HOD BRANCH ASSIGNMENT ERROR")
        raise HTTPException(
            status_code=500,
            detail="HOD branch assignment failed"
        )

    return {
        "message": message,
        "hod_id": hod.id,
        "hod_name": hod.full_name,
        "branch_id": branch.id,
        "branch_name": branch.name,
        "assigned_by": admin.id,
        "assigned_at": assignment.assigned_at.isoformat()
    }


@router.get("/hods/{hod_id}")
def get_hod_details(
    hod_id: int,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    hod = db.query(User).filter(
        User.id == hod_id,
        User.role == "hod"
    ).first()

    if not hod:
        raise HTTPException(status_code=404, detail="HOD not found")

    assignment = db.query(HODBranchAssignment).filter(
        HODBranchAssignment.hod_user_id == hod.id
    ).first()

    branch = db.query(Branch).filter(
        Branch.id == assignment.branch_id
    ).first() if assignment else None

    return {
        "hod_id": hod.id,
        "name": hod.full_name,
        "email": hod.email,
        "mobile": hod.mobile,
        "is_active": hod.is_active,
        "branch_id": branch.id if branch else None,
        "branch_name": branch.name if branch else None,
        "assigned_at": assignment.assigned_at.isoformat() if assignment else None
    }
