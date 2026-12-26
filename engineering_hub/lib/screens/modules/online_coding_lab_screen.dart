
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

    final stdinController = TextEditingController();

    const languages = <String, String>{
      'c': 'C',
      'cpp': 'C++',
      'java': 'Java',
      'javascript': 'JavaScript',
      'python': 'Python',
      'csharp': 'C#',
      'php': 'PHP',
      'sql': 'SQL',
      'go': 'Go',
      'kotlin': 'Kotlin',
      'typescript': 'TypeScript',
      'ruby': 'Ruby',
    };

    String normalizeLanguage(dynamic raw) {
      final value = (raw ?? 'Python')
          .toString()
          .trim()
          .toLowerCase();

      switch (value) {
        case 'c++':
          return 'cpp';
        case 'c#':
          return 'csharp';
        case 'js':
          return 'javascript';
        case 'py':
          return 'python';
        case 'ts':
          return 'typescript';
        default:
          return languages.containsKey(value) ? value : 'python';
      }
    }

    String selectedLanguage =
        normalizeLanguage(exercise['language']);

    bool isRunning = false;
    Map<String, dynamic>? runResult;
    String? runError;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFFCF2),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                left: 16,
                right: 16,
                top: 20,
              ),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.85,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 45,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade400,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      Text(
                        exercise['title'] ?? 'Coding Exercise',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF123B70),
                        ),
                      ),

                      const SizedBox(height: 16),

                      const Text(
                        'Programming Language',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),

                     DropdownButtonFormField<String>(
  initialValue: selectedLanguage,
                        isExpanded: true,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items: languages.entries.map((entry) {
                          return DropdownMenuItem<String>(
                            value: entry.key,
                            child: Text(entry.value),
                          );
                        }).toList(),
                        onChanged: isRunning
                            ? null
                            : (value) {
                                if (value == null) return;
                                setSheetState(() {
                                  selectedLanguage = value;
                                  runResult = null;
                                  runError = null;
                                });
                              },
                      ),

                      const SizedBox(height: 18),

                      const Text(
                        'Problem Statement',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),

                      Text(
                        exercise['description'] ??
                            exercise['problem_statement'] ??
                            'No problem statement available.',
                        style: const TextStyle(fontSize: 14),
                      ),

                      const SizedBox(height: 16),

                      if ((exercise['sample_input'] ?? '')
                          .toString()
                          .isNotEmpty) ...[
                        const Text(
                          'Sample Input',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        SelectableText(
                          exercise['sample_input'].toString(),
                        ),
                        const SizedBox(height: 12),
                      ],

                      if ((exercise['sample_output'] ?? '')
                          .toString()
                          .isNotEmpty) ...[
                        const Text(
                          'Sample Output',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        SelectableText(
                          exercise['sample_output'].toString(),
                        ),
                        const SizedBox(height: 16),
                      ],

                      const Divider(),

                      const Text(
                        'Custom Input (stdin)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),

                      TextField(
                        controller: stdinController,
                        minLines: 2,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText: 'Enter your input here...',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      const Text(
                        'Write Your Code',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),

                      TextField(
                        controller: codeController,
                        minLines: 10,
                        maxLines: 18,
                        keyboardType: TextInputType.multiline,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Write your program here...',
                          filled: true,
                          fillColor: Colors.white,
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: isRunning
                              ? null
                              : () async {
                                  if (codeController.text.trim().isEmpty) {
                                    ScaffoldMessenger.of(sheetContext)
                                        .showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Please write your code first',
                                        ),
                                      ),
                                    );
                                    return;
                                  }

                                  setSheetState(() {
                                    isRunning = true;
                                    runResult = null;
                                    runError = null;
                                  });

                                  try {
                                    final response =
                                        await ApiService.postData(
                                      '/coding/run',
                                      {
                                        'source_code':
                                            codeController.text,
                                        'language': selectedLanguage,
                                        'stdin': stdinController.text,
                                      },
                                      token: widget.user.token ?? '',
                                    );

                                    if (!sheetContext.mounted) return;

                                    final rawResult =
                                        response is Map
                                            ? response['result']
                                            : null;

                                    setSheetState(() {
                                      if (rawResult is Map) {
                                        runResult =
                                            Map<String, dynamic>.from(
                                          rawResult,
                                        );
                                      } else {
                                        runError =
                                            'Unexpected response from server.';
                                      }
                                      isRunning = false;
                                    });
                                  } catch (e) {
                                    if (!sheetContext.mounted) return;

                                    setSheetState(() {
                                      runError = e.toString();
                                      isRunning = false;
                                    });
                                  }
                                },
                          icon: isRunning
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.play_arrow),
                          label: Text(
                            isRunning ? 'Running...' : 'Run Code',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF187447),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.all(14),
                          ),
                        ),
                      ),

                      if (runError != null) ...[
                        const SizedBox(height: 16),
                        _outputPanel(
                          'Execution Error',
                          runError!,
                          Colors.red.shade50,
                          Colors.red,
                        ),
                      ],

                      if (runResult != null) ...[
                        const SizedBox(height: 16),
                        _outputPanel(
                          'Execution Status: ${runResult!['status'] ?? 'Unknown'}',
                          (runResult!['stdout'] ?? 'No output').toString(),
                          Colors.green.shade50,
                          Colors.green.shade800,
                        ),

                        if ((runResult!['stderr'] ?? '')
                            .toString()
                            .isNotEmpty)
                          _outputPanel(
                            'Runtime Error',
                            runResult!['stderr'].toString(),
                            Colors.red.shade50,
                            Colors.red,
                          ),

                        if ((runResult!['compile_output'] ?? '')
                            .toString()
                            .isNotEmpty)
                          _outputPanel(
                            'Compilation Error',
                            runResult!['compile_output'].toString(),
                            Colors.red.shade50,
                            Colors.red,
                          ),

                        if ((runResult!['message'] ?? '')
                            .toString()
                            .isNotEmpty)
                          _outputPanel(
                            'Message',
                            runResult!['message'].toString(),
                            Colors.orange.shade50,
                            Colors.orange.shade900,
                          ),

                        const SizedBox(height: 8),
                        Text(
                          'Execution Time: ${runResult!['time'] ?? '-'} s',
                        ),
                        Text(
                          'Memory Used: ${runResult!['memory'] ?? '-'} KB',
                        ),
                      ],

                      const SizedBox(height: 18),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: isSubmitting || isRunning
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
                            backgroundColor: const Color(0xFF123B70),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.all(14),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      stdinController.dispose();
    });
  }

  Widget _outputPanel(
    String title,
    String content,
    Color backgroundColor,
    Color titleColor,
  ) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: titleColor.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 8),
          SelectableText(
            content,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 13,
            ),
          ),
        ],
      ),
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
