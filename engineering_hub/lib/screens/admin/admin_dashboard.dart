
import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/api_service.dart';
import '../modules/module_screen.dart';

class AdminDashboard extends StatelessWidget {
  final UserModel user;

  const AdminDashboard({
    super.key,
    required this.user,
  });

  void _openAddLecturer(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AddLecturerDialog(user: user),
    );
  }

  void _openAssignSubjects(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AssignSubjectsDialog(user: user),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: const Color(0xFF123B70),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Welcome Admin, ${user.name}',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text('Administration Control Panel'),

            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _openAddLecturer(context),
                    icon: const Icon(Icons.person_add),
                    label: const Text('Add Lecturer'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF123B70),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(15),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _openAssignSubjects(context),
                    icon: const Icon(Icons.assignment_ind),
                    label: const Text('Assign Subjects'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(15),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            Expanded(
              child: ModuleScreen(
                role: 'admin',
                user: user,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// ADD LECTURER DIALOG
// ======================================================

class AddLecturerDialog extends StatefulWidget {
  final UserModel user;

  const AddLecturerDialog({
    super.key,
    required this.user,
  });

  @override
  State<AddLecturerDialog> createState() =>
      _AddLecturerDialogState();
}

class _AddLecturerDialogState extends State<AddLecturerDialog> {
  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final mobileController = TextEditingController();
  final passwordController = TextEditingController();

  bool isSaving = false;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    mobileController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> saveLecturer() async {
    if (!_formKey.currentState!.validate()) return;

    final token = widget.user.token;

    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Admin login token not found. Please login again.'),
        ),
      );
      return;
    }

    setState(() => isSaving = true);

    try {
      await ApiService.postData(
        '/admin/lecturers',
        {
          'full_name': nameController.text.trim(),
          'email': emailController.text.trim(),
          'mobile': mobileController.text.trim(),
          'password': passwordController.text,
        },
        token: token,
      );

      if (!mounted) return;

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lecturer registered successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Registration failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add New Lecturer'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Lecturer Full Name',
                    prefixIcon: Icon(Icons.person),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                      value == null || value.trim().isEmpty
                          ? 'Enter lecturer name'
                          : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null ||
                        !RegExp(r'^[^@]+@[^@]+\.[^@]+$')
                            .hasMatch(value.trim())) {
                      return 'Enter valid email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: mobileController,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  decoration: const InputDecoration(
                    labelText: 'Mobile Number',
                    prefixIcon: Icon(Icons.phone),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                      value == null ||
                      !RegExp(r'^[0-9]{10}$').hasMatch(value)
                          ? 'Enter valid 10 digit mobile number'
                          : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    prefixIcon: Icon(Icons.lock),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                      value == null || value.length < 8
                          ? 'Password must be at least 8 characters'
                          : null,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: isSaving ? null : saveLecturer,
          child: isSaving
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save Lecturer'),
        ),
      ],
    );
  }
}

// ======================================================
// ASSIGN SUBJECTS DIALOG
// ======================================================

class AssignSubjectsDialog extends StatefulWidget {
  final UserModel user;

  const AssignSubjectsDialog({
    super.key,
    required this.user,
  });

  @override
  State<AssignSubjectsDialog> createState() =>
      _AssignSubjectsDialogState();
}

