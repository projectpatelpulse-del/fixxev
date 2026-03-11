import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';
import 'create_new_product_screen.dart';
import 'dart:async';

class NewProductsScreen extends StatefulWidget {
  const NewProductsScreen({super.key});

  @override
  State<NewProductsScreen> createState() => _NewProductsScreenState();
}

class _NewProductsScreenState extends State<NewProductsScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> _products = [];
  List<dynamic> _categories = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  int _currentPage = 1;
  int _totalProducts = 0;
  final int _limit = 20;

  String _searchQuery = "";
  String? _selectedCategoryId;
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _fetchCategories();
    _fetchProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _fetchCategories() async {
    try {
      final response = await _apiService.getCategories();
      if (mounted) setState(() => _categories = response['categories'] ?? []);
    } catch (e) {
      debugPrint('Error loading categories: $e');
    }
  }

  Future<void> _fetchProducts({bool loadMore = false}) async {
    if (loadMore) {
      if (_isLoadingMore) return;
      setState(() => _isLoadingMore = true);
    } else {
      setState(() {
        _isLoading = true;
        _currentPage = 1;
        _products = [];
      });
    }

    try {
      final response = await _apiService.getProducts(
        categoryId: _selectedCategoryId,
        search: _searchQuery.isEmpty ? null : _searchQuery,
        page: _currentPage,
        limit: _limit,
      );
      if (mounted) {
        setState(() {
          final newProducts = response['products'] ?? [];
          final total = response['total'] ?? 0;

          if (loadMore) {
            _products.addAll(newProducts);
          } else {
            _products = newProducts;
          }

          _totalProducts = total;
          _hasMore = _products.length < _totalProducts;
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  void _loadMore() {
    if (_hasMore && !_isLoadingMore) {
      _currentPage++;
      _fetchProducts(loadMore: true);
    }
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() => _searchQuery = query);
        _fetchProducts();
      }
    });
  }

  Future<void> _deleteProduct(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Product?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _apiService.deleteProduct(id);
        _fetchProducts();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Product deleted successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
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
      _fetchProducts();
    }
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
        return AppColors.textGray;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);

    return Scaffold(
      drawer: !isDesktop
          ? const Drawer(
              child: Sidebar(activePage: 'New Products', isDrawer: true))
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop)
            const SizedBox(
                width: 250, child: Sidebar(activePage: 'New Products')),
          Expanded(
            child: Container(
              color: AppColors.mainBackground,
              child: SingleChildScrollView(
                padding: EdgeInsets.all(isMobile ? 16 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DashboardHeader(
                      onSearch: (query) {
                        setState(() => _searchQuery = query);
                        _fetchProducts();
                      },
                    ),
                    const SizedBox(height: 32),
                    // Title + Add Button Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'New Products Management',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textBlack,
                              ),
                        ),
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
                    // Filters Row
                    Row(
                      children: [
                        // Search
                        SizedBox(
                          width: isMobile ? double.infinity : 260,
                          height: 40,
                          child: TextField(
                            controller: _searchController,
                            onChanged: _onSearchChanged,
                            style: const TextStyle(fontSize: 13),
                            decoration: InputDecoration(
                              hintText: 'Search products...',
                              hintStyle: const TextStyle(
                                  fontSize: 12, color: AppColors.textGray),
                              prefixIcon: const Icon(Icons.search,
                                  size: 18, color: AppColors.textGray),
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 0),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide:
                                    BorderSide(color: Colors.grey[200]!),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide:
                                    BorderSide(color: Colors.grey[200]!),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Category Filter
                        Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey[200]!),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String?>(
                              value: _selectedCategoryId,
                              hint: const Text('All Categories',
                                  style: TextStyle(
                                      fontSize: 12, color: AppColors.textGray)),
                              icon: const Icon(Icons.keyboard_arrow_down,
                                  size: 16, color: AppColors.textGray),
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textGray),
                              items: [
                                const DropdownMenuItem(
                                  value: null,
                                  child: Text('All Categories'),
                                ),
                                ..._categories.map(
                                  (cat) => DropdownMenuItem<String>(
                                    value: cat['_id'],
                                    child: Text(cat['name'] ?? ''),
                                  ),
                                ),
                              ],
                              onChanged: (val) {
                                setState(() => _selectedCategoryId = val);
                                _fetchProducts();
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // Product Table
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 16),
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: _isLoading
                          ? const Center(
                              child: Padding(
                              padding: EdgeInsets.all(40),
                              child: CircularProgressIndicator(),
                            ))
                          : _products.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(40),
                                    child: Column(
                                      children: [
                                        Icon(Icons.shopping_bag_outlined,
                                            size: 48, color: Colors.grey[300]),
                                        const SizedBox(height: 16),
                                        const Text('No products found.',
                                            style: TextStyle(
                                                color: AppColors.textGray)),
                                      ],
                                    ),
                                  ),
                                )
                              : SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: SizedBox(
                                    width: 1200,
                                    child: Table(
                                      columnWidths: const {
                                        0: FixedColumnWidth(40),
                                        1: FixedColumnWidth(60),
                                        2: FlexColumnWidth(3),
                                        3: FlexColumnWidth(2),
                                        4: FlexColumnWidth(1),
                                        5: FlexColumnWidth(1),
                                        6: FlexColumnWidth(1.5),
                                        7: FixedColumnWidth(90),
                                      },
                                      defaultVerticalAlignment:
                                          TableCellVerticalAlignment.middle,
                                      children: [
                                        // Header
                                        TableRow(
                                          children: [
                                            '#',
                                            'Image',
                                            'Product Name',
                                            'Category',
                                            'Price',
                                            'Stock',
                                            'Status',
                                            'Action'
                                          ]
                                              .map((text) => Padding(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        vertical: 12),
                                                    child: Text(text,
                                                        style: const TextStyle(
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            fontSize: 12,
                                                            color: AppColors
                                                                .textGray)),
                                                  ))
                                              .toList(),
                                        ),
                                        // Rows
                                        ..._products
                                            .asMap()
                                            .entries
                                            .map((entry) {
                                          final index = entry.key;
                                          final p = entry.value;
                                          final status =
                                              p['status'] ?? 'Unknown';
                                          return TableRow(
                                            decoration: BoxDecoration(
                                              border: Border(
                                                bottom: BorderSide(
                                                    color: Colors.grey[100]!),
                                              ),
                                            ),
                                            children: [
                                              _cell(Text('${index + 1}')),
                                              _cell(Container(
                                                width: 45,
                                                height: 45,
                                                decoration: BoxDecoration(
                                                  color: Colors.grey[50],
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                      color: Colors.grey[200]!),
                                                ),
                                                child: ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  child: p['image'] != null
                                                      ? Image.network(
                                                          ApiService
                                                              .getImageUrl(
                                                                  p['image']),
                                                          fit: BoxFit.cover,
                                                          errorBuilder: (_, __,
                                                                  ___) =>
                                                              const Icon(
                                                                  Icons
                                                                      .image_not_supported,
                                                                  size: 20,
                                                                  color: Colors
                                                                      .grey),
                                                        )
                                                      : const Icon(Icons.image,
                                                          size: 20,
                                                          color: Colors.grey),
                                                ),
                                              )),
                                              _cell(Text(p['name'] ?? '',
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 13))),
                                              _cell(Text(
                                                  p['categoryName'] ?? '',
                                                  style: const TextStyle(
                                                      fontSize: 13))),
                                              _cell(Text('₹${p['price'] ?? 0}',
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: AppColors.primary,
                                                      fontSize: 14))),
                                              _cell(Text('${p['stock'] ?? 0}')),
                                              _cell(Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: _getStatusColor(status)
                                                      .withOpacity(0.1),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Text(status,
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: _getStatusColor(
                                                          status),
                                                    )),
                                              )),
                                              _cell(Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  InkWell(
                                                    onTap: () =>
                                                        _navigateToCreateOrEdit(
                                                            p),
                                                    child: const Icon(
                                                        Icons.edit,
                                                        size: 18,
                                                        color:
                                                            AppColors.textGray),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  InkWell(
                                                    onTap: () => _deleteProduct(
                                                        p['_id']),
                                                    child: const Icon(
                                                        Icons.delete_outline,
                                                        size: 18,
                                                        color: AppColors.error),
                                                  ),
                                                ],
                                              )),
                                            ],
                                          );
                                        }),
                                      ],
                                    ),
                                  ),
                                ),
                    ),
                    if (_hasMore && !_isLoading)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: _isLoadingMore
                              ? const CircularProgressIndicator()
                              : ElevatedButton(
                                  onPressed: _loadMore,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 32, vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: const Text('Load More',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold)),
                                ),
                        ),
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

  Widget _cell(Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: child,
    );
  }
}
