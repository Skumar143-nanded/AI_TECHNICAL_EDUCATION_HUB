from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy.exc import IntegrityError

from database import get_db
from models import (
    User,
    Branch,
    Course,
    Subject,
    LecturerSubjectAssignment,
    HODBranchAssignment,
)
from security import require_roles, hash_password


router = APIRouter(
    prefix="/hod",
    tags=["HOD Dashboard"]
)


# =====================================================
# COMMON HELPERS
# =====================================================

def get_hod_branch(db: Session, hod: User):
    assignment = db.query(HODBranchAssignment).filter(
        HODBranchAssignment.hod_user_id == hod.id
    ).first()

    if not assignment:
        raise HTTPException(
            status_code=403,
            detail="No branch has been assigned to this HOD. Contact Admin."
        )

    branch = db.query(Branch).filter(
        Branch.id == assignment.branch_id
    ).first()

    if not branch:
        raise HTTPException(
            status_code=404,
            detail="Assigned branch not found"
        )

    return branch


def get_branch_subject_ids(
    db: Session,
    branch_id: int,
    active_only: bool = False
):
    query = (
        db.query(Subject.id)
        .join(Course, Subject.course_id == Course.id)
        .filter(Course.branch_id == branch_id)
    )

    if active_only:
        query = query.filter(Subject.is_active.is_(True))

    return [row[0] for row in query.all()]


def get_branch_subject(
    db: Session,
    branch_id: int,
    subject_id: int,
    active_only: bool = False
):
    query = (
        db.query(Subject)
        .join(Course, Subject.course_id == Course.id)
        .filter(
            Subject.id == subject_id,
            Course.branch_id == branch_id
        )
    )

    if active_only:
        query = query.filter(Subject.is_active.is_(True))

    subject = query.first()

    if not subject:
        raise HTTPException(
            status_code=404,
            detail="Subject not found in your assigned branch"
        )

    return subject


def get_branch_course(
    db: Session,
    branch_id: int,
    course_id: int
):
    course = db.query(Course).filter(
        Course.id == course_id,
        Course.branch_id == branch_id,
        Course.is_active.is_(True)
    ).first()

    if not course:
        raise HTTPException(
            status_code=403,
            detail="You can select only active courses from your branch"
        )

    return course


def get_lecturer(db: Session, lecturer_id: int):
    lecturer = db.query(User).filter(
        User.id == lecturer_id,
        User.role == "lecturer",
        User.is_active.is_(True)
    ).first()

    if not lecturer:
        raise HTTPException(
            status_code=404,
            detail="Active lecturer not found"
        )

    return lecturer


def get_branch_lecturer(
    db: Session,
    branch_id: int,
    lecturer_id: int
):
    lecturer = get_lecturer(db, lecturer_id)

    assignment = (
        db.query(LecturerSubjectAssignment.id)
        .join(
            Subject,
            LecturerSubjectAssignment.subject_id == Subject.id
        )
        .join(Course, Subject.course_id == Course.id)
        .filter(
            LecturerSubjectAssignment.lecturer_id == lecturer.id,
            Course.branch_id == branch_id
        )
        .first()
    )

    if not assignment:
        raise HTTPException(
            status_code=403,
            detail="This lecturer is not assigned to your branch"
        )

    return lecturer


def validate_subject_ids(
    db: Session,
    branch_id: int,
    subject_ids
):
    if not isinstance(subject_ids, list) or not subject_ids:
        raise HTTPException(
            status_code=400,
            detail="Select at least one subject for the lecturer"
        )

    if any(type(item) is not int for item in subject_ids):
        raise HTTPException(
            status_code=400,
            detail="Every subject ID must be an integer"
        )

    subject_ids = list(dict.fromkeys(subject_ids))

    valid_ids = set(
        get_branch_subject_ids(
            db,
            branch_id,
            active_only=True
        )
    )

    invalid_ids = [
        subject_id
        for subject_id in subject_ids
        if subject_id not in valid_ids
    ]

    if invalid_ids:
        raise HTTPException(
            status_code=403,
            detail="You can assign only active subjects from your own branch"
        )

    return subject_ids


