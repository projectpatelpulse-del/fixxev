import 'package:flutter/material.dart';
import 'package:fixxev_admin/core/theme/app_colors.dart';
import 'package:fixxev_admin/core/theme/app_text_styles.dart';
import 'package:fixxev_admin/widgets/sidebar.dart';
import 'package:fixxev_admin/core/services/api_service.dart';
import 'package:fixxev_admin/core/services/upload_service.dart';
import 'package:image_picker/image_picker.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final ApiService _apiService = ApiService();
  final UploadService _uploadService = UploadService();
  late Future<List<dynamic>> _categoriesFuture;

  @override
  void initState() {
    super.initState();
    _refreshCategories();
  }

  void _refreshCategories() {
    setState(() {
      _categoriesFuture = _apiService.getCategories();
    });
  }

  Future<void> _moveCategory(
    List<dynamic> categories,
    int index,
    int direction,
  ) async {
    final newIndex = index + direction;
    if (newIndex < 0 || newIndex >= categories.length) return;

    final list = List.from(categories);
    final item = list.removeAt(index);
    list.insert(newIndex, item);

    // Prepare data for backend
    final List<Map<String, dynamic>> reorderData = [];
    for (int i = 0; i < list.length; i++) {
      reorderData.add({'id': list[i]['_id'], 'order': i});
    }

    try {
      await _apiService.reorderCategories(reorderData);
      _refreshCategories();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to reorder: $e')));
      }
    }
  }

  Future<void> _showCategoryDialog([dynamic category]) async {
    final nameController = TextEditingController(text: category?['name'] ?? '');
    final descController = TextEditingController(
      text: category?['description'] ?? '',
    );
    final iconController = TextEditingController(text: category?['icon'] ?? '');
    String? imageUrl = category?['image'];
    bool isActive = category?['isActive'] ?? true;
    bool isUploading = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.cardDark,
          title: Text(
            category == null ? 'Add New Category' : 'Edit Category',
            style: AppTextStyles.heading3,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Image or Icon Preview
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: isUploading
                          ? null
                          : () async {
                              final picker = ImagePicker();
                              final image = await picker.pickImage(
                                source: ImageSource.gallery,
                              );
                              if (image != null) {
                                setDialogState(() => isUploading = true);
                                try {
                                  final url = await _uploadService.uploadImage(
                                    image,
                                  );
                                  setDialogState(() {
                                    imageUrl = url;
                                    isUploading = false;
                                  });
                                } catch (e) {
                                  setDialogState(() => isUploading = false);
                                  if (mounted)
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Upload failed: $e'),
                                      ),
                                    );
                                }
                              }
                            },
                      child: Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: AppColors.sidebarDark,
                          borderRadius: BorderRadius.circular(12),
                          image: imageUrl != null
                              ? DecorationImage(
                                  image: NetworkImage(imageUrl!),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: imageUrl == null
                            ? Center(
                                child: isUploading
                                    ? const CircularProgressIndicator()
                                    : const Icon(
                                        Icons.add_a_photo,
                                        color: AppColors.textGrey,
                                      ),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 20),
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: AppColors.sidebarDark,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Icon(
                          _getIconData(iconController.text),
                          color: AppColors.textLight,
                          size: 40,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: nameController,
                  style: AppTextStyles.bodyLarge,
                  decoration: _inputDecoration('Category Name'),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: iconController,
                  onChanged: (val) => setDialogState(() {}),
                  style: AppTextStyles.bodyLarge,
                  decoration: _inputDecoration('Icon Name (Material)'),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descController,
                  style: AppTextStyles.bodyLarge,
                  maxLines: 3,
                  decoration: _inputDecoration('Description'),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text('Active Status', style: AppTextStyles.bodyMedium),
                    const Spacer(),
                    Switch(
                      value: isActive,
                      onChanged: (val) => setDialogState(() => isActive = val),
                      activeColor: AppColors.primary,
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Cancel',
                style: TextStyle(color: AppColors.textGrey),
              ),
            ),
            ElevatedButton(
              onPressed: isUploading
                  ? null
                  : () async {
                      if (nameController.text.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Name is required')),
                        );
                        return;
                      }

                      final data = {
                        'name': nameController.text,
                        'description': descController.text,
                        'image': imageUrl,
                        'icon': iconController.text,
                        'isActive': isActive,
                      };

                      try {
                        if (category == null) {
                          await _apiService.createCategory(data);
                        } else {
                          await _apiService.updateCategory(
                            category['_id'],
                            data,
                          );
                        }
                        if (mounted) Navigator.pop(context);
                        _refreshCategories();
                      } catch (e) {
                        if (mounted)
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text('Error: $e')));
                      }
                    },
              child: Text(category == null ? 'Create' : 'Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getIconData(String iconName) {
    switch (iconName) {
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

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: AppTextStyles.label,
      filled: true,
      fillColor: AppColors.sidebarDark,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  Future<void> _deleteCategory(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: Text('Delete Category?', style: AppTextStyles.heading3),
        content: Text(
          'This will delete all products in this category. (Logic should be handled in real apps)',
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
        await _apiService.deleteCategory(id);
        _refreshCategories();
      } catch (e) {
        if (mounted)
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: Row(
        children: [
          const AdminSidebar(currentRoute: '/categories'),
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
                        'Categories Management',
                        style: AppTextStyles.heading1,
                      ),
                      ElevatedButton.icon(
                        onPressed: () => _showCategoryDialog(),
                        icon: const Icon(Icons.add),
                        label: const Text('Add Category'),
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
                                    'Category',
                                    style: AppTextStyles.label,
                                  ),
                                ),
                                Expanded(
                                  flex: 4,
                                  child: Text(
                                    'Description',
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
                                const SizedBox(width: 48), // Reorder
                                const SizedBox(width: 96), // Actions
                              ],
                            ),
                          ),
                          // List
                          Expanded(
                            child: FutureBuilder<List<dynamic>>(
                              future: _categoriesFuture,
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

                                final categories = snapshot.data ?? [];

                                if (categories.isEmpty) {
                                  return Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.category_outlined,
                                          size: 48,
                                          color: AppColors.textGrey,
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          'No categories found.',
                                          style: AppTextStyles.bodyMedium,
                                        ),
                                      ],
                                    ),
                                  );
                                }

                                return ListView.separated(
                                  itemCount: categories.length,
                                  separatorBuilder: (c, i) => const Divider(
                                    height: 1,
                                    color: AppColors.sidebarDark,
                                  ),
                                  itemBuilder: (context, index) {
                                    final cat = categories[index];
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
                                                Container(
                                                  width: 48,
                                                  height: 48,
                                                  decoration: BoxDecoration(
                                                    color:
                                                        AppColors.sidebarDark,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          8,
                                                        ),
                                                  ),
                                                  child:
                                                      cat['image'] != null &&
                                                          cat['image']
                                                              .toString()
                                                              .isNotEmpty
                                                      ? ClipRRect(
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                8,
                                                              ),
                                                          child: Image.network(
                                                            cat['image'],
                                                            fit: BoxFit.cover,
                                                          ),
                                                        )
                                                      : Icon(
                                                          _getIconData(
                                                            cat['icon'] ?? '',
                                                          ),
                                                          color: AppColors
                                                              .textLight,
                                                          size: 24,
                                                        ),
                                                ),
                                                const SizedBox(width: 12),
                                                Text(
                                                  cat['name'] ?? '',
                                                  style:
                                                      AppTextStyles.bodyLarge,
                                                ),
                                              ],
                                            ),
                                          ),
                                          Expanded(
                                            flex: 4,
                                            child: Text(
                                              cat['description'] ??
                                                  'No description',
                                              style: AppTextStyles.bodyMedium
                                                  .copyWith(
                                                    color: AppColors.textGrey,
                                                  ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Center(
                                              child: Switch(
                                                value: cat['isActive'] ?? true,
                                                onChanged: (val) async {
                                                  try {
                                                    await _apiService
                                                        .toggleCategoryStatus(
                                                          cat['_id'],
                                                        );
                                                    _refreshCategories();
                                                  } catch (e) {
                                                    if (mounted)
                                                      ScaffoldMessenger.of(
                                                        context,
                                                      ).showSnackBar(
                                                        SnackBar(
                                                          content: Text(
                                                            'Error: $e',
                                                          ),
                                                        ),
                                                      );
                                                  }
                                                },
                                                activeColor: AppColors.primary,
                                              ),
                                            ),
                                          ),
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Column(
                                                children: [
                                                  IconButton(
                                                    icon: const Icon(
                                                      Icons.arrow_upward,
                                                      color: AppColors.textGrey,
                                                      size: 16,
                                                    ),
                                                    padding: EdgeInsets.zero,
                                                    constraints:
                                                        const BoxConstraints(),
                                                    onPressed: index == 0
                                                        ? null
                                                        : () => _moveCategory(
                                                            categories,
                                                            index,
                                                            -1,
                                                          ),
                                                  ),
                                                  IconButton(
                                                    icon: const Icon(
                                                      Icons.arrow_downward,
                                                      color: AppColors.textGrey,
                                                      size: 16,
                                                    ),
                                                    padding: EdgeInsets.zero,
                                                    constraints:
                                                        const BoxConstraints(),
                                                    onPressed:
                                                        index ==
                                                            categories.length -
                                                                1
                                                        ? null
                                                        : () => _moveCategory(
                                                            categories,
                                                            index,
                                                            1,
                                                          ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(width: 12),
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.edit,
                                                  color: AppColors.textGrey,
                                                  size: 20,
                                                ),
                                                onPressed: () =>
                                                    _showCategoryDialog(cat),
                                              ),
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.delete_outline,
                                                  color: AppColors.error,
                                                  size: 20,
                                                ),
                                                onPressed: () =>
                                                    _deleteCategory(cat['_id']),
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
}
