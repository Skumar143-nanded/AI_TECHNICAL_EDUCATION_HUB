from database import SessionLocal
from models import Course, Branch, Subject, SubjectSyllabus

db = SessionLocal()

try:
    courses = db.query(Course).order_by(Course.id).all()

    print("\n========== COURSE / BRANCH REPORT ==========")

    for course in courses:
        branch = None

        if course.branch_id:
            branch = db.query(Branch).filter(
                Branch.id == course.branch_id
            ).first()

        print("\n--------------------------------------------")
        print(f"Course ID: {course.id}")
        print(f"Course: {course.name}")
        print(f"Level: {course.level}")
        print(f"Branch: {branch.name if branch else 'Not mapped'}")

        subjects = db.query(Subject).filter(
            Subject.course_id == course.id
        ).order_by(
            Subject.academic_year,
            Subject.semester,
            Subject.id
        ).all()

        print(f"Total Subjects: {len(subjects)}")

        for subject in subjects:
            units = db.query(SubjectSyllabus).filter(
                SubjectSyllabus.subject_id == subject.id
            ).order_by(
                SubjectSyllabus.unit_number
            ).all()

            print(
                f"\n  Subject ID: {subject.id}"
                f" | {subject.name}"
                f" | Code: {subject.code}"
                f" | Year: {subject.academic_year}"
                f" | Semester: {subject.semester}"
                f" | Syllabus Units: {len(units)}"
            )

            for unit in units:
                print(
                    f"      Unit {unit.unit_number}: {unit.title}"
                )

    print("\n========== REPORT COMPLETED ==========")

finally:
    db.close()