def get_lecturer_branch_assignments(
    db: Session,
    lecturer_id: int,
    branch_id: int
):
    return (
        db.query(LecturerSubjectAssignment)
        .join(
            Subject,
            LecturerSubjectAssignment.subject_id == Subject.id
        )
        .join(Course, Subject.course_id == Course.id)
        .filter(
            LecturerSubjectAssignment.lecturer_id == lecturer_id,
            Course.branch_id == branch_id
        )
        .all()
    )


# =====================================================
# HOD PROFILE
# =====================================================

@router.get("/profile")
def hod_profile(
    hod: User = Depends(require_roles("hod")),
    db: Session = Depends(get_db)
):
    branch = get_hod_branch(db, hod)

    return {
        "hod_id": hod.id,
        "name": hod.full_name,
        "email": hod.email,
        "mobile": hod.mobile,
        "role": hod.role,
        "branch_id": branch.id,
        "branch_name": branch.name,
        "branch_code": branch.code,
    }


# =====================================================
# BRANCH COURSES
# =====================================================

@router.get("/courses")
def hod_courses(
    hod: User = Depends(require_roles("hod")),
    db: Session = Depends(get_db)
):
    branch = get_hod_branch(db, hod)

    courses = db.query(Course).filter(
        Course.branch_id == branch.id,
        Course.is_active.is_(True)
    ).order_by(Course.name).all()

    return [
        {
            "course_id": course.id,
            "course_name": course.name,
            "branch_id": branch.id,
        }
        for course in courses
    ]


# =====================================================
# SUBJECT MANAGEMENT
# =====================================================

@router.get("/subjects")
def hod_subjects(
    hod: User = Depends(require_roles("hod")),
    db: Session = Depends(get_db)
):
    branch = get_hod_branch(db, hod)

    subjects = (
        db.query(Subject, Course)
        .join(Course, Subject.course_id == Course.id)
        .filter(Course.branch_id == branch.id)
        .order_by(Course.name, Subject.semester, Subject.name)
        .all()
    )

    return [
        {
            "subject_id": subject.id,
            "subject_name": subject.name,
            "subject_code": subject.code,
            "course_id": course.id,
            "course_name": course.name,
            "branch_id": branch.id,
            "branch_name": branch.name,
            "academic_year": subject.academic_year,
            "semester": subject.semester,
            "description": subject.description,
            "is_active": subject.is_active,
        }
        for subject, course in subjects
    ]


@router.post("/subjects")
def hod_add_subject(
    data: dict,
    hod: User = Depends(require_roles("hod")),
    db: Session = Depends(get_db)
):
    branch = get_hod_branch(db, hod)

    name = data.get("name")
    course_id = data.get("course_id")

    if not isinstance(name, str) or not name.strip():
        raise HTTPException(
            status_code=400,
            detail="Subject name is required"
        )

    if type(course_id) is not int:
        raise HTTPException(
            status_code=400,
            detail="Valid course_id is required"
        )

    course = get_branch_course(db, branch.id, course_id)

    subject = Subject(
        name=name.strip(),
        code=data.get("code"),
        course_id=course.id,
        semester=data.get("semester"),
        academic_year=data.get("academic_year"),
        description=data.get("description"),
        is_active=True
    )

    try:
        db.add(subject)
        db.commit()
        db.refresh(subject)

    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=409,
            detail="Subject could not be added because of duplicate or invalid data"
        )

    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=500,
            detail="Unable to add subject"
        )

    return {
        "message": "Subject added successfully",
        "subject_id": subject.id,
        "subject_name": subject.name,
        "course_id": course.id,
        "branch_id": branch.id,
    }


