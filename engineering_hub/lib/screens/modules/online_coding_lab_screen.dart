
import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/api_service.dart';

class OnlineCodingLabScreen extends StatefulWidget {
  final UserModel user;

  const OnlineCodingLabScreen({
    super.key,
    required this.user,
  });

  @override
  State<OnlineCodingLabScreen> createState() =>
      _OnlineCodingLabScreenState();
}

class _OnlineCodingLabScreenState
    extends State<OnlineCodingLabScreen> {
  List<dynamic> exercises = [];

  bool isLoading = true;
  bool isSubmitting = false;
  String? errorMessage;

  final TextEditingController codeController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    loadExercises();
  }

  @override
  void dispose() {
    codeController.dispose();
    super.dispose();
  }

  Future<void> loadExercises() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await ApiService.getData(
        '/coding/exercises',
        token: widget.user.token ?? '',
      );

      if (response is List) {
        exercises = response;
      } else {
        exercises = [];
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

  Future<void> submitCode(dynamic exercise) async {
    final sourceCode = codeController.text.trim();

    if (sourceCode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please write your code first'),
        ),
      );
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      final response = await ApiService.postData(
        '/coding/submit',
        {
          'exercise_id': exercise['id'],
          'source_code': sourceCode,
        },
        token: widget.user.token ?? '',
      );

      codeController.clear();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response['message'] ??
                'Code submitted successfully',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  void openExercise(dynamic exercise) {
    codeController.clear();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 20,
                bottom:
                    MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      exercise['title'] ?? 'Coding Exercise',
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Language: ${exercise['language'] ?? 'Python'}',
                    ),
                    const SizedBox(height: 15),
                    const Text(
                      'Problem Statement',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF123B70),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      exercise['problem_statement'] ?? '',
                    ),
                    const SizedBox(height: 12),
                    if (exercise['sample_input'] != null) ...[
                      const Text(
                        'Sample Input',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(exercise['sample_input'].toString()),
                    ],
                    const SizedBox(height: 10),
                    if (exercise['sample_output'] != null) ...[
                      const Text(
                        'Sample Output',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(exercise['sample_output'].toString()),
                    ],
                    const SizedBox(height: 16),
                    const Text(
                      'Write Your Code',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF123B70),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: codeController,
                      minLines: 8,
                      maxLines: 15,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Write your program here...',
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 15),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                await submitCode(exercise);

                                if (mounted &&
                                    !isSubmitting &&
                                    sheetContext.mounted) {
                                  Navigator.pop(sheetContext);
                                }
                              },
                        icon: const Icon(Icons.send),
                        label: Text(
                          isSubmitting
                              ? 'Submitting...'
                              : 'Submit Code',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              const Color(0xFF123B70),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.all(14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Online Coding Lab'),
        backgroundColor: const Color(0xFF123B70),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadExercises,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(errorMessage!),
                      ElevatedButton(
                        onPressed: loadExercises,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : exercises.isEmpty
                  ? const Center(
                      child: Text(
                        'No Coding Exercises Available',
                        style: TextStyle(fontSize: 18),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: loadExercises,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: exercises.length,
                        itemBuilder: (context, index) {
                          final exercise = exercises[index];

                          return Card(
                            elevation: 3,
                            margin: const EdgeInsets.only(
                              bottom: 12,
                            ),
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor:
                                    Color(0xFF123B70),
                                child: Icon(
                                  Icons.code,
                                  color: Colors.white,
                                ),
                              ),
                              title: Text(
                                exercise['title'] ??
                                    'Coding Exercise',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                'Language: ${exercise['language'] ?? 'Python'}',
                              ),
                              trailing: const Icon(
                                Icons.arrow_forward_ios,
                                size: 16,
                              ),
                              onTap: () {
                                openExercise(exercise);
                              },
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
