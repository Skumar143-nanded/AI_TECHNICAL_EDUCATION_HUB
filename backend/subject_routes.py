
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from models import (
    LearningResource,
    Practical,
    CodingExercise,
    MCQQuestion,
    VideoLecture
)

from database import get_db
from models import (
    Subject,
    Course,
    User,
    StudentProfile,
    LecturerSubjectAssignment,
    SubjectSyllabus,
    HODBranchAssignment
)
from security import get_current_user, require_roles

router = APIRouter(
    prefix="/subjects",
    tags=["Subjects"]
)


# =====================================
# COMMON HELPERS
# =====================================

def get_subject_or_404(db, subject_id):
    subject = db.query(Subject).filter(
        Subject.id == subject_id
    ).first()

    if not subject:
        raise HTTPException(
            status_code=404,
            detail="Subject not found"
        )

    return subject


def ensure_subject_active(subject, role):
    if not subject.is_active and role != "admin":
        raise HTTPException(
            status_code=404,
            detail="Subject not found or inactive"
        )


def check_subject_data(data, creating=False):
    if creating and not data.get("name"):
        raise HTTPException(
            status_code=400,
            detail="Subject name is required"
        )

    if "name" in data:
        if not isinstance(data["name"], str) or not data["name"].strip():
            raise HTTPException(
                status_code=400,
                detail="Valid subject name is required"
            )

    for field in ["semester", "academic_year"]:
        if field in data and data[field] is not None:
            if (
                not isinstance(data[field], int)
                or isinstance(data[field], bool)
                or data[field] < 1
            ):
                raise HTTPException(
                    status_code=400,
                    detail=f"Valid {field} is required"
                )

    if "code" in data and data["code"] is not None:
        if not isinstance(data["code"], str):
            raise HTTPException(
                status_code=400,
                detail="Subject code must be text"
            )

    if "description" in data and data["description"] is not None:
        if not isinstance(data["description"], str):
            raise HTTPException(
                status_code=400,
                detail="Description must be text"
            )


def get_active_course(db, course_id):
    if (
        not isinstance(course_id, int)
        or isinstance(course_id, bool)
        or course_id < 1
    ):
        raise HTTPException(
            status_code=400,
            detail="Valid Course ID is required"
        )

    course = db.query(Course).filter(
        Course.id == course_id
    ).first()

    if not course:
        raise HTTPException(
            status_code=404,
            detail="Course not found"
        )

    if not course.is_active:
        raise HTTPException(
            status_code=400,
            detail="Cannot assign subject to an inactive course"
        )

    return course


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
# HELPER: CHECK HOD BRANCH ACCESS
# =====================================

def check_hod_branch_access(db, hod_id, subject):
    assignment = db.query(HODBranchAssignment).filter(
        HODBranchAssignment.hod_user_id == hod_id
    ).first()

    if not assignment:
        raise HTTPException(
            status_code=403,
            detail="No branch has been assigned to this HOD"
        )

    course = db.query(Course).filter(
        Course.id == subject.course_id
    ).first()

    if not course or course.branch_id != assignment.branch_id:
        raise HTTPException(
            status_code=403,
            detail="This subject is outside your assigned branch"
        )


# =====================================
# HELPER: CHECK STUDENT SUBJECT ACCESS
# =====================================

