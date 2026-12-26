
import 'package:flutter/material.dart';

import '../../models/module_model.dart';
import '../../models/user_model.dart';
import '../../services/api_service.dart';
import '../../widgets/module_card.dart';

import 'branches_screen.dart';
import 'theory_notes_screen.dart';
import 'practical_manuals_screen.dart';
import 'online_coding_lab_screen.dart';
import 'video_lectures_screen.dart';

const Color _primaryColor = Color(0xFF123B70);

class ModuleScreen extends StatelessWidget {
  final String role;
  final UserModel user;

  const ModuleScreen({
    super.key,
    required this.role,
    required this.user,
  });

  static const List<ModuleModel> modules = [
    ModuleModel(
      title: 'Student Registration & Login',
      description: 'Student account management',
      icon: Icons.person_add,
      category: 'student',
    ),
    ModuleModel(
      title: 'Engineering Branches',
      description: 'All engineering branches',
      icon: Icons.account_tree,
      category: 'academic',
    ),
    ModuleModel(
      title: 'Diploma & BE Courses',
      description: 'Course information',
      icon: Icons.school,
      category: 'academic',
    ),
    ModuleModel(
      title: 'Subjects',
      description: 'Assigned subjects, syllabus and practical list',
      icon: Icons.menu_book,
      category: 'academic',
    ),
    ModuleModel(
      title: 'Theory Notes',
      description: 'Subject-wise notes',
      icon: Icons.description,
      category: 'learning',
    ),
    ModuleModel(
      title: 'Practical Manuals',
      description: 'Practical experiments',
      icon: Icons.science,
      category: 'learning',
    ),
    ModuleModel(
      title: 'Online Coding Lab',
      description: 'Practice programming',
      icon: Icons.code,
      category: 'learning',
    ),
    ModuleModel(
      title: 'MCQ & University Exam',
      description: 'Online examination',
      icon: Icons.quiz,
      category: 'exam',
    ),
    ModuleModel(
      title: 'Previous Year Papers',
      description: 'University question papers',
      icon: Icons.article,
      category: 'exam',
    ),
    ModuleModel(
      title: 'Video Lectures',
      description: 'Watch educational videos',
      icon: Icons.play_circle,
      category: 'learning',
    ),
    ModuleModel(
      title: 'AI Engineering Tutor',
      description: 'AI-powered learning assistant',
      icon: Icons.smart_toy,
      category: 'ai',
    ),
    ModuleModel(
      title: 'Mini & Major Projects',
      description: 'Engineering projects',
      icon: Icons.computer,
      category: 'project',
    ),
    ModuleModel(
      title: 'Viva Questions',
      description: 'Practice viva questions',
      icon: Icons.record_voice_over,
      category: 'exam',
    ),
    ModuleModel(
      title: 'Internship & Placement',
      description: 'Career opportunities',
      icon: Icons.work,
      category: 'career',
    ),
    ModuleModel(
      title: 'Paid Subscription',
      description: 'Subscription management',
      icon: Icons.payment,
      category: 'account',
    ),
    ModuleModel(
      title: 'Admin Dashboard',
      description: 'Platform administration',
      icon: Icons.admin_panel_settings,
      category: 'admin',
    ),
  ];

  bool get isLecturer => role.toLowerCase() == 'lecturer';
  bool get isStudent => role.toLowerCase() == 'student';

  List<ModuleModel> get visibleModules {
    if (isLecturer) {
      const hiddenLecturerModules = {
        'Student Registration & Login',
        'Engineering Branches',
        'Diploma & BE Courses',
        'Paid Subscription',
        'Admin Dashboard',
      };

      return modules
          .where((module) =>
              !hiddenLecturerModules.contains(module.title))
          .toList();
    }

    if (isStudent) {
      return modules
          .where((module) =>
              module.category != 'admin' &&
              module.category != 'account' &&
              module.category != 'student')
          .toList();
    }

    return modules;
  }

