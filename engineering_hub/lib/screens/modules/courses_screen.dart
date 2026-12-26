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
  static const Color primary = Color(0xFFE98236);
  static const Color background = Color(0xFFFFF3E8);
  static const Color lightOrange = Color(0xFFFFE0C2);
  static const Color cardColor = Color(0xFFFFFDF9);
  static const Color darkOrange = Color(0xFFB85C18);
  static const Color textColor = Color(0xFF493629);

  bool isLoading = true;
  String? errorMessage;

  List<Map<String, dynamic>> programs = [];
  List<Map<String, dynamic>> branches = [];
  List<Map<String, dynamic>> courses = [];

  int? selectedProgramFilterId;
  int? selectedBranchFilterId;

  String statusFilter = 'All';
  String searchQuery = '';

  final TextEditingController searchController = TextEditingController();

  String get token => widget.user.token ?? '';

  List<Map<String, dynamic>> _convertList(dynamic data) {
    if (data is! List) return [];

    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  int? _intValue(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  @override
  void initState() {
    super.initState();
    loadCourses();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadCourses() async {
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
      final results = await Future.wait([
        ApiService.getData('/programs/admin/all', token: token),
        ApiService.getData('/branches/admin/all', token: token),
        ApiService.getData('/courses/admin/all', token: token),
      ]);

      if (!mounted) return;

      setState(() {
        programs = _convertList(results[0]);
        branches = _convertList(results[1]);
        courses = _convertList(results[2]);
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

  void _message(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red.shade700 : primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  List<Map<String, dynamic>> get activePrograms {
    return programs
        .where((program) => program['is_active'] == true)
        .toList();
  }

  List<Map<String, dynamic>> get filteredBranches {
    if (selectedProgramFilterId == null) return branches;

    return branches.where((branch) {
      return _intValue(branch['program_id']) ==
          selectedProgramFilterId;
    }).toList();
  }

  List<Map<String, dynamic>> get filteredCourses {
    final branchIds = <int>{};

    if (selectedProgramFilterId != null) {
      for (final branch in branches) {
        if (_intValue(branch['program_id']) ==
            selectedProgramFilterId) {
          final id = _intValue(branch['id']);
          if (id != null) branchIds.add(id);
        }
      }
    }

    return courses.where((course) {
      final branchId = _intValue(course['branch_id']);

      if (selectedBranchFilterId != null &&
          branchId != selectedBranchFilterId) {
        return false;
      }

      if (selectedProgramFilterId != null &&
          (branchId == null || !branchIds.contains(branchId))) {
        return false;
      }

      final isActive = course['is_active'] == true;

      if (statusFilter == 'Active' && !isActive) return false;
      if (statusFilter == 'Inactive' && isActive) return false;

      final query = searchQuery.trim().toLowerCase();

      if (query.isNotEmpty) {
        final name = (course['name'] ?? '').toString().toLowerCase();
        final level = (course['level'] ?? '').toString().toLowerCase();

        if (!name.contains(query) && !level.contains(query)) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  String _programName(int? programId) {
    for (final program in programs) {
      if (_intValue(program['id']) == programId) {
        return (program['name'] ?? 'Program').toString();
      }
    }
    return 'Unknown Program';
  }

  String _branchName(int? branchId) {
    for (final branch in branches) {
      if (_intValue(branch['id']) == branchId) {
        return (branch['name'] ?? 'Branch').toString();
      }
    }
    return 'Unknown Branch';
  }

  String _defaultLevel(Map<String, dynamic>? program) {
    if (program == null) return '';

    final code = (program['code'] ?? '').toString().toUpperCase();
    final name = (program['name'] ?? '').toString().toLowerCase();

    if (code.contains('POLY') || name.contains('polytechnic')) {
      return 'Diploma';
    }
    if (code == 'BCA' || name.contains('bachelor of computer')) {
      return 'BCA';
    }
    if (code == 'MCA' || name.contains('master of computer')) {
      return 'MCA';
    }
    if (code.contains('VOC') || name.contains('voc')) {
      return 'B.Voc';
    }
    if (code == 'ENG' || name.contains('engineering')) {
      return 'BE';
    }

    return '';
  }

  Future<void> _showCourseForm({
    Map<String, dynamic>? course,
  }) async {
    final isEditing = course != null;

    final nameController = TextEditingController(
      text: course?['name']?.toString() ?? '',
    );

    final levelController = TextEditingController(
      text: course?['level']?.toString() ?? '',
    );

    final durationController = TextEditingController(
      text: course?['duration_years']?.toString() ?? '4',
    );

    final existingBranchId = _intValue(course?['branch_id']);

    int? selectedProgramId;
    int? selectedBranchId = existingBranchId;

    if (isEditing && existingBranchId != null) {
      for (final branch in branches) {
        if (_intValue(branch['id']) == existingBranchId) {
          selectedProgramId = _intValue(branch['program_id']);
          break;
        }
      }
    } else {
      selectedProgramId = selectedProgramFilterId;

      if (selectedProgramId == null && activePrograms.isNotEmpty) {
        selectedProgramId = _intValue(activePrograms.first['id']);
      }

      selectedBranchId = selectedBranchFilterId;
    }

    if (levelController.text.trim().isEmpty) {
      Map<String, dynamic>? selectedProgram;

      for (final program in programs) {
        if (_intValue(program['id']) == selectedProgramId) {
          selectedProgram = program;
          break;
        }
      }

      levelController.text = _defaultLevel(selectedProgram);
    }

    bool saving = false;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: !saving,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final availableBranches = branches.where((branch) {
              return _intValue(branch['program_id']) ==
                  selectedProgramId &&
                  branch['is_active'] == true;
            }).toList();

            final branchStillAvailable = availableBranches.any(
              (branch) =>
                  _intValue(branch['id']) == selectedBranchId,
            );

            if (!branchStillAvailable) {
              selectedBranchId = null;
            }

            return AlertDialog(
              backgroundColor: cardColor,
              title: Text(
                isEditing ? 'Edit Course' : 'Add New Course',
                style: const TextStyle(
                  color: darkOrange,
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
                        initialValue: selectedProgramId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Program',
                          prefixIcon: Icon(Icons.school_outlined),
                          border: OutlineInputBorder(),
                        ),
                        items: activePrograms.map((program) {
                          final id = _intValue(program['id']);

                          return DropdownMenuItem<int>(
                            value: id,
                            child: Text(
                              (program['name'] ?? '').toString(),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: saving
                            ? null
                            : (value) {
                                setDialogState(() {
                                  selectedProgramId = value;
                                  selectedBranchId = null;

                                  Map<String, dynamic>? program;
                                  for (final item in programs) {
                                    if (_intValue(item['id']) == value) {
                                      program = item;
                                      break;
                                    }
                                  }

                                  levelController.text =
                                      _defaultLevel(program);
                                });
                              },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<int>(
                        initialValue: selectedBranchId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Branch',
                          prefixIcon: Icon(Icons.account_tree_outlined),
                          border: OutlineInputBorder(),
                        ),
                        items: availableBranches.map((branch) {
                          return DropdownMenuItem<int>(
                            value: _intValue(branch['id']),
                            child: Text(
                              (branch['name'] ?? '').toString(),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: saving
                            ? null
                            : (value) {
                                setDialogState(() {
                                  selectedBranchId = value;
                                });
                              },
                      ),
                      if (availableBranches.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'No active branches available for this program.',
                              style: TextStyle(
                                color: Colors.red,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: nameController,
                        enabled: !saving,
                        decoration: const InputDecoration(
                          labelText: 'Course Name',
                          hintText: 'Example: BE Computer Engineering',
                          prefixIcon: Icon(Icons.menu_book_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: levelController,
                        enabled: !saving,
                        decoration: const InputDecoration(
                          labelText: 'Course Level',
                          hintText: 'Example: BE, Diploma, BCA, MCA',
                          prefixIcon: Icon(Icons.layers_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: durationController,
                        enabled: !saving,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Duration (Years)',
                          hintText: 'Example: 3',
                          prefixIcon: Icon(Icons.calendar_month_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Semesters will be calculated as Duration × 2.',
                          style: TextStyle(
                            fontSize: 12,
                            color: textColor,
                          ),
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
                      : () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: saving
                      ? null
                      : () async {
                          final name = nameController.text.trim();
                          final level = levelController.text.trim();
                          final duration =
                              int.tryParse(durationController.text.trim());

                          if (selectedProgramId == null) {
                            _message(
                              'Please select a Program.',
                              error: true,
                            );
                            return;
                          }

                          if (selectedBranchId == null) {
                            _message(
                              'Please select a Branch.',
                              error: true,
                            );
                            return;
                          }

                          if (name.isEmpty) {
                            _message(
                              'Please enter Course Name.',
                              error: true,
                            );
                            return;
                          }

                          if (duration == null || duration <= 0) {
                            _message(
                              'Duration must be a positive whole number.',
                              error: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          final data = <String, dynamic>{
                            'name': name,
                            'level': level.isEmpty ? null : level,
                            'duration_years': duration,
                            'branch_id': selectedBranchId,
                          };

                          try {
                            if (isEditing) {
                              final id = _intValue(course['id']);

                              if (id == null) {
                                throw Exception('Invalid Course ID.');
                              }

                              await ApiService.putData(
                                '/courses/$id',
                                data,
                                token: token,
                              );
                            } else {
                              await ApiService.postData(
                                '/courses/',
                                data,
                                token: token,
                              );
                            }

                            if (!dialogContext.mounted) return;

                            Navigator.pop(dialogContext, true);
                          } catch (e) {
                            setDialogState(() {
                              saving = false;
                            });

                            _message(e.toString(), error: true);
                          }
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
                      : Text(isEditing ? 'Update Course' : 'Save Course'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    levelController.dispose();
    durationController.dispose();

    if (result == true && mounted) {
      _message(
        isEditing
            ? 'Course updated successfully.'
            : 'Course created successfully.',
      );
      await loadCourses();
    }
  }


  Future<void> _toggleCourseStatus(
  Map<String, dynamic> course, {
  bool deleteAction = false,
}) async {
    final id = _intValue(course['id']);

    if (id == null) {
      _message('Invalid Course ID.', error: true);
      return;
    }

    final isActive = course['is_active'] == true;
    final name = (course['name'] ?? 'this course').toString();

    try {
      Map<String, dynamic> dependencies = {};
      String message = '';

      // Deactivation करण्यापूर्वी dependency तपासा.
      if (isActive || deleteAction) {
        final response = await ApiService.getData(
          '/courses/admin/$id/dependencies',
          token: token,
        );

        if (!mounted) return;

        final data = Map<String, dynamic>.from(response as Map);

        dependencies = Map<String, dynamic>.from(
          data['dependencies'] ?? data,
        );

        message = (data['message'] ?? '').toString();
      }

      final canDeactivate =
          dependencies['can_deactivate'] == true;

      final totalSubjects =
          _intValue(dependencies['total_subjects']) ?? 0;

      final activeSubjects =
          _intValue(dependencies['active_subjects']) ?? 0;

      final totalStudents =
          _intValue(dependencies['total_students']) ?? 0;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: cardColor,
            title: Text(
              deleteAction
    ? 'Delete Course?'
    : isActive
        ? 'Deactivate Course?'
        : 'Activate Course?',
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isActive
                        ? 'Dependency details for $name:'
                        : 'Do you want to activate $name?',
                  ),

                  if (isActive || deleteAction) ...[
                    const SizedBox(height: 14),
                    _detailRow(
                      Icons.menu_book_outlined,
                      'Total Subjects',
                      totalSubjects.toString(),
                    ),
                    _detailRow(
                      Icons.check_circle_outline,
                      'Active Subjects',
                      activeSubjects.toString(),
                    ),
                    _detailRow(
                      Icons.people_outline,
                      'Students',
                      totalStudents.toString(),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      message.isNotEmpty
                          ? message
                          : canDeactivate
                              ? 'This course can be deactivated.'
                              : 'This course cannot be deactivated because linked records exist.',
                      style: TextStyle(
                        color: canDeactivate
                            ? Colors.green.shade700
                            : Colors.red.shade700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'No student or academic records will be deleted.',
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
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                ),
                onPressed: (isActive || deleteAction) && !canDeactivate
    ? null
    : () => Navigator.pop(dialogContext, true),
                child: Text(
  deleteAction
      ? 'Delete Course'
      : isActive
          ? 'Deactivate'
          : 'Activate',
),
              ),
            ],
          );
        },
      );

      if (!mounted || confirmed != true) return;

      await ApiService.putData(
  '/courses/$id',
  {'is_active': deleteAction ? false : !isActive},
  token: token,
);

      if (!mounted) return;

      _message(
  deleteAction
      ? 'Course deleted (deactivated) successfully.'
      : isActive
          ? 'Course deactivated successfully.'
          : 'Course activated successfully.',
);

      await loadCourses();
    } catch (e) {
      if (!mounted) return;

      _message(
        'Course status could not be changed: $e',
        error: true,
      );
    }
  }


  Widget _buildFilterSection() {
    return Card(
      color: cardColor,
      elevation: 2,
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            DropdownButtonFormField<int?>(
              initialValue: selectedProgramFilterId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Filter by Program',
                prefixIcon: Icon(Icons.school_outlined),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('All Programs'),
                ),
                ...programs.map((program) {
                  return DropdownMenuItem<int?>(
                    value: _intValue(program['id']),
                    child: Text(
                      (program['name'] ?? '').toString(),
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }),
              ],
              onChanged: (value) {
                setState(() {
                  selectedProgramFilterId = value;
                  selectedBranchFilterId = null;
                });
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              initialValue: selectedBranchFilterId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Filter by Branch',
                prefixIcon: Icon(Icons.account_tree_outlined),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('All Branches'),
                ),
                ...filteredBranches.map((branch) {
                  return DropdownMenuItem<int?>(
                    value: _intValue(branch['id']),
                    child: Text(
                      (branch['name'] ?? '').toString(),
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }),
              ],
              onChanged: (value) {
                setState(() {
                  selectedBranchFilterId = value;
                });
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: searchController,
              decoration: InputDecoration(
                labelText: 'Search Course',
                hintText: 'Search by course name or level',
                prefixIcon: const Icon(Icons.search),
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
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (value) {
                setState(() {
                  searchQuery = value;
                });
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: statusFilter,
              decoration: const InputDecoration(
                labelText: 'Course Status',
                prefixIcon: Icon(Icons.filter_list),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: const [
                DropdownMenuItem(
                  value: 'All',
                  child: Text('All Courses'),
                ),
                DropdownMenuItem(
                  value: 'Active',
                  child: Text('Active Courses'),
                ),
                DropdownMenuItem(
                  value: 'Inactive',
                  child: Text('Inactive Courses'),
                ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  statusFilter = value;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary() {
    final visibleCourses = filteredCourses;
    final activeCount = visibleCourses
        .where((course) => course['is_active'] == true)
        .length;
    final inactiveCount = visibleCourses.length - activeCount;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: _summaryCard(
              'Total',
              visibleCourses.length.toString(),
              Icons.menu_book_outlined,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _summaryCard(
              'Active',
              activeCount.toString(),
              Icons.check_circle_outline,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _summaryCard(
              'Inactive',
              inactiveCount.toString(),
              Icons.pause_circle_outline,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(String title, String value, IconData icon) {
    return Card(
      color: lightOrange,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 12,
        ),
        child: Column(
          children: [
            Icon(icon, color: darkOrange, size: 21),
            const SizedBox(height: 5),
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 19,
                color: textColor,
              ),
            ),
            Text(
              title,
              style: const TextStyle(
                fontSize: 11,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCourseCard(Map<String, dynamic> course) {
    final branchId = _intValue(course['branch_id']);
    final duration = _intValue(course['duration_years']) ?? 0;
    final isActive = course['is_active'] == true;

    final name = (course['name'] ?? 'Unknown Course').toString();
    final level = (course['level'] ?? '').toString();

    return Card(
      color: cardColor,
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: lightOrange,
                  child: const Icon(
                    Icons.menu_book_outlined,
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
                          fontSize: 16,
                          color: textColor,
                        ),
                      ),
                      if (level.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Level: $level',
                          style: const TextStyle(color: textColor),
                        ),
                      ],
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
                        ? Colors.green.shade100
                        : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isActive ? 'Active' : 'Inactive',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isActive
                          ? Colors.green.shade800
                          : Colors.grey.shade800,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 22),
            _detailRow(
              Icons.account_tree_outlined,
              'Branch',
              _branchName(branchId),
            ),
            _detailRow(
              Icons.school_outlined,
              'Program',
              _programName(
                branches
                    .where((branch) =>
                        _intValue(branch['id']) == branchId)
                    .map((branch) => _intValue(branch['program_id']))
                    .firstOrNull,
              ),
            ),
            _detailRow(
              Icons.calendar_month_outlined,
              'Duration',
              '$duration Years',
            ),
            _detailRow(
              Icons.date_range_outlined,
              'Total Semesters',
              duration > 0 ? '${duration * 2}' : 'Not specified',
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _showCourseForm(course: course),
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Edit'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: darkOrange,
                  ),
                ), OutlinedButton.icon(
  onPressed: () => _toggleCourseStatus(
    course,
    deleteAction: true,
  ),
  icon: const Icon(Icons.delete_outline, size: 17),
  label: const Text('Delete'),
  style: OutlinedButton.styleFrom(
    foregroundColor: Colors.red.shade700,
  ),
),


                OutlinedButton.icon(
                  onPressed: () => _toggleCourseStatus(course),
                  icon: Icon(
                    isActive
                        ? Icons.pause_circle_outline
                        : Icons.check_circle_outline,
                    size: 17,
                  ),
                  label: Text(isActive ? 'Deactivate' : 'Activate'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor:
                        isActive ? Colors.red.shade700 : Colors.green.shade700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Icon(icon, size: 17, color: darkOrange),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: textColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final hasBranches = branches.any(
      (branch) => branch['is_active'] == true,
    );

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasBranches
                  ? Icons.menu_book_outlined
                  : Icons.account_tree_outlined,
              size: 58,
              color: Colors.orange.shade300,
            ),
            const SizedBox(height: 12),
            Text(
              hasBranches
                  ? 'No Courses Found'
                  : 'No Active Branches Available',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasBranches
                  ? 'Try changing the filters or add a new course.'
                  : 'First add an active branch in Branch Management.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: textColor),
            ),
            if (hasBranches) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => _showCourseForm(),
                icon: const Icon(Icons.add),
                label: const Text('Add Course'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleCourses = filteredCourses;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text('Course Management'),
        backgroundColor: primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: loadCourses,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: isLoading ? null : () => _showCourseForm(),
        backgroundColor: primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Course'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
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
                          size: 48,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton.icon(
                          onPressed: loadCourses,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    _buildFilterSection(),
                    _buildSummary(),
                    Expanded(
                      child: visibleCourses.isEmpty
                          ? _buildEmptyState()
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                8,
                                16,
                                90,
                              ),
                              itemCount: visibleCourses.length,
                              itemBuilder: (context, index) {
                                return _buildCourseCard(
                                  visibleCourses[index],
                                );
                              },
                            ),
                    ),
                  ],
                ),
    );
  }
}
