
import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../services/api_service.dart';

class AdminSubjectManagementScreen extends StatefulWidget {
  final UserModel user;

  const AdminSubjectManagementScreen({
    super.key,
    required this.user,
  });

  @override
  State<AdminSubjectManagementScreen> createState() =>
      _AdminSubjectManagementScreenState();
}

class _AdminSubjectManagementScreenState
    extends State<AdminSubjectManagementScreen> {
  static const Color navy = Color(0xFFE98236);
  static const Color cream = Color(0xFFFFF3E8);

  bool loading = true;
  String? error;

  List<dynamic> programs = [];
  List<dynamic> branches = [];
  List<dynamic> courses = [];
  List<dynamic> subjects = [];

  int? selectedProgram;
  int? selectedBranch;
  int? selectedCourse;
  int? selectedYear;
  int? selectedSemester;

  String search = '';

  String get token => widget.user.token ?? '';

  @override
  void initState() {
    super.initState();
    loadInitialData();
  }

  int number(dynamic value) =>
      int.tryParse(value?.toString() ?? '') ?? 0;

  int get selectedCourseDuration {
    final result = courses.where(
      (c) => number(c['id']) == selectedCourse,
    );

    if (result.isEmpty) return 0;

    final duration = number(result.first['duration_years']);
    return duration > 0 ? duration : 0;
  }

  int get availableDurationYears {
    if (selectedCourse != null) return selectedCourseDuration;

    final durations = filteredCourses
        .map((c) => number(c['duration_years']))
        .where((duration) => duration > 0)
        .toList();

    if (durations.isEmpty) return 0;

    return durations.reduce((a, b) => a > b ? a : b);
  }

  Future<List<dynamic>> fetchList(String endpoint) async {
    final result = await ApiService.getData(
      endpoint,
      token: token,
    );

    return result is List ? result : [];
  }

  Future<void> loadInitialData() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final results = await Future.wait([
        fetchList('/programs/admin/all'),
        fetchList('/branches/admin/all'),
        fetchList('/courses/admin/all'),
      ]);

      if (!mounted) return;

      setState(() {
        programs = results[0];
        branches = results[1];
        courses = results[2];
      });

      await loadSubjects();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  Future<void> loadSubjects() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      String endpoint = '/subjects/';

      final params = <String>[];

      if (selectedCourse != null) {
        params.add('course_id=$selectedCourse');
      }

      if (selectedSemester != null) {
        params.add('semester=$selectedSemester');
      }

      if (params.isNotEmpty) {
        endpoint += '?${params.join('&')}';
      }

      final result = await ApiService.getData(
        endpoint,
        token: token,
      );

      if (!mounted) return;

      setState(() {
        subjects = result is List ? result : [];
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  List<dynamic> get filteredBranches {
    return branches.where((b) {
      return selectedProgram == null ||
          number(b['program_id']) == selectedProgram;
    }).toList();
  }

  List<dynamic> get filteredCourses {
    return courses.where((c) {
      final courseBranchId = number(c['branch_id']);

      if (selectedBranch != null &&
          courseBranchId != selectedBranch) {
        return false;
      }

      if (selectedProgram != null) {
        final matchingBranch = branches.where(
          (b) => number(b['id']) == courseBranchId,
        );

        if (matchingBranch.isEmpty ||
            number(matchingBranch.first['program_id']) !=
                selectedProgram) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  List<dynamic> get visibleSubjects {
    return subjects.where((s) {
      final subjectCourseId = number(s['course_id']);

      final course = courses.where(
        (c) => number(c['id']) == subjectCourseId,
      );

      if (course.isEmpty) return false;

      final courseData = course.first;
      final courseBranchId = number(courseData['branch_id']);

      if (selectedCourse != null &&
          subjectCourseId != selectedCourse) {
        return false;
      }

      if (selectedBranch != null &&
          courseBranchId != selectedBranch) {
        return false;
      }

      if (selectedProgram != null) {
        final branch = branches.where(
          (b) => number(b['id']) == courseBranchId,
        );

        if (branch.isEmpty ||
            number(branch.first['program_id']) != selectedProgram) {
          return false;
        }
      }

      if (selectedYear != null &&
          number(s['academic_year']) != selectedYear) {
        return false;
      }

      if (selectedSemester != null &&
          number(s['semester']) != selectedSemester) {
        return false;
      }

      final name = (s['name'] ?? '').toString().toLowerCase();
      final code = (s['code'] ?? '').toString().toLowerCase();
      final query = search.toLowerCase();

      return name.contains(query) || code.contains(query);
    }).toList();
  }

  String courseName(dynamic courseId) {
    final result = courses.where(
      (c) => number(c['id']) == number(courseId),
    );

    return result.isEmpty
        ? 'Unknown Course'
        : (result.first['name'] ?? '').toString();
  }

  String branchName(dynamic branchId) {
    final result = branches.where(
      (b) => number(b['id']) == number(branchId),
    );

    return result.isEmpty
        ? 'Unknown Branch'
        : (result.first['name'] ?? '').toString();
  }

  String programName(dynamic programId) {
    final result = programs.where(
      (p) => number(p['id']) == number(programId),
    );

    return result.isEmpty
        ? 'Unknown Program'
        : (result.first['name'] ?? '').toString();
  }

  Future<void> saveSubject({
    int? subjectId,
    required Map<String, dynamic> data,
  }) async {
    try {
      if (subjectId == null) {
        await ApiService.postData(
          '/subjects/',
          data,
          token: token,
        );
      } else {
        await ApiService.putData(
          '/subjects/$subjectId',
          data,
          token: token,
        );
      }

      if (!mounted) return;

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            subjectId == null
                ? 'Subject added successfully'
                : 'Subject updated successfully',
          ),
          backgroundColor: Colors.green,
        ),
      );

      await loadSubjects();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  // ACTIVATE / DEACTIVATE SUBJECT

  Future<void> changeStatus(
    int id,
    bool isActive,
  ) async {
    try {
      Map<String, dynamic> data = {};
      Map<String, dynamic> dependencies = {};

      if (isActive) {
        final response = await ApiService.getData(
          '/subjects/admin/$id/dependencies',
          token: token,
        );

        if (!mounted) return;

        data = Map<String, dynamic>.from(response as Map);

        dependencies = Map<String, dynamic>.from(
          data['dependencies'] ?? data,
        );
      }

      int countOf(String key) {
        final value = dependencies[key] ?? data[key] ?? 0;
        return int.tryParse(value.toString()) ?? 0;
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: cream,
            title: Text(
              isActive ? 'Archive Subject?' : 'Activate Subject?',
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isActive
                        ? 'Linked records for this subject:'
                        : 'Do you want to activate this subject?',
                  ),
                  if (isActive) ...[
                    const SizedBox(height: 12),
                    Text('Syllabus: ${countOf('syllabus_count')}'),
                    Text(
                      'Lecturer Assignments: '
                      '${countOf('lecturer_assignments')}',
                    ),
                    Text(
                      'Learning Resources: '
                      '${countOf('resources_count')}',
                    ),
                    Text(
                      'Practicals: ${countOf('practicals_count')}',
                    ),
                    Text(
                      'Coding Exercises: ${countOf('coding_count')}',
                    ),
                    Text(
                      'MCQ Questions: ${countOf('mcq_count')}',
                    ),
                    Text(
                      'Video Lectures: ${countOf('videos_count')}',
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Total Linked Records: '
                      '${countOf('total_linked_records')}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Archiving will not delete syllabus, '
                      'resources, practicals, MCQs, videos, '
                      'or lecturer assignments. All linked '
                      'academic records will be preserved.',
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: navy,
                  foregroundColor: Colors.white,
                ),
                onPressed: () =>
                    Navigator.pop(dialogContext, true),
                child: Text(
                  isActive ? 'Archive Subject' : 'Activate',
                ),
              ),
            ],
          );
        },
      );

      if (!mounted || confirmed != true) return;

      await ApiService.putData(
        '/subjects/$id/status',
        {'is_active': !isActive},
        token: token,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isActive
                ? 'Subject archived successfully. Records preserved.'
                : 'Subject activated successfully.',
          ),
        ),
      );

      await loadSubjects();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  // SAFE DELETE: ARCHIVE SUBJECT AND PRESERVE LINKED RECORDS

  Future<void> deleteSubject(
    int id,
    String name,
  ) async {
    try {
      final response = await ApiService.getData(
        '/subjects/admin/$id/dependencies',
        token: token,
      );

      if (!mounted) return;

      final data = Map<String, dynamic>.from(response as Map);

      final dependencies = Map<String, dynamic>.from(
        data['dependencies'] ?? data,
      );

      int countOf(String key) {
        final value = dependencies[key] ?? data[key] ?? 0;
        return int.tryParse(value.toString()) ?? 0;
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: cream,
            title: const Text(
              'Delete Subject?',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Are you sure you want to delete "$name"?',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Related Records:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Syllabus: ${countOf('syllabus_count')}',
                  ),
                  Text(
                    'Lecturer Assignments: '
                    '${countOf('lecturer_assignments')}',
                  ),
                  Text(
                    'Learning Resources: '
                    '${countOf('resources_count')}',
                  ),
                  Text(
                    'Practicals: ${countOf('practicals_count')}',
                  ),
                  Text(
                    'Coding Exercises: ${countOf('coding_count')}',
                  ),
                  Text(
                    'MCQ Questions: ${countOf('mcq_count')}',
                  ),
                  Text(
                    'Video Lectures: ${countOf('videos_count')}',
                  ),
                  const Divider(),
                  Text(
                    'Total Linked Records: '
                    '${countOf('total_linked_records')}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'IMPORTANT:',
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'This action will archive the subject only. '
                    'All linked syllabus, resources, practicals, '
                    'coding exercises, MCQs, videos and lecturer '
                    'assignments will be preserved. '
                    'No academic records will be permanently deleted.',
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade700,
                  foregroundColor: Colors.white,
                ),
                onPressed: () =>
                    Navigator.pop(dialogContext, true),
                child: const Text('Delete (Archive)'),
              ),
            ],
          );
        },
      );

      if (!mounted || confirmed != true) return;

      await ApiService.putData(
        '/subjects/$id/status',
        {'is_active': false},
        token: token,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Subject deleted (archived) successfully. '
            'All linked records preserved.',
          ),
          backgroundColor: Colors.green,
        ),
      );

      await loadSubjects();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Subject could not be archived: $e'),
        ),
      );
    }
  }

  Future<void> showSubjectDialog({
    Map<String, dynamic>? subject,
  }) async {
    final isEdit = subject != null;

    final nameController = TextEditingController(
      text: subject?['name']?.toString() ?? '',
    );

    final codeController = TextEditingController(
      text: subject?['code']?.toString() ?? '',
    );

    final descriptionController = TextEditingController(
      text: subject?['description']?.toString() ?? '',
    );

    int? programId = selectedProgram;
    int? branchId = selectedBranch;

    int? courseId = subject == null
        ? selectedCourse
        : number(subject['course_id']);

    if (subject != null) {
      final existingCourse = courses.where(
        (c) => number(c['id']) == courseId,
      );

      if (existingCourse.isNotEmpty) {
        branchId = number(existingCourse.first['branch_id']);

        final existingBranch = branches.where(
          (b) => number(b['id']) == branchId,
        );

        if (existingBranch.isNotEmpty) {
          programId = number(existingBranch.first['program_id']);
        }
      }
    }

    int? year = subject == null
        ? selectedYear
        : (subject['academic_year'] == null
            ? null
            : number(subject['academic_year']));

    int? semester = subject == null
        ? selectedSemester
        : (subject['semester'] == null
            ? null
            : number(subject['semester']));

    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final availableBranches = branches.where((b) {
              return programId == null ||
                  number(b['program_id']) == programId;
            }).toList();

            final availableCourses = courses.where((c) {
              return branchId == null ||
                  number(c['branch_id']) == branchId;
            }).toList();

            final selectedCourseData = courses.where(
              (c) => number(c['id']) == courseId,
            );

            final duration = selectedCourseData.isEmpty
                ? 0
                : number(
                    selectedCourseData.first['duration_years'],
                  );

            final maxSemester = duration > 0 ? duration * 2 : 0;

            return AlertDialog(
              backgroundColor: cream,
              title: Text(
                isEdit ? 'Edit Subject' : 'Add New Subject',
                style: const TextStyle(
                  color: navy,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SizedBox(
                width: 460,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<int>(
                        initialValue: programId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Program',
                          border: OutlineInputBorder(),
                        ),
                        items: programs
                            .where((p) => p['is_active'] == true)
                            .map<DropdownMenuItem<int>>((p) {
                          return DropdownMenuItem(
                            value: number(p['id']),
                            child: Text(p['name'].toString()),
                          );
                        }).toList(),
                        onChanged: (v) {
                          setDialogState(() {
                            programId = v;
                            branchId = null;
                            courseId = null;
                            year = null;
                            semester = null;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: availableBranches.any(
                          (b) => number(b['id']) == branchId,
                        )
                            ? branchId
                            : null,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Branch',
                          border: OutlineInputBorder(),
                        ),
                        items: availableBranches
                            .where((b) => b['is_active'] == true)
                            .map<DropdownMenuItem<int>>((b) {
                          return DropdownMenuItem(
                            value: number(b['id']),
                            child: Text(b['name'].toString()),
                          );
                        }).toList(),
                        onChanged: (v) {
                          setDialogState(() {
                            branchId = v;
                            courseId = null;
                            year = null;
                            semester = null;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: availableCourses.any(
                          (c) => number(c['id']) == courseId,
                        )
                            ? courseId
                            : null,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Course',
                          border: OutlineInputBorder(),
                        ),
                        items: availableCourses
                            .where((c) => c['is_active'] == true)
                            .map<DropdownMenuItem<int>>((c) {
                          return DropdownMenuItem(
                            value: number(c['id']),
                            child: Text(c['name'].toString()),
                          );
                        }).toList(),
                        onChanged: (v) {
                          setDialogState(() {
                            courseId = v;
                            year = null;
                            semester = null;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Subject Name *',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: codeController,
                        decoration: const InputDecoration(
                          labelText: 'Subject Code',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue:
                            year != null && year! <= duration
                                ? year
                                : null,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Academic Year',
                          border: OutlineInputBorder(),
                        ),
                        items: List.generate(
                          duration,
                          (i) => i + 1,
                        ).map((v) {
                          return DropdownMenuItem(
                            value: v,
                            child: Text('Year $v'),
                          );
                        }).toList(),
                        onChanged: courseId == null || duration <= 0
                            ? null
                            : (v) {
                                setDialogState(() => year = v);
                              },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue:
                            semester != null &&
                                    semester! <= maxSemester
                                ? semester
                                : null,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Semester',
                          border: OutlineInputBorder(),
                        ),
                        items: List.generate(
                          maxSemester,
                          (i) => i + 1,
                        ).map((v) {
                          return DropdownMenuItem(
                            value: v,
                            child: Text('Semester $v'),
                          );
                        }).toList(),
                        onChanged: courseId == null || duration <= 0
                            ? null
                            : (v) {
                                setDialogState(() => semester = v);
                              },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: descriptionController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: saving
                      ? null
                      : () async {
                          if (nameController.text.trim().isEmpty ||
                              courseId == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Subject Name and Course are required',
                                ),
                              ),
                            );
                            return;
                          }

                          setDialogState(() => saving = true);

                          final data = <String, dynamic>{
                            'name': nameController.text.trim(),
                            'code': codeController.text.trim().isEmpty
                                ? null
                                : codeController.text.trim(),
                            'course_id': courseId,
                            'semester': semester,
                            'academic_year': year,
                            'description':
                                descriptionController.text.trim(),
                          };

                          await saveSubject(
                            subjectId: subject == null
                                ? null
                                : number(subject['id']),
                            data: data,
                          );
                        },
                  child: saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          isEdit ? 'Update' : 'Save Subject',
                        ),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    codeController.dispose();
    descriptionController.dispose();
  }

  Widget filterDropdown({
    required String label,
    required int? value,
    required List<DropdownMenuItem<int>> items,
    required ValueChanged<int?> onChanged,
  }) {
    return DropdownButtonFormField<int>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      items: items,
      onChanged: onChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = visibleSubjects;

    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text(
          'Subject Management',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: navy,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: loadInitialData,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        onPressed: () => showSubjectDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Add Subject'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          error!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: loadInitialData,
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Card(
                        color: const Color(0xFFFFFDF7),
                        elevation: 2,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              filterDropdown(
                                label: 'Program',
                                value: selectedProgram,
                                items: [
                                  const DropdownMenuItem<int>(
                                    value: null,
                                    child: Text('All Programs'),
                                  ),
                                  ...programs.map(
                                    (p) => DropdownMenuItem<int>(
                                      value: number(p['id']),
                                      child: Text(
                                        p['name'].toString(),
                                      ),
                                    ),
                                  ),
                                ],
                                onChanged: (v) {
                                  setState(() {
                                    selectedProgram = v;
                                    selectedBranch = null;
                                    selectedCourse = null;
                                    selectedYear = null;
                                    selectedSemester = null;
                                  });
                                  loadSubjects();
                                },
                              ),
                              const SizedBox(height: 10),
                              filterDropdown(
                                label: 'Branch',
                                value: selectedBranch,
                                items: [
                                  const DropdownMenuItem<int>(
                                    value: null,
                                    child: Text('All Branches'),
                                  ),
                                  ...filteredBranches.map(
                                    (b) => DropdownMenuItem<int>(
                                      value: number(b['id']),
                                      child: Text(
                                        b['name'].toString(),
                                      ),
                                    ),
                                  ),
                                ],
                                onChanged: (v) {
                                  setState(() {
                                    selectedBranch = v;
                                    selectedCourse = null;
                                    selectedYear = null;
                                    selectedSemester = null;
                                  });
                                  loadSubjects();
                                },
                              ),
                              const SizedBox(height: 10),
                              filterDropdown(
                                label: 'Course',
                                value: selectedCourse,
                                items: [
                                  const DropdownMenuItem<int>(
                                    value: null,
                                    child: Text('All Courses'),
                                  ),
                                  ...filteredCourses.map(
                                    (c) => DropdownMenuItem<int>(
                                      value: number(c['id']),
                                      child: Text(
                                        c['name'].toString(),
                                      ),
                                    ),
                                  ),
                                ],
                                onChanged: (v) {
                                  setState(() {
                                    selectedCourse = v;
                                    selectedYear = null;
                                    selectedSemester = null;
                                  });
                                  loadSubjects();
                                },
                              ),
                              const SizedBox(height: 10),
                              filterDropdown(
                                label: 'Academic Year',
                                value: selectedYear,
                                items: [
                                  const DropdownMenuItem<int>(
                                    value: null,
                                    child: Text('All Years'),
                                  ),
                                  ...List.generate(
                                    availableDurationYears,
                                    (i) => i + 1,
                                  ).map(
                                    (v) => DropdownMenuItem<int>(
                                      value: v,
                                      child: Text('Year $v'),
                                    ),
                                  ),
                                ],
                                onChanged: (v) {
                                  setState(() => selectedYear = v);
                                },
                              ),
                              const SizedBox(height: 10),
                              filterDropdown(
                                label: 'Semester',
                                value: selectedSemester,
                                items: [
                                  const DropdownMenuItem<int>(
                                    value: null,
                                    child: Text('All Semesters'),
                                  ),
                                  ...List.generate(
                                    availableDurationYears * 2,
                                    (i) => i + 1,
                                  ).map(
                                    (v) => DropdownMenuItem<int>(
                                      value: v,
                                      child: Text('Semester $v'),
                                    ),
                                  ),
                                ],
                                onChanged: (v) {
                                  setState(() => selectedSemester = v);
                                  loadSubjects();
                                },
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                decoration: InputDecoration(
                                  hintText: 'Search Subject / Code',
                                  prefixIcon: const Icon(Icons.search),
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onChanged: (v) {
                                  setState(() => search = v);
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.menu_book,
                            color: navy,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Subjects (${list.length})',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: navy,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: list.isEmpty
                          ? const Center(
                              child: Text('No Subjects Found'),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(
                                14,
                                0,
                                14,
                                90,
                              ),
                              itemCount: list.length,
                              itemBuilder: (context, index) {
                                final s = list[index];
                                final active = s['is_active'] == true;

                                final subjectCourse = courses.where(
                                  (c) =>
                                      number(c['id']) ==
                                      number(s['course_id']),
                                );

                                final courseBranchId =
                                    subjectCourse.isEmpty
                                        ? null
                                        : number(
                                            subjectCourse.first['branch_id'],
                                          );

                                final branch = branches.where(
                                  (b) =>
                                      number(b['id']) == courseBranchId,
                                );

                                final branchId = branch.isEmpty
                                    ? null
                                    : number(branch.first['id']);

                                final branchData = branch.isEmpty
                                    ? null
                                    : branch.first;

                                return Card(
                                  color: const Color(0xFFFFFDF7),
                                  elevation: 2,
                                  margin: const EdgeInsets.only(
                                    bottom: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            const CircleAvatar(
                                              backgroundColor: Color(
                                                0xFFFFF0CE,
                                              ),
                                              child: Icon(
                                                Icons.menu_book,
                                                color: navy,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    (s['name'] ?? '')
                                                        .toString(),
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 16,
                                                      color: navy,
                                                    ),
                                                  ),
                                                  Text(
                                                    'Code: ${s['code'] ?? '-'}',
                                                    style: const TextStyle(
                                                      color: Colors.black54,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            PopupMenuButton<String>(
                                              onSelected: (v) {
                                                if (v == 'edit') {
                                                  showSubjectDialog(
                                                    subject:
                                                        Map<String, dynamic>.from(
                                                      s,
                                                    ),
                                                  );
                                                } else if (v == 'status') {
                                                  changeStatus(
                                                    number(s['id']),
                                                    active,
                                                  );
                                                } else if (v == 'delete') {
                                                  deleteSubject(
                                                    number(s['id']),
                                                    (s['name'] ?? 'Subject')
                                                        .toString(),
                                                  );
                                                }
                                              },
                                              itemBuilder: (context) => [
                                                const PopupMenuItem(
                                                  value: 'edit',
                                                  child: Text('Edit'),
                                                ),
                                                PopupMenuItem(
                                                  value: 'status',
                                                  child: Text(
                                                    active
                                                        ? 'Deactivate'
                                                        : 'Activate',
                                                  ),
                                                ),
                                                const PopupMenuItem(
                                                  value: 'delete',
                                                  child: Text(
                                                    'Delete',
                                                    style: TextStyle(
                                                      color: Colors.red,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                        const Divider(),
                                        Text(
                                          'Program: ${programName(branchData?['program_id'])}',
                                        ),
                                        Text(
                                          'Branch: ${branchName(branchId)}',
                                        ),
                                        Text(
                                          'Course: ${courseName(s['course_id'])}',
                                        ),
                                        Text(
                                          'Academic Year: '
                                          '${s['academic_year'] ?? '-'}',
                                        ),
                                        Text(
                                          'Semester: ${s['semester'] ?? '-'}',
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: active
                                                    ? Colors.green.shade100
                                                    : Colors.red.shade100,
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                active
                                                    ? 'ACTIVE'
                                                    : 'INACTIVE',
                                                style: TextStyle(
                                                  color: active
                                                      ? Colors.green.shade800
                                                      : Colors.red.shade800,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
    );
  }
}
