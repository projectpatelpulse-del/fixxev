import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WarehouseManagementScreen extends StatefulWidget {
  const WarehouseManagementScreen({super.key});

  @override
  State<WarehouseManagementScreen> createState() =>
      _WarehouseManagementScreenState();
}

class _WarehouseManagementScreenState extends State<WarehouseManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ApiService _api = ApiService();
  bool _isLoading = true;
  List<dynamic> _warehouses = [];
  List<dynamic> _inventory = [];
  List<dynamic> _movements = [];
  List<dynamic> _products = [];
  List<dynamic> _stockRequests = [];
  bool _showLowStockOnly = false;
  String _role = 'super_admin';
  String? _myWarehouseId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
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
      final inventory =
          await _api.getInventory(onlyLowStock: _showLowStockOnly);
      final movements = await _api.getStockMovements();
      final products = await _api.getProducts();
      final stockRequests = await _api.getStockRequests();

      setState(() {
        _warehouses = warehouses;
        _inventory = inventory;
        _movements = movements;
        _products = products;
        _stockRequests = _role == 'warehouse_admin'
            ? stockRequests
                .where((r) => r['warehouseId']?['_id'] == _myWarehouseId)
                .toList()
            : stockRequests;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading WMS data: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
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
                                  if (!isWarehouseAdmin) ...[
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
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: TabBar(
                            controller: _tabController,
                            labelColor: AppColors.primary,
                            unselectedLabelColor: AppColors.textGray,
                            indicatorColor: AppColors.primary,
                            indicatorSize: TabBarIndicatorSize.label,
                            tabs: const [
                              Tab(text: 'Warehouses'),
                              Tab(text: 'Current Stock'),
                              Tab(text: 'Movement Logs'),
                              Tab(text: 'Stock Requests'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Expanded(
                          child: _isLoading
                              ? const Center(child: CircularProgressIndicator())
                              : TabBarView(
                                  controller: _tabController,
                                  children: [
                                    _buildWarehouseListTab(),
                                    _buildInventoryTab(),
                                    _buildMovementsTab(),
                                    _buildStockRequestsTab(),
                                  ],
                                ),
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
    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: _warehouses.length,
      itemBuilder: (context, index) {
        final w = _warehouses[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.warehouse,
                    color: AppColors.primary, size: 30),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(w['name'],
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(w['location']?['address'] ?? 'No Address',
                        style: const TextStyle(color: AppColors.textGray)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Contact: ${w['contactPerson'] ?? 'N/A'}',
                      style: const TextStyle(fontWeight: FontWeight.w500)),
                  Text(w['phone'] ?? '',
                      style: const TextStyle(
                          color: AppColors.textGray, fontSize: 13)),
                ],
              ),
              if (_role == 'super_admin') ...[
                const SizedBox(width: 20),
                IconButton(
                    onPressed: () => _showEditWarehouseDialog(w),
                    icon: const Icon(Icons.edit_outlined,
                        color: AppColors.textGray)),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildInventoryTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Text('Low Stock Only',
                  style: TextStyle(fontWeight: FontWeight.w500)),
              Switch(
                value: _showLowStockOnly,
                onChanged: (val) {
                  setState(() => _showLowStockOnly = val);
                  _loadData();
                },
                activeColor: Colors.red,
              ),
            ],
          ),
        ),
        Expanded(
          child: _inventory.isEmpty
              ? const Center(child: Text('No stock data matching filters'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: DataTable(
                      horizontalMargin: 20,
                      columnSpacing: 40,
                      columns: const [
                        DataColumn(label: Text('Product')),
                        DataColumn(label: Text('Warehouse')),
                        DataColumn(label: Text('Quantity')),
                        DataColumn(label: Text('Bin Location')),
                        DataColumn(label: Text('Actions')),
                      ],
                      rows: _inventory.map((i) {
                        final bool isLowStock =
                            (i['quantity'] ?? 0) <= (i['minStockLevel'] ?? 10);
                        return DataRow(cells: [
                          DataCell(Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(i['productId']?['name'] ?? 'Unknown'),
                              if (isLowStock) ...[
                                const SizedBox(width: 8),
                                const Icon(Icons.warning_amber_rounded,
                                    color: Colors.red, size: 16),
                              ],
                            ],
                          )),
                          DataCell(
                              Text(i['warehouseId']?['name'] ?? 'Unknown')),
                          DataCell(Text('${i['quantity']}',
                              style: TextStyle(
                                  color: isLowStock ? Colors.red : null,
                                  fontWeight: isLowStock
                                      ? FontWeight.bold
                                      : FontWeight.normal))),
                          DataCell(Text(i['binLocation'] ?? 'N/A')),
                          DataCell(Row(
                            children: [
                              IconButton(
                                  onPressed: () => _showTransferDialog(i),
                                  icon: const Icon(Icons.swap_horiz,
                                      color: Colors.blue)),
                              IconButton(
                                  onPressed: () => _showAdjustStockDialog(i),
                                  icon: const Icon(Icons.add_circle_outline,
                                      color: Colors.green)),
                            ],
                          )),
                        ]);
                      }).toList(),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildMovementsTab() {
    return ListView.separated(
      padding: const EdgeInsets.all(24),
      itemCount: _movements.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final m = _movements[index];
        final bool isTransfer = m['type'] == 'Transfer';
        return ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: CircleAvatar(
            backgroundColor: _getMovementColor(m['type']).withOpacity(0.1),
            child: Icon(_getMovementIcon(m['type']),
                color: _getMovementColor(m['type']), size: 20),
          ),
          title: Text('${m['productId']?['name'] ?? 'Product'} - ${m['type']}'),
          subtitle: Text(isTransfer
              ? '${m['fromWarehouseId']?['name']} ➔ ${m['toWarehouseId']?['name']}'
              : m['toWarehouseId']?['name'] ?? 'Warehouse'),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${m['quantity'] > 0 ? '+' : ''}${m['quantity']}',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _getMovementColor(m['type']))),
              Text(
                  DateFormat('MMM dd, HH:mm')
                      .format(DateTime.parse(m['createdAt'])),
                  style:
                      const TextStyle(fontSize: 11, color: AppColors.textGray)),
            ],
          ),
        );
      },
    );
  }

  Color _getMovementColor(String type) {
    switch (type) {
      case 'Restock':
        return Colors.green;
      case 'Transfer':
        return Colors.blue;
      case 'Sale':
        return Colors.orange;
      case 'Adjustment':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  IconData _getMovementIcon(String type) {
    switch (type) {
      case 'Restock':
        return Icons.add_business;
      case 'Transfer':
        return Icons.swap_horiz;
      case 'Sale':
        return Icons.shopping_basket;
      case 'Adjustment':
        return Icons.settings;
      default:
        return Icons.info_outline;
    }
  }

  // --- Dialogs ---

  void _showAddWarehouseDialog() {
    final nameController = TextEditingController();
    final addressController = TextEditingController();
    final contactController = TextEditingController();
    final phoneController = TextEditingController();
    final adminEmailController = TextEditingController();
    final adminPasswordController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add New Warehouse'),
        content: SingleChildScrollView(
          child: Column(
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
                  decoration:
                      const InputDecoration(labelText: 'Contact Person')),
              TextField(
                  controller: phoneController,
                  decoration: const InputDecoration(labelText: 'Phone')),
              const Divider(height: 32),
              const Text('Admin Credentials (Required)',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              TextField(
                  controller: adminEmailController,
                  decoration: const InputDecoration(
                      labelText: 'Admin Email *', hintText: 'Required')),
              TextField(
                  controller: adminPasswordController,
                  decoration: const InputDecoration(
                      labelText: 'Admin Password *', hintText: 'Required'),
                  obscureText: true),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.trim().isEmpty ||
                  adminEmailController.text.trim().isEmpty ||
                  adminPasswordController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Name, Email, and Password are required')),
                );
                return;
              }
              try {
                await _api.createWarehouse({
                  'name': nameController.text.trim(),
                  'location': {'address': addressController.text.trim()},
                  'contactPerson': contactController.text.trim(),
                  'phone': phoneController.text.trim(),
                  'adminEmail': adminEmailController.text.trim(),
                  'adminPassword': adminPasswordController.text,
                });
                Navigator.pop(ctx);
                _loadData();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Warehouse added successfully')),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showEditWarehouseDialog(dynamic w) {
    final nameController = TextEditingController(text: w['name']);
    final addressController =
        TextEditingController(text: w['location']?['address']);
    final contactController = TextEditingController(text: w['contactPerson']);
    final phoneController = TextEditingController(text: w['phone']);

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
                decoration: const InputDecoration(labelText: 'Phone')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              try {
                await _api.updateWarehouse(w['_id'], {
                  'name': nameController.text,
                  'location': {'address': addressController.text},
                  'contactPerson': contactController.text,
                  'phone': phoneController.text,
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

  void _showTransferDialog(dynamic i) {
    final quantityController = TextEditingController();
    String? selectedToWarehouseId;
    final otherWarehouses =
        _warehouses.where((w) => w['_id'] != i['warehouseId']['_id']).toList();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: Text('Transfer ${i['productId']['name']}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Available: ${i['quantity']}'),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'To Warehouse'),
                value: selectedToWarehouseId,
                items: otherWarehouses.map((w) {
                  return DropdownMenuItem<String>(
                    value: w['_id'],
                    child: Text(w['name']),
                  );
                }).toList(),
                onChanged: (val) =>
                    setStateDialog(() => selectedToWarehouseId = val),
              ),
              TextField(
                controller: quantityController,
                decoration: const InputDecoration(labelText: 'Quantity'),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: selectedToWarehouseId == null
                  ? null
                  : () async {
                      try {
                        await _api.transferStock({
                          'productId': i['productId']['_id'],
                          'fromWarehouseId': i['warehouseId']['_id'],
                          'toWarehouseId': selectedToWarehouseId,
                          'quantity': int.parse(quantityController.text),
                          'notes': 'Internal Transfer',
                        });
                        Navigator.pop(ctx);
                        _loadData();
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error: $e')),
                        );
                      }
                    },
              child: const Text('Transfer'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAdjustStockDialog(dynamic i) {
    final quantityController = TextEditingController();
    String type = 'Restock';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: Text('Adjust Stock: ${i['productId']['name']}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: type,
                decoration: const InputDecoration(labelText: 'Adjustment Type'),
                items: ['Restock', 'Adjustment', 'Return']
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (val) => setStateDialog(() => type = val!),
              ),
              TextField(
                controller: quantityController,
                decoration: const InputDecoration(
                    labelText:
                        'Quantity (Positive to add, Negative to remove)'),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                try {
                  await _api.adjustStock({
                    'productId': i['productId']['_id'],
                    'warehouseId': i['warehouseId']['_id'],
                    'quantity': int.parse(quantityController.text),
                    'type': type,
                    'notes': 'Manual Adjustment',
                  });
                  Navigator.pop(ctx);
                  _loadData();
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
  }

  void _showInitialStockDialog() {
    String? selectedWarehouseId =
        _role == 'warehouse_admin' ? _myWarehouseId : null;
    List<Map<String, dynamic>> entries = [
      {
        'productId': null,
        'quantityController': TextEditingController(text: '0'),
        'binController': TextEditingController(),
      }
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text('Bulk Initialize Stock'),
          content: SizedBox(
            width: 600,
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
                  const SizedBox(height: 24),
                  const Row(
                    children: [
                      Expanded(flex: 3, child: Text('Product')),
                      SizedBox(width: 8),
                      Expanded(flex: 1, child: Text('Qty')),
                      SizedBox(width: 8),
                      Expanded(flex: 2, child: Text('Bin Location')),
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
                            child: DropdownButton<String>(
                              isExpanded: true,
                              hint: const Text('Select Product'),
                              value: item['productId'],
                              underline: const SizedBox(),
                              items: _products.map((p) {
                                return DropdownMenuItem<String>(
                                  value: p['_id'],
                                  child: Text(p['name'],
                                      overflow: TextOverflow.ellipsis),
                                );
                              }).toList(),
                              onChanged: (val) =>
                                  setStateDialog(() => item['productId'] = val),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 1,
                            child: TextField(
                              controller: item['quantityController'],
                              keyboardType: TextInputType.number,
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
                              controller: item['binController'],
                              decoration: const InputDecoration(
                                isDense: true,
                                border: OutlineInputBorder(),
                                hintText: 'Bin',
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: entries.length > 1
                                ? () =>
                                    setStateDialog(() => entries.removeAt(idx))
                                : null,
                            icon: const Icon(Icons.remove_circle_outline,
                                color: Colors.red),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: () {
                      setStateDialog(() {
                        entries.add({
                          'productId': null,
                          'quantityController':
                              TextEditingController(text: '0'),
                          'binController': TextEditingController(),
                        });
                      });
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Add Another Product'),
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
                                    'quantity':
                                        int.parse(e['quantityController'].text),
                                    'binLocation': e['binController'].text,
                                  })
                              .toList(),
                        });
                        Navigator.pop(ctx);
                        _loadData();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content:
                                  Text('Bulk stock initialization successful')),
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
        ),
      ),
    );
  }

  Widget _buildStockRequestsTab() {
    if (_stockRequests.isEmpty) {
      return const Center(child: Text('No stock requests found'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: _stockRequests.length,
      itemBuilder: (context, index) {
        final req = _stockRequests[index];
        final product = req['productId'] ?? {};
        final warehouse = req['warehouseId'] ?? {};
        final status = req['status'] ?? 'Pending';
        final bool isSuperAdmin = _role == 'super_admin';

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey[200]!),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.assignment_outlined,
                    color: AppColors.primary),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product['name'] ?? 'Unknown Product',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 4),
                    Text('Warehouse: ${warehouse['name'] ?? 'Unknown'}',
                        style: const TextStyle(
                            color: AppColors.textGray, fontSize: 13)),
                    if (req['notes'] != null && req['notes'].isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text('Notes: ${req['notes']}',
                          style: const TextStyle(
                              color: AppColors.textGray,
                              fontSize: 12,
                              fontStyle: FontStyle.italic)),
                    ],
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Quantity: ${req['quantity']}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 8),
                  _buildRequestStatusChip(status),
                ],
              ),
              if (isSuperAdmin) ...[
                const SizedBox(width: 24),
                _buildRequestActionButtons(req),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildRequestStatusChip(String status) {
    Color color = Colors.grey;
    switch (status) {
      case 'Pending':
        color = Colors.orange;
        break;
      case 'Approved':
        color = Colors.blue;
        break;
      case 'Shipped':
        color = Colors.purple;
        break;
      case 'Completed':
        color = Colors.green;
        break;
      case 'Rejected':
        color = Colors.red;
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(status,
          style: TextStyle(
              color: color, fontWeight: FontWeight.bold, fontSize: 11)),
    );
  }

  Widget _buildRequestActionButtons(dynamic req) {
    final status = req['status'];
    return Row(
      children: [
        if (status == 'Pending') ...[
          IconButton(
            onPressed: () => _processRequest(req, 'Approve'),
            icon: const Icon(Icons.check_circle_outline, color: Colors.green),
            tooltip: 'Approve',
          ),
          IconButton(
            onPressed: () => _processRequest(req, 'Reject'),
            icon: const Icon(Icons.cancel_outlined, color: Colors.red),
            tooltip: 'Reject',
          ),
        ],
        if (status == 'Approved')
          IconButton(
            onPressed: () => _processRequest(req, 'Ship'),
            icon:
                const Icon(Icons.local_shipping_outlined, color: Colors.purple),
            tooltip: 'Ship',
          ),
        if (status == 'Shipped' ||
            (status == 'Approved' && _role == 'super_admin'))
          IconButton(
            onPressed: () => _processRequest(req, 'Complete'),
            icon: const Icon(Icons.done_all, color: Colors.green),
            tooltip: 'Complete',
          ),
      ],
    );
  }

  Future<void> _processRequest(dynamic req, String action) async {
    try {
      if (action == 'Approve') {
        await _api.approveStockRequest(req['_id'], 'Approved by Admin');
      } else if (action == 'Reject') {
        await _api.rejectStockRequest(req['_id'], 'Rejected by Admin');
      } else if (action == 'Ship') {
        await _api.shipStockRequest(req['_id'], 'Shipped by Admin');
      } else if (action == 'Complete') {
        await _api.completeStockRequest(req['_id'], 'Completed by Admin');
      }
      _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Request $action successfully')),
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
