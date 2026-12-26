import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../models/user_model.dart';
import '../../services/api_service.dart';

class StudentManagementScreen extends StatefulWidget {
  final UserModel user;

  const StudentManagementScreen({super.key, required this.user});

  @override
  State<StudentManagementScreen> createState() =>
      _StudentManagementScreenState();
}

class _StudentManagementScreenState extends State<StudentManagementScreen> {
  static const Color primary = Color(0xFFE98236);
  static const Color background = Color(0xFFFFF3E8);
  static const Color golden = Color(0xFFFFC28A);
  static const Color cardColor = Color(0xFFFFFDF7);
  static const Color textColor = Color(0xFF493629);

  bool isLoading = true;
  String errorMessage = '';
  String searchQuery = '';

  List<dynamic> students = [];

  List<dynamic> programs = [];
  List<dynamic> branches = [];
  List<dynamic> courses = [];

  int? selectedProgram;
  int? selectedBranch;
  int? selectedCourse;
  int? selectedYear;
  int? selectedSemester;

  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadStudents();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<List<dynamic>> fetchAdminList(String endpoint) async {
    final result = await ApiService.getData(
      endpoint,
      token: widget.user.token ?? '',
    );
    return result is List ? result : [];
  }

  Future<void> loadStudents() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = '';
      });
    }

    try {
      final results = await Future.wait([
        ApiService.getData(
          '/admin/reports/students',
          token: widget.user.token ?? '',
        ),
        fetchAdminList('/programs/admin/all'),
        fetchAdminList('/branches/admin/all'),
        fetchAdminList('/courses/admin/all'),
      ]);

      final response = results[0];
      if (response is! Map) {
        throw Exception('Invalid student data received.');
      }

      if (!mounted) return;
      setState(() {
        students = response['students'] is List ? response['students'] : [];
        programs = results[1];
        branches = results[2];
        courses = results[3];
        isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          errorMessage = e.toString();
          isLoading = false;
        });
      }
    }
  }

  List<dynamic> get filteredStudents {
    final query = searchQuery.trim().toLowerCase();

    return students.where((student) {
      final programId = int.tryParse('${student['program_id'] ?? ''}');
      final branchId = int.tryParse('${student['branch_id'] ?? ''}');
      final courseId = int.tryParse('${student['course_id'] ?? ''}');
      final year = int.tryParse('${student['academic_year'] ?? ''}');
      final semester = int.tryParse('${student['semester'] ?? ''}');

      if (selectedProgram != null && programId != selectedProgram) {
        return false;
      }
      if (selectedBranch != null && branchId != selectedBranch) {
        return false;
      }
      if (selectedCourse != null && courseId != selectedCourse) {
        return false;
      }
      if (selectedYear != null && year != selectedYear) {
        return false;
      }
      if (selectedSemester != null && semester != selectedSemester) {
        return false;
      }

      if (query.isEmpty) {
        return true;
      }

      final values = [
        student['name'],
        student['email'],
        student['mobile'],
        student['program'],
        student['branch'],
        student['course'],
      ];
      return values
          .any((v) => (v ?? '').toString().toLowerCase().contains(query));
    }).toList();
  }

  List<dynamic> get availableBranches {
    if (selectedProgram == null) return branches;
    return branches
        .where(
            (b) => int.tryParse('${b['program_id'] ?? ''}') == selectedProgram)
        .toList();
  }

  List<dynamic> get availableCourses {
    return courses.where((c) {
      final branchId = int.tryParse('${c['branch_id'] ?? ''}');
      if (selectedBranch != null && branchId != selectedBranch) {
        return false;
      }

      if (selectedProgram != null) {
        final matches = branches.where((b) =>
            int.tryParse('${b['id'] ?? ''}') == branchId &&
            int.tryParse('${b['program_id'] ?? ''}') == selectedProgram);
        if (matches.isEmpty) return false;
      }
      return true;
    }).toList();
  }

  int get selectedCourseDuration {
    if (selectedCourse == null) return 0;
    final matches = courses
        .where((c) => int.tryParse('${c['id'] ?? ''}') == selectedCourse);
    if (matches.isEmpty) return 0;
    return int.tryParse('${matches.first['duration_years'] ?? ''}') ?? 0;
  }

  void clearHierarchyFilters() {
    setState(() {
      selectedProgram = null;
      selectedBranch = null;
      selectedCourse = null;
      selectedYear = null;
      selectedSemester = null;
      searchQuery = '';
      searchController.clear();
    });
  }

  Widget _buildHierarchyFilters() {
    final duration = selectedCourseDuration;

    return Card(
      color: cardColor,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.account_tree_outlined, color: primary),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Academic Structure Filters',
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: clearHierarchyFilters,
                  child: const Text('Clear'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: selectedProgram,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Program',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<int>(
                  value: null,
                  child: Text('All Programs'),
                ),
                ...programs.map((p) => DropdownMenuItem<int>(
                      value: int.tryParse('${p['id']}'),
                      child: Text(
                        '${p['name'] ?? 'Program'}${p['is_active'] == false ? ' (Inactive)' : ''}',
                      ),
                    )),
              ],
              onChanged: (value) => setState(() {
                selectedProgram = value;
                selectedBranch = null;
                selectedCourse = null;
                selectedYear = null;
                selectedSemester = null;
              }),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: selectedBranch,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Branch',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<int>(
                  value: null,
                  child: Text('All Branches'),
                ),
                ...availableBranches.map((b) => DropdownMenuItem<int>(
                      value: int.tryParse('${b['id']}'),
                      child: Text(
                        '${b['name'] ?? 'Branch'}${b['is_active'] == false ? ' (Inactive)' : ''}',
                      ),
                    )),
              ],
              onChanged: (value) => setState(() {
                selectedBranch = value;
                selectedCourse = null;
                selectedYear = null;
                selectedSemester = null;
              }),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: selectedCourse,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Course',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<int>(
                  value: null,
                  child: Text('All Courses'),
                ),
                ...availableCourses.map((c) => DropdownMenuItem<int>(
                      value: int.tryParse('${c['id']}'),
                      child: Text(
                        '${c['name'] ?? 'Course'}${c['is_active'] == false ? ' (Inactive)' : ''}',
                      ),
                    )),
              ],
              onChanged: (value) => setState(() {
                selectedCourse = value;
                selectedYear = null;
                selectedSemester = null;
              }),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: selectedYear,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Academic Year',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem<int>(
                        value: null,
                        child: Text('All Years'),
                      ),
                      ...List.generate(
                        duration,
                        (i) => DropdownMenuItem<int>(
                          value: i + 1,
                          child: Text('Year ${i + 1}'),
                        ),
                      ),
                    ],
                    onChanged: selectedCourse == null
                        ? null
                        : (value) => setState(() => selectedYear = value),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: selectedSemester,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Semester',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem<int>(
                        value: null,
                        child: Text('All Sem.'),
                      ),
                      ...List.generate(
                        duration * 2,
                        (i) => DropdownMenuItem<int>(
                          value: i + 1,
                          child: Text('Sem ${i + 1}'),
                        ),
                      ),
                    ],
                    onChanged: selectedCourse == null
                        ? null
                        : (value) => setState(() => selectedSemester = value),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  int get activeCount => filteredStudents.where((s) => s['is_active'] == true).length;

  int get inactiveCount => filteredStudents.where((s) => s['is_active'] != true).length;

  Future<void> updateStudentStatus(
    Map student,
    bool newStatus,
  ) async {
    final studentId = student['student_id'];

    if (studentId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          newStatus ? 'Activate Student?' : 'Deactivate Student?',
        ),
        content: Text(
          newStatus
              ? 'Do you want to activate ${student['name']}?'
              : 'Do you want to deactivate ${student['name']}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ApiService.putData(
        '/admin/users/$studentId/status',
        {'is_active': newStatus},
        token: widget.user.token ?? '',
      );

      if (!mounted) return;

      setState(() {
        final index = students.indexWhere(
          (s) => s['student_id'] == studentId,
        );

        if (index != -1) {
          students[index]['is_active'] = newStatus;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newStatus
                ? 'Student activated successfully.'
                : 'Student deactivated successfully.',
          ),
          backgroundColor: primary,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update status: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget buildSummaryCard(
    String title,
    int count,
    IconData icon,
  ) {
    return Expanded(
      child: Card(
        color: cardColor,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: golden),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Icon(icon, color: primary, size: 27),
              const SizedBox(height: 8),
              Text(
                count.toString(),
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  Future<void> exportStudentsPdf({Map? onlyStudent}) async {
    final List<Map<String, dynamic>> records = onlyStudent == null
        ? filteredStudents
            .map((student) => Map<String, dynamic>.from(student as Map))
            .toList()
        : [Map<String, dynamic>.from(onlyStudent)];

    if (records.isEmpty) return;

    final pdf = pw.Document();
    final isIndividual = onlyStudent != null;

    String value(Map<String, dynamic> student, String key) {
      final result = student[key];
      if (result == null || result.toString().trim().isEmpty) {
        return '-';
      }
      return result.toString();
    }

    final title = isIndividual
        ? 'Individual Student Report'
        : 'Student Management Report';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'AI TECHNICAL EDUCATION HUB',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text('Total records: ${records.length}'),
          pw.Text('Generated: ${DateTime.now().toString().split(".").first}'),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headers: [
              'Student ID',
              'Name',
              'Program',
              'Branch',
              'Course',
              'Year',
              'Semester',
              'Email',
              'Mobile',
              'Status',
            ],
            data: records.map((student) {
              return [
                value(student, 'student_id'),
                value(student, 'name'),
                value(student, 'program'),
                value(student, 'branch'),
                value(student, 'course'),
                value(student, 'academic_year'),
                value(student, 'semester'),
                value(student, 'email'),
                value(student, 'mobile'),
                student['is_active'] == true ? 'Active' : 'Inactive',
              ];
            }).toList(),
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 8,
            ),
            cellStyle: const pw.TextStyle(fontSize: 7),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.orange100,
            ),
            cellAlignment: pw.Alignment.centerLeft,
            cellPadding: const pw.EdgeInsets.all(5),
          ),
        ],
      ),
    );

    final fileName = isIndividual
        ? 'Student_${value(records.first, 'student_id')}_Report.pdf'
        : 'Student_Management_Report.pdf';

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: fileName.replaceAll(RegExp(r'[^A-Za-z0-9_.-]'), '_'),
    );
  }

  Widget buildStudentCard(Map student) {
    final bool isActive = student['is_active'] == true;

    final name = (student['name'] ?? 'Unnamed Student').toString();
    final email = (student['email'] ?? 'No email').toString();
    final mobile = (student['mobile'] ?? 'No mobile').toString();
    final branch = (student['branch'] ?? 'Not assigned').toString();
    final course = (student['course'] ?? 'Not assigned').toString();
    final year = (student['academic_year'] ?? 'Not assigned').toString();
    final semester = (student['semester'] ?? 'Not assigned').toString();

    return Card(
      color: cardColor,
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE8DDBF)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: golden.withValues(alpha: 0.35),
                  child: const Icon(
                    Icons.person,
                    color: primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: primary,
                        ),
                      ),
                      Text(
                        'Student ID: ${student['student_id'] ?? '-'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Download individual student PDF',
                  onPressed: () => exportStudentsPdf(onlyStudent: student),
                  icon: const Icon(
                    Icons.picture_as_pdf_outlined,
                    color: primary,
                  ),
                ),
                Switch(
                  value: isActive,
                  activeThumbColor: primary,
                  onChanged: (value) => updateStudentStatus(student, value),
                ),
              ],
            ),
            const Divider(height: 22),
            _infoRow(Icons.email_outlined, email),
            _infoRow(Icons.phone_outlined, mobile),
            _infoRow(Icons.account_tree_outlined, branch),
            _infoRow(Icons.school_outlined, course),
            _infoRow(
              Icons.calendar_month_outlined,
              '$year  |  Semester: $semester',
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  isActive ? Icons.check_circle : Icons.cancel,
                  size: 16,
                  color: isActive ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 6),
                Text(
                  isActive ? 'Active' : 'Inactive',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isActive ? Colors.green : Colors.red,
                  ),
                ),
                const Spacer(),
                Text(
                  'Registered: ${(student['registered_at'] ?? '-').toString().split('T').first}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 17, color: primary),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Student Management',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: primary,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            tooltip: 'Export filtered students PDF',
            onPressed: filteredStudents.isEmpty
                ? null
                : () => exportStudentsPdf(),
            icon: const Icon(Icons.picture_as_pdf),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: loadStudents,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 45,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          errorMessage,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton.icon(
                          onPressed: loadStudents,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: loadStudents,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Row(
                        children: [
                          buildSummaryCard(
                            'Total Students',
                            students.length,
                            Icons.people_alt_outlined,
                          ),
                          const SizedBox(width: 8),
                          buildSummaryCard(
                            'Active',
                            activeCount,
                            Icons.verified_user_outlined,
                          ),
                          const SizedBox(width: 8),
                          buildSummaryCard(
                            'Inactive',
                            inactiveCount,
                            Icons.person_off_outlined,
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _buildHierarchyFilters(),
                      const SizedBox(height: 16),
                      TextField(
                        controller: searchController,
                        onChanged: (value) {
                          setState(() {
                            searchQuery = value;
                          });
                        },
                        decoration: InputDecoration(
                          hintText: 'Search name, email, mobile, branch...',
                          prefixIcon: const Icon(
                            Icons.search,
                            color: primary,
                          ),
                          suffixIcon: searchQuery.isNotEmpty
                              ? IconButton(
                                  onPressed: () {
                                    searchController.clear();
                                    setState(() {
                                      searchQuery = '';
                                    });
                                  },
                                  icon: const Icon(Icons.clear),
                                )
                              : null,
                          filled: true,
                          fillColor: cardColor,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Registered Students',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: primary,
                              ),
                            ),
                          ),
                          Text(
                            '${filteredStudents.length} records',
                            style: const TextStyle(
                              color: textColor,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (filteredStudents.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(30),
                          child: Column(
                            children: [
                              Icon(
                                Icons.people_outline,
                                size: 55,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 10),
                              Text(
                                'No students found.',
                                style: TextStyle(color: textColor),
                              ),
                            ],
                          ),
                        )
                      else
                        ...filteredStudents.map(
                          (student) => buildStudentCard(
                            Map<String, dynamic>.from(student as Map),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}
