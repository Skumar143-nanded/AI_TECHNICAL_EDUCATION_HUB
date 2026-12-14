
import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../services/api_service.dart';

class ProjectsScreen extends StatefulWidget {
  final UserModel user;

  const ProjectsScreen({
    super.key,
    required this.user,
  });

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  List<dynamic> projects = [];
  bool isLoading = true;
  String selectedType = 'all';
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadProjects();
  }

  Future<void> loadProjects() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final result = await ApiService.getData(
        '/projects/',
        token: widget.user.token ?? '',
      );

      if (!mounted) return;

      setState(() {
        projects = result is List ? result : [];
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

  List<dynamic> get filteredProjects {
    if (selectedType == 'all') return projects;

    return projects.where((project) {
      return (project['project_type'] ?? 'mini')
              .toString()
              .toLowerCase() ==
          selectedType;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mini & Major Projects'),
        backgroundColor: const Color(0xFF123B70),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadProjects,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 15),

          Wrap(
            spacing: 10,
            children: [
              ChoiceChip(
                label: const Text('All Projects'),
                selected: selectedType == 'all',
                onSelected: (_) {
                  setState(() => selectedType = 'all');
                },
              ),
              ChoiceChip(
                label: const Text('Mini Projects'),
                selected: selectedType == 'mini',
                onSelected: (_) {
                  setState(() => selectedType = 'mini');
                },
              ),
              ChoiceChip(
                label: const Text('Major Projects'),
                selected: selectedType == 'major',
                onSelected: (_) {
                  setState(() => selectedType = 'major');
                },
              ),
            ],
          ),

          const SizedBox(height: 10),

          Expanded(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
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
                    : filteredProjects.isEmpty
                        ? const Center(
                            child: Text(
                              'No Projects Available',
                              style: TextStyle(fontSize: 17),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: filteredProjects.length,
                            itemBuilder: (context, index) {
                              final project =
                                  filteredProjects[index];

                              return Card(
                                elevation: 3,
                                margin: const EdgeInsets.only(
                                  bottom: 12,
                                ),
                                child: ExpansionTile(
                                  leading: const Icon(
                                    Icons.engineering,
                                    color: Color(0xFF123B70),
                                    size: 30,
                                  ),
                                  title: Text(
                                    project['title']?.toString() ??
                                        'Untitled Project',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${(project['project_type'] ?? 'mini').toString().toUpperCase()} PROJECT',
                                  ),
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Description: ${project['description'] ?? 'Not available'}',
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            'Technology: ${project['technology'] ?? 'Not specified'}',
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            'Difficulty: ${project['difficulty'] ?? 'Beginner'}',
                                          ),
                                          if (project['file_url'] != null &&
                                              project['file_url']
                                                  .toString()
                                                  .isNotEmpty) ...[
                                            const SizedBox(height: 8),
                                            SelectableText(
                                              'Project File: ${project['file_url']}',
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