@router.put("/subjects/{subject_id}")
def hod_update_subject(
    subject_id: int,
    data: dict,
    hod: User = Depends(require_roles("hod")),
    db: Session = Depends(get_db)
):
    branch = get_hod_branch(db, hod)

    subject = get_branch_subject(
        db,
        branch.id,
        subject_id
    )

    if "name" in data:
        name = data["name"]

        if not isinstance(name, str) or not name.strip():
            raise HTTPException(
                status_code=400,
                detail="Subject name cannot be empty"
            )

        subject.name = name.strip()

    if "code" in data:
        subject.code = data["code"]

    if "course_id" in data:
        course_id = data["course_id"]

        if type(course_id) is not int:
            raise HTTPException(
                status_code=400,
                detail="Invalid course_id"
            )

        course = get_branch_course(
            db,
            branch.id,
            course_id
        )
        subject.course_id = course.id

    if "semester" in data:
        subject.semester = data["semester"]

    if "academic_year" in data:
        subject.academic_year = data["academic_year"]

    if "description" in data:
        subject.description = data["description"]

    try:
        db.commit()
        db.refresh(subject)

    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=409,
            detail="Subject update conflicts with existing data"
        )

    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=500,
            detail="Unable to update subject"
        )

    return {
        "message": "Subject updated successfully",
        "subject_id": subject.id,
        "subject_name": subject.name,
        "is_active": subject.is_active,
    }


@router.delete("/subjects/{subject_id}")
def hod_archive_subject(
    subject_id: int,
    hod: User = Depends(require_roles("hod")),
    db: Session = Depends(get_db)
):
    branch = get_hod_branch(db, hod)

    subject = get_branch_subject(
        db,
        branch.id,
        subject_id
    )

    if not subject.is_active:
        raise HTTPException(
            status_code=409,
            detail="Subject is already archived"
        )

    # Soft delete only.
    # Academic content and assignments are preserved.
    subject.is_active = False

    try:
        db.commit()

    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=500,
            detail="Unable to archive subject"
        )

    return {
        "message": "Subject archived successfully",
        "subject_id": subject.id,
        "is_active": False,
        "records_preserved": True,
    }


# =====================================================
# LECTURER MANAGEMENT
# =====================================================

@router.get("/lecturers")
def hod_lecturers(
    hod: User = Depends(require_roles("hod")),
    db: Session = Depends(get_db)
):
    branch = get_hod_branch(db, hod)

    # Return only lecturers assigned to this HOD's branch.
    lecturers = (
        db.query(User)
        .join(
            LecturerSubjectAssignment,
            LecturerSubjectAssignment.lecturer_id == User.id
        )
        .join(
            Subject,
            LecturerSubjectAssignment.subject_id == Subject.id
        )
        .join(Course, Subject.course_id == Course.id)
        .filter(
            User.role == "lecturer",
            User.is_active.is_(True),
            Course.branch_id == branch.id
        )
        .distinct()
        .order_by(User.full_name)
        .all()
    )

    result = []

    for lecturer in lecturers:
        assignments = get_lecturer_branch_assignments(
            db,
            lecturer.id,
            branch.id
        )

        result.append({
            "lecturer_id": lecturer.id,
            "name": lecturer.full_name,
            "email": lecturer.email,
            "mobile": lecturer.mobile,
            "is_active": lecturer.is_active,
            "assigned_subject_count": len(assignments),
            "subject_ids": [
                item.subject_id for item in assignments
            ],
        })

    return result


@router.post("/lecturers")
def hod_add_lecturer(
    data: dict,
    hod: User = Depends(require_roles("hod")),
    db: Session = Depends(get_db)
):
    branch = get_hod_branch(db, hod)

    full_name = data.get("full_name")
    email = data.get("email")
    mobile = data.get("mobile")
    password = data.get("password")
    subject_ids = data.get("subject_ids")

    if not isinstance(full_name, str) or not full_name.strip():
        raise HTTPException(
            status_code=400,
            detail="Lecturer full name is required"
        )

    if not isinstance(email, str) or not email.strip():
        raise HTTPException(
            status_code=400,
            detail="Lecturer email is required"
        )

    if not isinstance(mobile, str) or not mobile.strip():
        raise HTTPException(
            status_code=400,
            detail="Lecturer mobile number is required"
        )

    if not isinstance(password, str) or not password:
        raise HTTPException(
            status_code=400,
            detail="Password is required"
        )

    email = email.strip().lower()
    mobile = mobile.strip()

    subject_ids = validate_subject_ids(
        db,
        branch.id,
        subject_ids
    )

    existing_email = db.query(User).filter(
        User.email == email
    ).first()

    if existing_email:
        raise HTTPException(
            status_code=409,
            detail="Email already registered"
        )

    existing_mobile = db.query(User).filter(
        User.mobile == mobile
    ).first()

    if existing_mobile:
        raise HTTPException(
            status_code=409,
            detail="Mobile number already registered"
        )

    lecturer = User(
        full_name=full_name.strip(),
        email=email,
        mobile=mobile,
        password_hash=hash_password(password),
        role="lecturer",
        is_active=True
    )

    try:
        db.add(lecturer)
        db.flush()

        for subject_id in subject_ids:
            db.add(
                LecturerSubjectAssignment(
                    lecturer_id=lecturer.id,
                    subject_id=subject_id,
                    assigned_by=hod.id
                )
            )

        db.commit()
        db.refresh(lecturer)

    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=409,
            detail="Lecturer email or mobile number already exists"
        )

    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=500,
            detail="Unable to register lecturer"
        )

    return {
        "message": "Lecturer registered and subjects assigned successfully",
        "lecturer_id": lecturer.id,
        "name": lecturer.full_name,
        "email": lecturer.email,
        "branch_id": branch.id,
        "subject_ids": subject_ids,
    }


