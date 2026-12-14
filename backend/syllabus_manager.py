
import argparse
from sqlalchemy import func

from database import SessionLocal
from models import Subject, SubjectSyllabus, User


ADMIN_ID = 1
UNITS_PER_SUBJECT = 5

AI_LABEL = "[AI-GENERATED - NOT OFFICIAL DBATU SYLLABUS]"


# Subject name नुसार विषयविशिष्ट syllabus topics
TOPIC_TEMPLATES = {
    "mathematics": [
        ("Fundamentals and Core Concepts", "Basic concepts, definitions, properties and mathematical methods related to {subject}."),
        ("Methods and Problem Solving", "Important methods, formulae, derivations and numerical problem-solving techniques in {subject}."),
        ("Advanced Applications", "Advanced concepts, analytical methods and applications of {subject} in engineering."),
        ("Practical and Engineering Applications", "Engineering case studies, numerical applications and real-world problem solving using {subject}."),
        ("Revision and Applied Problems", "Integrated problems, application-based exercises and revision of the complete subject {subject}."),
    ],
    "physics": [
        ("Fundamentals of Engineering Physics", "Units, measurements, physical quantities and fundamental principles related to {subject}."),
        ("Mechanics and Material Properties", "Relevant physical laws, mechanical properties, energy and material behaviour."),
        ("Waves, Optics and Modern Concepts", "Wave phenomena, optics, modern physics and their engineering applications."),
        ("Electrical and Applied Physics", "Electrical, magnetic, thermal and other relevant physical phenomena."),
        ("Experiments and Engineering Applications", "Laboratory experiments, observations, numerical problems and engineering applications."),
    ],
    "chemistry": [
        ("Fundamentals of Engineering Chemistry", "Atomic structure, chemical bonding, chemical reactions and fundamental concepts."),
        ("Water and Environmental Chemistry", "Water quality, treatment methods, hardness, corrosion and environmental considerations."),
        ("Materials and Industrial Chemistry", "Polymers, fuels, materials, industrial chemicals and their properties."),
        ("Electrochemistry and Applied Chemistry", "Electrochemical principles, batteries, corrosion prevention and industrial applications."),
        ("Practical and Sustainable Applications", "Chemical testing, laboratory methods, safety and sustainable engineering applications."),
    ],
    "programming": [
        ("Programming Fundamentals", "Problem-solving methods, algorithms, flowcharts, programming environment and basic syntax of {subject}."),
        ("Control Structures and Functions", "Decision-making, loops, modular programming, functions and parameter passing."),
        ("Data Structures and Object-Oriented Concepts", "Data organization, abstraction, modularity and relevant programming concepts."),
        ("Files, Libraries and Application Development", "File handling, libraries, debugging, testing and application development."),
        ("Practical Applications and Mini Project", "Programming exercises, case studies, practical implementation and a subject-based mini project."),
    ],
    "computer": [
        ("Fundamentals and Architecture", "Basic concepts, terminology, components and working principles of {subject}."),
        ("Core Technologies and Methods", "Important techniques, models, algorithms, standards and implementation methods."),
        ("Advanced Concepts and Design", "Advanced concepts, architecture, design approaches and performance considerations."),
        ("Implementation and Practical Applications", "Tools, practical implementation, configuration, testing and troubleshooting."),
        ("Case Studies and Emerging Trends", "Real-world applications, case studies, current technologies and future developments."),
    ],
    "mechanical": [
        ("Engineering Fundamentals", "Basic principles, terminology, engineering units and fundamental concepts of {subject}."),
        ("Materials, Components and Design", "Engineering materials, components, properties, selection and design considerations."),
        ("Analysis and Working Principles", "Mathematical analysis, operating principles, mechanisms and engineering calculations."),
        ("Manufacturing and Practical Applications", "Manufacturing methods, equipment, workshop practices and industrial applications."),
        ("Maintenance, Safety and Case Studies", "Inspection, maintenance, safety procedures, troubleshooting and industrial case studies."),
    ],
    "civil": [
        ("Fundamentals and Engineering Materials", "Basic civil engineering principles, construction materials, properties and standards."),
        ("Surveying, Analysis and Design", "Relevant surveying methods, calculations, analysis and design principles."),
        ("Construction Methods and Technology", "Construction processes, equipment, techniques and quality requirements."),
        ("Infrastructure and Practical Applications", "Infrastructure planning, field applications, project execution and measurements."),
        ("Sustainability, Safety and Case Studies", "Environmental considerations, safety, maintenance and practical case studies."),
    ],
    "electrical": [
        ("Electrical Fundamentals", "Electrical quantities, circuit laws, basic components and fundamental principles of {subject}."),
        ("Circuit Analysis and Electrical Machines", "Relevant circuit analysis, machine principles, operating characteristics and calculations."),
        ("Power Systems and Control", "Power generation, transmission, distribution, protection and control concepts."),
        ("Measurements and Practical Applications", "Electrical instruments, measurement methods, laboratory experiments and testing."),
        ("Safety, Applications and Emerging Technologies", "Electrical safety, industrial applications, energy efficiency and modern technologies."),
    ],
    "civil_general": [
        ("Fundamentals and Principles", "Fundamental concepts, definitions, engineering principles and relevant standards of {subject}."),
        ("Methods and Technical Analysis", "Important methods, calculations, analysis techniques and design considerations."),
        ("Materials, Systems and Processes", "Relevant materials, systems, components and engineering processes."),
        ("Practical Implementation", "Field applications, laboratory methods, measurements and practical exercises."),
        ("Applications and Case Studies", "Real-world applications, project examples, safety and current developments."),
    ],
    "general": [
        ("Introduction and Fundamentals", "Introduction, scope, terminology, fundamental concepts and importance of {subject}."),
        ("Core Principles and Concepts", "Major principles, classifications, methods and important concepts of {subject}."),
        ("Methods, Analysis and Applications", "Technical methods, analytical approaches, problem-solving and applications."),
        ("Practical Work and Implementation", "Practical exercises, tools, procedures, implementation and relevant case studies."),
        ("Advanced Applications and Revision", "Advanced topics, current developments, integrated applications and revision exercises."),
    ],
}


