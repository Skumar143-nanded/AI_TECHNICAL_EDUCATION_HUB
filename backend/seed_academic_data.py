
"""
AI Technical Education Hub
Academic Data Seeder - B.Tech NEP 2020 (2025-26)

Default: Preview only (no database changes)
Apply:    python seed_academic_data.py --apply

Existing records are preserved. Duplicate subjects and notes are skipped.
"""

import argparse
from sqlalchemy.exc import SQLAlchemyError

from database import SessionLocal
from models import Branch, Course, Subject, LearningResource, User


BRANCHES = {
    "Computer Engineering": {
        "code": "CE",
        "semesters": {
            1: [
                "Engineering Mathematics-I",
                "Engineering Physics",
                "Programming in C",
                "Basic Electrical and Electronics Engineering",
            ],
            2: [
                "Engineering Mathematics-II",
                "Engineering Chemistry",
                "Engineering Graphics",
                "Engineering Mechanics",
            ],
            3: [
                "Engineering Mathematics-III",
                "Data Structures",
                "Discrete Mathematics",
                "Object Oriented Programming",
            ],
            4: [
                "Design and Analysis of Algorithms",
                "Computer Architecture and Organisation",
                "Probability and Statistics",
                "Python Programming",
            ],
            5: [
                "Database Management Systems",
                "Operating Systems",
                "Computer Networks",
                "Software Engineering",
            ],
            6: [
                "Theory of Computation",
                "Web Technology",
                "Design Patterns",
                "Artificial Intelligence",
            ],
            7: [
                "Machine Learning",
                "Compiler Design",
                "Cloud Computing",
                "Cyber Security",
            ],
            8: [
                "Deep Learning",
                "Distributed Systems",
                "Internet of Things",
                "Project and Professional Practice",
            ],
        },
    },

    "Information Technology": {
        "code": "IT",
        "semesters": {
            1: [
                "Engineering Mathematics-I",
                "Engineering Physics",
                "Programming in C",
                "Basic Electrical and Electronics Engineering",
            ],
            2: [
                "Engineering Mathematics-II",
                "Engineering Chemistry",
                "Engineering Graphics",
                "Engineering Mechanics",
            ],
            3: [
                "Data Structures",
                "Discrete Mathematics",
                "Object Oriented Programming",
                "Digital Electronics",
            ],
            4: [
                "Database Management Systems",
                "Computer Organization",
                "Probability and Statistics",
                "Python Programming",
            ],
            5: [
                "Operating Systems",
                "Computer Networks",
                "Web Technology",
                "Software Engineering",
            ],
            6: [
                "Information Security",
                "Cloud Computing",
                "Data Warehousing and Mining",
                "Mobile Application Development",
            ],
            7: [
                "Artificial Intelligence",
                "Machine Learning",
                "Internet of Things",
                "Information Technology Project Management",
            ],
            8: [
                "Big Data Analytics",
                "Blockchain Technology",
                "DevOps Engineering",
                "Major Project",
            ],
        },
    },

    "Mechanical Engineering": {
        "code": "ME",
        "semesters": {
            1: [
                "Engineering Mathematics-I",
                "Engineering Physics",
                "Programming in C",
                "Basic Electrical and Electronics Engineering",
            ],
            2: [
                "Engineering Mathematics-II",
                "Engineering Chemistry",
                "Engineering Graphics",
                "Engineering Mechanics",
            ],
            3: [
                "Engineering Mathematics-III",
                "Strength of Materials",
                "Engineering Thermodynamics",
                "Manufacturing Processes",
            ],
            4: [
                "Fluid Mechanics",
                "Theory of Machines",
                "Material Science and Metallurgy",
                "Applied Thermodynamics",
            ],
            5: [
                "Machine Design",
                "Heat Transfer",
                "Manufacturing Technology",
                "Metrology and Quality Control",
            ],
            6: [
                "Refrigeration and Air Conditioning",
                "Internal Combustion Engines",
                "Mechanical Measurements",
                "Industrial Engineering",
            ],
            7: [
                "Finite Element Analysis",
                "CAD/CAM",
                "Automobile Engineering",
                "Production Planning and Control",
            ],
            8: [
                "Robotics and Automation",
                "Computational Fluid Dynamics",
                "Renewable Energy Systems",
                "Major Project",
            ],
        },
    },

    "Civil Engineering": {
        "code": "CEV",
        "semesters": {
            1: [
                "Engineering Mathematics-I",
                "Engineering Physics",
                "Programming in C",
                "Basic Electrical and Electronics Engineering",
            ],
            2: [
                "Engineering Mathematics-II",
                "Engineering Chemistry",
                "Engineering Graphics",
                "Engineering Mechanics",
            ],
            3: [
                "Surveying",
                "Building Materials and Construction",
                "Strength of Materials",
                "Fluid Mechanics",
            ],
            4: [
                "Structural Analysis",
                "Geotechnical Engineering",
                "Concrete Technology",
                "Hydraulics Engineering",
            ],
            5: [
                "Design of Reinforced Concrete Structures",
                "Transportation Engineering",
                "Environmental Engineering",
                "Water Resources Engineering",
            ],
            6: [
                "Design of Steel Structures",
                "Foundation Engineering",
                "Estimation and Costing",
                "Construction Management",
            ],
            7: [
                "Advanced Structural Engineering",
                "Town Planning",
                "Irrigation Engineering",
                "Building Information Modelling",
            ],
            8: [
                "Earthquake Resistant Design",
                "Advanced Geotechnical Engineering",
                "Sustainable Construction",
                "Major Project",
            ],
        },
    },

    "Electrical Engineering": {
        "code": "EE",
        "semesters": {
            1: [
                "Engineering Mathematics-I",
                "Engineering Physics",
                "Programming in C",
                "Basic Electrical and Electronics Engineering",
            ],
            2: [
                "Engineering Mathematics-II",
                "Engineering Chemistry",
                "Engineering Graphics",
                "Engineering Mechanics",
            ],
            3: [
                "Electrical Circuit Analysis",
                "Electrical Machines-I",
                "Electromagnetic Field Theory",
                "Analog Electronics",
            ],
            4: [
                "Electrical Machines-II",
                "Power Systems-I",
                "Digital Electronics",
                "Electrical Measurements and Instrumentation",
            ],
            5: [
                "Power Systems-II",
                "Control Systems",
                "Power Electronics",
                "Microprocessors and Microcontrollers",
            ],
            6: [
                "Electrical Machine Design",
                "Switchgear and Protection",
                "Electrical Drives",
                "Renewable Energy Sources",
            ],
            7: [
                "High Voltage Engineering",
                "Power System Operation and Control",
                "Industrial Automation",
                "Electric Vehicle Technology",
            ],
            8: [
                "Smart Grid Technology",
                "Power System Planning",
                "Energy Management and Auditing",
                "Major Project",
            ],
        },
    },
}


