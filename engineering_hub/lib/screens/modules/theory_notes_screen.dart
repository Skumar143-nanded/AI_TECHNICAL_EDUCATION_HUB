
import 'dart:async';

import 'package:flutter/material.dart';
import '../../services/pdf_opener.dart';
import 'package:file_picker/file_picker.dart';

import '../../models/user_model.dart';
import '../../services/api_service.dart';

class TheoryNotesScreen extends StatefulWidget {
  final UserModel user;
  final int? subjectId;

  const TheoryNotesScreen({
    super.key,
    required this.user,
    this.subjectId,
  });

  @override
  State<TheoryNotesScreen> createState() => _TheoryNotesScreenState();
}

class _TheoryNotesScreenState extends State<TheoryNotesScreen> {
  List<dynamic> resources = [];
  List<Map<String, dynamic>> subjects = [];
  Set<int> completedNoteIds = {};
  Map<int, int> readingSeconds = {};

  int? selectedSubjectId;

  bool isLoading = true;
  bool isSubjectsLoading = false;
  String? errorMessage;

  bool get isAdmin => widget.user.role.toLowerCase() == 'admin';
  bool get isLecturer => widget.user.role.toLowerCase() == 'lecturer';
  bool get canManage => isAdmin || isLecturer;

  String get token => widget.user.token ?? '';

  @override
  void initState() {
    super.initState();
    selectedSubjectId = widget.subjectId;
    initializeScreen();
  }

  int? getSubjectId(dynamic value) {
    return int.tryParse(value?.toString() ?? '');
  }

  String normalize(String? value) {
    return (value ?? '').trim().toLowerCase();
  }

  // =========================================
  // INITIALIZE
  // =========================================

  Future<void> initializeScreen() async {
    // Students need their own academic subjects; lecturers need assigned
    // subjects. Admin continues to see all notes.
    if (!isAdmin) {
      await loadSubjects();
    }

    if (!mounted) return;

    if (!isAdmin && selectedSubjectId != null) {
      final available = subjects.any(
        (s) => getSubjectId(s['id']) == selectedSubjectId,
      );

      if (!available) {
        selectedSubjectId = null;
      }
    }

    if (!isAdmin && selectedSubjectId == null) {
      setState(() {
        resources = [];
        isLoading = false;
      });
      return;
    }

    await loadNotes();
  }

  // =========================================
  // LOAD SUBJECTS
  // =========================================

