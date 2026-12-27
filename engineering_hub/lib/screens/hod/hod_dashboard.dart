import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/api_service.dart';
import '../../widgets/notification_bell.dart';

class HodDashboard extends StatefulWidget {
  final UserModel user;
  final VoidCallback onLogout;

  const HodDashboard({
    super.key,
    required this.user,
    required this.onLogout,
  });

  @override
  State<HodDashboard> createState() => _HodDashboardState();
}

class _HodDashboardState extends State<HodDashboard>
    with SingleTickerProviderStateMixin {
  static const Color background = Color(0xFFFFF3E8);
  static const Color lightOrange = Color(0xFFFFE0C2);
  static const Color primary = Color(0xFFE98236);
  static const Color darkOrange = Color(0xFFB85C18);
  static const Color textColor = Color(0xFF493629);
  static const Color white = Colors.white;

  late TabController _tabController;

  bool _loading = true;
  bool _saving = false;

  Map<String, dynamic> _profile = {};
  List<Map<String, dynamic>> _subjects = [];
  List<Map<String, dynamic>> _lecturers = [];
  List<Map<String, dynamic>> _courses = [];
  int? _selectedSubjectSemester;
  String get _token => widget.user.token ?? '';

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 3, vsync: this);
    _loadDashboard();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // --------------------------------------------------
  // RESPONSE HELPERS
  // --------------------------------------------------

  Map<String, dynamic> _toMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return {};
  }

  List<Map<String, dynamic>> _toList(dynamic value) {
    if (value is! List) return [];

    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  int _intValue(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _stringValue(dynamic value) {
    return value?.toString() ?? '';
  }

  bool _boolValue(dynamic value) {
    if (value is bool) return value;
    return value?.toString().toLowerCase() == 'true';
  }

  String _errorMessage(Object error) {
    final message = error.toString();

    if (message.contains('Exception:')) {
      return message.replaceFirst('Exception:', '').trim();
    }

    return message;
  }

  void _showMessage(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red.shade700 : darkOrange,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // --------------------------------------------------
  // LOAD DASHBOARD
  // --------------------------------------------------

  Future<void> _loadDashboard({bool showLoader = true}) async {
    if (showLoader && mounted) {
      setState(() => _loading = true);
    }

    try {
      final results = await Future.wait([
        ApiService.getData('/hod/profile', token: _token),
        ApiService.getData('/hod/courses', token: _token),
        ApiService.getData('/hod/subjects', token: _token),
        ApiService.getData('/hod/lecturers', token: _token),
      ]);

      if (!mounted) return;

      setState(() {
        _profile = _toMap(results[0]);
        _courses = _toList(results[1]);
        _subjects = _toList(results[2]);
        _lecturers = _toList(results[3]);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => _loading = false);
      _showMessage(
        'Dashboard load failed: ${_errorMessage(error)}',
        error: true,
      );
    }
  }

  Future<void> _refresh() async {
    await _loadDashboard(showLoader: false);
  }

  // --------------------------------------------------
  // COMMON UI
  // --------------------------------------------------

  Widget _sectionTitle(
    String title, {
    String? subtitle,
    Widget? action,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.brown.shade400,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (action != null) action,
        ],
      ),
    );
  }

  Widget _statCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: lightOrange),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withValues(alpha: 0.07),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              color: Colors.brown.shade500,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _panel({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: lightOrange),
      ),
      child: child,
    );
  }

  Widget _emptyState(String message, IconData icon) {
    return _panel(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Column(
          children: [
            Icon(icon, size: 42, color: Colors.orange.shade300),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.brown),
            ),
          ],
        ),
      ),
    );
  }

  Widget _primaryButton({
    required String label,
    required VoidCallback onPressed,
    IconData icon = Icons.add,
  }) {
    return ElevatedButton.icon(
      onPressed: _saving ? null : onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 12,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
        ),
      ),
    );
  }

  Widget _statusChip(bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: active
            ? Colors.green.withValues(alpha: 0.10)
            : Colors.grey.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        active ? 'ACTIVE' : 'ARCHIVED',
        style: TextStyle(
          color: active ? Colors.green.shade700 : Colors.grey.shade700,
          fontWeight: FontWeight.bold,
          fontSize: 10,
        ),
      ),
    );
  }

  // --------------------------------------------------
  // OVERVIEW
  // --------------------------------------------------

  Widget _buildOverview() {
    final activeSubjects =
        _subjects.where((s) => _boolValue(s['is_active'])).length;

    final activeLecturers =
        _lecturers.where((l) => _boolValue(l['is_active'])).length;

    final branchName = _stringValue(_profile['branch_name']);
    final hodName = _stringValue(_profile['name']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _panel(
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: lightOrange,
                child: const Icon(
                  Icons.account_balance,
                  color: darkOrange,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'HOD Dashboard',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 19,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      branchName.isEmpty ? 'Assigned Branch' : branchName,
                      style: const TextStyle(
                        color: darkOrange,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (hodName.isNotEmpty)
                      Text(
                        'Welcome, $hodName',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.brown.shade500,
                        ),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.verified_user, color: Colors.green),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _sectionTitle('Branch Overview'),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.55,
          children: [
            _statCard(
              'Total Subjects',
              '${_subjects.length}',
              Icons.menu_book,
              primary,
            ),
            _statCard(
              'Active Subjects',
              '$activeSubjects',
              Icons.library_books,
              Colors.green,
            ),
            _statCard(
              'Lecturers',
              '${_lecturers.length}',
              Icons.people,
              Colors.deepOrange,
            ),
            _statCard(
              'Active Lecturers',
              '$activeLecturers',
              Icons.person,
              Colors.teal,
            ),
          ],
        ),
        const SizedBox(height: 20),
        _sectionTitle('Branch Information'),
        _panel(
          child: Column(
            children: [
              _infoRow('HOD Name', hodName),
              _infoRow('Branch', branchName),
              _infoRow(
                'Branch Code',
                _stringValue(_profile['branch_code']),
              ),
              _infoRow(
                'Email',
                _stringValue(_profile['email']),
              ),
              _infoRow(
                'Mobile',
                _stringValue(_profile['mobile']),
              ),
              _infoRow(
                'Active Courses',
                '${_courses.length}',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _infoRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              title,
              style: TextStyle(
                color: Colors.brown.shade500,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            flex: 6,
            child: Text(
              value.isEmpty ? '-' : value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: textColor,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // SUBJECT MANAGEMENT
  // --------------------------------------------------

  Widget _buildSubjects() {
    final semesters = _subjects
        .map((subject) => _intValue(subject['semester']))
        .where((semester) => semester > 0)
        .toSet()
        .toList()
      ..sort();

    final filteredSubjects = _selectedSubjectSemester == null
        ? _subjects
        : _subjects
            .where(
              (subject) =>
                  _intValue(subject['semester']) == _selectedSubjectSemester,
            )
            .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Subject Management',
          subtitle: 'Manage subjects within your assigned branch',
          action: _primaryButton(
            label: 'Add Subject',
            onPressed: () => _showSubjectDialog(),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Text(
              'Filter by Semester:',
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButton<int?>(
                isExpanded: true,
                value: _selectedSubjectSemester,
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('All Semesters'),
                  ),
                  ...semesters.map(
                    (semester) => DropdownMenuItem<int?>(
                      value: semester,
                      child: Text('Semester $semester'),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedSubjectSemester = value;
                  });
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (filteredSubjects.isEmpty)
          _emptyState(
            'No subjects found for this semester.',
            Icons.menu_book,
          )
        else
          ...filteredSubjects.map(_subjectCard),
      ],
    );
  }

  Widget _subjectCard(Map<String, dynamic> subject) {
    final active = _boolValue(subject['is_active']);
    final id = _intValue(subject['subject_id']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: lightOrange),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _stringValue(subject['subject_name']),
                  style: const TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              _statusChip(active),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Code: ${_stringValue(subject['subject_code']).isEmpty ? '-' : subject['subject_code']}',
            style: TextStyle(color: Colors.brown.shade500, fontSize: 12),
          ),
          const SizedBox(height: 5),
          Text(
            'Course: ${_stringValue(subject['course_name'])}',
            style: TextStyle(color: Colors.brown.shade500, fontSize: 12),
          ),
          const SizedBox(height: 5),
          Text(
            'Year: ${_stringValue(subject['academic_year'])}  |  Semester: ${_stringValue(subject['semester'])}',
            style: TextStyle(color: Colors.brown.shade500, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: () => _showSubjectDialog(subject: subject),
                icon: const Icon(Icons.edit, size: 17),
                label: const Text('Edit'),
                style: TextButton.styleFrom(foregroundColor: darkOrange),
              ),
              if (active)
                TextButton.icon(
                  onPressed: () => _archiveSubject(subject),
                  icon: const Icon(Icons.archive_outlined, size: 17),
                  label: const Text('Archive'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red.shade700,
                  ),
                ),
            ],
          ),
          if (id == 0) const SizedBox.shrink(),
        ],
      ),
    );
  }

  Future<void> _showSubjectDialog({
    Map<String, dynamic>? subject,
  }) async {
    final isEdit = subject != null;

    if (_courses.isEmpty) {
      _showMessage('No active courses available in your branch.', error: true);
      return;
    }

    final nameController = TextEditingController(
      text: _stringValue(subject?['subject_name']),
    );
    final codeController = TextEditingController(
      text: _stringValue(subject?['subject_code']),
    );
    final semesterController = TextEditingController(
      text: _stringValue(subject?['semester']),
    );
    final yearController = TextEditingController(
      text: _stringValue(subject?['academic_year']),
    );
    final descriptionController = TextEditingController(
      text: _stringValue(subject?['description']),
    );

    int? selectedCourseId = isEdit ? _intValue(subject['course_id']) : null;

    if (selectedCourseId != null &&
        !_courses.any((c) => _intValue(c['course_id']) == selectedCourseId)) {
      selectedCourseId = null;
    }

    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: white,
              title: Text(isEdit ? 'Edit Subject' : 'Add Subject'),
              content: SizedBox(
                width: 460,
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          controller: nameController,
                          decoration: const InputDecoration(
                            labelText: 'Subject Name *',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Enter subject name'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: codeController,
                          decoration: const InputDecoration(
                            labelText: 'Subject Code',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          initialValue: selectedCourseId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Course *',
                            border: OutlineInputBorder(),
                          ),
                          items: _courses.map((course) {
                            final id = _intValue(course['course_id']);
                            return DropdownMenuItem<int>(
                              value: id,
                              child: Text(
                                _stringValue(course['course_name']),
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setDialogState(() {
                              selectedCourseId = value;
                            });
                          },
                          validator: (value) =>
                              value == null ? 'Select course' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: yearController,
                          decoration: const InputDecoration(
                            labelText: 'Academic Year',
                            hintText: 'Example: 2026-27',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: semesterController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Semester',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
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
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: white,
                  ),
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;

                    final data = <String, dynamic>{
                      'name': nameController.text.trim(),
                      'code': codeController.text.trim().isEmpty
                          ? null
                          : codeController.text.trim(),
                      'course_id': selectedCourseId,
                      'semester': semesterController.text.trim().isEmpty
                          ? null
                          : int.tryParse(semesterController.text.trim()) ??
                              semesterController.text.trim(),
                      'academic_year': yearController.text.trim().isEmpty
                          ? null
                          : yearController.text.trim(),
                      'description': descriptionController.text.trim().isEmpty
                          ? null
                          : descriptionController.text.trim(),
                    };

                    Navigator.pop(dialogContext);

                    await _saveSubject(
                      data,
                      subjectId:
                          isEdit ? _intValue(subject['subject_id']) : null,
                    );
                  },
                  child: Text(isEdit ? 'Update' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    codeController.dispose();
    semesterController.dispose();
    yearController.dispose();
    descriptionController.dispose();
  }

  Future<void> _saveSubject(
    Map<String, dynamic> data, {
    int? subjectId,
  }) async {
    setState(() => _saving = true);

    try {
      if (subjectId == null) {
        await ApiService.postData(
          '/hod/subjects',
          data,
          token: _token,
        );
        _showMessage('Subject added successfully.');
      } else {
        await ApiService.putData(
          '/hod/subjects/$subjectId',
          data,
          token: _token,
        );
        _showMessage('Subject updated successfully.');
      }

      await _loadDashboard(showLoader: false);
    } catch (error) {
      _showMessage(
        'Subject save failed: ${_errorMessage(error)}',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _archiveSubject(Map<String, dynamic> subject) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archive Subject?'),
        content: Text(
          'Do you want to archive "${subject['subject_name']}"?\n\n'
          'The subject will be deactivated. Existing academic records will not be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _saving = true);

    try {
      await ApiService.deleteData(
        '/hod/subjects/${_intValue(subject['subject_id'])}',
        token: _token,
      );

      _showMessage('Subject archived successfully.');
      await _loadDashboard(showLoader: false);
    } catch (error) {
      _showMessage(
        'Archive failed: ${_errorMessage(error)}',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // --------------------------------------------------
  // LECTURER MANAGEMENT
  // --------------------------------------------------

  Widget _buildLecturers() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Lecturer Management',
          subtitle: 'Manage lecturers assigned to your branch',
          action: _primaryButton(
            label: 'Add Lecturer',
            onPressed: () => _showLecturerDialog(),
          ),
        ),
        if (_lecturers.isEmpty)
          _emptyState(
            'No lecturers assigned to this branch.',
            Icons.people_outline,
          )
        else
          ..._lecturers.map(_lecturerCard),
      ],
    );
  }

  Widget _lecturerCard(Map<String, dynamic> lecturer) {
    final id = _intValue(lecturer['lecturer_id']);
    final name = _stringValue(lecturer['name']);
    final active = _boolValue(lecturer['is_active']);
    final count = _intValue(lecturer['assigned_subject_count']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: lightOrange),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: lightOrange,
                child: const Icon(
                  Icons.person,
                  color: darkOrange,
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
                        fontSize: 15,
                        color: textColor,
                      ),
                    ),
                    Text(
                      _stringValue(lecturer['email']),
                      style: TextStyle(
                        color: Colors.brown.shade500,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      _stringValue(lecturer['mobile']),
                      style: TextStyle(
                        color: Colors.brown.shade500,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              _statusChip(active),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              Icon(Icons.menu_book, size: 17, color: Colors.brown.shade400),
              const SizedBox(width: 6),
              Text(
                '$count assigned subjects',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.brown.shade600,
                ),
              ),
              const Spacer(),
              PopupMenuButton<String>(
                tooltip: 'Manage lecturer',
                onSelected: (value) {
                  if (value == 'edit') {
                    _showLecturerDialog(lecturer: lecturer);
                  } else if (value == 'subjects') {
                    _showAssignmentDialog(lecturer);
                  } else if (value == 'remove') {
                    _removeLecturer(lecturer);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Text('Edit Lecturer'),
                  ),
                  PopupMenuItem(
                    value: 'subjects',
                    child: Text('Manage Subjects'),
                  ),
                  PopupMenuItem(
                    value: 'remove',
                    child: Text('Remove from Branch'),
                  ),
                ],
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(Icons.more_vert, color: darkOrange),
                ),
              ),
            ],
          ),
          if (id == 0) const SizedBox.shrink(),
        ],
      ),
    );
  }

  Future<void> _showLecturerDialog({
    Map<String, dynamic>? lecturer,
  }) async {
    final isEdit = lecturer != null;

    final nameController = TextEditingController(
      text: _stringValue(lecturer?['name']),
    );
    final emailController = TextEditingController(
      text: _stringValue(lecturer?['email']),
    );
    final mobileController = TextEditingController(
      text: _stringValue(lecturer?['mobile']),
    );
    final passwordController = TextEditingController();

    final selectedSubjects = <int>{};

    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final activeSubjects =
                _subjects.where((s) => _boolValue(s['is_active'])).toList();
            return AlertDialog(
              backgroundColor: white,
              title: Text(isEdit ? 'Edit Lecturer' : 'Add Lecturer'),
              content: SizedBox(
                width: 460,
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          controller: nameController,
                          decoration: const InputDecoration(
                            labelText: 'Full Name *',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Enter lecturer name'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email *',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            if (v == null || !v.contains('@')) {
                              return 'Enter valid email';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: mobileController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Mobile Number *',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Enter mobile number'
                              : null,
                        ),
                        if (!isEdit) ...[
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: passwordController,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Password *',
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) => v == null || v.isEmpty
                                ? 'Enter password'
                                : null,
                          ),
                          const SizedBox(height: 18),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Assign Subjects *',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.brown.shade700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (activeSubjects.isEmpty)
                            const Text(
                              'Add an active subject before registering a lecturer.',
                              style: TextStyle(color: Colors.red),
                            )
                          else
                            ...activeSubjects.map((s) {
                              final id = _intValue(s['subject_id']);
                              return CheckboxListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                activeColor: primary,
                                value: selectedSubjects.contains(id),
                                title: Text(
                                  _stringValue(s['subject_name']),
                                ),
                                subtitle: Text(
                                  '${_stringValue(s['subject_code'])} Ã¢â‚¬Â¢ ${_stringValue(s['course_name'])}',
                                ),
                                onChanged: (checked) {
                                  setDialogState(() {
                                    if (checked == true) {
                                      selectedSubjects.add(id);
                                    } else {
                                      selectedSubjects.remove(id);
                                    }
                                  });
                                },
                              );
                            }),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: white,
                  ),
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;

                    if (!isEdit && selectedSubjects.isEmpty) {
                      _showMessage(
                        'Select at least one subject.',
                        error: true,
                      );
                      return;
                    }

                    final data = <String, dynamic>{
                      'full_name': nameController.text.trim(),
                      'email': emailController.text.trim(),
                      'mobile': mobileController.text.trim(),
                    };

                    if (!isEdit) {
                      data['password'] = passwordController.text;
                      data['subject_ids'] = selectedSubjects.toList();
                    }

                    Navigator.pop(dialogContext);

                    await _saveLecturer(
                      data,
                      lecturerId:
                          isEdit ? _intValue(lecturer['lecturer_id']) : null,
                    );
                  },
                  child: Text(isEdit ? 'Update' : 'Register'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    emailController.dispose();
    mobileController.dispose();
    passwordController.dispose();
  }

  Future<void> _saveLecturer(
    Map<String, dynamic> data, {
    int? lecturerId,
  }) async {
    setState(() => _saving = true);

    try {
      if (lecturerId == null) {
        await ApiService.postData(
          '/hod/lecturers',
          data,
          token: _token,
        );
        _showMessage('Lecturer registered successfully.');
      } else {
        await ApiService.putData(
          '/hod/lecturers/$lecturerId',
          data,
          token: _token,
        );
        _showMessage('Lecturer updated successfully.');
      }

      await _loadDashboard(showLoader: false);
    } catch (error) {
      _showMessage(
        'Lecturer save failed: ${_errorMessage(error)}',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // --------------------------------------------------
  // ASSIGN SUBJECTS TO LECTURER
  // --------------------------------------------------

  Future<void> _showAssignmentDialog(
    Map<String, dynamic> lecturer,
  ) async {
    final lecturerId = _intValue(lecturer['lecturer_id']);

    setState(() => _saving = true);

    try {
      final response = await ApiService.getData(
        '/hod/lecturers/$lecturerId/subjects',
        token: _token,
      );

      if (!mounted) return;

      final result = _toMap(response);
      final assignedSubjects = _toList(result['subjects']);

      final selectedSubjects = assignedSubjects
          .where((s) => _boolValue(s['is_active']))
          .map((s) => _intValue(s['subject_id']))
          .where((id) => id > 0)
          .toSet();

      final activeSubjects =
          _subjects.where((s) => _boolValue(s['is_active'])).toList();

      if (activeSubjects.isEmpty) {
        _showMessage('No active subjects available.', error: true);
        return;
      }

      int? selectedAssignmentSemester;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              final semesters = activeSubjects
                  .map((subject) => _intValue(subject['semester']))
                  .where((semester) => semester > 0)
                  .toSet()
                  .toList()
                ..sort();

              final filteredSubjects = selectedAssignmentSemester == null
                  ? activeSubjects
                  : activeSubjects
                      .where(
                        (subject) =>
                            _intValue(subject['semester']) ==
                            selectedAssignmentSemester,
                      )
                      .toList();

              return AlertDialog(
                backgroundColor: white,
                title: Text('Subjects: ${lecturer['name']}'),
                content: SizedBox(
                  width: 460,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Select subjects assigned to this lecturer.',
                          style: TextStyle(color: Colors.brown),
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: DropdownButton<int?>(
                            isExpanded: true,
                            value: selectedAssignmentSemester,
                            hint: const Text('Select Semester'),
                            items: [
                              const DropdownMenuItem<int?>(
                                value: null,
                                child: Text('All Semesters'),
                              ),
                              ...semesters.map(
                                (semester) => DropdownMenuItem<int?>(
                                  value: semester,
                                  child: Text('Semester $semester'),
                                ),
                              ),
                            ],
                            onChanged: (value) {
                              setDialogState(() {
                                selectedAssignmentSemester = value;
                              });
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...filteredSubjects.map((subject) {
                          final id = _intValue(subject['subject_id']);

                          return CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            activeColor: primary,
                            value: selectedSubjects.contains(id),
                            title: Text(
                              _stringValue(subject['subject_name']),
                            ),
                            subtitle: Text(
                              '${_stringValue(subject['subject_code'])} Ã¢â‚¬Â¢ ${_stringValue(subject['course_name'])}',
                            ),
                            onChanged: (checked) {
                              setDialogState(() {
                                if (checked == true) {
                                  selectedSubjects.add(id);
                                } else {
                                  selectedSubjects.remove(id);
                                }
                              });
                            },
                          );
                        }),
                      ],
                    ),
                  ),
                ),
                actions: [
                    TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: white,
                    ),
                    onPressed: () async {
                      if (selectedSubjects.isEmpty) {
                        _showMessage(
                          'At least one subject must remain assigned.',
                          error: true,
                        );
                        return;
                      }

                      Navigator.pop(dialogContext);

                      await _saveAssignments(
                        lecturerId,
                        selectedSubjects.toList(),
                      );
                    },
                    child: const Text('Save Assignments'),
                  ),
                ],
              );
            },
          );
        },
      );
    } catch (error) {
      _showMessage(
        'Unable to load assignments: ${_errorMessage(error)}',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveAssignments(
    int lecturerId,
    List<int> subjectIds,
  ) async {
    setState(() => _saving = true);

    try {
      await ApiService.putData(
        '/hod/lecturers/$lecturerId/subjects',
        {'subject_ids': subjectIds},
        token: _token,
      );

      _showMessage('Subject assignments updated successfully.');
      await _loadDashboard(showLoader: false);
    } catch (error) {
      _showMessage(
        'Assignment failed: ${_errorMessage(error)}',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // --------------------------------------------------
  // REMOVE LECTURER FROM BRANCH
  // --------------------------------------------------

  Future<void> _removeLecturer(
    Map<String, dynamic> lecturer,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Lecturer?'),
        content: Text(
          'Remove ${lecturer['name']} from your branch?\n\n'
          'Only this branch\'s subject assignments will be removed. '
          'The lecturer account and other branch assignments will remain.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _saving = true);

    try {
      await ApiService.deleteData(
        '/hod/lecturers/${_intValue(lecturer['lecturer_id'])}',
        token: _token,
      );

      _showMessage('Lecturer removed from your branch.');
      await _loadDashboard(showLoader: false);
    } catch (error) {
      _showMessage(
        'Remove failed: ${_errorMessage(error)}',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // --------------------------------------------------
  // MAIN BUILD
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: primary,
        foregroundColor: white,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'AI Technical Education Hub',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
            Text(
              'Head of Department',
              style: TextStyle(fontSize: 11),
            ),
          ],
        ),
        actions: [
          NotificationBell(user: widget.user),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: white,
          indicatorWeight: 3,
          labelColor: white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard_outlined), text: 'Overview'),
            Tab(icon: Icon(Icons.menu_book_outlined), text: 'Subjects'),
            Tab(icon: Icon(Icons.people_outline), text: 'Lecturers'),
          ],
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: primary),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                RefreshIndicator(
                  onRefresh: _refresh,
                  color: primary,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildOverview(),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
                RefreshIndicator(
                  onRefresh: _refresh,
                  color: primary,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildSubjects(),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
                RefreshIndicator(
                  onRefresh: _refresh,
                  color: primary,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildLecturers(),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ],
            ),
      floatingActionButton: _saving
          ? const FloatingActionButton(
              onPressed: null,
              backgroundColor: lightOrange,
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: darkOrange,
                ),
              ),
            )
          : null,
    );
  }
}


