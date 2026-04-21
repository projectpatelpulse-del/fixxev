import 'package:flutter/material.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:image_picker/image_picker.dart';
import '../constants/colors.dart';
import '../services/api_service.dart';

class ProductDialogs {
  static void showEditProduct({
    required BuildContext context,
    required Map<String, dynamic> product,
    required VoidCallback onUpdate,
  }) {
    final ApiService api = ApiService();
    final nameController =
        TextEditingController(text: product['name']?.toString() ?? '');
    final priceController =
        TextEditingController(text: product['price']?.toString() ?? '0');
    final taxController =
        TextEditingController(text: product['tax']?.toString() ?? '0');
    final stockController =
        TextEditingController(text: product['stock']?.toString() ?? '0');
    final minOrderController =
        TextEditingController(text: product['minOrderQuantity']?.toString() ?? '1');
    final descController =
        TextEditingController(text: product['description']?.toString() ?? '');
    final subtitleController =
        TextEditingController(text: product['subtitle']?.toString() ?? '');
    final existingHsn = (product['hsn'] ??
            product['hsnCode'] ??
            product['HSN'] ??
            '')
        .toString();
    final hsnController = TextEditingController(text: existingHsn);
    final imageController =
        TextEditingController(text: product['image']?.toString() ?? '');

    String selectedStatus = product['status']?.toString() ?? 'In Stock';
    if (!['In Stock', 'Low Stock', 'Out of Stock'].contains(selectedStatus)) {
      selectedStatus = 'In Stock';
    }

    String? _normalizeCategoryId(dynamic raw) {
      if (raw == null) return null;
      if (raw is Map) {
        return raw['_id']?.toString() ?? raw['id']?.toString();
      }
      return raw.toString();
    }

    String? selectedCategoryId = _normalizeCategoryId(product['categoryId']);
    String? selectedCategoryName = product['categoryName']?.toString();
    bool isActive = product['isActive'] ?? true;

    List<dynamic> categories = [];
    bool isLoadingCats = true;
    bool isSaving = false;
    bool isUploadingImage = false;

    // Load categories once and resolve category id/name from either side.
    api.getCategories().then((response) {
      categories = response['categories'] ?? [];
      if (selectedCategoryId == null && selectedCategoryName != null) {
        final byName = categories.cast<dynamic>().firstWhere(
          (c) => c['name']?.toString() == selectedCategoryName,
          orElse: () => null,
        );
        if (byName != null) {
          selectedCategoryId = byName['_id']?.toString();
        }
      }
      if (selectedCategoryName == null && selectedCategoryId != null) {
        final byId = categories.cast<dynamic>().firstWhere(
          (c) => c['_id']?.toString() == selectedCategoryId,
          orElse: () => null,
        );
        if (byId != null) {
          selectedCategoryName = byId['name']?.toString();
        }
      }
      isLoadingCats = false;
    }).catchError((e) {
      isLoadingCats = false;
    });

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(builder: (context, setState) {
          // Trigger a rebuild when categories load
          if (isLoadingCats && categories.isEmpty) {
            api.getCategories().then((response) {
              if (ctx.mounted) {
                setState(() {
                  categories = response['categories'] ?? [];
                  isLoadingCats = false;
                });
              }
            });
          }

          return Dialog(
            backgroundColor: Colors.transparent,
            child: Container(
              width: 600,
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  )
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.edit_note,
                            color: Colors.white, size: 28),
                        const SizedBox(width: 16),
                        const Text(
                          'Edit Product Details',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close, color: Colors.white),
                        ),
                      ],
                    ),
                  ),

                  // Body
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildTextField('Product Name', nameController,
                              Icons.shopping_bag_outlined),
                          const SizedBox(height: 20),
                          _buildTextField('Subtitle', subtitleController,
                              Icons.subtitles_outlined),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: _buildTextField('Image URL', imageController,
                                    Icons.image_outlined),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                children: [
                                  const Text('', style: TextStyle(fontSize: 13)), // alignment spacer
                                  const SizedBox(height: 8),
                                  ElevatedButton.icon(
                                    onPressed: isUploadingImage
                                        ? null
                                        : () async {
                                            final picker = ImagePicker();
                                            final image = await picker.pickImage(
                                                source: ImageSource.gallery);
                                            if (image != null) {
                                              setState(() => isUploadingImage = true);
                                              try {
                                                final bytes = await image.readAsBytes();
                                                final url = await api.uploadProfileImage(
                                                    bytes, image.name);
                                                if (url != null) {
                                                  setState(() {
                                                    imageController.text = url;
                                                    isUploadingImage = false;
                                                  });
                                                } else {
                                                  setState(() => isUploadingImage = false);
                                                }
                                              } catch (e) {
                                                setState(() => isUploadingImage = false);
                                                if (ctx.mounted) {
                                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                                    SnackBar(content: Text('Upload failed: $e')),
                                                  );
                                                }
                                              }
                                            }
                                          },
                                    icon: isUploadingImage
                                        ? const SizedBox(
                                            height: 16,
                                            width: 16,
                                            child: CircularProgressIndicator(
                                                color: Colors.white, strokeWidth: 2))
                                        : const Icon(Icons.upload_file, size: 16),
                                    label: const Text('Upload'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 16),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (imageController.text.isNotEmpty)
                            Center(
                              child: Container(
                                height: 100,
                                width: 100,
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey[100]!),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.network(
                                    ApiService.getImageUrl(
                                        imageController.text),
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(
                                        Icons.broken_image,
                                        color: Colors.grey),
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                  child: _buildTextField('Price (₹)',
                                      priceController, Icons.payments_outlined,
                                      isNumber: true)),
                              const SizedBox(width: 16),
                              Expanded(
                                  child: _buildTextField('Tax (%)',
                                      taxController, Icons.percent_outlined,
                                      isNumber: true)),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                  child: _buildTextField(
                                      'Stock Quantity',
                                      stockController,
                                      Icons.inventory_2_outlined,
                                      isNumber: true)),
                              const SizedBox(width: 16),
                              Expanded(
                                  child: _buildDropdownField(
                                      'Status',
                                      selectedStatus,
                                      ['In Stock', 'Low Stock', 'Out of Stock'],
                                      (val) {
                                setState(() => selectedStatus = val!);
                              })),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                  child: _buildTextField(
                                      'Min Order Qty',
                                      minOrderController,
                                      Icons.shopping_basket_outlined,
                                      isNumber: true)),
                              const SizedBox(width: 16),
                              Expanded(
                                  child: _buildTextField(
                                      'HSN Code',
                                      hsnController,
                                      Icons.inventory_outlined)),
                            ],
                          ),
                          const SizedBox(height: 20),
                          if (isLoadingCats)
                            const Center(
                                child: Padding(
                              padding: EdgeInsets.all(16.0),
                              child: CircularProgressIndicator(),
                            ))
                          else
                            _buildCategoryDropdown(
                                categories, selectedCategoryId, (id, name) {
                              setState(() {
                                selectedCategoryId = id;
                                selectedCategoryName = name;
                              });
                            }),
                          const SizedBox(height: 20),
                          _buildTextField('Description', descController,
                              Icons.description_outlined,
                              maxLines: 4),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Text('Is Active',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(width: 8),
                              Switch(
                                value: isActive,
                                activeColor: AppColors.primary,
                                onChanged: (val) =>
                                    setState(() => isActive = val),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Footer
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isSaving
                                ? null
                                : () async {
                                    setState(() => isSaving = true);
                                    try {
                                      final Map<String, dynamic> updateData = {
                                        'name': nameController.text,
                                        'subtitle': subtitleController.text,
                                        // Preserve legacy HSN values if field is untouched/empty in UI.
                                        'hsn': hsnController.text.trim().isEmpty
                                            ? existingHsn
                                            : hsnController.text.trim(),
                                        'price': double.tryParse(
                                                priceController.text) ??
                                            19.9,
                                        'tax': double.tryParse(
                                                taxController.text) ??
                                            0.0,
                                        'stock': int.tryParse(
                                                stockController.text) ??
                                            10,
                                        'minOrderQuantity': int.tryParse(
                                                minOrderController.text) ??
                                            1,
                                        'status': selectedStatus,
                                        'categoryId': selectedCategoryId,
                                        'categoryName': selectedCategoryName,
                                        'description': descController.text,
                                        'image': imageController.text,
                                        'isActive': isActive,
                                      };

                                      await api.updateProduct(
                                          product['_id'], updateData);
                                      if (context.mounted) {
                                        Navigator.pop(context);
                                        onUpdate();
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                              content: Text(
                                                  'Product updated successfully!')),
                                        );
                                      }
                                    } catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(content: Text('Error: $e')),
                                        );
                                      }
                                    } finally {
                                      if (ctx.mounted)
                                        setState(() => isSaving = false);
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            child: isSaving
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2))
                                : const Text('Save Changes',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
  }

  static Widget _buildTextField(
      String label, TextEditingController controller, IconData icon,
      {bool isNumber = false, int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: AppColors.textGray)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          maxLines: maxLines,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 20, color: AppColors.primary),
            filled: true,
            fillColor: Colors.grey[50],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[200]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[200]!),
            ),
          ),
        ),
      ],
    );
  }

  static Widget _buildDropdownField(String label, String value,
      List<String> items, Function(String?) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: AppColors.textGray)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: items.contains(value) ? value : items.first,
              isExpanded: true,
              items: items
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  static Widget _buildCategoryDropdown(List<dynamic> categories,
      String? selectedId, Function(String, String) onSelected) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Category',
            style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: AppColors.textGray)),
        const SizedBox(height: 8),
        DropdownSearch<dynamic>(
          items: (filter, loadProps) => categories,
          itemAsString: (item) => item['name']?.toString() ?? 'Unknown',
          selectedItem: selectedId != null
              ? categories.cast<dynamic>().firstWhere(
                  (element) => element['_id'] == selectedId,
                  orElse: () => null)
              : null,
          filterFn: (item, filter) => (item['name'] ?? '')
              .toString()
              .toLowerCase()
              .contains(filter.toLowerCase()),
          compareFn: (item, selectedItem) =>
              item?['_id'] == selectedItem?['_id'],
          decoratorProps: DropDownDecoratorProps(
            decoration: InputDecoration(
              hintText: 'Select Category',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[200]!),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              filled: true,
              fillColor: Colors.grey[50],
            ),
          ),
          popupProps: PopupProps.menu(
            showSearchBox: true,
            searchFieldProps: TextFieldProps(
              decoration: InputDecoration(
                hintText: 'Search categories...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          onChanged: (val) {
            if (val != null) {
              onSelected(val['_id'].toString(), val['name'].toString());
            }
          },
        ),
      ],
    );
  }
}
