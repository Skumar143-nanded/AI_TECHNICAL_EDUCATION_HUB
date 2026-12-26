
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from database import get_db
from models import (
    Practical,
    User,
    StudentProfile,
    Subject,
    Course,
    Branch,
    StudentModuleProgress,
    LecturerSubjectAssignment,
    HODBranchAssignment
)
from security import get_current_user, require_roles

router = APIRouter(
    prefix="/practicals",
    tags=["Practical Manuals"]
)


# =====================================
# GET LECTURER ASSIGNED SUBJECT IDS
# =====================================

def get_lecturer_subject_ids(lecturer_id: int, db: Session):
    rows = db.query(
        LecturerSubjectAssignment.subject_id
    ).filter(
        LecturerSubjectAssignment.lecturer_id == lecturer_id
    ).all()

    return [row[0] for row in rows]


# =====================================
# CHECK LECTURER SUBJECT ACCESS
# =====================================

def check_lecturer_subject_access(
    lecturer_id: int,
    subject_id: int,
    db: Session
):
    assignment = db.query(
        LecturerSubjectAssignment
    ).filter(
        LecturerSubjectAssignment.lecturer_id == lecturer_id,
        LecturerSubjectAssignment.subject_id == subject_id
    ).first()

    if not assignment:
        raise HTTPException(
            status_code=403,
            detail="This subject is not assigned to you"
        )


# =====================================
# HOD BRANCH ACCESS
# =====================================

def get_hod_branch_id(hod_id: int, db: Session):
    assignment = db.query(HODBranchAssignment).filter(
        HODBranchAssignment.hod_user_id == hod_id
    ).first()

    if not assignment:
        raise HTTPException(
            status_code=403,
            detail="No branch is assigned to this HOD"
        )

    return assignment.branch_id


def check_hod_subject_access(hod_id: int, subject_id: int, db: Session):
    branch_id = get_hod_branch_id(hod_id, db)

    subject = db.query(Subject).join(
        Course, Subject.course_id == Course.id
    ).filter(
        Subject.id == subject_id,
        Course.branch_id == branch_id
    ).first()

    if not subject:
        raise HTTPException(
            status_code=403,
            detail="This subject is outside your assigned branch"
        )

    return subject


def resolve_hod_practical_subject(practical: Practical, hod_id: int, db: Session):
    if practical.subject_id is None:
        raise HTTPException(
            status_code=403,
            detail="This old practical has no subject mapping. Admin must correct it."
        )

    return check_hod_subject_access(
        hod_id,
        practical.subject_id,
        db
    )


# =====================================
# RESOLVE OLD PRACTICAL SUBJECT
# =====================================

def resolve_practical_subject(
    practical: Practical,
    lecturer_id: int,
    db: Session
):
    assigned_ids = get_lecturer_subject_ids(
        lecturer_id,
        db
    )

    if not assigned_ids:
        raise HTTPException(
            status_code=403,
            detail="No subjects are assigned to you"
        )

    # Existing subject mapping
    if practical.subject_id is not None:

        if practical.subject_id not in assigned_ids:
            raise HTTPException(
                status_code=403,
                detail="This practical does not belong to your assigned subjects"
            )

        subject = db.query(Subject).filter(
            Subject.id == practical.subject_id
        ).first()

        if not subject:
            raise HTTPException(
                status_code=404,
                detail="Mapped subject not found"
            )

        return subject

    # Legacy practical without subject_id
    if not practical.subject_name:
        raise HTTPException(
            status_code=403,
            detail="This old practical has no subject mapping"
        )

    matching_subjects = db.query(Subject).filter(
        Subject.id.in_(assigned_ids),
        Subject.name == practical.subject_name
    ).all()

    if len(matching_subjects) == 0:
        raise HTTPException(
            status_code=403,
            detail="This practical is not mapped to your assigned subjects"
        )

    if len(matching_subjects) > 1:
        raise HTTPException(
            status_code=403,
            detail="Subject mapping is ambiguous. Admin must correct this practical."
        )

    return matching_subjects[0]


