import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/stat_section.dart';
import '../widgets/charts_section.dart';
import '../widgets/right_panel.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';
import 'orders_screen.dart';
import '../widgets/order_dialogs.dart';
import '../services/notification_manager.dart';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final ApiService _apiService = ApiService();

  Map<String, dynamic> _stats = {};
  List<dynamic> _notifications = [];
  bool _isLoading = true;
  StreamSubscription? _notifSubscription;
  String _role = 'super_admin';

  @override
  void initState() {
    super.initState();
    _loadRole();
    _fetchStats();
    _setupNotificationListener();
  }

  Future<void> _loadRole() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _role = prefs.getString('role') ?? 'super_admin';
    });
  }

  void _setupNotificationListener() {
    _notifSubscription =
        NotificationManager().notificationsStream.listen((notifications) {
      if (notifications.isNotEmpty) {
        final lastNotif = notifications.first;
        // Refresh on new orders or specific refresh triggers (status updates)
        if ((lastNotif['type'] == 'order' && lastNotif['time'] == 'Just now') ||
            lastNotif['type'] == 'refresh_trigger') {
          _fetchStats();
        }
      }
    });
  }

  @override
  void dispose() {
    _notifSubscription?.cancel();
    super.dispose();
  }

  Future<void> _fetchStats() async {
    try {
      final statsData = await _apiService.getDashboardStats();

      if (mounted) {
        setState(() {
          _stats = statsData;
          if (statsData['notifications'] != null) {
            _notifications = List.from(statsData['notifications']);
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching dashboard stats: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);

    // Default values if API fails or is loading
    final totalProducts = _stats['totalProducts']?.toString() ?? '...';
    final totalQuantity = _stats['totalQuantity']?.toString() ?? '...';
    final inStock = _stats['availableStock']?.toString() ?? '...';
    final lowStock = _stats['lowStock']?.toString() ?? '...';
    final outOfStock = _stats['outOfStock']?.toString() ?? '...';

    return Scaffold(
      drawer: !isDesktop
          ? const Drawer(
              child: Sidebar(activePage: 'Dashboard', isDrawer: true))
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop)
            const SizedBox(width: 250, child: Sidebar(activePage: 'Dashboard')),
          Expanded(
            child: Container(
              color: AppColors.mainBackground,
              child: Column(
                children: [
                  if (_isLoading) const LinearProgressIndicator(),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 4,
                          child: SingleChildScrollView(
                            padding: EdgeInsets.all(isMobile ? 16 : 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                DashboardHeader(
                                  user: _stats['adminProfile'],
                                  notifications: _notifications,
                                  onRefresh: () => _fetchStats(),
                                  onNotificationTap: (n) {
                                    if (n['type'] == 'order' ||
                                        (n['message'] ?? '')
                                            .toString()
                                            .toLowerCase()
                                            .contains('order')) {
                                      if (n['data'] != null) {
                                        OrderDialogs.showOrderDetail(
                                          context: context,
                                          order: n['data'],
                                        );
                                      } else {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                              builder: (_) =>
                                                  const OrdersScreen()),
                                        );
                                      }
                                    }
                                  },
                                  onSearch: (query) {
                                    // Search functionality removed from dashboard
                                  },
                                ),
                                const SizedBox(height: 24),
                                StatSection(
                                  role: _role,
                                  totalProducts: totalProducts,
                                  totalQuantity: totalQuantity,
                                  inStock: inStock,
                                  lowStock: lowStock,
                                  outOfStock: outOfStock,
                                  activeFranchise:
                                      _stats['activeFranchiseCount']
                                              ?.toString() ??
                                          '0',
                                  warehouseCount:
                                      _stats['warehouseCount']?.toString() ??
                                          '0',
                                  techniciansCount:
                                      _stats['techniciansCount']?.toString() ??
                                          '0',
                                  earnings:
                                      _stats['totalRevenue']?.toString() ??
                                          _stats['earnings']?.toString() ??
                                          _stats['totalEarnings']?.toString() ??
                                          '0',
                                  onTotalProductsTap: () =>
                                      Navigator.pushReplacementNamed(
                                          context, '/products',
                                          arguments: 'All'),
                                  onTotalQuantityTap: () =>
                                      Navigator.pushReplacementNamed(
                                          context, '/products',
                                          arguments: 'All'),
                                  onInStockTap: () =>
                                      Navigator.pushReplacementNamed(
                                          context, '/products',
                                          arguments: 'Available Products'),
                                  onLowStockTap: () =>
                                      Navigator.pushReplacementNamed(
                                          context, '/products',
                                          arguments: 'Low Stock'),
                                  onOutOfStockTap: () =>
                                      Navigator.pushReplacementNamed(
                                          context, '/products',
                                          arguments: 'Out of Stock'),
                                  onActiveFranchiseTap: () =>
                                      Navigator.pushReplacementNamed(
                                          context, '/stores'),
                                  onWarehouseTap: () =>
                                      Navigator.pushReplacementNamed(
                                          context, '/warehouse'),
                                ),
                                if (_role == 'warehouse_admin' ||
                                    _role == 'franchise_admin') ...[
                                  const SizedBox(height: 24),
                                  const Text(
                                    'Quick Actions',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textBlack,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      _QuickActionButton(
                                        title: 'Create Order',
                                        icon: Icons.add_shopping_cart,
                                        color: AppColors.primary,
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                                builder: (_) =>
                                                    const OrdersScreen()),
                                          );
                                        },
                                      ),
                                      const SizedBox(width: 16),
                                      _QuickActionButton(
                                        title: 'View Products',
                                        icon: Icons.inventory_2_outlined,
                                        color: AppColors.secondary,
                                        onTap: () {
                                          Navigator.of(context)
                                              .pushReplacementNamed(
                                                  '/products');
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                                const SizedBox(height: 24),
                                ChartsSection(
                                  ordersData: _stats['ordersChartData'],
                                ),
                                const SizedBox(height: 24),
                                if (!isDesktop) ...[
                                  const SizedBox(height: 24),
                                  RightPanel(
                                    isEmbedded: true,
                                    orderSources: _stats['orderSourceData'],
                                    recentOrders: _stats['recentOrders'],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (isDesktop)
                          Expanded(
                            flex: 1,
                            child: RightPanel(
                              orderSources: _stats['orderSourceData'],
                              recentOrders: _stats['recentOrders'],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textBlack,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  'Manage ${title.split(' ').last}',
                  style: const TextStyle(
                    color: AppColors.textGray,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
