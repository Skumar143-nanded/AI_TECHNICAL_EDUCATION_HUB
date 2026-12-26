
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
import asyncio
import base64
import httpx

from config import settings

from database import get_db
from models import (
    CodingExercise,
    CodingSubmission,
    User,
    StudentProfile,
    LecturerSubjectAssignment,
    Subject,
    Course,
    Branch
)
from security import get_current_user, require_roles


router = APIRouter(
    prefix="/coding",
    tags=["Online Coding Lab"]
)
# =========================================
# JUDGE0 LANGUAGE CONFIGURATION
# =========================================

JUDGE0_LANGUAGES = {
    "c": 103,
    "cpp": 105,
    "java": 91,
    "javascript": 102,
    "python": 109,
    "csharp": 51,
    "php": 98,
    "sql": 82,
    "go": 107,
    "kotlin": 111,
    "typescript": 101,
    "ruby": 72,
}

# Execution safety limits
MAX_SOURCE_CODE_LENGTH = 20000
MAX_STDIN_LENGTH = 10000

CPU_TIME_LIMIT = 5
WALL_TIME_LIMIT = 10
MEMORY_LIMIT = 128000
# =========================================
# JUDGE0 EXECUTION HELPER
# =========================================


async def execute_with_judge0(
    source_code: str,
    language_id: int,
    stdin: str = ""
):
    base_url = settings.JUDGE0_API_URL.rstrip("/")

    encoded_code = base64.b64encode(
        source_code.encode("utf-8")
    ).decode("utf-8")

    encoded_input = base64.b64encode(
        stdin.encode("utf-8")
    ).decode("utf-8")

    payload = {
        "source_code": encoded_code,
        "language_id": language_id,
        "stdin": encoded_input,
        "cpu_time_limit": CPU_TIME_LIMIT,
        "wall_time_limit": WALL_TIME_LIMIT,
        "memory_limit": MEMORY_LIMIT,
    }

    phase = "submission creation"

    try:
        async with httpx.AsyncClient(
            timeout=httpx.Timeout(30.0)
        ) as client:

            # STEP 1: Create submission
            response = await client.post(
                f"{base_url}/submissions",
                params={
                    "base64_encoded": "true",
                    "wait": "false"
                },
                json=payload
            )

            response.raise_for_status()

            submission = response.json()
            token = submission.get("token")

            if not token:
                raise HTTPException(
                    status_code=502,
                    detail="Judge0 did not return submission token"
                )

            # STEP 2: Poll execution result
            phase = "result polling"

            result = None
            completed = False
            temporary_errors = 0

            for _ in range(30):

                await asyncio.sleep(1)

                try:
                    poll_response = await client.get(
                        f"{base_url}/submissions/{token}",
                        params={
                            "base64_encoded": "true"
                        }
                    )

                    poll_response.raise_for_status()

                    temporary_errors = 0
                    result = poll_response.json()

                except httpx.HTTPStatusError as exc:
                    if (
                        exc.response.status_code in (502, 503, 504)
                        and temporary_errors < 3
                    ):
                        temporary_errors += 1
                        await asyncio.sleep(2)
                        continue

                    raise

                status_id = result.get(
                    "status", {}
                ).get("id")

                if status_id not in (1, 2):
                    completed = True
                    break

            if not completed:
                raise HTTPException(
                    status_code=504,
                    detail="Judge0 execution timed out. Please try again."
                )

            def decode_output(value):
                if not value:
                    return None

                try:
                    return base64.b64decode(
                        value
                    ).decode("utf-8", errors="replace")
                except Exception:
                    return None

            return {
                "token": token,
                "status": result.get(
                    "status", {}
                ).get("description", "Unknown"),
                "stdout": decode_output(result.get("stdout")),
                "stderr": decode_output(result.get("stderr")),
                "compile_output": decode_output(
                    result.get("compile_output")
                ),
                "message": decode_output(result.get("message")),
                "time": result.get("time"),
                "memory": result.get("memory"),
            }

    except HTTPException:
        raise

    except httpx.TimeoutException:
        raise HTTPException(
            status_code=504,
            detail=f"Judge0 timeout during {phase}"
        )

    except httpx.HTTPStatusError as exc:
        error_body = exc.response.text[:500]

        raise HTTPException(
            status_code=502,
            detail={
                "message": "Judge0 server error",
                "phase": phase,
                "http_status": exc.response.status_code,
                "response": error_body
            }
        )

    except httpx.RequestError as exc:
        raise HTTPException(
            status_code=503,
            detail=f"Unable to connect to Judge0: {str(exc)[:300]}"
        )

# =========================================
# COMMON HELPERS
# =========================================