  void openAssignedSubjects(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: const Text('My Assigned Subjects'),
            backgroundColor: _primaryColor,
            foregroundColor: Colors.white,
          ),
          body: LecturerAssignedSubjectsScreen(user: user),
        ),
      ),
    );
  }

  void openModule(BuildContext context, ModuleModel module) {
    if (module.title == 'Subjects' && isLecturer) {
      openAssignedSubjects(context);
      return;
    }

    if (module.title == 'Engineering Branches') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BranchesScreen(user: user),
        ),
      );
      return;
    }

    if (module.title == 'Theory Notes') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TheoryNotesScreen(user: user),
        ),
      );
      return;
    }

    if (module.title == 'Practical Manuals') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PracticalManualsScreen(user: user),
        ),
      );
      return;
    }

    if (module.title == 'Online Coding Lab') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OnlineCodingLabScreen(user: user),
        ),
      );
      return;
    }
    if (module.title == 'Video Lectures') {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => VideoLecturesScreen(
        user: user,
        role: role,
      ),
    ),
  );
  return;
}

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: Text(module.title),
            backgroundColor: _primaryColor,
            foregroundColor: Colors.white,
          ),
          body: Center(
            child: Text(
              '${module.title}\nComing Soon',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayedModules = visibleModules;

   return GridView.builder(
  shrinkWrap: true,
  physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      itemCount: displayedModules.length,
      gridDelegate:
          const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.05,
      ),
      itemBuilder: (context, index) {
        final module = displayedModules[index];

        return ModuleCard(
          module: module,
          onTap: () => openModule(context, module),
        );
      },
    );
  }
}

// =====================================================
// LECTURER ASSIGNED SUBJECTS SCREEN
// =====================================================


class LecturerAssignedSubjectsScreen extends StatefulWidget {
  final UserModel user;

  const LecturerAssignedSubjectsScreen({
    super.key,
    required this.user,
  });

  @override
  State<LecturerAssignedSubjectsScreen> createState() =>
      _LecturerAssignedSubjectsScreenState();
}

