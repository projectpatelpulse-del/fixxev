import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../widgets/product_table.dart';
import '../services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'create_new_product_screen.dart';

class ProductsScreen extends StatefulWidget {
  final String? searchQuery;
  final Map<String, dynamic>? user;
  final List<dynamic>? notifications;
  final String? initialStatus;

  const ProductsScreen({
    super.key,
    this.searchQuery,
    this.user,
    this.notifications,
    this.initialStatus,
  });

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  Map<String, dynamic> _stats = {};
  bool _isLoading = true;
  final ApiService _api = ApiService();
  late String _localSearchQuery;
  String _selectedStatus = 'All';
  String _role = 'super_admin';
  bool _onlyMyProducts = false;
  final GlobalKey<ProductTableState> _tableKey = GlobalKey<ProductTableState>();
  final ScrollController _scrollController = ScrollController();

  void _scrollListener() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _tableKey.currentState?.loadMore();
    }
  }

  @override
  void initState() {
    super.initState();
    _localSearchQuery = widget.searchQuery ?? '';
    _selectedStatus = widget.initialStatus ?? 'All';
    _scrollController.addListener(_scrollListener);
    _initialize();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _role = prefs.getString('role') ?? 'super_admin';
      if (_role == 'warehouse_admin' || _role == 'franchise_admin') {
        _onlyMyProducts = true;
      } else {
        _onlyMyProducts = false;
      }
    });
    _fetchStats();
  }

  bool get isSuperAdmin => _role == 'super_admin';

  Future<void> _fetchStats() async {
    try {
      final response = await _api.getProducts(
        onlyMyProducts: _onlyMyProducts, // Use the new _onlyMyProducts variable
      );
      setState(() {
        _stats['totalProducts'] = response['total'] ?? 0;
        _stats['inStock'] = response['availableProducts'] ?? 0;
        _stats['lowStock'] = response['lowStockProducts'] ?? 0;
        _stats['outOfStock'] = response['outOfStockProducts'] ?? 0;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _navigateToCreateOrEdit([dynamic product]) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateNewProductScreen(product: product),
      ),
    );
    if (result == true) {
      _fetchStats();
      _tableKey.currentState?.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);

    // Use passed user/notif if available, else fetch from stats
    final currentUser = widget.user ?? _stats['adminProfile'];
    final currentNotif = widget.notifications ?? _stats['notifications'];

    final totalProducts = _stats['totalProducts']?.toString() ?? '0';
    final inStock = _stats['inStock']?.toString() ?? '0';
    final lowStock = _stats['lowStock']?.toString() ?? '0';
    final outOfStock = _stats['outOfStock']?.toString() ?? '0';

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
                controller: _scrollController,
                padding: EdgeInsets.all(isMobile ? 16 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DashboardHeader(
                      user: currentUser,
                      notifications: currentNotif,
                      onSearch: (query) {
                        setState(() {
                          _localSearchQuery = query;
                        });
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
                          if (isSuperAdmin)
                            Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: ElevatedButton.icon(
                                onPressed: () => _navigateToCreateOrEdit(),
                                icon: const Icon(Icons.add,
                                    color: Colors.white, size: 18),
                                label: const Text('Add New Product',
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 13)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.secondary,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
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
                          if (isSuperAdmin)
                            ElevatedButton.icon(
                              onPressed: () => _navigateToCreateOrEdit(),
                              icon: const Icon(Icons.add, color: Colors.white),
                              label: const Text('Add New Product',
                                  style: TextStyle(color: Colors.white)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.secondary,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                        ],
                      ),
                    const SizedBox(height: 24),
                    LayoutBuilder(builder: (context, constraints) {
                      final bool isNarrow = constraints.maxWidth < 800;

                      if (isNarrow) {
                        return GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 1.2,
                          children: [
                            _MiniStatCard(
                                title: 'All Products',
                                value: totalProducts,
                                color: AppColors.primary,
                                isActive: _selectedStatus == 'All',
                                onTap: () =>
                                    setState(() => _selectedStatus = 'All')),
                            _MiniStatCard(
                                title: 'Available Products',
                                value: inStock,
                                color: AppColors.secondary,
                                isActive:
                                    _selectedStatus == 'Available Products',
                                onTap: () => setState(() =>
                                    _selectedStatus = 'Available Products')),
                            _MiniStatCard(
                                title: 'Low Stock',
                                value: lowStock,
                                color: AppColors.accent,
                                isActive: _selectedStatus == 'Low Stock',
                                onTap: () => setState(
                                    () => _selectedStatus = 'Low Stock')),
                            _MiniStatCard(
                                title: 'Out of Stock',
                                value: outOfStock,
                                color: AppColors.error,
                                isActive: _selectedStatus == 'Out of Stock',
                                onTap: () => setState(
                                    () => _selectedStatus = 'Out of Stock')),
                          ],
                        );
                      }

                      return Row(
                        children: [
                          Expanded(
                            child: _MiniStatCard(
                                title: 'All Products',
                                value: totalProducts,
                                color: AppColors.primary,
                                isActive: _selectedStatus == 'All',
                                onTap: () =>
                                    setState(() => _selectedStatus = 'All')),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _MiniStatCard(
                                title: 'Available Products',
                                value: inStock,
                                color: AppColors.secondary,
                                isActive:
                                    _selectedStatus == 'Available Products',
                                onTap: () => setState(() =>
                                    _selectedStatus = 'Available Products')),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _MiniStatCard(
                                title: 'Low Stock',
                                value: lowStock,
                                color: AppColors.accent,
                                isActive: _selectedStatus == 'Low Stock',
                                onTap: () => setState(
                                    () => _selectedStatus = 'Low Stock')),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _MiniStatCard(
                                title: 'Out of Stock',
                                value: outOfStock,
                                color: AppColors.error,
                                isActive: _selectedStatus == 'Out of Stock',
                                onTap: () => setState(
                                    () => _selectedStatus = 'Out of Stock')),
                          ),
                        ],
                      );
                    }),
                    const SizedBox(height: 24),
                    ProductTable(
                      key: _tableKey,
                      searchQuery: _localSearchQuery,
                      statusFilter: _selectedStatus,
                      onRefresh: _fetchStats,
                    ),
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
  final bool isActive;
  final VoidCallback onTap;

  const _MiniStatCard({
    required this.title,
    required this.value,
    required this.color,
    this.isActive = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive ? color : Colors.transparent,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: isActive
                    ? color.withOpacity(0.15)
                    : Colors.black.withOpacity(0.05),
                blurRadius: isActive ? 15 : 10,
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
        ),
      ),
    );
  }
}