def choose_template(subject_name):
    name = subject_name.lower()

    if any(x in name for x in ["mathematics", "maths", "probability", "statistics"]):
        return TOPIC_TEMPLATES["mathematics"]

    if any(x in name for x in ["physics"]):
        return TOPIC_TEMPLATES["physics"]

    if any(x in name for x in ["chemistry"]):
        return TOPIC_TEMPLATES["chemistry"]

    if any(x in name for x in ["programming", "python", "java", "c language", "coding"]):
        return TOPIC_TEMPLATES["programming"]

    if any(x in name for x in ["computer", "software", "database", "network",
                               "artificial intelligence", "machine learning",
                               "cyber", "cloud", "web", "operating system",
                               "data structure", "algorithm", "compiler"]):
        return TOPIC_TEMPLATES["computer"]

    if any(x in name for x in ["mechanical", "manufacturing", "thermodynamics",
                               "machine", "automobile", "production", "fluid"]):
        return TOPIC_TEMPLATES["mechanical"]

    if any(x in name for x in ["civil", "surveying", "construction",
                               "structural", "concrete", "transportation"]):
        return TOPIC_TEMPLATES["civil"]

    if any(x in name for x in ["electrical", "electronics", "power system",
                               "circuit", "control system", "energy"]):
        return TOPIC_TEMPLATES["electrical"]

    return TOPIC_TEMPLATES["general"]