@router.put("/lecturers/{lecturer_id}")
def hod_update_lecturer(
    lecturer_id: int,
    data: dict,
    hod: User = Depends(require_roles("hod")),
    db: Session = Depends(get_db)
):
    branch = get_hod_branch(db, hod)

    lecturer = get_branch_lecturer(
        db,
        branch.id,
        lecturer_id
    )

    if "full_name" in data:
        full_name = data["full_name"]

        if not isinstance(full_name, str) or not full_name.strip():
            raise HTTPException(
                status_code=400,
                detail="Lecturer name cannot be empty"
            )

        lecturer.full_name = full_name.strip()

    if "email" in data:
        email = data["email"]

        if not isinstance(email, str) or not email.strip():
            raise HTTPException(
                status_code=400,
                detail="Valid email is required"
            )

        email = email.strip().lower()

        duplicate = db.query(User).filter(
            User.email == email,
            User.id != lecturer.id
        ).first()

        if duplicate:
            raise HTTPException(
                status_code=409,
                detail="Email already registered"
            )

        lecturer.email = email

    if "mobile" in data:
        mobile = data["mobile"]

        if not isinstance(mobile, str) or not mobile.strip():
            raise HTTPException(
                status_code=400,
                detail="Valid mobile number is required"
            )

        mobile = mobile.strip()

        duplicate = db.query(User).filter(
            User.mobile == mobile,
            User.id != lecturer.id
        ).first()

        if duplicate:
            raise HTTPException(
                status_code=409,
                detail="Mobile number already registered"
            )

        lecturer.mobile = mobile

    try:
        db.commit()
        db.refresh(lecturer)

    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=409,
            detail="Email or mobile number already exists"
        )

    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=500,
            detail="Unable to update lecturer"
        )

    return {
        "message": "Lecturer updated successfully",
        "lecturer_id": lecturer.id,
        "name": lecturer.full_name,
        "email": lecturer.email,
        "mobile": lecturer.mobile,
    }


@router.delete("/lecturers/{lecturer_id}")
def hod_remove_lecturer(
    lecturer_id: int,
    hod: User = Depends(require_roles("hod")),
    db: Session = Depends(get_db)
):
    branch = get_hod_branch(db, hod)

    lecturer = get_branch_lecturer(
        db,
        branch.id,
        lecturer_id
    )

    assignments = get_lecturer_branch_assignments(
        db,
        lecturer.id,
        branch.id
    )

    if not assignments:
        raise HTTPException(
            status_code=404,
            detail="No lecturer assignments found in your branch"
        )

    try:
        # Remove only this branch's assignments.
        # Do not delete or deactivate the lecturer account.
        for assignment in assignments:
            db.delete(assignment)

        db.commit()

    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=500,
            detail="Unable to remove lecturer from this branch"
        )

    return {
        "message": "Lecturer removed from your branch successfully",
        "lecturer_id": lecturer.id,
        "account_preserved": True,
        "other_branch_assignments_preserved": True,
    }


# =====================================================
# LECTURER SUBJECT ASSIGNMENT
# =====================================================

