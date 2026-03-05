import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/colors.dart';
import '../services/api_service.dart';

class CreateOrderDialog extends StatefulWidget {
  final ApiService apiService;
  final List<dynamic> categories;
  final VoidCallback onOrderCreated;
  final String? warehouseId;

  const CreateOrderDialog({
    super.key,
    required this.apiService,
    required this.categories,
    required this.onOrderCreated,
    this.warehouseId,
  });

  @override
  State<CreateOrderDialog> createState() => _CreateOrderDialogState();

  static void show({
    required BuildContext context,
    required ApiService apiService,
    required List<dynamic> categories,
    required VoidCallback onOrderCreated,
    String? warehouseId,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => CreateOrderDialog(
        apiService: apiService,
        categories: categories,
        onOrderCreated: onOrderCreated,
        warehouseId: warehouseId,
      ),
    );
  }
}

class _CreateOrderDialogState extends State<CreateOrderDialog> {
  final List<Map<String, dynamic>> selectedItems = [];
  final customerNameController = TextEditingController();
  final customerPhoneController = TextEditingController();
  final gstController = TextEditingController();
  final searchController = TextEditingController();
  List<dynamic> searchResults = [];
  bool isSearching = false;
  String selectedSource = 'Offline';
  String? selectedCategoryId;
  bool isFetchingInitial = true;
  final categoryScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    if (widget.warehouseId != null) {
      selectedSource = 'Warehouse Request';
    }
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await widget.apiService.getProfile();
      if (profile != null) {
        final role = profile['role'];
        if (role == 'warehouse_admin' && profile['warehouseId'] != null) {
          final wh = profile['warehouseId'];
          if (mounted)
            setState(() {
              gstController.text = wh['gstNumber'] ?? '';
            });
        } else if (role == 'franchise_admin' && profile['storeId'] != null) {
          final store = profile['storeId'];
          if (mounted)
            setState(() {
              gstController.text = store['gstNumber'] ?? '';
            });
        }
      }
    } catch (e) {
      debugPrint('Error loading profile for GST autofill: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isFetchingInitial) {
      isFetchingInitial = false;
      widget.apiService.getProducts(onlyActive: true).then((results) {
        if (mounted) {
          setState(() {
            searchResults = results;
          });
        }
      });
    }

    double total = 0;
    for (var item in selectedItems) {
      total += (item['price'] as num) * (item['quantity'] as int);
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: Container(
        width: 1250,
        height: 800,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary,
                    AppColors.primary.withValues(alpha: 0.9)
                  ],
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.add_shopping_cart, color: Colors.white),
                  const SizedBox(width: 12),
                  const Text(
                    'Create Order',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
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

            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left Column: Customer & Search
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Order Information',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Source',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w500,
                                            fontSize: 13,
                                            color: AppColors.textGray)),
                                    const SizedBox(height: 8),
                                    DropdownButtonFormField<String>(
                                      value: selectedSource,
                                      isExpanded: true,
                                      items: (widget.warehouseId != null
                                              ? [
                                                  'Warehouse Request',
                                                  'Warehouse'
                                                ]
                                              : [
                                                  'Offline',
                                                  'Franchise',
                                                  'Warehouse'
                                                ])
                                          .map((s) => DropdownMenuItem(
                                              value: s,
                                              child: Text(
                                                s,
                                                overflow: TextOverflow.ellipsis,
                                              )))
                                          .toList(),
                                      onChanged: (val) =>
                                          setState(() => selectedSource = val!),
                                      decoration: InputDecoration(
                                        prefixIcon:
                                            const Icon(Icons.source, size: 20),
                                        border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(12)),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                                horizontal: 16, vertical: 12),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildField(
                                  controller: customerNameController,
                                  label: 'Customer Name',
                                  icon: Icons.person_outline,
                                  onChanged: (val) => setState(() {}),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildField(
                                  controller: customerPhoneController,
                                  label: 'Phone Number',
                                  icon: Icons.phone_android,
                                  prefixText: '+91 ',
                                  isNumber: true,
                                  maxLength: 10,
                                  onChanged: (val) => setState(() {}),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                flex: 1,
                                child: _buildField(
                                  controller: gstController,
                                  label: 'GST Number (Optional)',
                                  icon: Icons.assignment_outlined,
                                  onChanged: (val) => setState(() {}),
                                ),
                              ),
                              const SizedBox(width: 16),
                              const Spacer(flex: 2),
                            ],
                          ),
                          const SizedBox(height: 32),
                          const Text(
                            'Add Products',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: searchController,
                            onChanged: (val) async {
                              setState(() => isSearching = true);
                              try {
                                final results = await widget.apiService
                                    .getProducts(
                                        search: val,
                                        categoryId: selectedCategoryId,
                                        onlyActive: true);
                                setState(() {
                                  searchResults = results;
                                  isSearching = false;
                                });
                              } catch (e) {
                                setState(() => isSearching = false);
                              }
                            },
                            decoration: InputDecoration(
                              hintText: 'Search product by name or SKU...',
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: isSearching
                                  ? const Padding(
                                      padding: EdgeInsets.all(12.0),
                                      child: SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2)),
                                    )
                                  : null,
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              filled: true,
                              fillColor: Colors.grey[50],
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Category Selector
                          Row(
                            children: [
                              IconButton(
                                onPressed: () {
                                  categoryScrollController.animateTo(
                                    categoryScrollController.offset - 200,
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeInOut,
                                  );
                                },
                                icon: const Icon(Icons.chevron_left,
                                    color: AppColors.primary),
                              ),
                              Expanded(
                                child: SizedBox(
                                  height: 45,
                                  child: ListView(
                                    controller: categoryScrollController,
                                    scrollDirection: Axis.horizontal,
                                    children: [
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(right: 8),
                                        child: ChoiceChip(
                                          label: const Text('All'),
                                          selected: selectedCategoryId == null,
                                          onSelected: (selected) async {
                                            if (selected) {
                                              setState(() {
                                                selectedCategoryId = null;
                                                isSearching = true;
                                              });
                                              try {
                                                final results = await widget
                                                    .apiService
                                                    .getProducts(
                                                        search: searchController
                                                            .text,
                                                        onlyActive: true);
                                                setState(() {
                                                  searchResults = results;
                                                  isSearching = false;
                                                });
                                              } catch (e) {
                                                setState(
                                                    () => isSearching = false);
                                              }
                                            }
                                          },
                                        ),
                                      ),
                                      ...widget.categories
                                          .where(
                                              (cat) => cat['isActive'] == true)
                                          .map((cat) {
                                        final isSelected =
                                            selectedCategoryId == cat['_id'];
                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(right: 8),
                                          child: ChoiceChip(
                                            label: Text(cat['name'] ?? ''),
                                            selected: isSelected,
                                            onSelected: (selected) async {
                                              if (selected) {
                                                setState(() {
                                                  selectedCategoryId =
                                                      cat['_id'];
                                                  isSearching = true;
                                                });
                                                try {
                                                  final results = await widget
                                                      .apiService
                                                      .getProducts(
                                                          categoryId:
                                                              selectedCategoryId,
                                                          search:
                                                              searchController
                                                                  .text,
                                                          onlyActive: true);
                                                  setState(() {
                                                    searchResults = results;
                                                    isSearching = false;
                                                  });
                                                } catch (e) {
                                                  setState(() =>
                                                      isSearching = false);
                                                }
                                              }
                                            },
                                          ),
                                        );
                                      }).toList(),
                                    ],
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: () {
                                  categoryScrollController.animateTo(
                                    categoryScrollController.offset + 200,
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeInOut,
                                  );
                                },
                                icon: const Icon(Icons.chevron_right,
                                    color: AppColors.primary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Expanded(
                            child: searchResults.isEmpty
                                ? Center(
                                    child: Text(
                                      searchController.text.isEmpty
                                          ? 'Search for products to add'
                                          : 'No products found',
                                      style:
                                          const TextStyle(color: Colors.grey),
                                    ),
                                  )
                                : GridView.builder(
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      crossAxisSpacing: 12,
                                      mainAxisSpacing: 12,
                                      childAspectRatio: 2.2,
                                    ),
                                    itemCount: searchResults.length,
                                    itemBuilder: (context, index) {
                                      final p = searchResults[index];
                                      return _buildSearchResultCard(p, () {
                                        setState(() {
                                          final existingIndex =
                                              selectedItems.indexWhere((i) =>
                                                  i['productId'] == p['_id']);
                                          if (existingIndex >= 0) {
                                            selectedItems[existingIndex]
                                                ['quantity'] += 1;
                                          } else {
                                            selectedItems.add({
                                              'productId': p['_id'],
                                              'name': p['name'],
                                              'price': p['price'],
                                              'image': p['image'],
                                              'quantity': 1,
                                            });
                                          }
                                        });
                                      });
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 32),
                    // Right Column: Cart Summary
                    Expanded(
                      flex: 4,
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.grey[200]!),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Selected Items',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16),
                                ),
                                Text('${selectedItems.length} styles'),
                              ],
                            ),
                            const Divider(height: 32),
                            Expanded(
                              child: selectedItems.isEmpty
                                  ? const Center(
                                      child: Text(
                                          'Add items from the search results'))
                                  : ListView.builder(
                                      itemCount: selectedItems.length,
                                      itemBuilder: (context, index) {
                                        final item = selectedItems[index];
                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 12),
                                          child: Row(
                                            children: [
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                child: Image.network(
                                                  item['image'] ??
                                                      'https://via.placeholder.com/50',
                                                  width: 50,
                                                  height: 50,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (c, e, s) =>
                                                      const Icon(
                                                          Icons.inventory_2),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(item['name'],
                                                        style: const TextStyle(
                                                            fontWeight:
                                                                FontWeight
                                                                    .bold),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis),
                                                    Text(
                                                        '₹${(item['price'] as num).toDouble().toStringAsFixed(2)}',
                                                        style: const TextStyle(
                                                            color: Colors.grey,
                                                            fontSize: 12)),
                                                  ],
                                                ),
                                              ),
                                              Row(
                                                children: [
                                                  IconButton(
                                                    onPressed: () =>
                                                        setState(() {
                                                      if (item['quantity'] >
                                                          1) {
                                                        item['quantity'] -= 1;
                                                      } else {
                                                        selectedItems
                                                            .removeAt(index);
                                                      }
                                                    }),
                                                    icon: const Icon(
                                                        Icons
                                                            .remove_circle_outline,
                                                        size: 20),
                                                  ),
                                                  Text('${item['quantity']}',
                                                      style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold)),
                                                  IconButton(
                                                    onPressed: () => setState(
                                                        () =>
                                                            item['quantity'] +=
                                                                1),
                                                    icon: const Icon(
                                                        Icons
                                                            .add_circle_outline,
                                                        size: 20),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                            ),
                            const Divider(height: 32),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Total Amount',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16)),
                                Text('₹${total.toStringAsFixed(2)}',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 24,
                                        color: AppColors.primary)),
                              ],
                            ),
                            const SizedBox(height: 24),
                            SizedBox(
                              width: double.infinity,
                              height: 54,
                              child: ElevatedButton(
                                onPressed: selectedItems.isEmpty ||
                                        customerNameController.text.isEmpty ||
                                        customerPhoneController.text.length !=
                                            10
                                    ? null
                                    : () async {
                                        try {
                                          await widget.apiService.createOrder({
                                            'customerName':
                                                customerNameController.text
                                                    .trim(),
                                            'customerPhone':
                                                '+91 ${customerPhoneController.text.trim()}',
                                            'gstNumber':
                                                gstController.text.trim(),
                                            'items': selectedItems,
                                            'totalAmount': total,
                                            'source': selectedSource,
                                            'type': widget.warehouseId != null
                                                ? 'Purchase'
                                                : 'Customer',
                                            'warehouseId': widget.warehouseId,
                                            'status': widget.warehouseId != null
                                                ? 'Completed'
                                                : 'Processing',
                                            'paymentStatus': 'Paid',
                                          });
                                          if (mounted) {
                                            Navigator.pop(context);
                                            widget.onOrderCreated();
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                    'Order created successfully!'),
                                                backgroundColor:
                                                    AppColors.secondary,
                                              ),
                                            );
                                          }
                                        } catch (e) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                                content: Text('Error: $e'),
                                                backgroundColor: Colors.red),
                                          );
                                        }
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                                child: const Text('Confirm & Place Order',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16)),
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
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isNumber = false,
    int? maxLength,
    String? prefixText,
    Function(String)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 13,
                color: AppColors.textGray)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          onChanged: onChanged,
          maxLength: maxLength,
          inputFormatters: [
            if (isNumber) FilteringTextInputFormatter.digitsOnly,
            if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
          ],
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            counterText: "",
            prefixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(width: 12),
                Icon(icon, size: 18),
                if (prefixText != null) ...[
                  const SizedBox(width: 8),
                  Text(prefixText,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textBlack)),
                  const SizedBox(width: 4),
                ],
              ],
            ),
            hintText: 'Enter $label',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: AppColors.primary, width: 1.5),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchResultCard(dynamic p, VoidCallback onAdd) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              p['image'] ?? 'https://via.placeholder.com/60',
              width: 60,
              height: 60,
              fit: BoxFit.cover,
              errorBuilder: (c, e, s) => const Icon(Icons.inventory_2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(p['name'] ?? '',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text('₹${(p['price'] ?? 0).toDouble().toStringAsFixed(2)}',
                    style: const TextStyle(
                        color: AppColors.primary, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          IconButton(
            onPressed: onAdd,
            icon: const Icon(Icons.add_circle, color: AppColors.primary),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }
}
