import 'package:flutter/material.dart';
import 'package:fixxev_admin/core/theme/app_colors.dart';
import 'package:fixxev_admin/core/theme/app_text_styles.dart';
import 'package:fixxev_admin/widgets/sidebar.dart';
import 'package:fixxev_admin/core/services/api_service.dart';
import 'dart:async';

class NewProductsScreen extends StatefulWidget {
  const NewProductsScreen({super.key});

  @override
  State<NewProductsScreen> createState() => _NewProductsScreenState();
}

class _NewProductsScreenState extends State<NewProductsScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<dynamic>> _productsFuture;
  late Future<List<dynamic>> _categoriesFuture;

  String _searchQuery = "";
  String? _selectedCategoryId;
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _fetchCategories();
    _refreshProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _fetchCategories() {
    setState(() {
      _categoriesFuture = _apiService.getCategories();
    });
  }

  void _refreshProducts() {
    setState(() {
      _productsFuture = _apiService.getNewProducts(
        categoryId: _selectedCategoryId,
        search: _searchQuery.isEmpty ? null : _searchQuery,
      );
    });
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {
          _searchQuery = query;
        });
        _refreshProducts();
      }
    });
  }

  Future<void> _deleteProduct(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: Text('Delete Product?', style: AppTextStyles.heading3),
        content: Text(
          'This action cannot be undone.',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _apiService.deleteNewProduct(id);
        _refreshProducts();
      } catch (e) {
        if (mounted)
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _navigateToCreateOrEdit([dynamic product]) async {
    final result = await Navigator.pushNamed(
      context,
      product == null ? '/new-products/create' : '/new-products/edit',
      arguments: product,
    );
    if (result == true) {
      _refreshProducts();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: Row(
        children: [
          const AdminSidebar(currentRoute: '/new-products'),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'New Products Management',
                        style: AppTextStyles.heading1,
                      ),
                      Row(
                        children: [
                          // Search Bar
                          Container(
                            width: 300,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.cardDark,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.sidebarDark),
                            ),
                            child: TextField(
                              controller: _searchController,
                              onChanged: _onSearchChanged,
                              style: AppTextStyles.bodyMedium,
                              decoration: InputDecoration(
                                hintText: 'Search products...',
                                hintStyle: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.textGrey,
                                ),
                                prefixIcon: const Icon(
                                  Icons.search,
                                  size: 20,
                                  color: AppColors.textGrey,
                                ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          // Category Filter
                          FutureBuilder<List<dynamic>>(
                            future: _categoriesFuture,
                            builder: (context, snapshot) {
                              final categories = snapshot.data ?? [];
                              return Container(
                                height: 40,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.cardDark,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: AppColors.sidebarDark,
                                  ),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String?>(
                                    value: _selectedCategoryId,
                                    hint: Text(
                                      'All Categories',
                                      style: AppTextStyles.bodyMedium,
                                    ),
                                    dropdownColor: AppColors.cardDark,
                                    items: [
                                      const DropdownMenuItem(
                                        value: null,
                                        child: Text('All Categories'),
                                      ),
                                      ...categories.map(
                                        (cat) => DropdownMenuItem(
                                          value: cat['_id'],
                                          child: Text(cat['name']),
                                        ),
                                      ),
                                    ],
                                    onChanged: (val) {
                                      setState(() {
                                        _selectedCategoryId = val;
                                      });
                                      _refreshProducts();
                                    },
                                    style: AppTextStyles.bodyMedium,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 16),
                          ElevatedButton.icon(
                            onPressed: () => _navigateToCreateOrEdit(),
                            icon: const Icon(Icons.add),
                            label: const Text('Add New Product'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.cardDark,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          // Header
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: const BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: AppColors.sidebarDark,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    'Product',
                                    style: AppTextStyles.label,
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'Category',
                                    style: AppTextStyles.label,
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'Price',
                                    style: AppTextStyles.label,
                                  ),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: Text(
                                    'Stock',
                                    style: AppTextStyles.label,
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'Status',
                                    style: AppTextStyles.label,
                                  ),
                                ),
                                const SizedBox(width: 96), // Actions
                              ],
                            ),
                          ),
                          // List
                          Expanded(
                            child: FutureBuilder<List<dynamic>>(
                              future: _productsFuture,
                              builder: (context, snapshot) {
                                if (snapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return const Center(
                                    child: CircularProgressIndicator(),
                                  );
                                }
                                if (snapshot.hasError) {
                                  return Center(
                                    child: Text(
                                      'Error: ${snapshot.error}',
                                      style: const TextStyle(
                                        color: AppColors.error,
                                      ),
                                    ),
                                  );
                                }

                                final products = snapshot.data ?? [];

                                if (products.isEmpty) {
                                  return Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.shopping_bag_outlined,
                                          size: 48,
                                          color: AppColors.textGrey,
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          'No products found.',
                                          style: AppTextStyles.bodyMedium,
                                        ),
                                      ],
                                    ),
                                  );
                                }

                                return ListView.separated(
                                  itemCount: products.length,
                                  separatorBuilder: (c, i) => const Divider(
                                    height: 1,
                                    color: AppColors.sidebarDark,
                                  ),
                                  itemBuilder: (context, index) {
                                    final p = products[index];
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 16,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            flex: 3,
                                            child: Row(
                                              children: [
                                                ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  child: Image.network(
                                                    p['image'] ?? '',
                                                    width: 48,
                                                    height: 48,
                                                    fit: BoxFit.cover,
                                                    errorBuilder:
                                                        (
                                                          _,
                                                          __,
                                                          ___,
                                                        ) => Container(
                                                          width: 48,
                                                          height: 48,
                                                          decoration: BoxDecoration(
                                                            color: AppColors
                                                                .sidebarDark,
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  8,
                                                                ),
                                                          ),
                                                          child: const Icon(
                                                            Icons.shopping_bag,
                                                            color: AppColors
                                                                .textGrey,
                                                            size: 24,
                                                          ),
                                                        ),
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Text(
                                                    p['name'] ?? '',
                                                    style:
                                                        AppTextStyles.bodyLarge,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Text(
                                              p['categoryName'] ?? '',
                                              style: AppTextStyles.bodyMedium,
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Text(
                                              '₹${p['price']}',
                                              style: AppTextStyles.bodyMedium,
                                            ),
                                          ),
                                          Expanded(
                                            flex: 1,
                                            child: Text(
                                              '${p['stock']}',
                                              style: AppTextStyles.bodyMedium,
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: _getStatusColor(
                                                  p['status'] ?? '',
                                                ).withOpacity(0.1),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                p['status'] ?? 'Unknown',
                                                style: AppTextStyles.bodySmall
                                                    .copyWith(
                                                      color: _getStatusColor(
                                                        p['status'] ?? '',
                                                      ),
                                                    ),
                                                textAlign: TextAlign.center,
                                              ),
                                            ),
                                          ),
                                          Row(
                                            children: [
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.edit,
                                                  color: AppColors.textGrey,
                                                  size: 20,
                                                ),
                                                onPressed: () =>
                                                    _navigateToCreateOrEdit(p),
                                              ),
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.delete_outline,
                                                  color: AppColors.error,
                                                  size: 20,
                                                ),
                                                onPressed: () =>
                                                    _deleteProduct(p['_id']),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                        ],
                      ),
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

  Color _getStatusColor(String status) {
    switch (status) {
      case 'In Stock':
        return AppColors.success;
      case 'Low Stock':
        return AppColors.warning;
      case 'Out of Stock':
        return AppColors.error;
      default:
        return AppColors.textMuted;
    }
  }
}
