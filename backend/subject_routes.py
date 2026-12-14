
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from database import get_db
from models import (
    Subject,
    Course,
    User,
    StudentProfile,
    LecturerSubjectAssignment,
    SubjectSyllabus
)
from security import get_current_user, require_roles

router = APIRouter(
    prefix="/subjects",
    tags=["Subjects"]
)


# =====================================
# HELPER: CHECK LECTURER ASSIGNMENT
# =====================================

def check_lecturer_assignment(db, lecturer_id, subject_id):
    assignment = db.query(LecturerSubjectAssignment).filter(
        LecturerSubjectAssignment.lecturer_id == lecturer_id,
        LecturerSubjectAssignment.subject_id == subject_id
    ).first()

    if not assignment:
        raise HTTPException(
            status_code=403,
            detail="This subject is not assigned to you"
        )


# =====================================
# HELPER: CHECK STUDENT SUBJECT ACCESS
# =====================================

def check_student_subject_access(db, student_id, subject):
    profile = db.query(StudentProfile).filter(
        StudentProfile.user_id == student_id
    ).first()

    if not profile:
        raise HTTPException(
            status_code=404,
            detail="Student profile not found"
        )

    course = db.query(Course).filter(
        Course.name == profile.course
    ).first()

    if not course:
        raise HTTPException(
            status_code=404,
            detail="Student course not found"
        )

    if (
        subject.course_id != course.id
        or subject.semester != profile.semester
        or (
            profile.academic_year is not None
            and subject.academic_year != profile.academic_year
        )
    ):
        raise HTTPException(
            status_code=403,
            detail="This subject is outside your academic profile"
        )


# =====================================
# VIEW SUBJECTS
# =====================================

