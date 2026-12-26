import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/api_service.dart';

class LecturerManagementScreen extends StatefulWidget {
  final UserModel user;

  const LecturerManagementScreen({
    super.key,
    required this.user,
  });

  @override
  State<LecturerManagementScreen> createState() =>
      _LecturerManagementScreenState();
}

class _LecturerManagementScreenState extends State<LecturerManagementScreen> {
  static const Color background = Color(0xFFFFF8E8);
  static const Color lightYellow = Color(0xFFFFFFE8);
  static const Color cardColor = Color(0xFFFFFDF7);
  static const Color primary = Color(0xFF123B70);
  static const Color golden = Color(0xFFE8C779);
  static const Color textColor = Color(0xFF25364A);

  List<Map<String, dynamic>> lecturers = [];

  String lecturerSearchQuery = '';

  List<Map<String, dynamic>> get filteredLecturers {
    final query = lecturerSearchQuery.trim().toLowerCase();

    if (query.isEmpty) return lecturers;

    return lecturers.where((lecturer) {
      final name = lecturer['name']?.toString() ?? '';
      final email = lecturer['email']?.toString() ?? '';
      final mobile = lecturer['mobile']?.toString() ?? '';

      final searchableText = '$name $email $mobile'.toLowerCase();

      return searchableText.contains(query);
    }).toList();
  }

  bool isLoading = true;
  String? errorMessage;

  String get token => widget.user.token ?? '';

  @override
  void initState() {
    super.initState();
    loadLecturers();
  }

