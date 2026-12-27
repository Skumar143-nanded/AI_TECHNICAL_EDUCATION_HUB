
import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../widgets/notification_bell.dart';
import '../modules/module_screen.dart';

class LecturerDashboard extends StatefulWidget {
  final UserModel user;
  final VoidCallback onLogout;

  const LecturerDashboard({
    super.key,
    required this.user,
    required this.onLogout,
  });

  @override
  State<LecturerDashboard> createState() =>
      _LecturerDashboardState();
}

class _LecturerDashboardState extends State<LecturerDashboard> {
  static const Color background = Color(0xFFFFF3E8);
  static const Color lightOrange = Color(0xFFFFE0C2);
  static const Color primary = Color(0xFFE98236);
  static const Color darkOrange = Color(0xFFB85C18);
  static const Color textColor = Color(0xFF493629);

  int selectedIndex = 0;

  final List<Map<String, dynamic>> menuItems = [
    {
      'title': 'Dashboard',
      'icon': Icons.dashboard_outlined,
    },
    {
      'title': 'Learning Content',
      'icon': Icons.school_outlined,
    },
  ];

  Future<void> confirmLogout() async {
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
            onPressed: () =>
                Navigator.pop(dialogContext, false),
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
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (!mounted) return;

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
            padding: const EdgeInsets.only(right: 16),
            child: Tooltip(
              message: widget.user.name,
              child: CircleAvatar(
                backgroundColor: lightOrange,
                child: const Icon(
                  Icons.person,
                  color: darkOrange,
                ),
              ),
            ),
          ),
        ],
      ),

      drawer: _buildDrawer(),

      body: selectedIndex == 0
          ? _buildDashboard()
          : _buildLearningContent(),
    );
  }

  // ==========================================
  // LECTURER DRAWER
  // ==========================================

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: Colors.white,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(
              20, 45, 20, 25,
            ),
            decoration: const BoxDecoration(
              color: lightOrange,
            ),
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
                  'Lecturer Portal',
                  style: TextStyle(color: textColor),
                ),

                const SizedBox(height: 5),

                Text(
                  widget.user.name,
                  style: const TextStyle(
                    color: darkOrange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(
                vertical: 10,
              ),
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
                      color: selected
                          ? darkOrange
                          : Colors.grey[700],
                    ),
                    title: Text(
                      item['title'] as String,
                      style: TextStyle(
                        color: selected
                            ? darkOrange
                            : textColor,
                        fontWeight: selected
                            ? FontWeight.bold
                            : FontWeight.w500,
                      ),
                    ),
                    onTap: () {
                      setState(() {
                        selectedIndex = index;
                      });

                      Navigator.pop(context);
                    },
                  ),
                );
              },
            ),
          ),

          const Divider(),

          ListTile(
            leading: const Icon(
              Icons.logout,
              color: Colors.red,
            ),
            title: const Text(
              'Logout',
              style: TextStyle(color: Colors.red),
            ),
            onTap: () {
              Navigator.pop(context);
              confirmLogout();
            },
          ),
        ],
      ),
    );
  }

  // ==========================================
  // LECTURER DASHBOARD HOME
  // ==========================================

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
            'Manage your teaching and learning resources.',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 28),

          const Text(
            'Teaching Workspace',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),

          const SizedBox(height: 15),

          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 800
                  ? 3
                  : constraints.maxWidth > 550
                      ? 2
                      : 1;

              return GridView.builder(
                shrinkWrap: true,
                physics:
                    const NeverScrollableScrollPhysics(),
                itemCount: 1,
                gridDelegate:
                    SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 15,
                  mainAxisSpacing: 15,
                  childAspectRatio:
                      columns == 1 ? 3.0 : 1.8,
                ),
                itemBuilder: (context, index) {
                  return _buildMenuCard(
                    icon: Icons.school_outlined,
                    title: 'Learning Content',
                    subtitle:
                        'Access your teaching modules',
                    onTap: () {
                      setState(() {
                        selectedIndex = 1;
                      });
                    },
                  );
                },
              );
            },
          ),

          const SizedBox(height: 28),

          const Text(
            'Teaching Modules',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),

          const SizedBox(height: 15),

          _buildModuleContainer(),
        ],
      ),
    );
  }

  // ==========================================
  // MENU CARD
  // ==========================================

  Widget _buildMenuCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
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
              child: Icon(
                icon,
                color: darkOrange,
              ),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),

            const Icon(
              Icons.arrow_forward_ios,
              color: primary,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // LEARNING CONTENT PAGE
  // ==========================================

  Widget _buildLearningContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Learning Content',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Access your teaching and learning modules.',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 24),

          _buildModuleContainer(),
        ],
      ),
    );
  }

  // ==========================================
  // MODULE CONTAINER
  // ==========================================

  Widget _buildModuleContainer() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(5),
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: ModuleScreen(
          role: 'lecturer',
          user: widget.user,
        ),
      ),
    );
  }
}

