
import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/api_service.dart';

class StudentProfileScreen extends StatefulWidget {
  final UserModel user;

  const StudentProfileScreen({
    super.key,
    required this.user,
  });

  @override
  State<StudentProfileScreen> createState() =>
      _StudentProfileScreenState();
}

class _StudentProfileScreenState
    extends State<StudentProfileScreen> {
  static const Color primaryColor = Color(0xFF123B70);
  static const Color backgroundColor = Color(0xFFF2F5FA);

  Map<String, dynamic>? progressData;
  Map<String, dynamic> modules = {};

  bool isLoading = true;
  String? errorMessage;

  String get token => widget.user.token ?? '';

  final List<Map<String, dynamic>> moduleDetails = [
    {
      'key': 'theory_notes',
      'title': 'Theory Notes',
      'icon': Icons.menu_book,
    },
    {
      'key': 'practicals',
      'title': 'Practicals',
      'icon': Icons.science,
    },
    {
      'key': 'coding_lab',
      'title': 'Coding Lab',
      'icon': Icons.code,
    },
    {
      'key': 'mcq_exams',
      'title': 'MCQ Exams',
      'icon': Icons.quiz,
    },
    {
      'key': 'projects',
      'title': 'Projects',
      'icon': Icons.engineering,
    },
    {
      'key': 'video_lectures',
      'title': 'Video Lectures',
      'icon': Icons.play_circle,
    },
    {
      'key': 'previous_papers',
      'title': 'Previous Papers',
      'icon': Icons.description,
    },
    {
      'key': 'viva',
      'title': 'Viva Preparation',
      'icon': Icons.question_answer,
    },
  ];

  @override
  void initState() {
    super.initState();
    loadStudentProgress();
  }

  Future<void> loadStudentProgress() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      if (token.isEmpty) {
        throw Exception('Login token not available. Please login again.');
      }

      final response = await ApiService.getData(
        '/student-progress/',
        token: token,
      );

      if (response is! Map) {
        throw Exception('Invalid progress response from server.');
      }

      if (!mounted) return;

      setState(() {
        progressData = Map<String, dynamic>.from(response);

        final data = response['modules'];

        modules = data is Map
            ? Map<String, dynamic>.from(data)
            : {};

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  String displayValue(dynamic value) {
    if (value == null || value.toString().isEmpty) {
      return 'Not Available';
    }
    return value.toString();
  }

  Widget profileItem(
    IconData icon,
    String title,
    String value,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 2,
      child: ListTile(
        leading: Icon(
          icon,
          color: primaryColor,
          size: 28,
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.black54,
            fontSize: 13,
          ),
        ),
        subtitle: Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: primaryColor,
          ),
        ),
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 22,
        bottom: 12,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: primaryColor,
          ),
        ),
      ),
    );
  }

  Widget progressCard(Map<String, dynamic> item) {
    final String key = item['key'];
    final Map<String, dynamic> data =
        Map<String, dynamic>.from(modules[key] ?? {});

    final bool isMcq = key == 'mcq_exams';

    final int completed =
        (data['completed'] as num?)?.toInt() ?? 0;

    final int total =
        (data['total'] as num?)?.toInt() ?? 0;

    final int pending =
        (data['pending'] as num?)?.toInt() ?? 0;

    final int attempts =
        (data['attempts'] as num?)?.toInt() ?? 0;

    final double percentage =
        ((data['percentage'] as num?)?.toDouble() ?? 0)
            .clamp(0.0, 100.0);

    final String progressText = isMcq
        ? '$attempts Exams Attempted'
        : '$completed / $total Completed';

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFFE2EAF5),
                  child: Icon(
                    item['icon'],
                    color: primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item['title'],
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (!isMcq)
                  Text(
                    '${percentage.toStringAsFixed(0)}%',
                    style: const TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 15),

            Text(
              progressText,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),

            const SizedBox(height: 10),

            if (!isMcq)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : percentage / 100,
                  minHeight: 9,
                  backgroundColor: Colors.grey.shade200,
                  color: primaryColor,
                ),
              ),

            const SizedBox(height: 8),

            if (isMcq) ...[
              Text(
                'Average Marks: ${displayValue(data['average_marks'])}',
                style: const TextStyle(
                  color: Colors.black54,
                ),
              ),
            ] else ...[
              Text(
                'Pending: $pending',
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget buildProfile() {
    final data = progressData ?? {};

    final List<dynamic> subjects =
        data['subjects'] is List ? data['subjects'] : [];

    return RefreshIndicator(
      onRefresh: loadStudentProgress,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            const SizedBox(height: 10),

            const CircleAvatar(
              radius: 48,
              backgroundColor: Color(0xFFE2EAF5),
              child: Icon(
                Icons.person,
                size: 58,
                color: primaryColor,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              widget.user.name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),

            Text(
              widget.user.email,
              style: const TextStyle(
                color: Colors.black54,
              ),
            ),

            sectionTitle('Student Information'),

            profileItem(
              Icons.badge,
              'Student ID',
              displayValue(data['student_id'] ?? widget.user.id),
            ),

            profileItem(
              Icons.person,
              'Full Name',
              displayValue(data['student_name'] ?? widget.user.name),
            ),

            profileItem(
              Icons.account_tree,
              'Branch',
              displayValue(data['branch']),
            ),

            profileItem(
              Icons.school,
              'Course',
              displayValue(data['course']),
            ),

            profileItem(
              Icons.calendar_month,
              'Academic Year',
              data['academic_year'] == null
                  ? 'Not Available'
                  : 'Year ${data['academic_year']}',
            ),

            profileItem(
              Icons.menu_book,
              'Semester',
              data['semester'] == null
                  ? 'Not Available'
                  : 'Semester ${data['semester']}',
            ),

            sectionTitle('My Subjects'),

            if (subjects.isEmpty)
              const Card(
                child: ListTile(
                  title: Text('No subjects available'),
                ),
              )
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: subjects.map((subject) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 7,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle_outline,
                              color: primaryColor,
                              size: 19,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                subject.toString(),
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),

            sectionTitle('Complete Learning Progress'),

            ...moduleDetails.map(progressCard),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: loadStudentProgress,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh Progress'),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text('Student Profile'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadStudentProgress,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Profile',
          ),
        ],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: primaryColor,
              ),
            )
          : errorMessage != null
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
                        const Text(
                          'Unable to load Student Profile',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 15),
                        ElevatedButton.icon(
                          onPressed: loadStudentProgress,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : buildProfile(),
    );
  }
}