class _LecturerAssignedSubjectsScreenState
    extends State<LecturerAssignedSubjectsScreen> {
  List<Map<String, dynamic>> subjects = [];
  bool isLoading = true;
  String? errorMessage;

  String get token => widget.user.token ?? '';

  @override
  void initState() {
    super.initState();
    loadAssignedSubjects();
  }

  Future<void> loadAssignedSubjects() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await ApiService.getData(
        '/lecturer/subjects',
        token: token,
      );

      final loadedSubjects = response is List
          ? response
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .where((item) => item['subject_id'] != null)
              .toList()
          : <Map<String, dynamic>>[];

      if (!mounted) return;

      setState(() {
        subjects = loadedSubjects;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  void openSubject(Map<String, dynamic> subject) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LecturerSubjectDetailsScreen(
          user: widget.user,
          subject: subject,
        ),
      ),
    );
  }

  Widget _subjectInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Text(': '),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 18, 16, 8),
          child: Text(
            'My Assigned Subjects',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: _primaryColor,
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'Select an assigned subject to manage its syllabus and practical list.',
            style: TextStyle(color: Colors.grey),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: isLoading
              ? const Center(
                  child: CircularProgressIndicator(),
                )
              : errorMessage != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Unable to load assigned subjects\n$errorMessage',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: loadAssignedSubjects,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : subjects.isEmpty
                      ? RefreshIndicator(
                          onRefresh: loadAssignedSubjects,
                          child: ListView(
                            children: const [
                              SizedBox(height: 120),
                              Center(
                                child: Icon(
                                  Icons.menu_book,
                                  size: 55,
                                  color: Colors.grey,
                                ),
                              ),
                              SizedBox(height: 12),
                              Center(
                                child: Text(
                                  'No subjects assigned yet.',
                                  style: TextStyle(fontSize: 17),
                                ),
                              ),
                              Center(
                                child: Text(
                                  'Please contact Admin.',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: loadAssignedSubjects,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: subjects.length,
                            itemBuilder: (context, index) {
                              final subject = subjects[index];

                              final subjectName =
                                  subject['subject_name']
                                          ?.toString() ??
                                      'Unnamed Subject';

                              final subjectCode =
                                  subject['subject_code']
                                          ?.toString() ??
                                      '';

                              final programName =
                                  subject['program_name']
                                          ?.toString() ??
                                      'Not available';

                              final branchName =
                                  subject['branch_name']
                                          ?.toString() ??
                                      'Not available';

                              final courseName =
                                  subject['course_name']
                                          ?.toString() ??
                                      'Not available';

                              final academicYear =
                                  subject['academic_year']
                                          ?.toString() ??
                                      '';

                              final semester =
                                  subject['semester']
                                          ?.toString() ??
                                      '';

                              return Card(
                                elevation: 3,
                                margin: const EdgeInsets.only(
                                  bottom: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(14),
                                ),
                                child: InkWell(
                                  borderRadius:
                                      BorderRadius.circular(14),
                                  onTap: () => openSubject(subject),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            const CircleAvatar(
                                              backgroundColor:
                                                  _primaryColor,
                                              child: Icon(
                                                Icons.menu_book,
                                                color: Colors.white,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Text(
                                                subjectName,
                                                style: const TextStyle(
                                                  fontSize: 17,
                                                  fontWeight:
                                                      FontWeight.bold,
                                                  color: _primaryColor,
                                                ),
                                              ),
                                            ),
                                            const Icon(
                                              Icons.arrow_forward_ios,
                                              size: 17,
                                            ),
                                          ],
                                        ),
                                        const Divider(height: 24),
                                        _subjectInfoRow(
                                          'Program',
                                          programName,
                                        ),
                                        _subjectInfoRow(
                                          'Branch',
                                          branchName,
                                        ),
                                        _subjectInfoRow(
                                          'Course',
                                          courseName,
                                        ),
                                        if (subjectCode.isNotEmpty)
                                          _subjectInfoRow(
                                            'Subject Code',
                                            subjectCode,
                                          ),
                                        if (academicYear.isNotEmpty)
                                          _subjectInfoRow(
                                            'Academic Year',
                                            academicYear,
                                          ),
                                        if (semester.isNotEmpty)
                                          _subjectInfoRow(
                                            'Semester',
                                            semester,
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }
}


// =====================================================
// LECTURER SUBJECT DETAILS SCREEN
// =====================================================

class LecturerSubjectDetailsScreen extends StatelessWidget {
  final UserModel user;
  final Map<String, dynamic> subject;

  const LecturerSubjectDetailsScreen({
    super.key,
    required this.user,
    required this.subject,
  });

  @override
  Widget build(BuildContext context) {
    final subjectId = int.tryParse(
      subject['subject_id']?.toString() ?? '',
    );

    final subjectName =
        subject['subject_name']?.toString() ??
            'Subject Details';

    final subjectCode =
        subject['subject_code']?.toString() ?? '';

    final semester =
        subject['semester']?.toString() ?? '-';

    final academicYear =
        subject['academic_year']?.toString() ?? '-';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          subjectName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subjectName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: _primaryColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Subject Code: ${subjectCode.isEmpty ? '-' : subjectCode}',
                  ),
                  Text('Semester: $semester'),
                  Text('Academic Year: $academicYear'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Subject Content',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          _SubjectActionCard(
            icon: Icons.menu_book,
            title: 'Syllabus',
            description: 'Add, edit and delete subject syllabus units',
            onTap: () {
              if (subjectId == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Invalid subject ID'),
                  ),
                );
                return;
              }

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => LecturerSyllabusScreen(
                    user: user,
                    subject: subject,
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 12),

          _SubjectActionCard(
            icon: Icons.science,
            title: 'Practical List',
            description: 'Add, edit and delete practical experiments',
            onTap: () {
              if (subjectId == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Invalid subject ID'),
                  ),
                );
                return;
              }

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PracticalManualsScreen(
                    user: user,
                    subjectId: subjectId,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// =====================================================
// LECTURER SYLLABUS CRUD SCREEN
// =====================================================

class LecturerSyllabusScreen extends StatefulWidget {
  final UserModel user;
  final Map<String, dynamic> subject;

  const LecturerSyllabusScreen({
    super.key,
    required this.user,
    required this.subject,
  });

  @override
  State<LecturerSyllabusScreen> createState() =>
      _LecturerSyllabusScreenState();
}

class _LecturerSyllabusScreenState
    extends State<LecturerSyllabusScreen> {
  List<Map<String, dynamic>> syllabusUnits = [];
  bool isLoading = true;
  bool isSaving = false;
  String? errorMessage;

  String get token => widget.user.token ?? '';

  int get subjectId =>
      int.tryParse(
        widget.subject['subject_id']?.toString() ?? '',
      ) ??
      0;

  String get subjectName =>
      widget.subject['subject_name']?.toString() ??
      'Subject Syllabus';

  @override
  void initState() {
    super.initState();
    loadSyllabus();
  }

  Future<void> loadSyllabus() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await ApiService.getData(
        '/subjects/$subjectId/syllabus',
        token: token,
      );

      List<dynamic> items = [];

      if (response is List) {
        items = response;
      } else if (response is Map) {
        final data = response['syllabus'] ??
            response['units'] ??
            response['items'] ??
            response['data'];

        if (data is List) {
          items = data;
        } else if (data is Map) {
          items = [data];
        }
      }

      final loadedUnits = items
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      loadedUnits.sort((a, b) {
        final aNumber =
            int.tryParse(a['unit_number']?.toString() ?? '') ?? 0;
        final bNumber =
            int.tryParse(b['unit_number']?.toString() ?? '') ?? 0;
        return aNumber.compareTo(bNumber);
      });

      if (!mounted) return;

      setState(() {
        syllabusUnits = loadedUnits;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  Future<void> showUnitForm({
    Map<String, dynamic>? unit,
  }) async {
    final isEdit = unit != null;

    final unitController = TextEditingController(
      text: unit?['unit_number']?.toString() ?? '',
    );

    final titleController = TextEditingController(
      text: unit?['title']?.toString() ?? '',
    );

    final contentController = TextEditingController(
      text: unit?['content']?.toString() ?? '',
    );

    final outcomesController = TextEditingController(
      text: unit?['learning_outcomes']?.toString() ?? '',
    );

    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            isEdit ? 'Edit Syllabus Unit' : 'Add Syllabus Unit',
          ),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: unitController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Unit Number',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final number = int.tryParse(
                          value?.trim() ?? '',
                        );
                        if (number == null || number < 1) {
                          return 'Enter a valid unit number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Unit Title',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null ||
                            value.trim().isEmpty) {
                          return 'Enter unit title';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: contentController,
                      minLines: 4,
                      maxLines: 8,
                      decoration: const InputDecoration(
                        labelText: 'Syllabus Content',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: outcomesController,
                      minLines: 2,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Learning Outcomes',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: Text(isEdit ? 'Update' : 'Save'),
            ),
          ],
        );
      },
    );

    if (result == true && mounted) {
      await saveUnit(
        unit: unit,
        unitNumber: int.parse(unitController.text.trim()),
        title: titleController.text.trim(),
        content: contentController.text.trim(),
        learningOutcomes: outcomesController.text.trim(),
      );
    }

    unitController.dispose();
    titleController.dispose();
    contentController.dispose();
    outcomesController.dispose();
  }

  Future<void> saveUnit({
    Map<String, dynamic>? unit,
    required int unitNumber,
    required String title,
    required String content,
    required String learningOutcomes,
  }) async {
    if (isSaving) return;

    setState(() => isSaving = true);

    final payload = <String, dynamic>{
      'unit_number': unitNumber,
      'title': title,
      'content': content,
      'learning_outcomes': learningOutcomes,
    };

    try {
      if (unit == null) {
        await ApiService.postData(
          '/subjects/$subjectId/syllabus',
          payload,
          token: token,
        );
      } else {
        final syllabusId = unit['id'];

        if (syllabusId == null) {
          throw Exception('Syllabus unit ID is missing');
        }

        await ApiService.putData(
          '/subjects/syllabus/$syllabusId',
          payload,
          token: token,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            unit == null
                ? 'Syllabus unit added successfully'
                : 'Syllabus unit updated successfully',
          ),
        ),
      );

      await loadSyllabus();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to save syllabus: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  Future<void> deleteUnit(Map<String, dynamic> unit) async {
    final syllabusId = unit['id'];

    if (syllabusId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Syllabus unit ID is missing'),
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Syllabus Unit'),
        content: Text(
          'Delete "${unit['title'] ?? 'this unit'}"?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      await ApiService.deleteData(
        '/subjects/syllabus/$syllabusId',
        token: token,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Syllabus unit deleted successfully'),
        ),
      );

      await loadSyllabus();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to delete syllabus unit: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Subject Syllabus'),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadSyllabus,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
        onPressed: isSaving ? null : () => showUnitForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Unit'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              subjectName,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: _primaryColor,
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Unable to load syllabus\n$errorMessage',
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
                    : syllabusUnits.isEmpty
                        ? RefreshIndicator(
                            onRefresh: loadSyllabus,
                            child: ListView(
                              children: const [
                                SizedBox(height: 110),
                                Icon(
                                  Icons.menu_book,
                                  size: 60,
                                  color: Colors.grey,
                                ),
                                SizedBox(height: 12),
                                Center(
                                  child: Text(
                                    'No syllabus units added yet.',
                                    style: TextStyle(fontSize: 16),
                                  ),
                                ),
                                Center(
                                  child: Text(
                                    'Use Add Unit to create the syllabus.',
                                    style: TextStyle(
                                      color: Colors.grey,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: loadSyllabus,
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(
                                12,
                                12,
                                12,
                                90,
                              ),
                              itemCount: syllabusUnits.length,
                              itemBuilder: (context, index) {
                                final unit = syllabusUnits[index];

                                final unitNumber =
                                    unit['unit_number']
                                        ?.toString() ??
                                    '';

                                final title =
                                    unit['title']?.toString() ??
                                    'Untitled Unit';

                                final content =
                                    unit['content']?.toString() ??
                                    '';

                                final outcomes =
                                    unit['learning_outcomes']
                                        ?.toString() ??
                                    '';

                                return Card(
                                  elevation: 2,
                                  margin: const EdgeInsets.only(
                                    bottom: 12,
                                  ),
                                  child: ExpansionTile(
                                    leading: CircleAvatar(
                                      backgroundColor: _primaryColor,
                                      child: Text(
                                        unitNumber,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight:
                                              FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    title: Text(
                                      'Unit $unitNumber: $title',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    childrenPadding:
                                        const EdgeInsets.all(16),
                                    children: [
                                      if (content.isNotEmpty) ...[
                                        const Align(
                                          alignment:
                                              Alignment.centerLeft,
                                          child: Text(
                                            'Syllabus Content',
                                            style: TextStyle(
                                              fontWeight:
                                                  FontWeight.bold,
                                              color: _primaryColor,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Align(
                                          alignment:
                                              Alignment.centerLeft,
                                          child: SelectableText(
                                            content,
                                            style: const TextStyle(
                                              height: 1.5,
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (outcomes.isNotEmpty) ...[
                                        const SizedBox(height: 14),
                                        const Align(
                                          alignment:
                                              Alignment.centerLeft,
                                          child: Text(
                                            'Learning Outcomes',
                                            style: TextStyle(
                                              fontWeight:
                                                  FontWeight.bold,
                                              color: _primaryColor,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Align(
                                          alignment:
                                              Alignment.centerLeft,
                                          child: SelectableText(
                                            outcomes,
                                            style: const TextStyle(
                                              height: 1.5,
                                            ),
                                          ),
                                        ),
                                      ],
                                      const Divider(height: 24),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          TextButton.icon(
                                            onPressed: isSaving
                                                ? null
                                                : () =>
                                                    showUnitForm(
                                                      unit: unit,
                                                    ),
                                            icon: const Icon(
                                              Icons.edit,
                                            ),
                                            label: const Text('Edit'),
                                          ),
                                          TextButton.icon(
                                            onPressed: isSaving
                                                ? null
                                                : () =>
                                                    deleteUnit(unit),
                                            icon: const Icon(
                                              Icons.delete,
                                              color: Colors.red,
                                            ),
                                            label: const Text(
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
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// COMMON SUBJECT ACTION CARD
// =====================================================

class _SubjectActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  const _SubjectActionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Icon(
          icon,
          size: 32,
          color: _primaryColor,
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(description),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 18,
        ),
        onTap: onTap,
      ),
    );
  }
}
