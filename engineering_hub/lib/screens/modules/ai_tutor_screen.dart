
import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../services/api_service.dart';

class AiTutorScreen extends StatefulWidget {
  final UserModel user;

  const AiTutorScreen({
    super.key,
    required this.user,
  });

  @override
  State<AiTutorScreen> createState() => _AiTutorScreenState();
}

class _AiTutorScreenState extends State<AiTutorScreen> {
  final TextEditingController questionController =
      TextEditingController();

  List<dynamic> messages = [];
  bool isLoading = false;

  @override
  void dispose() {
    questionController.dispose();
    super.dispose();
  }

  Future<void> askQuestion() async {
    final question = questionController.text.trim();

    if (question.isEmpty || isLoading) return;

    setState(() {
      messages.add({
        'question': question,
        'answer': null,
      });
      isLoading = true;
    });

    questionController.clear();

    try {
      final result = await ApiService.postData(
        '/tutor/ask',
        {'question': question},
        token: widget.user.token ?? '',
      );

      if (!mounted) return;

      setState(() {
        messages[messages.length - 1]['answer'] =
            result['answer'] ?? 'No answer received';
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        messages[messages.length - 1]['answer'] =
            'Error: $e';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Engineering Tutor'),
        backgroundColor: const Color(0xFF123B70),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Expanded(
            child: messages.isEmpty
                ? const Center(
                    child: Text(
                      'Ask your Engineering Question!',
                      style: TextStyle(fontSize: 18),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final item = messages[index];

                      return Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.stretch,
                        children: [
                          Card(
                            color: Colors.blue.shade50,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                'You: ${item['question']}',
                              ),
                            ),
                          ),
                          Card(
                            color: Colors.green.shade50,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                'AI Tutor: ${item['answer'] ?? 'Thinking...'}',
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: questionController,
                    decoration: const InputDecoration(
                      hintText: 'Ask your question...',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => askQuestion(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: isLoading ? null : askQuestion,
                  icon: const Icon(
                    Icons.send,
                    color: Color(0xFF123B70),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
