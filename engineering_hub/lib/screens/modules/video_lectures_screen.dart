
import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../services/api_service.dart';

class VideoLecturesScreen extends StatefulWidget {
  final UserModel user;

  const VideoLecturesScreen({
    super.key,
    required this.user,
  });

  @override
  State<VideoLecturesScreen> createState() =>
      _VideoLecturesScreenState();
}

class _VideoLecturesScreenState
    extends State<VideoLecturesScreen> {
  List<dynamic> videos = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadVideos();
  }

  Future<void> loadVideos() async {
    try {
      final result = await ApiService.getData(
        '/videos/',
        token: widget.user.token ?? '',
      );

      if (!mounted) return;

      setState(() {
        videos = result is List ? result : [];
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
        title: const Text('Video Lectures'),
        backgroundColor: const Color(0xFF123B70),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadVideos,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(child: Text(errorMessage!))
              : videos.isEmpty
                  ? const Center(
                      child: Text('No Video Lectures Available'),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: videos.length,
                      itemBuilder: (context, index) {
                        final video = videos[index];

                        return Card(
                          child: ListTile(
                            leading: const Icon(
                              Icons.play_circle_fill,
                              color: Colors.red,
                              size: 35,
                            ),
                            title: Text(
                              video['title'] ?? 'Video Lecture',
                            ),
                            subtitle: Text(
                              video['subject_name'] ?? '',
                            ),
                            trailing: const Icon(
                              Icons.arrow_forward_ios,
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
