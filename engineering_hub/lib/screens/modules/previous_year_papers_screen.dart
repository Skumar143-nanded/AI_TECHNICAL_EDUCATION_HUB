
import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../services/api_service.dart';

class PreviousYearPapersScreen extends StatefulWidget {
  final UserModel user;

  const PreviousYearPapersScreen({
    super.key,
    required this.user,
  });

  @override
  State<PreviousYearPapersScreen> createState() =>
      _PreviousYearPapersScreenState();
}

class _PreviousYearPapersScreenState
    extends State<PreviousYearPapersScreen> {
  List<dynamic> papers = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadPapers();
  }

  Future<void> loadPapers() async {
    try {
      final result = await ApiService.getData(
        '/exams/papers',
        token: widget.user.token ?? '',
      );

      if (!mounted) return;

      setState(() {
        papers = result is List ? result : [];
        isLoading = false;
        errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Previous Year Papers'),
        backgroundColor: const Color(0xFF123B70),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadPapers,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(child: Text(errorMessage!))
              : papers.isEmpty
                  ? const Center(
                      child: Text('No Previous Year Papers Available'),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: papers.length,
                      itemBuilder: (context, index) {
                        final paper = papers[index];

                        return Card(
                          child: ListTile(
                            leading: const Icon(
                              Icons.picture_as_pdf,
                              color: Colors.red,
                            ),
                            title: Text(
                              paper['title'] ?? 'Question Paper',
                            ),
                            subtitle: Text(
                              '${paper['university'] ?? ''} | '
                              '${paper['year'] ?? ''} | '
                              '${paper['subject_name'] ?? ''}',
                            ),
                            trailing: const Icon(Icons.arrow_forward_ios),
                          ),
                        );
                      },
                    ),
    );
  }
}
