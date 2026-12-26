
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/user_model.dart';
import '../../services/api_service.dart';

class VideoLecturesScreen extends StatefulWidget {
  final UserModel user;
  final String role;

  const VideoLecturesScreen({
    super.key,
    required this.user,
    required this.role,
  });

  @override
  State<VideoLecturesScreen> createState() =>
      _VideoLecturesScreenState();
}

class _VideoLecturesScreenState extends State<VideoLecturesScreen> {
  static const Color primary = Color(0xFFE98236);
  static const Color darkOrange = Color(0xFFB85C18);
  static const Color background = Color(0xFFFFF3E8);
  static const Color textColor = Color(0xFF493629);

  List<dynamic> videos = [];
  List<dynamic> assignedSubjects = [];

  bool isLoading = true;
  bool isSaving = false;
  String? errorMessage;

  final titleController = TextEditingController();
  final urlController = TextEditingController();
  final descriptionController = TextEditingController();

  int? selectedSubjectId;

  bool get canAdd => widget.role.toLowerCase() == 'lecturer';

  bool get canDelete {
    final role = widget.role.toLowerCase();
    return role == 'admin' || role == 'hod' || role == 'lecturer';
  }

  @override
  void initState() {
    super.initState();
    loadVideos();
  }

  @override
  void dispose() {
    titleController.dispose();
    urlController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  Future<void> loadVideos() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final result = await ApiService.getData(
        '/videos/',
        token: widget.user.token ?? '',
      );

      List<dynamic> subjects = [];

      if (canAdd) {
        final subjectResult = await ApiService.getData(
          '/lecturer/subjects',
          token: widget.user.token ?? '',
        );

        if (subjectResult is List) {
          subjects = subjectResult
              .where((item) =>
                  item is Map && item['subject_id'] != null)
              .toList();
        }
      }

      if (!mounted) return;

      setState(() {
        videos = result is List ? result : [];
        assignedSubjects = subjects;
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

  Future<void> playVideo(String url) async {
    final uri = Uri.tryParse(url.trim());

    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      _showMessage('Invalid video URL');
      return;
    }

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && mounted) {
        _showMessage('Unable to open video URL');
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Unable to open video: $e');
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> showAddVideoDialog() async {
    titleController.clear();
    urlController.clear();
    descriptionController.clear();
    selectedSubjectId = null;

    if (assignedSubjects.isEmpty) {
      _showMessage('No assigned subjects available');
      return;
    }

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add Video Lecture'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Video Title',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: urlController,
                      decoration: const InputDecoration(
                        labelText: 'Video URL',
                        hintText: 'https://...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descriptionController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Description (Optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      initialValue: selectedSubjectId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Select Assigned Subject',
                        border: OutlineInputBorder(),
                      ),
                      items: assignedSubjects.map((subject) {
                        return DropdownMenuItem<int>(
                          value: int.tryParse(
                            subject['subject_id'].toString(),
                          ),
                          child: Text(
                            '${subject['subject_code'] ?? ''} - '
                            '${subject['subject_name'] ?? ''}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).where((item) => item.value != null).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedSubjectId = value;
                        });
                      },
                    ),
                  ],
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
                          await addVideo(dialogContext);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                  ),
                  child: isSaving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save Video'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> addVideo(BuildContext dialogContext) async {
    final title = titleController.text.trim();
    final url = urlController.text.trim();
    final description = descriptionController.text.trim();
    final uri = Uri.tryParse(url);

    if (title.isEmpty || url.isEmpty || selectedSubjectId == null) {
      _showMessage('Please fill title, URL and subject');
      return;
    }

    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      _showMessage('Enter a valid HTTP/HTTPS video URL');
      return;
    }

    setState(() => isSaving = true);

    try {
      await ApiService.postData(
        '/videos/',
        {
          'title': title,
          'video_url': url,
          'description': description.isEmpty ? null : description,
          'subject_id': selectedSubjectId,
        },
        token: widget.user.token ?? '',
      );

      if (!mounted || !dialogContext.mounted) {
  return;
}

Navigator.pop(dialogContext);
      _showMessage('Video lecture added successfully');
      await loadVideos();
    } catch (e) {
      _showMessage('Failed to add video: $e');
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  Future<void> deleteVideo(dynamic video) async {
    final id = video['id'];

    if (id == null) {
      _showMessage('Video ID not found');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Video?'),
        content: Text(
          'Are you sure you want to delete "${video['title'] ?? 'this video'}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ApiService.deleteData(
        '/videos/$id',
        token: widget.user.token ?? '',
      );

      if (!mounted) return;

      _showMessage('Video deleted successfully');
      await loadVideos();
    } catch (e) {
      _showMessage('Delete failed: $e');
    }
  }

  Widget _buildVideoCard(dynamic video) {
    final title = video['title']?.toString() ?? 'Video Lecture';
    final subject = video['subject_name']?.toString() ?? '';
    final description = video['description']?.toString() ?? '';
    final url = video['video_url']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: primary.withValues(alpha: 0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.play_circle_fill,
                    color: primary,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: textColor,
                    ),
                  ),
                ),
                if (canDelete)
                  IconButton(
                    tooltip: 'Delete video',
                    onPressed: () => deleteVideo(video),
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                  ),
              ],
            ),
            if (subject.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.menu_book, size: 17, color: darkOrange),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      subject,
                      style: const TextStyle(
                        color: darkOrange,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(description),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: url.isEmpty ? null : () => playVideo(url),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Play Video'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text('Video Lectures'),
        backgroundColor: primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadVideos,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      floatingActionButton: canAdd
          ? FloatingActionButton.extended(
              onPressed: showAddVideoDialog,
              backgroundColor: primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Add Video'),
            )
          : null,
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: primary),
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
                          color: Colors.red,
                          size: 45,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Unable to load video lectures',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: loadVideos,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : videos.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.video_library_outlined,
                            size: 65,
                            color: darkOrange.withValues(alpha: 0.6),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'No Video Lectures Available',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: textColor,
                              fontSize: 17,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Video lectures will appear here.',
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: loadVideos,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: videos.length,
                        itemBuilder: (context, index) =>
                            _buildVideoCard(videos[index]),
                      ),
                    ),
    );
  }
}
