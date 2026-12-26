import 'dart:async';
import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/api_service.dart';

class PracticalManualsScreen extends StatefulWidget {
  final UserModel user;
  final int? subjectId;

  const PracticalManualsScreen({
    super.key,
    required this.user,
    this.subjectId,
  });

  @override
  State<PracticalManualsScreen> createState() =>
      _PracticalManualsScreenState();
}

class _PracticalManualsScreenState
    extends State<PracticalManualsScreen> {
  List<Map<String, dynamic>> practicals = [];
  List<Map<String, dynamic>> subjects = [];

  int? selectedSubjectId;

  bool isLoading = true;
  bool isSubjectsLoading = false;
  bool isSaving = false;

  final Set<int> completedPracticalIds = {};
  final Map<int, int> readingSeconds = {};

  String get token => widget.user.token ?? '';

  bool get isAdmin => widget.user.role.toLowerCase() == 'admin';

  bool get isLecturer =>
      widget.user.role.toLowerCase() == 'lecturer';

  bool get isStudent =>
      widget.user.role.toLowerCase() == 'student';

  bool get canManageContent => isAdmin || isLecturer;

   @override
  void initState() {
    super.initState();

    selectedSubjectId = widget.subjectId;

    if (isStudent) {
      loadReadingStatus();
    }

    // All roles load their own subject list first.
    // Students use /subjects/, lecturers use /lecturer/subjects.
    loadSubjects();
  }


  // ==========================================
  // LOAD ASSIGNED SUBJECTS
  // ==========================================

  Future<void> loadSubjects() async {
    setState(() {
      isSubjectsLoading = true;
    });

    try {
      final response = await ApiService.getData(
        isLecturer ? '/lecturer/subjects' : '/subjects/',
        token: token,
      );

      final List<dynamic> loaded =
          response is List ? response : [];

      final normalized = loaded.map((item) {
        final subject = Map<String, dynamic>.from(item);

        final id = subject['id'] ?? subject['subject_id'];
        final name =
            subject['name'] ?? subject['subject_name'];

        return {
          ...subject,
          'id': id,
          'name': name,
        };
      }).where((subject) {
        return subject['id'] != null &&
            subject['name'] != null &&
            subject['name'].toString().trim().isNotEmpty;
      }).toList();

      if (!mounted) return;

      setState(() {
        subjects = normalized;
        isSubjectsLoading = false;
      });

      if (widget.subjectId != null) {
        await loadPracticals();
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isSubjectsLoading = false;
      });

      showMessage('Unable to load subjects: $e');
    }
  }

