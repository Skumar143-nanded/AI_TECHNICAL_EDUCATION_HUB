
import argparse
from sqlalchemy import func

from database import SessionLocal
from models import Practical, Subject, Course, Branch, User


# These are starter practical ideas, NOT verified DBATU experiments.
# Year and semester are automatically taken from the mapped Subject.

COMMON_PRACTICALS = {
    "Programming in C": [
        "C program using data types and operators",
        "C programs using decision statements and loops",
        "C programs using arrays and strings",
        "C programs using user-defined functions",
        "C programs using pointers",
    ],
    "Engineering Physics": [
        "Determine the focal length of a convex lens",
        "Study the characteristics of a semiconductor diode",
        "Determine the wavelength using a diffraction grating",
        "Study basic electrical and optical measurement instruments",
    ],
    "Engineering Chemistry": [
        "Determine hardness of a water sample",
        "Determine pH of given water samples",
        "Determine concentration using acid-base titration",
        "Study corrosion and its prevention",
    ],
    "Engineering Graphics": [
        "Draw orthographic projections of simple objects",
        "Draw projections of standard solids",
        "Prepare sectional views of solids",
        "Prepare isometric views of engineering objects",
    ],
}

BRANCH_PRACTICALS = {
    "Computer Engineering": {
        "Data Structures": [
            "Implement stack and queue using arrays",
            "Implement singly and doubly linked lists",
            "Implement binary search tree operations",
            "Implement searching and sorting algorithms",
            "Implement graph traversal using BFS and DFS",
        ],
        "Object Oriented Programming": [
            "Demonstrate classes, objects and constructors",
            "Implement inheritance and polymorphism",
            "Demonstrate interfaces and packages",
            "Implement exception handling",
            "Demonstrate Java collections",
        ],
        "Python Programming": [
            "Implement Python programs using lists and tuples",
            "Perform file handling using Python",
            "Create Python programs using functions and modules",
            "Demonstrate exception handling in Python",
        ],
        "Database Management Systems": [
            "Create tables and perform SQL operations",
            "Implement SQL joins and nested queries",
            "Demonstrate constraints and database normalization",
            "Create database views and indexes",
            "Implement database transactions",
        ],
        "Operating Systems": [
            "Implement CPU scheduling algorithms",
            "Demonstrate process creation and management",
            "Implement page replacement algorithms",
            "Demonstrate memory allocation techniques",
            "Implement basic shell commands and scripts",
        ],
        "Computer Networks": [
            "Study network devices and cable connections",
            "Configure IP addresses and test connectivity",
            "Implement error detection using CRC",
            "Simulate basic client-server communication",
            "Study routing and network configuration",
        ],
        "Web Technology": [
            "Create web pages using HTML elements",
            "Design forms using HTML and CSS",
            "Create responsive pages using CSS",
            "Develop interactive pages using JavaScript",
            "Connect a web application to a database",
        ],
        "Artificial Intelligence": [
            "Implement breadth-first and depth-first search",
            "Implement a simple informed search algorithm",
            "Create a basic rule-based expert system",
            "Implement a simple machine learning classification task",
        ],
        "Cyber Security": [
            "Study basic network security tools",
            "Demonstrate file integrity checking using hashes",
            "Configure basic firewall rules in a test environment",
            "Study secure password storage concepts",
        ],
        "Cloud Computing": [
            "Create and configure a cloud virtual machine",
            "Deploy a sample web application",
            "Study cloud storage and access permissions",
            "Demonstrate basic container deployment",
        ],
        "Internet of Things": [
            "Interface an LED with a microcontroller",
            "Read sensor data using a development board",
            "Transmit sensor data to a dashboard",
            "Build a basic IoT monitoring prototype",
        ],
        "Machine Learning": [
            "Perform data preprocessing using Python",
            "Implement linear regression on sample data",
            "Implement a classification model",
            "Evaluate a model using accuracy and confusion matrix",
        ],
    },

    "Information Technology": {
        "Data Structures": [
            "Implement stack and queue operations",
            "Implement linked list operations",
            "Implement tree traversal algorithms",
            "Implement searching and sorting algorithms",
        ],
        "Object Oriented Programming": [
            "Demonstrate classes and objects in Java",
            "Implement inheritance and polymorphism",
            "Implement interfaces and exception handling",
            "Demonstrate Java collections and file handling",
        ],
        "Database Management Systems": [
            "Create relational tables and perform SQL queries",
            "Implement joins and nested queries",
            "Demonstrate normalization and constraints",
            "Implement transactions and database views",
        ],
        "Operating Systems": [
            "Implement CPU scheduling algorithms",
            "Study process and thread management",
            "Implement page replacement algorithms",
            "Demonstrate memory management techniques",
        ],
        "Computer Networks": [
            "Configure IP addressing in a test network",
            "Study network devices and topologies",
            "Test connectivity using network utilities",
            "Simulate basic client-server communication",
        ],
        "Web Technology": [
            "Create web pages using HTML",
            "Apply CSS styling and responsive layouts",
            "Implement JavaScript form validation",
            "Develop a database-connected web application",
        ],
        "Python Programming": [
            "Implement Python programs using collections",
            "Perform file handling and exception handling",
            "Create programs using modules and functions",
            "Connect Python with a relational database",
        ],
        "Mobile Application Development": [
            "Create a basic mobile application screen",
            "Implement navigation between application screens",
            "Store and retrieve local application data",
            "Consume a REST API from a mobile application",
        ],
        "Cloud Computing": [
            "Configure a virtual machine in a cloud environment",
            "Deploy a sample application",
            "Configure cloud storage access",
            "Study basic container deployment",
        ],
        "Information Security": [
            "Demonstrate file hashing and integrity checking",
            "Study access control and authentication",
            "Configure basic firewall rules in a test environment",
            "Study secure communication concepts",
        ],
        "Artificial Intelligence": [
            "Implement basic search algorithms",
            "Create a simple rule-based system",
            "Perform a basic classification exercise",
        ],
        "Machine Learning": [
            "Prepare and clean a sample dataset",
            "Implement linear regression",
            "Implement a classification algorithm",
            "Evaluate model performance",
        ],
        "Internet of Things": [
            "Interface a sensor with a development board",
            "Read and display sensor values",
            "Send sensor data to a web dashboard",
        ],
        "DevOps Engineering": [
            "Create a basic version-controlled project",
            "Build and run a sample application using containers",
            "Configure a basic continuous integration workflow",
        ],
    },

    "Electrical Engineering": {
        "Electrical Circuit Analysis": [
            "Verify Ohm's law using a DC circuit",
            "Verify Kirchhoff's voltage and current laws",
            "Study series and parallel RLC circuits",
            "Determine circuit parameters using measurements",
        ],
        "Electrical Machines-I": [
            "Study the characteristics of a DC generator",
            "Perform a DC motor load test",
            "Determine efficiency of a DC machine",
        ],
        "Electrical Machines-II": [
            "Perform a transformer open-circuit test",
            "Perform a transformer short-circuit test",
            "Study three-phase induction motor characteristics",
            "Study single-phase induction motor operation",
        ],
        "Analog Electronics": [
            "Study diode characteristics",
            "Verify rectifier circuit operation",
            "Study transistor characteristics",
            "Construct a basic amplifier circuit",
        ],
        "Digital Electronics": [
            "Verify basic logic gates",
            "Implement combinational logic circuits",
            "Study flip-flops and counters",
            "Implement a multiplexer and demultiplexer",
        ],
        "Electrical Measurements and Instrumentation": [
            "Measure voltage and current using instruments",
            "Study wattmeter and energy meter operation",
            "Determine instrument errors",
            "Calibrate a basic measuring instrument",
        ],
        "Power Systems-I": [
            "Study single-line diagrams of power systems",
            "Measure power in a three-phase circuit",
            "Study transmission line parameters",
        ],
        "Power Electronics": [
            "Study single-phase controlled rectifier operation",
            "Study DC-DC converter operation",
            "Study inverter output waveforms",
        ],
        "Microprocessors and Microcontrollers": [
            "Write basic arithmetic programs for a processor",
            "Interface LEDs with a microcontroller",
            "Interface a sensor with a microcontroller",
            "Study timer and counter operations",
        ],
        "Control Systems": [
            "Study the response of a first-order system",
            "Study the response of a second-order system",
            "Simulate basic control system responses",
        ],
        "Electrical Drives": [
            "Study DC motor speed control",
            "Study induction motor speed control",
            "Observe the performance of an electric drive",
        ],
        "Renewable Energy Sources": [
            "Study solar PV panel characteristics",
            "Measure output of a solar energy system",
            "Study basic wind energy conversion",
        ],
        "Switchgear and Protection": [
            "Study fuse and circuit breaker operation",
            "Study overcurrent protection concepts",
            "Study basic protective relay characteristics",
        ],
        "High Voltage Engineering": [
            "Study high-voltage testing equipment",
            "Study insulation testing methods",
            "Observe high-voltage measurement principles",
        ],
    },

    "Mechanical Engineering": {
        "Manufacturing Processes": [
            "Study lathe machine operations",
            "Perform basic drilling operations",
            "Study milling machine operations",
            "Study welding processes and joints",
        ],
        "Engineering Thermodynamics": [
            "Study basic thermodynamic properties",
            "Determine calorific value using a suitable apparatus",
            "Study heat transfer in a simple system",
        ],
        "Strength of Materials": [
            "Perform tensile testing of a specimen",
            "Determine Young's modulus",
            "Perform hardness testing",
            "Study beam deflection under load",
        ],
        "Fluid Mechanics": [
            "Verify Bernoulli's theorem",
            "Determine discharge through an orifice",
            "Determine friction factor in pipe flow",
            "Study flow measurement using a venturimeter",
        ],
        "Theory of Machines": [
            "Study velocity and acceleration in mechanisms",
            "Study gear train arrangements",
            "Determine balancing of rotating masses",
        ],
        "Applied Thermodynamics": [
            "Study the performance of a boiler",
            "Study the performance of a steam turbine model",
            "Determine engine performance parameters",
        ],
        "Material Science and Metallurgy": [
            "Study microstructures of engineering materials",
            "Perform hardness testing of materials",
            "Study heat treatment of steel specimens",
        ],
        "Metrology and Quality Control": [
            "Measure dimensions using a vernier caliper",
            "Measure dimensions using a micrometer",
            "Study limits, fits and tolerances",
            "Perform surface roughness measurement",
        ],
        "Heat Transfer": [
            "Determine thermal conductivity of a material",
            "Study natural and forced convection",
            "Study heat exchanger performance",
        ],
        "Machine Design": [
            "Study design parameters of a shaft",
            "Study design of mechanical joints",
            "Analyse a simple machine component",
        ],
        "Internal Combustion Engines": [
            "Study the construction of an IC engine",
            "Determine engine performance parameters",
            "Study fuel consumption characteristics",
        ],
        "Refrigeration and Air Conditioning": [
            "Study a refrigeration system",
            "Determine coefficient of performance",
            "Study air-conditioning system components",
        ],
        "CAD/CAM": [
            "Create a 2D engineering drawing using CAD",
            "Create a 3D mechanical component model",
            "Prepare a basic assembly drawing",
            "Study a basic CAM toolpath",
        ],
        "Robotics and Automation": [
            "Study robot configurations and components",
            "Simulate basic robot movement",
            "Study sensor-based automation",
        ],
    },

    "Civil Engineering": {
        "Surveying": [
            "Perform linear measurement using a chain",
            "Determine elevations using levelling",
            "Perform traversing using a compass",
            "Study theodolite measurement",
        ],
        "Building Materials and Construction": [
            "Determine fineness of cement",
            "Determine consistency of cement",
            "Perform aggregate sieve analysis",
            "Study brick and concrete material properties",
        ],
        "Fluid Mechanics": [
            "Verify Bernoulli's theorem",
            "Determine discharge through an orifice",
            "Determine pipe friction losses",
        ],
        "Strength of Materials": [
            "Perform tensile testing of a specimen",
            "Determine compressive strength of a specimen",
            "Study beam deflection",
        ],
        "Structural Analysis": [
            "Determine reactions in a simple structure",
            "Study deflection of a simply supported beam",
            "Analyse a simple truss model",
        ],
        "Concrete Technology": [
            "Perform concrete slump test",
            "Determine compressive strength of concrete",
            "Perform aggregate impact value test",
            "Study concrete mix preparation",
        ],
        "Geotechnical Engineering": [
            "Determine water content of soil",
            "Perform sieve analysis of soil",
            "Determine liquid and plastic limits",
            "Perform compaction test",
        ],
        "Hydraulics Engineering": [
            "Study flow through open channels",
            "Determine discharge using a measuring device",
            "Study hydraulic jump characteristics",
        ],
        "Transportation Engineering": [
            "Perform aggregate impact value test",
            "Determine bitumen penetration",
            "Study road pavement materials",
        ],
        "Environmental Engineering": [
            "Determine pH of a water sample",
            "Determine turbidity of a water sample",
            "Determine dissolved oxygen",
            "Study water treatment processes",
        ],
        "Water Resources Engineering": [
            "Study rainfall measurement instruments",
            "Determine runoff using sample data",
            "Study irrigation water measurement",
        ],
        "Estimation and Costing": [
            "Prepare a detailed estimate for a simple building",
            "Prepare a quantity take-off",
            "Prepare a basic rate analysis",
        ],
        "Design of Steel Structures": [
            "Study tension member design calculations",
            "Study compression member design calculations",
            "Prepare a simple steel connection drawing",
        ],
        "Building Information Modelling": [
            "Create a basic building model",
            "Prepare plans and elevations using BIM software",
            "Generate a basic quantity schedule",
        ],
    },
}


