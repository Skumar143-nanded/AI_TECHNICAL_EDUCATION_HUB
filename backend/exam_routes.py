
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from database import get_db
from models import (
    MCQQuestion,
    ExamResult,
    QuestionPaper,
    User,
    StudentProfile,
    Subject,
    Course,
    Branch,
    LecturerSubjectAssignment,
    HODBranchAssignment
)
from security import get_current_user, require_roles


router = APIRouter(prefix="/exams", tags=["MCQ and Exams"])


# =====================================================
# COMMON HELPERS
# =====================================================

def get_student_profile(student, db):
    profile = db.query(StudentProfile).filter(
        StudentProfile.user_id == student.id
    ).first()

    if not profile:
        raise HTTPException(
            status_code=404,
            detail="Student profile not found"
        )

    if not profile.course:
        raise HTTPException(
            status_code=400,
            detail="Student course is not configured"
        )

    if profile.academic_year is None or profile.semester is None:
        raise HTTPException(
            status_code=400,
            detail="Student academic year or semester is not configured"
        )

    return profile


def get_lecturer_subject_ids(lecturer, db):
    return [
        row.subject_id
        for row in db.query(LecturerSubjectAssignment).filter(
            LecturerSubjectAssignment.lecturer_id == lecturer.id
        ).all()
    ]


def get_subject_or_404(subject_id, db):
    subject = db.query(Subject).filter(
        Subject.id == subject_id
    ).first()

    if not subject:
        raise HTTPException(
            status_code=404,
            detail="Subject not found"
        )

    return subject


def get_hod_branch_id(hod_id, db):
    assignment = db.query(HODBranchAssignment).filter(
        HODBranchAssignment.hod_user_id == hod_id
    ).first()

    if not assignment:
        raise HTTPException(
            status_code=403,
            detail="No branch is assigned to this HOD"
        )

    return assignment.branch_id


def check_lecturer_subject_access(lecturer, subject_id, db):
    if lecturer.role == "admin":
        return

    if lecturer.role == "hod":
        branch_id = get_hod_branch_id(lecturer.id, db)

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

        return

    assignment = db.query(LecturerSubjectAssignment).filter(
        LecturerSubjectAssignment.lecturer_id == lecturer.id,
        LecturerSubjectAssignment.subject_id == subject_id
    ).first()

    if not assignment:
        raise HTTPException(
            status_code=403,
            detail="This subject is not assigned to you"
        )


def get_student_subject_query(profile, db):
    query = (
        db.query(Subject)
        .join(Course, Subject.course_id == Course.id)
        .outerjoin(Branch, Course.branch_id == Branch.id)
        .filter(
            Course.name == profile.course,
            Subject.academic_year == profile.academic_year,
            Subject.semester == profile.semester
        )
    )

    if profile.branch:
        query = query.filter(
            Branch.name == profile.branch
        )

    return query


def check_student_question_access(question, profile, db):
    if not question.subject_id:
        raise HTTPException(
            status_code=403,
            detail="This MCQ is not assigned to a subject"
        )

    allowed_subject_ids = [
        subject.id
        for subject in get_student_subject_query(profile, db).all()
    ]

    if question.subject_id not in allowed_subject_ids:
        raise HTTPException(
            status_code=403,
            detail="This MCQ does not belong to your course, year or semester"
        )


def serialize_question(question, include_answer=False):
    result = {
        "id": question.id,
        "question": question.question,
        "option_a": question.option_a,
        "option_b": question.option_b,
        "option_c": question.option_c,
        "option_d": question.option_d,
        "subject_id": question.subject_id,
        "subject_name": question.subject_name,
        "explanation": question.explanation
    }

    if include_answer:
        result["correct_option"] = question.correct_option

    return result


# =====================================================
# VIEW MCQ QUESTIONS
# =====================================================

