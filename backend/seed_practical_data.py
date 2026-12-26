"""Seed DBATU-aligned practical records for AI Technical Education Hub.

Default: PREVIEW only. Run with --apply to insert records.

This batch includes first-year common practical work for all five branches
and selected official Computer Engineering / IT practical lists. Some official
lab courses cannot be linked because the current Subjects table contains only
the corresponding theory subject; those will be handled in a later batch.
It does not delete or modify existing practical records.
"""

import argparse
from sqlalchemy import func, case
from database import SessionLocal
from models import Practical, Subject, Course, User

# Each tuple: (course name, semester, theory subject name, practical records)
# Record: (title, aim, theory, procedure, program_code, output_text)

COMMON_FIRST_YEAR = {
    "Programming in C": [
        ("C data types and variable sizes", "Declare variables of different C data types and display their sizes.", "C provides character, integer, floating-point and derived data types. sizeof reports the storage size in bytes.", "Declare char, int, float and double variables; initialize them; print sizeof for each using the correct format specifier.", "#include <stdio.h>\nint main(){ char c; int i; float f; double d; printf(\"%zu %zu %zu %zu\\n\",sizeof(c),sizeof(i),sizeof(f),sizeof(d)); return 0; }", "The program displays the size in bytes of each declared data type."),
        ("Arithmetic, relational and logical operators", "Demonstrate arithmetic, relational and logical operators in C.", "Operators perform calculations, comparisons and logical combinations of conditions.", "Read two integers; evaluate +, -, *, /, %, comparison operators and logical AND/OR; display each result.", "", "Calculated arithmetic values and Boolean comparison results are displayed."),
        ("Conditional expression in C", "Demonstrate conditional expressions and evaluation order.", "The conditional operator ?: selects one of two expressions based on a condition.", "Read two numbers; use the conditional operator to find the larger number; display the selected value.", "", "The larger of the two entered values is displayed."),
        ("Bitwise operations", "Perform bitwise AND, OR, XOR, left shift and right shift.", "Bitwise operators manipulate individual bits of integer operands.", "Read two integers; apply &, | and ^; apply left and right shifts to one operand; print results.", "", "The program prints the results of the bitwise operations."),
        ("Decision statements and loops", "Implement if-else, switch-case and looping statements.", "Decision statements select execution paths; loops repeat a block while a condition holds.", "Create a menu-driven program using switch-case and demonstrate if-else, for, while and do-while.", "", "The selected menu operation and loop outputs are displayed."),
        ("Factorial using function", "Calculate factorial using a user-defined function.", "A function groups reusable statements. Factorial n! is the product of positive integers up to n.", "Define factorial(int n); multiply values from 1 to n; call the function from main and print the result.", "", "The factorial of the entered non-negative integer is displayed."),
        ("Sum of digits using recursion", "Find the sum of digits of an integer using recursion.", "A recursive function calls itself with a smaller input until a base condition is reached.", "Define sumDigits(n) as n%10 plus sumDigits(n/10); stop when n becomes zero; display the sum.", "", "The sum of digits is displayed."),
        ("Fibonacci series", "Generate the Fibonacci sequence using a loop.", "Each Fibonacci term after the first two is the sum of the preceding two terms.", "Read the number of terms; initialize 0 and 1; print terms while updating the previous two values.", "", "The requested number of Fibonacci terms is displayed."),
        ("One-dimensional array operations", "Initialize, traverse and find the largest and smallest array elements.", "An array stores elements of the same type in contiguous memory locations.", "Read n elements into an array; traverse it; update minimum and maximum values; print both.", "", "The entered array and its minimum and maximum values are displayed."),
        ("Matrix transpose", "Find the transpose of a matrix using a two-dimensional array.", "The transpose is formed by interchanging row and column indices.", "Read matrix dimensions and elements; assign transpose[j][i] = matrix[i][j]; display the transpose.", "", "The transposed matrix is displayed."),
        ("Pointer-based swapping", "Swap two integers using pointers.", "A pointer stores the address of another variable and * dereferences that address.", "Write a function that accepts two integer pointers; swap the pointed values using a temporary variable.", "", "The values are exchanged and printed after the function call."),
        ("Student records using structures", "Store and display student details using a structure.", "A structure groups related variables of different data types under one name.", "Define a Student structure with name, roll number and marks; read one record and display its fields.", "", "The entered student record is displayed."),
        ("File handling: copy file contents", "Copy the contents of one text file into another file.", "C file handling uses FILE pointers and functions such as fopen, fgetc, fputc and fclose.", "Open the source in read mode and destination in write mode; copy characters until EOF; close both files.", "", "The destination file contains a copy of the source file."),
    ],
    "Engineering Chemistry": [
        ("Hardness of water by EDTA method", "Determine total hardness of a water sample using EDTA titration.", "Calcium and magnesium ions form stable complexes with EDTA. Eriochrome Black T indicates the endpoint.", "Pipette a measured sample; add buffer and indicator; titrate with standard EDTA to the endpoint; calculate hardness as CaCO3.", "", "Total hardness is reported in mg/L as CaCO3."),
        ("Chloride content by precipitation titration", "Determine chloride concentration in a water sample.", "Silver ions react with chloride ions to form insoluble silver chloride; the endpoint is detected using a suitable indicator.", "Measure the sample; add indicator; titrate with standard silver nitrate; record titre and calculate chloride concentration.", "", "Chloride content is reported in mg/L."),
        ("Dissolved oxygen by iodometric method", "Determine dissolved oxygen in a water sample.", "Dissolved oxygen is fixed by the Winkler reaction and estimated by iodine-thiosulfate titration.", "Collect the sample without air bubbles; add the prescribed reagents; acidify; titrate liberated iodine with standard sodium thiosulfate.", "", "Dissolved oxygen is reported in mg/L."),
        ("Purity of bleaching powder", "Estimate the available chlorine or percentage purity of bleaching powder.", "Available chlorine liberates iodine from iodide in acidic medium; liberated iodine is titrated with sodium thiosulfate.", "Prepare the sample solution; add potassium iodide and acid; titrate liberated iodine with standard thiosulfate; calculate available chlorine.", "", "Available chlorine percentage is calculated."),
        ("pH-metric acid-base titration", "Study an acid-base titration using a pH meter.", "The pH changes during neutralization and the equivalence point can be identified from the titration curve.", "Calibrate the pH meter; add titrant in measured portions; record pH after each addition; plot pH against titrant volume.", "", "A titration curve and equivalence point are obtained."),
        ("Conductometric acid-base titration", "Determine the endpoint of an acid-base titration by conductance measurement.", "Conductance changes as highly mobile ions are consumed and replaced during neutralization.", "Measure initial conductance; add titrant in small increments; record conductance; plot conductance against volume and locate the intersection.", "", "The endpoint volume is estimated from the conductance plot."),
        ("Viscosity measurement", "Determine the viscosity of a liquid using a viscometer.", "Viscosity measures resistance to flow; in a capillary viscometer it is related to flow time and density.", "Clean the viscometer; maintain constant temperature; measure flow time for reference and test liquids; calculate relative viscosity.", "", "The viscosity of the sample is calculated."),
        ("Surface tension measurement", "Determine the surface tension of a liquid using the available laboratory method.", "Surface tension is the force per unit length acting along a liquid surface.", "Clean the apparatus; take repeated readings using the prescribed method; apply the instrument constant and report the mean.", "", "Surface tension is reported in the appropriate units."),
        ("Beer-Lambert law verification", "Verify the relationship between absorbance and concentration.", "For a fixed path length, absorbance is proportional to concentration within the applicable range.", "Prepare standard solutions; set the blank; measure absorbance at the selected wavelength; plot absorbance against concentration.", "", "A calibration plot is obtained and Beer-Lambert behaviour is assessed."),
        ("Corrosion rate of a metal", "Compare corrosion of a metal under the prescribed test conditions.", "Corrosion is the deterioration of a material by chemical or electrochemical reaction with its environment.", "Prepare and weigh metal specimens; expose them to the specified medium for a fixed period; clean, dry and reweigh; calculate mass loss per area and time.", "", "The corrosion rate is calculated from measured mass loss."),
    ],
    "Engineering Physics": [
        ("Newton's rings experiment", "Determine the radius of curvature of a plano-convex lens or wavelength of light using Newton's rings.", "Interference between reflected light waves produces concentric bright and dark rings.", "Set up the travelling microscope and lens arrangement; obtain ring diameters; tabulate readings; calculate the required quantity.", "", "The radius of curvature or wavelength is calculated."),
        ("Wedge-shaped film", "Determine the thickness of a thin wire using interference fringes.", "A thin wedge-shaped air film produces straight interference fringes whose spacing depends on wedge angle and wavelength.", "Arrange the glass plates and wire; observe fringes; measure fringe spacing; calculate wire thickness.", "", "The thickness of the wire is calculated."),
        ("Polarimeter experiment", "Determine the specific rotation of an optically active solution.", "Optically active substances rotate the plane of polarization of light.", "Set the polarimeter zero; fill the tube with solvent and solution; record angular rotation and tube length; calculate specific rotation.", "", "Specific rotation is calculated."),
        ("He-Ne laser wavelength", "Determine the wavelength of He-Ne laser light using the prescribed optical arrangement.", "Laser light is coherent and nearly monochromatic; an interference or diffraction arrangement can be used to estimate wavelength.", "Align the laser and optical components; record fringe or diffraction measurements; calculate wavelength using the relevant relation.", "", "The wavelength of the He-Ne laser is estimated."),
        ("G.M. counter operating voltage", "Determine the operating voltage region of a Geiger-Muller tube.", "A G.M. tube detects ionizing radiation and produces pulses above its operating threshold.", "Connect the counter as instructed; vary the applied voltage in safe increments; record count rate; identify the plateau region.", "", "The characteristic count-rate versus voltage curve is plotted."),
        ("P-N junction diode characteristics", "Study forward and reverse bias characteristics of a P-N junction diode.", "A P-N junction conducts strongly in forward bias after the knee region and has very small reverse current before breakdown.", "Connect the diode in forward bias and record voltage/current pairs; repeat in reverse bias within rated limits; plot both curves.", "", "Forward and reverse V-I characteristics are plotted."),
        ("Hall effect measurement", "Determine the Hall coefficient of a semiconductor sample.", "A transverse Hall voltage develops when current-carrying material is placed in a magnetic field.", "Set the sample current and magnetic field as prescribed; measure Hall voltage for different settings; calculate Hall coefficient.", "", "The Hall coefficient is calculated."),
        ("Four-probe resistivity measurement", "Determine the resistivity of a semiconductor using the four-probe method.", "Four equally spaced probes reduce contact-resistance effects when measuring semiconductor resistivity.", "Place the sample on the probe stand; pass the specified current; measure voltage; repeat readings and apply the geometrical correction.", "", "The resistivity of the semiconductor is calculated."),
        ("Optical fibre numerical aperture", "Determine the numerical aperture of an optical fibre.", "Numerical aperture describes the light-gathering ability of an optical fibre.", "Align the fibre and light source; measure the output cone dimensions at a known distance; calculate the acceptance angle and numerical aperture.", "", "The numerical aperture is calculated."),
    ],
    "Engineering Graphics": [
        ("Lines, lettering and dimensioning", "Prepare a graphics sheet using standard lines, lettering and dimensioning.", "Engineering drawings use standardized line types, lettering and dimension conventions to communicate design information.", "Set sheet margins; draw line types; practice lettering; dimension the given geometric figures using standard conventions.", "", "A completed sheet showing standard lines, lettering and dimensions is produced."),
        ("Geometrical constructions", "Construct standard geometrical figures using drawing instruments.", "Geometrical constructions use compass, scale and set squares to create accurate shapes and loci.", "Prepare the sheet; construct the assigned angles, polygons, tangencies and curves; label the construction steps.", "", "The assigned geometrical constructions are completed."),
        ("Orthographic projections", "Draw orthographic views of a given object.", "Orthographic projection represents a three-dimensional object using mutually perpendicular two-dimensional views.", "Study the object; identify front, top and side views; project edges using construction lines; add dimensions.", "", "Front, top and side views are produced."),
        ("Projection of points and straight lines", "Draw projections of points and straight lines in the prescribed positions.", "The position of a point or line relative to reference planes determines its projected views.", "Draw reference axes; mark given distances from planes; project the point endpoints; obtain front and top views and true length where required.", "", "The required projections and line measurements are obtained."),
        ("Projection of planes", "Draw projections of plane laminae in specified orientations.", "A plane surface appears in true shape when parallel to a reference plane and foreshortened when inclined.", "Draw the initial position; apply the change-of-position or auxiliary-plane method; project the final views.", "", "The projections of the plane lamina are completed."),
        ("Projection of solids", "Draw projections of standard solids in specified positions.", "Prisms, pyramids, cylinders and cones are represented by projecting their edges and surfaces onto reference planes.", "Draw the simple position; orient the axis or base as given; project the views and label visible and hidden edges.", "", "The required views of the solid are produced."),
        ("Sections of solids", "Draw sectional views of solids cut by a specified plane.", "A section shows the shape exposed when a solid is intersected by a cutting plane.", "Draw the solid projections; mark cutting-plane intersections; project section points; hatch the sectional area.", "", "The sectional views and true shape, where required, are produced."),
        ("Isometric projection", "Prepare an isometric view or projection of a given object.", "Isometric representation uses three axes separated by equal angles to show three dimensions in one view.", "Draw isometric axes; transfer dimensions along the axes; construct faces and circles using the prescribed method.", "", "The isometric view of the object is completed."),
    ],
}

