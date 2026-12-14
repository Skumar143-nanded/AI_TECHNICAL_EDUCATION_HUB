
import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/api_service.dart';
import 'practical_manuals_screen.dart';

class SubjectsScreen extends StatefulWidget {
  final UserModel user;

  const SubjectsScreen({
    super.key,
    required this.user,
  });

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen> {
  static const Color primaryColor = Color(0xFF123B70);
  static const Color backgroundColor = Color(0xFFFFF8E8);
  static const Color lightYellow = Color(0xFFFFFFE8);
  static const Color cardColor = Color(0xFFFFFDF7);
  static const Color goldenColor = Color(0xFFE8C779);

  List<dynamic> subjects = [];
  bool isLoading = true;
  String? errorMessage;

  String get token => widget.user.token ?? '';

  @override
  void initState() {
    super.initState();
    loadSubjects();
  }

  Future<void> loadSubjects() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final response = await ApiService.getData(
        '/subjects/',
        token: token,
      );

      if (response is List) {
        subjects = response;
      } else {
        subjects = [];
      }
    } catch (e) {
      errorMessage = e.toString();
    }

    if (!mounted) return;

    setState(() {
      isLoading = false;
    });
  }

  int? getSubjectId(dynamic subject) {
    if (subject is! Map) return null;

    final value = subject['id'] ?? subject['subject_id'];

    if (value is int) return value;

    return int.tryParse(value?.toString() ?? '');
  }

  String subjectName(dynamic subject) {
    if (subject is! Map) return 'Untitled Subject';

    return (subject['name'] ?? subject['subject_name'] ?? 'Untitled Subject')
        .toString();
  }

  void openSubject(Map<String, dynamic> subject) {
    final subjectId = getSubjectId(subject);

    if (subjectId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Subject ID is missing.'),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StudentSubjectDetailsScreen(
          user: widget.user,
          subject: subject,
          subjectId: subjectId,
        ),
      ),
    );
  }

  Widget buildSubjectCard(dynamic item) {
    final subject = Map<String, dynamic>.from(item as Map);

    final name = subjectName(subject);
    final code = subject['code']?.toString() ?? 'N/A';
    final semester = subject['semester']?.toString() ?? 'N/A';

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [cardColor, lightYellow],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: goldenColor.withValues(alpha: 0.75)),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.06),
            blurRadius: 9,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          borderRadius: BorderRadius.circular(17),
          onTap: () => openSubject(subject),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: goldenColor.withValues(alpha: 0.25),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.menu_book,
                    color: primaryColor,
                    size: 29,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Code: $code',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                      Text(
                        'Semester: $semester',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 17,
                  color: primaryColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'My Subjects',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadSubjects,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Subjects',
          ),
        ],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: primaryColor),
            )
          : errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 42,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: loadSubjects,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : subjects.isEmpty
                  ? const Center(
                      child: Text(
                        'No Subjects Available',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: loadSubjects,
                      color: primaryColor,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        children: [
                          const Text(
                            'My Academic Subjects',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Select a subject to view its syllabus and practical list.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 18),
                          ...subjects.map(buildSubjectCard),
                        ],
                      ),
                    ),
    );
  }
}

// =====================================================
// STUDENT SUBJECT DETAILS
// =====================================================

class StudentSubjectDetailsScreen extends StatelessWidget {
  final UserModel user;
  final Map<String, dynamic> subject;
  final int subjectId;

  const StudentSubjectDetailsScreen({
    super.key,
    required this.user,
    required this.subject,
    required this.subjectId,
  });

  static const Color primaryColor = Color(0xFF123B70);
  static const Color backgroundColor = Color(0xFFFFF8E8);
  static const Color lightYellow = Color(0xFFFFFFE8);
  static const Color cardColor = Color(0xFFFFFDF7);
  static const Color goldenColor = Color(0xFFE8C779);