@router.get("/questions")
def get_questions(
    subject_id: int = None,
    course_id: int = None,
    academic_year: int = None,
    semester: int = None,
    branch_id: int = None,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):

    query = db.query(MCQQuestion)

    # ADMIN: Can view all MCQs
    if user.role == "admin":

        if subject_id is not None:
            query = query.filter(
                MCQQuestion.subject_id == subject_id
            )

        if course_id is not None or academic_year is not None or semester is not None or branch_id is not None:

            query = (
                query.join(
                    Subject,
                    MCQQuestion.subject_id == Subject.id
                )
                .join(
                    Course,
                    Subject.course_id == Course.id
                )
                .outerjoin(
                    Branch,
                    Course.branch_id == Branch.id
                )
            )

            if course_id is not None:
                query = query.filter(
                    Course.id == course_id
                )

            if academic_year is not None:
                query = query.filter(
                    Subject.academic_year == academic_year
                )

            if semester is not None:
                query = query.filter(
                    Subject.semester == semester
                )

            if branch_id is not None:
                query = query.filter(
                    Course.branch_id == branch_id
                )

    # LECTURER: Only assigned subjects
    elif user.role == "lecturer":

        assigned_ids = get_lecturer_subject_ids(user, db)

        query = query.filter(
            MCQQuestion.subject_id.in_(assigned_ids)
        )

        if subject_id is not None:
            if subject_id not in assigned_ids:
                raise HTTPException(
                    status_code=403,
                    detail="This subject is not assigned to you"
                )

            query = query.filter(
                MCQQuestion.subject_id == subject_id
            )

        if course_id is not None or academic_year is not None or semester is not None or branch_id is not None:

            query = (
                query.join(
                    Subject,
                    MCQQuestion.subject_id == Subject.id
                )
                .join(
                    Course,
                    Subject.course_id == Course.id
                )
                .outerjoin(
                    Branch,
                    Course.branch_id == Branch.id
                )
            )

            if course_id is not None:
                query = query.filter(Course.id == course_id)

            if academic_year is not None:
                query = query.filter(
                    Subject.academic_year == academic_year
                )

            if semester is not None:
                query = query.filter(
                    Subject.semester == semester
                )

            if branch_id is not None:
                query = query.filter(
                    Course.branch_id == branch_id
                )

    # HOD: ONLY MCQs IN ASSIGNED BRANCH
    elif user.role == "hod":

        assigned_branch_id = get_hod_branch_id(
            user.id,
            db
        )

        query = query.join(
            Subject,
            MCQQuestion.subject_id == Subject.id
        ).join(
            Course,
            Subject.course_id == Course.id
        ).filter(
            Course.branch_id == assigned_branch_id
        )

        if branch_id is not None and branch_id != assigned_branch_id:
            raise HTTPException(
                status_code=403,
                detail="You cannot access another branch"
            )

        if subject_id is not None:
            check_lecturer_subject_access(user, subject_id, db)
            query = query.filter(MCQQuestion.subject_id == subject_id)

        if course_id is not None:
            query = query.filter(Course.id == course_id)

        if academic_year is not None:
            query = query.filter(Subject.academic_year == academic_year)

        if semester is not None:
            query = query.filter(Subject.semester == semester)

    # STUDENT: Only own course, year and semester
    elif user.role == "student":

        profile = get_student_profile(user, db)

        allowed_subjects = get_student_subject_query(
            profile,
            db
        ).all()

        allowed_ids = [s.id for s in allowed_subjects]

        query = query.filter(
            MCQQuestion.subject_id.in_(allowed_ids)
        )

        if subject_id is not None:
            if subject_id not in allowed_ids:
                raise HTTPException(
                    status_code=403,
                    detail="This subject does not belong to your semester"
                )

            query = query.filter(
                MCQQuestion.subject_id == subject_id
            )

    else:
        raise HTTPException(
            status_code=403,
            detail="Access denied"
        )

    questions = query.order_by(
        MCQQuestion.id.desc()
    ).all()

    # Correct answers are never sent before exam submission.
    return [
        serialize_question(q, include_answer=False)
        for q in questions
    ]


# =====================================================
# ADD MCQ QUESTION
# =====================================================

