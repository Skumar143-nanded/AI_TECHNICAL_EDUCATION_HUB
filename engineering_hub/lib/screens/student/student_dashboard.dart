
import 'package:flutter/material.dart';

import '../../models/user_model.dart';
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

class StudentDashboard extends StatelessWidget {
  final UserModel user;
  final VoidCallback onLogout;

  const StudentDashboard({
    super.key,
    required this.user,
    required this.onLogout,
  });

  // LIGHT GOLDEN + LIGHT YELLOW THEME
  static const Color primaryColor = Color(0xFF123B70);
  static const Color backgroundColor = Color(0xFFFFF8E8);
  static const Color lightYellow = Color(0xFFFFFFE8);
  static const Color cardColor = Color(0xFFFFFDF7);
  static const Color goldenColor = Color(0xFFE8C779);
  static const Color lightGolden = Color(0xFFFFF1CC);

  final List<Map<String, dynamic>> modules = const [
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
        screen = StudentProfileScreen(user: user);
        break;
      case 'Subjects':
        screen = SubjectsScreen(user: user);
        break;
      case 'Theory Notes':
        screen = TheoryNotesScreen(user: user);
        break;
      case 'Practical Manuals':
        screen = PracticalManualsScreen(user: user);
        break;
      case 'Online Coding Lab':
        screen = OnlineCodingLabScreen(user: user);
        break;
      case 'MCQ & University Exam':
        screen = McqExamScreen(user: user);
        break;
      case 'Previous Year Papers':
        screen = PreviousYearPapersScreen(user: user);
        break;
      case 'Video Lectures':
        screen = VideoLecturesScreen(user: user);
        break;
      case 'AI Engineering Tutor':
        screen = AiTutorScreen(user: user);
        break;
      case 'Mini & Major Projects':
        screen = ProjectsScreen(user: user);
        break;
      case 'Viva Questions':
        screen = VivaQuestionsScreen(user: user);
        break;
      case 'Internship & Placement':
        screen = PlacementScreen(user: user);
        break;
      case 'My Subscription':
        screen = SubscriptionScreen(user: user);
        break;
      case 'Notifications':
        screen = NotificationsScreen(user: user);
        break;
      default:
        screen = ModuleScreen(role: 'student', user: user);
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen!),
    );
  }

  void confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: cardColor,
        title: const Text(
          'Logout',
          style: TextStyle(
            color: primaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              'Cancel',
              style: TextStyle(color: primaryColor),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(dialogContext);
              onLogout();
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'GRAMIN AI ENGINEERING HUB',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 2,
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: () => confirmLogout(context),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // STUDENT INFORMATION CARD
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [cardColor, lightYellow],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: goldenColor.withValues(alpha: 0.75),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: primaryColor.withValues(alpha: 0.07),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 29,
                      backgroundColor: primaryColor,
                      child: Icon(
                        Icons.person,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Welcome!',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            user.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            user.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              const Text(
                'Learning Dashboard',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),

              const SizedBox(height: 5),

              const Text(
                'Explore your engineering learning modules.',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.black54,
                ),
              ),

              const SizedBox(height: 18),

              // MODULE GRID
              LayoutBuilder(
                builder: (context, constraints) {
                  final crossAxisCount =
                      constraints.maxWidth > 900
                          ? 4
                          : constraints.maxWidth > 600
                              ? 3
                              : 2;

                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: modules.length,
                    gridDelegate:
                        SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 13,
                      mainAxisSpacing: 13,
                      childAspectRatio: 1.18,
                    ),
                    itemBuilder: (context, index) {
                      final module = modules[index];

                      return Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [cardColor, lightYellow],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(17),
                          border: Border.all(
                            color: goldenColor.withValues(alpha: 0.75),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: primaryColor.withValues(alpha: 0.06),
                              blurRadius: 9,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(17),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(17),
                            onTap: () => openModule(
                              context,
                              module['title'] as String,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: lightGolden,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: goldenColor.withValues(
                                          alpha: 0.55,
                                        ),
                                      ),
                                    ),
                                    child: Icon(
                                      module['icon'] as IconData,
                                      size: 29,
                                      color: primaryColor,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    module['title'] as String,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: primaryColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