  void openSyllabus(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StudentSyllabusScreen(
          user: user,
          subject: subject,
          subjectId: subjectId,
        ),
      ),
    );
  }

  void openPracticals(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PracticalManualsScreen(
          user: user,
          subjectId: subjectId,
        ),
      ),
    );
  }

  Widget optionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [cardColor, lightYellow],
        ),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: goldenColor.withValues(alpha: 0.75)),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.06),
            blurRadius: 9,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(15),
        leading: CircleAvatar(
          radius: 25,
          backgroundColor: goldenColor.withValues(alpha: 0.25),
          child: Icon(icon, color: primaryColor, size: 27),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: primaryColor,
            fontSize: 16,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(subtitle),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          color: primaryColor,
          size: 17,
        ),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = subject['name']?.toString() ?? 'Subject';
    final code = subject['code']?.toString() ?? 'N/A';

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text('Subject Details'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [cardColor, lightYellow],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: goldenColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.menu_book,
                    color: primaryColor,
                    size: 35,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Subject Code: $code',
                    style: const TextStyle(color: Colors.black54),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            const Text(
              'Subject Learning Materials',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            optionCard(
              icon: Icons.menu_book,
              title: 'Syllabus',
              subtitle: 'View subject units and syllabus details',
              onTap: () => openSyllabus(context),
            ),
            optionCard(
              icon: Icons.science,
              title: 'Practical List',
              subtitle: 'View practicals for this subject',
              onTap: () => openPracticals(context),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// STUDENT SYLLABUS SCREEN
// =====================================================

class StudentSyllabusScreen extends StatefulWidget {
  final UserModel user;
  final Map<String, dynamic> subject;
  final int subjectId;

  const StudentSyllabusScreen({
    super.key,
    required this.user,
    required this.subject,
    required this.subjectId,
  });

  @override
  State<StudentSyllabusScreen> createState() =>
      _StudentSyllabusScreenState();
}

class _StudentSyllabusScreenState extends State<StudentSyllabusScreen> {
  static const Color primaryColor = Color(0xFF123B70);
  static const Color backgroundColor = Color(0xFFFFF8E8);
  static const Color cardColor = Color(0xFFFFFDF7);
  static const Color goldenColor = Color(0xFFE8C779);

  List<dynamic> syllabus = [];
  bool isLoading = true;
  String? errorMessage;

  String get token => widget.user.token ?? '';

  @override
  void initState() {
    super.initState();
    loadSyllabus();
  }

  Future<void> loadSyllabus() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await ApiService.getData(
        '/subjects/${widget.subjectId}/syllabus',
        token: token,
      );

      if (response is List) {
        syllabus = response;
      } else {
        syllabus = [];
      }
    } catch (e) {
      errorMessage = e.toString();
    }

    if (!mounted) return;

    setState(() {
      isLoading = false;
    });
  }

  Widget syllabusCard(dynamic item) {
    final unit = Map<String, dynamic>.from(item as Map);

    final unitNumber = unit['unit_number']?.toString() ?? '';
    final title = unit['title']?.toString() ?? 'Untitled Unit';
    final content = unit['content']?.toString() ?? '';
    final outcomes = unit['learning_outcomes']?.toString() ?? '';

    return Card(
      color: cardColor,
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: goldenColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: goldenColor.withValues(alpha: 0.3),
                  child: Text(
                    unitNumber,
                    style: const TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                ),
              ],
            ),
            if (content.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Syllabus Details',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              const SizedBox(height: 6),
              Text(content),
            ],
            if (outcomes.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Learning Outcomes',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              const SizedBox(height: 6),
              Text(outcomes),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subjectName =
        widget.subject['name']?.toString() ?? 'Subject Syllabus';

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text('Syllabus'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadSyllabus,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: primaryColor),
            )
          : errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: loadSyllabus,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : syllabus.isEmpty
                  ? const Center(
                      child: Text(
                        'Syllabus not available for this subject.',
                        style: TextStyle(
                          color: primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: loadSyllabus,
                      color: primaryColor,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        children: [
                          Text(
                            subjectName,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                          const SizedBox(height: 15),
                          ...syllabus.map(syllabusCard),
                        ],
                      ),
                    ),
    );
  }
}
