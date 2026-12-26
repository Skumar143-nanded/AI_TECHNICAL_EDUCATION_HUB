
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import or_, and_

from database import get_db
from models import (
    LearningResource,
    User,
    Subject,
    StudentProfile,
    Course,
    Branch,
    StudentModuleProgress,
    LecturerSubjectAssignment,
    HODBranchAssignment
)
from security import get_current_user, require_roles

router = APIRouter(
    prefix="/resources",
    tags=["Theory Notes and Resources"]
)


# =====================================
# HELPER: GET LECTURER ASSIGNED SUBJECT IDS
# =====================================

def get_lecturer_subject_ids(lecturer_id: int, db: Session):
    rows = db.query(
        LecturerSubjectAssignment.subject_id
    ).filter(
        LecturerSubjectAssignment.lecturer_id == lecturer_id
    ).all()

    return [row[0] for row in rows]


# =====================================
# HELPER: CHECK LECTURER SUBJECT ACCESS
# =====================================

def check_lecturer_subject_access(
    lecturer_id: int,
    subject_id: int,
    db: Session
):
    assignment = db.query(LecturerSubjectAssignment).filter(
        LecturerSubjectAssignment.lecturer_id == lecturer_id,
        LecturerSubjectAssignment.subject_id == subject_id
    ).first()

    if not assignment:
        raise HTTPException(
            status_code=403,
            detail="This subject is not assigned to you"
        )


def get_hod_branch_id(hod_id: int, db: Session):
    assignment = db.query(HODBranchAssignment).filter(
        HODBranchAssignment.hod_user_id == hod_id
    ).first()

    if not assignment:
        raise HTTPException(status_code=403, detail="No branch is assigned to this HOD")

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
        raise HTTPException(status_code=403, detail="This subject is outside your assigned branch")

    return subject


# =====================================
# HELPER: RESOLVE OLD RESOURCE SUBJECT
# =====================================

def resolve_resource_subject(
    resource: LearningResource,
    lecturer_id: int,
    db: Session
):
    """
    Existing resources:
    1. If subject_id exists, use it.
    2. If subject_id is NULL, match subject_name.
    3. Allow only one unambiguous assigned subject match.
    """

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
    if resource.subject_id is not None:

        if resource.subject_id not in assigned_ids:
            raise HTTPException(
                status_code=403,
                detail="This resource does not belong to your assigned subjects"
            )

        subject = db.query(Subject).filter(
            Subject.id == resource.subject_id
        ).first()

        if not subject:
            raise HTTPException(
                status_code=404,
                detail="Mapped subject not found"
            )

        return subject

    # Legacy resource without subject_id
    if not resource.subject_name:
        raise HTTPException(
            status_code=403,
            detail="This old resource has no subject mapping"
        )

    matching_subjects = db.query(Subject).filter(
        Subject.id.in_(assigned_ids),
        Subject.name == resource.subject_name
    ).all()

    if len(matching_subjects) == 0:
        raise HTTPException(
            status_code=403,
            detail="This resource is not mapped to your assigned subjects"
        )

    if len(matching_subjects) > 1:
        raise HTTPException(
            status_code=403,
            detail="Subject mapping is ambiguous. Admin must correct this resource."
        )

    return matching_subjects[0]


# =====================================
# VIEW RESOURCES
# =====================================

@router.get("/")
def get_resources(
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):

    # ADMIN: ALL RESOURCES
    if current_user.role == "admin":
        return db.query(LearningResource).order_by(
            LearningResource.id.desc()
        ).all()

    # LECTURER: ASSIGNED SUBJECT RESOURCES
    if current_user.role == "lecturer":

        subject_ids = get_lecturer_subject_ids(
            current_user.id,
            db
        )

        if not subject_ids:
            return []

        assigned_subjects = db.query(Subject).filter(
            Subject.id.in_(subject_ids)
        ).all()

        subject_names = list(set(
            subject.name for subject in assigned_subjects
        ))

        return db.query(LearningResource).filter(
            or_(
                LearningResource.subject_id.in_(subject_ids),
                and_(
                    LearningResource.subject_id.is_(None),
                    LearningResource.subject_name.in_(subject_names)
                )
            )
        ).order_by(
            LearningResource.id.desc()
        ).all()

    # HOD: ONLY RESOURCES LINKED TO SUBJECTS IN ASSIGNED BRANCH
    if current_user.role == "hod":
        branch_id = get_hod_branch_id(current_user.id, db)

        branch_subject_ids = [
            row[0] for row in db.query(Subject.id).join(
                Course, Subject.course_id == Course.id
            ).filter(Course.branch_id == branch_id).all()
        ]

        if not branch_subject_ids:
            return []

        return db.query(LearningResource).filter(
            LearningResource.subject_id.in_(branch_subject_ids)
        ).order_by(LearningResource.id.desc()).all()

    # STUDENT PROFILE
    profile = db.query(StudentProfile).filter(
        StudentProfile.user_id == current_user.id
    ).first()

    if not profile:
        raise HTTPException(
            status_code=404,
            detail="Student profile not found"
        )

    if not all([
        profile.course,
        profile.academic_year,
        profile.semester
    ]):
        raise HTTPException(
            status_code=400,
            detail="Student academic details are incomplete"
        )

    subject_query = db.query(Subject).join(
        Course,
        Subject.course_id == Course.id
    ).filter(
        Course.name == profile.course,
        Subject.academic_year == profile.academic_year,
        Subject.semester == profile.semester
    )

    if profile.branch:
        subject_query = subject_query.join(
            Branch,
            Course.branch_id == Branch.id
        ).filter(
            Branch.name == profile.branch
        )

    subjects = subject_query.all()

    subject_ids = [s.id for s in subjects]
    subject_names = [s.name for s in subjects]

    if not subject_ids:
        return []

    return db.query(LearningResource).filter(
        or_(
            LearningResource.subject_id.in_(subject_ids),
            and_(
                LearningResource.subject_id.is_(None),
                LearningResource.subject_name.in_(subject_names)
            )
        )
    ).order_by(
        LearningResource.id.desc()
    ).all()