NOTE_UNITS = [
    (
        "Fundamentals and Introduction",
        "Introduction, definitions, objectives, scope and importance",
    ),
    (
        "Core Concepts and Principles",
        "Important concepts, principles, classifications and working methods",
    ),
    (
        "Methods, Design and Applications",
        "Methods, architecture, design considerations and practical applications",
    ),
    (
        "Advanced Topics and Revision",
        "Advanced concepts, problem-solving approach, advantages, limitations and revision",
    ),
]


def get_or_create_branch(db, branch_name, branch_data):
    branch = db.query(Branch).filter(
        Branch.name == branch_name
    ).first()

    if branch:
        return branch, False

    branch = Branch(
        name=branch_name,
        code=branch_data["code"],
        description="B.Tech Engineering Branch - NEP 2020",
    )
    db.add(branch)
    db.flush()
    return branch, True


def get_or_create_course(db, branch, branch_name):
    course_name = f"BE {branch_name}"

    course = db.query(Course).filter(
        Course.name == course_name,
        Course.branch_id == branch.id,
    ).first()

    if course:
        return course, False

    course = Course(
        name=course_name,
        level="BE",
        duration_years=4,
        branch_id=branch.id,
    )
    db.add(course)
    db.flush()
    return course, True


def get_or_create_subject(db, course, semester, subject_name):
    subject = db.query(Subject).filter(
        Subject.course_id == course.id,
        Subject.semester == semester,
        Subject.name == subject_name,
    ).first()

    if subject:
        return subject, False

    subject_code = (
        f"{course.branch_id}-S{semester}-"
        f"{abs(hash(subject_name)) % 100000:05d}"
    )

    subject = Subject(
        name=subject_name,
        code=subject_code,
        course_id=course.id,
        semester=semester,
        academic_year=((semester + 1) // 2),
        description=(
            "2025-26 B.Tech NEP 2020 aligned study subject. "
            "Draft subject - verify with the applicable DBATU syllabus."
        ),
    )
    db.add(subject)
    db.flush()
    return subject, True


def get_or_create_notes(db, subject, lecturer_id):
    added = 0
    skipped = 0

    for unit_number, (unit_title, topic) in enumerate(NOTE_UNITS, start=1):
        note_title = f"{subject.name} - Unit {unit_number}: {unit_title}"

        existing = db.query(LearningResource).filter(
            LearningResource.subject_id == subject.id,
            LearningResource.title == note_title,
            LearningResource.resource_type == "notes",
        ).first()

        if existing:
            skipped += 1
            continue

        content = f"""
SUBJECT: {subject.name}

UNIT {unit_number}: {unit_title}

1. Introduction
{topic} related to {subject.name}.

2. Learning Objectives
- Understand the basic terminology of {subject.name}.
- Explain the important concepts and principles.
- Identify the major components and their functions.
- Relate theoretical concepts to practical applications.

3. Detailed Study
Study the fundamental concepts of {subject.name}.
Understand the definitions, classifications, principles,
working methods and important characteristics.

4. Practical Applications
Explore how the concepts of {subject.name} are used in
engineering problems, real-world systems and practical work.

5. Important Revision Points
- Revise all important definitions.
- Understand diagrams and working principles.
- Practise relevant numerical problems where applicable.
- Prepare short notes on important concepts.

NOTE:
This is an AI-generated study-note draft for learning support.
It is not an official DBATU publication. Verify the topics,
examples and depth against the applicable 2025-26 syllabus.
"""

        note = LearningResource(
            title=note_title,
            description=(
                f"Unit {unit_number}: {unit_title}. "
                "AI-generated draft study material - verify with DBATU syllabus."
            ),
            content=content.strip(),
            resource_type="notes",
            file_url=None,
            subject_name=subject.name,
            subject_id=subject.id,
            uploaded_by=lecturer_id,
        )

        db.add(note)
        added += 1

    return added, skipped


def run_seed(apply_changes=False):
    db = SessionLocal()

    counts = {
        "branches_added": 0,
        "courses_added": 0,
        "subjects_added": 0,
        "subjects_existing": 0,
        "notes_added": 0,
        "notes_existing": 0,
    }

    try:
        lecturer = db.query(User).filter(
            User.role.in_(["lecturer", "admin"]),
            User.is_active.is_(True),
        ).order_by(User.id.asc()).first()

        if not lecturer:
            raise RuntimeError(
                "Active Lecturer/Admin account not found. "
                "Create or activate a Lecturer/Admin account before seeding."
            )

        print("\nAI Technical Education Hub - Academic Seed")
        print("-----------------------------------------")
        print(f"Mode: {'APPLY' if apply_changes else 'PREVIEW'}")
        print(f"Notes will be linked to User ID: {lecturer.id}\n")

        for branch_name, branch_data in BRANCHES.items():
            branch, branch_added = get_or_create_branch(
                db, branch_name, branch_data
            )
            counts["branches_added"] += int(branch_added)

            course, course_added = get_or_create_course(
                db, branch, branch_name
            )
            counts["courses_added"] += int(course_added)

            print(f"\nBRANCH: {branch_name}")
            print(f"COURSE: {course.name}")

            for semester, subject_names in branch_data["semesters"].items():
                print(f"\n  Semester {semester}")

                for subject_name in subject_names:
                    subject, subject_added = get_or_create_subject(
                        db, course, semester, subject_name
                    )

                    if subject_added:
                        counts["subjects_added"] += 1
                    else:
                        counts["subjects_existing"] += 1

                    notes_added, notes_existing = get_or_create_notes(
                        db, subject, lecturer.id
                    )

                    counts["notes_added"] += notes_added
                    counts["notes_existing"] += notes_existing

                    status = "NEW" if subject_added else "EXISTS"
                    print(
                        f"    [{status}] {subject_name} | "
                        f"New notes: {notes_added}, "
                        f"Existing notes: {notes_existing}"
                    )

        print("\n-----------------------------------------")
        print("SEED SUMMARY")
        for key, value in counts.items():
            print(f"{key}: {value}")

        if apply_changes:
            db.commit()
            print("\nSUCCESS: Academic data saved to database.")
        else:
            db.rollback()
            print("\nPREVIEW ONLY: No database changes were saved.")
            print("Run with --apply to save the data.")

    except Exception as error:
        db.rollback()
        print("\nERROR: Database changes rolled back.")
        print(str(error))
        raise

    finally:
        db.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(
        description="Seed B.Tech NEP 2020 academic data"
    )
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Save academic data to the database",
    )
    args = parser.parse_args()

    run_seed(apply_changes=args.apply)
