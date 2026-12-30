
from datetime import datetime

from sqlalchemy import (
    Column,
    Integer,
    String,
    Boolean,
    DateTime,
     Date,
     Time,
    ForeignKey,
    UniqueConstraint,
     Index,
    Text,
    Float
)

from sqlalchemy.orm import relationship

from database import Base


# =====================================
# USER TABLE
# =====================================

class User(Base):

    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    full_name = Column(String(120), nullable=False)
    email = Column(String(180), unique=True, index=True, nullable=False)
    mobile = Column(String(20), unique=True, nullable=True)
    password_hash = Column(String(255), nullable=False)

    role = Column(
        String(20),
        default="student",
        nullable=False
    )


    is_active = Column(Boolean, default=True)
    created_at = Column(DateTime, default=datetime.utcnow)

    student_profile = relationship(
        "StudentProfile",
        back_populates="user",
        uselist=False
    )

    lecturer_profile = relationship(
        "LecturerProfile",
        back_populates="user",
        uselist=False
    )


# =====================================
# STUDENT PROFILE TABLE
# =====================================

class StudentProfile(Base):

    __tablename__ = "student_profiles"

    id = Column(Integer, primary_key=True, index=True)

    user_id = Column(
        Integer,
        ForeignKey("users.id"),
        unique=True,
        nullable=False
    )

    enrollment_no = Column(String(60), unique=True, nullable=True)

    # Legacy text fields retained for backward compatibility
    branch = Column(String(120), nullable=True)
    course = Column(String(120), nullable=True)

    # Hierarchy links for Program -> Branch -> Course
    branch_id = Column(
        Integer,
        ForeignKey("branches.id"),
        nullable=True,
        index=True
    )
    course_id = Column(
        Integer,
        ForeignKey("courses.id"),
        nullable=True,
        index=True
    )

    academic_year = Column(Integer, nullable=True)
    semester = Column(Integer, nullable=True)

    user = relationship(
        "User",
        back_populates="student_profile"
    )


# =====================================
# LECTURER PROFILE TABLE
# =====================================

class LecturerProfile(Base):

    __tablename__ = "lecturer_profiles"

    id = Column(Integer, primary_key=True, index=True)

    user_id = Column(
        Integer,
        ForeignKey("users.id"),
        unique=True,
        nullable=False
    )

    employee_id = Column(String(60), unique=True, nullable=True)
    department = Column(String(120), nullable=True)
    designation = Column(String(120), nullable=True)
    qualification = Column(String(120), nullable=True)
    experience = Column(Integer, nullable=True)
    profile_photo = Column(String(500), nullable=True)

    user = relationship(
        "User",
        back_populates="lecturer_profile"
    )

# =====================================
# PROGRAM TABLE
# =====================================

class Program(Base):

    __tablename__ = "programs"
    __table_args__ = (
        UniqueConstraint("name", name="uq_programs_name"),
        UniqueConstraint("code", name="uq_programs_code"),
    )

    id = Column(Integer, primary_key=True, index=True)

    name = Column(String(120), unique=True, nullable=False)
    code = Column(String(30), unique=True, nullable=False)
    description = Column(String(500), nullable=True)

    is_active = Column(Boolean, default=True, nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow)
# =====================================
# BRANCH TABLE
# =====================================

class Branch(Base):

    __tablename__ = "branches"

    __table_args__ = (
        UniqueConstraint(
            "program_id",
            "name",
            name="uq_branches_program_name"
        ),
        UniqueConstraint(
            "program_id",
            "code",
            name="uq_branches_program_code"
        ),
    )

    id = Column(Integer, primary_key=True, index=True)

    name = Column(String(120), nullable=False)

    code = Column(String(30), nullable=True)

    description = Column(String(500), nullable=True)

    program_id = Column(
    Integer,
    ForeignKey(
        "programs.id",
        name="fk_branches_program_id_programs"
    ),
    nullable=False,
    index=True
)

    is_active = Column(
        Boolean,
        default=True,
        nullable=False
    )

    program = relationship("Program")
# =====================================
# COURSE TABLE
# =====================================

class Course(Base):

    __tablename__ = "courses"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(120), nullable=False)
    level = Column(String(50), default="BE")
    duration_years = Column(Integer, default=4)
    branch_id = Column(Integer, ForeignKey("branches.id"), nullable=True)
    is_active = Column(Boolean, default=True, nullable=False)


