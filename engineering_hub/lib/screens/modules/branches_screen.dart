import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/api_service.dart';

class BranchesScreen extends StatefulWidget {
  final UserModel user;

  const BranchesScreen({
    super.key,
    required this.user,
  });

  @override
  State<BranchesScreen> createState() => _BranchesScreenState();
}

class _BranchesScreenState extends State<BranchesScreen> {
  static const Color primary = Color(0xFFE98236);
  static const Color background = Color(0xFFFFF3E8);
  static const Color lightYellow = Color(0xFFFFE0C2);
  static const Color cardColor = Color(0xFFFFFDF9);
  static const Color golden = Color(0xFFFFC28A);
  static const Color textColor = Color(0xFF493629);

  bool isLoading = true;
  String? errorMessage;

  List<Map<String, dynamic>> branches = [];
  List<Map<String, dynamic>> programs = [];
  int? selectedProgramFilterId;

  String get token => widget.user.token ?? '';
  List<Map<String, dynamic>> get filteredBranches {
    if (selectedProgramFilterId == null) return branches;

    return branches.where((branch) {
      final id = (branch['program_id'] as num?)?.toInt();
      return id == selectedProgramFilterId;
    }).toList();
  }

  String _programNameForBranch(Map<String, dynamic> branch) {
    final id = (branch['program_id'] as num?)?.toInt();

    for (final program in programs) {
      if ((program['id'] as num?)?.toInt() == id) {
        final name = program['name']?.toString() ?? 'Program';
        return program['is_active'] == true ? name : '$name (Inactive)';
      }
    }

    return 'Program ID: ${id ?? 'Unknown'}';
  }

  @override
  void initState() {
    super.initState();
    loadBranches();
  }

  List<Map<String, dynamic>> _convertList(dynamic data) {
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    return [];
  }

