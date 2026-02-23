import 'package:fixxev/appscreens/map/map_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:fixxev/core/providers/auth_provider.dart';

import '../../screens/home/home_screen.dart';
import '../../screens/about/about_screen.dart';
import '../../screens/services/services_page.dart';
import '../../screens/team/team_screen.dart';
import '../../screens/contact/contact_screen.dart';
import '../../screens/business/ckd_dealership_screen.dart';
import '../../screens/business/ckd_container_screen.dart';
import '../../screens/products/products_screen.dart';
import '../../screens/blog/blog_screen.dart';

import '../../screens/maintenance/maintenance_screen.dart';
import '../../core/services/api_service.dart';

// Mobile App Screens
import '../../appscreens/onboarding/onboarding_screen.dart';
import '../../appscreens/home/app_home_screen.dart';
import '../../appscreens/centers/centers_screen.dart';
import '../../appscreens/auth/google_auth_screen.dart';
import '../../appscreens/auth/profile_setup_screen.dart';
import '../../appscreens/bookings/bookings_screen.dart';
import '../../appscreens/vehicle/vehicle_screen.dart';
import '../../appscreens/vehicle/add_vehicle_screen.dart';
import '../../appscreens/profile/profile_screen.dart';
import '../../appscreens/services/services_screen.dart';
import '../../appscreens/profile/edit_profile_screen.dart';
import '../../appscreens/profile/kyc_screen.dart';
import '../../appscreens/centers/franchise_detail_screen.dart';
import '../../appscreens/profile/help_support_screen.dart';
import '../../appscreens/profile/legal_policies_screen.dart';
import '../../appscreens/profile/about_fixxev_screen.dart';
import '../../appscreens/profile/addresses_screen.dart';
import '../../appscreens/notifications/notifications_screen.dart';
import '../../appscreens/offers/offer_detail_screen.dart';
import '../../appscreens/tips/tip_detail_screen.dart';

class AppRouter {
  static final _apiService = ApiService();

  static final router = GoRouter(
    initialLocation: '/app/onboarding',
    refreshListenable: null, // We'll handle refresh via logic if needed
    redirect: (context, state) async {
      // 1. Check Maintenance Mode
      try {
        final settings = await _apiService.getSettings();
        final isMaintenance = settings['maintenanceMode'] ?? false;

        if (isMaintenance && state.uri.path != '/maintenance') {
          return '/maintenance';
        }
        if (!isMaintenance && state.uri.path == '/maintenance') {
          return '/';
        }
      } catch (e) {
        // Skip maintenance check if API fails
      }

      // 2. Auth Logic for Mobile App Routes
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      // Don't redirect until Auth is initialized
      if (!authProvider.isInitialized) return null;

      final isAuthPath = state.uri.path.startsWith('/auth');
      final isAppPath = state.uri.path.startsWith('/app');
      final isOnboarding = state.uri.path == '/app/onboarding';

      if (isAppPath || isAuthPath) {
        if (!authProvider.isAuthenticated) {
          // Allow onboarding and auth screens
          if (!isAuthPath && !isOnboarding) {
            return '/app/onboarding';
          }
        } else {
          // If authenticated and on onboarding/auth, go home
          // UNLESS profile setup is not completed
          if (!authProvider.user!.profileSetupCompleted &&
              state.uri.path != '/auth/profile-setup') {
            return '/auth/profile-setup';
          }

          if (isOnboarding || isAuthPath) {
            if (authProvider.user!.profileSetupCompleted) {
              return '/app/home';
            }
          }
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/maintenance',
        builder: (context, state) => const MaintenanceScreen(),
      ),

      // Website Routes
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      GoRoute(path: '/about', builder: (context, state) => const AboutScreen()),
      GoRoute(
        path: '/services',
        builder: (context, state) => const ServicesPage(),
      ),
      GoRoute(path: '/team', builder: (context, state) => const TeamScreen()),
      GoRoute(
        path: '/contact',
        builder: (context, state) => const ContactScreen(),
      ),
      GoRoute(
        path: '/ckd-dealership',
        builder: (context, state) => const CKDealershipScreen(),
      ),
      GoRoute(
        path: '/ckd-container',
        builder: (context, state) => const CKDContainerScreen(),
      ),
      GoRoute(
        path: '/products',
        builder: (context, state) => const ProductsScreen(),
      ),
      GoRoute(path: '/blog', builder: (context, state) => const BlogScreen()),

      // Mobile App Routes
      GoRoute(
        path: '/app/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/app/home',
        builder: (context, state) => const AppHomeScreen(),
      ),
      GoRoute(path: '/app/map', builder: (context, state) => const MapScreen()),
      GoRoute(
        path: '/app/centers',
        builder: (context, state) => const CentersScreen(),
      ),
      GoRoute(
        path: '/app/centers/detail',
        builder: (context, state) {
          final franchise = state.extra as Map<String, dynamic>;
          return FranchiseDetailScreen(franchise: franchise);
        },
      ),
      GoRoute(
        path: '/app/bookings',
        builder: (context, state) => const BookingsScreen(),
      ),
      GoRoute(
        path: '/app/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/app/vehicle',
        builder: (context, state) => const VehicleScreen(),
      ),
      GoRoute(
        path: '/app/add-vehicle',
        builder: (context, state) => const AddVehicleScreen(),
      ),
      GoRoute(
        path: '/app/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(path: '/app/kyc', builder: (context, state) => const KycScreen()),
      GoRoute(
        path: '/app/edit-profile',
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/app/services',
        builder: (context, state) {
          final category = state.uri.queryParameters['category'];
          return ServicesScreen(initialCategory: category);
        },
      ),
      GoRoute(
        path: '/app/addresses',
        builder: (context, state) => const AddressesScreen(),
      ),
      GoRoute(
        path: '/app/help-support',
        builder: (context, state) => const HelpSupportScreen(),
      ),
      GoRoute(
        path: '/app/legal-policies',
        builder: (context, state) => const LegalPoliciesScreen(),
      ),
      GoRoute(
        path: '/app/about',
        builder: (context, state) => const AboutFixxevScreen(),
      ),
      GoRoute(
        path: '/app/offer-detail',
        builder: (context, state) {
          final offer = state.extra as Map<String, dynamic>;
          return OfferDetailScreen(offer: offer);
        },
      ),
      GoRoute(
        path: '/app/tip-detail',
        builder: (context, state) {
          final tip = state.extra as Map<String, dynamic>;
          return TipDetailScreen(tip: tip);
        },
      ),

      // Auth Routes
      GoRoute(
        path: '/auth/google',
        builder: (context, state) => const GoogleAuthScreen(),
      ),
      GoRoute(
        path: '/auth/profile-setup',
        builder: (context, state) => const ProfileSetupScreen(),
      ),
    ],
  );
}