@router.get("/lecturers/{lecturer_id}/subjects")
def hod_lecturer_subjects(
    lecturer_id: int,
    hod: User = Depends(require_roles("hod")),
    db: Session = Depends(get_db)
):
    branch = get_hod_branch(db, hod)

    lecturer = get_branch_lecturer(
        db,
        branch.id,
        lecturer_id
    )

    assignments = (
        db.query(LecturerSubjectAssignment, Subject, Course)
        .join(
            Subject,
            LecturerSubjectAssignment.subject_id == Subject.id
        )
        .join(Course, Subject.course_id == Course.id)
        .filter(
            LecturerSubjectAssignment.lecturer_id == lecturer.id,
            Course.branch_id == branch.id
        )
        .order_by(Course.name, Subject.name)
        .all()
    )

    return {
        "lecturer_id": lecturer.id,
        "lecturer_name": lecturer.full_name,
        "branch_id": branch.id,
        "branch_name": branch.name,
        "subjects": [
            {
                "assignment_id": assignment.id,
                "subject_id": subject.id,
                "subject_name": subject.name,
                "subject_code": subject.code,
                "course_id": course.id,
                "course_name": course.name,
                "branch_name": branch.name,
                "academic_year": subject.academic_year,
                "semester": subject.semester,
                "is_active": subject.is_active,
            }
            for assignment, subject, course in assignments
        ],
        "available_subject_ids": get_branch_subject_ids(
            db,
            branch.id,
            active_only=True
        ),
    }


@router.put("/lecturers/{lecturer_id}/subjects")
def assign_lecturer_subjects(
    lecturer_id: int,
    data: dict,
    hod: User = Depends(require_roles("hod")),
    db: Session = Depends(get_db)
):
    branch = get_hod_branch(db, hod)

    lecturer = get_branch_lecturer(
        db,
        branch.id,
        lecturer_id
    )

    subject_ids = data.get("subject_ids")

    if not isinstance(subject_ids, list):
        raise HTTPException(
            status_code=400,
            detail="subject_ids must be a list"
        )

    # An empty list is allowed here to remove all assignments
    # from this branch, while retaining the lecturer account.
    if any(type(item) is not int for item in subject_ids):
        raise HTTPException(
            status_code=400,
            detail="Every subject ID must be an integer"
        )

    subject_ids = list(dict.fromkeys(subject_ids))

    valid_ids = set(
        get_branch_subject_ids(
            db,
            branch.id,
            active_only=True
        )
    )

    invalid_ids = [
        subject_id
        for subject_id in subject_ids
        if subject_id not in valid_ids
    ]

    if invalid_ids:
        raise HTTPException(
            status_code=403,
            detail="You can assign only active subjects from your own branch"
        )

    try:
        existing = get_lecturer_branch_assignments(
            db,
            lecturer.id,
            branch.id
        )

        for assignment in existing:
            db.delete(assignment)

        for subject_id in subject_ids:
            db.add(
                LecturerSubjectAssignment(
                    lecturer_id=lecturer.id,
                    subject_id=subject_id,
                    assigned_by=hod.id
                )
            )

        db.commit()

    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=500,
            detail="Unable to update lecturer subject assignments"
        )

    return {
        "message": "Lecturer subjects updated successfully",
        "lecturer_id": lecturer.id,
        "branch_id": branch.id,
        "subject_ids": subject_ids,
    }


@router.delete("/lecturers/{lecturer_id}/subjects/{subject_id}")
def remove_lecturer_subject(
    lecturer_id: int,
    subject_id: int,
    hod: User = Depends(require_roles("hod")),
    db: Session = Depends(get_db)
):
    branch = get_hod_branch(db, hod)

    lecturer = get_branch_lecturer(
        db,
        branch.id,
        lecturer_id
    )

    subject = get_branch_subject(
        db,
        branch.id,
        subject_id
    )

    assignment = db.query(LecturerSubjectAssignment).filter(
        LecturerSubjectAssignment.lecturer_id == lecturer.id,
        LecturerSubjectAssignment.subject_id == subject.id
    ).first()

    if not assignment:
        raise HTTPException(
            status_code=404,
            detail="Subject assignment not found"
        )

    try:
        db.delete(assignment)
        db.commit()

    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=500,
            detail="Unable to remove subject assignment"
        )

    return {
        "message": "Subject assignment removed successfully",
        "lecturer_id": lecturer.id,
        "subject_id": subject.id,
        "branch_id": branch.id,
    }