# Official DBATU affiliated-college practical lists for Computer Engineering.
COMPUTER_SPECIFIC = {
    "Data Structures": [
        "Implement a stack using arrays.", "Evaluate a postfix expression using stacks.",
        "Convert an infix expression to postfix using stacks.", "Implement a circular queue using arrays.",
        "Implement a double-ended queue using arrays.", "Implement a stack using two queues with constant-time push.",
        "Implement a stack using two queues with constant-time pop.", "Implement a queue using two stacks.",
        "Implement singly, doubly and circular linked lists.", "Implement a stack using a linked list.",
        "Create a binary search tree and perform search, min, max, predecessor, successor and delete.",
        "Implement hashing using separate chaining and open addressing.",
        "Implement insertion, merge, quick and heap sorting.", "Implement graph traversal using BFS and DFS.",
    ],
    "Object Oriented Programming": [
        "Demonstrate operators, arithmetic promotion and method calling in Java.",
        "Write programs using String and Math classes.", "Demonstrate method overloading and constructors.",
        "Perform array operations in Java.", "Demonstrate inheritance and polymorphism.",
        "Demonstrate interfaces, initializers, final modifier and static/dynamic binding.",
        "Implement exception handling in Java.", "Create and access a Java package and implement interfaces.",
        "Create a GUI using JFrame, JButton, JLabel and JTextField with action listeners.",
        "Demonstrate List, Set and Map using enhanced for-loop and Iterator.",
    ],

}

