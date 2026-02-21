import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../widgets/product_table.dart';
import '../services/api_service.dart';

class ProductsScreen extends StatefulWidget {
  final String? searchQuery;
  final Map<String, dynamic>? user;
  final List<dynamic>? notifications;

  const ProductsScreen(
      {super.key, this.searchQuery, this.user, this.notifications});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  Map<String, dynamic> _stats = {};
  bool _isLoading = true;
  final ApiService _api = ApiService();

  @override
  void initState() {
    super.initState();
    _fetchStats();
  }

  Future<void> _fetchStats() async {
    try {
      final stats = await _api.getDashboardStats();
      if (mounted) {
        setState(() {
          _stats = stats;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);

    // Use passed user/notif if available, else fetch from stats
    final currentUser = widget.user ?? _stats['adminProfile'];
    final currentNotif = widget.notifications ?? _stats['notifications'];

    final totalProducts = _stats['totalProducts']?.toString() ?? '...';
    final lowStock = _stats['lowStock']?.toString() ?? '...';
    final outOfStock = _stats['outOfStock']?.toString() ?? '...';
    final categories = _stats['categoryData']?.length.toString() ?? '...';

    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      drawer: !isDesktop
          ? const Drawer(child: Sidebar(activePage: 'Products', isDrawer: true))
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop)
            const SizedBox(width: 250, child: Sidebar(activePage: 'Products')),
          Expanded(
            child: Container(
              color: AppColors.mainBackground,
              child: SingleChildScrollView(
                padding: EdgeInsets.all(isMobile ? 16 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DashboardHeader(
                      user: currentUser,
                      notifications: currentNotif,
                      onSearch: (query) {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProductsScreen(
                              searchQuery: query,
                              user: currentUser,
                              notifications: currentNotif,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 32),
                    if (isMobile)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Inventory Products',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textBlack,
                                ),
                          ),
                          // Removed Add Product Button (Mobile)
                        ],
                      )
                    else
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Inventory Products',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textBlack,
                                ),
                          ),
                          // Removed Add Product Button (Desktop)
                        ],
                      ),
                    const SizedBox(height: 24),
                    LayoutBuilder(builder: (context, constraints) {
                      return GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: Responsive.isMobile(context)
                            ? 2
                            : (Responsive.isTablet(context) ? 2 : 4),
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio:
                            Responsive.isMobile(context) ? 1.5 : 2,
                        children: [
                          _MiniStatCard(
                              title: 'All Products',
                              value: totalProducts,
                              color: AppColors.primary),
                          _MiniStatCard(
                              title: 'Low Stock',
                              value: lowStock,
                              color: AppColors.accent),
                          _MiniStatCard(
                              title: 'Out of Stock',
                              value: outOfStock,
                              color: AppColors.error),
                          _MiniStatCard(
                              title: 'Categories',
                              value: categories,
                              color: AppColors.secondary),
                        ],
                      );
                    }),
                    const SizedBox(height: 24),
                    ProductTable(searchQuery: widget.searchQuery),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _MiniStatCard(
      {required this.title, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textGray,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
