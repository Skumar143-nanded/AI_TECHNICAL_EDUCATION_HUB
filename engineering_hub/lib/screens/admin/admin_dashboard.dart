import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/api_service.dart';
import '../../widgets/notification_bell.dart';
import '../modules/notifications_screen.dart';
import 'hod_management_screen.dart';
import 'lecturer_management_screen.dart';
import 'student_management_screen.dart';
import '../modules/branches_screen.dart';
import '../modules/courses_screen.dart';
import 'admin_subject_management_screen.dart';
import 'program_management_screen.dart';
import 'reports_analytics_screen.dart';

class AdminDashboard extends StatefulWidget {
  final UserModel user;
  final VoidCallback? onLogout;

  const AdminDashboard({
    super.key,
    required this.user,
    this.onLogout,
  });

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  static const Color background = Color(0xFFFFF3E8);
  static const Color lightOrange = Color(0xFFFFE0C2);
  static const Color primary = Color(0xFFE98236);
  static const Color darkOrange = Color(0xFFB85C18);
  static const Color textColor = Color(0xFF493629);

  int selectedIndex = 0;

  bool isLoading = true;
  String? errorMessage;
  String adminName = 'Admin';

  int totalStudents = 0;
  int totalLecturers = 0;
  int totalUsers = 0;
  int totalAdmins = 0;

  final List<Map<String, dynamic>> menuItems = [
    {'title': 'Dashboard', 'icon': Icons.dashboard_outlined},
    {'title': 'College Profile', 'icon': Icons.account_balance_outlined},
    {'title': 'Program Management', 'icon': Icons.school_outlined},
    {'title': 'Branch Management', 'icon': Icons.account_tree_outlined},
    {'title': 'Course Management', 'icon': Icons.menu_book_outlined},
    {'title': 'HOD Management', 'icon': Icons.supervisor_account_outlined},
    {'title': 'Lecturer Management', 'icon': Icons.person_outline},
    {'title': 'Student Management', 'icon': Icons.groups_outlined},
    {'title': 'Subject Management', 'icon': Icons.library_books_outlined},
    {'title': 'Syllabus Management', 'icon': Icons.description_outlined},
    {'title': 'Learning Content', 'icon': Icons.school_outlined},
    {'title': 'Reports & Analytics', 'icon': Icons.analytics_outlined},
    {'title': 'Notifications', 'icon': Icons.notifications_outlined},
    {'title': 'Settings & Security', 'icon': Icons.settings_outlined},
  ];

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  // ==========================================
  // LOAD LIVE ADMIN DASHBOARD DATA
  // ==========================================

  Future<void> loadDashboard() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await ApiService.getData(
        '/admin/dashboard',
        token: widget.user.token ?? '',
      );

      if (response is! Map) {
        throw Exception('Invalid dashboard response');
      }

      if (!mounted) return;

