import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../models/user_model.dart';
import '../../services/api_service.dart';

class ReportsAnalyticsScreen extends StatefulWidget {
  final UserModel user;

  const ReportsAnalyticsScreen({super.key, required this.user});

  @override
  State<ReportsAnalyticsScreen> createState() =>
      _ReportsAnalyticsScreenState();
}

class _ReportsAnalyticsScreenState extends State<ReportsAnalyticsScreen> {
  static const Color primary = Color(0xFFE98236);
  static const Color background = Color(0xFFFFF3E8);
  static const Color dark = Color(0xFF493629);

  int selectedTab = 0;
  bool loading = false;
  String? error;

  final Map<int, Map<String, dynamic>> reportData = {};
  final Set<int> loadedTabs = {};

  String? selectedProgramFilter;
  String? selectedBranchFilter;
  String? selectedCourseFilter;

  List<Map<String, dynamic>> reportPrograms = [];
  List<Map<String, dynamic>> reportBranches = [];
  List<Map<String, dynamic>> reportCourses = [];
  String? selectedYearFilter;
  String? selectedSemesterFilter;

  final List<String> tabs = [
    'Overview',
    'Students',
    'Student Progress',
    'Lecturer Uploads',
  ];

  final List<String> endpoints = [
    '/admin/reports/overview',
    '/admin/reports/students',
    '/admin/reports/student-progress',
    '/admin/reports/lecturer-uploads',
  ];

  @override
  void initState() {
    super.initState();
    loadAcademicFilters();
    loadReport(0);
  }