# =====================================
# VIEW PRACTICALS
# =====================================

@router.get("/")
def get_practicals(
    branch_id: int = None,
    course_id: int = None,
    academic_year: int = None,
    semester: int = None,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):

    query = (
        db.query(Practical)
        .join(Subject, Practical.subject_id == Subject.id)
        .join(Course, Subject.course_id == Course.id)
        .outerjoin(Branch, Course.branch_id == Branch.id)
    )

    # STUDENT FILTER
    if current_user.role == "student":

        profile = db.query(StudentProfile).filter(
            StudentProfile.user_id == current_user.id
        ).first()

        if not profile:
            raise HTTPException(
                status_code=404,
                detail="Student profile not found"
            )

        if not all([
            profile.branch,
            profile.course,
            profile.academic_year,
            profile.semester
        ]):
            raise HTTPException(
                status_code=400,
                detail="Complete your academic profile first"
            )

        query = query.filter(
            Course.name == profile.course,
            Branch.name == profile.branch,
            Subject.academic_year == profile.academic_year,
            Subject.semester == profile.semester
        )

    # LECTURER FILTER
    elif current_user.role == "lecturer":

        assigned_subject_ids = get_lecturer_subject_ids(
            current_user.id,
            db
        )

        if not assigned_subject_ids:
            return []

        query = query.filter(
            Practical.subject_id.in_(assigned_subject_ids)
        )

        if branch_id is not None:
            query = query.filter(
                Course.branch_id == branch_id
            )

        if course_id is not None:
            query = query.filter(
                Subject.course_id == course_id
            )

        if academic_year is not None:
            query = query.filter(
                Subject.academic_year == academic_year
            )

        if semester is not None:
            query = query.filter(
                Subject.semester == semester
            )

    # HOD FILTER: ONLY ASSIGNED BRANCH
    elif current_user.role == "hod":

        assigned_branch_id = get_hod_branch_id(
            current_user.id,
            db
        )

        query = query.filter(
            Course.branch_id == assigned_branch_id
        )

        if branch_id is not None:
            query = query.filter(Course.branch_id == branch_id)

        if course_id is not None:
            query = query.filter(Subject.course_id == course_id)

        if academic_year is not None:
            query = query.filter(Subject.academic_year == academic_year)

        if semester is not None:
            query = query.filter(Subject.semester == semester)

    # ADMIN FILTER
    elif current_user.role == "admin":

        if branch_id is not None:
            query = query.filter(
                Course.branch_id == branch_id
            )

        if course_id is not None:
            query = query.filter(
                Subject.course_id == course_id
            )

        if academic_year is not None:
            query = query.filter(
                Subject.academic_year == academic_year
            )

        if semester is not None:
            query = query.filter(
                Subject.semester == semester
            )

    else:
        raise HTTPException(
            status_code=403,
            detail="You are not authorized to access practicals"
        )

    return query.order_by(
        Practical.id.desc()
    ).all()


# =====================================
# ADD PRACTICAL
# =====================================

@router.post("/")
def add_practical(
    data: dict,
    lecturer: User = Depends(
        require_roles("lecturer", "admin", "hod")
    ),
    db: Session = Depends(get_db)
):

    if not data.get("title"):
        raise HTTPException(
            status_code=400,
            detail="Practical title is required"
        )

    subject_id = data.get("subject_id")

    if not subject_id:
        raise HTTPException(
            status_code=400,
            detail="Please select a subject"
        )

    subject = db.query(Subject).filter(
        Subject.id == subject_id
    ).first()

    if not subject:
        raise HTTPException(
            status_code=404,
            detail="Subject not found"
        )

    if lecturer.role == "lecturer":
        check_lecturer_subject_access(
            lecturer.id,
            subject.id,
            db
        )
    elif lecturer.role == "hod":
        check_hod_subject_access(
            lecturer.id,
            subject.id,
            db
        )

    practical = Practical(
        title=data["title"],
        aim=data.get("aim"),
        theory=data.get("theory"),
        procedure=data.get("procedure"),
        program_code=data.get("program_code"),
        output_text=data.get("output_text"),
        subject_id=subject.id,
        subject_name=subject.name,
        practical_type="DBATU_OFFICIAL",
        syllabus_reference=data.get("syllabus_reference"),
        created_by=lecturer.id
    )

    db.add(practical)
    db.commit()
    db.refresh(practical)

    return {
        "message": "Practical added successfully",
        "practical": practical
    }


