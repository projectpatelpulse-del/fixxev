import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_strategy/url_strategy.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'constants/colors.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/stores_screen.dart';
import 'screens/products_screen.dart';
import 'screens/category_screen.dart';

import 'screens/orders_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/report_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/help_screen.dart';
import 'screens/warehouse_management_screen.dart';
import 'screens/stock_requests_screen.dart';
import 'screens/purchase_screen.dart';
import 'screens/parties_screen.dart';
import 'screens/invoices/sales_invoice_screen.dart';
import 'screens/invoices/expense_invoice_screen.dart';
import 'screens/invoices/delivery_challan_screen.dart';
import 'screens/invoices/bill_to_supply_screen.dart';

import 'services/notification_manager.dart';
import 'services/profile_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  setPathUrlStrategy();
  // Pre-initialize notifications to catch events early
  NotificationManager().init();
  ProfileManager().init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FIXXEV',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: AppColors.mainBackground,
        textTheme: GoogleFonts.outfitTextTheme(
          Theme.of(context).textTheme,
        ),
        useMaterial3: true,
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => Title(
              title: 'FIXXEV',
              color: Colors.black,
              child: const AuthWrapper(),
            ),
        '/login': (context) => Title(
              title: 'FIXXEV - Login',
              color: Colors.black,
              child: const LoginScreen(),
            ),
        '/dashboard': (context) => Title(
              title: 'FIXXEV - Dashboard',
              color: Colors.black,
              child: const DashboardScreen(),
            ),
        '/stores': (context) => Title(
              title: 'FIXXEV - Franchises',
              color: Colors.black,
              child: const StoresScreen(),
            ),
        '/products': (context) {
          final initialStatus =
              ModalRoute.of(context)?.settings.arguments as String?;
          return Title(
            title: 'FIXXEV - Products',
            color: Colors.black,
            child: ProductsScreen(initialStatus: initialStatus),
          );
        },
        '/category': (context) => Title(
              title: 'FIXXEV - Category',
              color: Colors.black,
              child: const CategoryScreen(),
            ),
        '/orders': (context) => Title(
              title: 'FIXXEV - Orders',
              color: Colors.black,
              child: const OrdersScreen(),
            ),
        '/report': (context) => Title(
              title: 'FIXXEV - Report',
              color: Colors.black,
              child: const ReportScreen(),
            ),
        '/profile': (context) => Title(
              title: 'FIXXEV - Profile',
              color: Colors.black,
              child: const ProfileScreen(),
            ),
        '/settings': (context) => Title(
              title: 'FIXXEV - Settings',
              color: Colors.black,
              child: const SettingsScreen(),
            ),
        '/help': (context) => Title(
              title: 'FIXXEV - Help',
              color: Colors.black,
              child: const HelpScreen(),
            ),
        '/warehouse': (context) => Title(
              title: 'FIXXEV - Warehouse',
              color: Colors.black,
              child: const WarehouseManagementScreen(),
            ),
        '/stock-requests': (context) => Title(
              title: 'FIXXEV - Stock Requests',
              color: Colors.black,
              child: const StockRequestsScreen(),
            ),
        '/purchase': (context) => Title(
              title: 'FIXXEV - Purchase',
              color: Colors.black,
              child: const PurchaseScreen(),
            ),
        '/parties': (context) => Title(
              title: 'FIXXEV - Parties',
              color: Colors.black,
              child: const PartiesScreen(),
            ),
        '/sales-invoices': (context) => Title(
              title: 'FIXXEV - Sales Invoices',
              color: Colors.black,
              child: const SalesInvoiceScreen(),
            ),
        '/expense-invoices': (context) => Title(
              title: 'FIXXEV - Expense Invoices',
              color: Colors.black,
              child: const ExpenseInvoiceScreen(),
            ),
        '/delivery-challans': (context) => Title(
              title: 'FIXXEV - Delivery Challans',
              color: Colors.black,
              child: const DeliveryChallanScreen(),
            ),
        '/bill-to-supply': (context) => Title(
              title: 'FIXXEV - Bill To Supply',
              color: Colors.black,
              child: const BillToSupplyScreen(),
            ),
      },
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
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
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
