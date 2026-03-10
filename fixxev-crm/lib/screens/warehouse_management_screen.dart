import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'warehouse_detail_screen.dart';

class WarehouseManagementScreen extends StatefulWidget {
  const WarehouseManagementScreen({super.key});

  @override
  State<WarehouseManagementScreen> createState() =>
      _WarehouseManagementScreenState();
}

class _WarehouseManagementScreenState extends State<WarehouseManagementScreen> {
  final ApiService _api = ApiService();
  bool _isLoading = true;
  List<dynamic> _warehouses = [];
  List<dynamic> _products = [];
  String _role = 'super_admin';
  String? _myWarehouseId;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    await _loadSessionInfo();
    await _loadData();
  }

  Future<void> _loadSessionInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _role = prefs.getString('role') ?? 'super_admin';
      _myWarehouseId = prefs.getString('warehouseId');
    });
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final warehouses = await _api.getWarehouses();
      final productsResponse = await _api.getProducts();

      if (!mounted) return;
      setState(() {
        _warehouses = warehouses;
        _products = productsResponse['products'] ?? [];
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading WMS data: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);
    final bool isWarehouseAdmin = _role == 'warehouse_admin';

    return Scaffold(
      drawer: !isDesktop
          ? const Drawer(
              child: Sidebar(activePage: 'Warehouse', isDrawer: true))
          : null,
      body: Row(
        children: [
          if (isDesktop)
            const SizedBox(width: 250, child: Sidebar(activePage: 'Warehouse')),
          Expanded(
            child: Container(
              color: AppColors.mainBackground,
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.all(isMobile ? 16 : 24),
                    child: const DashboardHeader(),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Warehouse Management',
                                style: TextStyle(
                                  fontSize: isMobile ? 24 : 32,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textBlack,
                                ),
                              ),
                              Row(
                                children: [
                                  if (!isWarehouseAdmin) ...[
                                    ElevatedButton.icon(
                                      onPressed: _showInitialStockDialog,
                                      icon: const Icon(Icons.add_box_outlined,
                                          size: 20),
                                      label: const Text('Add Stock'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.secondary,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 20, vertical: 12),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10)),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    ElevatedButton.icon(
                                      onPressed: _showAddWarehouseDialog,
                                      icon: const Icon(Icons.add, size: 20),
                                      label: const Text('Add Warehouse'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 20, vertical: 12),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10)),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Expanded(
                          child: _isLoading
                              ? const Center(child: CircularProgressIndicator())
                              : _buildWarehouseListTab(),
                        ),
                      ],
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

  Widget _buildWarehouseListTab() {
    return LayoutBuilder(
      builder: (context, constraints) {
        int crossAxisCount = 3;
        if (constraints.maxWidth < 650) {
          crossAxisCount = 1;
        } else if (constraints.maxWidth < 1100) {
          crossAxisCount = 2;
        }

        return GridView.builder(
          padding: const EdgeInsets.all(24),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 20,
            mainAxisSpacing: 20,
            mainAxisExtent: 240,
          ),
          itemCount: _warehouses.length,
          itemBuilder: (context, index) {
            final w = _warehouses[index];
            return _WarehouseCard(
              warehouse: w,
              role: _role,
              onEdit: () => _showEditWarehouseDialog(w),
              onDelete: () => _showDeleteWarehouseDialog(w),
            );
          },
        );
      },
    );
  }

  // --- Dialogs ---

  void _showAddWarehouseDialog() {
    final nameController = TextEditingController();
    final addressController = TextEditingController();
    final contactController = TextEditingController();
    final phoneController = TextEditingController();
    final gstController = TextEditingController();
    final adminEmailController = TextEditingController();
    final adminPasswordController = TextEditingController();
    bool isPasswordVisible = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: const Text('Add New Warehouse',
                style: TextStyle(fontWeight: FontWeight.bold)),
            content: Container(
              width: 500,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                        controller: nameController,
                        decoration: const InputDecoration(labelText: 'Name')),
                    TextField(
                        controller: addressController,
                        decoration:
                            const InputDecoration(labelText: 'Address')),
                    TextField(
                        controller: contactController,
                        decoration:
                            const InputDecoration(labelText: 'Contact Person')),
                    TextField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        maxLength: 10,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        decoration: const InputDecoration(
                            labelText: 'Phone',
                            prefixText: '+91 ',
                            counterText: '')),
                    TextField(
                        controller: gstController,
                        decoration:
                            const InputDecoration(labelText: 'GST Number')),
                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 16),
                    const Text('Admin Credentials (Required)',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 12),
                    TextField(
                        controller: adminEmailController,
                        decoration: const InputDecoration(
                            labelText: 'Admin Email *',
                            prefixIcon: Icon(Icons.email_outlined, size: 20))),
                    TextField(
                        controller: adminPasswordController,
                        decoration: InputDecoration(
                          labelText: 'Admin Password *',
                          prefixIcon: const Icon(Icons.lock_outline, size: 20),
                          suffixIcon: IconButton(
                            icon: Icon(
                              isPasswordVisible
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 20,
                            ),
                            onPressed: () {
                              setStateDialog(() {
                                isPasswordVisible = !isPasswordVisible;
                              });
                            },
                          ),
                        ),
                        obscureText: !isPasswordVisible),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel',
                    style: TextStyle(color: AppColors.textGray)),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8, bottom: 8),
                child: ElevatedButton(
                  onPressed: () async {
                    final phoneText = phoneController.text.trim();
                    if (nameController.text.trim().isEmpty ||
                        adminEmailController.text.trim().isEmpty ||
                        adminPasswordController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content:
                                Text('Name, Email, and Password are required')),
                      );
                      return;
                    }
                    if (phoneText.isNotEmpty && phoneText.length != 10) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content:
                                Text('Phone number must be exactly 10 digits')),
                      );
                      return;
                    }
                    try {
                      await _api.createWarehouse({
                        'name': nameController.text.trim(),
                        'location': {'address': addressController.text.trim()},
                        'contactPerson': contactController.text.trim(),
                        'phone': phoneText.isEmpty ? '' : '+91 $phoneText',
                        'gstNumber': gstController.text.trim(),
                        'adminEmail': adminEmailController.text.trim(),
                        'adminPassword': adminPasswordController.text,
                      });
                      if (mounted) {
                        Navigator.pop(ctx);
                        _loadData();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Warehouse added successfully')),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error: $e')),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 12),
                  ),
                  child: const Text('Save'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showEditWarehouseDialog(dynamic w) {
    String phoneText = w['phone'] ?? '';
    if (phoneText.startsWith('+91 '))
      phoneText = phoneText.substring(4);
    else if (phoneText.startsWith('+91')) phoneText = phoneText.substring(3);

    final nameController = TextEditingController(text: w['name']);
    final addressController =
        TextEditingController(text: w['location']?['address']);
    final contactController = TextEditingController(text: w['contactPerson']);
    final phoneController = TextEditingController(text: phoneText);
    final gstController = TextEditingController(text: w['gstNumber']);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Warehouse'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Name')),
            TextField(
                controller: addressController,
                decoration: const InputDecoration(labelText: 'Address')),
            TextField(
                controller: contactController,
                decoration: const InputDecoration(labelText: 'Contact Person')),
            TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                    labelText: 'Phone', prefixText: '+91 ', counterText: '')),
            TextField(
                controller: gstController,
                decoration: const InputDecoration(labelText: 'GST Number')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final phoneText = phoneController.text.trim();
              if (phoneText.isNotEmpty && phoneText.length != 10) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Phone number must be exactly 10 digits')),
                );
                return;
              }
              try {
                await _api.updateWarehouse(w['_id'], {
                  'name': nameController.text,
                  'location': {'address': addressController.text},
                  'contactPerson': contactController.text,
                  'phone': phoneText.isEmpty ? '' : '+91 $phoneText',
                  'gstNumber': gstController.text,
                });
                Navigator.pop(ctx);
                _loadData();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Warehouse updated successfully')),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  void _showDeleteWarehouseDialog(dynamic w) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Warehouse'),
        content: Text(
            'Are you sure you want to delete ${w['name']}? This action is permanent.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel',
                  style: TextStyle(color: AppColors.textGray))),
          ElevatedButton(
            onPressed: () async {
              try {
                await _api.deleteWarehouse(w['_id']);
                if (mounted) {
                  Navigator.pop(ctx);
                  _loadData();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Warehouse deleted successfully')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showInitialStockDialog() {
    String? selectedWarehouseId =
        _role == 'warehouse_admin' ? _myWarehouseId : null;
    String searchQuery = '';
    List<Map<String, dynamic>> entries = [];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) {
          final filteredResults = _products
              .where((p) => p['name']
                  .toString()
                  .toLowerCase()
                  .contains(searchQuery.toLowerCase()))
              .toList();
          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: const Text('Bulk Initialize Stock'),
            content: SizedBox(
              width: 850,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: 'Select Warehouse',
                        border: OutlineInputBorder(),
                      ),
                      value: selectedWarehouseId,
                      items: _warehouses.map((w) {
                        return DropdownMenuItem<String>(
                          value: w['_id'],
                          child: Text(w['name']),
                        );
                      }).toList(),
                      onChanged: _role == 'warehouse_admin'
                          ? null
                          : (val) =>
                              setStateDialog(() => selectedWarehouseId = val),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      onChanged: (val) =>
                          setStateDialog(() => searchQuery = val),
                      decoration: InputDecoration(
                        hintText: 'Search products by name...',
                        prefixIcon: const Icon(Icons.search, size: 20),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      constraints: const BoxConstraints(maxHeight: 250),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        children: filteredResults.map((p) {
                          return ListTile(
                            dense: true,
                            leading: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.add,
                                  size: 16, color: AppColors.primary),
                            ),
                            title: Text(p['name'] ?? '',
                                style: const TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w500)),
                            subtitle: Text('Price: ₹${p['price'] ?? 0}',
                                style: const TextStyle(fontSize: 11)),
                            trailing: const Icon(Icons.arrow_forward_ios,
                                size: 12, color: Colors.grey),
                            onTap: () {
                              setStateDialog(() {
                                final existingIdx = entries.indexWhere(
                                    (e) => e['productId'] == p['_id']);

                                if (existingIdx != -1) {
                                  final currentQty = int.tryParse(
                                          entries[existingIdx]
                                                  ['quantityController']
                                              .text) ??
                                      0;
                                  final newQty = currentQty + 1;
                                  entries[existingIdx]['quantityController']
                                      .text = newQty.toString();

                                  final unitPrice =
                                      entries[existingIdx]['unitPrice'] ?? 0.0;
                                  entries[existingIdx]['priceController'].text =
                                      (unitPrice * newQty).toString();
                                } else {
                                  final unitPrice =
                                      (p['price'] ?? 0).toDouble();
                                  entries.add({
                                    'productId': p['_id'],
                                    'productName': p['name'],
                                    'unitPrice': unitPrice,
                                    'quantityController':
                                        TextEditingController(text: '1'),
                                    'priceController': TextEditingController(
                                        text: unitPrice.toString()),
                                  });
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Row(
                      children: [
                        Expanded(flex: 3, child: Text('Product')),
                        SizedBox(width: 8),
                        Expanded(flex: 1, child: Text('Qty')),
                        SizedBox(width: 8),
                        Expanded(flex: 2, child: Text('Price')),
                        SizedBox(width: 48),
                      ],
                    ),
                    const Divider(),
                    ...entries.asMap().entries.map((entryMap) {
                      int idx = entryMap.key;
                      var item = entryMap.value;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                item['productName'] ?? 'Unknown',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w500, fontSize: 13),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 1,
                              child: TextField(
                                controller: item['quantityController'],
                                keyboardType: TextInputType.number,
                                onChanged: (val) {
                                  setStateDialog(() {
                                    final qty = int.tryParse(val) ?? 0;
                                    final unitPrice = item['unitPrice'] ?? 0.0;
                                    item['priceController'].text =
                                        (unitPrice * qty).toString();
                                  });
                                },
                                decoration: const InputDecoration(
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: item['priceController'],
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                  hintText: 'Total Price',
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: entries.isNotEmpty
                                  ? () => setStateDialog(
                                      () => entries.removeAt(idx))
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline,
                                  color: Colors.red),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                    const SizedBox(height: 16),
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          const Text('Grand Total: ',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16)),
                          Text(
                            '₹${entries.fold(0.0, (sum, item) => sum + (double.tryParse(item['priceController'].text) ?? 0.0)).toStringAsFixed(2)}',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel')),
              ElevatedButton(
                onPressed: selectedWarehouseId == null ||
                        entries.any((e) => e['productId'] == null)
                    ? null
                    : () async {
                        try {
                          await _api.bulkAdjustStock({
                            'warehouseId': selectedWarehouseId,
                            'type': 'Restock',
                            'notes': 'Bulk Initial Entry',
                            'items': entries
                                .map((e) => {
                                      'productId': e['productId'],
                                      'quantity': int.parse(
                                          e['quantityController'].text),
                                      'price': double.tryParse(
                                              e['priceController'].text) ??
                                          0.0,
                                    })
                                .toList(),
                          });
                          Navigator.pop(ctx);
                          _loadData();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text(
                                    'Bulk stock initialization successful')),
                          );
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error: $e')),
                          );
                        }
                      },
                child: const Text('Initialize All'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _WarehouseCard extends StatefulWidget {
  final dynamic warehouse;
  final String role;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _WarehouseCard({
    required this.warehouse,
    required this.role,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<_WarehouseCard> createState() => _WarehouseCardState();
}

class _WarehouseCardState extends State<_WarehouseCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final w = widget.warehouse;
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        transform: Matrix4.identity()
          ..translate(0.0, _isHovered ? -8.0 : 0.0, 0.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _isHovered
                ? AppColors.primary.withOpacity(0.3)
                : Colors.grey[100]!,
          ),
          boxShadow: [
            BoxShadow(
              color: _isHovered
                  ? AppColors.primary.withOpacity(0.12)
                  : Colors.black.withOpacity(0.04),
              blurRadius: _isHovered ? 25 : 15,
              offset: Offset(0, _isHovered ? 12 : 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => WarehouseDetailScreen(warehouse: w),
                ),
              );
            },
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _isHovered
                              ? AppColors.primary
                              : AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.warehouse,
                          color: _isHovered ? Colors.white : AppColors.primary,
                          size: 24,
                        ),
                      ),
                      if (widget.role == 'super_admin')
                        Row(
                          children: [
                            IconButton(
                              onPressed: widget.onEdit,
                              icon: Icon(
                                Icons.edit_outlined,
                                color: _isHovered
                                    ? AppColors.primary
                                    : AppColors.textGray,
                                size: 20,
                              ),
                              constraints: const BoxConstraints(),
                              padding: EdgeInsets.zero,
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              onPressed: widget.onDelete,
                              icon: Icon(
                                Icons.delete_outline,
                                color: _isHovered
                                    ? Colors.red
                                    : AppColors.textGray,
                                size: 20,
                              ),
                              constraints: const BoxConstraints(),
                              padding: EdgeInsets.zero,
                            ),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    w['name'],
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textBlack,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    w['location']?['address'] ?? 'No Address',
                    style: const TextStyle(
                      color: AppColors.textGray,
                      fontSize: 13,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (w['gstNumber'] != null &&
                      w['gstNumber'].toString().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'GST: ${w['gstNumber']}',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const Spacer(),
                  Divider(
                    height: 24,
                    color: _isHovered
                        ? AppColors.primary.withOpacity(0.1)
                        : Colors.grey[200],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Contact Person',
                                style: TextStyle(
                                    color: AppColors.textGray,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500)),
                            Text(w['contactPerson'] ?? 'N/A',
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textBlack)),
                          ],
                        ),
                      ),
                      Container(
                        height: 24,
                        width: 1,
                        color: Colors.grey[200],
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Phone',
                                style: TextStyle(
                                    color: AppColors.textGray,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500)),
                            Text(w['phone'] ?? 'N/A',
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textBlack)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