  List<Map<String, dynamic>> _convertList(dynamic response) {
    if (response is! List) return [];

    return response
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<void> loadLecturers() async {
    if (token.isEmpty) {
      setState(() {
        isLoading = false;
        errorMessage = 'Login token not found. Please login again.';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await ApiService.getData(
        '/admin/lecturers',
        token: token,
      );

      if (!mounted) return;

      setState(() {
        lecturers = _convertList(response);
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

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : primary,
      ),
    );
  }

  Future<void> _registerLecturer() async {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final mobileController = TextEditingController();
    final passwordController = TextEditingController();

    bool isSaving = false;
    bool obscurePassword = true;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: cardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: const Text(
                'Register New Lecturer',
                style: TextStyle(
                  color: primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _dialogField(
                      controller: nameController,
                      label: 'Full Name',
                      icon: Icons.person_outline,
                    ),
                    const SizedBox(height: 12),
                    _dialogField(
                      controller: emailController,
                      label: 'Email Address',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 12),
                    _dialogField(
                      controller: mobileController,
                      label: 'Mobile Number',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: passwordController,
                      obscureText: obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () {
                            setDialogState(() {
                              obscurePassword = !obscurePassword;
                            });
                          },
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          final name = nameController.text.trim();
                          final email = emailController.text.trim();
                          final mobile = mobileController.text.trim();
                          final password = passwordController.text;

                          if (name.isEmpty ||
                              email.isEmpty ||
                              mobile.isEmpty ||
                              password.isEmpty) {
                            _showMessage(
                              'Please fill all fields.',
                              isError: true,
                            );
                            return;
                          }

                          if (!email.contains('@')) {
                            _showMessage(
                              'Please enter a valid email address.',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                          });

                          try {
                            await ApiService.postData(
                              '/admin/lecturers',
                              {
                                'full_name': name,
                                'email': email,
                                'mobile': mobile,
                                'password': password,
                              },
                              token: token,
                            );

                            if (!dialogContext.mounted) return;

                            Navigator.pop(dialogContext, true);
                          } catch (e) {
                            setDialogState(() {
                              isSaving = false;
                            });

                            _showMessage(
                              e.toString(),
                              isError: true,
                            );
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Register'),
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

    if (result == true) {
      _showMessage('Lecturer registered successfully.');
      await loadLecturers();
    }
  }

  Widget _dialogField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }


Future<void> _assignSubjects(
  Map<String, dynamic> lecturer,
) async {
  final int lecturerId = (lecturer['lecturer_id'] as num).toInt();

  try {
    final responses = await Future.wait([
     ApiService.getData('/programs/admin/all', token: token),
      ApiService.getData('/admin/subjects', token: token),
      ApiService.getData(
        '/admin/lecturers/$lecturerId/subjects',
        token: token,
      ),
    ]);

    final programList = _convertList(responses[0]);
final subjects = _convertList(responses[1]);
final existingAssignments = _convertList(responses[2]);
    final selectedIds = <int>{
      for (final item in existingAssignments)
        if (item['subject_id'] is num)
          (item['subject_id'] as num).toInt(),
    };

    int? getId(Map<String, dynamic> item, String key) {
      final value = item[key];
      return value is num ? value.toInt() : null;
    }

    List<Map<String, dynamic>> uniqueOptions(
      List<Map<String, dynamic>> source,
      String idKey,
      String nameKey,
    ) {
      final seen = <int>{};

      final result = source.where((item) {
        final id = getId(item, idKey);
        return id != null && seen.add(id);
      }).toList();

      result.sort(
        (a, b) => (a[nameKey]?.toString() ?? '')
            .compareTo(b[nameKey]?.toString() ?? ''),
      );

      return result;
    }

    final programOptions = uniqueOptions(
       programList,
        'id',
        'name',
    );

    Map<String, dynamic>? initialSubject;

    for (final subject in subjects) {
      final id = getId(subject, 'subject_id');

      if (id != null && selectedIds.contains(id)) {
        initialSubject = subject;
        break;
      }
    }

    initialSubject ??= subjects.isNotEmpty ? subjects.first : null;

   int? selectedProgramId =
    initialSubject == null
        ? (programOptions.isNotEmpty
            ? getId(programOptions.first, 'id')
            : null)
        : getId(initialSubject, 'program_id');

    int? selectedBranchId =
        initialSubject == null
            ? null
            : getId(initialSubject, 'branch_id');

    int? selectedCourseId =
        initialSubject == null
            ? null
            : getId(initialSubject, 'course_id');

    int? selectedSemester =
        initialSubject == null
            ? null
            : getId(initialSubject, 'semester');

    if (!mounted) return;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final programSubjects = subjects.where(
              (s) => getId(s, 'program_id') == selectedProgramId,
            ).toList();

            final branchOptions = uniqueOptions(
              programSubjects,
              'branch_id',
              'branch_name',
            );

            final branchSubjects = programSubjects.where(
              (s) => getId(s, 'branch_id') == selectedBranchId,
            ).toList();

            final courseOptions = uniqueOptions(
              branchSubjects,
              'course_id',
              'course_name',
            );

            final courseSubjects = branchSubjects.where(
              (s) => getId(s, 'course_id') == selectedCourseId,
            ).toList();

            final semesterOptions = courseSubjects
                .map((s) => getId(s, 'semester'))
                .whereType<int>()
                .toSet()
                .toList()
              ..sort();

            final filteredSubjects = courseSubjects.where(
              (s) => getId(s, 'semester') == selectedSemester,
            ).toList();

            Widget buildFilterDropdown({
              required String label,
              required int? value,
              required List<Map<String, dynamic>> options,
              required String idKey,
              required String nameKey,
              required ValueChanged<int?> onChanged,
            }) {
              return InputDecorator(
                decoration: InputDecoration(
                  labelText: label,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    isExpanded: true,
                    value: options.any(
                      (item) => getId(item, idKey) == value,
                    ) ? value : null,
                    hint: Text('Select $label'),
                    items: options.map((item) {
                      final id = getId(item, idKey)!;

                      return DropdownMenuItem<int>(
                        value: id,
                        child: Text(
                          item[nameKey]?.toString() ?? '',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: onChanged,
                  ),
                ),
              );
            }

            return AlertDialog(
              backgroundColor: cardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Text(
                'Assign Subjects - ${lecturer['name'] ?? 'Lecturer'}',
                style: const TextStyle(
                  color: primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SizedBox(
                width: 560,
                height: 560,
                child: Column(
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        SizedBox(
                          width: 265,
                          child: buildFilterDropdown(
                            label: 'Program',
                            value: selectedProgramId,
                            options: programOptions,
                           idKey: 'id',
                           nameKey: 'name',
                            onChanged: (value) {
                              setDialogState(() {
                                selectedProgramId = value;
                                selectedBranchId = null;
                                selectedCourseId = null;
                                selectedSemester = null;
                              });
                            },
                          ),
                        ),
                        SizedBox(
                          width: 265,
                          child: buildFilterDropdown(
                            label: 'Branch',
                            value: selectedBranchId,
                            options: branchOptions,
                            idKey: 'branch_id',
                            nameKey: 'branch_name',
                            onChanged: (value) {
                              setDialogState(() {
                                selectedBranchId = value;
                                selectedCourseId = null;
                                selectedSemester = null;
                              });
                            },
                          ),
                        ),
                        SizedBox(
                          width: 265,
                          child: buildFilterDropdown(
                            label: 'Course',
                            value: selectedCourseId,
                            options: courseOptions,
                            idKey: 'course_id',
                            nameKey: 'course_name',
                            onChanged: (value) {
                              setDialogState(() {
                                selectedCourseId = value;
                                selectedSemester = null;
                              });
                            },
                          ),
                        ),
                        SizedBox(
                          width: 265,
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'Semester',
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<int>(
                                isExpanded: true,
                                value: semesterOptions.contains(
                                  selectedSemester,
                                ) ? selectedSemester : null,
                                hint: const Text('Select Semester'),
                                items: semesterOptions.map((semester) {
                                  return DropdownMenuItem<int>(
                                    value: semester,
                                    child: Text('Semester $semester'),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  setDialogState(() {
                                    selectedSemester = value;
                                  });
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Available Subjects',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          '${selectedIds.length} selected',
                          style: const TextStyle(
                            color: primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const Divider(),
                    Expanded(
                      child: filteredSubjects.isEmpty
                          ? Center(
                              child: Text(
                                selectedProgramId == null ||
                                        selectedBranchId == null ||
                                        selectedCourseId == null ||
                                        selectedSemester == null
                                    ? 'Select Program, Branch, Course and Semester.'
                                    : 'No subjects available for this semester.',
                                textAlign: TextAlign.center,
                              ),
                            )
                          : ListView.builder(
                              itemCount: filteredSubjects.length,
                              itemBuilder: (context, index) {
                                final subject = filteredSubjects[index];

                                final subjectId =
                                    getId(subject, 'subject_id')!;

                                final subjectName =
                                    subject['subject_name']?.toString() ??
                                        'Unnamed Subject';

                                final subjectCode =
                                    subject['subject_code']?.toString() ?? '';

                                final year =
                                    subject['academic_year']?.toString() ??
                                        '';

                                return CheckboxListTile(
                                  dense: true,
                                  activeColor: primary,
                                  value: selectedIds.contains(subjectId),
                                  title: Text(
                                    subjectName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: textColor,
                                    ),
                                  ),
                                  subtitle: Text(
                                    [
                                      if (subjectCode.isNotEmpty)
                                        'Code: $subjectCode',
                                      if (year.isNotEmpty)
                                        'Academic Year: $year',
                                    ].join(' • '),
                                  ),
                                  onChanged: (checked) {
                                    setDialogState(() {
                                      if (checked == true) {
                                        selectedIds.add(subjectId);
                                      } else {
                                        selectedIds.remove(subjectId);
                                      }
                                    });
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: subjects.isEmpty
                      ? null
                      : () async {
                          try {
                            await ApiService.putData(
                              '/admin/lecturers/$lecturerId/subjects',
                              {
                                'subject_ids': selectedIds.toList(),
                              },
                              token: token,
                            );

                            if (!dialogContext.mounted) return;

                            Navigator.pop(dialogContext, true);
                          } catch (e) {
                            _showMessage(
                              e.toString(),
                              isError: true,
                            );
                          }
                        },
                  child: const Text('Save Assignments'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      _showMessage('Subject assignments updated.');
      await loadLecturers();
    }
  } catch (e) {
    _showMessage(
      'Unable to load subjects: $e',
      isError: true,
    );
  }
}


  Future<void> _changeLecturerStatus(
    Map<String, dynamic> lecturer,
    bool newStatus,
  ) async {
    final lecturerId = (lecturer['lecturer_id'] as num).toInt();

    try {
      await ApiService.putData(
        '/admin/users/$lecturerId/status',
        {'is_active': newStatus},
        token: token,
      );

      _showMessage(
        newStatus ? 'Lecturer activated.' : 'Lecturer deactivated.',
      );

      await loadLecturers();
    } catch (e) {
      _showMessage(
        e.toString(),
        isError: true,
      );
    }
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: lightYellow,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.co_present_outlined,
            color: primary,
            size: 30,
          ),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Lecturer Management',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: primary,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Register lecturers and manage subject assignments.',
                style: TextStyle(
                  color: textColor,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Refresh',
          onPressed: isLoading ? null : loadLecturers,
          icon: const Icon(Icons.refresh, color: primary),
        ),
      ],
    );
  }

  Widget _buildSummary() {
    final activeCount =
        lecturers.where((item) => item['is_active'] == true).length;

    final inactiveCount = lecturers.length - activeCount;

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _summaryCard(
          'Total Lecturers',
          lecturers.length.toString(),
          Icons.people_outline,
        ),
        _summaryCard(
          'Active',
          activeCount.toString(),
          Icons.check_circle_outline,
        ),
        _summaryCard(
          'Inactive',
          inactiveCount.toString(),
          Icons.pause_circle_outline,
        ),
      ],
    );
  }

  Widget _summaryCard(
    String title,
    String value,
    IconData icon,
  ) {
    return Container(
      width: 155,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: golden),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: primary, size: 23),
          const SizedBox(height: 9),
          Text(
            value,
            style: const TextStyle(
              color: primary,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              color: textColor,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLecturerCard(Map<String, dynamic> lecturer) {
    final name = lecturer['name']?.toString() ?? 'Lecturer';
    final email = lecturer['email']?.toString() ?? '';
    final mobile = lecturer['mobile']?.toString() ?? '';

    final isActive = lecturer['is_active'] == true;

    final subjectCount = lecturer['assigned_subject_count']?.toString() ?? '0';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: golden.withValues(alpha: 0.75)),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.04),
            blurRadius: 7,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: lightYellow,
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : 'L',
                  style: const TextStyle(
                    color: primary,
                    fontWeight: FontWeight.bold,
                  ),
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
                        color: primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    if (email.isNotEmpty)
                      Text(
                        email,
                        style: const TextStyle(
                          color: textColor,
                          fontSize: 12,
                        ),
                      ),
                    if (mobile.isNotEmpty)
                      Text(
                        mobile,
                        style: const TextStyle(
                          color: textColor,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isActive
                      ? Colors.green.withValues(alpha: 0.10)
                      : Colors.red.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isActive ? 'Active' : 'Inactive',
                  style: TextStyle(
                    color: isActive ? Colors.green.shade800 : Colors.red,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              const Icon(
                Icons.menu_book_outlined,
                size: 18,
                color: primary,
              ),
              const SizedBox(width: 7),
              Text(
                '$subjectCount assigned subjects',
                style: const TextStyle(
                  color: textColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _assignSubjects(lecturer),
                icon: const Icon(Icons.assignment_outlined, size: 17),
                label: const Text('Assign Subjects'),
                style: TextButton.styleFrom(
                  foregroundColor: primary,
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'More options',
                onSelected: (value) {
                  if (value == 'toggle') {
                    _changeLecturerStatus(lecturer, !isActive);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'toggle',
                    child: Row(
                      children: [
                        Icon(
                          isActive ? Icons.block : Icons.check_circle_outline,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isActive ? 'Deactivate' : 'Activate',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: primary),
      );
    }

    if (errorMessage != null) {
      return Center(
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
                style: const TextStyle(color: textColor),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: loadLecturers,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        _buildSummary(),
        const SizedBox(height: 18),

        TextField(
          onChanged: (value) {
            setState(() {
              lecturerSearchQuery = value;
            });
          },
          decoration: InputDecoration(
            hintText: 'Search lecturer by name, email or mobile...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: lecturerSearchQuery.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      setState(() {
                        lecturerSearchQuery = '';
                      });
                    },
                  ),
            filled: true,
            fillColor: cardColor,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: golden),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: golden),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: primary, width: 1.5),
            ),
          ),
        ),

        const SizedBox(height: 14),

        Expanded(
          child: lecturers.isEmpty
              ? const Center(
                  child: Text(
                    'No lecturers registered yet.',
                    style: TextStyle(color: textColor),
                  ),
                )
              : filteredLecturers.isEmpty
                  ? const Center(
                      child: Text(
                        'No matching lecturers found.',
                        style: TextStyle(color: textColor),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: loadLecturers,
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        itemCount: filteredLecturers.length,
                        itemBuilder: (context, index) {
                          return _buildLecturerCard(
                            filteredLecturers[index],
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }
  @override
  Widget build(BuildContext context) {
    return Container(
      color: background,
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          _buildHeader(),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: isLoading ? null : _registerLecturer,
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Register New Lecturer'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }
}
