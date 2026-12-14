
import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../services/api_service.dart';

class VivaQuestionsScreen extends StatefulWidget {
  final UserModel user;

  const VivaQuestionsScreen({
    super.key,
    required this.user,
  });

  @override
  State<VivaQuestionsScreen> createState() =>
      _VivaQuestionsScreenState();
}

class _VivaQuestionsScreenState
    extends State<VivaQuestionsScreen> {
  List<dynamic> questions = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadQuestions();
  }

  Future<void> loadQuestions() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final result = await ApiService.getData(
        '/viva/',
        token: widget.user.token ?? '',
      );

      if (!mounted) return;

      setState(() {
        questions = result is List ? result : [];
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
      appBar: AppBar(
        title: const Text('Viva Questions'),
        backgroundColor: const Color(0xFF123B70),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadQuestions,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Error: $errorMessage',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : questions.isEmpty
                  ? const Center(
                      child: Text(
                        'No Viva Questions Available',
                        style: TextStyle(fontSize: 17),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: questions.length,
                      itemBuilder: (context, index) {
                        final item = questions[index];

                        return Card(
                          elevation: 3,
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ExpansionTile(
                            leading: const Icon(
                              Icons.quiz,
                              color: Color(0xFF123B70),
                              size: 30,
                            ),
                            title: Text(
                              item['question']?.toString() ??
                                  'Question unavailable',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              'Subject: ${item['subject_name'] ?? 'Not specified'}',
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    'Answer:\n${item['answer'] ?? 'Answer not available'}',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
    );
  }
}