def check_student_subject_access(db, student_id, subject):
    ensure_subject_active(subject, "student")

    profile = db.query(StudentProfile).filter(
        StudentProfile.user_id == student_id
    ).first()

    if not profile:
        raise HTTPException(
            status_code=404,
            detail="Student profile not found"
        )

    # Prefer the stable Course ID.
    course = None

    if profile.course_id is not None:
        course = db.query(Course).filter(
            Course.id == profile.course_id
        ).first()

    # Legacy fallback for older student profiles.
    elif profile.course and profile.branch_id is not None:
        course = db.query(Course).filter(
            Course.name == profile.course,
            Course.branch_id == profile.branch_id
        ).first()

    elif profile.course and profile.branch:
        matching_branches = db.query(Branch).filter(
            Branch.name == profile.branch
        ).all()

        if len(matching_branches) == 1:
            course = db.query(Course).filter(
                Course.name == profile.course,
                Course.branch_id == matching_branches[0].id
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

    # STUDENT
    if role == "student":

        query = query.filter(
            Subject.is_active.is_(True)
        )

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

        # Prefer Course ID to avoid duplicate course-name ambiguity.
        course = None

        if profile.course_id is not None:
            course = db.query(Course).filter(
                Course.id == profile.course_id
            ).first()

        # Legacy fallback for older profiles.
        elif profile.branch_id is not None:
            course = db.query(Course).filter(
                Course.name == profile.course,
                Course.branch_id == profile.branch_id
            ).first()

        elif profile.branch:
            matching_branches = db.query(Branch).filter(
                Branch.name == profile.branch
            ).all()

            if len(matching_branches) == 1:
                course = db.query(Course).filter(
                    Course.name == profile.course,
                    Course.branch_id == matching_branches[0].id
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

    # LECTURER
    elif role == "lecturer":

        assigned_ids = db.query(
            LecturerSubjectAssignment.subject_id
        ).filter(
            LecturerSubjectAssignment.lecturer_id == current_user.id
        )

        query = query.filter(
            Subject.id.in_(assigned_ids),
            Subject.is_active.is_(True)
        )

    # HOD
    elif role == "hod":

        assignment = db.query(HODBranchAssignment).filter(
            HODBranchAssignment.hod_user_id == current_user.id
        ).first()

        if not assignment:
            raise HTTPException(
                status_code=403,
                detail="No branch has been assigned to this HOD"
            )

        query = query.join(
            Course, Subject.course_id == Course.id
        ).filter(
            Course.branch_id == assignment.branch_id,
            Subject.is_active.is_(True)
        )

        if course_id is not None:
            query = query.filter(
                Subject.course_id == course_id
            )

        if semester is not None:
            query = query.filter(
                Subject.semester == semester
            )

    # ADMIN
    elif role == "admin":

        # Admin can see active and inactive subjects.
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
    check_subject_data(data, creating=True)

    course_id = data.get("course_id")

    if course_id is None:
        raise HTTPException(
            status_code=400,
            detail="Course ID is required"
        )

    get_active_course(db, course_id)

    subject = Subject(
        name=data["name"].strip(),
        code=data.get("code"),
        course_id=course_id,
        semester=data.get("semester"),
        academic_year=data.get("academic_year"),
        description=data.get("description"),
        is_active=True
    )

    try:
        db.add(subject)
        db.commit()
        db.refresh(subject)

    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=500,
            detail="Unable to add subject"
        )

    return {
        "message": "Subject added successfully",
        "subject": subject
    }


# =====================================
# EDIT SUBJECT - ADMIN ONLY
# =====================================


@router.put("/{subject_id}")
def update_subject(
    subject_id: int,
    data: dict,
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

    if not data:
        raise HTTPException(
            status_code=400,
            detail="No update data provided"
        )

    check_subject_data(data)

    if "course_id" in data:
        get_active_course(db, data["course_id"])
        subject.course_id = data["course_id"]

    if "name" in data:
        subject.name = data["name"].strip()

    if "code" in data:
        subject.code = data["code"]

    if "semester" in data:
        subject.semester = data["semester"]

    if "academic_year" in data:
        subject.academic_year = data["academic_year"]

    if "description" in data:
        subject.description = data["description"]

    try:
        db.commit()
        db.refresh(subject)

    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=500,
            detail="Unable to update subject"
        )

    return {
        "message": "Subject updated successfully",
        "subject": subject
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
    subject = get_subject_or_404(db, subject_id)

    role = current_user.role.lower()

    ensure_subject_active(subject, role)

    if role == "lecturer":
        check_lecturer_assignment(
            db, current_user.id, subject_id
        )

    elif role == "student":
        check_student_subject_access(
            db, current_user.id, subject
        )

    elif role == "hod":
        check_hod_branch_access(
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
# ADMIN / HOD / LECTURER
# =====================================

@router.post("/{subject_id}/syllabus")
def add_syllabus_unit(
    subject_id: int,
    data: dict,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    role = current_user.role.lower()

    if role not in ["admin", "hod", "lecturer"]:
        raise HTTPException(
            status_code=403,
            detail="Only Admin, HOD and assigned Lecturer can add syllabus"
        )

    subject = get_subject_or_404(db, subject_id)
    ensure_subject_active(subject, role)

    if role == "lecturer":
        check_lecturer_assignment(
            db, current_user.id, subject_id
        )

    elif role == "hod":
        check_hod_branch_access(
            db, current_user.id, subject
        )

    unit_number = data.get("unit_number")
    title = data.get("title")

    if (
        not isinstance(unit_number, int)
        or isinstance(unit_number, bool)
        or unit_number < 1
    ):
        raise HTTPException(
            status_code=400,
            detail="Valid unit_number is required"
        )

    if not isinstance(title, str) or not title.strip():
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
        title=title.strip(),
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
# ADMIN / HOD / LECTURER
# =====================================

@router.put("/syllabus/{syllabus_id}")
def update_syllabus_unit(
    syllabus_id: int,
    data: dict,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    role = current_user.role.lower()

    if role not in ["admin", "hod", "lecturer"]:
        raise HTTPException(
            status_code=403,
            detail="Only Admin, HOD and assigned Lecturer can update syllabus"
        )

    syllabus = db.query(SubjectSyllabus).filter(
        SubjectSyllabus.id == syllabus_id
    ).first()

    if not syllabus:
        raise HTTPException(
            status_code=404,
            detail="Syllabus unit not found"
        )

    subject = get_subject_or_404(db, syllabus.subject_id)
    ensure_subject_active(subject, role)

    if role == "lecturer":
        check_lecturer_assignment(
            db, current_user.id, syllabus.subject_id
        )

    elif role == "hod":
        check_hod_branch_access(
            db, current_user.id, subject
        )

    new_unit_number = data.get(
        "unit_number", syllabus.unit_number
    )

    if (
        not isinstance(new_unit_number, int)
        or isinstance(new_unit_number, bool)
        or new_unit_number < 1
    ):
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
        if not isinstance(data["title"], str) or not data["title"].strip():
            raise HTTPException(
                status_code=400,
                detail="Unit title cannot be empty"
            )

        syllabus.title = data["title"].strip()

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
# ADMIN / HOD / LECTURER
# =====================================

@router.delete("/syllabus/{syllabus_id}")
def delete_syllabus_unit(
    syllabus_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    role = current_user.role.lower()

    if role not in ["admin", "hod", "lecturer"]:
        raise HTTPException(
            status_code=403,
            detail="Only Admin, HOD and assigned Lecturer can delete syllabus"
        )

    syllabus = db.query(SubjectSyllabus).filter(
        SubjectSyllabus.id == syllabus_id
    ).first()

    if not syllabus:
        raise HTTPException(
            status_code=404,
            detail="Syllabus unit not found"
        )

    subject = get_subject_or_404(db, syllabus.subject_id)
    ensure_subject_active(subject, role)

    if role == "lecturer":
        check_lecturer_assignment(
            db, current_user.id, syllabus.subject_id
        )

    elif role == "hod":
        check_hod_branch_access(
            db, current_user.id, subject
        )

    db.delete(syllabus)
    db.commit()

    return {
        "message": "Syllabus unit deleted successfully"
    }
# =====================================
# SUBJECT DEPENDENCY PREVIEW - ADMIN
# READ ONLY
# =====================================

@router.get("/admin/{subject_id}/dependencies")
def get_subject_dependencies(
    subject_id: int,
    admin: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db)
):
    subject = get_subject_or_404(db, subject_id)

    syllabus_count = db.query(SubjectSyllabus).filter(
        SubjectSyllabus.subject_id == subject_id
    ).count()

    lecturer_assignments = db.query(LecturerSubjectAssignment).filter(
        LecturerSubjectAssignment.subject_id == subject_id
    ).count()

    resources_count = db.query(LearningResource).filter(
        LearningResource.subject_id == subject_id
    ).count()

    practicals_count = db.query(Practical).filter(
        Practical.subject_id == subject_id
    ).count()

    coding_count = db.query(CodingExercise).filter(
        CodingExercise.subject_id == subject_id
    ).count()

    mcq_count = db.query(MCQQuestion).filter(
        MCQQuestion.subject_id == subject_id
    ).count()

    videos_count = db.query(VideoLecture).filter(
        VideoLecture.subject_id == subject_id
    ).count()

    total_linked_records = (
        syllabus_count
        + lecturer_assignments
        + resources_count
        + practicals_count
        + coding_count
        + mcq_count
        + videos_count
    )

    return {
        "entity": "subject",
        "id": subject.id,
        "name": subject.name,
        "course_id": subject.course_id,
        "is_active": subject.is_active,
        "dependencies": {
            "syllabus_units": syllabus_count,
            "lecturer_assignments": lecturer_assignments,
            "learning_resources": resources_count,
            "practicals": practicals_count,
            "coding_exercises": coding_count,
            "mcq_questions": mcq_count,
            "video_lectures": videos_count,
            "total_linked_records": total_linked_records
        },
        "can_deactivate": bool(subject.is_active),
        "can_hard_delete": False,
        "records_will_be_preserved": True,
        "message": (
            "Subject can be archived. All linked academic content and assignments will be preserved."
            if subject.is_active
            else "Subject is already inactive. Linked records remain preserved."
        )
    }