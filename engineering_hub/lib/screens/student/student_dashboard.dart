
import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../widgets/notification_bell.dart';
import '../modules/module_screen.dart';
import 'student_profile_screen.dart';
import '../modules/online_coding_lab_screen.dart';
import '../modules/subjects_screen.dart';
import '../modules/theory_notes_screen.dart';
import '../modules/practical_manuals_screen.dart';
import '../modules/mcq_exam_screen.dart';
import '../modules/previous_year_papers_screen.dart';
import '../modules/video_lectures_screen.dart';
import '../modules/ai_tutor_screen.dart';
import '../modules/projects_screen.dart';
import '../modules/viva_questions_screen.dart';
import '../modules/placement_screen.dart';
import '../modules/subscription_screen.dart';
import '../modules/notifications_screen.dart';

class StudentDashboard extends StatefulWidget {
  final UserModel user;
  final VoidCallback onLogout;

  const StudentDashboard({
    super.key,
    required this.user,
    required this.onLogout,
  });

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  static const Color background = Color(0xFFFFF3E8);
  static const Color lightOrange = Color(0xFFFFE0C2);
  static const Color primary = Color(0xFFE98236);
  static const Color darkOrange = Color(0xFFB85C18);
  static const Color textColor = Color(0xFF493629);

  int selectedIndex = 0;

  final List<Map<String, dynamic>> modules = [
    {'title': 'Student Profile', 'icon': Icons.person_outline},
    {'title': 'Subjects', 'icon': Icons.menu_book_outlined},
    {'title': 'Theory Notes', 'icon': Icons.library_books_outlined},
    {'title': 'Practical Manuals', 'icon': Icons.science_outlined},
    {'title': 'Online Coding Lab', 'icon': Icons.code},
    {'title': 'MCQ & University Exam', 'icon': Icons.quiz_outlined},
    {'title': 'Previous Year Papers', 'icon': Icons.description_outlined},
    {'title': 'Video Lectures', 'icon': Icons.play_circle_outline},
    {'title': 'AI Engineering Tutor', 'icon': Icons.smart_toy_outlined},
    {'title': 'Mini & Major Projects', 'icon': Icons.engineering},
    {'title': 'Viva Questions', 'icon': Icons.question_answer_outlined},
    {'title': 'Internship & Placement', 'icon': Icons.work_outline},
    {'title': 'My Subscription', 'icon': Icons.workspace_premium_outlined},
    {'title': 'Notifications', 'icon': Icons.notifications_outlined},
  ];

  void openModule(BuildContext context, String title) {
    Widget? screen;

    switch (title) {
      case 'Student Profile':
        screen = StudentProfileScreen(user: widget.user);
        break;
      case 'Subjects':
        screen = SubjectsScreen(user: widget.user);
        break;
      case 'Theory Notes':
        screen = TheoryNotesScreen(user: widget.user);
        break;
      case 'Practical Manuals':
        screen = PracticalManualsScreen(user: widget.user);
        break;
      case 'Online Coding Lab':
        screen = OnlineCodingLabScreen(user: widget.user);
        break;
      case 'MCQ & University Exam':
        screen = McqExamScreen(user: widget.user);
        break;
      case 'Previous Year Papers':
        screen = PreviousYearPapersScreen(user: widget.user);
        break;
      case 'Video Lectures':
  screen = VideoLecturesScreen(
    user: widget.user,
    role: 'student',
  );
  break;
      case 'AI Engineering Tutor':
        screen = AiTutorScreen(user: widget.user);
        break;
      case 'Mini & Major Projects':
        screen = ProjectsScreen(user: widget.user);
        break;
      case 'Viva Questions':
        screen = VivaQuestionsScreen(user: widget.user);
        break;
      case 'Internship & Placement':
        screen = PlacementScreen(user: widget.user);
        break;
      case 'My Subscription':
        screen = SubscriptionScreen(user: widget.user);
        break;
      case 'Notifications':
        screen = NotificationsScreen(user: widget.user);
        break;
      default:
        screen = ModuleScreen(role: 'student', user: widget.user);
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen!),
    );
  }

  Future<void> confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text(
          'Logout',
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text(
          'Are you sure you want to logout?',
          style: TextStyle(color: textColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: darkOrange),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      widget.onLogout();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: textColor,
        elevation: 1,
        title: const Text(
          'AI Technical Education Hub',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          NotificationBell(user: widget.user),
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: CircleAvatar(
              backgroundColor: lightOrange,
              child: Icon(Icons.person, color: darkOrange),
            ),
          ),
        ],
      ),
      drawer: _buildDrawer(),
      body: _buildDashboard(),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: Colors.white,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 45, 20, 25),
            decoration: const BoxDecoration(color: lightOrange),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white,
                  child: Icon(
                    Icons.school,
                    size: 32,
                    color: primary,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'AI TECHNICAL',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 19,
                    color: textColor,
                  ),
                ),
                const Text(
                  'EDUCATION HUB',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: darkOrange,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Student Portal',
                  style: TextStyle(color: textColor),
                ),
                const SizedBox(height: 5),
                Text(
                  widget.user.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 10),
              itemCount: modules.length + 1,
              itemBuilder: (context, index) {
                final isDashboard = index == 0;
                final moduleIndex = index - 1;

                final title = isDashboard
                    ? 'Dashboard'
                    : modules[moduleIndex]['title'] as String;

                final icon = isDashboard
                    ? Icons.dashboard_outlined
                    : modules[moduleIndex]['icon'] as IconData;

                final selected = selectedIndex == index;

                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  child: ListTile(
                    selected: selected,
                    selectedTileColor: lightOrange,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    leading: Icon(
                      icon,
                      color: selected ? darkOrange : Colors.grey[700],
                    ),
                    title: Text(
                      title,
                      style: TextStyle(
                        color: selected ? darkOrange : textColor,
                        fontWeight:
                            selected ? FontWeight.bold : FontWeight.w500,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context);

                      setState(() {
                        selectedIndex = index;
                      });

                      if (!isDashboard) {
                        openModule(context, title);
                      }
                    },
                  ),
                );
              },
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text(
              'Logout',
              style: TextStyle(color: Colors.red),
            ),
            onTap: () {
              Navigator.pop(context);
              confirmLogout(context);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome, ${widget.user.name}!',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Explore your learning resources from one place.',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: lightOrange),
              boxShadow: [
                BoxShadow(
                  color: Colors.orange.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 27,
                  backgroundColor: lightOrange,
                  child: Icon(
                    Icons.person,
                    color: darkOrange,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Student Information',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        widget.user.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: textColor,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.user.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          const Text(
            'Learning Modules',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          const SizedBox(height: 15),

          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 900
                  ? 4
                  : constraints.maxWidth > 550
                      ? 3
                      : 2;

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: modules.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.7,
                ),
                itemBuilder: (context, index) {
                  final module = modules[index];

                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      openModule(
                        context,
                        module['title'] as String,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: lightOrange),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.orange.withValues(alpha: 0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            module['icon'] as IconData,
                            color: primary,
                            size: 30,
                          ),
                          const SizedBox(height: 9),
                          Text(
                            module['title'] as String,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: textColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