# =====================================
# SUBJECT TABLE
# =====================================

class Subject(Base):

    __tablename__ = "subjects"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(150), nullable=False)
    code = Column(String(50), nullable=True)

    course_id = Column(
        Integer,
        ForeignKey("courses.id"),
        nullable=False
    )

    semester = Column(Integer, nullable=True)
    academic_year = Column(Integer, nullable=True)
    description = Column(Text, nullable=True)
    is_active = Column(Boolean, default=True, nullable=False)


# =====================================
# SUBJECT SYLLABUS TABLE
# =====================================

class SubjectSyllabus(Base):

    __tablename__ = "subject_syllabus"

    __table_args__ = (
        UniqueConstraint(
            "subject_id",
            "unit_number",
            name="uq_subject_syllabus_unit"
        ),
    )

    id = Column(Integer, primary_key=True, index=True)

    subject_id = Column(
        Integer,
        ForeignKey("subjects.id"),
        nullable=False,
        index=True
    )

    unit_number = Column(Integer, nullable=False)

    title = Column(String(200), nullable=False)

    content = Column(Text, nullable=True)

    learning_outcomes = Column(Text, nullable=True)

    created_by = Column(
        Integer,
        ForeignKey("users.id"),
        nullable=False
    )

    created_at = Column(
        DateTime,
        default=datetime.utcnow,
        nullable=False
    )

    updated_at = Column(
        DateTime,
        default=datetime.utcnow,
        onupdate=datetime.utcnow,
        nullable=False
    )

# =====================================
# LECTURER SUBJECT ASSIGNMENT TABLE
# =====================================

class LecturerSubjectAssignment(Base):

    __tablename__ = "lecturer_subject_assignments"

    __table_args__ = (
        UniqueConstraint(
            "lecturer_id",
            "subject_id",
            name="uq_lecturer_subject"
        ),
    )

    id = Column(Integer, primary_key=True, index=True)

    lecturer_id = Column(
        Integer,
        ForeignKey("users.id"),
        nullable=False,
        index=True
    )

    subject_id = Column(
        Integer,
        ForeignKey("subjects.id"),
        nullable=False,
        index=True
    )

    assigned_by = Column(
        Integer,
        ForeignKey("users.id"),
        nullable=False
    )

    assigned_at = Column(
        DateTime,
        default=datetime.utcnow,
        nullable=False
    )


# =====================================
# LEARNING RESOURCE TABLE
# =====================================

class LearningResource(Base):

    __tablename__ = "learning_resources"

    id = Column(Integer, primary_key=True, index=True)
    title = Column(String(200), nullable=False)
    description = Column(String(1000), nullable=True)
    content = Column(Text, nullable=True)
    resource_type = Column(String(40), default="notes")
    file_url = Column(String(500), nullable=True)
    subject_name = Column(String(150), nullable=True)
    subject_id = Column(Integer, ForeignKey("subjects.id"), nullable=True)
    uploaded_by = Column(Integer, ForeignKey("users.id"), nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow)


# =====================================
# PRACTICAL TABLE
# =====================================

class Practical(Base):

    __tablename__ = "practicals"

    id = Column(Integer, primary_key=True, index=True)
    title = Column(String(200), nullable=False)
    aim = Column(String(1000), nullable=True)
    theory = Column(Text, nullable=True)
    procedure = Column(Text, nullable=True)
    program_code = Column(Text, nullable=True)
    output_text = Column(Text, nullable=True)

    subject_id = Column(
        Integer,
        ForeignKey("subjects.id"),
        nullable=True,
        index=True
    )

    subject_name = Column(String(150), nullable=True)

    practical_type = Column(
        String(30),
        default="HUB_ADDITIONAL",
        nullable=False
    )

    syllabus_reference = Column(String(300), nullable=True)

    created_by = Column(
        Integer,
        ForeignKey("users.id"),
        nullable=False
    )


# =====================================
# CODING EXERCISE TABLE
# =====================================