# Official DBATU affiliated-college IT practicals (Semester III/IV) where the
# existing database subject names provide an unambiguous theory mapping.
IT_SPECIFIC = {
    "Data Structures": [
        "Implement Tower of Hanoi using recursion.", "Implement a stack with push, pop and display.",
        "Implement a queue with insert, delete and display.", "Implement singly linked-list insertion and deletion at the beginning.",
        "Implement singly linked-list insertion and deletion at a specified position.",
        "Implement singly linked-list insertion and deletion at the end.",
        "Implement binary-tree insertion, deletion, search and display.",
        "Implement preorder, inorder and postorder tree traversals.",
        "Implement linear and binary search.", "Implement merge sort and quick sort.",
    ],
    "Object Oriented Programming": [
        "Demonstrate operators, arithmetic promotion and method calling in Java.",
        "Write programs using String and Math classes.", "Demonstrate method overloading and constructors.",
        "Perform array operations in Java.", "Demonstrate inheritance and polymorphism.",
        "Demonstrate garbage collection, packages and access modifiers.",
        "Demonstrate interfaces and static and dynamic binding.", "Implement exception handling.",
        "Create and access a package and implement interfaces.",
        "Create a Java thread using Thread class and Runnable interface.",
        "Demonstrate synchronized methods or blocks using threads.",
    ],
    "Design and Analysis of Algorithms": [
        "Implement binary search and analyse time complexity.", "Implement merge sort and analyse time complexity.",
        "Implement quick sort and analyse time complexity.", "Find maximum and minimum using divide and conquer.",
        "Solve a knapsack problem using a greedy strategy.", "Solve a knapsack problem using dynamic programming.",
        "Implement topological sorting of a graph.", "Solve the N-Queen problem using backtracking.",
    ],
    "Web Technology": [
        "Create an HTML page with headings, paragraphs and line breaks.",
        "Design a student registration form using HTML elements.",
        "Create a timetable using HTML tables.", "Develop a web page with navigation links and embedded video.",
        "Apply internal and external CSS to a web page.", "Create a responsive page using Flexbox or Grid.",
        "Write a PHP script demonstrating arithmetic and logical operators.",
        "Handle form data using PHP GET and POST methods.",
        "Perform CRUD operations using PHP and MySQL.", "Develop a login form and validate it using PHP.",
        "Perform file handling operations in PHP.", "Host a sample static website using a free hosting platform.",
    ],
}