def get_subject(db: Session, subject_id: int):
    subject = db.query(Subject).filter(
        Subject.id == subject_id
    ).first()

    if not subject:
        raise HTTPException(
            status_code=404,
            detail="Subject not found"
        )

    return subject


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


def get_student_exercises_query(
    student: User,
    db: Session
):
    profile = db.query(StudentProfile).filter(
        StudentProfile.user_id == student.id
    ).first()

    if not profile:
        return db.query(CodingExercise).filter(
            CodingExercise.id == -1
        )

    query = (
        db.query(CodingExercise)
        .join(
            Subject,
            CodingExercise.subject_id == Subject.id
        )
        .join(
            Course,
            Subject.course_id == Course.id
        )
        .join(
            Branch,
            Course.branch_id == Branch.id
        )
    )

    if profile.course:
        query = query.filter(
            Course.name == profile.course
        )

    if profile.branch:
        query = query.filter(
            Branch.name == profile.branch
        )

    if profile.academic_year is not None:
        query = query.filter(
            Subject.academic_year == profile.academic_year
        )

    if profile.semester is not None:
        query = query.filter(
            Subject.semester == profile.semester
        )

    return query


def get_exercise_for_update(
    exercise_id: int,
    current_user: User,
    db: Session,
    action: str = "edit"
):
    exercise = db.query(CodingExercise).filter(
        CodingExercise.id == exercise_id
    ).first()

    if not exercise:
        raise HTTPException(
            status_code=404,
            detail="Coding exercise not found"
        )

    if current_user.role == "lecturer":

        if exercise.created_by != current_user.id:
            raise HTTPException(
                status_code=403,
                detail=f"You can {action} only your own coding exercises"
            )

        if not exercise.subject_id:
            raise HTTPException(
                status_code=403,
                detail="Exercise is not linked to a subject"
            )

        check_lecturer_subject_access(
            current_user.id,
            exercise.subject_id,
            db
        )

    return exercise


# =========================================
# VIEW CODING EXERCISES
# =========================================

@router.get("/exercises")
def get_exercises(
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):

    query = db.query(CodingExercise)

    if current_user.role == "admin":
        return query.order_by(
            CodingExercise.id.desc()
        ).all()

    elif current_user.role == "lecturer":

        assigned_subject_ids = db.query(
            LecturerSubjectAssignment.subject_id
        ).filter(
            LecturerSubjectAssignment.lecturer_id == current_user.id
        ).all()

        subject_ids = [
            item[0] for item in assigned_subject_ids
        ]

        if not subject_ids:
            return []

        return query.filter(
            CodingExercise.subject_id.in_(subject_ids)
        ).order_by(
            CodingExercise.id.desc()
        ).all()

    elif current_user.role == "student":

        return get_student_exercises_query(
            current_user,
            db
        ).order_by(
            CodingExercise.id.desc()
        ).all()

    raise HTTPException(
        status_code=403,
        detail="You are not allowed to view coding exercises"
    )


# =========================================
# CREATE CODING EXERCISE
# =========================================

@router.post("/exercises")
def create_exercise(
    data: dict,
    lecturer: User = Depends(
        require_roles("lecturer", "admin")
    ),
    db: Session = Depends(get_db)
):

    title = data.get("title")
    problem_statement = data.get("problem_statement")
    subject_id = data.get("subject_id")

    if not title or not problem_statement:
        raise HTTPException(
            status_code=400,
            detail="Title and problem statement are required"
        )

    if not subject_id:
        raise HTTPException(
            status_code=400,
            detail="Subject ID is required"
        )

    try:
        subject_id = int(subject_id)
    except (TypeError, ValueError):
        raise HTTPException(
            status_code=400,
            detail="Invalid subject ID"
        )

    subject = get_subject(db, subject_id)

    if lecturer.role == "lecturer":
        check_lecturer_subject_access(
            lecturer.id,
            subject_id,
            db
        )

    exercise = CodingExercise(
        title=title,
        problem_statement=problem_statement,
        language=data.get("language", "python"),
        sample_input=data.get("sample_input"),
        sample_output=data.get("sample_output"),
        subject_id=subject.id,
        subject_name=subject.name,
        created_by=lecturer.id
    )

    db.add(exercise)
    db.commit()
    db.refresh(exercise)

    return {
        "message": "Coding exercise created successfully",
        "exercise": exercise
    }


# =========================================
# UPDATE CODING EXERCISE
# =========================================