  Future<void> loadSubjects() async {
    if (isAdmin) return;

    if (mounted) {
      setState(() => isSubjectsLoading = true);
    }

    try {
      final response = await ApiService.getData(
        isLecturer ? '/lecturer/subjects' : '/subjects/',
        token: token,
      );

      final List<Map<String, dynamic>> loaded = [];

      if (response is List) {
        for (final item in response) {
          if (item is! Map) continue;

          final subject = Map<String, dynamic>.from(item);

          final id = getSubjectId(
            subject['id'] ?? subject['subject_id'],
          );

          final name = (
            subject['name'] ?? subject['subject_name']
          )?.toString();

          if (id == null || name == null || name.trim().isEmpty) {
            continue;
          }

          loaded.add({
            ...subject,
            'id': id,
            'name': name.trim(),
          });
        }
      }

      if (!mounted) return;

      setState(() {
        subjects = loaded;
        isSubjectsLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isSubjectsLoading = false);
      showMessage('Subject loading error: $e');
    }
  }

  // =========================================
  // SUBJECT NAME
  // =========================================

  String getSubjectName(int? id) {
    if (id == null) return '';

    for (final subject in subjects) {
      if (getSubjectId(subject['id']) == id) {
        return subject['name']?.toString() ?? '';
      }
    }

    return '';
  }

  // =========================================
  // LOAD THEORY NOTES
  // =========================================

  Future<void> loadNotes() async {
    if (!mounted) return;

    if (!isAdmin && selectedSubjectId == null) {
      setState(() {
        resources = [];
        isLoading = false;
        errorMessage = null;
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await ApiService.getData(
        '/resources/',
        token: token,
      );

      if (response is! List) {
        throw Exception('Invalid response received from server');
      }

      final List<dynamic> loaded = [];
      final selectedName = normalize(getSubjectName(selectedSubjectId));

      for (final item in response) {
        if (item is! Map) continue;

        final note = Map<String, dynamic>.from(item);
        final type = normalize(note['resource_type']?.toString());

        if (type != 'notes') continue;

        if (selectedSubjectId != null) {
          final noteSubjectId = getSubjectId(note['subject_id']);
          final matchesById = noteSubjectId == selectedSubjectId;
          final matchesLegacyName = noteSubjectId == null &&
              selectedName.isNotEmpty &&
              normalize(note['subject_name']?.toString()) == selectedName;

          if (!matchesById && !matchesLegacyName) continue;
        }

        loaded.add(note);
      }

      if (!mounted) return;

      setState(() {
        resources = loaded;
        isLoading = false;
      });

      // Restore completed IDs and saved reading time for students.
      if (!canManage) {
        await loadReadingStatus();
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        resources = [];
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Future<void> loadReadingStatus() async {
    try {
      final response = await ApiService.getData(
        '/student-progress/reading/status?module_name=theory_notes',
        token: token,
      );

      if (response is! Map || !mounted) return;

      final completed = <int>{};
      final completedRaw = response['completed_ids'];

      if (completedRaw is List) {
        for (final id in completedRaw) {
          final parsed = getSubjectId(id);
          if (parsed != null) completed.add(parsed);
        }
      }

      final seconds = <int, int>{};
      final secondsRaw = response['active_seconds'];

      if (secondsRaw is Map) {
        secondsRaw.forEach((key, value) {
          final id = getSubjectId(key);
          final amount = getSubjectId(value);
          if (id != null && amount != null) seconds[id] = amount;
        });
      }

      setState(() {
        completedNoteIds = completed;
        readingSeconds = seconds;
      });
    } catch (e) {
      // Notes remain available even if progress restoration temporarily fails.
      debugPrint('Reading status load error: $e');
    }
  }

  // =========================================
  // MESSAGE
  // =========================================

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // =========================================
  // SUBJECT DROPDOWN
  // =========================================

  Widget subjectDropdown({
    required int? selectedId,
    required ValueChanged<int?> onChanged,
    bool enabled = true,
  }) {
    final exists = subjects.any(
      (s) => getSubjectId(s['id']) == selectedId,
    );

    return DropdownButtonFormField<int>(
      initialValue: exists ? selectedId : null,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Select Subject *',
        border: OutlineInputBorder(),
      ),
      items: subjects.map((subject) {
        final id = getSubjectId(subject['id'])!;

        return DropdownMenuItem<int>(
          value: id,
          child: Text(
            subject['name'].toString(),
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: enabled && !isSubjectsLoading ? onChanged : null,
    );
  }

  // =========================================
  // SELECT SUBJECT
  // =========================================

  Future<void> selectSubject(int subjectId) async {
    setState(() {
      selectedSubjectId = subjectId;
      resources = [];
    });

    await loadNotes();
  }

  void backToSubjects() {
    setState(() {
      selectedSubjectId = null;
      resources = [];
      isLoading = false;
      errorMessage = null;
    });
  }

  // =========================================
  // NOTE PERMISSION
  // =========================================

  bool canManageNote(Map<String, dynamic> note) {
    if (isAdmin) return true;
    if (!isLecturer) return false;

    final noteSubjectId = getSubjectId(note['subject_id']);

    if (noteSubjectId != null) {
      return subjects.any(
        (s) => getSubjectId(s['id']) == noteSubjectId,
      );
    }

    // Legacy note: allow only if its exact subject name
    // matches one of this lecturer's assigned subjects.
    final noteName = normalize(note['subject_name']?.toString());

    if (noteName.isEmpty) return false;

    return subjects.any(
      (s) => normalize(s['name']?.toString()) == noteName,
    );
  }

  // =========================================
  // MARK NOTE COMPLETED
  // =========================================


  // =========================================
  // ADD THEORY NOTES
  // =========================================

  Future<void> addTheoryNote() async {
    if (subjects.isEmpty) {
      await loadSubjects();
    }

    if (!mounted) return;

    if (subjects.isEmpty) {
      showMessage('No subjects available.');
      return;
    }

    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final contentController = TextEditingController();

    int? subjectId = selectedSubjectId;

    if (subjectId == null && subjects.length == 1) {
      subjectId = getSubjectId(subjects.first['id']);
    }

    PlatformFile? selectedPdf;
    int? selectedPdfSize;

    try {
      final result = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          bool saving = false;
          bool picking = false;

          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: const Text('Add Theory Notes'),
                content: SizedBox(
                  width: 500,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        subjectDropdown(
                          selectedId: subjectId,
                          enabled: selectedSubjectId == null && !saving,
                          onChanged: (value) {
                            setDialogState(() => subjectId = value);
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: titleController,
                          decoration: const InputDecoration(
                            labelText: 'Notes Title *',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: descriptionController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Description',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: contentController,
                          maxLines: 6,
                          decoration: const InputDecoration(
                            labelText: 'Theory Content *',
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: picking || saving
                                ? null
                                : () async {
                                    setDialogState(() => picking = true);

                                    try {
                                      final file = await FilePicker.pickFile(
                                        type: FileType.custom,
                                        allowedExtensions: ['pdf'],
                                      );

                                      if (file != null) {
                                        final size = await file.length();

                                        if (size == null) {
                                          showMessage(
                                            'Unable to determine PDF size',
                                          );
                                        } else if (size > 10 * 1024 * 1024) {
                                          showMessage(
                                            'PDF must be less than 10 MB',
                                          );
                                        } else {
                                          setDialogState(() {
                                            selectedPdf = file;
                                            selectedPdfSize = size;
                                          });
                                        }
                                      }
                                    } catch (e) {
                                      showMessage('PDF selection error: $e');
                                    } finally {
                                      if (dialogContext.mounted) {
                                        setDialogState(() => picking = false);
                                      }
                                    }
                                  },
                            icon: const Icon(Icons.picture_as_pdf),
                            label: Text(
                              picking
                                  ? 'Selecting PDF...'
                                  : 'Choose PDF from Laptop',
                            ),
                          ),
                        ),
                        if (selectedPdf != null) ...[
                          const SizedBox(height: 8),
                          ListTile(
                            leading: const Icon(
                              Icons.picture_as_pdf,
                              color: Colors.green,
                            ),
                            title: Text(
                              selectedPdf!.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${((selectedPdfSize ?? 0) / 1024 / 1024).toStringAsFixed(2)} MB',
                            ),
                            trailing: IconButton(
                              onPressed: saving
                                  ? null
                                  : () {
                                      setDialogState(() {
                                        selectedPdf = null;
                                        selectedPdfSize = null;
                                      });
                                    },
                              icon: const Icon(Icons.close, color: Colors.red),
                            ),
                          ),
                        ],
                        const Text(
                          'PDF is optional. Maximum size: 10 MB.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: saving
                        ? null
                        : () => Navigator.pop(dialogContext, false),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: saving || picking
                        ? null
                        : () async {
                            if (subjectId == null) {
                              showMessage('Please select a subject');
                              return;
                            }

                            if (titleController.text.trim().isEmpty ||
                                contentController.text.trim().isEmpty) {
                              showMessage(
                                'Please enter title and theory content',
                              );
                              return;
                            }

                            setDialogState(() => saving = true);

                            try {
                              String? pdfUrl;

                              if (selectedPdf != null) {
                                final upload = await ApiService.uploadPdf(
                                  selectedPdf!,
                                  token: token,
                                );

                                pdfUrl = upload['file_url']?.toString();

                                if (pdfUrl == null || pdfUrl.isEmpty) {
                                  throw Exception(
                                    'PDF upload did not return file URL',
                                  );
                                }
                              }

                              await ApiService.postData(
                                '/resources/',
                                {
                                  'title': titleController.text.trim(),
                                  'description':
                                      descriptionController.text.trim(),
                                  'content': contentController.text.trim(),
                                  'resource_type': 'notes',
                                  'subject_id': subjectId,
                                  'subject_name': getSubjectName(subjectId),
                                  'file_url': pdfUrl,
                                },
                                token: token,
                              );

                              if (dialogContext.mounted) {
                                Navigator.pop(dialogContext, true);
                              }
                            } catch (e) {
                              if (dialogContext.mounted) {
                                setDialogState(() => saving = false);
                              }
                              showMessage('Save error: $e');
                            }
                          },
                    child: saving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save Notes'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (result == true && mounted) {
        showMessage('Theory Notes added successfully');
        await loadNotes();
      }
    } finally {
      titleController.dispose();
      descriptionController.dispose();
      contentController.dispose();
    }
  }

  // =========================================
  // EDIT THEORY NOTE
  // =========================================

  Future<void> editTheoryNote(Map<String, dynamic> note) async {
    final noteId = getSubjectId(note['id']);
    if (noteId == null) return;

    if (!canManageNote(note)) {
      showMessage('You are not assigned to this subject.');
      return;
    }

    final titleController = TextEditingController(
      text: note['title']?.toString() ?? '',
    );
    final descriptionController = TextEditingController(
      text: note['description']?.toString() ?? '',
    );
    final contentController = TextEditingController(
      text: note['content']?.toString() ?? '',
    );

    int? subjectId =
        getSubjectId(note['subject_id']) ?? selectedSubjectId;

    try {
      final result = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          bool saving = false;

          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: const Text('Edit Theory Notes'),
                content: SizedBox(
                  width: 500,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        subjectDropdown(
                          selectedId: subjectId,
                          enabled: isAdmin && !saving &&
                              selectedSubjectId == null,
                          onChanged: (value) {
                            setDialogState(() => subjectId = value);
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: titleController,
                          decoration: const InputDecoration(
                            labelText: 'Notes Title *',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: descriptionController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Description',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: contentController,
                          maxLines: 6,
                          decoration: const InputDecoration(
                            labelText: 'Theory Content *',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: saving
                        ? null
                        : () => Navigator.pop(dialogContext, false),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: saving
                        ? null
                        : () async {
                            if (titleController.text.trim().isEmpty ||
                                contentController.text.trim().isEmpty ||
                                subjectId == null) {
                              showMessage('Please fill all required fields');
                              return;
                            }

                            setDialogState(() => saving = true);

                            try {
                              await ApiService.putData(
                                '/resources/$noteId',
                                {
                                  'title': titleController.text.trim(),
                                  'description':
                                      descriptionController.text.trim(),
                                  'content': contentController.text.trim(),
                                  'resource_type': 'notes',
                                  'subject_id': subjectId,
                                  'subject_name': getSubjectName(subjectId),
                                },
                                token: token,
                              );

                              if (dialogContext.mounted) {
                                Navigator.pop(dialogContext, true);
                              }
                            } catch (e) {
                              if (dialogContext.mounted) {
                                setDialogState(() => saving = false);
                              }
                              showMessage('Update error: $e');
                            }
                          },
                    child: saving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Update Notes'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (result == true && mounted) {
        showMessage('Theory Notes updated successfully');
        await loadNotes();
      }
    } finally {
      titleController.dispose();
      descriptionController.dispose();
      contentController.dispose();
    }
  }

  // =========================================
  // DELETE THEORY NOTE
  // =========================================

  Future<void> deleteTheoryNote(int noteId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Theory Note?'),
          content: const Text(
            'Are you sure you want to delete this Theory Note?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await ApiService.deleteData(
        '/resources/$noteId',
        token: token,
      );

      if (!mounted) return;

      setState(() {
        completedNoteIds.remove(noteId);
      });

      showMessage('Theory Note deleted successfully');
      await loadNotes();
    } catch (e) {
      if (mounted) {
        showMessage('Delete error: $e');
      }
    }
  }

  // =========================================
  // OPEN PDF
  // =========================================

  Future<void> openPdf(String fileUrl) async {
  Object? pdfTab;

  try {
    // Chrome user click मधून आधी नवीन tab उघडतो.
    pdfTab = PdfOpener.openBlankTab();

    if (mounted) {
      showMessage('Opening PDF...');
    }

    // JWT token सह PDF download.
    final pdfBytes = await ApiService.downloadPdf(
      fileUrl,
      token: token,
    );

    // त्याच tab मध्ये PDF दाखवतो.
    PdfOpener.showPdf(pdfTab, pdfBytes);
  } catch (e) {
    if (mounted) {
      showMessage('PDF Error: $e');
    }
  }
}
  // =========================================
  // SHOW NOTE DETAILS
  // =========================================

  void showNoteDetails(Map<String, dynamic> note) {
    final noteId = getSubjectId(note['id']);
    final fileUrl = note['file_url']?.toString() ?? '';

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        final completed = noteId != null &&
            completedNoteIds.contains(noteId);

        return TheoryNoteReadingDialog(
          note: note,
          token: token,
          noteId: noteId,
          isStudent: !canManage,
          initiallyCompleted: completed,
          initialSeconds: noteId == null ? 0 : (readingSeconds[noteId] ?? 0),
          onCompleted: () {
            if (!mounted || noteId == null) return;
            setState(() {
              completedNoteIds.add(noteId);
              readingSeconds[noteId] = 120;
            });
          },
          onOpenPdf: fileUrl.isEmpty
              ? null
              : () {
                  Navigator.pop(dialogContext);
                  openPdf(fileUrl);
                },
        );
      },
    );
  }

  // =========================================
  // LECTURER ASSIGNED SUBJECTS SCREEN
  // =========================================

  Widget buildSubjectSelection() {
    if (isSubjectsLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (subjects.isEmpty) {
      return RefreshIndicator(
        onRefresh: loadSubjects,
        child: ListView(
          children: [
            const SizedBox(height: 130),
            const Icon(Icons.subject, size: 55, color: Colors.grey),
            const SizedBox(height: 12),
            Center(
              child: Text(
                isLecturer
                    ? 'No Assigned Subjects Available'
                    : 'No Subjects Available',
                style: const TextStyle(fontSize: 18),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                isLecturer
                    ? 'Please contact Admin.'
                    : 'No subjects are mapped to your student profile.',
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: loadSubjects,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: subjects.length,
        itemBuilder: (context, index) {
          final subject = subjects[index];
          final id = getSubjectId(subject['id'])!;

          final year = subject['academic_year']?.toString() ?? '';
          final semester = subject['semester']?.toString() ?? '';
          final code = subject['code']?.toString() ?? '';

          return Card(
            elevation: 3,
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF123B70),
                child: Icon(Icons.menu_book, color: Colors.white),
              ),
              title: Text(
                subject['name'].toString(),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                [
                  if (code.isNotEmpty) 'Code: $code',
                  if (year.isNotEmpty) 'Year: $year',
                  if (semester.isNotEmpty) 'Semester: $semester',
                ].join(' | '),
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 17),
              onTap: () => selectSubject(id),
            ),
          );
        },
      ),
    );
  }

  // =========================================
  // NOTES LIST
  // =========================================

  Widget buildNotesList() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                errorMessage!,
                textAlign: TextAlign.center,
              ),
            ),
            ElevatedButton(
              onPressed: loadNotes,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (resources.isEmpty) {
      return RefreshIndicator(
        onRefresh: loadNotes,
        child: ListView(
          children: const [
            SizedBox(height: 130),
            Center(
              child: Icon(
                Icons.description,
                size: 55,
                color: Colors.grey,
              ),
            ),
            SizedBox(height: 12),
            Center(
              child: Text(
                'No Theory Notes Available',
                style: TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: loadNotes,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: resources.length,
        itemBuilder: (context, index) {
          final note = Map<String, dynamic>.from(
            resources[index] as Map,
          );

          final noteId = getSubjectId(note['id']);

          final completed = noteId != null &&
              completedNoteIds.contains(noteId);

          return Card(
            elevation: 3,
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: completed
                    ? Colors.green
                    : const Color(0xFF123B70),
                child: Icon(
                  completed ? Icons.check : Icons.description,
                  color: Colors.white,
                ),
              ),
              title: Text(
                note['title']?.toString() ?? 'Untitled',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${note['description'] ?? ''}'
                '${completed ? '\nCompleted' : ''}',
              ),
              isThreeLine: true,
              trailing: canManage
                  ? PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit') {
                          editTheoryNote(note);
                        } else if (value == 'delete' && noteId != null) {
                          deleteTheoryNote(noteId);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit, color: Colors.blue),
                              SizedBox(width: 10),
                              Text('Edit'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete, color: Colors.red),
                              SizedBox(width: 10),
                              Text('Delete'),
                            ],
                          ),
                        ),
                      ],
                    )
                  : const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => showNoteDetails(note),
            ),
          );
        },
      ),
    );
  }

  // =========================================
  // MAIN SCREEN
  // =========================================

  @override
  Widget build(BuildContext context) {
    final selectedName = getSubjectName(selectedSubjectId);

    final showingSubjectSelection =
        !isAdmin && selectedSubjectId == null;

    final title = showingSubjectSelection
        ? (isLecturer ? 'Theory Notes - My Subjects' : 'Theory Notes - Select Subject')
        : selectedSubjectId != null
            ? 'Theory Notes - $selectedName'
            : 'Theory Notes';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: const Color(0xFF123B70),
        foregroundColor: Colors.white,
        leading: !isAdmin && selectedSubjectId != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: backToSubjects,
              )
            : null,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              if (showingSubjectSelection) {
                await loadSubjects();
              } else {
                await loadNotes();
              }
            },
          ),
        ],
      ),
      floatingActionButton: canManage &&
              (!isLecturer || selectedSubjectId != null)
          ? FloatingActionButton.extended(
              onPressed: addTheoryNote,
              icon: const Icon(Icons.add),
              label: const Text('Add Notes'),
            )
          : null,
      body: showingSubjectSelection
          ? buildSubjectSelection()
          : buildNotesList(),
    );
  }
}

// ============================================================
// THEORY NOTE READING DIALOG
// Counts only active foreground reading time using server
// heartbeats. The backend is authoritative for completion.
// ============================================================

class TheoryNoteReadingDialog extends StatefulWidget {
  final Map<String, dynamic> note;
  final String token;
  final int? noteId;
  final bool isStudent;
  final bool initiallyCompleted;
  final int initialSeconds;
  final VoidCallback onCompleted;
  final VoidCallback? onOpenPdf;

  const TheoryNoteReadingDialog({
    super.key,
    required this.note,
    required this.token,
    required this.noteId,
    required this.isStudent,
    required this.initiallyCompleted,
    required this.initialSeconds,
    required this.onCompleted,
    this.onOpenPdf,
  });

  @override
  State<TheoryNoteReadingDialog> createState() =>
      _TheoryNoteReadingDialogState();
}

class _TheoryNoteReadingDialogState extends State<TheoryNoteReadingDialog>
    with WidgetsBindingObserver {
  static const int requiredSeconds = 120;

  Timer? _heartbeatTimer;
  int _activeSeconds = 0;
  bool _completed = false;
  bool _starting = false;
  bool _sendingHeartbeat = false;
  bool _sessionActive = false;
  bool _disposed = false;
  String? _timerError;

  @override
  void initState() {
    super.initState();
    _activeSeconds = widget.initialSeconds.clamp(0, requiredSeconds);
    _completed = widget.initiallyCompleted ||
        _activeSeconds >= requiredSeconds;

    WidgetsBinding.instance.addObserver(this);

    if (widget.isStudent && widget.noteId != null && !_completed) {
      _startReadingSession();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.isStudent || _completed || widget.noteId == null) return;

    if (state == AppLifecycleState.resumed) {
      _startReadingSession();
    } else {
      _stopReadingSession();
    }
  }

  Future<void> _startReadingSession() async {
    if (_starting || _completed || _disposed || _sessionActive) return;

    _starting = true;

    try {
      final response = await ApiService.postData(
        '/student-progress/reading/start'
        '?module_name=theory_notes&content_id=${widget.noteId}',
        {},
        token: widget.token,
      );

      if (_disposed || !mounted) return;

      if (response is Map) {
        final seconds = int.tryParse(
              response['active_seconds']?.toString() ?? '',
            ) ??
            _activeSeconds;

        setState(() {
          _activeSeconds = seconds.clamp(0, requiredSeconds);
          _completed = response['completed'] == true ||
              _activeSeconds >= requiredSeconds;
          _timerError = null;
        });

        if (_completed) {
          widget.onCompleted();
          return;
        }
      }

      _sessionActive = true;
      _heartbeatTimer?.cancel();
      _heartbeatTimer = Timer.periodic(
        const Duration(seconds: 5),
        (_) => _sendHeartbeat(),
      );
    } catch (e) {
      if (!_disposed && mounted) {
        setState(() => _timerError = 'Timer connection error. Retrying...');
      }
    } finally {
      _starting = false;
    }
  }

  Future<void> _sendHeartbeat() async {
    if (_sendingHeartbeat ||
        !_sessionActive ||
        _completed ||
        _disposed ||
        widget.noteId == null) {
      return;
    }

    _sendingHeartbeat = true;

    try {
      final response = await ApiService.postData(
        '/student-progress/reading/heartbeat'
        '?module_name=theory_notes&content_id=${widget.noteId}',
        {},
        token: widget.token,
      );

      if (_disposed || !mounted || response is! Map) return;

      final seconds = int.tryParse(
            response['active_seconds']?.toString() ?? '',
          ) ??
          _activeSeconds;

      final isCompleted = response['completed'] == true ||
          seconds >= requiredSeconds;

      setState(() {
        _activeSeconds = seconds.clamp(0, requiredSeconds);
        _completed = isCompleted;
        _timerError = null;
      });

      if (_completed) {
        _heartbeatTimer?.cancel();
        _sessionActive = false;
        widget.onCompleted();
      }
    } catch (e) {
      if (!_disposed && mounted) {
        setState(() => _timerError = 'Reconnecting to reading timer...');
      }
    } finally {
      _sendingHeartbeat = false;
    }
  }

  Future<void> _stopReadingSession() async {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;

    if (!_sessionActive || widget.noteId == null || _completed) return;

    // Capture the final active interval before telling the server to stop.
    await _sendHeartbeat();

    if (_completed || _disposed) return;

    _sessionActive = false;

    try {
      await ApiService.postData(
        '/student-progress/reading/stop'
        '?module_name=theory_notes&content_id=${widget.noteId}',
        {},
        token: widget.token,
      );
    } catch (e) {
      debugPrint('Reading timer stop error: $e');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _heartbeatTimer?.cancel();

    if (_sessionActive && !_completed && widget.noteId != null) {
      _sessionActive = false;
      ApiService.postData(
        '/student-progress/reading/stop'
        '?module_name=theory_notes&content_id=${widget.noteId}',
        {},
        token: widget.token,
      ).catchError((e) {
        debugPrint('Reading timer dispose error: $e');
        return null;
      });
    }

    super.dispose();
  }

  String get _timeLabel {
    final remaining = (requiredSeconds - _activeSeconds).clamp(0, requiredSeconds);
    final minutes = (remaining ~/ 60).toString().padLeft(2, '0');
    final seconds = (remaining % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final note = widget.note;
    final progress = (_activeSeconds / requiredSeconds).clamp(0.0, 1.0);

    return AlertDialog(
      title: Text(note['title']?.toString() ?? 'Untitled'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Subject: ${note['subject_name'] ?? 'Not specified'}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 15),
              const Text(
                'Description',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 5),
              Text(note['description']?.toString() ?? 'No description'),
              const SizedBox(height: 15),
              const Text(
                'Theory Content',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                note['content']?.toString().isNotEmpty == true
                    ? note['content'].toString()
                    : 'No content available',
              ),
              if (widget.isStudent) ...[
                const SizedBox(height: 22),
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
                        color: _completed ? Colors.green : const Color(0xFF123B70),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: _completed ? 1 : progress,
                  minHeight: 9,
                  borderRadius: BorderRadius.circular(8),
                  backgroundColor: Colors.grey.shade200,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _completed ? Colors.green : const Color(0xFF123B70),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _completed
                      ? 'This note is marked as read.'
                      : 'Keep this note open while reading. Active reading time required: 2 minutes.',
                  style: const TextStyle(fontSize: 12),
                ),
                if (_timerError != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _timerError!,
                    style: const TextStyle(
                      color: Colors.deepOrange,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
              if (widget.onOpenPdf != null) ...[
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: widget.onOpenPdf,
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('Open PDF'),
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
}

