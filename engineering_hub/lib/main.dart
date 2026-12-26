
import 'package:flutter/material.dart';

import 'models/user_model.dart';
import 'screens/auth/login_screen.dart';
import 'screens/student/student_dashboard.dart';
import 'screens/lecturer/lecturer_dashboard.dart';
import 'screens/admin/admin_dashboard.dart';
import 'screens/hod/hod_dashboard.dart';

// =====================================================
// AI TECHNICAL EDUCATION HUB - SAFFRON COLOUR PALETTE
// =====================================================

class AppColors {
  static const Color primary = Color(0xFFE87516);
  static const Color primaryDark = Color(0xFFB94E08);

  static const Color background = Color(0xFFFFF8EF);
  static const Color card = Color(0xFFFFFDF9);

  static const Color golden = Color(0xFFFFB45C);
  static const Color lightGolden = Color(0xFFFFE5C2);

  static const Color textPrimary = Color(0xFF493629);
  static const Color textSecondary = Color(0xFF65748B);

  static const Color border = Color(0xFFFFD5A6);
  static const Color white = Colors.white;
}

// =====================================================
// CENTRAL APP THEME
// =====================================================

ThemeData buildAITechnicalTheme() {
  const colorScheme = ColorScheme.light(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    secondary: AppColors.golden,
    onSecondary: AppColors.primaryDark,
    surface: AppColors.card,
    onSurface: AppColors.textPrimary,
    error: Color(0xFFB3261E),
    onError: Colors.white,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: AppColors.background,
    primaryColor: AppColors.primary,

    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.primaryDark,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: AppColors.primaryDark,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    ),

    cardTheme: CardThemeData(
      color: AppColors.card,
      elevation: 2,
      shadowColor: AppColors.golden.withValues(alpha: 0.18),
      margin: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(
          color: AppColors.border,
          width: 0.7,
        ),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 15,
      ),
      hintStyle: const TextStyle(
        color: AppColors.textSecondary,
      ),
      labelStyle: const TextStyle(
        color: AppColors.primaryDark,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: AppColors.border,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: AppColors.border,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: AppColors.primary,
          width: 1.8,
        ),
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
        padding: const EdgeInsets.symmetric(
          horizontal: 22,
          vertical: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 15,
        ),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primaryDark,
        side: const BorderSide(
          color: AppColors.golden,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 13,
        ),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primaryDark,
      ),
    ),

    floatingActionButtonTheme:
        const FloatingActionButtonThemeData(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
    ),

    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 0.8,
    ),

    iconTheme: const IconThemeData(
      color: AppColors.primary,
    ),

    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        color: AppColors.primaryDark,
        fontWeight: FontWeight.bold,
      ),
      headlineMedium: TextStyle(
        color: AppColors.primaryDark,
        fontWeight: FontWeight.bold,
      ),
      titleLarge: TextStyle(
        color: AppColors.primaryDark,
        fontWeight: FontWeight.bold,
      ),
      titleMedium: TextStyle(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: TextStyle(
        color: AppColors.textPrimary,
      ),
      bodyMedium: TextStyle(
        color: AppColors.textSecondary,
      ),
    ),
  );
}

// =====================================================
// MAIN
// =====================================================

void main() {
  runApp(const AITechnicalEducationHub());
}

class AITechnicalEducationHub extends StatelessWidget {
  const AITechnicalEducationHub({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AI Technical Education Hub',
      theme: buildAITechnicalTheme(),
      home: const AppEntry(),
    );
  }
}

// =====================================================
// APP ENTRY
// =====================================================

class AppEntry extends StatefulWidget {
  const AppEntry({super.key});

  @override
  State<AppEntry> createState() => _AppEntryState();
}

class _AppEntryState extends State<AppEntry> {
  UserModel? currentUser;

  void handleLogin(UserModel user) {
    setState(() {
      currentUser = user;
    });
  }

  void logout() {
    setState(() {
      currentUser = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (currentUser == null) {
      return LoginScreen(onLogin: handleLogin);
    }

    switch (currentUser!.role) {
      case 'student':
        return StudentDashboard(
          user: currentUser!,
          onLogout: logout,
        );

      case 'lecturer':
        return LecturerDashboard(
          user: currentUser!,
          onLogout: logout,
        );
      case 'hod':
         return HodDashboard(
           user: currentUser!,
           onLogout: logout,
       );
      case 'admin':
        return AdminDashboard(
          user: currentUser!,
          onLogout: logout,
        );

      default:
        return Scaffold(
          appBar: AppBar(
            title: const Text('Access Denied'),
          ),
          body: Center(
            child: Text(
              'Unknown user role: ${currentUser!.role}',
              textAlign: TextAlign.center,
            ),
          ),
        );
    }
  }
}