@router.get("/")
def get_subjects(
    course_id: int = None,
    semester: int = None,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    query = db.query(Subject)

    role = current_user.role.lower()

    if role == "student":

        profile = db.query(StudentProfile).filter(
            StudentProfile.user_id == current_user.id
        ).first()

        if not profile:
            raise HTTPException(
                status_code=404,
                detail="Student profile not found"
            )

        if not profile.course or not profile.semester:
            raise HTTPException(
                status_code=400,
                detail="Please complete your student profile"
            )

        course = db.query(Course).filter(
            Course.name == profile.course
        ).first()

        if not course:
            raise HTTPException(
                status_code=404,
                detail="Student course not found"
            )

        query = query.filter(
            Subject.course_id == course.id,
            Subject.semester == profile.semester
        )

        if profile.academic_year is not None:
            query = query.filter(
                Subject.academic_year == profile.academic_year
            )

    elif role == "lecturer":

        assigned_ids = db.query(
            LecturerSubjectAssignment.subject_id
        ).filter(
            LecturerSubjectAssignment.lecturer_id == current_user.id
        )

        query = query.filter(
            Subject.id.in_(assigned_ids)
        )

    elif role == "admin":

        if course_id is not None:
            query = query.filter(
                Subject.course_id == course_id
            )

        if semester is not None:
            query = query.filter(
                Subject.semester == semester
            )

    else:
        raise HTTPException(
            status_code=403,
            detail="Access denied"
        )

    return query.order_by(Subject.id).all()


# =====================================
# ADD SUBJECT - ADMIN ONLY
# =====================================

@router.post("/")
def add_subject(
    data: dict,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    if not data.get("name"):
        raise HTTPException(
            status_code=400,
            detail="Subject name is required"
        )

    course_id = data.get("course_id")

    if course_id is None:
        raise HTTPException(
            status_code=400,
            detail="Course ID is required"
        )

    course = db.query(Course).filter(
        Course.id == course_id
    ).first()

    if not course:
        raise HTTPException(
            status_code=404,
            detail="Course not found"
        )

    subject = Subject(
        name=data["name"],
        code=data.get("code"),
        course_id=course_id,
        semester=data.get("semester"),
        academic_year=data.get("academic_year"),
        description=data.get("description")
    )

    db.add(subject)
    db.commit()
    db.refresh(subject)

    return {
        "message": "Subject added successfully",
        "subject": subject
    }


# =====================================
# DELETE SUBJECT - ADMIN ONLY
# =====================================

@router.delete("/{subject_id}")
def delete_subject(
    subject_id: int,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    subject = db.query(Subject).filter(
        Subject.id == subject_id
    ).first()

    if not subject:
        raise HTTPException(
            status_code=404,
            detail="Subject not found"
        )

    db.delete(subject)
    db.commit()

    return {
        "message": "Subject deleted successfully"
    }


# =====================================
# VIEW SUBJECT SYLLABUS
# =====================================

@router.get("/{subject_id}/syllabus")
def get_subject_syllabus(
    subject_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    subject = db.query(Subject).filter(
        Subject.id == subject_id
    ).first()

    if not subject:
        raise HTTPException(
            status_code=404,
            detail="Subject not found"
        )

    role = current_user.role.lower()

    if role == "lecturer":
        check_lecturer_assignment(
            db, current_user.id, subject_id
        )

    elif role == "student":
        check_student_subject_access(
            db, current_user.id, subject
        )

    elif role != "admin":
        raise HTTPException(
            status_code=403,
            detail="Access denied"
        )

    return db.query(SubjectSyllabus).filter(
        SubjectSyllabus.subject_id == subject_id
    ).order_by(
        SubjectSyllabus.unit_number
    ).all()


# =====================================
# ADD SYLLABUS UNIT
# =====================================

@router.post("/{subject_id}/syllabus")
def add_syllabus_unit(
    subject_id: int,
    data: dict,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    role = current_user.role.lower()

    if role not in ["admin", "lecturer"]:
        raise HTTPException(
            status_code=403,
            detail="Only Admin and Lecturer can add syllabus"
        )

    subject = db.query(Subject).filter(
        Subject.id == subject_id
    ).first()

    if not subject:
        raise HTTPException(
            status_code=404,
            detail="Subject not found"
        )

    if role == "lecturer":
        check_lecturer_assignment(
            db, current_user.id, subject_id
        )

    unit_number = data.get("unit_number")
    title = data.get("title")

    if not isinstance(unit_number, int) or unit_number < 1:
        raise HTTPException(
            status_code=400,
            detail="Valid unit_number is required"
        )

    if not title:
        raise HTTPException(
            status_code=400,
            detail="Unit title is required"
        )

    existing = db.query(SubjectSyllabus).filter(
        SubjectSyllabus.subject_id == subject_id,
        SubjectSyllabus.unit_number == unit_number
    ).first()

    if existing:
        raise HTTPException(
            status_code=409,
            detail="This unit number already exists"
        )

    syllabus = SubjectSyllabus(
        subject_id=subject_id,
        unit_number=unit_number,
        title=title,
        content=data.get("content"),
        learning_outcomes=data.get("learning_outcomes"),
        created_by=current_user.id
    )

    db.add(syllabus)
    db.commit()
    db.refresh(syllabus)

    return {
        "message": "Syllabus unit added successfully",
        "syllabus": syllabus
    }


# =====================================
# UPDATE SYLLABUS UNIT
# =====================================

@router.put("/syllabus/{syllabus_id}")
def update_syllabus_unit(
    syllabus_id: int,
    data: dict,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    role = current_user.role.lower()

    if role not in ["admin", "lecturer"]:
        raise HTTPException(
            status_code=403,
            detail="Only Admin and Lecturer can update syllabus"
        )

    syllabus = db.query(SubjectSyllabus).filter(
        SubjectSyllabus.id == syllabus_id
    ).first()

    if not syllabus:
        raise HTTPException(
            status_code=404,
            detail="Syllabus unit not found"
        )

    if role == "lecturer":
        check_lecturer_assignment(
            db, current_user.id, syllabus.subject_id
        )

    new_unit_number = data.get(
        "unit_number", syllabus.unit_number
    )

    if not isinstance(new_unit_number, int) or new_unit_number < 1:
        raise HTTPException(
            status_code=400,
            detail="Valid unit_number is required"
        )

    duplicate = db.query(SubjectSyllabus).filter(
        SubjectSyllabus.subject_id == syllabus.subject_id,
        SubjectSyllabus.unit_number == new_unit_number,
        SubjectSyllabus.id != syllabus_id
    ).first()

    if duplicate:
        raise HTTPException(
            status_code=409,
            detail="This unit number already exists"
        )

    if "title" in data:
        if not data["title"]:
            raise HTTPException(
                status_code=400,
                detail="Unit title cannot be empty"
            )
        syllabus.title = data["title"]

    syllabus.unit_number = new_unit_number

    if "content" in data:
        syllabus.content = data["content"]

    if "learning_outcomes" in data:
        syllabus.learning_outcomes = data["learning_outcomes"]

    db.commit()
    db.refresh(syllabus)

    return {
        "message": "Syllabus unit updated successfully",
        "syllabus": syllabus
    }


# =====================================
# DELETE SYLLABUS UNIT
# =====================================

@router.delete("/syllabus/{syllabus_id}")
def delete_syllabus_unit(
    syllabus_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    role = current_user.role.lower()

    if role not in ["admin", "lecturer"]:
        raise HTTPException(
            status_code=403,
            detail="Only Admin and Lecturer can delete syllabus"
        )

    syllabus = db.query(SubjectSyllabus).filter(
        SubjectSyllabus.id == syllabus_id
    ).first()

    if not syllabus:
        raise HTTPException(
            status_code=404,
            detail="Syllabus unit not found"
        )

    if role == "lecturer":
        check_lecturer_assignment(
            db, current_user.id, syllabus.subject_id
        )

    db.delete(syllabus)
    db.commit()

    return {
        "message": "Syllabus unit deleted successfully"
    }