def make_record(title, subject):
    return {
        "title": title,
        "aim": f"Draft exercise: {title}",
        "theory": (
            f"This draft practical is related to {subject.name}. "
            "The relevant concepts, equipment, standards and calculations "
            "must be verified with the prescribed syllabus and laboratory manual."
        ),
        "procedure": (
            "1. Read the experiment requirements.\n"
            "2. Identify the required equipment, software or materials.\n"
            "3. Perform the exercise under laboratory supervision.\n"
            "4. Record observations and calculations.\n"
            "5. Verify the result and write the conclusion."
        ),
        "program_code": None,
        "output_text": (
            "Draft record: enter the actual observations, calculations, "
            "screenshots or verified output after performing the experiment."
        ),
        "practical_type": "DRAFT",
        "syllabus_reference": (
            "Draft generated from current Gramin subject mapping. "
            "Not verified against official DBATU syllabus."
        ),
    }


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Insert draft practicals. Default is preview only."
    )
    args = parser.parse_args()

    db = SessionLocal()

    try:
        creator = (
            db.query(User)
            .filter(func.lower(User.role) == "admin")
            .first()
        )

        if not creator:
            raise SystemExit("ERROR: Admin user not found.")

        subjects = (
            db.query(Subject, Course, Branch)
            .join(Course, Subject.course_id == Course.id)
            .join(Branch, Course.branch_id == Branch.id)
            .order_by(
                Branch.name,
                Course.name,
                Subject.academic_year,
                Subject.semester,
                Subject.name,
            )
            .all()
        )

        candidates = []
        duplicates = 0
        unmapped = 0

        for subject, course, branch in subjects:
            titles = []

            # Common first-year practicals
            if subject.academic_year == 1:
                titles.extend(
                    COMMON_PRACTICALS.get(subject.name, [])
                )

            # Branch-specific practicals
            branch_map = BRANCH_PRACTICALS.get(branch.name, {})
            titles.extend(branch_map.get(subject.name, []))

            if not titles:
                unmapped += 1
                continue

            for title in titles:
                exists = (
                    db.query(Practical.id)
                    .filter(
                        Practical.subject_id == subject.id,
                        func.lower(Practical.title) == title.lower(),
                    )
                    .first()
                )

                if exists:
                    duplicates += 1
                    continue

                candidates.append(
                    (subject, course, branch, make_record(title, subject))
                )

        print("\n===== GRAMIN DRAFT PRACTICAL SEED =====")
        print("Mode:", "APPLY" if args.apply else "PREVIEW")
        print("Creator Admin ID:", creator.id)
        print("Total subjects checked:", len(subjects))
        print("New draft practicals:", len(candidates))
        print("Duplicates skipped:", duplicates)
        print("Subjects without mapped draft practicals:", unmapped)

        print("\n===== NEW DRAFT RECORDS =====")

        for subject, course, branch, data in candidates:
            print(
                f"[DRAFT] {branch.name} | {course.name} | "
                f"Year {subject.academic_year} | "
                f"Sem {subject.semester} | "
                f"Subject ID {subject.id} | "
                f"{subject.name} | {data['title']}"
            )

        if args.apply:
            for subject, course, branch, data in candidates:
                db.add(
                    Practical(
                        title=data["title"],
                        aim=data["aim"],
                        theory=data["theory"],
                        procedure=data["procedure"],
                        program_code=data["program_code"],
                        output_text=data["output_text"],
                        subject_id=subject.id,
                        subject_name=subject.name,
                        practical_type=data["practical_type"],
                        syllabus_reference=data["syllabus_reference"],
                        created_by=creator.id,
                    )
                )

            db.commit()
            print(
                "\nSUCCESS: Inserted",
                len(candidates),
                "draft practical records."
            )
        else:
            print("\nPREVIEW ONLY: Database was not changed.")
            print("Run with --apply only after reviewing the preview.")

    except Exception:
        db.rollback()
        raise
    finally:
        db.close()


if __name__ == "__main__":
    main()
