import 'package:flutter/material.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:fixxev/core/providers/auth_provider.dart';
import 'package:fixxev/core/utils/url_fixer.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              const SizedBox(height: 24),
              _buildUserInfoCard(user),
              const SizedBox(height: 16),
              _buildVerificationStatus(context, user),
              const SizedBox(height: 24),
              _buildSectionTitle('Vehicle'),
              _buildMenuTile(
                icon: Icons.directions_car_outlined,
                title: 'My Vehicles',
                subtitle: 'Manage your EVs',
                onTap: () => context.go('/app/vehicle'),
              ),
              const SizedBox(height: 24),
              _buildSectionTitle('Bookings & Documents'),
              _buildMenuTile(
                icon: Icons.calendar_today_outlined,
                title: 'My Bookings',
                subtitle: 'View active and past services',
                onTap: () => context.go('/app/bookings'),
              ),
              _buildMenuTile(
                icon: Icons.notifications_none_outlined,
                title: 'Notifications',
                subtitle: 'Real-time updates & alerts',
                onTap: () => context.push('/app/notifications'),
              ),
              _buildMenuTile(
                icon: Icons.location_on_outlined,
                title: 'Saved Addresses',
                subtitle: 'Home, Work, Other',
                onTap: () => context.push('/app/addresses'),
              ),
              _buildMenuTile(
                icon: Icons.description_outlined,
                title: 'Documents & Invoices',
                subtitle: 'Manage RC, Insurance, Warranty',
                onTap: () => context.push('/app/kyc'),
              ),

              const SizedBox(height: 24),
              _buildSectionTitle('Support & Policies'),
              _buildMenuTile(
                icon: Icons.headset_mic_outlined,
                title: 'Help & Support',
                subtitle: 'FAQs, Contact Us',
                onTap: () => context.push('/app/help-support'),
              ),
              _buildMenuTile(
                icon: Icons.policy_outlined,
                title: 'Legal & Policies',
                subtitle: 'Terms, Privacy Policy',
                onTap: () => context.push('/app/legal-policies'),
              ),
              _buildMenuTile(
                icon: Icons.info_outline,
                title: 'About FIXXev',
                subtitle: 'Version 1.0.0',
                onTap: () => context.push('/app/about'),
              ),

              const SizedBox(height: 40),
              _buildLogoutButton(context, authProvider),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Profile',
          style: AppTextStyles.heading2.copyWith(fontWeight: FontWeight.w900),
        ),
        GestureDetector(
          onTap: () => context.push('/app/edit-profile'),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.edit_outlined,
              color: Colors.black87,
              size: 20,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUserInfoCard(UserData? user) {
    return Row(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: AppColors.primaryBlue.withOpacity(0.1),
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.primaryBlue.withOpacity(0.2),
              width: 2,
            ),
            image: user?.photoURL != null && user!.photoURL!.isNotEmpty
                ? DecorationImage(
                    image: NetworkImage(UrlFixer.getImageUrl(user.photoURL)),
                    fit: BoxFit.cover,
                  )
                : null,
          ),
          child: user?.photoURL == null
              ? const Center(
                  child: Icon(
                    Icons.person,
                    size: 40,
                    color: AppColors.primaryBlue,
                  ),
                )
              : null,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user?.displayName ?? 'Welcome User',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                user?.email ?? '',
                style: TextStyle(color: Colors.grey[600], fontSize: 13),
              ),
              if (user?.phoneNumber != null && user!.phoneNumber!.isNotEmpty)
                Text(
                  user.phoneNumber!,
                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVerificationStatus(BuildContext context, UserData? user) {
    return GestureDetector(
      onTap: () => context.push('/app/kyc'),
      child: Row(
        children: [
          _buildTag('Email Verified', true),
          const SizedBox(width: 8),
          _buildTag(
            user?.phoneNumber != null && user!.phoneNumber!.isNotEmpty
                ? 'Phone Verified'
                : 'Phone Pending',
            user?.phoneNumber != null && user!.phoneNumber!.isNotEmpty,
          ),
          const SizedBox(width: 8),
          _buildTag('KYC Documents', true),
        ],
      ),
    );
  }

  Widget _buildTag(String text, bool isVerified) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isVerified
            ? AppColors.secondaryGreen.withOpacity(0.1)
            : Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isVerified
              ? AppColors.secondaryGreen.withOpacity(0.3)
              : Colors.orange.withOpacity(0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isVerified ? Icons.check_circle : Icons.warning_amber_rounded,
            size: 12,
            color: isVerified ? AppColors.secondaryGreen : Colors.orange,
          ),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: isVerified ? AppColors.secondaryGreen : Colors.orange,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w900,
          color: Colors.grey[500],
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[100]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.01),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primaryBlue.withOpacity(0.05),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AppColors.primaryBlue, size: 20),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style: TextStyle(color: Colors.grey[500], fontSize: 12),
              )
            : null,
        trailing: const Icon(Icons.chevron_right, color: Colors.grey, size: 18),
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context, AuthProvider authProvider) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: () {
          authProvider.logout();
          context.go('/app/onboarding');
        },
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          side: BorderSide(color: Colors.red.withOpacity(0.2)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: Colors.red.withOpacity(0.02),
        ),
        child: const Text(
          'Log Out',
          style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
