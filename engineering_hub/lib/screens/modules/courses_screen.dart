
import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../services/api_service.dart';

class CoursesScreen extends StatefulWidget {
  final UserModel user;

  const CoursesScreen({
    super.key,
    required this.user,
  });

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  static const Color primaryColor = Color(0xFF123B70);

  bool isLoading = true;
  String? errorMessage;
  List<dynamic> courses = [];

  @override
  void initState() {
    super.initState();
    loadCourses();
  }

  Future<void> loadCourses() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final result = await ApiService.getData(
        '/courses/',
        token: widget.user.token ?? '',
      );

      if (!mounted) return;

      setState(() {
        courses = result is List ? result : [];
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5FA),
      appBar: AppBar(
        title: const Text('Engineering Courses'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadCourses,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        errorMessage!,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: loadCourses,
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                )
              : courses.isEmpty
                  ? const Center(
                      child: Text(
                        'No Courses Available',
                        style: TextStyle(fontSize: 17),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: courses.length,
                      itemBuilder: (context, index) {
                        final course = courses[index];

                        final name =
                            (course['name'] ?? 'Unknown Course').toString();

                        final level =
                            (course['level'] ?? '').toString();

                        final duration =
                            (course['duration_years'] ?? '').toString();

                        final branchId =
                            (course['branch_id'] ?? '').toString();

                        return Card(
                          elevation: 3,
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(14),
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFFE2EAF5),
                              child: Icon(
                                Icons.school,
                                color: primaryColor,
                              ),
                            ),
                            title: Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (level.isNotEmpty)
                                  Text('Level: $level'),
                                if (duration.isNotEmpty)
                                  Text('Duration: $duration Years'),
                                if (branchId.isNotEmpty)
                                  Text('Branch ID: $branchId'),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