# =====================================
# ADD RESOURCE
# =====================================

@router.post("/")
def add_resource(
    data: dict,
    lecturer: User = Depends(
        require_roles("lecturer", "admin", "hod")
    ),
    db: Session = Depends(get_db)
):

    if not data.get("title"):
        raise HTTPException(
            status_code=400,
            detail="Resource title is required"
        )

    subject_id = data.get("subject_id")

    if subject_id is None:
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
        check_lecturer_subject_access(lecturer.id, subject.id, db)
    elif lecturer.role == "hod":
        check_hod_subject_access(lecturer.id, subject.id, db)

    resource = LearningResource(
        title=data["title"],
        description=data.get("description"),
        content=data.get("content"),
        resource_type=data.get("resource_type", "notes"),
        file_url=data.get("file_url"),
        subject_name=subject.name,
        subject_id=subject.id,
        uploaded_by=lecturer.id
    )

    db.add(resource)
    db.commit()
    db.refresh(resource)

    return {
        "message": "Resource uploaded successfully",
        "resource": resource
    }


# =====================================
# EDIT RESOURCE
# =====================================

@router.put("/{resource_id}")
def update_resource(
    resource_id: int,
    data: dict,
    current_user: User = Depends(
        require_roles("lecturer", "admin", "hod")
    ),
    db: Session = Depends(get_db)
):

    resource = db.query(LearningResource).filter(
        LearningResource.id == resource_id
    ).first()

    if not resource:
        raise HTTPException(
            status_code=404,
            detail="Resource not found"
        )

    # LECTURER: ASSIGNED SUBJECT CHECK
    # No uploader ownership restriction.
    if current_user.role == "lecturer":

        resolved_subject = resolve_resource_subject(
            resource,
            current_user.id,
            db
        )

        # Automatically repair an unambiguous legacy mapping.
        resource.subject_id = resolved_subject.id
        resource.subject_name = resolved_subject.name

    elif current_user.role == "hod":
        if resource.subject_id is None:
            raise HTTPException(status_code=403, detail="HOD cannot manage resources without a subject mapping")
        check_hod_subject_access(current_user.id, resource.subject_id, db)

    # UPDATE TITLE
    if "title" in data:

        if not data["title"]:
            raise HTTPException(
                status_code=400,
                detail="Resource title is required"
            )

        resource.title = data["title"]

    # UPDATE OTHER FIELDS
    allowed_fields = [
        "description",
        "content",
        "resource_type",
        "file_url"
    ]

    for field in allowed_fields:
        if field in data:
            setattr(resource, field, data[field])

    # UPDATE SUBJECT MAPPING
    if "subject_id" in data:

        subject_id = data["subject_id"]

        if subject_id is None:

            if current_user.role != "admin":
                raise HTTPException(
                    status_code=403,
                    detail="Lecturer cannot remove subject mapping"
                )

            resource.subject_id = None
            resource.subject_name = data.get("subject_name")

        else:

            subject = db.query(Subject).filter(
                Subject.id == subject_id
            ).first()

            if not subject:
                raise HTTPException(
                    status_code=404,
                    detail="Subject not found"
                )

            if current_user.role == "lecturer":
                check_lecturer_subject_access(current_user.id, subject.id, db)
            elif current_user.role == "hod":
                check_hod_subject_access(current_user.id, subject.id, db)

            resource.subject_id = subject.id
            resource.subject_name = subject.name

    elif "subject_name" in data:

        if current_user.role in ("lecturer", "hod"):
            raise HTTPException(
                status_code=403,
                detail="Only admin can change subject name directly"
            )

        resource.subject_name = data["subject_name"]

    db.commit()
    db.refresh(resource)

    return {
        "message": "Resource updated successfully",
        "resource": resource
    }


# =====================================
# DELETE RESOURCE
# =====================================

@router.delete("/{resource_id}")
def delete_resource(
    resource_id: int,
    current_user: User = Depends(
        require_roles("lecturer", "admin", "hod")
    ),
    db: Session = Depends(get_db)
):

    resource = db.query(LearningResource).filter(
        LearningResource.id == resource_id
    ).first()

    if not resource:
        raise HTTPException(
            status_code=404,
            detail="Resource not found"
        )

    # LECTURER: ASSIGNED SUBJECT CHECK
    # Admin-created and seed-created resources are also manageable
    # when they belong to the lecturer's assigned subject.
    if current_user.role == "lecturer":

        resolved_subject = resolve_resource_subject(
            resource,
            current_user.id,
            db
        )

        # Repair unambiguous legacy mapping before deletion.
        resource.subject_id = resolved_subject.id
        resource.subject_name = resolved_subject.name

    elif current_user.role == "hod":
        if resource.subject_id is None:
            raise HTTPException(status_code=403, detail="HOD cannot manage resources without a subject mapping")
        check_hod_subject_access(current_user.id, resource.subject_id, db)

    # REMOVE STUDENT PROGRESS
    db.query(StudentModuleProgress).filter(
        StudentModuleProgress.module_name == "theory_notes",
        StudentModuleProgress.content_id == resource_id
    ).delete(
        synchronize_session=False
    )

    db.delete(resource)
    db.commit()

    return {
        "message": "Resource deleted successfully"
    }