@router.post("/questions")
def add_question(
    data: dict,
    lecturer: User = Depends(require_roles("lecturer", "admin", "hod")),
    db: Session = Depends(get_db)
):

    required = [
        "question",
        "option_a",
        "option_b",
        "option_c",
        "option_d",
        "correct_option",
        "subject_id"
    ]

    if any(data.get(field) is None or str(data.get(field)).strip() == "" for field in required):
        raise HTTPException(
            status_code=400,
            detail="Question, all options, correct option and subject_id are required"
        )

    try:
        subject_id = int(data["subject_id"])
    except (ValueError, TypeError):
        raise HTTPException(
            status_code=400,
            detail="Invalid subject_id"
        )

    subject = get_subject_or_404(subject_id, db)

    check_lecturer_subject_access(
        lecturer,
        subject_id,
        db
    )

    correct = str(data["correct_option"]).upper().strip()

    if correct not in ["A", "B", "C", "D"]:
        raise HTTPException(
            status_code=400,
            detail="Correct option must be A, B, C or D"
        )

    question = MCQQuestion(
        question=data["question"],
        option_a=data["option_a"],
        option_b=data["option_b"],
        option_c=data["option_c"],
        option_d=data["option_d"],
        correct_option=correct,
        explanation=data.get("explanation"),
        subject_id=subject.id,
        subject_name=subject.name,
        created_by=lecturer.id
    )

    db.add(question)
    db.commit()
    db.refresh(question)

    return {
        "message": "MCQ added successfully",
        "id": question.id,
        "subject_id": question.subject_id,
        "subject_name": question.subject_name
    }


# =====================================================
# UPDATE MCQ QUESTION
# =====================================================

@router.put("/questions/{question_id}")
def update_question(
    question_id: int,
    data: dict,
    lecturer: User = Depends(require_roles("lecturer", "admin", "hod")),
    db: Session = Depends(get_db)
):

    question = db.query(MCQQuestion).filter(
        MCQQuestion.id == question_id
    ).first()

    if not question:
        raise HTTPException(
            status_code=404,
            detail="MCQ question not found"
        )

    if lecturer.role == "lecturer":

        if question.created_by != lecturer.id:
            raise HTTPException(
                status_code=403,
                detail="You can edit only your own MCQs"
            )

        if not question.subject_id:
            raise HTTPException(
                status_code=403,
                detail="This MCQ is not linked to an assigned subject"
            )

        check_lecturer_subject_access(
            lecturer,
            question.subject_id,
            db
        )

    elif lecturer.role == "hod":

        if not question.subject_id:
            raise HTTPException(
                status_code=403,
                detail="This MCQ has no subject mapping"
            )

        check_lecturer_subject_access(
            lecturer,
            question.subject_id,
            db
        )

    allowed_fields = [
        "question",
        "option_a",
        "option_b",
        "option_c",
        "option_d",
        "explanation",
        "correct_option"
    ]

    for field in allowed_fields:
        if field in data:
            setattr(question, field, data[field])

    if "correct_option" in data:
        correct = str(data["correct_option"]).upper().strip()

        if correct not in ["A", "B", "C", "D"]:
            raise HTTPException(
                status_code=400,
                detail="Correct option must be A, B, C or D"
            )

        question.correct_option = correct

    if "subject_id" in data:

        try:
            new_subject_id = int(data["subject_id"])
        except (ValueError, TypeError):
            raise HTTPException(
                status_code=400,
                detail="Invalid subject_id"
            )

        subject = get_subject_or_404(
            new_subject_id,
            db
        )

        check_lecturer_subject_access(
            lecturer,
            new_subject_id,
            db
        )

        question.subject_id = subject.id
        question.subject_name = subject.name

    db.commit()
    db.refresh(question)

    return {
        "message": "MCQ updated successfully",
        "id": question.id,
        "subject_id": question.subject_id,
        "subject_name": question.subject_name
    }


# =====================================================
# DELETE MCQ QUESTION
# =====================================================

@router.delete("/questions/{question_id}")
def delete_question(
    question_id: int,
    lecturer: User = Depends(require_roles("lecturer", "admin", "hod")),
    db: Session = Depends(get_db)
):

    question = db.query(MCQQuestion).filter(
        MCQQuestion.id == question_id
    ).first()

    if not question:
        raise HTTPException(
            status_code=404,
            detail="MCQ question not found"
        )

    if lecturer.role == "lecturer":

        if question.created_by != lecturer.id:
            raise HTTPException(
                status_code=403,
                detail="You can delete only your own MCQs"
            )

        if not question.subject_id:
            raise HTTPException(
                status_code=403,
                detail="This MCQ is not linked to an assigned subject"
            )

        check_lecturer_subject_access(
            lecturer,
            question.subject_id,
            db
        )

    elif lecturer.role == "hod":

        if not question.subject_id:
            raise HTTPException(
                status_code=403,
                detail="This MCQ has no subject mapping"
            )

        check_lecturer_subject_access(
            lecturer,
            question.subject_id,
            db
        )

    db.delete(question)
    db.commit()

    return {
        "message": "MCQ deleted successfully",
        "id": question_id
    }