class CodingExercise(Base):

    __tablename__ = "coding_exercises"

    id = Column(
        Integer,
        primary_key=True,
        index=True
    )

    title = Column(
        String(200),
        nullable=False
    )

    problem_statement = Column(
        Text,
        nullable=False
    )

    language = Column(
        String(50),
        default="python"
    )

    sample_input = Column(
        Text,
        nullable=True
    )

    sample_output = Column(
        Text,
        nullable=True
    )

    subject_id = Column(
        Integer,
        ForeignKey("subjects.id"),
        nullable=True,
        index=True
    )

    subject_name = Column(
        String(150),
        nullable=True
    )

    created_by = Column(
        Integer,
        ForeignKey("users.id"),
        nullable=False
    )
# =====================================
# CODING SUBMISSION TABLE
# =====================================

class CodingSubmission(Base):

    __tablename__ = "coding_submissions"

    id = Column(Integer, primary_key=True, index=True)
    exercise_id = Column(Integer, ForeignKey("coding_exercises.id"))
    student_id = Column(Integer, ForeignKey("users.id"))
    source_code = Column(Text, nullable=False)
    status = Column(String(40), default="submitted")
    submitted_at = Column(DateTime, default=datetime.utcnow)


# =====================================
# MCQ QUESTIONS TABLE
# =====================================

class MCQQuestion(Base):

    __tablename__ = "mcq_questions"

    id = Column(Integer, primary_key=True, index=True)

    question = Column(Text, nullable=False)

    option_a = Column(String(500), nullable=False)
    option_b = Column(String(500), nullable=False)
    option_c = Column(String(500), nullable=False)
    option_d = Column(String(500), nullable=False)

    correct_option = Column(String(1), nullable=False)

    explanation = Column(Text, nullable=True)

    # Subject-wise MCQ mapping
    subject_id = Column(
        Integer,
        ForeignKey("subjects.id"),
        nullable=True,
        index=True
    )

    # Old field kept for backward compatibility
    subject_name = Column(String(150), nullable=True)

    created_by = Column(
        Integer,
        ForeignKey("users.id"),
        nullable=False
    )
# =====================================
# EXAM RESULTS TABLE
# =====================================

class ExamResult(Base):

    __tablename__ = "exam_results"

    id = Column(Integer, primary_key=True, index=True)
    student_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    exam_name = Column(String(200), nullable=False)
    subject_name = Column(String(150), nullable=True)
    total_marks = Column(Integer, default=0)
    obtained_marks = Column(Integer, default=0)
    attempted_at = Column(DateTime, default=datetime.utcnow)


# =====================================
# QUESTION PAPERS TABLE
# =====================================

class QuestionPaper(Base):

    __tablename__ = "question_papers"

    id = Column(Integer, primary_key=True, index=True)
    title = Column(String(200), nullable=False)
    university = Column(String(150), nullable=True)
    year = Column(Integer, nullable=True)
    semester = Column(Integer, nullable=True)
    subject_name = Column(String(150), nullable=True)
    file_url = Column(String(500), nullable=True)
    uploaded_by = Column(Integer, ForeignKey("users.id"), nullable=False)


# =====================================
# VIDEO LECTURES TABLE
# =====================================

class VideoLecture(Base):

    __tablename__ = "video_lectures"

    id = Column(Integer, primary_key=True, index=True)
    title = Column(String(200), nullable=False)
    description = Column(Text, nullable=True)
    video_url = Column(String(500), nullable=False)

    subject_id = Column(
        Integer,
        ForeignKey("subjects.id"),
        nullable=True,
        index=True
    )

    subject_name = Column(String(150), nullable=True)
    uploaded_by = Column(Integer, ForeignKey("users.id"), nullable=False)


# =====================================
# AI TUTOR CONVERSATIONS TABLE
# =====================================

class TutorConversation(Base):

    __tablename__ = "tutor_conversations"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    question = Column(Text, nullable=False)
    answer = Column(Text, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)


# =====================================
# PROJECTS TABLE
# =====================================

class Project(Base):

    __tablename__ = "projects"

    id = Column(Integer, primary_key=True, index=True)
    title = Column(String(200), nullable=False)
    description = Column(Text, nullable=True)
    technology = Column(String(200), nullable=True)
    difficulty = Column(String(50), default="beginner")

    project_type = Column(
        String(30),
        default="mini",
        nullable=False
    )

    subject_name = Column(String(150), nullable=True)
    file_url = Column(String(500), nullable=True)
    created_by = Column(Integer, ForeignKey("users.id"))


