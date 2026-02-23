import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminSidebar extends StatelessWidget {
  final String currentRoute;
  final Function(String) onNavigate;
  final VoidCallback onLogout;

  const AdminSidebar({
    super.key,
    required this.currentRoute,
    required this.onNavigate,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      height: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Colors.grey.shade200)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(4, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildLogo(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeader('Overview'),
                  _buildMenuItem(
                    'Dashboard',
                    '/dashboard',
                    Icons.dashboard_rounded,
                  ),
                  _buildMenuItem('Users', '/users', Icons.people_rounded),

                  _buildSectionHeader('Operations'),
                  _buildMenuItem(
                    'Franchises',
                    '/franchises',
                    Icons.store_mall_directory_rounded,
                  ),
                  _buildMenuItem(
                    'Service Requests',
                    '/service_requests',
                    Icons.app_registration_rounded,
                  ),
                  _buildMenuItem(
                    'Bookings & Jobs',
                    '/bookings',
                    Icons.calendar_today_rounded,
                  ),
                  _buildMenuItem(
                    'Services',
                    '/services',
                    Icons.miscellaneous_services,
                  ),

                  _buildSectionHeader('Engagement'),
                  _buildMenuItem(
                    'Notifications',
                    '/notifications',
                    Icons.notifications_active_rounded,
                  ),
                  _buildMenuItem(
                    'Offers & Promos',
                    '/offers',
                    Icons.local_offer_rounded,
                  ),
                  _buildMenuItem(
                    'Expert Tips',
                    '/expert_tips',
                    Icons.lightbulb_rounded,
                  ),
                  _buildMenuItem(
                    'Analytics',
                    '/reports',
                    Icons.analytics_rounded,
                  ),

                  _buildSectionHeader('System'),
                  _buildMenuItem(
                    'Settings',
                    '/settings',
                    Icons.settings_rounded,
                  ),
                  _buildMenuItem(
                    'Logout',
                    'logout',
                    Icons.logout_rounded,
                    isLogout: true,
                  ),
                ],
              ),
            ),
          ),
          _buildFooter(),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF4F46E5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.bolt_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'FIXXEV ADMIN',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1E293B),
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: const Color(0xFF94A3B8),
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    String title,
    String route,
    IconData icon, {
    bool isLogout = false,
  }) {
    final isSelected =
        currentRoute == route || (route == '/dashboard' && currentRoute == '/');

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLogout ? onLogout : () => onNavigate(route),
          borderRadius: BorderRadius.circular(8),
          hoverColor: isLogout
              ? Colors.red.withOpacity(0.05)
              : const Color(0xFFF1F5F9),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected
                  ? const Color(0xFF4F46E5).withOpacity(0.08)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isSelected
                    ? const Color(0xFF4F46E5).withOpacity(0.1)
                    : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: isLogout
                      ? Colors.red.shade400
                      : (isSelected
                            ? const Color(0xFF4F46E5)
                            : const Color(0xFF64748B)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: isLogout
                          ? Colors.red.shade400
                          : (isSelected
                                ? const Color(0xFF4F46E5)
                                : const Color(0xFF475569)),
                    ),
                  ),
                ),
                if (isSelected)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color(0xFF4F46E5),
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: Color(0xFFF1F5F9),
            radius: 16,
            child: Icon(Icons.person, size: 16, color: Color(0xFF64748B)),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Super God', // Placeholder, functionality to set name later
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1E293B),
                ),
              ),
              Text(
                'Super Admin',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  color: const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