def make_record(title, subject_name, course_name, semester, index, details=None):
    if details:
        aim, theory, procedure, program_code, output_text = details
    else:
        aim = f"Perform and document the practical exercise: {title}"
        theory = f"This practical applies the concepts of {subject_name} through a structured laboratory exercise."
        procedure = "Study the problem; prepare the required circuit, apparatus or program; perform the steps; record observations; verify the result; and write the conclusion."
        program_code = None
        output_text = "A verified result, observation table or program output is recorded in the practical journal."
    return {
        "title": title,
        "aim": aim,
        "theory": theory,
        "procedure": procedure,
        "program_code": program_code or None,
        "output_text": output_text,
    }


def build_seed_rows(db):
    rows = []
    missing = []
    courses = db.query(Course).all()
    course_by_name = {c.name.strip().lower(): c for c in courses}

    # First-year common labs: map to the existing theory subject in each branch.
    for course in courses:
        if course.name.strip().lower() not in {
            "be computer engineering", "be information technology",
            "be mechanical engineering", "be civil engineering", "be electrical engineering"
        }:
            continue
        subjects = db.query(Subject).filter(Subject.course_id == course.id).all()
        for subject_name, experiments in COMMON_FIRST_YEAR.items():
            subject = next((s for s in subjects if s.name.strip().lower() == subject_name.lower()), None)
            if not subject:
                missing.append((course.name, subject_name))
                continue
            for i, exp in enumerate(experiments, 1):
                rows.append((course, subject, make_record(exp[0], subject.name, course.name, subject.semester, i, exp[1:])))

    # Branch-specific mappings: only insert where an exact course and subject exist.
    for course_name, dataset in [
        ("BE Computer Engineering", COMPUTER_SPECIFIC),
        ("BE Information Technology", IT_SPECIFIC),
    ]:
        course = course_by_name.get(course_name.lower())
        if not course:
            missing.append((course_name, "COURSE NOT FOUND"))
            continue
        subjects = db.query(Subject).filter(Subject.course_id == course.id).all()
        for subject_name, titles in dataset.items():
            subject = next((s for s in subjects if s.name.strip().lower() == subject_name.lower()), None)
            if not subject:
                missing.append((course.name, subject_name))
                continue
            for i, title in enumerate(titles, 1):
                rows.append((course, subject, make_record(title, subject.name, course.name, subject.semester, i)))

    return rows, missing


