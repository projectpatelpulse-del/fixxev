import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';
import '../widgets/product_dialogs.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProductTable extends StatefulWidget {
  final String? searchQuery;
  final String? statusFilter;
  final String? initialCategory;
  final String? categoryId;
  const ProductTable({
    super.key,
    this.searchQuery,
    this.statusFilter,
    this.initialCategory,
    this.categoryId,
  });

  @override
  State<ProductTable> createState() => _ProductTableState();
}

class _ProductTableState extends State<ProductTable> {
  final ApiService _apiService = ApiService();
  List<dynamic> _products = [];
  List<dynamic> _realCategories = [];
  bool _isLoading = true;
  String _role = 'super_admin';

  // Local filter state
  String _sortBy = 'Newest';
  String _selectedCategory = 'All Categories';
  String? _selectedCategoryId;
  String _localSearchQuery = '';
  String _localStatusFilter = 'All';
  bool _onlyMyProducts = false;
  late TextEditingController _searchController;

  // Pagination state
  int _currentPage = 1;
  int _totalProducts = 0;
  bool _hasMore = false;
  final int _limit = 20;
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _localSearchQuery = widget.searchQuery ?? '';
    _localStatusFilter = widget.statusFilter ?? 'All';
    _selectedCategory = widget.initialCategory ?? 'All Categories';
    _selectedCategoryId = widget.categoryId;
    _searchController = TextEditingController(text: _localSearchQuery);
    _initialize();
  }

  Future<void> _initialize() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _role = prefs.getString('role') ?? 'super_admin';
      if (_role == 'warehouse_admin' || _role == 'franchise_admin') {
        _onlyMyProducts = true;
      }
    });

    _apiService.getCategories(limit: 100).then((resp) {
      if (mounted) {
        setState(() {
          _realCategories = (resp['categories'] as List?) ?? [];
        });
      }
    });

    _fetchProducts();
  }

  @override
  void didUpdateWidget(ProductTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchQuery != oldWidget.searchQuery) {
      setState(() {
        _localSearchQuery = widget.searchQuery ?? '';
        _searchController.text = _localSearchQuery;
        _fetchProducts(); // Refetch on search
      });
    }
    if (widget.statusFilter != oldWidget.statusFilter) {
      setState(() {
        _localStatusFilter = widget.statusFilter ?? 'All';
        _fetchProducts(); // Refetch on status filter change
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
      debugPrint(
          'Fetching products: catName=$_selectedCategory, catId=$_selectedCategoryId, search=$_localSearchQuery');
      final response = await _apiService.getProducts(
        onlyMyProducts: _onlyMyProducts,
        search: _localSearchQuery,
        categoryId: _selectedCategoryId,
        categoryName: (_selectedCategoryId == null &&
                _selectedCategory != 'All Categories')
            ? _selectedCategory
            : null,
        page: _currentPage,
        limit: (_selectedCategoryId != null ||
                _selectedCategory != 'All Categories')
            ? 500
            : _limit,
      );

      final List<dynamic> newProducts = response['products'] ?? [];
      final int total = response['total'] ?? 0;
      debugPrint(
          'Fetch results: total=$total, returnedLength=${newProducts.length}');

      if (mounted) {
        setState(() {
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
      debugPrint('Error fetching products: $e');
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

  Future<void> _deleteProduct(String id) async {
    try {
      await _apiService.deleteProduct(id);
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Product deleted successfully'),
          duration: Duration(seconds: 5),
        ));
        _fetchProducts();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error deleting product: $e'),
          duration: const Duration(seconds: 5),
        ));
      }
    }
  }

  List<dynamic> get _filteredProducts {
    List<dynamic> filtered = List.from(_products);

    // Filter by Status (Local overlay for now, but backend handles basic search)
    if (_localStatusFilter != 'All') {
      filtered = filtered.where((p) {
        final stock = p['stock'] ?? 0;
        if (_localStatusFilter == 'Low Stock') {
          return stock < 30 && stock > 0;
        } else if (_localStatusFilter == 'Out of Stock') {
          return stock <= 0;
        } else if (_localStatusFilter == 'Available Products') {
          return stock >= 30;
        }
        return (p['status'] ?? '') == _localStatusFilter;
      }).toList();
    }

    // Filter by Category
    if (_selectedCategory != 'All Categories') {
      if (_selectedCategoryId != null) {
        filtered = filtered.where((p) {
          final catId = (p['categoryId'] ??
                  (p['category'] is Map
                      ? (p['category']['_id'] ?? p['category']['id'])
                      : p['category']))
              ?.toString();
          return catId == _selectedCategoryId;
        }).toList();
      } else {
        filtered = filtered
            .where((p) =>
                (p['categoryName'] ?? 'Uncategorized') == _selectedCategory)
            .toList();
      }
    }

    // Sort
    filtered.sort((a, b) {
      switch (_sortBy) {
        case 'Newest':
          return (b['createdAt'] ?? '').compareTo(a['createdAt'] ?? '');
        case 'Oldest':
          return (a['createdAt'] ?? '').compareTo(b['createdAt'] ?? '');
        case 'Price: Low to High':
          return (a['price'] ?? 0).compareTo(b['price'] ?? 0);
        case 'Price: High to Low':
          return (b['price'] ?? 0).compareTo(a['price'] ?? 0);
        case 'Name: A-Z':
          return (a['name'] ?? '').compareTo(b['name'] ?? '');
        default:
          return 0;
      }
    });

    return filtered;
  }

  List<String> get _categoriesList {
    final cats = _realCategories
        .map((e) => (e['name'] ?? 'Uncategorized').toString())
        .toSet()
        .toList();
    cats.sort();
    return ['All Categories', ...cats];
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _products.isEmpty)
      return const Center(child: CircularProgressIndicator());
    final bool isMobile = Responsive.isMobile(context);
    final displayedProducts = _filteredProducts;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bool useVerticalLayout = isMobile || constraints.maxWidth < 600;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (useVerticalLayout)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Product (${_totalProducts})',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 18)),
                        const SizedBox(),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildSearchField(double.infinity),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildSortDropdown(),
                        _buildCategoryDropdown(),
                      ],
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    Text('Product (${_totalProducts})',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 18)),
                    const SizedBox(),
                    const Spacer(),
                    _buildSearchField(180),
                    const SizedBox(width: 8),
                    _buildSortDropdown(),
                    const SizedBox(width: 8),
                    _buildCategoryDropdown(),
                  ],
                ),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: 1300,
                  child: Table(
                    columnWidths: const {
                      0: FixedColumnWidth(40),
                      1: FixedColumnWidth(60),
                      2: FlexColumnWidth(1.5),
                      3: FlexColumnWidth(3),
                      4: FlexColumnWidth(0.8),
                      5: FlexColumnWidth(0.8),
                      6: FlexColumnWidth(1.2),
                      7: FixedColumnWidth(60),
                    },
                    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    children: [
                      _buildTableHeader(),
                      if (displayedProducts.isEmpty) _buildEmptyRow(),
                      ...displayedProducts.asMap().entries.map((entry) {
                        return _buildProductRow(
                            (entry.key + 1).toString(), entry.value);
                      }),
                    ],
                  ),
                ),
              ),
              if (_hasMore)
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
          );
        },
      ),
    );
  }

  TableRow _buildEmptyRow() {
    return const TableRow(children: [
      SizedBox(height: 100, child: Center(child: Text('-'))),
      SizedBox(),
      SizedBox(),
      SizedBox(),
      SizedBox(),
      SizedBox(),
      SizedBox(),
      SizedBox()
    ]);
  }

  Widget _buildSearchField(double width) {
    return SizedBox(
      width: width,
      height: 36,
      child: TextField(
        controller: _searchController,
        onSubmitted: (value) {
          setState(() {
            _localSearchQuery = value;
            _fetchProducts();
          });
        },
        decoration: InputDecoration(
          hintText: 'Search product...',
          hintStyle: const TextStyle(fontSize: 12, color: AppColors.textGray),
          prefixIcon:
              const Icon(Icons.search, size: 16, color: AppColors.textGray),
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey[200]!),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey[200]!),
          ),
        ),
        style: const TextStyle(fontSize: 12),
      ),
    );
  }

  Widget _buildSortDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      height: 36,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[200]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _sortBy,
          icon: const Icon(Icons.keyboard_arrow_down,
              size: 16, color: AppColors.textGray),
          style: const TextStyle(fontSize: 12, color: AppColors.textGray),
          onChanged: (String? newValue) {
            if (newValue != null) {
              setState(() {
                _sortBy = newValue;
              });
            }
          },
          items: <String>[
            'Newest',
            'Oldest',
            'Price: Low to High',
            'Price: High to Low',
            'Name: A-Z'
          ].map<DropdownMenuItem<String>>((String value) {
            return DropdownMenuItem<String>(
              value: value,
              child: Text(value),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    String currentValue = _selectedCategory;
    final cats = _categoriesList; // Use getter once
    if (!cats.contains(currentValue)) {
      currentValue = 'All Categories';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      height: 36,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[200]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: currentValue,
          icon: const Icon(Icons.keyboard_arrow_down,
              size: 16, color: AppColors.textGray),
          style: const TextStyle(fontSize: 12, color: AppColors.textGray),
          onChanged: (String? newValue) {
            if (newValue != null) {
              setState(() {
                _selectedCategory = newValue;
                // Update _selectedCategoryId to match the name
                if (newValue == 'All Categories') {
                  _selectedCategoryId = null;
                } else {
                  final catItem = _realCategories.firstWhere(
                    (c) => c['name'] == newValue,
                    orElse: () => null,
                  );
                  _selectedCategoryId =
                      catItem != null ? catItem['_id']?.toString() : null;
                }
                _fetchProducts();
              });
            }
          },
          items: cats.map<DropdownMenuItem<String>>((String value) {
            return DropdownMenuItem<String>(
              value: value,
              child: Text(
                  value.length > 20 ? '${value.substring(0, 18)}...' : value),
            );
          }).toList(),
        ),
      ),
    );
  }

  TableRow _buildTableHeader() {
    return TableRow(
      children: [
        '#',
        'Image',
        'Category',
        'Product Name',
        'Price',
        'Stock',
        'Status',
        'Action'
      ]
          .map((text) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(text,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: AppColors.textGray)),
              ))
          .toList(),
    );
  }

  TableRow _buildProductRow(String index, dynamic product) {
    final name = product['name'] ?? 'Unknown';
    final price = '₹${product['price'] ?? 0}';
    final stockVal = product['stock'] ?? 0;
    final stock = stockVal.toString();

    String displayStatus = product['status'] ?? 'Unknown';
    if (stockVal <= 0) {
      displayStatus = 'Out of Stock';
    } else if (stockVal < 30) {
      displayStatus = 'Low Stock';
    } else {
      displayStatus = 'Available Products';
    }

    final category = product['categoryName'] ?? 'Gen';
    final image = product['image'];

    return TableRow(
      decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: Colors.grey[100]!))),
      children: [
        _buildCell(Text(index)),
        _buildCell(Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[200]!)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: image != null
                ? Image.network(ApiService.getImageUrl(image),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(
                        Icons.image_not_supported,
                        size: 20,
                        color: Colors.grey))
                : const Icon(Icons.image, size: 20, color: Colors.grey),
          ),
        )),
        _buildCell(Text(category, style: const TextStyle(fontSize: 13))),
        _buildCell(Text(name,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
        _buildCell(Text(price,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
                fontSize: 14))),
        _buildCell(Text(stock)),
        _buildCell(_buildStatusChip(displayStatus)),
        _buildCell(_buildActionCell(product)),
      ],
    );
  }

  Widget _buildCell(Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: child,
    );
  }

  Widget _buildStatusChip(String status) {
    Color color = Colors.grey;
    if (status == 'Available Products')
      color = AppColors.secondary; // Green
    else if (status == 'Low Stock')
      color = Colors.orange;
    else if (status == 'Out of Stock') color = Colors.red;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(status,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: color,
          )),
    );
  }

  Widget _buildActionCell(dynamic product) {
    final id = product['_id'];
    if (id == null) return const SizedBox();
    final bool isSuperAdmin = _role == 'super_admin';
    final bool isWarehouseAdmin = _role == 'warehouse_admin';
    final bool isFranchiseAdmin = _role == 'franchise_admin';

    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_horiz, size: 18, color: AppColors.textGray),
      onSelected: (value) async {
        if (value == 'delete') {
          await _deleteProduct(id);
        } else if (value == 'edit') {
          ProductDialogs.showEditProduct(
            context: context,
            product: product,
            onUpdate: _fetchProducts,
          );
        } else if (value == 'stock') {
          _showStockBreakdown(product);
        } else if (value == 'request') {
          _showRequestStockDialog(product);
        }
      },
      itemBuilder: (context) => [
        if (isSuperAdmin)
          const PopupMenuItem(
            value: 'stock',
            child: Row(
              children: [
                Icon(Icons.warehouse_outlined, size: 16, color: Colors.blue),
                SizedBox(width: 8),
                Text('Stock Breakdown', style: TextStyle(color: Colors.blue))
              ],
            ),
          ),
        if (isWarehouseAdmin || isFranchiseAdmin)
          const PopupMenuItem(
            value: 'request',
            child: Row(
              children: [
                Icon(Icons.add_shopping_cart, size: 16, color: Colors.teal),
                SizedBox(width: 8),
                Text('Request Stock', style: TextStyle(color: Colors.teal))
              ],
            ),
          ),
        if (isSuperAdmin) ...[
          const PopupMenuItem(
            value: 'edit',
            child: Row(
              children: [
                Icon(Icons.edit, size: 16),
                SizedBox(width: 8),
                Text('Edit')
              ],
            ),
          ),
          const PopupMenuItem(
            value: 'delete',
            child: Row(
              children: [
                Icon(Icons.delete, size: 16, color: Colors.red),
                SizedBox(width: 8),
                Text('Delete', style: TextStyle(color: Colors.red))
              ],
            ),
          ),
        ],
      ],
    );
  }

  void _showRequestStockDialog(dynamic product) {
    final qtyController = TextEditingController();
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Request Stock: ${product['name']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: qtyController,
              decoration: const InputDecoration(
                labelText: 'Quantity',
                hintText: 'Enter amount needed',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: notesController,
              decoration: const InputDecoration(
                labelText: 'Notes (Optional)',
                hintText: 'Why is this needed?',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (qtyController.text.isEmpty) return;
              try {
                await _apiService.createStockRequest(
                  product['_id'],
                  int.parse(qtyController.text),
                  notesController.text,
                );
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Stock request sent to Super Admin')),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Send Request',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showStockBreakdown(dynamic product) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Stock Breakdown: ${product['name']}'),
        content: FutureBuilder<List<dynamic>>(
          future: _apiService.getInventory(productId: product['_id']),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                  height: 100,
                  child: Center(child: CircularProgressIndicator()));
            }
            if (snapshot.hasError) return Text('Error: ${snapshot.error}');

            final data = snapshot.data ?? [];
            if (data.isEmpty) {
              return const Text(
                  'This product is not assigned to any warehouse.');
            }

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Divider(),
                ...data.map((i) => ListTile(
                      title: Text(i['warehouseId']?['name'] ?? 'Warehouse'),
                      trailing: Text('${i['quantity']}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      subtitle: i['binLocation'] != null
                          ? Text('Bin: ${i['binLocation']}')
                          : null,
                    )),
              ],
            );
          },
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'))
        ],
      ),
    );
  }
}
