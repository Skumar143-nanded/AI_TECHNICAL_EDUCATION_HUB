import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../services/api_service.dart';

class McqExamScreen extends StatefulWidget {
  final UserModel user;

  const McqExamScreen({
    super.key,
    required this.user,
  });

  @override
  State<McqExamScreen> createState() => _McqExamScreenState();
}

class _McqExamScreenState extends State<McqExamScreen> {
  List<dynamic> questions = [];
  final Map<int, String> selectedAnswers = {};

  bool isLoading = true;
  bool isSubmitting = false;
  String? errorMessage;
  Map<String, dynamic>? examResult;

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
      final response = await ApiService.getData(
        '/exams/questions',
        token: widget.user.token ?? '',
      );

      if (response is List) {
        questions = response;
      } else {
        questions = [];
      }
    } catch (e) {
      errorMessage = e.toString();
    }

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> submitExam() async {
    if (selectedAnswers.length != questions.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please answer all questions'),
        ),
      );
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      final answers = selectedAnswers.entries.map((entry) {
        return {
          'question_id': entry.key,
          'answer': entry.value,
        };
      }).toList();

      final response = await ApiService.postData(
        '/exams/submit',
        {
          'exam_name': 'MCQ Test',
          'answers': answers,
        },
        token: widget.user.token ?? '',
      );

      if (mounted) {
        setState(() {
          examResult = Map<String, dynamic>.from(response);
          isSubmitting = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MCQ & University Exam'),
        backgroundColor: const Color(0xFF123B70),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: loadQuestions,
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(errorMessage!),
                      ElevatedButton(
                        onPressed: loadQuestions,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : examResult != null
                  ? Center(
                      child: Card(
                        margin: const EdgeInsets.all(20),
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.emoji_events,
                                size: 65,
                                color: Colors.orange,
                              ),
                              const Text(
                                'Exam Result',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Correct Answers: ${examResult!['correct_answers']}',
                              ),
                              Text(
                                'Total Questions: ${examResult!['total_questions']}',
                              ),
                              Text(
                                'Marks: ${examResult!['obtained_marks']} / ${examResult!['total_marks']}',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 20),
                              ElevatedButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                },
                                child: const Text('Back to Dashboard'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : questions.isEmpty
                      ? const Center(
                          child: Text(
                            'No MCQ Questions Available',
                            style: TextStyle(fontSize: 18),
                          ),
                        )
                      : Column(
                          children: [
                            Expanded(
                              child: ListView.builder(
                                padding: const EdgeInsets.all(12),
                                itemCount: questions.length,
                                itemBuilder: (context, index) {
                                  final question = questions[index];
                                  final int questionId = question['id'];

                                  final options = {
                                    'A': question['option_a'],
                                    'B': question['option_b'],
                                    'C': question['option_c'],
                                    'D': question['option_d'],
                                  };

                                  return Card(
                                    elevation: 3,
                                    margin: const EdgeInsets.only(
                                      bottom: 14,
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Question ${index + 1}',
                                            style: const TextStyle(
                                              color: Color(0xFF123B70),
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            question['question'] ?? '',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          if (question['subject_name'] != null)
                                            Text(
                                              'Subject: ${question['subject_name']}',
                                            ),
                                          const SizedBox(height: 10),
                                          RadioGroup<String>(
                                            groupValue:
                                                selectedAnswers[questionId],
                                            onChanged: (value) {
                                              if (examResult != null ||
                                                  value == null) {
                                                return;
                                              }

                                              setState(() {
                                                selectedAnswers[questionId] =
                                                    value;
                                              });
                                            },
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children:
                                                  options.entries.map((option) {
                                                return RadioListTile<String>(
                                                  value: option.key,
                                                  title: Text(
                                                    '${option.key}. ${option.value ?? ''}',
                                                  ),
                                                  activeColor:
                                                      const Color(0xFF123B70),
                                                  enabled: examResult == null,
                                                );
                                              }).toList(),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: isSubmitting ? null : submitExam,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF123B70),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.all(15),
                                  ),
                                  child: isSubmitting
                                      ? const CircularProgressIndicator(
                                          color: Colors.white,
                                        )
                                      : const Text('Submit Exam'),
                                ),
                              ),
                            ),
                          ],
                        ),
    );
  }
}