# =====================================================
# SUBMIT MCQ ANSWERS AND CALCULATE RESULT
# =====================================================

@router.post("/submit")
def submit_exam(
    data: dict,
    student: User = Depends(require_roles("student")),
    db: Session = Depends(get_db)
):

    profile = get_student_profile(student, db)

    answers = data.get("answers", [])

    if not isinstance(answers, list) or not answers:
        raise HTTPException(
            status_code=400,
            detail="Answers list is required"
        )

    question_ids = [
        item.get("question_id")
        for item in answers
        if isinstance(item, dict)
    ]

    if len(question_ids) != len(answers):
        raise HTTPException(
            status_code=400,
            detail="Invalid answer format"
        )

    if any(not isinstance(qid, int) for qid in question_ids):
        raise HTTPException(
            status_code=400,
            detail="Each answer needs a valid question_id"
        )

    if len(question_ids) != len(set(question_ids)):
        raise HTTPException(
            status_code=400,
            detail="Duplicate question IDs are not allowed"
        )

    questions = db.query(MCQQuestion).filter(
        MCQQuestion.id.in_(question_ids)
    ).all()

    if len(questions) != len(question_ids):
        raise HTTPException(
            status_code=400,
            detail="One or more questions do not exist"
        )

    # Every question must belong to the student's own semester.
    for question in questions:
        check_student_question_access(
            question,
            profile,
            db
        )

    # Keep one exam subject at a time.
    subject_ids = {
        q.subject_id
        for q in questions
    }

    if len(subject_ids) != 1:
        raise HTTPException(
            status_code=400,
            detail="Please submit questions from one subject at a time"
        )

    answer_map = {
        item["question_id"]: str(
            item.get("answer", "")
        ).upper().strip()
        for item in answers
    }

    if any(
        answer not in ["A", "B", "C", "D", ""]
        for answer in answer_map.values()
    ):
        raise HTTPException(
            status_code=400,
            detail="Invalid answer option"
        )

    correct = sum(
        1
        for q in questions
        if answer_map.get(q.id) == q.correct_option
    )

    subject = get_subject_or_404(
        questions[0].subject_id,
        db
    )

    result = ExamResult(
        student_id=student.id,
        exam_name=data.get("exam_name", "MCQ Test"),
        subject_name=subject.name,
        total_marks=len(questions),
        obtained_marks=correct
    )

    db.add(result)
    db.commit()
    db.refresh(result)

    return {
        "message": "Exam submitted successfully",
        "total_questions": len(questions),
        "correct_answers": correct,
        "obtained_marks": correct,
        "total_marks": len(questions),
        "subject_name": subject.name,
        "result_id": result.id
    }


# =====================================================
# STUDENT'S OWN RESULTS
# =====================================================

@router.get("/my-results")
def my_results(
    student: User = Depends(require_roles("student")),
    db: Session = Depends(get_db)
):

    return db.query(ExamResult).filter(
        ExamResult.student_id == student.id
    ).order_by(
        ExamResult.attempted_at.desc()
    ).all()


# =====================================================
# UPLOAD QUESTION PAPER LINK
# Existing Question Paper API retained
# =====================================================

@router.post("/papers")
def add_question_paper(
    data: dict,
    lecturer: User = Depends(require_roles("lecturer", "admin")),
    db: Session = Depends(get_db)
):

    if not data.get("title") or not data.get("file_url"):
        raise HTTPException(
            status_code=400,
            detail="Title and file URL are required"
        )

    paper = QuestionPaper(
        title=data["title"],
        university=data.get("university"),
        year=data.get("year"),
        semester=data.get("semester"),
        subject_name=data.get("subject_name"),
        file_url=data["file_url"],
        uploaded_by=lecturer.id
    )

    db.add(paper)
    db.commit()
    db.refresh(paper)

    return {
        "message": "Question paper added",
        "paper_id": paper.id
    }


# =====================================================
# VIEW QUESTION PAPERS
# Existing behavior retained
# =====================================================

@router.get("/papers")
def get_question_papers(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):

    return db.query(QuestionPaper).all()
