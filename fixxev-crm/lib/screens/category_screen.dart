import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';
import '../widgets/category_dialogs.dart';
import 'category_products_screen.dart';

class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key});

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> _categories = [];
  bool _isLoading = true;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  // Pagination state
  int _currentPage = 1;
  int _totalCategories = 0;
  bool _hasMore = false;
  final int _limit = 20;
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _fetchCategories();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<dynamic> get _filteredCategories {
    if (_searchQuery.isEmpty) return _categories;
    return _categories
        .where((cat) => (cat['name'] ?? '')
            .toString()
            .toLowerCase()
            .contains(_searchQuery.toLowerCase()))
        .toList();
  }

  Future<void> _fetchCategories({bool loadMore = false}) async {
    if (loadMore) {
      if (_isLoadingMore) return;
      setState(() => _isLoadingMore = true);
    } else {
      setState(() {
        _isLoading = true;
        _currentPage = 1;
        _categories = [];
      });
    }

    try {
      final response = await _apiService.getCategories(
        page: _currentPage,
        limit: _limit,
      );

      final List<dynamic> newCats = response['categories'] ?? [];
      final int total = response['total'] ?? 0;

      // Note: Product count logic might still be slow if we fetch all products.
      // For now, let's keep it but ideally the backend should provide this.
      // We'll only fetch products for the FIRST page to get some counts,
      // or just skip this if it's too much.

      setState(() {
        if (loadMore) {
          _categories.addAll(newCats.map((e) {
            final Map<String, dynamic> cat = Map<String, dynamic>.from(e);
            cat['name'] = e['name'] ?? 'Unknown';
            cat['count'] = e['count'] ?? 0;
            cat['iconData'] = _getIconForCategory(e['icon'] ?? '');
            return cat;
          }).toList());
        } else {
          _categories = newCats.map((e) {
            final Map<String, dynamic> cat = Map<String, dynamic>.from(e);
            cat['name'] = e['name'] ?? 'Unknown';
            cat['count'] = e['count'] ?? 0;
            cat['iconData'] = _getIconForCategory(e['icon'] ?? '');
            return cat;
          }).toList();
        }
        _totalCategories = total;
        _hasMore = _categories.length < _totalCategories;
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      debugPrint('Error fetching categories: $e');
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
      _fetchCategories(loadMore: true);
    }
  }

  Future<void> _addCategory(Map<String, dynamic> data) async {
    try {
      await _apiService.createCategory(data);
      _fetchCategories();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Category added successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding category: $e')),
        );
      }
    }
  }

  Future<void> _updateCategory(String id, Map<String, dynamic> data) async {
    try {
      await _apiService.updateCategory(id, data);
      _fetchCategories();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Category updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating category: $e')),
        );
      }
    }
  }

  Future<void> _deleteCategory(String id) async {
    try {
      await _apiService.deleteCategory(id);
      _fetchCategories();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Category deleted successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting category: $e')),
        );
      }
    }
  }

  Future<void> _showAddProductDialog(Map<String, dynamic> category) async {
    final categoryId = category['_id']?.toString() ?? '';
    final categoryName = category['name']?.toString() ?? '';

    // Controllers for new product
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final mrpCtrl = TextEditingController();
    final stockCtrl = TextEditingController(text: '0');
    final descCtrl = TextEditingController();
    final imageCtrl = TextEditingController();

    bool isNewProduct = true; // false = move existing
    bool isSaving = false;
    List<dynamic> allProducts = [];
    dynamic selectedExistingProduct;
    String searchQuery = '';

    // Fetch all products once for the "move existing" tab
    _apiService.getProducts(limit: 200).then((res) {
      allProducts = res['products'] ?? [];
    });

    if (!mounted) return;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setStateDialog) {
        final filteredProducts = allProducts.where((p) {
          if (searchQuery.isEmpty) return true;
          return (p['name'] ?? '')
              .toString()
              .toLowerCase()
              .contains(searchQuery.toLowerCase());
        }).toList();

        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            width: 620,
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.85),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                )
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF3B82F6), Color(0xFF6366F1)],
                    ),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.add_box_outlined,
                          color: Colors.white, size: 28),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Add Product to Category',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold)),
                            Text('Category: $categoryName',
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 13)),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close, color: Colors.white),
                      )
                    ],
                  ),
                ),

                // Tab bar
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () =>
                              setStateDialog(() => isNewProduct = true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: isNewProduct
                                  ? AppColors.primary
                                  : Colors.grey[100],
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Center(
                              child: Text('Create New Product',
                                  style: TextStyle(
                                      color: isNewProduct
                                          ? Colors.white
                                          : AppColors.textGray,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: () =>
                              setStateDialog(() => isNewProduct = false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: !isNewProduct
                                  ? AppColors.primary
                                  : Colors.grey[100],
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Center(
                              child: Text('Move Existing Product',
                                  style: TextStyle(
                                      color: !isNewProduct
                                          ? Colors.white
                                          : AppColors.textGray,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Body
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: isNewProduct
                        ? _buildNewProductForm(nameCtrl, priceCtrl, mrpCtrl,
                            stockCtrl, descCtrl, imageCtrl)
                        : _buildExistingProductPicker(
                            filteredProducts,
                            selectedExistingProduct,
                            searchQuery,
                            (query) =>
                                setStateDialog(() => searchQuery = query),
                            (p) => setStateDialog(
                                () => selectedExistingProduct = p),
                          ),
                  ),
                ),

                // Footer
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(24),
                      bottomRight: Radius.circular(24),
                    ),
                    border: Border(top: BorderSide(color: Colors.grey[200]!)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel',
                            style: TextStyle(
                                color: AppColors.textGray,
                                fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: isSaving
                            ? null
                            : () async {
                                setStateDialog(() => isSaving = true);
                                try {
                                  if (isNewProduct) {
                                    // Create new product in this category
                                    if (nameCtrl.text.trim().isEmpty ||
                                        priceCtrl.text.trim().isEmpty) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(const SnackBar(
                                              content: Text(
                                                  'Name and Price are required')));
                                      return;
                                    }
                                    await _apiService.createProduct({
                                      'name': nameCtrl.text.trim(),
                                      'price':
                                          double.tryParse(priceCtrl.text) ?? 0,
                                      'mrp': double.tryParse(mrpCtrl.text) ?? 0,
                                      'stock':
                                          int.tryParse(stockCtrl.text) ?? 0,
                                      'description': descCtrl.text.trim(),
                                      'image': imageCtrl.text.trim(),
                                      'categoryId': categoryId,
                                      'categoryName': categoryName,
                                      'status': 'In Stock',
                                    });
                                  } else {
                                    // Move existing product to this category
                                    if (selectedExistingProduct == null) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(const SnackBar(
                                              content: Text(
                                                  'Please select a product')));
                                      return;
                                    }
                                    await _apiService.updateProduct(
                                        selectedExistingProduct['_id'], {
                                      'categoryId': categoryId,
                                      'categoryName': categoryName,
                                    });
                                  }
                                  if (ctx.mounted) Navigator.pop(ctx);
                                  _fetchCategories();
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(isNewProduct
                                            ? 'Product created in $categoryName!'
                                            : 'Product moved to $categoryName!'),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content: Text('Error: $e'),
                                          backgroundColor: Colors.red),
                                    );
                                  }
                                } finally {
                                  if (ctx.mounted)
                                    setStateDialog(() => isSaving = false);
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: isSaving
                            ? const SizedBox(
                                height: 16,
                                width: 16,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2))
                            : Icon(isNewProduct ? Icons.add : Icons.move_down,
                                size: 18),
                        label: Text(
                            isNewProduct
                                ? 'Create Product'
                                : 'Move to Category',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildNewProductForm(
    TextEditingController nameCtrl,
    TextEditingController priceCtrl,
    TextEditingController mrpCtrl,
    TextEditingController stockCtrl,
    TextEditingController descCtrl,
    TextEditingController imageCtrl,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        _dialogField('Product Name *', nameCtrl, Icons.inventory_2_outlined),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
              child: _dialogField(
                  'Selling Price *', priceCtrl, Icons.currency_rupee,
                  isNumber: true)),
          const SizedBox(width: 12),
          Expanded(
              child: _dialogField('MRP', mrpCtrl, Icons.price_change_outlined,
                  isNumber: true)),
        ]),
        const SizedBox(height: 16),
        _dialogField('Starting Stock', stockCtrl, Icons.numbers_outlined,
            isNumber: true),
        const SizedBox(height: 16),
        _dialogField('Image URL', imageCtrl, Icons.image_outlined),
        const SizedBox(height: 16),
        _dialogField('Description', descCtrl, Icons.notes_outlined,
            maxLines: 3),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildExistingProductPicker(
    List<dynamic> products,
    dynamic selected,
    String searchQuery,
    Function(String) onSearch,
    Function(dynamic) onSelect,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        const Text(
          'Select a product to move to this category:',
          style: TextStyle(color: AppColors.textGray, fontSize: 13),
        ),
        const SizedBox(height: 12),
        TextField(
          onChanged: onSearch,
          decoration: InputDecoration(
            hintText: 'Search products...',
            prefixIcon: const Icon(Icons.search, size: 20),
            filled: true,
            fillColor: Colors.grey[50],
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          constraints: const BoxConstraints(maxHeight: 280),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[200]!),
            borderRadius: BorderRadius.circular(12),
          ),
          child: products.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No products found',
                        style: TextStyle(color: AppColors.textGray)),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: products.length,
                  separatorBuilder: (_, __) =>
                      Divider(height: 1, color: Colors.grey[100]),
                  itemBuilder: (context, i) {
                    final p = products[i];
                    final isSelected =
                        selected != null && selected['_id'] == p['_id'];
                    return ListTile(
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: p['image'] != null &&
                                p['image'].toString().isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(p['image'],
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(
                                        Icons.inventory_2_outlined,
                                        size: 20,
                                        color: AppColors.primary)),
                              )
                            : const Icon(Icons.inventory_2_outlined,
                                size: 20, color: AppColors.primary),
                      ),
                      title: Text(p['name'] ?? '',
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 14)),
                      subtitle: Text(
                          '${p['categoryName'] ?? 'No Category'} • ₹${p['price'] ?? 0}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textGray)),
                      trailing: isSelected
                          ? const Icon(Icons.check_circle,
                              color: AppColors.primary)
                          : null,
                      selected: isSelected,
                      selectedTileColor: AppColors.primary.withOpacity(0.05),
                      onTap: () => onSelect(p),
                    );
                  },
                ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _dialogField(
    String label,
    TextEditingController controller,
    IconData icon, {
    bool isNumber = false,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 13,
                color: AppColors.textGray)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 18, color: AppColors.primary),
            filled: true,
            fillColor: Colors.grey[50],
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[200]!),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _toggleStatus(String id) async {
    try {
      await _apiService.toggleCategoryStatus(id);
      _fetchCategories();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error toggling status: $e')),
        );
      }
    }
  }

  IconData _getIconForCategory(String iconName) {
    switch (iconName) {
      case 'settings':
      case 'settings_input_component':
        return Icons.settings_input_component;
      case 'horizontal_split':
        return Icons.horizontal_split;
      case 'circle':
        return Icons.circle;
      case 'linear_scale':
        return Icons.linear_scale;
      case 'electrical_services':
        return Icons.electrical_services;
      case 'album':
        return Icons.album;
      case 'speed':
        return Icons.speed;
      case 'lock':
        return Icons.lock;
      case 'memory':
        return Icons.memory;
      case 'toggle_on':
        return Icons.toggle_on;
      case 'pan_tool_alt':
        return Icons.pan_tool_alt;
      case 'visibility':
        return Icons.visibility;
      case 'security':
        return Icons.security;
      case 'power':
        return Icons.power;
      case 'architecture':
        return Icons.architecture;
      case 'lightbulb':
        return Icons.lightbulb;
      case 'autorenew':
        return Icons.autorenew;
      case 'hvac':
        return Icons.hvac;
      case 'vertical_align_center':
        return Icons.vertical_align_center;
      case 'airline_seat_legroom_extra':
        return Icons.airline_seat_legroom_extra;
      case 'developer_board':
        return Icons.developer_board;
      case 'build':
        return Icons.build;
      case 'cached':
        return Icons.cached;
      case 'battery_charging_full':
        return Icons.battery_charging_full;
      case 'bolt':
        return Icons.bolt;
      case 'layers':
        return Icons.layers;
      case 'route':
        return Icons.route;
      case 'power_settings_new':
        return Icons.power_settings_new;
      case 'square_foot':
        return Icons.square_foot;
      case 'directions_car':
        return Icons.directions_car;
      default:
        return Icons.category;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);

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
                padding: EdgeInsets.all(isMobile ? 16 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DashboardHeader(
                      onSearch: (query) {
                        setState(() {
                          _searchQuery = query;
                          _searchController.text = query;
                        });
                      },
                    ),
                    const SizedBox(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Categories Management',
                          style: isMobile
                              ? Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.bold)
                              : Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        ElevatedButton.icon(
                          onPressed: () {
                            CategoryDialogs.showCategoryDialog(context,
                                onSave: _addCategory);
                          },
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Add Category'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.grey.withOpacity(0.1)),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (value) {
                          setState(() {
                            _searchQuery = value;
                          });
                        },
                        decoration: const InputDecoration(
                          hintText: 'Search categories by name...',
                          border: InputBorder.none,
                          icon: Icon(Icons.search,
                              size: 20, color: AppColors.textGray),
                          hintStyle: TextStyle(
                              fontSize: 14, color: AppColors.textGray),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : _filteredCategories.isEmpty
                            ? const Center(child: Text('No categories found'))
                            : LayoutBuilder(builder: (context, constraints) {
                                int crossAxisCount = 4;
                                if (constraints.maxWidth < 600) {
                                  crossAxisCount = 1;
                                } else if (constraints.maxWidth < 1100) {
                                  crossAxisCount = 2;
                                }

                                return GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: crossAxisCount,
                                    crossAxisSpacing: 16,
                                    mainAxisSpacing: 16,
                                    childAspectRatio: isMobile ? 2.5 : 1.8,
                                  ),
                                  itemCount: _filteredCategories.length,
                                  itemBuilder: (context, index) {
                                    return CategoryCard(
                                      data: _filteredCategories[index],
                                      onEdit: () {
                                        CategoryDialogs.showCategoryDialog(
                                          context,
                                          category: _filteredCategories[index],
                                          onSave: (data) => _updateCategory(
                                              _filteredCategories[index]['_id'],
                                              data),
                                        );
                                      },
                                      onDelete: () {
                                        _deleteCategory(
                                            _filteredCategories[index]['_id']);
                                      },
                                      onToggleStatus: () {
                                        _toggleStatus(
                                            _filteredCategories[index]['_id']);
                                      },
                                      onAddProduct: () {
                                        _showAddProductDialog(
                                            _filteredCategories[index]);
                                      },
                                    );
                                  },
                                );
                              }),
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
                                        borderRadius: BorderRadius.circular(8)),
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
}

class CategoryCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleStatus;
  final VoidCallback onAddProduct;

  const CategoryCard({
    super.key,
    required this.data,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleStatus,
    required this.onAddProduct,
  });

  @override
  Widget build(BuildContext context) {
    final bool isActive = data['isActive'] ?? true;

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CategoryProductsScreen(
                categoryName: data['name'],
                categoryId: data['_id']?.toString(),
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(data['iconData'],
                        size: 24, color: AppColors.primary),
                  ),
                  Row(
                    children: [
                      Switch(
                        value: isActive,
                        onChanged: (_) => onToggleStatus(),
                        activeColor: AppColors.primary,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined,
                            size: 20, color: AppColors.textGray),
                        onPressed: onEdit,
                        constraints: const BoxConstraints(),
                        padding: EdgeInsets.zero,
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.delete_outline,
                            size: 20, color: AppColors.error),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Delete Category'),
                              content: const Text(
                                  'Are you sure you want to delete this category?'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () {
                                    onDelete();
                                    Navigator.pop(context);
                                  },
                                  child: const Text('Delete',
                                      style: TextStyle(color: AppColors.error)),
                                ),
                              ],
                            ),
                          );
                        },
                        constraints: const BoxConstraints(),
                        padding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                ],
              ),
              const Spacer(),
              Text(
                data['name'],
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${data['count']} Products',
                      style: const TextStyle(
                          color: AppColors.textGray, fontSize: 13),
                    ),
                  ),
                  GestureDetector(
                    onTap: onAddProduct,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add, size: 14, color: AppColors.primary),
                          const SizedBox(width: 4),
                          Text('Add Product',
                              style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