@router.put("/exercises/{exercise_id}")
def update_exercise(
    exercise_id: int,
    data: dict,
    current_user: User = Depends(
        require_roles("lecturer", "admin")
    ),
    db: Session = Depends(get_db)
):

    exercise = get_exercise_for_update(
        exercise_id,
        current_user,
        db,
        action="edit"
    )

    if "subject_id" in data:

        if data["subject_id"] is None:
            raise HTTPException(
                status_code=400,
                detail="Subject ID cannot be empty"
            )

        try:
            new_subject_id = int(data["subject_id"])
        except (TypeError, ValueError):
            raise HTTPException(
                status_code=400,
                detail="Invalid subject ID"
            )

        subject = get_subject(
            db,
            new_subject_id
        )

        if current_user.role == "lecturer":
            check_lecturer_subject_access(
                current_user.id,
                new_subject_id,
                db
            )

        exercise.subject_id = subject.id
        exercise.subject_name = subject.name

    allowed_fields = [
        "title",
        "problem_statement",
        "language",
        "sample_input",
        "sample_output"
    ]

    for field in allowed_fields:
        if field in data:
            setattr(
                exercise,
                field,
                data[field]
            )

    if not exercise.title or not exercise.problem_statement:
        raise HTTPException(
            status_code=400,
            detail="Title and problem statement are required"
        )

    db.commit()
    db.refresh(exercise)

    return {
        "message": "Coding exercise updated successfully",
        "exercise": exercise
    }


# =========================================
# DELETE CODING EXERCISE
# =========================================

@router.delete("/exercises/{exercise_id}")
def delete_exercise(
    exercise_id: int,
    current_user: User = Depends(
        require_roles("lecturer", "admin")
    ),
    db: Session = Depends(get_db)
):

    exercise = get_exercise_for_update(
        exercise_id,
        current_user,
        db,
        action="delete"
    )

    existing_submissions = db.query(
        CodingSubmission
    ).filter(
        CodingSubmission.exercise_id == exercise_id
    ).first()

    if existing_submissions:
        raise HTTPException(
            status_code=409,
            detail="Cannot delete exercise because student submissions exist"
        )

    db.delete(exercise)
    db.commit()

    return {
        "message": "Coding exercise deleted successfully"
    }
# =========================================
# RUN STUDENT CODE
# =========================================

@router.post("/run")
async def run_code(
    data: dict,
    student: User = Depends(
        require_roles("student")
    )
):
    source_code = data.get("source_code")
    language = str(
        data.get("language", "python")
    ).lower().strip()

    stdin = data.get("stdin", "")

    if not isinstance(source_code, str) or not source_code.strip():
        raise HTTPException(
            status_code=400,
            detail="Source code is required"
        )

    if not isinstance(stdin, str):
        raise HTTPException(
            status_code=400,
            detail="Input must be text"
        )

    if len(source_code) > MAX_SOURCE_CODE_LENGTH:
        raise HTTPException(
            status_code=413,
            detail="Source code exceeds the 20,000 character limit"
        )

    if len(stdin) > MAX_STDIN_LENGTH:
        raise HTTPException(
            status_code=413,
            detail="Input exceeds the 10,000 character limit"
        )

    if language not in JUDGE0_LANGUAGES:
        raise HTTPException(
            status_code=400,
            detail="Unsupported programming language"
        )

    result = await execute_with_judge0(
        source_code=source_code,
        language_id=JUDGE0_LANGUAGES[language],
        stdin=stdin
    )

    return {
        "message": "Code execution completed",
        "language": language,
        "result": result
    }

# =========================================
# STUDENT CODE SUBMISSION
# =========================================

@router.post("/submit")
def submit_code(
    data: dict,
    student: User = Depends(
        require_roles("student")
    ),
    db: Session = Depends(get_db)
):

    exercise_id = data.get("exercise_id")
    source_code = data.get("source_code")

    if not exercise_id or not source_code:
        raise HTTPException(
            status_code=400,
            detail="Exercise ID and source code are required"
        )

    try:
        exercise_id = int(exercise_id)
    except (TypeError, ValueError):
        raise HTTPException(
            status_code=400,
            detail="Invalid exercise ID"
        )

    exercise = get_student_exercises_query(
        student,
        db
    ).filter(
        CodingExercise.id == exercise_id
    ).first()

    if not exercise:
        raise HTTPException(
            status_code=404,
            detail="Coding exercise not found or not available for your semester"
        )

    submission = CodingSubmission(
        exercise_id=exercise_id,
        student_id=student.id,
        source_code=source_code,
        status="submitted"
    )

    db.add(submission)
    db.commit()
    db.refresh(submission)

    return {
        "message": "Code submitted successfully",
        "submission_id": submission.id,
        "status": submission.status
    }


# =========================================
# STUDENT'S OWN SUBMISSIONS
# =========================================

@router.get("/my-submissions")
def my_submissions(
    student: User = Depends(
        require_roles("student")
    ),
    db: Session = Depends(get_db)
):

    submissions = db.query(
        CodingSubmission
    ).filter(
        CodingSubmission.student_id == student.id
    ).order_by(
        CodingSubmission.id.desc()
    ).all()

    return submissions