      setState(() {
        adminName = response['admin_name']?.toString() ?? 'Admin';

        totalStudents =
            int.tryParse(response['total_students'].toString()) ?? 0;

        totalLecturers =
            int.tryParse(response['total_lecturers'].toString()) ?? 0;

        totalUsers = int.tryParse(response['total_users'].toString()) ?? 0;

        totalAdmins = int.tryParse(response['total_admins'].toString()) ?? 0;

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  List<Map<String, dynamic>> get statistics => [
        {
          'title': 'Total Students',
          'value': totalStudents,
          'icon': Icons.groups,
        },
        {
          'title': 'Total Lecturers',
          'value': totalLecturers,
          'icon': Icons.person,
        },
        {
          'title': 'Total Users',
          'value': totalUsers,
          'icon': Icons.people_alt,
        },
        {
          'title': 'Total Admins',
          'value': totalAdmins,
          'icon': Icons.admin_panel_settings,
        },
      ];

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
          IconButton(
            tooltip: 'Refresh Dashboard',
            onPressed: isLoading ? null : loadDashboard,
            icon: const Icon(Icons.refresh),
          ),
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: CircleAvatar(
              backgroundColor: lightOrange,
              child: Icon(Icons.person, color: darkOrange),
            ),
          ),
        ],
      ),
      drawer: _buildDrawer(),
      body: selectedIndex == 0
          ? _buildDashboard()
          : selectedIndex == 2
              ? ProgramManagementScreen(user: widget.user)
              : selectedIndex == 3
                  ? BranchesScreen(user: widget.user)
                  : selectedIndex == 4
                      ? CoursesScreen(user: widget.user)
                      : selectedIndex == 5
                          ? HodManagementScreen(user: widget.user)
                          : selectedIndex == 6
                              ? LecturerManagementScreen(user: widget.user)
                              : selectedIndex == 7
                                  ? StudentManagementScreen(user: widget.user)
                                  : selectedIndex == 8
                                      ? AdminSubjectManagementScreen(
                                          user: widget.user)
                                      : selectedIndex == 11
                                          ? ReportsAnalyticsScreen(user: widget.user)
                                          : selectedIndex == 12
                                              ? NotificationsScreen(user: widget.user)
                                              : _buildModulePage(),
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
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.school, size: 32, color: primary),
                ),
                SizedBox(height: 12),
                Text(
                  'AI TECHNICAL',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 19,
                    color: textColor,
                  ),
                ),
                Text(
                  'EDUCATION HUB',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: darkOrange,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'College Administration',
                  style: TextStyle(color: textColor),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 10),
              itemCount: menuItems.length,
              itemBuilder: (context, index) {
                final item = menuItems[index];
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
                      item['icon'] as IconData,
                      color: selected ? darkOrange : Colors.grey[700],
                    ),
                    title: Text(
                      item['title'] as String,
                      style: TextStyle(
                        color: selected ? darkOrange : textColor,
                        fontWeight:
                            selected ? FontWeight.bold : FontWeight.w500,
                      ),
                    ),
                    onTap: () {
                      setState(() => selectedIndex = index);
                      Navigator.pop(context);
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

              if (widget.onLogout != null) {
                widget.onLogout!();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Logout callback is not connected.'),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: primary),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                size: 55,
                color: darkOrange,
              ),
              const SizedBox(height: 15),
              const Text(
                'Unable to load dashboard',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: loadDashboard,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
             'Welcome, Admin!',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Manage your college from one place.',
            style: TextStyle(color: Colors.grey, fontSize: 14),
          ),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 900
                  ? 4
                  : constraints.maxWidth > 550
                      ? 2
                      : 1;

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: statistics.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 15,
                  mainAxisSpacing: 15,
                  childAspectRatio: columns == 1 ? 3.0 : 1.8,
                ),
                itemBuilder: (context, index) {
                  return _buildStatCard(statistics[index]);
                },
              );
            },
          ),
          const SizedBox(height: 28),
          const Text(
            'College Administration',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          const SizedBox(height: 15),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 800 ? 3 : 2;

              final items = [
                [Icons.school, 'Program Management', 2],
                [Icons.account_tree, 'Branch Management', 3],
                [Icons.menu_book, 'Course Management', 4],
                [Icons.supervisor_account, 'HOD Management', 5],
                [Icons.person, 'Lecturer Management', 6],
                [Icons.groups, 'Student Management', 7],
                [Icons.menu_book, 'Subject Management', 8],
                [Icons.analytics, 'Reports & Analytics', 11],
              ];

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.7,
                ),
                itemBuilder: (context, index) {
                  final item = items[index];

                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      setState(() {
                        selectedIndex = item[2] as int;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: lightOrange),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            item[0] as IconData,
                            color: primary,
                            size: 30,
                          ),
                          const SizedBox(height: 9),
                          Text(
                            item[1] as String,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: textColor,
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

  Widget _buildStatCard(Map<String, dynamic> item) {
    return Container(
      padding: const EdgeInsets.all(16),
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
          CircleAvatar(
            backgroundColor: lightOrange,
            child: Icon(item['icon'] as IconData, color: darkOrange),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['title'] as String,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${item['value']}',
                  style: const TextStyle(
                    color: textColor,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModulePage() {
    final title = menuItems[selectedIndex]['title'] as String;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.construction_outlined,
              size: 60,
              color: primary,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'This management module will be connected '
              'to its API in the next implementation step.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                setState(() => selectedIndex = 0);
              },
              icon: const Icon(Icons.dashboard),
              label: const Text('Back to Dashboard'),
            ),
          ],
        ),
      ),
    );
  }
}