Future<void> loadReadingStatus() async {
  try {
    final response = await ApiService.getData(
      '/student-progress/reading/status?module_name=practicals',
      token: token,
    );

    if (response is! Map || !mounted) return;

    final completed = <int>{};
    final completedRaw = response['completed_ids'];

    if (completedRaw is List) {
      for (final id in completedRaw) {
        final parsed = int.tryParse(id.toString());
        if (parsed != null) completed.add(parsed);
      }
    }

    final seconds = <int, int>{};
    final secondsRaw = response['active_seconds'];

    if (secondsRaw is Map) {
      secondsRaw.forEach((key, value) {
        final id = int.tryParse(key.toString());
        final amount = int.tryParse(value.toString());

        if (id != null && amount != null) {
          seconds[id] = amount.clamp(0, 120);
        }
      });
    }

    setState(() {
      completedPracticalIds
        ..clear()
        ..addAll(completed);

      readingSeconds
        ..clear()
        ..addAll(seconds);
    });
  } catch (e) {
    debugPrint('Practical reading status load error: $e');
  }
}

  // ==========================================
  // LOAD PRACTICALS
  // ==========================================

  Future<void> loadPracticals() async {
    if (!isAdmin && selectedSubjectId == null) {
      if (!mounted) return;
      setState(() {
        practicals = [];
        isLoading = false;
      });
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final response = await ApiService.getData(
        '/practicals/',
        token: token,
      );

      final List<dynamic> loaded =
          response is List ? response : [];

      final List<Map<String, dynamic>> filtered = [];

      for (final item in loaded) {
        final practical = Map<String, dynamic>.from(item);

        final rawSubjectId = practical['subject_id'];
        final int? practicalSubjectId =
            rawSubjectId == null
                ? null
                : int.tryParse(rawSubjectId.toString());

        if (selectedSubjectId != null &&
            practicalSubjectId != selectedSubjectId) {
          continue;
        }

        filtered.add(practical);
      }

      if (!mounted) return;

      setState(() {
        practicals = filtered;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      showMessage('Unable to load practicals: $e');
    }
  }

  // ==========================================
  // SELECT SUBJECT
  // ==========================================

  Future<void> selectSubject(int subjectId) async {
    setState(() {
      selectedSubjectId = subjectId;
    });

    await loadPracticals();
  }

  void backToSubjects() {
    setState(() {
      selectedSubjectId = null;
      practicals = [];
    });
  }

  String get selectedSubjectName {
    for (final subject in subjects) {
      if (subject['id'].toString() ==
          selectedSubjectId.toString()) {
        return subject['name'].toString();
      }
    }

    return 'Practical Manuals';
  }

  // ==========================================
  // SUBJECT-WISE MANAGEMENT PERMISSION
  // ==========================================

  bool canManagePractical(
    Map<String, dynamic> practical,
  ) {
    if (isAdmin) return true;

    if (!isLecturer) return false;

    final rawId = practical['subject_id'];

    if (rawId == null) return false;

    final id = int.tryParse(rawId.toString());

    if (id == null) return false;

    return subjects.any(
      (subject) =>
          int.tryParse(subject['id'].toString()) == id,
    );
  }

  // ==========================================
  // ADD / EDIT PRACTICAL FORM
  // ==========================================

  Future<void> showPracticalForm({
    Map<String, dynamic>? practical,
  }) async {
    if (subjects.isEmpty && canManageContent) {
      showMessage('No subjects available.');
      return;
    }

    final isEditing = practical != null;

    final titleController = TextEditingController(
      text: practical?['title']?.toString() ?? '',
    );

    final aimController = TextEditingController(
      text: practical?['aim']?.toString() ?? '',
    );

    final theoryController = TextEditingController(
      text: practical?['theory']?.toString() ?? '',
    );

    final procedureController = TextEditingController(
      text: practical?['procedure']?.toString() ?? '',
    );

    final programController = TextEditingController(
      text: practical?['program_code']?.toString() ?? '',
    );

    final outputController = TextEditingController(
      text: practical?['output_text']?.toString() ?? '',
    );

    final referenceController = TextEditingController(
      text: practical?['syllabus_reference']?.toString() ?? '',
    );

    int? formSubjectId = practical == null
        ? selectedSubjectId
        : int.tryParse(
            practical['subject_id']?.toString() ?? '',
          );

    formSubjectId ??= subjects.isNotEmpty
        ? int.tryParse(subjects.first['id'].toString())
        : null;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                isEditing ? 'Edit Practical' : 'Add Practical',
              ),
              content: SizedBox(
                width: 500,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<int>(
                        initialValue: formSubjectId,
                        decoration: const InputDecoration(
                          labelText: 'Select Subject',
                          border: OutlineInputBorder(),
                        ),
                        items: subjects.map((subject) {
                          final id = int.parse(
                            subject['id'].toString(),
                          );

                          return DropdownMenuItem<int>(
                            value: id,
                            child: Text(
                              subject['name'].toString(),
                            ),
                          );
                        }).toList(),
                        onChanged: selectedSubjectId != null
                            ? null
                            : (value) {
                                setDialogState(() {
                                  formSubjectId = value;
                                });
                              },
                      ),
                      const SizedBox(height: 12),
                      _field(titleController, 'Practical Title'),
                      _field(aimController, 'Aim'),
                      _field(theoryController, 'Theory', maxLines: 3),
                      _field(
                        procedureController,
                        'Procedure',
                        maxLines: 4,
                      ),
                      _field(
                        programController,
                        'Program Code',
                        maxLines: 5,
                      ),
                      _field(
                        outputController,
                        'Expected Output',
                        maxLines: 3,
                      ),
                      _field(
                        referenceController,
                        'Syllabus Reference',
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (titleController.text.trim().isEmpty) {
                            showMessage('Enter practical title');
                            return;
                          }

                          if (formSubjectId == null) {
                            showMessage('Select a subject');
                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                          });

                          final data = {
                            'title': titleController.text.trim(),
                            'subject_id': formSubjectId,
                            'aim': aimController.text.trim(),
                            'theory': theoryController.text.trim(),
                            'procedure':
                                procedureController.text.trim(),
                            'program_code':
                                programController.text.trim(),
                            'output_text':
                                outputController.text.trim(),
                            'syllabus_reference':
                                referenceController.text.trim(),
                          };

                          try {
                            if (isEditing) {
                              final id = practical['id'];

                              await ApiService.putData(
                                '/practicals/$id',
                                data,
                                token: token,
                              );
                            } else {
                              await ApiService.postData(
                                '/practicals/',
                                data,
                                token: token,
                              );
                            }

                            if (!mounted || !dialogContext.mounted) {
  return;
}

Navigator.pop(dialogContext);
                            showMessage(
                              isEditing
                                  ? 'Practical updated successfully'
                                  : 'Practical added successfully',
                            );

                            await loadPracticals();
                          } catch (e) {
                            setDialogState(() {
                              isSaving = false;
                            });

                            showMessage('Operation failed: $e');
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : Text(isEditing ? 'Update' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    aimController.dispose();
    theoryController.dispose();
    procedureController.dispose();
    programController.dispose();
    outputController.dispose();
    referenceController.dispose();
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  // ==========================================
  // DELETE PRACTICAL
  // ==========================================

  Future<void> deletePractical(
    Map<String, dynamic> practical,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Practical'),
          content: Text(
            'Are you sure you want to delete "${practical['title']}"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await ApiService.deleteData(
        '/practicals/${practical['id']}',
        token: token,
      );

      showMessage('Practical deleted successfully');

      await loadPracticals();
    } catch (e) {
      showMessage('Unable to delete practical: $e');
    }
  }

  // ==========================================
  // MARK PRACTICAL COMPLETED
  // ==========================================

  Future<void> markCompleted(int practicalId) async {
    try {
      await ApiService.postData(
        '/student-progress/complete?module_name=practicals&content_id=$practicalId',
        {},
        token: token,
      );

      if (!mounted) return;

      setState(() {
        completedPracticalIds.add(practicalId);
      });

      showMessage('Practical marked as completed');
    } catch (e) {
      showMessage('Unable to update progress: $e');
    }
  }

  // ==========================================
  // PRACTICAL DETAILS
  // ==========================================

  void showPracticalDetails(
    Map<String, dynamic> practical,
  ) {
    final id = int.tryParse(
      practical['id'].toString(),
    );

    final canManage = canManagePractical(practical);
      if (isStudent && id != null) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => PracticalReadingDialog(
        practical: practical,
        token: token,
        alreadyCompleted: completedPracticalIds.contains(id),
        initialSeconds: readingSeconds[id] ?? 0,
        onCompleted: () {
          if (!mounted) return;

          setState(() {
            completedPracticalIds.add(id);
            readingSeconds[id] = 120;
          });
        },
      ),
    );

    return;
  }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    practical['title']?.toString() ?? '',
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _detail('Subject', practical['subject_name']),
                  _detail('Aim', practical['aim']),
                  _detail('Theory', practical['theory']),
                  _detail('Procedure', practical['procedure']),
                  _detail('Program', practical['program_code']),
                  _detail('Output', practical['output_text']),
                  _detail(
                    'Syllabus Reference',
                    practical['syllabus_reference'],
                  ),
                  const SizedBox(height: 18),
                  if (canManage)
                    Wrap(
                      spacing: 10,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            showPracticalForm(
                              practical: practical,
                            );
                          },
                          icon: const Icon(Icons.edit),
                          label: const Text('Edit'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            deletePractical(practical);
                          },
                          icon: const Icon(
                            Icons.delete,
                            color: Colors.red,
                          ),
                          label: const Text('Delete'),
                        ),
                      ],
                    ),
                  if (isStudent &&
                      id != null &&
                      !completedPracticalIds.contains(id))
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        markCompleted(id);
                      },
                      icon: const Icon(Icons.check_circle),
                      label: const Text('Mark Completed'),
                    ),
                  if (isStudent &&
                      id != null &&
                      completedPracticalIds.contains(id))
                    const Chip(
                      avatar: Icon(Icons.check_circle),
                      label: Text('Completed'),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _detail(String label, dynamic value) {
    if (value == null ||
        value.toString().trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          SelectableText(value.toString()),
        ],
      ),
    );
  }

  // ==========================================
  // SUBJECT LIST
  // ==========================================

  Widget buildSubjectList() {
    if (isSubjectsLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (subjects.isEmpty) {
      return const Center(
        child: Text('No assigned subjects found'),
      );
    }

    return RefreshIndicator(
      onRefresh: loadSubjects,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: subjects.length,
        itemBuilder: (context, index) {
          final subject = subjects[index];

          final id = int.parse(
            subject['id'].toString(),
          );

          return Card(
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.menu_book),
              ),
              title: Text(
                subject['name'].toString(),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                'Year ${subject['academic_year'] ?? '-'}'
                '  |  Semester ${subject['semester'] ?? '-'}',
              ),
              trailing: const Icon(
                Icons.arrow_forward_ios,
                size: 17,
              ),
              onTap: () => selectSubject(id),
            ),
          );
        },
      ),
    );
  }

  // ==========================================
  // PRACTICAL LIST
  // ==========================================

  Widget buildPracticalList() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (practicals.isEmpty) {
      return RefreshIndicator(
        onRefresh: loadPracticals,
        child: ListView(
          children: const [
            SizedBox(height: 150),
            Center(
              child: Text('No practicals found for this subject'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: loadPracticals,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: practicals.length,
        itemBuilder: (context, index) {
          final practical = practicals[index];

          final id = int.tryParse(
            practical['id'].toString(),
          );

          final completed = id != null &&
              completedPracticalIds.contains(id);

          final canManage = canManagePractical(practical);

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.all(12),
              leading: CircleAvatar(
                backgroundColor: completed
                    ? Colors.green.shade100
                    : Colors.blue.shade100,
                child: Icon(
                  completed
                      ? Icons.check
                      : Icons.science,
                  color: completed
                      ? Colors.green
                      : Colors.blue,
                ),
              ),
              title: Text(
                practical['title']?.toString() ??
                    'Untitled Practical',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                practical['subject_name']?.toString() ?? '',
                maxLines: 2,
              ),
              trailing: canManage
                  ? PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit') {
                          showPracticalForm(
                            practical: practical,
                          );
                        } else if (value == 'delete') {
                          deletePractical(practical);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit),
                              SizedBox(width: 8),
                              Text('Edit'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(
                                Icons.delete,
                                color: Colors.red,
                              ),
                              SizedBox(width: 8),
                              Text('Delete'),
                            ],
                          ),
                        ),
                      ],
                    )
                  : const Icon(Icons.arrow_forward_ios, size: 17),
              onTap: () => showPracticalDetails(practical),
            ),
          );
        },
      ),
    );
  }

  // ==========================================
  // MESSAGE
  // ==========================================

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // ==========================================
  // BUILD
  // ==========================================

  @override
  Widget build(BuildContext context) {
    // Show subject selection for students, lecturers and admins
    // whenever this screen was opened without a fixed subject.
    final showSubjectSelection = selectedSubjectId == null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          showSubjectSelection
              ? 'Practical Manuals'
              : selectedSubjectName,
        ),
        leading: showSubjectSelection
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  if (widget.subjectId == null) {
                    backToSubjects();
                  } else {
                    Navigator.pop(context);
                  }
                },
              ),
        actions: [
          if (!showSubjectSelection)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: loadPracticals,
            ),
        ],
      ),
      body: showSubjectSelection
          ? buildSubjectList()
          : buildPracticalList(),
      floatingActionButton:
          canManageContent && !showSubjectSelection
              ? FloatingActionButton.extended(
                  onPressed: () => showPracticalForm(),
                  icon: const Icon(Icons.add),
                  label: const Text('Add Practical'),
                )
              : null,
    );
  }
}

