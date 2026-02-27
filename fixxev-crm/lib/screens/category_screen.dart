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
  List<Map<String, dynamic>> _categories = [];
  bool _isLoading = true;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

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

  List<Map<String, dynamic>> get _filteredCategories {
    if (_searchQuery.isEmpty) return _categories;
    return _categories
        .where((cat) => (cat['name'] ?? '')
            .toString()
            .toLowerCase()
            .contains(_searchQuery.toLowerCase()))
        .toList();
  }

  Future<void> _fetchCategories() async {
    try {
      final cats = await _apiService.getCategories();
      final products = await _apiService.getProducts();

      // Map categorization counts
      final Map<String, int> counts = {};
      for (var product in products) {
        final category = product['categoryName'] ?? 'Uncategorized';
        counts[category] = (counts[category] ?? 0) + 1;
      }

      setState(() {
        _categories = cats.map<Map<String, dynamic>>((e) {
          final Map<String, dynamic> cat = Map<String, dynamic>.from(e);
          cat['name'] = e['name'] ?? 'Unknown';
          cat['count'] = counts[e['name']] ?? 0;
          cat['iconData'] = _getIconForCategory(e['icon'] ?? '');
          return cat;
        }).toList();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching categories: $e');
      if (mounted) setState(() => _isLoading = false);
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
                                    );
                                  },
                                );
                              }),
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

  const CategoryCard({
    super.key,
    required this.data,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleStatus,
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
              Text(
                '${data['count']} Products',
                style: const TextStyle(color: AppColors.textGray, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