  Future<void> loadBranches() async {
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
        ApiService.getData(
          '/branches/admin/all',
          token: token,
        ),
        ApiService.getData(
          '/programs/admin/all',
          token: token,
        ),
      ]);

      if (!mounted) return;

      setState(() {
        branches = _convertList(results[0]);
        programs = _convertList(results[1]);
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
      ),
    );
  }

  Future<void> _showBranchForm({
    Map<String, dynamic>? branch,
  }) async {
    final isEditing = branch != null;

    final nameController = TextEditingController(
      text: branch?['name']?.toString() ?? '',
    );

    final codeController = TextEditingController(
      text: branch?['code']?.toString() ?? '',
    );

    final descriptionController = TextEditingController(
      text: branch?['description']?.toString() ?? '',
    );

    int? selectedProgramId = (branch?['program_id'] as num?)?.toInt();

    if (selectedProgramId == null) {
      final activePrograms = programs
          .where(
            (program) => program['is_active'] == true,
          )
          .toList();

      if (activePrograms.isNotEmpty) {
        selectedProgramId = (activePrograms.first['id'] as num?)?.toInt();
      }
    }

    bool saving = false;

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
              title: Text(
                isEditing ? 'Edit Branch' : 'Add New Branch',
                style: const TextStyle(
                  color: primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SizedBox(
                width: 450,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<int>(
                        initialValue: selectedProgramId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Select Program',
                          prefixIcon: Icon(Icons.school_outlined),
                          border: OutlineInputBorder(),
                        ),
                        items: programs.where((program) {
                          final id = (program['id'] as num).toInt();
                          return program['is_active'] == true ||
                              id == selectedProgramId;
                        }).map((program) {
                          final id = (program['id'] as num).toInt();
                          final name = program['name']?.toString() ?? '';
                          final active = program['is_active'] == true;

                          return DropdownMenuItem<int>(
                            value: id,
                            child: Text(active ? name : '$name (Inactive)'),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setDialogState(() {
                            selectedProgramId = value;
                          });
                        },
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Branch Name',
                          hintText: 'Example: Computer Engineering',
                          prefixIcon: Icon(Icons.account_tree_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: codeController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Branch Code',
                          hintText: 'Example: CE',
                          prefixIcon: Icon(Icons.code),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: descriptionController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          prefixIcon: Icon(Icons.description_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed:
                      saving ? null : () => Navigator.pop(dialogContext, false),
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
                          final code = codeController.text.trim();
                          final description = descriptionController.text.trim();

                          if (name.isEmpty) {
                            _message(
                              'Please enter Branch Name.',
                              error: true,
                            );
                            return;
                          }

                          if (selectedProgramId == null) {
                            _message(
                              'Please select a Program.',
                              error: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          final data = <String, dynamic>{
                            'name': name,
                            'code': code.isEmpty ? null : code,
                            'description':
                                description.isEmpty ? null : description,
                            'program_id': selectedProgramId,
                          };

                          try {
                            if (isEditing) {
                              final id = (branch['id'] as num).toInt();

                              await ApiService.putData(
                                '/branches/$id',
                                data,
                                token: token,
                              );
                            } else {
                              await ApiService.postData(
                                '/branches/',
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
                      : Text(isEditing ? 'Update Branch' : 'Save Branch'),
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

    if (result == true) {
      _message(
        isEditing
            ? 'Branch updated successfully.'
            : 'Branch created successfully.',
      );
      await loadBranches();
    }
  }


Future<void> _toggleBranchStatus(
  Map<String, dynamic> branch, {
  bool deleteAction = false,
}) async {
  final id = (branch['id'] as num).toInt();
  final isActive = branch['is_active'] == true;

  try {
    if (!isActive && !deleteAction) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: cardColor,
            title: const Text('Activate Branch?'),
            content: Text(
              'Do you want to activate ${branch['name']}?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Activate'),
              ),
            ],
          );
        },
      );

      if (confirmed != true) return;

      await ApiService.putData(
        '/branches/$id',
        {'is_active': true},
        token: token,
      );

      if (!mounted) return;

      _message('Branch activated successfully.');
      await loadBranches();
      return;
    }

    final response = await ApiService.getData(
      '/branches/admin/$id/dependencies',
      token: token,
    );

    if (!mounted) return;

    if (response is! Map) {
      throw Exception('Invalid dependency response from server');
    }

    final dependencies =
        Map<String, dynamic>.from(response['dependencies'] ?? {});

    final canDeactivate = response['can_deactivate'] == true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          title: Text(deleteAction ? 'Delete Branch?' : 'Deactivate Branch?'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Branch: ${branch['name']}'),
                const SizedBox(height: 12),
                Text('Total Courses: ${dependencies['courses'] ?? 0}'),
                Text(
                  'Active Courses: ${dependencies['active_courses'] ?? 0}',
                ),
                Text('Students: ${dependencies['students'] ?? 0}'),
                Text(
                  'HOD Assignments: ${dependencies['hod_assignments'] ?? 0}',
                ),
                const SizedBox(height: 12),
                Text(
                  response['message']?.toString() ?? '',
                  style: TextStyle(
                    color: canDeactivate ? Colors.green : Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'No student or academic records will be deleted.',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: canDeactivate
                  ? () => Navigator.pop(dialogContext, true)
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
              ),
              child: Text(deleteAction ? 'Delete Branch' : 'Deactivate'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    await ApiService.putData(
      '/branches/$id',
      {'is_active': false},
      token: token,
    );

    if (!mounted) return;

_message(
  deleteAction
      ? 'Branch deleted (deactivated) successfully.'
      : 'Branch deactivated successfully.',
);
    await loadBranches();
  } catch (e) {
    if (!mounted) return;
    _message(e.toString(), error: true);
  }
}


  Widget _summaryCard(
    String title,
    String value,
    IconData icon,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: golden),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: primary),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: primary,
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

  Widget _branchCard(Map<String, dynamic> branch) {
    final name = branch['name']?.toString() ?? 'Unknown Branch';
    final code = branch['code']?.toString() ?? '';
    final description = branch['description']?.toString() ?? '';

    final programName = _programNameForBranch(branch);

    final isActive = branch['is_active'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: golden.withValues(alpha: 0.8),
        ),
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
              const CircleAvatar(
                backgroundColor: lightYellow,
                child: Icon(
                  Icons.account_tree_outlined,
                  color: primary,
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
                    if (code.isNotEmpty)
                      Text(
                        'Code: $code',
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
                    color:
                        isActive ? Colors.green.shade800 : Colors.red.shade700,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.school_outlined,
                color: primary,
                size: 17,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  programName,
                  style: const TextStyle(
                    color: textColor,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 7),
            Text(
              description,
              style: const TextStyle(
                color: textColor,
                fontSize: 12,
              ),
            ),
          ],
          const Divider(height: 24),
          Row(
            children: [
              TextButton.icon(
  onPressed: () => _showBranchForm(branch: branch),
  icon: const Icon(Icons.edit_outlined, size: 18),
  label: const Text('Edit'),
  style: TextButton.styleFrom(
    foregroundColor: primary,
  ),
),

TextButton.icon(
  onPressed: () => _toggleBranchStatus(
  branch,
  deleteAction: true,
),
  icon: const Icon(
    Icons.delete_outline,
    size: 18,
    color: Colors.red,
  ),
  label: const Text(
    'Delete',
    style: TextStyle(color: Colors.red),
  ),
),

const Spacer(),
              TextButton.icon(
                onPressed: () => _toggleBranchStatus(branch),
                icon: Icon(
                  isActive
                      ? Icons.pause_circle_outline
                      : Icons.check_circle_outline,
                  size: 18,
                ),
                label: Text(
                  isActive ? 'Deactivate' : 'Activate',
                ),
                style: TextButton.styleFrom(
                  foregroundColor:
                      isActive ? Colors.red.shade700 : Colors.green.shade800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: primary),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.red,
              size: 45,
            ),
            const SizedBox(height: 10),
            Text(
              errorMessage!,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: loadBranches,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final visibleBranches = filteredBranches;

    final activeCount =
        visibleBranches.where((branch) => branch['is_active'] == true).length;

    final inactiveCount = visibleBranches.length - activeCount;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: DropdownButtonFormField<int?>(
            initialValue: selectedProgramFilterId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Filter by Program',
              prefixIcon: Icon(Icons.filter_list),
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('All Programs'),
              ),
              ...programs.map((program) {
                final id = (program['id'] as num).toInt();
                final name = program['name']?.toString() ?? 'Program';
                final active = program['is_active'] == true;

                return DropdownMenuItem<int?>(
                  value: id,
                  child: Text(active ? name : ' (Inactive)'),
                );
              }),
            ],
            onChanged: (value) {
              setState(() {
                selectedProgramFilterId = value;
              });
            },
          ),
        ),
        Row(
          children: [
            _summaryCard(
              'Total',
              visibleBranches.length.toString(),
              Icons.account_tree,
            ),
            const SizedBox(width: 9),
            _summaryCard(
              'Active',
              activeCount.toString(),
              Icons.check_circle_outline,
            ),
            const SizedBox(width: 9),
            _summaryCard(
              'Inactive',
              inactiveCount.toString(),
              Icons.pause_circle_outline,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: visibleBranches.isEmpty
              ? const Center(
                  child: Text('No branches available.'),
                )
              : RefreshIndicator(
                  onRefresh: loadBranches,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: visibleBranches.length,
                    itemBuilder: (context, index) {
                      return _branchCard(visibleBranches[index]);
                    },
                  ),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Branch Management',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: isLoading ? null : loadBranches,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isLoading || programs.isEmpty
                    ? null
                    : () => _showBranchForm(),
                icon: const Icon(Icons.add),
                label: const Text('Add New Branch'),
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
            const SizedBox(height: 16),
            Expanded(child: _buildContent()),
          ],
        ),
      ),
    );
  }
}
