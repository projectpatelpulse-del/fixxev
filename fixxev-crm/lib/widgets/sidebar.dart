import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../services/api_service.dart';

import 'package:shared_preferences/shared_preferences.dart';

class Sidebar extends StatefulWidget {
  final String activePage;
  final bool isDrawer;
  const Sidebar({
    super.key,
    this.activePage = 'Dashboard',
    this.isDrawer = false,
  });

  @override
  State<Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> {
  String _role = 'super_admin';

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _role = prefs.getString('role') ?? 'super_admin';
    });
  }

  @override
  Widget build(BuildContext context) {
    bool isWarehouseAdmin = _role == 'warehouse_admin';
    bool isFranchiseAdmin = _role == 'franchise_admin';
    bool isSuperAdmin = !isWarehouseAdmin && !isFranchiseAdmin;

    return Container(
      color: AppColors.sidebarBackground,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Center(
              child: Image.asset(
                'assets/images/logo.png',
                height: 160,
                fit: BoxFit.contain,
              ),
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                _buildSectionHeader('DISCOVER'),
                _SidebarMenuItem(
                  icon: Icons.dashboard,
                  title: 'Dashboard',
                  isActive: widget.activePage == 'Dashboard',
                  onTap: () =>
                      Navigator.of(context).pushReplacementNamed('/dashboard'),
                ),
                if (isSuperAdmin)
                  _SidebarMenuItem(
                    icon: Icons.business_center_outlined,
                    title: 'Franchises',
                    isActive: widget.activePage == 'Franchises',
                    onTap: () =>
                        Navigator.of(context).pushReplacementNamed('/stores'),
                  ),
                if (isFranchiseAdmin)
                  _SidebarMenuItem(
                    icon: Icons.business_center_outlined,
                    title: 'Franchise',
                    isActive: widget.activePage == 'Franchises',
                    onTap: () =>
                        Navigator.of(context).pushReplacementNamed('/stores'),
                  ),
                if (isSuperAdmin || isWarehouseAdmin)
                  _SidebarMenuItem(
                    icon: Icons.warehouse_outlined,
                    title: 'Warehouse',
                    isActive: widget.activePage == 'Warehouse',
                    onTap: () => Navigator.of(context)
                        .pushReplacementNamed('/warehouse'),
                  ),
                if (isWarehouseAdmin)
                  _SidebarMenuItem(
                    icon: Icons.assignment_outlined,
                    title: 'Stock Requests',
                    isActive: widget.activePage == 'Stock Requests',
                    onTap: () => Navigator.of(context)
                        .pushReplacementNamed('/stock-requests'),
                  ),
                const SizedBox(height: 20),
                _buildSectionHeader('INVENTORY'),
                _SidebarMenuItem(
                  icon: Icons.inventory_2_outlined,
                  title: 'Products',
                  isActive: widget.activePage == 'Products',
                  onTap: () =>
                      Navigator.of(context).pushReplacementNamed('/products'),
                ),
                if (isSuperAdmin)
                  _SidebarMenuItem(
                    icon: Icons.add_box_outlined,
                    title: 'New Products',
                    isActive: widget.activePage == 'New Products',
                    onTap: () => Navigator.of(context)
                        .pushReplacementNamed('/new-products'),
                  ),
                if (isSuperAdmin)
                  _SidebarMenuItem(
                    icon: Icons.add_shopping_cart_outlined,
                    title: 'Purchases',
                    isActive: widget.activePage == 'Inventory Purchase' ||
                        widget.activePage == 'Inventory',
                    onTap: () =>
                        Navigator.of(context).pushReplacementNamed('/purchase'),
                  ),
                if (isSuperAdmin || isFranchiseAdmin)
                  _SidebarMenuItem(
                    icon: Icons.category_outlined,
                    title: 'Category',
                    isActive: widget.activePage == 'Category',
                    onTap: () =>
                        Navigator.of(context).pushReplacementNamed('/category'),
                  ),
                _SidebarMenuItem(
                  icon: Icons.shopping_cart_outlined,
                  title: 'Orders',
                  isActive: widget.activePage == 'Orders',
                  onTap: () =>
                      Navigator.of(context).pushReplacementNamed('/orders'),
                ),
                if (isSuperAdmin) ...[
                  const SizedBox(height: 20),
                  _buildSectionHeader('PARTIES'),
                  _SidebarMenuItem(
                    icon: Icons.people_outline,
                    title: 'Party Details',
                    isActive: widget.activePage == 'Parties',
                    onTap: () =>
                        Navigator.of(context).pushReplacementNamed('/parties'),
                    trailing: IconButton(
                      icon: const Icon(Icons.add, size: 18),
                      onPressed: () {
                        Navigator.of(context)
                            .pushReplacementNamed('/parties', arguments: 'add');
                      },
                    ),
                  ),
                ],
                if (isSuperAdmin)
                  _SidebarMenuItem(
                    icon: Icons.assessment_outlined,
                    title: 'Report',
                    isActive: widget.activePage == 'Report',
                    onTap: () =>
                        Navigator.of(context).pushReplacementNamed('/report'),
                  ),
                const SizedBox(height: 20),
                _buildSectionHeader('SETTINGS'),
                _SidebarMenuItem(
                  icon: Icons.settings_outlined,
                  title: 'Settings',
                  isActive: widget.activePage == 'Settings',
                  onTap: () =>
                      Navigator.of(context).pushReplacementNamed('/settings'),
                ),
                _SidebarMenuItem(
                  icon: Icons.help_outline,
                  title: 'Help',
                  isActive: widget.activePage == 'Help',
                  onTap: () =>
                      Navigator.of(context).pushReplacementNamed('/help'),
                ),
              ],
            ),
          ),
          _SidebarMenuItem(
            icon: Icons.logout,
            title: 'Logout',
            isLogout: true,
            onTap: () async {
              await ApiService().logout();
              if (context.mounted) {
                Navigator.of(context).pushNamedAndRemoveUntil(
                  '/login',
                  (route) => false,
                );
              }
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.inactiveIcon,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _SidebarMenuItem extends StatefulWidget {
  final IconData icon;
  final String title;
  final bool isActive;
  final bool isLogout;
  final VoidCallback onTap;
  final Widget? trailing;

  const _SidebarMenuItem({
    required this.icon,
    required this.title,
    this.isActive = false,
    this.isLogout = false,
    required this.onTap,
    this.trailing,
  });

  @override
  State<_SidebarMenuItem> createState() => _SidebarMenuItemState();
}

class _SidebarMenuItemState extends State<_SidebarMenuItem> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final bool useRedHover = widget.isLogout;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(
          color: widget.isActive
              ? Colors.white
              : (_isHovered
                  ? (useRedHover
                      ? Colors.red.withOpacity(0.1)
                      : Colors.white.withOpacity(0.05))
                  : Colors.transparent),
          borderRadius: BorderRadius.circular(8),
        ),
        child: ListTile(
          onTap: widget.onTap,
          leading: Icon(
            widget.icon,
            color: widget.isActive
                ? AppColors.primary
                : (useRedHover && _isHovered
                    ? Colors.red
                    : AppColors.inactiveIcon),
          ),
          title: Text(
            widget.title,
            style: TextStyle(
              color: widget.isActive
                  ? AppColors.primary
                  : (useRedHover && _isHovered
                      ? Colors.red
                      : AppColors.inactiveIcon),
              fontWeight: widget.isActive ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
          trailing: widget.trailing,
          dense: true,
        ),
      ),
    );
  }
}
