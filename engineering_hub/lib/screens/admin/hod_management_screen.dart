import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../models/user_model.dart';

class HodManagementScreen extends StatefulWidget {
  final UserModel user;

  const HodManagementScreen({
    super.key,
    required this.user,
  });

  @override
  State<HodManagementScreen> createState() => _HodManagementScreenState();
}

class _HodManagementScreenState extends State<HodManagementScreen> {
  static const Color background = Color(0xFFFFF3E8);
  static const Color lightOrange = Color(0xFFFFE0C2);
  static const Color primary = Color(0xFFE98236);
  static const Color darkOrange = Color(0xFFB85C18);
  static const Color textColor = Color(0xFF493629);

  List<Map<String, dynamic>> hods = [];
  List<Map<String, dynamic>> branches = [];

  bool isLoading = true;
  String? errorMessage;
  bool isSaving = false;

  String get token => widget.user.token ?? '';

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final results = await Future.wait([
        ApiService.getData('/admin/hods', token: token),
        ApiService.getData('/branches/', token: token),
      ]);

      final hodResponse = results[0];
      final branchResponse = results[1];

      if (hodResponse is! List || branchResponse is! List) {
        throw Exception('Invalid HOD or Branch response');
      }

      if (!mounted) return;

      setState(() {
        hods = hodResponse
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();

        branches = branchResponse
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();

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

  void showMessage(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red.shade700 : darkOrange,
      ),
    );
  }