# =====================================
# EDIT PRACTICAL
# =====================================

@router.put("/{practical_id}")
def update_practical(
    practical_id: int,
    data: dict,
    current_user: User = Depends(
        require_roles("lecturer", "admin", "hod")
    ),
    db: Session = Depends(get_db)
):

    practical = db.query(Practical).filter(
        Practical.id == practical_id
    ).first()

    if not practical:
        raise HTTPException(
            status_code=404,
            detail="Practical not found"
        )

    # LECTURER: ASSIGNED SUBJECT CHECK
    # No created_by ownership restriction.
    if current_user.role == "lecturer":

        resolved_subject = resolve_practical_subject(
            practical,
            current_user.id,
            db
        )

        # Repair unambiguous legacy mapping.
        practical.subject_id = resolved_subject.id
        practical.subject_name = resolved_subject.name

    elif current_user.role == "hod":
        resolve_hod_practical_subject(
            practical,
            current_user.id,
            db
        )

    if "title" in data:

        if not data["title"]:
            raise HTTPException(
                status_code=400,
                detail="Practical title is required"
            )

        practical.title = data["title"]

    allowed_fields = [
        "aim",
        "theory",
        "procedure",
        "program_code",
        "output_text",
        "syllabus_reference"
    ]

    for field in allowed_fields:
        if field in data:
            setattr(
                practical,
                field,
                data[field]
            )

    # SUBJECT CHANGE
    if "subject_id" in data:

        new_subject_id = data["subject_id"]

        if not new_subject_id:
            raise HTTPException(
                status_code=400,
                detail="Please select a subject"
            )

        subject = db.query(Subject).filter(
            Subject.id == new_subject_id
        ).first()

        if not subject:
            raise HTTPException(
                status_code=404,
                detail="Subject not found"
            )

        if current_user.role == "lecturer":
            check_lecturer_subject_access(
                current_user.id,
                subject.id,
                db
            )
        elif current_user.role == "hod":
            check_hod_subject_access(
                current_user.id,
                subject.id,
                db
            )

        practical.subject_id = subject.id
        practical.subject_name = subject.name

    db.commit()
    db.refresh(practical)

    return {
        "message": "Practical updated successfully",
        "practical": practical
    }


# =====================================
# DELETE PRACTICAL
# =====================================

@router.delete("/{practical_id}")
def delete_practical(
    practical_id: int,
    current_user: User = Depends(
        require_roles("lecturer", "admin", "hod")
    ),
    db: Session = Depends(get_db)
):

    practical = db.query(Practical).filter(
        Practical.id == practical_id
    ).first()

    if not practical:
        raise HTTPException(
            status_code=404,
            detail="Practical not found"
        )

    # LECTURER: ASSIGNED SUBJECT CHECK
    # Admin-created and seed-created practicals are also manageable.
    if current_user.role == "lecturer":

        resolved_subject = resolve_practical_subject(
            practical,
            current_user.id,
            db
        )

        practical.subject_id = resolved_subject.id
        practical.subject_name = resolved_subject.name

    elif current_user.role == "hod":
        resolve_hod_practical_subject(
            practical,
            current_user.id,
            db
        )

    # REMOVE STUDENT PROGRESS
    db.query(StudentModuleProgress).filter(
        StudentModuleProgress.module_name == "practicals",
        StudentModuleProgress.content_id == practical_id
    ).delete(
        synchronize_session=False
    )

    db.delete(practical)
    db.commit()

    return {
        "message": "Practical deleted successfully"
    }