# =====================================
# VIVA QUESTIONS TABLE
# =====================================

class VivaQuestion(Base):

    __tablename__ = "viva_questions"

    id = Column(Integer, primary_key=True, index=True)
    question = Column(Text, nullable=False)
    answer = Column(Text, nullable=True)
    subject_name = Column(String(150), nullable=True)
    created_by = Column(Integer, ForeignKey("users.id"), nullable=False)


# =====================================
# INTERNSHIP AND PLACEMENT TABLE
# =====================================

class PlacementOpportunity(Base):

    __tablename__ = "placement_opportunities"

    id = Column(Integer, primary_key=True, index=True)
    title = Column(String(200), nullable=False)
    company = Column(String(150), nullable=True)
    opportunity_type = Column(String(50), default="internship")
    description = Column(Text, nullable=True)
    apply_url = Column(String(500), nullable=True)
    last_date = Column(DateTime, nullable=True)
    created_by = Column(Integer, ForeignKey("users.id"), nullable=False)


# =====================================
# SUBSCRIPTION TABLE
# =====================================

class Subscription(Base):

    __tablename__ = "subscriptions"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    plan_name = Column(String(100), default="basic")
    amount = Column(Float, default=0)
    status = Column(String(30), default="pending")
    start_date = Column(DateTime, nullable=True)
    end_date = Column(DateTime, nullable=True)


# =====================================
# NOTIFICATION TABLE
# =====================================

class Notification(Base):

    __tablename__ = "notifications"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    title = Column(String(200), nullable=False)
    message = Column(Text, nullable=False)
    is_read = Column(Boolean, default=False)
    created_at = Column(DateTime, default=datetime.utcnow)


# =====================================
# PASSWORD RESET OTP TABLE
# =====================================

class PasswordResetOTP(Base):

    __tablename__ = "password_reset_otps"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    otp_hash = Column(String(64), nullable=False)
    expires_at = Column(DateTime, nullable=False)
    attempts = Column(Integer, default=0)
    used_at = Column(DateTime, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)


# =====================================
# STUDENT MODULE PROGRESS TABLE
# =====================================

class StudentModuleProgress(Base):

    __tablename__ = "student_module_progress"

    id = Column(Integer, primary_key=True, index=True)

    student_id = Column(
        Integer,
        ForeignKey("users.id"),
        nullable=False,
        index=True
    )

    module_name = Column(String(100), nullable=False)
    content_id = Column(Integer, nullable=False)
    status = Column(String(30), default="completed", nullable=False)
    completed_at = Column(DateTime, default=datetime.utcnow)

# =====================================
# STUDENT READING SESSION
# =====================================

class StudentReadingSession(Base):

    __tablename__ = "student_reading_sessions"

    id = Column(Integer, primary_key=True, index=True)

    student_id = Column(
        Integer,
        ForeignKey("users.id"),
        nullable=False,
        index=True
    )

    module_name = Column(
        String(100),
        nullable=False
    )

    content_id = Column(
        Integer,
        nullable=False
    )

    active_seconds = Column(
        Integer,
        default=0,
        nullable=False
    )

    last_heartbeat_at = Column(
        DateTime,
        nullable=True
    )

    is_completed = Column(
        Boolean,
        default=False,
        nullable=False
    )

    created_at = Column(
        DateTime,
        default=datetime.utcnow
    )


# =====================================
# HOD BRANCH ASSIGNMENT TABLE
# One HOD = One Branch
# One Branch = One HOD
# =====================================

class HODBranchAssignment(Base):

    __tablename__ = "hod_branch_assignments"

    __table_args__ = (
        UniqueConstraint(
            "hod_user_id",
            name="uq_hod_branch_hod"
        ),
        UniqueConstraint(
            "branch_id",
            name="uq_hod_branch_branch"
        ),
    )

    id = Column(Integer, primary_key=True, index=True)

    hod_user_id = Column(
        Integer,
        ForeignKey("users.id"),
        nullable=False,
        index=True
    )

    branch_id = Column(
        Integer,
        ForeignKey("branches.id"),
        nullable=False,
        index=True
    )

    assigned_by = Column(
        Integer,
        ForeignKey("users.id"),
        nullable=False
    )

    assigned_at = Column(
        DateTime,
        default=datetime.utcnow,
        nullable=False
    )

# ============================================