  Future<void> createHod() async {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final mobileController = TextEditingController();
    final passwordController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Create New HOD'),
          content: SizedBox(
            width: 430,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _dialogField(
                      nameController,
                      'Full Name',
                      Icons.person_outline,
                    ),
                    const SizedBox(height: 12),
                    _dialogField(
                      emailController,
                      'Email Address',
                      Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 12),
                    _dialogField(
                      mobileController,
                      'Mobile Number (Optional)',
                      Icons.phone_outlined,
                      requiredField: false,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 12),
                    _dialogField(
                      passwordController,
                      'Password (Minimum 8 characters)',
                      Icons.lock_outline,
                      obscureText: true,
                      minLength: 8,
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
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                if (!formKey.currentState!.validate()) return;

                Navigator.pop(dialogContext, {
                  'full_name': nameController.text.trim(),
                  'email': emailController.text.trim(),
                  'mobile': mobileController.text.trim(),
                  'password': passwordController.text,
                });
              },
              child: const Text('Create HOD'),
            ),
          ],
        );
      },
    );

    nameController.dispose();
    emailController.dispose();
    mobileController.dispose();
    passwordController.dispose();

    if (result == null) return;

    setState(() => isSaving = true);

    try {
      final payload = <String, dynamic>{
        'full_name': result['full_name'],
        'email': result['email'],
        'password': result['password'],
        if ((result['mobile'] as String).isNotEmpty) 'mobile': result['mobile'],
      };

      await ApiService.postData(
        '/admin/hods',
        payload,
        token: token,
      );

      showMessage('HOD created successfully');
      await loadData();
    } catch (e) {
      showMessage(e.toString(), error: true);
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  Future<void> assignBranch(Map<String, dynamic> hod) async {
    final hodId = int.tryParse(hod['hod_id'].toString());
    if (hodId == null) {
      showMessage('Invalid HOD ID', error: true);
      return;
    }

    final currentBranchId = hod['branch_id'] == null
        ? null
        : int.tryParse(hod['branch_id'].toString());

    final occupiedBranchIds = hods
        .where((item) => item['hod_id'].toString() != hodId.toString())
        .map((item) => int.tryParse(item['branch_id']?.toString() ?? ''))
        .whereType<int>()
        .toSet();

    final availableBranches = branches.where((branch) {
      final id = int.tryParse(branch['id'].toString());
      return id != null &&
          (!occupiedBranchIds.contains(id) || id == currentBranchId);
    }).toList();

    if (availableBranches.isEmpty) {
      showMessage('No available branches for assignment', error: true);
      return;
    }

    int? selectedBranchId = currentBranchId;

    final selected = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Assign Branch to ${hod['name']}'),
              content: SizedBox(
                width: 400,
                child: DropdownButtonFormField<int>(
                  initialValue: selectedBranchId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Select Branch',
                    border: OutlineInputBorder(),
                  ),
                  hint: const Text('Choose a branch'),
                  items: availableBranches.map((branch) {
                    final id = int.parse(branch['id'].toString());
                    return DropdownMenuItem<int>(
                      value: id,
                      child: Text(branch['name'].toString()),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() => selectedBranchId = value);
                  },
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
                    foregroundColor: Colors.white,
                  ),
                  onPressed: selectedBranchId == null
                      ? null
                      : () => Navigator.pop(
                            dialogContext,
                            selectedBranchId,
                          ),
                  child: const Text('Assign Branch'),
                ),
              ],
            );
          },
        );
      },
    );

    if (selected == null) return;

    setState(() => isSaving = true);

    try {
      await ApiService.putData(
        '/admin/hods/$hodId/branch',
        {'branch_id': selected},
        token: token,
      );

      showMessage('Branch assigned successfully');
      await loadData();
    } catch (e) {
      showMessage(e.toString(), error: true);
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  Future<void> changeStatus(Map<String, dynamic> hod) async {
    final hodId = int.tryParse(hod['hod_id'].toString());
    if (hodId == null) return;

    final currentlyActive = hod['is_active'] == true;
    final newStatus = !currentlyActive;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(newStatus ? 'Activate HOD?' : 'Deactivate HOD?'),
        content: Text(
          newStatus
              ? 'Do you want to activate ${hod['name']}?'
              : 'Do you want to deactivate ${hod['name']}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: newStatus ? Colors.green : Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(newStatus ? 'Activate' : 'Deactivate'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => isSaving = true);

    try {
      await ApiService.putData(
        '/admin/users/$hodId/status',
        {'is_active': newStatus},
        token: token,
      );

      showMessage(
        newStatus ? 'HOD activated successfully' : 'HOD deactivated',
      );
      await loadData();
    } catch (e) {
      showMessage(e.toString(), error: true);
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  Widget _dialogField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool requiredField = true,
    bool obscureText = false,
    int minLength = 0,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: darkOrange),
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        final text = value?.trim() ?? '';

        if (requiredField && text.isEmpty) {
          return 'This field is required';
        }

        if (minLength > 0 && (value?.length ?? 0) < minLength) {
          return 'Minimum $minLength characters required';
        }

        if (label == 'Email Address' &&
            !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
          return 'Enter a valid email address';
        }

        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: background,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HOD Management',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Create HOD accounts and manage branch assignments.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: isLoading || isSaving ? null : loadData,
                  icon: const Icon(Icons.refresh, color: darkOrange),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: isSaving ? null : createHod,
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text('Add HOD'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          if (isSaving) const LinearProgressIndicator(color: primary),
          Expanded(child: _buildBody()),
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48, color: darkOrange),
            const SizedBox(height: 12),
            Text(errorMessage!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: loadData,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    if (hods.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.supervisor_account_outlined,
              size: 65,
              color: darkOrange,
            ),
            const SizedBox(height: 12),
            const Text(
              'No HOD accounts found',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: createHod,
              icon: const Icon(Icons.add),
              label: const Text('Create First HOD'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: hods.length,
      itemBuilder: (context, index) {
        final hod = hods[index];
        final active = hod['is_active'] == true;
        final branchName = hod['branch_name']?.toString();

        return Card(
          color: Colors.white,
          elevation: 1,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: lightOrange),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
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
                            hod['name']?.toString() ?? 'HOD',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            hod['email']?.toString() ?? '',
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color:
                            active ? Colors.green.shade50 : Colors.red.shade50,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        active ? 'Active' : 'Inactive',
                        style: TextStyle(
                          color: active
                              ? Colors.green.shade800
                              : Colors.red.shade800,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  children: [
                    const Icon(
                      Icons.phone_outlined,
                      size: 18,
                      color: darkOrange,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hod['mobile']?.toString().isNotEmpty == true
                            ? hod['mobile'].toString()
                            : 'Mobile not provided',
                        style: const TextStyle(color: textColor),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.account_tree_outlined,
                      size: 18,
                      color: darkOrange,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        branchName == null
                            ? 'Branch not assigned'
                            : 'Branch: $branchName',
                        style: TextStyle(
                          color: branchName == null
                              ? Colors.red.shade700
                              : textColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed:
                          isSaving || !active ? null : () => assignBranch(hod),
                      icon: const Icon(Icons.account_tree_outlined),
                      label: Text(
                        branchName == null ? 'Assign Branch' : 'Change Branch',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: isSaving ? null : () => changeStatus(hod),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: active ? Colors.red : Colors.green,
                      ),
                      icon: Icon(
                        active
                            ? Icons.person_off_outlined
                            : Icons.person_outline,
                      ),
                      label: Text(active ? 'Deactivate' : 'Activate'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