  List<Map<String, dynamic>> _convertFilterList(dynamic data) {
    if (data is! List) return [];

    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<void> loadAcademicFilters() async {
    final token = widget.user.token ?? '';
    if (token.isEmpty) return;

    try {
      final results = await Future.wait([
        ApiService.getData('/programs/', token: token),
        ApiService.getData('/branches/', token: token),
        ApiService.getData('/courses/', token: token),
      ]);

      if (!mounted) return;

      setState(() {
        reportPrograms = _convertFilterList(results[0]);
        reportBranches = _convertFilterList(results[1]);
        reportCourses = _convertFilterList(results[2]);
      });
    } catch (e) {
      debugPrint('Reports hierarchy loading failed: $e');
    }
  }

  int? _filterId(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  List<Map<String, dynamic>> get reportFilteredBranches {
    if (selectedProgramFilter == null) return [];

    final programId = int.tryParse(selectedProgramFilter!);
    if (programId == null) return [];

    return reportBranches.where((branch) {
      return _filterId(branch['program_id']) == programId;
    }).toList();
  }

  List<Map<String, dynamic>> get reportFilteredCourses {
    if (selectedBranchFilter == null) return [];

    final branchId = int.tryParse(selectedBranchFilter!);
    if (branchId == null) return [];

    return reportCourses.where((course) {
      return _filterId(course['branch_id']) == branchId;
    }).toList();
  }

  Future<void> loadReport(int index, {bool refresh = false}) async {
    if (loading) return;
    if (loadedTabs.contains(index) && !refresh) return;

    if (widget.user.token == null || widget.user.token!.isEmpty) {
      setState(() => error = 'Login token à¤‰à¤ªà¤²à¤¬à¥à¤§ à¤¨à¤¾à¤¹à¥€. à¤ªà¥à¤¨à¥à¤¹à¤¾ login à¤•à¤°à¤¾.');
      return;
    }

    setState(() {
      loading = true;
      error = null;
    });

    try {
      final response = await ApiService.getData(
        endpoints[index],
        token: widget.user.token!,
      );

      if (!mounted) return;

      if (response is! Map) {
        throw Exception('Invalid report response received.');
      }

      setState(() {
        reportData[index] = Map<String, dynamic>.from(response);
        loadedTabs.add(index);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  int number(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String textValue(dynamic value) {
    if (value == null || value.toString().isEmpty) return '-';
    return value.toString();
  }

  List<dynamic> listValue(dynamic value) {
    return value is List ? value : [];
  }


  String _filterText(dynamic value) {
    if (value == null || value.toString().trim().isEmpty) return '-';
    return value.toString().trim();
  }

  List<dynamic> _filteredReportStudents(List<dynamic> students) {
    return students.where((item) {
      if (item is! Map) return false;

      final student = Map<String, dynamic>.from(item);

      bool matchesId(String key, String? selected) {
        if (selected == null) return true;
        return _filterId(student[key])?.toString() == selected;
      }

      bool matchesText(String key, String? selected) {
        if (selected == null) return true;
        return _filterText(student[key]) == selected;
      }

      return matchesId('program_id', selectedProgramFilter) &&
          matchesId('branch_id', selectedBranchFilter) &&
          matchesId('course_id', selectedCourseFilter) &&
          matchesText('academic_year', selectedYearFilter) &&
          matchesText('semester', selectedSemesterFilter);
    }).toList();
  }

  List<String> _filterOptions(List<dynamic> students, String key) {
    final values = students
        .whereType<Map>()
        .map((item) => _filterText(item[key]))
        .where((value) => value != '-')
        .toSet()
        .toList();
    values.sort();
    return values;
  }

  Widget _reportDropdown(
    String label,
    String? selected,
    List<String> options,
    ValueChanged<String?> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      initialValue: selected,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
      items: [
        const DropdownMenuItem<String>(
          value: null,
          child: Text('All'),
        ),
        ...options.map(
          (value) => DropdownMenuItem<String>(
            value: value,
            child: Text(value, overflow: TextOverflow.ellipsis),
          ),
        ),
      ],
      onChanged: onChanged,
    );
  }

  Widget _reportHierarchyDropdown(
    String label,
    String? selected,
    List<Map<String, dynamic>> options,
    String idKey,
    String nameKey,
    ValueChanged<String?> onChanged,
  ) {
    final validOptions = options.where((item) {
      return item[idKey] != null && item[nameKey] != null;
    }).toList();

    final validIds = validOptions
        .map((item) => item[idKey].toString())
        .toSet();

    final safeSelected =
        selected != null && validIds.contains(selected) ? selected : null;

    return DropdownButtonFormField<String>(
      initialValue: safeSelected,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
      items: [
        const DropdownMenuItem<String>(
          value: null,
          child: Text('All'),
        ),
        ...validOptions.map((item) {
          final id = item[idKey].toString();
          final name = item[nameKey].toString();

          return DropdownMenuItem<String>(
            value: id,
            child: Text(name, overflow: TextOverflow.ellipsis),
          );
        }),
      ],
      onChanged: onChanged,
    );
  }

  Widget _buildReportFilters(List<dynamic> students) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Filter Student Records',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: dark,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      selectedProgramFilter = null;
                      selectedBranchFilter = null;
                      selectedCourseFilter = null;
                      selectedYearFilter = null;
                      selectedSemesterFilter = null;
                    });
                  },
                  child: const Text('Clear'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _reportHierarchyDropdown(
              'Program',
              selectedProgramFilter,
              reportPrograms,
              'id',
              'name',
              (value) {
                setState(() {
                  selectedProgramFilter = value;
                  selectedBranchFilter = null;
                  selectedCourseFilter = null;
                });
              },
            ),
            const SizedBox(height: 10),
            _reportHierarchyDropdown(
              'Branch',
              selectedBranchFilter,
              reportFilteredBranches,
              'id',
              'name',
              (value) {
                setState(() {
                  selectedBranchFilter = value;
                  selectedCourseFilter = null;
                });
              },
            ),
            const SizedBox(height: 10),
            _reportHierarchyDropdown(
              'Course',
              selectedCourseFilter,
              reportFilteredCourses,
              'id',
              'name',
              (value) => setState(() => selectedCourseFilter = value),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _reportDropdown(
                    'Year',
                    selectedYearFilter,
                    _filterOptions(students, 'academic_year'),
                    (value) => setState(() => selectedYearFilter = value),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _reportDropdown(
                    'Semester',
                    selectedSemesterFilter,
                    _filterOptions(students, 'semester'),
                    (value) => setState(() => selectedSemesterFilter = value),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> exportReportPdf() async {
    final data = reportData[selectedTab];
    if (data == null) return;

    final isProgress = selectedTab == 2;
    if (!isProgress && selectedTab != 1) return;

    final allStudents = listValue(data['students']);
    final students = _filteredReportStudents(allStudents);

    if (students.isEmpty) return;

    String val(dynamic value) => _filterText(value);

    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(28),
        build: (context) {
          final widgets = <pw.Widget>[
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
              isProgress ? 'Student Progress Report' : 'Student Details Report',
              style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 6),
            pw.Text('Filtered records: ${students.length}'),
            pw.Text('Generated: ${DateTime.now().toString().split(".").first}'),
            pw.SizedBox(height: 12),
          ];

          if (isProgress) {
            widgets.add(
              pw.TableHelper.fromTextArray(
                headers: [
                  'Student',
                  'Program',
                  'Branch',
                  'Course',
                  'Year',
                  'Sem',
                  'Theory',
                  'Practical',
                  'Coding',
                  'Videos',
                  'MCQ Attempts',
                  'MCQ Avg',
                  'Total Completed',
                ],
                data: students.map((item) {
                  final s = Map<String, dynamic>.from(item as Map);
                  final p = s['progress'] is Map
                      ? Map<String, dynamic>.from(s['progress'])
                      : <String, dynamic>{};
                  final mcq = p['mcq'] is Map
                      ? Map<String, dynamic>.from(p['mcq'])
                      : <String, dynamic>{};

                  String completed(String key) {
                    final section = p[key];
                    return section is Map
                        ? val(section['completed'])
                        : '0';
                  }

                  return [
                    val(s['student_name']),
                    val(s['program']),
                    val(s['branch']),
                    val(s['course']),
                    val(s['academic_year']),
                    val(s['semester']),
                    completed('theory_notes'),
                    completed('practicals'),
                    completed('coding_lab'),
                    completed('video_lectures'),
                    val(mcq['attempts']),
                    val(mcq['average_obtained_marks']),
                    val(s['total_completed_items']),
                  ];
                }).toList(),
                headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 7,
                ),
                cellStyle: const pw.TextStyle(fontSize: 6),
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColors.orange100,
                ),
                cellPadding: const pw.EdgeInsets.all(4),
              ),
            );
          } else {
            widgets.add(
              pw.TableHelper.fromTextArray(
                headers: [
                  'Student ID',
                  'Name',
                  'Email',
                  'Mobile',
                  'Program',
                  'Branch',
                  'Course',
                  'Year',
                  'Semester',
                ],
                data: students.map((item) {
                  final s = Map<String, dynamic>.from(item as Map);
                  return [
                    val(s['student_id']),
                    val(s['name']),
                    val(s['email']),
                    val(s['mobile']),
                    val(s['program']),
                    val(s['branch']),
                    val(s['course']),
                    val(s['academic_year']),
                    val(s['semester']),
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
                cellPadding: const pw.EdgeInsets.all(5),
              ),
            );
          }

          return widgets;
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: isProgress
          ? 'Student_Progress_Report.pdf'
          : 'Student_Details_Report.pdf',
    );
  }

  Widget metricCard(String title, dynamic value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: primary, size: 27),
          const SizedBox(height: 12),
          Text(
            number(value).toString(),
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: dark,
            ),
          ),
          const SizedBox(height: 5),
          Text(title, style: const TextStyle(color: Colors.black54)),
        ],
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
          color: dark,
        ),
      ),
    );
  }

  Widget dataTile(String title, String subtitle, {IconData? icon}) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: primary.withValues(alpha: 0.12)),
      ),
      child: ListTile(
        leading: Icon(icon ?? Icons.analytics_outlined, color: primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
      ),
    );
  }

  Widget buildOverview(Map<String, dynamic> data) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'College Overview',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: dark),
        ),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.45,
          children: [
            metricCard('Total Students', data['total_students'], Icons.groups),
            metricCard('Lecturers', data['total_lecturers'], Icons.person),
            metricCard('HODs', data['total_hods'], Icons.supervisor_account),
            metricCard('Branches', data['total_branches'], Icons.account_tree),
            metricCard('Courses', data['total_courses'], Icons.menu_book),
          ],
        ),
        sectionTitle('Reports Information'),
        dataTile(
          'Student Reports',
          'Branch-wise à¤†à¤£à¤¿ course-wise student details',
        ),
        dataTile(
          'Student Progress',
          'Theory, practicals, coding lab, videos à¤†à¤£à¤¿ MCQ activity',
        ),
        dataTile(
          'Lecturer Uploads',
          'Lecturer uploaded learning content details',
        ),
      ],
    );
  }


  Widget buildStudents(Map<String, dynamic> data) {
    final allStudents = listValue(data['students']);
    final students = _filteredReportStudents(allStudents);

    final branchCounts = <String, int>{};
    final courseCounts = <String, int>{};

    for (final item in students.whereType<Map>()) {
      final branch = _filterText(item['branch']);
      final course = _filterText(item['course']);
      if (branch != '-') {
        branchCounts[branch] = (branchCounts[branch] ?? 0) + 1;
      }
      if (course != '-') {
        courseCounts[course] = (courseCounts[course] ?? 0) + 1;
      }
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildReportFilters(allStudents),
        metricCard('Filtered Students', students.length, Icons.groups),
        sectionTitle('Branch-wise Students'),
        if (branchCounts.isEmpty)
          const Text('Branch-wise data ?????? ????.')
        else
          ...branchCounts.entries.map((entry) => dataTile(
                entry.key,
                'Students: ${entry.value}',
                icon: Icons.account_tree,
              )),
        sectionTitle('Course-wise Students'),
        if (courseCounts.isEmpty)
          const Text('Course-wise data ?????? ????.')
        else
          ...courseCounts.entries.map((entry) => dataTile(
                entry.key,
                'Students: ${entry.value}',
                icon: Icons.menu_book,
              )),
        sectionTitle('Student Details (${students.length})'),
        if (students.isEmpty)
          const Text('Selected filters ???? student records ?????? ?????.')
        else
          ...students.map((student) => dataTile(
                textValue(student['name']),
                'Email: ${textValue(student['email'])}\n'
                'Program: ${textValue(student['program'])} | '
                'Branch: ${textValue(student['branch'])}\n'
                'Course: ${textValue(student['course'])} | '
                'Year: ${textValue(student['academic_year'])} | '
                'Semester: ${textValue(student['semester'])}',
                icon: Icons.person_outline,
              )),
      ],
    );
  }


  Widget buildProgress(Map<String, dynamic> data) {
    final allStudents = listValue(data['students']);
    final students = _filteredReportStudents(allStudents);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildReportFilters(allStudents),
        metricCard('Filtered Students', students.length, Icons.groups),
        sectionTitle('Student Learning Progress'),
        if (students.isEmpty)
          const Text('Selected filters ???? progress records ?????? ?????.')
        else
          ...students.map((student) {
            final progress = student['progress'] is Map
                ? Map<String, dynamic>.from(student['progress'])
                : <String, dynamic>{};

            final theory = progress['theory_notes'] is Map
                ? progress['theory_notes']['completed']
                : 0;
            final practical = progress['practicals'] is Map
                ? progress['practicals']['completed']
                : 0;
            final coding = progress['coding_lab'] is Map
                ? progress['coding_lab']['completed']
                : 0;
            final videos = progress['video_lectures'] is Map
                ? progress['video_lectures']['completed']
                : 0;
            final mcq = progress['mcq'] is Map
                ? Map<String, dynamic>.from(progress['mcq'])
                : <String, dynamic>{};

            return Card(
              color: Colors.white,
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      textValue(student['student_name']),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${textValue(student['program'])} | '
                      '${textValue(student['branch'])} | '
                      '${textValue(student['course'])} | '
                      'Year ${textValue(student['academic_year'])} | '
                      'Semester ${textValue(student['semester'])}',
                    ),
                    const Divider(),
                    Text('Theory Notes completed: ${number(theory)}'),
                    Text('Practicals completed: ${number(practical)}'),
                    Text('Coding Lab completed: ${number(coding)}'),
                    Text('Video Lectures completed: ${number(videos)}'),
                    Text('MCQ Attempts: ${number(mcq['attempts'])}'),
                    Text(
                      'MCQ Average Marks: ${textValue(mcq['average_obtained_marks'])}',
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Total completed items: ${number(student['total_completed_items'])}',
                      style: const TextStyle(
                        color: primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        if (data['note'] != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              textValue(data['note']),
              style: const TextStyle(color: Colors.black54),
            ),
          ),
      ],
    );
  }

  Widget buildUploads(Map<String, dynamic> data) {
    final uploads = listValue(data['uploads']);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        metricCard('Total Uploads', data['total_uploads'], Icons.cloud_upload),
        sectionTitle('Lecturer Upload Details'),
        if (uploads.isEmpty)
          const Text('Upload records à¤‰à¤ªà¤²à¤¬à¥à¤§ à¤¨à¤¾à¤¹à¥€à¤¤.')
        else
          ...uploads.map((upload) => dataTile(
                textValue(upload['title']),
                'Type: ${textValue(upload['content_type'])}\n'
                'Lecturer: ${textValue(upload['lecturer_name'])}\n'
                'Subject: ${textValue(upload['subject'])}\n'
                'Course: ${textValue(upload['course'])} | '
                'Branch: ${textValue(upload['branch'])}\n'
                'Uploaded: ${textValue(upload['uploaded_at'])}',
                icon: Icons.upload_file,
              )),
        if (data['note'] != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(textValue(data['note'])),
          ),
      ],
    );
  }

  Widget buildContent() {
    if (loading && !reportData.containsKey(selectedTab)) {
      return const Center(
        child: CircularProgressIndicator(color: primary),
      );
    }

    if (error != null && !reportData.containsKey(selectedTab)) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 42),
              const SizedBox(height: 12),
              Text(error!, textAlign: TextAlign.center),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () => loadReport(selectedTab, refresh: true),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final data = reportData[selectedTab];
    if (data == null) return const SizedBox.shrink();

    switch (selectedTab) {
      case 0:
        return buildOverview(data);
      case 1:
        return buildStudents(data);
      case 2:
        return buildProgress(data);
      case 3:
        return buildUploads(data);
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: background,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            color: Colors.white,
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Reports & Analytics',
                    style: TextStyle(
                      color: dark,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (selectedTab == 1 || selectedTab == 2)
                  IconButton(
                    tooltip: 'Export filtered report PDF',
                    onPressed: () {
                      final records = listValue(
                        reportData[selectedTab]?['students'],
                      );
                      if (_filteredReportStudents(records).isNotEmpty) {
                        exportReportPdf();
                      }
                    },
                    icon: const Icon(
                      Icons.picture_as_pdf,
                      color: primary,
                    ),
                  ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: () => loadReport(selectedTab, refresh: true),
                  icon: const Icon(Icons.refresh, color: primary),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            child: Row(
              children: List.generate(tabs.length, (index) {
                final selected = selectedTab == index;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(tabs[index]),
                    selected: selected,
                    selectedColor: primary.withValues(alpha: 0.2),
                    onSelected: (_) {
                      setState(() {
                        selectedTab = index;
                        error = null;
                      });
                      loadReport(index);
                    },
                  ),
                );
              }),
            ),
          ),
          if (loading && reportData.containsKey(selectedTab))
            const LinearProgressIndicator(color: primary, minHeight: 2),
          if (error != null && reportData.containsKey(selectedTab))
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(error!, style: const TextStyle(color: Colors.red)),
            ),
          Expanded(child: buildContent()),
        ],
      ),
    );
  }
}
