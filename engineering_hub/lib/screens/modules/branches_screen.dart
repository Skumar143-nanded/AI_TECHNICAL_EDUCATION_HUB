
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
  static const Color primaryColor = Color(0xFF123B70);

  bool isLoading = true;
  String? errorMessage;

  List<dynamic> branches = [];

  @override
  void initState() {
    super.initState();
    loadBranches();
  }

  Future<void> loadBranches() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final result = await ApiService.getData(
        '/branches/',
        token: widget.user.token ?? '',
      );

      if (!mounted) return;

      setState(() {
        branches = result is List ? result : [];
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
        title: const Text('Engineering Branches'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadBranches,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 50,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 15),
                        ElevatedButton(
                          onPressed: loadBranches,
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : branches.isEmpty
                  ? const Center(
                      child: Text(
                        'No Engineering Branches Available',
                        style: TextStyle(fontSize: 17),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: branches.length,
                      itemBuilder: (context, index) {
                        final branch = branches[index];

                        final name =
                            (branch['name'] ?? 'Unknown Branch')
                                .toString();

                        final code =
                            (branch['code'] ?? '').toString();

                        final description =
                            (branch['description'] ?? '')
                                .toString();

                        return Card(
                          elevation: 3,
                          margin: const EdgeInsets.only(
                            bottom: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            contentPadding:
                                const EdgeInsets.all(14),
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFFE2EAF5),
                              child: Icon(
                                Icons.account_tree,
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
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                if (code.isNotEmpty)
                                  Text('Code: $code'),
                                if (description.isNotEmpty)
                                  Text(description),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
