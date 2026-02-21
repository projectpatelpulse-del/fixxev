import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';

class ProductTable extends StatefulWidget {
  final String? searchQuery;
  const ProductTable({super.key, this.searchQuery});

  @override
  State<ProductTable> createState() => _ProductTableState();
}

class _ProductTableState extends State<ProductTable> {
  final ApiService _apiService = ApiService();
  List<dynamic> _products = [];
  bool _isLoading = true;

  // Local filter state
  String _sortBy = 'Newest';
  String _selectedCategory = 'All Categories';
  String _localSearchQuery = '';
  late TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _localSearchQuery = widget.searchQuery ?? '';
    _searchController = TextEditingController(text: _localSearchQuery);
    _fetchProducts();
  }

  @override
  void didUpdateWidget(ProductTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchQuery != oldWidget.searchQuery) {
      setState(() {
        _localSearchQuery = widget.searchQuery ?? '';
        _searchController.text = _localSearchQuery;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchProducts() async {
    try {
      final data = await _apiService.getProducts();
      if (mounted) {
        setState(() {
          _products = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching products: $e');
      if (mounted) setState(() => _isLoading = false);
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

    // 1. Filter by Search
    if (_localSearchQuery.isNotEmpty) {
      final query = _localSearchQuery.toLowerCase();
      filtered = filtered.where((p) {
        final name = (p['name'] ?? '').toString().toLowerCase();
        final category = (p['categoryName'] ?? '').toString().toLowerCase();
        return name.contains(query) || category.contains(query);
      }).toList();
    }

    // 2. Filter by Category
    if (_selectedCategory != 'All Categories') {
      filtered = filtered
          .where((p) =>
              (p['categoryName'] ?? 'Uncategorized') == _selectedCategory)
          .toList();
    }

    // 3. Sort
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

  List<String> get _categories {
    final cats = _products
        .map((e) => (e['categoryName'] ?? 'Uncategorized').toString())
        .toSet()
        .toList();
    cats.sort();
    return ['All Categories', ...cats];
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    final bool isMobile = Responsive.isMobile(context);
    final displayedProducts = _filteredProducts;

    return Container(
      padding: const EdgeInsets.all(24),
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
                    const Text('Product',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 18)),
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
                    const Text('Product',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 18)),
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
                  width: 800,
                  child: Table(
                    columnWidths: const {
                      0: FixedColumnWidth(40),
                      1: FixedColumnWidth(50),
                      2: FlexColumnWidth(2),
                      3: FlexColumnWidth(1.5),
                      4: FlexColumnWidth(1),
                      5: FlexColumnWidth(1),
                      6: FlexColumnWidth(1),
                      7: FixedColumnWidth(50),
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
        onChanged: (value) {
          setState(() {
            _localSearchQuery = value;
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
    final cats = _categories; // Use getter once
    if (!cats.contains(currentValue)) {
      currentValue = 'All Categories';
      // Note: we don't setState here to avoid loop, just use valid value for display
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
    final stock = (product['stock'] ?? 0).toString();
    final status = product['status'] ?? 'Unknown';
    final category = product['categoryName'] ?? 'Gen';
    final image = product['image'];
    final id = product['_id'];

    return TableRow(
      decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: Colors.grey[100]!))),
      children: [
        _buildCell(Text(index)),
        _buildCell(Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
              color: Colors.grey[200], borderRadius: BorderRadius.circular(4)),
          child: image != null
              ? Image.network(image,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox())
              : const SizedBox(),
        )),
        _buildCell(Text(category, style: const TextStyle(fontSize: 12))),
        _buildCell(
            Text(name, style: const TextStyle(fontWeight: FontWeight.bold))),
        _buildCell(Text(price)),
        _buildCell(Text(stock)),
        _buildCell(_buildStatusChip(status)),
        _buildCell(_buildActionCell(id)),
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
    if (status == 'In Stock')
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

  Widget _buildActionCell(String? id) {
    if (id == null) return const SizedBox();
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_horiz, size: 18, color: AppColors.textGray),
      onSelected: (value) async {
        if (value == 'delete') {
          // Show confirmation? Or just delete.
          // For now just delete.
          await _deleteProduct(id);
        }
      },
      itemBuilder: (context) => [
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
    );
  }
}
