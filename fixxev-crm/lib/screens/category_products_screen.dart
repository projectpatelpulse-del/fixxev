import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../widgets/product_table.dart';
import '../services/api_service.dart';

class CategoryProductsScreen extends StatefulWidget {
  final String categoryName;
  final String? categoryId;
  const CategoryProductsScreen(
      {super.key, required this.categoryName, this.categoryId});

  @override
  State<CategoryProductsScreen> createState() => _CategoryProductsScreenState();
}

class _CategoryProductsScreenState extends State<CategoryProductsScreen> {
  final ApiService _api = ApiService();
  Map<String, dynamic> _stats = {};
  bool _isLoading = true;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey<ProductTableState> _tableKey = GlobalKey<ProductTableState>();

  void _scrollListener() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _tableKey.currentState?.loadMore();
    }
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scrollListener);
    _fetchStats();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchStats() async {
    try {
      final data = await _api.getDashboardStats();
      setState(() {
        _stats = data;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);
    final currentUser = _stats['adminProfile'];
    final currentNotif = _stats['notifications'];

    return Scaffold(
      drawer: !isDesktop
          ? const Drawer(child: Sidebar(activePage: 'Category', isDrawer: true))
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop)
            const SizedBox(width: 250, child: Sidebar(activePage: 'Category')),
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
                    ),
                    const SizedBox(height: 32),
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back_ios, size: 20),
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          widget.categoryName,
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textBlack,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    ProductTable(
                      key: _tableKey,
                      initialCategory: widget.categoryName,
                      categoryId: widget.categoryId,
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
