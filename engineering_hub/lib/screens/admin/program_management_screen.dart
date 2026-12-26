import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/api_service.dart';

class ProgramManagementScreen extends StatefulWidget {
  final UserModel user;

  const ProgramManagementScreen({
    super.key,
    required this.user,
  });

  @override
  State<ProgramManagementScreen> createState() =>
      _ProgramManagementScreenState();
}

class _ProgramManagementScreenState extends State<ProgramManagementScreen> {
  static const Color navy = Color(0xFF123B70);
  static const Color gold = Color(0xFFE8C779);
  static const Color cream = Color(0xFFFFF8E8);

  List<dynamic> programs = [];
  bool isLoading = true;
  String? errorMessage;

  String get token => widget.user.token ?? '';

  @override
  void initState() {
    super.initState();
    loadPrograms();
  }

  Future<void> loadPrograms() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await ApiService.getData(
        '/programs/admin/all',
        token: token,
      );

      if (!mounted) return;

      setState(() {
        programs = response is List ? response : [];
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

  Future<void> saveProgram({
    int? id,
    required String name,
    required String code,
    required String description,
  }) async {
    final data = {
      'name': name.trim(),
      'code': code.trim().toUpperCase(),
      'description': description.trim(),
    };

    try {
      if (id == null) {
        await ApiService.postData(
          '/programs/',
          data,
          token: token,
        );
      } else {
        await ApiService.putData(
          '/programs/$id',
          data,
          token: token,
        );
      }

      if (!mounted) return;

      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            id == null
                ? 'Program added successfully'
                : 'Program updated successfully',
          ),
        ),
      );

      await loadPrograms();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }


  Future<void> changeStatus(
    Map<String, dynamic> program,
    bool active,
  ) async {
    final id = program['id'];

    if (active) {
      await _updateProgramStatus(id, true);
      return;
    }

    try {
      final response = await ApiService.getData(
        '/programs/admin/$id/dependencies',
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
            title: const Text('Delete Program?'),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Program: ${program['name']}'),
                  const SizedBox(height: 12),
                  Text('Total Branches: ${dependencies['branches'] ?? 0}'),
                  Text(
                    'Active Branches: ${dependencies['active_branches'] ?? 0}',
                  ),
                  Text('Courses: ${dependencies['courses'] ?? 0}'),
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
                    'No academic records will be deleted.',
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: canDeactivate
                    ? () => Navigator.pop(dialogContext, true)
                    : null,
                child: const Text('Delete Program'),
              ),
            ],
          );
        },
      );

      if (confirmed == true) {
        await _updateProgramStatus(id, false);
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _updateProgramStatus(int id, bool active) async {
    try {
      await ApiService.putData(
        '/programs/$id',
        {'is_active': active},
        token: token,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            active
                ? 'Program activated successfully'
                : 'Program deactivated successfully',
          ),
        ),
      );

      await loadPrograms();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }


  void showProgramDialog({Map<String, dynamic>? program}) {
    final isEdit = program != null;

    final nameController = TextEditingController(
      text: program?['name']?.toString() ?? '',
    );
    final codeController = TextEditingController(
      text: program?['code']?.toString() ?? '',
    );
    final descriptionController = TextEditingController(
      text: program?['description']?.toString() ?? '',
    );

    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFFFFFDF7),
          title: Text(
            isEdit ? 'Edit Program' : 'Add New Program',
            style: const TextStyle(
              color: navy,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SizedBox(
            width: 430,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Program Name',
                        hintText: 'e.g. Polytechnic',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter program name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: codeController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Program Code',
                        hintText: 'e.g. POLY',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter program code';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: descriptionController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Description (Optional)',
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
                backgroundColor: navy,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                if (!formKey.currentState!.validate()) return;

                saveProgram(
                  id: program?['id'] as int?,
                  name: nameController.text,
                  code: codeController.text,
                  description: descriptionController.text,
                );
              },
              child: Text(isEdit ? 'Update' : 'Save'),
            ),
          ],
        );
      },
    );
  }

  Widget buildProgramCard(Map<String, dynamic> program) {
    final id = program['id'];
    final name = program['name']?.toString() ?? '';
    final code = program['code']?.toString() ?? '';
    final description = program['description']?.toString() ?? '';
    final active = program['is_active'] == true || program['is_active'] == 1;

    return Card(
      color: const Color(0xFFFFFDF7),
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: gold.withValues(alpha: 0.7)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cream,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.school_outlined,
                    color: navy,
                    size: 28,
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
                          color: navy,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Code: $code  |  ID: $id',
                        style: const TextStyle(
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                Chip(
                  label: Text(active ? 'Active' : 'Inactive'),
                  backgroundColor:
                      active ? Colors.green.shade100 : Colors.grey.shade300,
                  labelStyle: TextStyle(
                    color: active ? Colors.green.shade800 : Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(description),
            ],
            const Divider(height: 24),
            Row(
              children: [
                TextButton.icon(
  onPressed: () => showProgramDialog(
    program: program,
  ),
  icon: const Icon(Icons.edit_outlined),
  label: const Text('Edit'),
),

  TextButton.icon(
    onPressed: () => changeStatus(program, false),
    icon: const Icon(
      Icons.delete_outline,
      color: Colors.red,
    ),
    label: const Text(
      'Delete',
      style: TextStyle(color: Colors.red),
    ),
  ),

const Spacer(),
                Switch(
                  value: active,
                  activeThumbColor: navy,
                  onChanged: (value) => changeStatus(program, value),
                ),
                Text(
                  active ? 'Active' : 'Inactive',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = programs.where((p) {
      return p['is_active'] == true || p['is_active'] == 1;
    }).length;

    return Container(
      color: cream,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: navy,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(18),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Program Management',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Manage Engineering, Polytechnic, BCA, MCA and future programs.',
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _summary('Total', programs.length),
                    const SizedBox(width: 12),
                    _summary('Active', activeCount),
                    const Spacer(),
                    ElevatedButton.icon(
                      onPressed: () => showProgramDialog(),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Program'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: gold,
                        foregroundColor: navy,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : errorMessage != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(errorMessage!),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: loadPrograms,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: loadPrograms,
                        child: programs.isEmpty
                            ? ListView(
                                children: const [
                                  SizedBox(height: 100),
                                  Center(
                                    child: Text(
                                      'No programs found. Add your first program.',
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(16),
                                itemCount: programs.length,
                                itemBuilder: (context, index) {
                                  return buildProgramCard(
                                    Map<String, dynamic>.from(
                                      programs[index] as Map,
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

  Widget _summary(String label, int count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$count',
          style: const TextStyle(
            color: gold,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70),
        ),
      ],
    );
  }
}