def build_units(subject):
    template = choose_template(subject.name)
    units = []

    for number, (unit_title, description) in enumerate(template, start=1):
        title = f"{AI_LABEL} Unit {number}: {unit_title}"

        content = (
            f"Subject: {subject.name}\n"
            f"Subject Code: {subject.code or 'Not specified'}\n"
            f"Semester: {subject.semester or 'Not specified'}\n\n"
            f"Unit {number}: {unit_title}\n\n"
            f"Overview:\n{description.format(subject=subject.name)}\n\n"
            "Suggested study areas:\n"
            f"1. Understand the basic concepts of {subject.name}.\n"
            f"2. Study important definitions, principles and terminology.\n"
            f"3. Learn relevant methods, techniques and procedures.\n"
            f"4. Solve suitable examples and application-based problems.\n"
            f"5. Study practical applications and engineering case studies.\n\n"
            "Note: This is an AI-generated indicative learning outline. "
            "It is not an official DBATU syllabus. Students and lecturers "
            "must verify topics against the applicable university syllabus."
        )

        outcomes = (
            f"After completing this unit, students should be able to:\n"
            f"1. Explain the fundamental concepts of {subject.name} covered in this unit.\n"
            "2. Identify and describe important principles and terminology.\n"
            "3. Apply relevant methods to solve basic problems.\n"
            "4. Relate the concepts to suitable engineering applications."
        )

        units.append({
            "subject_id": subject.id,
            "unit_number": number,
            "title": title,
            "content": content,
            "learning_outcomes": outcomes,
            "created_by": ADMIN_ID,
        })

    return units


def main():
    parser = argparse.ArgumentParser(
        description="Preview or import AI-generated indicative syllabus units."
    )
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Save missing syllabus units to the database."
    )
    args = parser.parse_args()

    db = SessionLocal()

    try:
        admin = db.query(User).filter(
            User.id == ADMIN_ID,
            func.lower(User.role) == "admin"
        ).first()

        if not admin:
            print("ERROR: Admin user ID 1 was not found.")
            print("No database changes made.")
            return

        subjects = db.query(Subject).order_by(
            Subject.course_id,
            Subject.semester,
            Subject.id
        ).all()

        if not subjects:
            print("No subjects found in database.")
            return

        existing_rows = db.query(
            SubjectSyllabus.subject_id,
            SubjectSyllabus.unit_number
        ).all()

        existing = set(existing_rows)

        new_rows = []
        subject_with_missing_units = 0

        for subject in subjects:
            subject_units = build_units(subject)
            missing_for_subject = 0

            for unit in subject_units:
                key = (unit["subject_id"], unit["unit_number"])

                if key not in existing:
                    new_rows.append(
                        SubjectSyllabus(**unit)
                    )
                    missing_for_subject += 1

            if missing_for_subject:
                subject_with_missing_units += 1

        print("\n===== SYLLABUS IMPORT REPORT =====")
        print("Subjects found:", len(subjects))
        print("Subjects needing syllabus:", subject_with_missing_units)
        print("Existing syllabus units skipped:", len(existing))
        print("New units ready:", len(new_rows))
        print("Expected units per subject:", UNITS_PER_SUBJECT)

        print("\n===== SAMPLE PREVIEW =====")
        for subject in subjects[:3]:
            print(f"\nSubject: {subject.name}")
            print(f"Code: {subject.code or 'N/A'}")
            print(f"Semester: {subject.semester or 'N/A'}")

            for unit in build_units(subject):
                key = (unit["subject_id"], unit["unit_number"])
                if key not in existing:
                    print(f"  {unit['title']}")
                    print(f"  {unit['learning_outcomes'].splitlines()[0]}")
        
        if not args.apply:
            print("\nPREVIEW ONLY. Database was NOT changed.")
            print("After checking the preview, run:")
            print("python .\\syllabus_manager.py --apply")
            return

        if not new_rows:
            print("\nNo missing units. Database was not changed.")
            return

        db.add_all(new_rows)
        db.commit()

        print("\nSUCCESS: Syllabus units saved.")
        print("Inserted units:", len(new_rows))
        print("Existing units were not overwritten.")

    except Exception as error:
        db.rollback()
        print("\nERROR: Import failed.")
        print(str(error))
        print("Database transaction rolled back.")

    finally:
        db.close()


if __name__ == "__main__":
    main()