def main():
    parser = argparse.ArgumentParser(description="Seed DBATU-aligned practical data")
    parser.add_argument("--apply", action="store_true", help="Commit new practical records (default is preview)")
    args = parser.parse_args()
    db = SessionLocal()
    try:
        creator = db.query(User).filter(func.lower(User.role).in_(["admin", "lecturer"])).order_by(
            case((func.lower(User.role) == "admin", 0), else_=1)
        ).first()
        if not creator:
            raise SystemExit("ERROR: No admin/lecturer user found. Create an admin or lecturer account first.")

        rows, missing = build_seed_rows(db)
        new_rows = []
        duplicates = 0
        for course, subject, data in rows:
            exists = db.query(Practical.id).filter(
                Practical.subject_id == subject.id,
                func.lower(Practical.title) == data["title"].strip().lower(),
            ).first()
            if exists:
                duplicates += 1
                continue
            new_rows.append((course, subject, data))

        print("AI Technical Education Hub - Practical Seed")
        print("------------------------------------------")
        print(f"Mode: {'APPLY' if args.apply else 'PREVIEW'}")
        print(f"Created by User ID: {creator.id} ({creator.role})")
        print(f"Candidate records: {len(rows)} | New: {len(new_rows)} | Existing duplicates skipped: {duplicates}")
        print()
        for course, subject, data in new_rows:
            print(f"[NEW] {course.name} | Year {subject.academic_year} | Sem {subject.semester} | {subject.name} | {data['title']}")
        if missing:
            print("\nSubject/course mappings not found (not inserted):")
            for course_name, subject_name in sorted(set(missing)):
                print(f"  [SKIP] {course_name} | {subject_name}")

        if args.apply:
            for course, subject, data in new_rows:
                db.add(Practical(
                    title=data["title"], aim=data["aim"], theory=data["theory"],
                    procedure=data["procedure"], program_code=data["program_code"],
                    output_text=data["output_text"], subject_name=subject.name,
                    subject_id=subject.id, created_by=creator.id,
                ))
            db.commit()
            print(f"\nSUCCESS: Inserted {len(new_rows)} practical records.")
        else:
            print("\nPREVIEW ONLY: No database changes made.")
            print("Run with --apply only after reviewing the list.")
    except Exception:
        db.rollback()
        raise
    finally:
        db.close()


if __name__ == "__main__":
    main()