class _AssignSubjectsDialogState
    extends State<AssignSubjectsDialog> {
  bool isLoading = true;
  bool isSaving = false;

  List<Map<String, dynamic>> lecturers = [];
  List<Map<String, dynamic>> subjects = [];

  int? selectedLecturerId;

  Set<int> selectedSubjectIds = {};

  String searchText = '';

  String? errorMessage;

  final searchController = TextEditingController();

  String get token => widget.user.token ?? '';

  @override
  void initState() {
    super.initState();
    loadInitialData();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // Handles both direct lists and common API wrapper formats.
  List<dynamic> _extractList(dynamic response, List<String> keys) {
    if (response is List) return response;

    if (response is Map) {
      for (final key in keys) {
        final value = response[key];
        if (value is List) return value;
      }
    }

    return [];
  }

  int? _readId(Map item, List<String> keys) {
    for (final key in keys) {
      final value = item[key];
      if (value != null) {
        return int.tryParse(value.toString());
      }
    }
    return null;
  }

  String _readText(Map item, List<String> keys,
      {String fallback = ''}) {
    for (final key in keys) {
      final value = item[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString();
      }
    }
    return fallback;
  }

  Future<void> loadInitialData() async {
    if (token.isEmpty) {
      setState(() {
        isLoading = false;
        errorMessage = 'Admin token not found. Please login again.';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final results = await Future.wait([
        ApiService.getData('/admin/lecturers', token: token),
        ApiService.getData('/admin/subjects', token: token),
      ]);

      final lecturerData = _extractList(
        results[0],
        ['lecturers', 'data', 'items'],
      );

      final subjectData = _extractList(
        results[1],
        ['subjects', 'data', 'items'],
      );

      final loadedLecturers = lecturerData
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      final loadedSubjects = subjectData
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;

      setState(() {
        lecturers = loadedLecturers;
        subjects = loadedSubjects;
        isLoading = false;
      });

      if (lecturers.isEmpty) {
        setState(() {
          errorMessage = 'No lecturers found. Please add a lecturer first.';
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = 'Unable to load data: $e';
      });
    }
  }

  Future<void> loadLecturerAssignments(int lecturerId) async {
    setState(() {
      selectedLecturerId = lecturerId;
      selectedSubjectIds.clear();
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await ApiService.getData(
        '/admin/lecturers/$lecturerId/subjects',
        token: token,
      );

      final assignedList = _extractList(
        response,
        ['subjects', 'assigned_subjects', 'data', 'items'],
      );

      final ids = <int>{};

      if (response is Map) {
        final rawIds = response['subject_ids'];
        if (rawIds is List) {
          for (final id in rawIds) {
            final parsed = int.tryParse(id.toString());
            if (parsed != null) ids.add(parsed);
          }
        }
      }

      for (final item in assignedList) {
        if (item is Map) {
          final id = _readId(
            item,
            ['subject_id', 'id'],
          );
          if (id != null) ids.add(id);
        } else {
          final id = int.tryParse(item.toString());
          if (id != null) ids.add(id);
        }
      }

      if (!mounted) return;

      setState(() {
        selectedSubjectIds = ids;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = 'Unable to load lecturer subjects: $e';
      });
    }
  }

  Future<void> saveAssignments() async {
    final lecturerId = selectedLecturerId;

    if (lecturerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a lecturer')),
      );
      return;
    }

    setState(() => isSaving = true);

    try {
      await ApiService.putData(
        '/admin/lecturers/$lecturerId/subjects',
        {
          'subject_ids': selectedSubjectIds.toList(),
        },
        token: token,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Subjects assigned successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Assignment failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  String _lecturerName(Map lecturer) {
    return _readText(
      lecturer,
      ['full_name', 'name', 'username'],
      fallback: 'Lecturer',
    );
  }

  String _lecturerEmail(Map lecturer) {
    return _readText(lecturer, ['email']);
  }

  int? _lecturerId(Map lecturer) {
    return _readId(
      lecturer,
      ['id', 'lecturer_id', 'user_id'],
    );
  }

  int? _subjectId(Map subject) {
    return _readId(subject, ['id', 'subject_id']);
  }

  String _subjectName(Map subject) {
    return _readText(
      subject,
      ['name', 'subject_name'],
      fallback: 'Unnamed Subject',
    );
  }

  String _subjectDetails(Map subject) {
    final branch = _readText(subject, ['branch_name', 'branch']);
    final course = _readText(subject, ['course_name', 'course']);
    final year = _readText(
      subject,
      ['academic_year', 'year'],
    );
    final semester = _readText(subject, ['semester']);
    final code = _readText(subject, ['code', 'subject_code']);

    final parts = <String>[];

    if (branch.isNotEmpty) parts.add(branch);
    if (course.isNotEmpty) parts.add(course);
    if (year.isNotEmpty) parts.add('Year $year');
    if (semester.isNotEmpty) parts.add('Sem $semester');
    if (code.isNotEmpty) parts.add(code);

    return parts.isEmpty ? 'Subject ID: ${_subjectId(subject) ?? '-'}' : parts.join(' • ');
  }

  List<Map<String, dynamic>> get filteredSubjects {
    final query = searchText.trim().toLowerCase();

    if (query.isEmpty) return subjects;

    return subjects.where((subject) {
      final searchable = [
        _subjectName(subject),
        _subjectDetails(subject),
      ].join(' ').toLowerCase();

      return searchable.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final selectedLecturer = lecturers.where(
      (lecturer) => _lecturerId(lecturer) == selectedLecturerId,
    );

    final lecturerName = selectedLecturer.isEmpty
        ? ''
        : _lecturerName(selectedLecturer.first);

    return AlertDialog(
      title: const Text('Assign Subjects to Lecturer'),
      content: SizedBox(
        width: 700,
        height: 600,
        child: isLoading && lecturers.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (errorMessage != null) ...[
                    Text(
                      errorMessage!,
                      style: const TextStyle(color: Colors.red),
                    ),
                    const SizedBox(height: 10),
                  ],

                  const Text(
                    '1. Select Lecturer',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),

                  DropdownButtonFormField<int>(
                    value: selectedLecturerId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                      labelText: 'Choose Lecturer',
                    ),
                    items: lecturers.map((lecturer) {
                      final id = _lecturerId(lecturer);

                      if (id == null) return null;

                      return DropdownMenuItem<int>(
                        value: id,
                        child: Text(
                          '${_lecturerName(lecturer)}'
                          '${_lecturerEmail(lecturer).isNotEmpty ? ' (${_lecturerEmail(lecturer)})' : ''}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).whereType<DropdownMenuItem<int>>().toList(),
                    onChanged: isSaving
                        ? null
                        : (id) {
                            if (id != null) {
                              loadLecturerAssignments(id);
                            }
                          },
                  ),

                  const SizedBox(height: 18),

                  if (selectedLecturerId != null) ...[
                    Text(
                      '2. Assign Subjects to $lecturerName',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),

                    TextField(
                      controller: searchController,
                      decoration: InputDecoration(
                        hintText: 'Search subject, branch, course, year...',
                        prefixIcon: const Icon(Icons.search),
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            searchController.clear();
                            setState(() => searchText = '');
                          },
                        ),
                      ),
                      onChanged: (value) {
                        setState(() => searchText = value);
                      },
                    ),

                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Text(
                          'Selected: ${selectedSubjectIds.length}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              selectedSubjectIds = subjects
                                  .map(_subjectId)
                                  .whereType<int>()
                                  .toSet();
                            });
                          },
                          child: const Text('Select All'),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() => selectedSubjectIds.clear());
                          },
                          child: const Text('Clear All'),
                        ),
                      ],
                    ),

                    const Divider(),

                    Expanded(
                      child: isLoading
                          ? const Center(
                              child: CircularProgressIndicator(),
                            )
                          : filteredSubjects.isEmpty
                              ? const Center(
                                  child: Text('No subjects found'),
                                )
                              : ListView.builder(
                                  itemCount: filteredSubjects.length,
                                  itemBuilder: (context, index) {
                                    final subject = filteredSubjects[index];
                                    final id = _subjectId(subject);

                                    if (id == null) {
                                      return const SizedBox.shrink();
                                    }

                                    final isSelected =
                                        selectedSubjectIds.contains(id);

                                    return Card(
                                      margin: const EdgeInsets.symmetric(
                                        vertical: 4,
                                      ),
                                      child: CheckboxListTile(
                                        value: isSelected,
                                        controlAffinity:
                                            ListTileControlAffinity.leading,
                                        title: Text(
                                          _subjectName(subject),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        subtitle: Text(
                                          _subjectDetails(subject),
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                        onChanged: isSaving
                                            ? null
                                            : (checked) {
                                                setState(() {
                                                  if (checked == true) {
                                                    selectedSubjectIds.add(id);
                                                  } else {
                                                    selectedSubjectIds.remove(id);
                                                  }
                                                });
                                              },
                                      ),
                                    );
                                  },
                                ),
                    ),
                  ] else ...[
                    const Expanded(
                      child: Center(
                        child: Text(
                          'Select a lecturer to view and assign subjects.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton.icon(
          onPressed: isSaving || selectedLecturerId == null
              ? null
              : saveAssignments,
          icon: isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save),
          label: Text(isSaving ? 'Saving...' : 'Save Assignments'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF123B70),
            foregroundColor: Colors.white,
          ),
        ),
      ],
    );
  }
}