class PracticalReadingDialog extends StatefulWidget {
  final Map<String, dynamic> practical;
  final String token;
  final bool alreadyCompleted;
  final int initialSeconds;
  final VoidCallback onCompleted;

  const PracticalReadingDialog({
    super.key,
    required this.practical,
    required this.token,
    required this.alreadyCompleted,
    required this.initialSeconds,
    required this.onCompleted,
  });

  @override
  State<PracticalReadingDialog> createState() =>
      _PracticalReadingDialogState();
}

class _PracticalReadingDialogState
    extends State<PracticalReadingDialog>
    with WidgetsBindingObserver {
  static const int requiredSeconds = 120;

  Timer? _heartbeatTimer;
  int _activeSeconds = 0;
  bool _completed = false;
  bool _sessionActive = false;
  bool _requestRunning = false;
  String? _timerError;

  int get practicalId =>
      int.tryParse(widget.practical['id'].toString()) ?? 0;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _activeSeconds = widget.initialSeconds.clamp(
      0,
      requiredSeconds,
    );

    _completed = widget.alreadyCompleted ||
        _activeSeconds >= requiredSeconds;

    if (!_completed && practicalId > 0) {
      _startReading();
    }
  }

  Future<void> _startReading() async {
    if (_completed || _requestRunning || _sessionActive) return;

    _requestRunning = true;

    try {
      final response = await ApiService.postData(
        '/student-progress/reading/start'
        '?module_name=practicals&content_id=$practicalId',
        {},
        token: widget.token,
      );

      if (!mounted) return;

      final data = Map<String, dynamic>.from(response);

      setState(() {
        _activeSeconds = (data['active_seconds'] as num?)
                ?.toInt()
                .clamp(0, requiredSeconds) ??
            _activeSeconds;

        _completed = data['completed'] == true ||
            _activeSeconds >= requiredSeconds;

        _sessionActive = !_completed;
        _timerError = null;
      });

      if (_completed) {
        widget.onCompleted();
        return;
      }

      _heartbeatTimer?.cancel();
      _heartbeatTimer = Timer.periodic(
        const Duration(seconds: 15),
        (_) => _sendHeartbeat(),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _timerError = 'Unable to start reading timer. Please retry.';
        });
      }
    } finally {
      _requestRunning = false;
    }
  }

  Future<void> _sendHeartbeat() async {
    if (!_sessionActive || _completed || _requestRunning) return;

    _requestRunning = true;

    try {
      final response = await ApiService.postData(
        '/student-progress/reading/heartbeat'
        '?module_name=practicals&content_id=$practicalId',
        {},
        token: widget.token,
      );

      if (!mounted) return;

      final data = Map<String, dynamic>.from(response);

      final seconds = (data['active_seconds'] as num?)
              ?.toInt()
              .clamp(0, requiredSeconds) ??
          _activeSeconds;

      setState(() {
        _activeSeconds = seconds;
        _completed = data['completed'] == true ||
            seconds >= requiredSeconds;
        _timerError = null;
      });

      if (_completed) {
        _heartbeatTimer?.cancel();
        _sessionActive = false;
        widget.onCompleted();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _timerError = 'Connection issue. Reading progress will retry.';
        });
      }
    } finally {
      _requestRunning = false;
    }
  }

  Future<void> _stopReading() async {
    _heartbeatTimer?.cancel();

    if (!_sessionActive || _completed) return;

    _sessionActive = false;

    try {
      await ApiService.postData(
        '/student-progress/reading/stop'
        '?module_name=practicals&content_id=$practicalId',
        {},
        token: widget.token,
      );
    } catch (e) {
      debugPrint('Practical reading stop error: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startReading();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _stopReading();
    }
  }

  String get _timeLabel {
    final remaining =
        (requiredSeconds - _activeSeconds).clamp(0, requiredSeconds);

    final minutes =
        (remaining ~/ 60).toString().padLeft(2, '0');

    final seconds =
        (remaining % 60).toString().padLeft(2, '0');

    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _heartbeatTimer?.cancel();

    if (_sessionActive && !_completed) {
      _sessionActive = false;

      ApiService.postData(
        '/student-progress/reading/stop'
        '?module_name=practicals&content_id=$practicalId',
        {},
        token: widget.token,
      ).catchError((e) {
        debugPrint('Practical timer dispose error: $e');
        return null;
      });
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress =
        (_activeSeconds / requiredSeconds).clamp(0.0, 1.0);

    return AlertDialog(
      title: Text(
        widget.practical['title']?.toString() ?? 'Practical',
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Subject: ${widget.practical['subject_name'] ?? 'Not specified'}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 15),
              _detail('Aim', widget.practical['aim']),
              _detail('Theory', widget.practical['theory']),
              _detail('Procedure', widget.practical['procedure']),
              _detail('Program', widget.practical['program_code']),
              _detail('Output', widget.practical['output_text']),
              _detail(
                'Syllabus Reference',
                widget.practical['syllabus_reference'],
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Reading progress',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    _completed ? 'Completed' : _timeLabel,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _completed
                          ? Colors.green
                          : const Color(0xFF123B70),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: _completed ? 1 : progress,
                minHeight: 9,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(height: 8),
              Text(
                _completed
                    ? 'This practical is completed.'
                    : 'Keep this practical open while reading. Active reading time required: 2 minutes.',
                style: const TextStyle(fontSize: 12),
              ),
              if (_timerError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _timerError!,
                  style: const TextStyle(
                    color: Colors.deepOrange,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }

  Widget _detail(String label, dynamic value) {
    if (value == null || value.toString().trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          SelectableText(value.toString()),
        ],
      ),
    );
  }
}

