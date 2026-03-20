import 'package:flutter/material.dart';
import 'package:franchise_app/core/app_colors.dart';
import 'package:franchise_app/screens/auth/sign_in_screen.dart';
import 'package:franchise_app/screens/bookings/details/booking_details_screen.dart';
import 'package:franchise_app/screens/inventory/inventory_details_screen.dart';
import 'package:franchise_app/screens/main_navigation_screen.dart';
import 'package:franchise_app/screens/store/store_hub_screen.dart';
import 'package:franchise_app/screens/orders/orders_screen.dart';
import 'package:franchise_app/screens/store/checkout_screen.dart';
import 'package:franchise_app/screens/onboarding/onboarding_screen.dart';
import 'package:franchise_app/screens/technicians/add_technician_screen.dart';
import 'package:franchise_app/screens/technicians/details/technician_details_screen.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:franchise_app/core/global_navigation.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    print("Could not load .env file: $e");
  }
  runApp(const FranchiseApp());
}

final GoRouter _router = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: '/onboarding',
  routes: [
    GoRoute(
      path: '/onboarding',
      builder: (context, state) {
        final showStatus = state.uri.queryParameters['showStatus'] == 'true';
        return OnboardingScreen(showStatus: showStatus);
      },
    ),
    GoRoute(path: '/login', builder: (context, state) => const SignInScreen()),
    GoRoute(
      path: '/dashboard',
      builder: (context, state) => const MainNavigationScreen(),
    ),
    GoRoute(
      path: '/booking-details/:id',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return BookingDetailsScreen(bookingId: id);
      },
    ),
    GoRoute(
      path: '/technician-details/:id',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return TechnicianDetailsScreen(id: id);
      },
    ),
    GoRoute(
      path: '/add-technician',
      builder: (context, state) => const AddTechnicianScreen(),
    ),
    GoRoute(
      path: '/inventory-details/:id',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return InventoryDetailsScreen(id: id);
      },
    ),
    GoRoute(
      path: '/store',
      builder: (context, state) => const StoreHubScreen(),
    ),
    GoRoute(path: '/orders', builder: (context, state) => const OrdersScreen()),
    GoRoute(
      path: '/checkout',
      builder: (context, state) {
        final extras = state.extra as Map<String, dynamic>;
        return CheckoutScreen(
          items: extras['items'] as List<Map<String, dynamic>>,
          totalAmount: extras['totalAmount'] as double,
        );
      },
    ),
  ],
);

class FranchiseApp extends StatelessWidget {
  const FranchiseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
      title: 'FIXXev Franchise',
      theme: ThemeData(
        fontFamily: 'Inter',
        primaryColor: AppColors.primaryGreen,
        scaffoldBackgroundColor: AppColors.scaffoldBackground,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primaryGreen),
        useMaterial3: true,
      ),
    );
  }
}
