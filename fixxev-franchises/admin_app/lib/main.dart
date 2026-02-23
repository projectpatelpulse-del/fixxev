import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/franchises_screen.dart';
import 'screens/franchise_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/analytics_screen.dart';

import 'widgets/admin_layout.dart';
import 'screens/under_construction_screen.dart';
import 'screens/users/users_screen.dart';
import 'screens/users/user_detail_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/services_management_screen.dart';
import 'screens/bookings_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/service_requests_screen.dart';
import 'screens/offers_management_screen.dart';
import 'screens/tips_management_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Try to load .env file, but don't fail if it doesn't exist
  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    // .env file not found, will use default values
    print('Warning: .env file not found, using default API URL');
  }

  runApp(const FixxevAdminApp());
}

class FixxevAdminApp extends StatelessWidget {
  const FixxevAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fixxev Admin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4F46E5),
          brightness: Brightness.light,
        ),
        textTheme: GoogleFonts.plusJakartaSansTextTheme(),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        useMaterial3: true,
      ),
      home: const AuthCheck(),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/dashboard': (context) => const AdminLayout(
          currentRoute: '/dashboard',
          child: DashboardScreen(),
        ),
        '/franchises': (context) => const AdminLayout(
          currentRoute: '/franchises',
          child: FranchisesScreen(),
        ),
        '/users': (context) =>
            const AdminLayout(currentRoute: '/users', child: UsersScreen()),
        '/system_users': (context) => const AdminLayout(
          currentRoute: '/system_users',
          child: FeatureUnderConstructionScreen(
            title: 'System Users & RBAC',
            icon: Icons.admin_panel_settings_rounded,
          ),
        ),
        // Operations
        '/technicians': (context) => const AdminLayout(
          currentRoute: '/technicians',
          child: FeatureUnderConstructionScreen(
            title: 'Technician Management',
            icon: Icons.engineering_rounded,
          ),
        ),
        '/bookings': (context) => const AdminLayout(
          currentRoute: '/bookings',
          child: AdminBookingsScreen(),
        ),
        '/inventory': (context) => const AdminLayout(
          currentRoute: '/inventory',
          child: FeatureUnderConstructionScreen(
            title: 'Inventory & Parts',
            icon: Icons.inventory_2_rounded,
          ),
        ),
        '/services': (context) => const AdminLayout(
          currentRoute: '/services',
          child: ServicesManagementScreen(),
        ),
        '/ev_database': (context) => const AdminLayout(
          currentRoute: '/ev_database',
          child: FeatureUnderConstructionScreen(
            title: 'EV Database',
            icon: Icons.electric_car_rounded,
          ),
        ),
        '/service_requests': (context) => const AdminLayout(
          currentRoute: '/service_requests',
          child: ServiceRequestsScreen(),
        ),
        // Finance
        '/finance': (context) => const AdminLayout(
          currentRoute: '/finance',
          child: FeatureUnderConstructionScreen(
            title: 'Finance & Payouts',
            icon: Icons.account_balance_wallet_rounded,
          ),
        ),
        '/warranty': (context) => const AdminLayout(
          currentRoute: '/warranty',
          child: FeatureUnderConstructionScreen(
            title: 'Warranty & Claims',
            icon: Icons.verified_user_rounded,
          ),
        ),
        '/insurance': (context) => const AdminLayout(
          currentRoute: '/insurance',
          child: FeatureUnderConstructionScreen(
            title: 'Insurance Claims',
            icon: Icons.health_and_safety_rounded,
          ),
        ),
        // Engagement
        '/notifications': (context) => const AdminLayout(
          currentRoute: '/notifications',
          child: AdminNotificationsScreen(),
        ),
        '/offers': (context) => const AdminLayout(
          currentRoute: '/offers',
          child: OffersManagementScreen(),
        ),
        '/expert_tips': (context) => const AdminLayout(
          currentRoute: '/expert_tips',
          child: TipsManagementScreen(),
        ),
        '/content': (context) => const AdminLayout(
          currentRoute: '/content',
          child: FeatureUnderConstructionScreen(
            title: 'Content Management',
            icon: Icons.article_rounded,
          ),
        ),
        '/ratings': (context) => const AdminLayout(
          currentRoute: '/ratings',
          child: FeatureUnderConstructionScreen(
            title: 'Ratings & Complaints',
            icon: Icons.star_half_rounded,
          ),
        ),
        // Analytics & System
        '/reports': (context) => const AdminLayout(
          currentRoute: '/reports',
          child: AnalyticsScreen(),
        ),
        '/geo': (context) => const AdminLayout(
          currentRoute: '/geo',
          child: FeatureUnderConstructionScreen(
            title: 'Geo / Regional',
            icon: Icons.map_rounded,
          ),
        ),
        '/audit_logs': (context) => const AdminLayout(
          currentRoute: '/audit_logs',
          child: FeatureUnderConstructionScreen(
            title: 'Audit Logs',
            icon: Icons.history_edu_rounded,
          ),
        ),
        '/settings': (context) => const AdminLayout(
          currentRoute: '/settings',
          child: SettingsScreen(),
        ),
      },
      onGenerateRoute: (settings) {
        if (settings.name?.startsWith('/franchise/') == true) {
          final id = settings.name!.split('/').last;
          return MaterialPageRoute(
            builder: (context) => AdminLayout(
              currentRoute: '/franchises',
              child: FranchiseDetailScreen(franchiseId: id),
            ),
          );
        }
        if (settings.name?.startsWith('/user/') == true) {
          final id = settings.name!.split('/').last;
          return MaterialPageRoute(
            builder: (context) => AdminLayout(
              currentRoute: '/users',
              child: UserDetailScreen(userId: id),
            ),
          );
        }
        return null;
      },
    );
  }
}

class AuthCheck extends StatefulWidget {
  const AuthCheck({super.key});

  @override
  State<AuthCheck> createState() => _AuthCheckState();
}

class _AuthCheckState extends State<AuthCheck> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    await Future.delayed(const Duration(milliseconds: 500));
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (mounted) {
      if (token != null && token.isNotEmpty) {
        Navigator.pushReplacementNamed(context, '/dashboard');
      } else {
        Navigator.pushReplacementNamed(context, '/login');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
