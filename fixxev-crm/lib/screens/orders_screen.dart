import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';
import '../services/pdf_service.dart';
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/order_dialogs.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final ApiService _apiService = ApiService();
  final PdfService _pdfService = PdfService();
  List<dynamic> _orders = [];
  bool _isLoading = true;
  String _selectedFilter = 'All'; // All, Online, Franchise, Offline, Warehouse
  String _selectedStatus = 'All'; // All, Processing, Shipped, Cancelled
  String _searchQuery = '';
  DateTime? _startDate;
  DateTime? _endDate;
  List<dynamic> _categories = [];
  String _role = 'super_admin';
  String? _myWarehouseId;
  String? _myStoreId;

  @override
  void initState() {
    super.initState();
    _loadSessionInfo();
    _fetchOrders();
    _fetchCategories();
  }

  Future<void> _loadSessionInfo() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _role = prefs.getString('role') ?? 'super_admin';
        _myWarehouseId = prefs.getString('warehouseId');
        _myStoreId = prefs.getString('storeId');

        if (_role == 'franchise_admin') {
          _selectedFilter = 'Franchise';
        } else if (_role == 'warehouse_admin') {
          _selectedFilter = 'Warehouse';
        }
      });
    }
  }

  Future<void> _fetchOrders() async {
    try {
      final data = await _apiService.getOrders();
      if (mounted) {
        setState(() {
          _orders = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching orders: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchCategories() async {
    try {
      final categories = await _apiService.getCategories();
      if (mounted) {
        setState(() {
          _categories = categories;
        });
      }
    } catch (e) {
      debugPrint('Error fetching categories: $e');
    }
  }

  List<dynamic> get _baseFilteredOrders {
    List<dynamic> filtered = _orders;

    // 0. Role based filtering (Pre-filter)
    if (_role == 'warehouse_admin' && _myWarehouseId != null) {
      filtered = filtered
          .where((o) =>
              o['warehouseId'] == _myWarehouseId ||
              o['toWarehouseId'] == _myWarehouseId)
          .toList();
    } else if (_role == 'franchise_admin' && _myStoreId != null) {
      filtered = filtered
          .where((o) =>
              o['storeId']?.toString() == _myStoreId ||
              o['franchiseId']?.toString() == _myStoreId)
          .toList();
    }

    // 1. Filter by Source
    if (_selectedFilter != 'All') {
      filtered = filtered.where((o) {
        final src = o['source'] ?? 'Offline';
        if (_selectedFilter == 'Warehouse') {
          return src == 'Warehouse' || src == 'Warehouse Request';
        }
        return src == _selectedFilter;
      }).toList();
    }

    // 2. Filter by Customer Name
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered
          .where((o) => (o['customerName'] ?? '')
              .toString()
              .toLowerCase()
              .contains(query))
          .toList();
    }

    // 3. Filter by Date Range
    if (_startDate != null && _endDate != null) {
      filtered = filtered.where((o) {
        final dateStr = o['createdAt'];
        if (dateStr == null) return false;
        try {
          final date = DateTime.parse(dateStr).toLocal();
          final start =
              DateTime(_startDate!.year, _startDate!.month, _startDate!.day);
          final end = DateTime(
              _endDate!.year, _endDate!.month, _endDate!.day, 23, 59, 59);
          return (date.isAfter(start) || date.isAtSameMomentAs(start)) &&
              (date.isBefore(end) || date.isAtSameMomentAs(end));
        } catch (e) {
          return false;
        }
      }).toList();
    }

    return filtered;
  }

  List<dynamic> get _filteredOrders {
    List<dynamic> filtered = _baseFilteredOrders;

    // Filter by Status
    if (_selectedStatus != 'All') {
      filtered = filtered.where((o) {
        final status = o['status'] ?? '';
        if (_selectedStatus == 'Processing') {
          return status == 'Processing' || status == 'Pending';
        } else if (_selectedStatus == 'Shipped') {
          return status == 'Shipped';
        } else if (_selectedStatus == 'Completed') {
          return status == 'Completed';
        } else if (_selectedStatus == 'Cancelled') {
          return status == 'Cancelled';
        }
        return true;
      }).toList();
    }

    return filtered;
  }

  Future<void> _updateStatus(
      Map<String, dynamic> order, String newStatus) async {
    final id = order['_id'];
    if (id == null) return;
    try {
      await _apiService.updateOrderStatus(id, newStatus);
      _fetchOrders();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Order status updated to $newStatus'),
            backgroundColor: AppColors.secondary,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update status: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  Future<void> _deleteOrder(Map<String, dynamic> order) async {
    final id = order['_id'];
    if (id == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Order'),
        content: Text(
            'Are you sure you want to delete order ${order['orderId']}? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _apiService.deleteOrder(id);
      _fetchOrders();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Order deleted successfully'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete order: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  Future<void> _showDownloadDialog(Map<String, dynamic> order,
      {String invoiceType = 'All'}) async {
    // Extract franchise/warehouse data for auto-fill
    final franchise = order['franchiseId'] is Map
        ? order['franchiseId'] as Map<String, dynamic>
        : null;
    final warehouse = order['warehouseId'] is Map
        ? order['warehouseId'] as Map<String, dynamic>
        : null;

    // Auto-fill customer name
    String autoName = order['customerName'] ?? '';
    if (autoName.isEmpty) {
      if (franchise != null)
        autoName = franchise['ownerName'] ?? franchise['name'] ?? '';
      else if (warehouse != null)
        autoName = warehouse['contactPerson'] ?? warehouse['name'] ?? '';
    }

    // Auto-fill email
    String autoEmail = '';
    if (franchise != null)
      autoEmail = franchise['email'] ?? '';
    else if (warehouse != null) autoEmail = warehouse['adminEmail'] ?? '';
    if (autoEmail.isEmpty) autoEmail = 'customer@email.com';

    // Auto-fill phone
    String autoPhone = order['customerPhone'] ?? '';
    if (autoPhone.isEmpty) {
      if (franchise != null)
        autoPhone = franchise['mobile'] ?? '';
      else if (warehouse != null) autoPhone = warehouse['phone'] ?? '';
    }

    // Auto-fill GST
    String autoGst = order['gstNumber'] ?? '';
    if (autoGst.isEmpty) {
      if (franchise != null)
        autoGst = franchise['gstNumber'] ?? '';
      else if (warehouse != null) autoGst = warehouse['gstNumber'] ?? '';
    }

    // Auto-fill address
    String autoAddress = '';
    if (order['billingAddress'] != null) {
      final ba = order['billingAddress'];
      final parts = <String>[];
      if ((ba['street'] ?? '').toString().isNotEmpty) parts.add(ba['street']);
      if ((ba['city'] ?? '').toString().isNotEmpty) parts.add(ba['city']);
      if ((ba['state'] ?? '').toString().isNotEmpty) parts.add(ba['state']);
      if ((ba['zipCode'] ?? '').toString().isNotEmpty) parts.add(ba['zipCode']);
      autoAddress = parts.join(', ');
    } else if (order['customerAddress']?.toString().isNotEmpty == true) {
      autoAddress = order['customerAddress'];
    }
    if (autoAddress.isEmpty) {
      if (franchise != null) {
        final parts = <String>[];
        if ((franchise['address'] ?? '').toString().isNotEmpty)
          parts.add(franchise['address']);
        if ((franchise['city'] ?? '').toString().isNotEmpty)
          parts.add(franchise['city']);
        if ((franchise['pincode'] ?? '').toString().isNotEmpty)
          parts.add(franchise['pincode']);
        autoAddress = parts.join(', ');
      } else if (warehouse != null && warehouse['location'] is Map) {
        final loc = warehouse['location'] as Map<String, dynamic>;
        final parts = <String>[];
        if ((loc['address'] ?? '').toString().isNotEmpty)
          parts.add(loc['address']);
        if ((loc['city'] ?? '').toString().isNotEmpty) parts.add(loc['city']);
        if ((loc['state'] ?? '').toString().isNotEmpty) parts.add(loc['state']);
        if ((loc['zipCode'] ?? '').toString().isNotEmpty)
          parts.add(loc['zipCode']);
        autoAddress = parts.join(', ');
      }
    }

    // Auto-fill Place of Supply from franchise/warehouse state
    String autoPlaceOfSupply = 'Haryana (06)';
    if (franchise != null && (franchise['city'] ?? '').toString().isNotEmpty) {
      autoPlaceOfSupply = franchise['city'];
    } else if (warehouse != null && warehouse['location'] is Map) {
      final loc = warehouse['location'] as Map<String, dynamic>;
      if ((loc['state'] ?? '').toString().isNotEmpty) {
        autoPlaceOfSupply = loc['state'];
      }
    }

    final nameController = TextEditingController(text: autoName);
    final emailController = TextEditingController(text: autoEmail);
    final phoneController = TextEditingController(text: autoPhone);
    final discountController = TextEditingController(text: '0');
    final designationController =
        TextEditingController(text: 'Managing Director');
    final addressController = TextEditingController(text: autoAddress);
    final customerGstController = TextEditingController(text: autoGst);
    final placeOfSupplyController =
        TextEditingController(text: autoPlaceOfSupply);
    final validityController = TextEditingController(text: '15 Days');
    final paymentTermsController = TextEditingController(
        text:
            '1. 100% Advance Payment.\n2. Payment should be made via Bank Transfer.');
    final declarationController = TextEditingController(
        text:
            'We declare that this proforma invoice shows the actual price of the goods described and that all particulars are true and correct. This is a computer-generated document and does not require a physical signature.');
    final invoiceIdController =
        TextEditingController(text: order['orderId'] ?? '');

    final items = (order['items'] as List<dynamic>?) ?? [];
    final priceControllers = items.map((item) {
      return TextEditingController(text: item['price']?.toString() ?? '0');
    }).toList();
    final taxControllers = items.map((item) {
      return TextEditingController(
          text: '18'); // Default to 18% as per standard
    }).toList();
    final qtyControllers = items.map((item) {
      return TextEditingController(text: item['quantity']?.toString() ?? '1');
    }).toList();
    final hsnControllers = items.map((item) {
      return TextEditingController(
          text: item['hsn'] ?? '8512'); // Use product HSN if available
    }).toList();

    return showDialog(
      context: context,
      builder: (ctx) {
        final bool isDesktop = Responsive.isDesktop(ctx);
        final bool isMobile = Responsive.isMobile(ctx);

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.symmetric(
              horizontal: isMobile ? 12 : 24, vertical: 24),
          child: Container(
            width: isDesktop ? 800 : (isMobile ? double.infinity : 600),
            constraints:
                BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.9),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary,
                        AppColors.primary.withOpacity(0.85),
                      ],
                    ),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.receipt_long,
                            color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        invoiceType == 'Proforma Invoice'
                            ? 'Proforma Details'
                            : invoiceType == 'Purchase Invoice'
                                ? 'Purchase Invoice Details'
                                : 'Invoice Details',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close, color: Colors.white),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),

                // Content
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Customer Information',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppColors.textBlack,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (isDesktop)
                          Row(
                            children: [
                              Expanded(
                                child: _buildDialogField(
                                  controller: nameController,
                                  label: 'Customer Name',
                                  icon: Icons.person_outline,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildDialogField(
                                  controller: designationController,
                                  label: 'Designation',
                                  icon: Icons.badge_outlined,
                                ),
                              ),
                            ],
                          )
                        else ...[
                          _buildDialogField(
                            controller: nameController,
                            label: 'Customer Name',
                            icon: Icons.person_outline,
                          ),
                          const SizedBox(height: 16),
                          _buildDialogField(
                            controller: designationController,
                            label: 'Designation',
                            icon: Icons.badge_outlined,
                          ),
                        ],
                        const SizedBox(height: 16),
                        if (isDesktop)
                          Row(
                            children: [
                              Expanded(
                                child: _buildDialogField(
                                  controller: emailController,
                                  label: 'Customer Email',
                                  icon: Icons.alternate_email,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildDialogField(
                                  controller: phoneController,
                                  label: 'Customer Phone',
                                  icon: Icons.phone_android,
                                  prefixText: '+91 ',
                                  isNumber: true,
                                  maxLength: 10,
                                ),
                              ),
                            ],
                          )
                        else ...[
                          _buildDialogField(
                            controller: emailController,
                            label: 'Customer Email',
                            icon: Icons.alternate_email,
                          ),
                          const SizedBox(height: 16),
                          _buildDialogField(
                            controller: phoneController,
                            label: 'Customer Phone',
                            icon: Icons.phone_android,
                            prefixText: '+91 ',
                            isNumber: true,
                            maxLength: 10,
                          ),
                        ],
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: _buildDialogField(
                                controller: addressController,
                                label: 'Customer Address',
                                icon: Icons.location_on_outlined,
                                maxLines: 2,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildDialogField(
                                controller: customerGstController,
                                label: 'GSTIN (Optional)',
                                icon: Icons.assignment_outlined,
                              ),
                            ),
                          ],
                        ),
                        if (invoiceType != 'Purchase Invoice') ...[
                          const SizedBox(height: 32),
                          const Text(
                            'Business Details',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: AppColors.textBlack,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (isDesktop)
                            Row(
                              children: [
                                Expanded(
                                  child: _buildDialogField(
                                    controller: placeOfSupplyController,
                                    label: 'Place of Supply',
                                    icon: Icons.location_on_outlined,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildDialogField(
                                    controller: validityController,
                                    label: 'Quote Validity',
                                    icon: Icons.timer_outlined,
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            _buildDialogField(
                              controller: placeOfSupplyController,
                              label: 'Place of Supply',
                              icon: Icons.location_on_outlined,
                            ),
                            const SizedBox(height: 16),
                            _buildDialogField(
                              controller: validityController,
                              label: 'Quote Validity',
                              icon: Icons.timer_outlined,
                            ),
                          ],
                          const SizedBox(height: 16),
                          _buildDialogField(
                            controller: paymentTermsController,
                            label: 'Payment Terms',
                            icon: Icons.gavel_outlined,
                            maxLines: 2,
                          ),
                          const SizedBox(height: 16),
                          _buildDialogField(
                            controller: declarationController,
                            label: 'Declaration',
                            icon: Icons.description_outlined,
                            maxLines: 3,
                          ),
                        ],
                        // Removed Payment Details Section
                        const SizedBox(height: 32),
                        const Text(
                          'Invoice Settings',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppColors.textBlack,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (isDesktop)
                          Row(
                            children: [
                              Expanded(
                                child: _buildDialogField(
                                  controller: invoiceIdController,
                                  label: 'Invoice Number',
                                  icon: Icons.numbers,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildDialogField(
                                  controller: discountController,
                                  label: 'Discount Amount',
                                  icon: Icons.discount_outlined,
                                  isNumber: true,
                                ),
                              ),
                            ],
                          )
                        else ...[
                          _buildDialogField(
                            controller: invoiceIdController,
                            label: 'Invoice Number',
                            icon: Icons.numbers,
                          ),
                          const SizedBox(height: 16),
                          _buildDialogField(
                            controller: discountController,
                            label: 'Discount Amount',
                            icon: Icons.discount_outlined,
                            isNumber: true,
                          ),
                        ],
                        const SizedBox(height: 32),
                        const Row(
                          children: [
                            Icon(Icons.shopping_bag_outlined,
                                size: 18, color: AppColors.primary),
                            SizedBox(width: 8),
                            Text(
                              'Item Prices',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: AppColors.textBlack,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (items.isEmpty)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 20),
                              child: Text('No items in this order',
                                  style: TextStyle(color: AppColors.textGray)),
                            ),
                          )
                        else
                          LayoutBuilder(
                            builder: (context, constraints) {
                              return ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: items.length,
                                separatorBuilder: (ctx, idx) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final item = items[index];
                                  final controller = priceControllers[index];
                                  return Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                          color: AppColors.primary
                                              .withOpacity(0.08)),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.02),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                color: AppColors.primary
                                                    .withOpacity(0.08),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Icon(
                                                Icons.receipt_outlined,
                                                size: 20,
                                                color: AppColors.primary
                                                    .withOpacity(0.8),
                                              ),
                                            ),
                                            const SizedBox(width: 16),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item['name'] ??
                                                        'Item $index',
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 14,
                                                      color:
                                                          AppColors.textBlack,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    'SKU: ${item['productId']?.toString().toUpperCase() ?? "N/A"}',
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      color: AppColors.textGray,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 16),
                                        const Divider(height: 1),
                                        const SizedBox(height: 16),
                                        Row(
                                          children: [
                                            Expanded(
                                              flex: 2,
                                              child: _buildDialogField(
                                                controller:
                                                    hsnControllers[index],
                                                label: 'HSN/SAC',
                                                icon: Icons.numbers,
                                                isCompact: true,
                                                showIcon: false,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: _buildDialogField(
                                                controller:
                                                    qtyControllers[index],
                                                label: 'Qty',
                                                icon: Icons
                                                    .production_quantity_limits,
                                                isNumber: true,
                                                isCompact: true,
                                                showIcon: false,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              flex: 2,
                                              child: _buildDialogField(
                                                controller: controller,
                                                label: 'Price',
                                                icon: Icons.currency_rupee,
                                                prefixText: '₹',
                                                isNumber: true,
                                                isCompact: true,
                                                showIcon: false,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: _buildDialogField(
                                                controller:
                                                    taxControllers[index],
                                                label: 'Tax%',
                                                icon: Icons.percent,
                                                isNumber: true,
                                                isCompact: true,
                                                showIcon: false,
                                              ),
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
                      ],
                    ),
                  ),
                ),

                // Actions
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
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 16),
                        ),
                        child: const Text('Cancel',
                            style: TextStyle(
                                color: AppColors.textGray,
                                fontWeight: FontWeight.w600)),
                      ),
                      if (invoiceType == 'All' ||
                          invoiceType == 'Purchase Invoice') ...[
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _downloadPdf(
                              order,
                              title: 'PURCHASE INVOICE',
                              name: nameController.text,
                              designation: designationController.text,
                              email: emailController.text,
                              phone: '+91 ${phoneController.text}',
                              address: addressController.text,
                              discount:
                                  double.tryParse(discountController.text) ??
                                      0.0,
                              taxPercents: taxControllers
                                  .map((c) => double.tryParse(c.text) ?? 18.0)
                                  .toList(),
                              customPrices: priceControllers
                                  .map((c) => double.tryParse(c.text) ?? 0.0)
                                  .toList(),
                              customQuantities: qtyControllers
                                  .map((c) => int.tryParse(c.text) ?? 1)
                                  .toList(),
                              customHsnCodes:
                                  hsnControllers.map((c) => c.text).toList(),
                              customerGst: customerGstController.text.isEmpty
                                  ? null
                                  : customerGstController.text,
                              placeOfSupply: placeOfSupplyController.text,
                              validity: validityController.text,
                              paymentTerms: paymentTermsController.text,
                              declaration: declarationController.text,
                              invoiceNumber: invoiceIdController.text,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.teal,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 16),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          icon: const Icon(Icons.receipt_outlined, size: 20),
                          label: const Text('Purchase',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                      if (invoiceType == 'All' ||
                          invoiceType == 'Proforma Invoice') ...[
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _downloadPdf(
                              order,
                              title: 'PROFORMA INVOICE',
                              name: nameController.text,
                              designation: designationController.text,
                              email: emailController.text,
                              phone: '+91 ${phoneController.text}',
                              address: addressController.text,
                              discount:
                                  double.tryParse(discountController.text) ??
                                      0.0,
                              taxPercents: taxControllers
                                  .map((c) => double.tryParse(c.text) ?? 18.0)
                                  .toList(),
                              customPrices: priceControllers
                                  .map((c) => double.tryParse(c.text) ?? 0.0)
                                  .toList(),
                              customQuantities: qtyControllers
                                  .map((c) => int.tryParse(c.text) ?? 1)
                                  .toList(),
                              customHsnCodes:
                                  hsnControllers.map((c) => c.text).toList(),
                              customerGst: customerGstController.text.isEmpty
                                  ? null
                                  : customerGstController.text,
                              placeOfSupply: placeOfSupplyController.text,
                              validity: validityController.text,
                              paymentTerms: paymentTermsController.text,
                              declaration: declarationController.text,
                              invoiceNumber: invoiceIdController.text,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.secondary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 16),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          icon:
                              const Icon(Icons.description_outlined, size: 20),
                          label: const Text('Proforma',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                      if (invoiceType == 'All') ...[
                        const SizedBox(width: 8),
                        // Existing Download Invoice button
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _downloadPdf(
                              order,
                              title: 'INVOICE',
                              name: nameController.text,
                              designation: designationController.text,
                              email: emailController.text,
                              phone: '+91 ${phoneController.text}',
                              address: addressController.text,
                              discount:
                                  double.tryParse(discountController.text) ??
                                      0.0,
                              taxPercents: taxControllers
                                  .map((c) => double.tryParse(c.text) ?? 18.0)
                                  .toList(),
                              customPrices: priceControllers
                                  .map((c) => double.tryParse(c.text) ?? 0.0)
                                  .toList(),
                              customQuantities: qtyControllers
                                  .map((c) => int.tryParse(c.text) ?? 1)
                                  .toList(),
                              customHsnCodes:
                                  hsnControllers.map((c) => c.text).toList(),
                              customerGst: customerGstController.text.isEmpty
                                  ? null
                                  : customerGstController.text,
                              placeOfSupply: placeOfSupplyController.text,
                              validity: validityController.text,
                              paymentTerms: paymentTermsController.text,
                              declaration: declarationController.text,
                              invoiceNumber: invoiceIdController.text,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 16),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          icon: const Icon(Icons.download_rounded, size: 20),
                          label: const Text('Invoice',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _downloadPdf(Map<String, dynamic> order,
      {String title = 'INVOICE',
      String? name,
      String? designation,
      String? email,
      String? phone,
      String? address,
      double discount = 0.0,
      List<double>? taxPercents,
      List<double>? customPrices,
      List<int>? customQuantities,
      List<String>? customHsnCodes,
      String? customerGst,
      String? placeOfSupply,
      String? validity,
      String? paymentTerms,
      String? declaration,
      String? invoiceNumber}) async {
    try {
      final items = (order['items'] as List<dynamic>?) ?? [];
      double subtotal = 0;
      double totalTax = 0;

      final pdfItems = List.generate(items.length, (index) {
        final item = items[index];
        final price = (customPrices != null && customPrices.length > index)
            ? customPrices[index]
            : (double.tryParse(item['price']?.toString() ?? '0') ?? 0.0);
        final qty =
            (customQuantities != null && customQuantities.length > index)
                ? customQuantities[index]
                : ((item['quantity'] as num?)?.toInt() ?? 0);
        final itemTotal = price * qty;
        subtotal += itemTotal;

        final itemTaxRate = (taxPercents != null && taxPercents.length > index)
            ? taxPercents[index]
            : 18.0;
        final itemTax = itemTotal * (itemTaxRate / 100);
        totalTax += itemTax;

        final hsnCode =
            (customHsnCodes != null && customHsnCodes.length > index)
                ? customHsnCodes[index]
                : (item['hsn']?.toString() ?? '-');

        return {
          'name': item['name'] ?? 'Product',
          'description': 'Product ID: ${item['productId'] ?? 'N/A'}',
          'price': price.toStringAsFixed(2),
          'qty': qty,
          'total': itemTotal.toStringAsFixed(2),
          'taxPercent': itemTaxRate,
          'hsn': hsnCode,
        };
      });

      final total = (subtotal - discount) + totalTax;

      final invoiceData = {
        'currency': '₹',
        'invoiceNumber': invoiceNumber ??
            order['orderId'] ??
            'ORD-${DateTime.now().millisecondsSinceEpoch}',
        'date': DateFormat('MMM dd, yyyy').format(DateTime.parse(
                order['createdAt'] ?? DateTime.now().toIso8601String())
            .toLocal()),
        'customerName': name ?? order['customerName'] ?? 'Guest',
        'customerTitle': designation ?? '',
        'customerAddress': (address != null && address.isNotEmpty)
            ? address
            : 'No Address Provided',
        'customerState':
            (address != null && address.isNotEmpty) ? address : '06-Haryana',
        'customerEmail':
            email ?? order['customerEmail'] ?? 'customer@email.com',
        'customerPhone': phone ?? order['customerPhone'] ?? '+91 00000 00000',
        'supplierName': 'Fixxev technologies Pvt Ltd',
        'supplierEmail': 'Sales@fixxev.in',
        'supplierPhone': '9311081137',
        'items': pdfItems
            .map((it) => {
                  ...it,
                  'hsn': it['hsn'] ?? '-',
                })
            .toList(),
        'subtotal': subtotal.toStringAsFixed(2),
        'discount': discount.toStringAsFixed(2),
        'tax': totalTax.toStringAsFixed(2),
        'taxLabel': 'Total GST:',
        'totalAmount': total.toStringAsFixed(2),
        'customerGst': customerGst,
        'placeOfSupply':
            (address != null && address.isNotEmpty) ? address : 'Haryana (06)',
        'validity': validity,
        'paymentTerms': paymentTerms,
        'declaration': declaration,
      };

      final pdfBytes =
          await _pdfService.generatePurchaseInvoice(invoiceData, title: title);
      await Printing.layoutPdf(
        onLayout: (format) async => pdfBytes,
        name:
            '${title.replaceAll(' ', '_')}-${invoiceData['invoiceNumber']}.pdf',
      );
    } catch (e) {
      debugPrint('Error generating PDF: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to generate PDF: $e')),
        );
      }
    }
  }

  void _showOrderDetail(Map<String, dynamic> order) {
    OrderDialogs.showOrderDetail(
      context: context,
      order: order,
      onUpdateStatus: (ord, status) => _updateStatus(ord, status),
    );
  }

  // Removed _InfoChip, _StatusActionButton, and other redundant helpers now in OrderDialogs

  // Shared helpers are now in OrderDialogs

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);

    return Scaffold(
      drawer: !isDesktop
          ? const Drawer(child: Sidebar(activePage: 'Orders', isDrawer: true))
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop)
            const SizedBox(width: 250, child: Sidebar(activePage: 'Orders')),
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
                        });
                      },
                    ),
                    const SizedBox(height: 32),
                    if (isMobile)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Recent Orders',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textBlack,
                                ),
                          ),
                          const SizedBox(height: 16),
                          _buildDateRangePicker(),
                        ],
                      )
                    else
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Recent Orders',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textBlack,
                                ),
                          ),
                          Row(
                            children: [
                              _buildDateRangePicker(),
                              const SizedBox(width: 16),
                              ElevatedButton.icon(
                                onPressed: _showCreateOrderDialog,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  elevation: 0,
                                ),
                                icon: const Icon(Icons.add, size: 20),
                                label: const Text(
                                  'Create Order',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    const SizedBox(height: 24),
                    _OrderStatsRow(
                      orders: _baseFilteredOrders,
                      selectedStatus: _selectedStatus,
                      onStatusChanged: (status) {
                        setState(() {
                          _selectedStatus = status;
                        });
                      },
                    ),
                    const SizedBox(height: 32),
                    _buildSourceFilterTabs(),
                    const SizedBox(height: 20),
                    _buildOrdersTable(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSourceFilterTabs() {
    final filters = _role == 'warehouse_admin'
        ? [
            {
              'label': 'All',
              'icon': Icons.dashboard_outlined,
              'count': _orders.length
            },
            {
              'label': 'Warehouse',
              'icon': Icons.warehouse_outlined,
              'count': _orders.where((o) => o['source'] == 'Warehouse').length,
            },
          ]
        : [
            {
              'label': 'All',
              'icon': Icons.dashboard_outlined,
              'count': _orders.length
            },
            {
              'label': 'Online',
              'icon': Icons.language,
              'count': _orders.where((o) => o['source'] == 'Online').length,
            },
            {
              'label': 'Franchise',
              'icon': Icons.storefront,
              'count': _orders.where((o) => o['source'] == 'Franchise').length,
            },
            {
              'label': 'Offline',
              'icon': Icons.shopping_bag_outlined,
              'count': _orders.where((o) => o['source'] == 'Offline').length,
            },
            {
              'label': 'Warehouse',
              'icon': Icons.warehouse_outlined,
              'count': _orders.where((o) => o['source'] == 'Warehouse').length,
            },
          ];

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: filters.map((f) {
            final label = f['label'] as String;
            final icon = f['icon'] as IconData;
            final count = f['count'] as int;
            final isActive = _selectedFilter == label;

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      setState(() => _selectedFilter = label);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        color:
                            isActive ? AppColors.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: isActive
                            ? [
                                BoxShadow(
                                  color: AppColors.primary.withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : [],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            icon,
                            size: 16,
                            color: isActive ? Colors.white : AppColors.textGray,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            label,
                            style: TextStyle(
                              color:
                                  isActive ? Colors.white : AppColors.textBlack,
                              fontWeight:
                                  isActive ? FontWeight.w600 : FontWeight.w500,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 6),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? Colors.white.withOpacity(0.25)
                                  : Colors.grey[200],
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$count',
                              style: TextStyle(
                                color: isActive
                                    ? Colors.white
                                    : AppColors.textGray,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildDateRangePicker() {
    String dateRange = 'Select Date Range';
    if (_startDate != null && _endDate != null) {
      dateRange =
          '${DateFormat('MMM d, yyyy').format(_startDate!)} - ${DateFormat('MMM d, yyyy').format(_endDate!)}';
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () async {
          final DateTimeRange? picked = await showDateRangePicker(
            context: context,
            initialEntryMode: DatePickerEntryMode.input,
            initialDateRange: (_startDate != null && _endDate != null)
                ? DateTimeRange(start: _startDate!, end: _endDate!)
                : null,
            firstDate: DateTime(2020),
            lastDate: DateTime.now().add(const Duration(days: 365)),
            builder: (context, child) {
              return Theme(
                data: Theme.of(context).copyWith(
                  useMaterial3: true,
                  colorScheme: const ColorScheme.light(
                    primary: AppColors.primary,
                    onPrimary: Colors.white,
                    surface: Colors.white,
                    onSurface: AppColors.textBlack,
                    secondary: AppColors.secondary,
                  ),
                  dialogBackgroundColor: Colors.white,
                  appBarTheme: const AppBarTheme(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  textButtonTheme: TextButtonThemeData(
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      textStyle: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                    ),
                  ),
                  inputDecorationTheme: InputDecorationTheme(
                    filled: true,
                    fillColor: Colors.grey[50],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[200]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: Colors.red, width: 1.5),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.red, width: 2),
                    ),
                    errorStyle: const TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  datePickerTheme: DatePickerThemeData(
                    headerBackgroundColor: AppColors.primary,
                    headerForegroundColor: Colors.white,
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(32),
                    ),
                    headerHeadlineStyle: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    headerHelpStyle: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.9),
                      letterSpacing: 1.2,
                    ),
                    dayStyle: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                ),
                child: Center(
                  child: Container(
                    constraints: const BoxConstraints(
                      maxWidth: 800,
                      maxHeight: 550,
                    ),
                    child: child!,
                  ),
                ),
              );
            },
          );

          if (picked != null) {
            setState(() {
              _startDate = picked.start;
              _endDate = picked.end;
            });
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: _startDate != null
                ? AppColors.primary.withOpacity(0.05)
                : AppColors.cardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _startDate != null
                  ? AppColors.primary.withOpacity(0.3)
                  : Colors.grey[200]!,
            ),
            boxShadow: _startDate != null
                ? [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    )
                  ]
                : [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.calendar_month_outlined,
                size: 18,
                color:
                    _startDate != null ? AppColors.primary : AppColors.textGray,
              ),
              const SizedBox(width: 8),
              Text(
                dateRange,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight:
                      _startDate != null ? FontWeight.w600 : FontWeight.w400,
                  color: _startDate != null
                      ? AppColors.primary
                      : AppColors.textBlack,
                ),
              ),
              if (_startDate != null) ...[
                const SizedBox(width: 12),
                Container(
                  height: 20,
                  width: 1,
                  color: Colors.grey[300],
                ),
                const SizedBox(width: 12),
                InkWell(
                  onTap: () {
                    setState(() {
                      _startDate = null;
                      _endDate = null;
                    });
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.refresh, size: 12, color: Colors.red),
                        SizedBox(width: 4),
                        Text(
                          'Reset',
                          style: TextStyle(
                            color: Colors.red,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 8),
              Icon(
                Icons.keyboard_arrow_down,
                size: 16,
                color:
                    _startDate != null ? AppColors.primary : AppColors.textGray,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrdersTable() {
    final orders = _filteredOrders;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                () {
                  if (_selectedFilter == 'All' && _selectedStatus == 'All') {
                    return 'All Orders';
                  }
                  String title = '';
                  if (_selectedFilter != 'All') title += '$_selectedFilter ';
                  if (_selectedStatus != 'All') title += '$_selectedStatus ';
                  return '${title.trim()} Orders';
                }(),
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${orders.length}',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (orders.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Column(
                  children: [
                    Icon(Icons.inbox_outlined,
                        size: 48, color: Colors.grey[300]),
                    const SizedBox(height: 12),
                    Text(
                      'No ${_selectedFilter == 'All' ? '' : '$_selectedFilter '}orders found',
                      style: const TextStyle(
                          color: AppColors.textGray, fontSize: 14),
                    ),
                  ],
                ),
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: 1300,
                child: Column(
                  children: [
                    // Table Header
                    Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 8),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        children: [
                          Expanded(flex: 15, child: _HeaderCell('Order ID')),
                          Expanded(flex: 10, child: _HeaderCell('Source')),
                          Expanded(flex: 15, child: _HeaderCell('Customer')),
                          Expanded(flex: 12, child: _HeaderCell('Date')),
                          Expanded(flex: 10, child: _HeaderCell('Amount')),
                          Expanded(flex: 12, child: _HeaderCell('Status')),
                          Expanded(flex: 16, child: _HeaderCell('Actions')),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Table Rows
                    ...orders.map((order) => _buildOrderRow(order)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOrderRow(Map<String, dynamic> order) {
    final id = order['orderId'] ?? 'ID';
    final source = order['source'] ?? 'Offline';
    final customer = order['customerName'] ?? 'Guest';
    final dateStr = order['createdAt'];
    String date = 'Unknown';
    if (dateStr != null) {
      try {
        date =
            DateFormat('MMM d, yyyy').format(DateTime.parse(dateStr).toLocal());
      } catch (e) {}
    }
    final amount = '₹${order['totalAmount'] ?? 0}';
    final status = order['status'] ?? 'Pending';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _showOrderDetail(order),
        hoverColor: AppColors.primary.withOpacity(0.04),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: Colors.grey[100]!)),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 15,
                child: Text(
                  id,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              Expanded(
                flex: 10,
                child: _SourceIndicator(source: source),
              ),
              Expanded(
                flex: 15,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: AppColors.primary.withOpacity(0.1),
                      child: Text(
                        customer.isNotEmpty ? customer[0].toUpperCase() : '?',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        customer,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 12,
                child: Text(date,
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textGray)),
              ),
              Expanded(
                flex: 10,
                child: Text(
                  amount,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
              Expanded(
                flex: 12,
                child: _StatusChip(status: status),
              ),
              Expanded(
                flex: 16,
                child: Row(
                  children: [
                    // View Detail
                    _ActionIconButton(
                      icon: Icons.visibility_outlined,
                      tooltip: 'View Details',
                      color: AppColors.primary,
                      onTap: () => _showOrderDetail(order),
                    ),
                    const SizedBox(width: 8),
                    // Download Proforma
                    _ActionIconButton(
                      icon: Icons.description_outlined,
                      tooltip: 'Download Proforma Invoice',
                      color: AppColors.secondary,
                      onTap: () => _showDownloadDialog(order,
                          invoiceType: 'Proforma Invoice'),
                    ),
                    const SizedBox(width: 8),
                    // Download Purchase
                    _ActionIconButton(
                      icon: Icons.receipt_long_outlined,
                      tooltip: 'Download Purchase Invoice',
                      color: Colors.teal,
                      onTap: () => _showDownloadDialog(order,
                          invoiceType: 'Purchase Invoice'),
                    ),
                    const SizedBox(width: 8),
                    // Quick Status Update dropdown
                    _buildStatusDropdown(order),
                    const SizedBox(width: 8),
                    // Delete Order
                    _ActionIconButton(
                      icon: Icons.delete_outline,
                      tooltip: 'Delete Order',
                      color: Colors.red,
                      onTap: () => _deleteOrder(order),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusDropdown(Map<String, dynamic> order) {
    final currentStatus = order['status'] ?? 'Pending';
    final statuses = [
      'Pending',
      'Processing',
      'Shipped',
      'Completed',
      'Cancelled'
    ];

    return PopupMenuButton<String>(
      tooltip: 'Change Status',
      onSelected: (newStatus) => _updateStatus(order, newStatus),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      offset: const Offset(0, 36),
      itemBuilder: (ctx) {
        return statuses.map((s) {
          final isActive = currentStatus == s;
          return PopupMenuItem<String>(
            value: s,
            enabled: !isActive,
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: OrderDialogs.getStatusColor(s),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  s,
                  style: TextStyle(
                    fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                    color: isActive
                        ? OrderDialogs.getStatusColor(s)
                        : AppColors.textBlack,
                    fontSize: 13,
                  ),
                ),
                if (isActive) ...[
                  const Spacer(),
                  Icon(Icons.check,
                      size: 16, color: OrderDialogs.getStatusColor(s)),
                ],
              ],
            ),
          );
        }).toList();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: const Icon(Icons.edit_note, size: 16, color: AppColors.textGray),
      ),
    );
  }

  void _showCreateOrderDialog() async {
    List<Map<String, dynamic>> selectedItems = [];
    final customerNameController = TextEditingController();
    final customerPhoneController = TextEditingController();
    final gstController = TextEditingController();

    // Billing Address Controllers
    final billingStreetController = TextEditingController();
    final billingCityController = TextEditingController();
    final billingStateController = TextEditingController();
    final billingZipController = TextEditingController();

    // Shipping Address Controllers
    final shippingStreetController = TextEditingController();
    final shippingCityController = TextEditingController();
    final shippingStateController = TextEditingController();
    final shippingZipController = TextEditingController();

    // Auto-fill GST and Billing based on profile
    try {
      final profile = await _apiService.getProfile();
      if (profile != null) {
        if (_role == 'warehouse_admin' && profile['warehouseId'] != null) {
          final wh = profile['warehouseId'];
          gstController.text = wh['gstNumber'] ?? '';
          if (wh['location'] != null) {
            billingStreetController.text = wh['location']['address'] ?? '';
            billingCityController.text = wh['location']['city'] ?? '';
            billingStateController.text = wh['location']['state'] ?? '';
            billingZipController.text = wh['location']['zipCode'] ?? '';
          }
        } else if (_role == 'franchise_admin' && profile['storeId'] != null) {
          final store = profile['storeId'];
          gstController.text = store['gstNumber'] ?? '';
          billingStreetController.text = store['address'] ?? '';
          billingCityController.text = store['city'] ?? '';
          billingZipController.text = store['pincode'] ?? '';
        }
      }
    } catch (e) {
      debugPrint('Error auto-filling order details: $e');
    }

    bool sameAsBilling = true;
    final searchController = TextEditingController();
    List<dynamic> searchResults = [];
    bool isSearching = false;
    String selectedSource =
        _role == 'warehouse_admin' ? 'Warehouse' : 'Offline';
    String? selectedCategoryId;
    bool isFetchingInitial = true;
    final categoryScrollController = ScrollController();
    final leftScrollController = ScrollController();

    // Manual Product Controllers
    final manualNameController = TextEditingController();
    final manualPriceController = TextEditingController();
    final manualQtyController = TextEditingController(text: '1');

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            if (isFetchingInitial) {
              isFetchingInitial = false;
              // Initial fetch
              _apiService.getProducts(onlyActive: true).then((results) {
                if (mounted) {
                  setStateDialog(() {
                    searchResults = results;
                  });
                }
              });
            }
            double calculatedTotalAmount = 0;
            for (var item in selectedItems) {
              calculatedTotalAmount +=
                  (item['price'] as num) * (item['quantity'] as int);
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
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primary,
                            AppColors.primary.withOpacity(0.9)
                          ],
                        ),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(24),
                          topRight: Radius.circular(24),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.add_shopping_cart,
                              color: Colors.white),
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
                            onPressed: () => Navigator.pop(ctx),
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
                              child: SingleChildScrollView(
                                controller: leftScrollController,
                                padding: const EdgeInsets.only(right: 16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Order Information',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16),
                                    ),
                                    const SizedBox(height: 16),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text('Source',
                                                  style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      fontSize: 13,
                                                      color:
                                                          AppColors.textGray)),
                                              const SizedBox(height: 8),
                                              DropdownButtonFormField<String>(
                                                value: selectedSource,
                                                items:
                                                    (_role == 'warehouse_admin'
                                                            ? ['Warehouse']
                                                            : [
                                                                'Offline',
                                                                'Franchise',
                                                                'Warehouse'
                                                              ])
                                                        .map((s) =>
                                                            DropdownMenuItem(
                                                                value: s,
                                                                child: Text(s)))
                                                        .toList(),
                                                onChanged: (val) =>
                                                    setStateDialog(() =>
                                                        selectedSource = val!),
                                                decoration: InputDecoration(
                                                  prefixIcon: const Icon(
                                                      Icons.source,
                                                      size: 20),
                                                  border: OutlineInputBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              12)),
                                                  contentPadding:
                                                      const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 16,
                                                          vertical: 12),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: _buildDialogField(
                                            controller: customerNameController,
                                            label: 'Customer Name',
                                            icon: Icons.person_outline,
                                            onChanged: (val) =>
                                                setStateDialog(() {}),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: _buildDialogField(
                                            controller: customerPhoneController,
                                            label: 'Phone Number',
                                            icon: Icons.phone_android,
                                            prefixText: '+91 ',
                                            isNumber: true,
                                            maxLength: 10,
                                            onChanged: (val) =>
                                                setStateDialog(() {}),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 24),
                                    const Text(
                                      'Billing & GST Details',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16),
                                    ),
                                    const SizedBox(height: 16),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildDialogField(
                                            controller: gstController,
                                            label: 'GST Number (Optional)',
                                            icon: Icons.assignment_outlined,
                                            onChanged: (val) =>
                                                setStateDialog(() {}),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildDialogField(
                                            controller: billingStreetController,
                                            label: 'Billing Street Address',
                                            icon: Icons.location_on_outlined,
                                            onChanged: (val) {
                                              if (sameAsBilling) {
                                                shippingStreetController.text =
                                                    val;
                                              }
                                              setStateDialog(() {});
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildDialogField(
                                            controller: billingCityController,
                                            label: 'City',
                                            icon: Icons.location_city_outlined,
                                            onChanged: (val) {
                                              if (sameAsBilling) {
                                                shippingCityController.text =
                                                    val;
                                              }
                                              setStateDialog(() {});
                                            },
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: _buildDialogField(
                                            controller: billingStateController,
                                            label: 'State',
                                            icon: Icons.map_outlined,
                                            onChanged: (val) {
                                              if (sameAsBilling) {
                                                shippingStateController.text =
                                                    val;
                                              }
                                              setStateDialog(() {});
                                            },
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: _buildDialogField(
                                            controller: billingZipController,
                                            label: 'Zip Code',
                                            icon: Icons.pin_drop_outlined,
                                            isNumber: true,
                                            maxLength: 6,
                                            onChanged: (val) {
                                              if (sameAsBilling) {
                                                shippingZipController.text =
                                                    val;
                                              }
                                              setStateDialog(() {});
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 24),
                                    Row(
                                      children: [
                                        const Text(
                                          'Shipping Address',
                                          style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16),
                                        ),
                                        const Spacer(),
                                        Row(
                                          children: [
                                            Checkbox(
                                              value: sameAsBilling,
                                              onChanged: (val) {
                                                setStateDialog(() {
                                                  sameAsBilling = val!;
                                                  if (sameAsBilling) {
                                                    shippingStreetController
                                                            .text =
                                                        billingStreetController
                                                            .text;
                                                    shippingCityController
                                                            .text =
                                                        billingCityController
                                                            .text;
                                                    shippingStateController
                                                            .text =
                                                        billingStateController
                                                            .text;
                                                    shippingZipController.text =
                                                        billingZipController
                                                            .text;
                                                  }
                                                });
                                              },
                                              activeColor: AppColors.primary,
                                            ),
                                            const Text('Same as Billing',
                                                style: TextStyle(fontSize: 13)),
                                          ],
                                        ),
                                      ],
                                    ),
                                    if (!sameAsBilling) ...[
                                      const SizedBox(height: 16),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _buildDialogField(
                                              controller:
                                                  shippingStreetController,
                                              label: 'Shipping Street Address',
                                              icon:
                                                  Icons.local_shipping_outlined,
                                              onChanged: (val) =>
                                                  setStateDialog(() {}),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _buildDialogField(
                                              controller:
                                                  shippingCityController,
                                              label: 'City',
                                              icon:
                                                  Icons.location_city_outlined,
                                              onChanged: (val) =>
                                                  setStateDialog(() {}),
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: _buildDialogField(
                                              controller:
                                                  shippingStateController,
                                              label: 'State',
                                              icon: Icons.map_outlined,
                                              onChanged: (val) =>
                                                  setStateDialog(() {}),
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: _buildDialogField(
                                              controller: shippingZipController,
                                              label: 'Zip Code',
                                              icon: Icons.pin_drop_outlined,
                                              isNumber: true,
                                              maxLength: 6,
                                              onChanged: (val) =>
                                                  setStateDialog(() {}),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                    const SizedBox(height: 24),
                                    const Divider(),
                                    const SizedBox(height: 16),
                                    const Text(
                                      'Add Manual Product',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: AppColors.primary),
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Expanded(
                                          flex: 3,
                                          child: TextField(
                                            controller: manualNameController,
                                            onChanged: (v) =>
                                                setStateDialog(() {}),
                                            decoration: InputDecoration(
                                              hintText: 'Product Name',
                                              prefixIcon: const Icon(
                                                  Icons.shopping_bag_outlined,
                                                  size: 18),
                                              isDense: true,
                                              border: OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          12)),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          flex: 2,
                                          child: TextField(
                                            controller: manualPriceController,
                                            onChanged: (v) =>
                                                setStateDialog(() {}),
                                            keyboardType: const TextInputType
                                                .numberWithOptions(
                                                decimal: true),
                                            decoration: InputDecoration(
                                              hintText: 'Price',
                                              prefixIcon: const Icon(
                                                  Icons.currency_rupee,
                                                  size: 18),
                                              isDense: true,
                                              border: OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          12)),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          flex: 1,
                                          child: TextField(
                                            controller: manualQtyController,
                                            onChanged: (v) =>
                                                setStateDialog(() {}),
                                            keyboardType: TextInputType.number,
                                            decoration: InputDecoration(
                                              hintText: 'Qty',
                                              isDense: true,
                                              border: OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          12)),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        ElevatedButton(
                                          onPressed: manualNameController.text
                                                      .trim()
                                                      .isEmpty ||
                                                  manualPriceController.text
                                                      .trim()
                                                      .isEmpty
                                              ? null
                                              : () {
                                                  setStateDialog(() {
                                                    selectedItems.add({
                                                      'productId':
                                                          null, // Manual
                                                      'name':
                                                          manualNameController
                                                              .text
                                                              .trim(),
                                                      'price': double.tryParse(
                                                              manualPriceController
                                                                  .text) ??
                                                          0,
                                                      'quantity': int.tryParse(
                                                              manualQtyController
                                                                  .text) ??
                                                          1,
                                                      'image': null,
                                                    });
                                                    manualNameController
                                                        .clear();
                                                    manualPriceController
                                                        .clear();
                                                    manualQtyController.text =
                                                        '1';
                                                  });
                                                },
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.primary,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 16, vertical: 12),
                                            shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10)),
                                          ),
                                          child: const Icon(Icons.add,
                                              color: Colors.white),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 32),
                                    const Text(
                                      'Add Products',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16),
                                    ),
                                    const SizedBox(height: 16),
                                    TextField(
                                      controller: searchController,
                                      onChanged: (val) async {
                                        setStateDialog(
                                            () => isSearching = true);
                                        try {
                                          final results =
                                              await _apiService.getProducts(
                                                  search: val,
                                                  categoryId:
                                                      selectedCategoryId,
                                                  onlyActive: true);
                                          setStateDialog(() {
                                            searchResults = results;
                                            isSearching = false;
                                          });
                                        } catch (e) {
                                          setStateDialog(
                                              () => isSearching = false);
                                        }
                                      },
                                      decoration: InputDecoration(
                                        hintText:
                                            'Search product by name or SKU...',
                                        prefixIcon: const Icon(Icons.search),
                                        suffixIcon: isSearching
                                            ? const Padding(
                                                padding: EdgeInsets.all(12.0),
                                                child: SizedBox(
                                                    width: 16,
                                                    height: 16,
                                                    child:
                                                        CircularProgressIndicator(
                                                            strokeWidth: 2)),
                                              )
                                            : null,
                                        border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(12)),
                                        filled: true,
                                        fillColor: Colors.grey[50],
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    // Category Selector below search with Arrows
                                    Row(
                                      children: [
                                        IconButton(
                                          onPressed: () {
                                            categoryScrollController.animateTo(
                                              categoryScrollController.offset -
                                                  200,
                                              duration: const Duration(
                                                  milliseconds: 300),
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
                                              controller:
                                                  categoryScrollController,
                                              scrollDirection: Axis.horizontal,
                                              children: [
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                          right: 8),
                                                  child: ChoiceChip(
                                                    label: const Text('All'),
                                                    selected:
                                                        selectedCategoryId ==
                                                            null,
                                                    onSelected:
                                                        (selected) async {
                                                      if (selected) {
                                                        setStateDialog(() {
                                                          selectedCategoryId =
                                                              null;
                                                          isSearching = true;
                                                        });
                                                        try {
                                                          final results =
                                                              await _apiService
                                                                  .getProducts(
                                                                      search: searchController
                                                                          .text,
                                                                      onlyActive:
                                                                          true);
                                                          setStateDialog(() {
                                                            searchResults =
                                                                results;
                                                            isSearching = false;
                                                          });
                                                        } catch (e) {
                                                          setStateDialog(() =>
                                                              isSearching =
                                                                  false);
                                                        }
                                                      }
                                                    },
                                                  ),
                                                ),
                                                ..._categories
                                                    .where((cat) =>
                                                        cat['isActive'] == true)
                                                    .map((cat) {
                                                  final isSelected =
                                                      selectedCategoryId ==
                                                          cat['_id'];
                                                  return Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                            right: 8),
                                                    child: ChoiceChip(
                                                      label: Text(
                                                          cat['name'] ?? ''),
                                                      selected: isSelected,
                                                      onSelected:
                                                          (selected) async {
                                                        if (selected) {
                                                          setStateDialog(() {
                                                            selectedCategoryId =
                                                                cat['_id'];
                                                            isSearching = true;
                                                          });
                                                          try {
                                                            final results = await _apiService
                                                                .getProducts(
                                                                    categoryId:
                                                                        selectedCategoryId,
                                                                    search:
                                                                        searchController
                                                                            .text,
                                                                    onlyActive:
                                                                        true);
                                                            setStateDialog(() {
                                                              searchResults =
                                                                  results;
                                                              isSearching =
                                                                  false;
                                                            });
                                                          } catch (e) {
                                                            setStateDialog(() =>
                                                                isSearching =
                                                                    false);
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
                                              categoryScrollController.offset +
                                                  200,
                                              duration: const Duration(
                                                  milliseconds: 300),
                                              curve: Curves.easeInOut,
                                            );
                                          },
                                          icon: const Icon(Icons.chevron_right,
                                              color: AppColors.primary),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    if (searchResults.isEmpty)
                                      Center(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 20),
                                          child: Text(
                                            searchController.text.isEmpty
                                                ? 'Search for products to add'
                                                : 'No products found',
                                            style: const TextStyle(
                                                color: Colors.grey),
                                          ),
                                        ),
                                      )
                                    else
                                      GridView.builder(
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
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
                                            setStateDialog(() {
                                              final existingIndex =
                                                  selectedItems.indexWhere(
                                                      (i) =>
                                                          i['productId'] ==
                                                          p['_id']);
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
                                  ],
                                ),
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
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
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
                                                final item =
                                                    selectedItems[index];
                                                return _CartItemRow(
                                                  item: item,
                                                  onUpdate: () =>
                                                      setStateDialog(() {}),
                                                  onRemove: () =>
                                                      setStateDialog(() {
                                                    selectedItems
                                                        .removeAt(index);
                                                  }),
                                                );
                                              },
                                            ),
                                    ),
                                    const Divider(height: 32),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text('Total Amount',
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16)),
                                        Text(
                                            '₹${calculatedTotalAmount.toStringAsFixed(2)}',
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
                                                customerNameController.text
                                                    .trim()
                                                    .isEmpty ||
                                                customerPhoneController.text
                                                        .trim()
                                                        .length <
                                                    10
                                            ? null
                                            : () async {
                                                try {
                                                  await _apiService
                                                      .createOrder({
                                                    'customerName':
                                                        customerNameController
                                                            .text
                                                            .trim(),
                                                    'customerPhone':
                                                        '+91 ${customerPhoneController.text.trim()}',
                                                    'gstNumber': gstController
                                                        .text
                                                        .trim(),
                                                    'billingAddress': {
                                                      'street':
                                                          billingStreetController
                                                              .text
                                                              .trim(),
                                                      'city':
                                                          billingCityController
                                                              .text
                                                              .trim(),
                                                      'state':
                                                          billingStateController
                                                              .text
                                                              .trim(),
                                                      'zipCode':
                                                          billingZipController
                                                              .text
                                                              .trim(),
                                                    },
                                                    'shippingAddress': {
                                                      'street':
                                                          shippingStreetController
                                                              .text
                                                              .trim(),
                                                      'city':
                                                          shippingCityController
                                                              .text
                                                              .trim(),
                                                      'state':
                                                          shippingStateController
                                                              .text
                                                              .trim(),
                                                      'zipCode':
                                                          shippingZipController
                                                              .text
                                                              .trim(),
                                                    },
                                                    'items': selectedItems,
                                                    'totalAmount':
                                                        calculatedTotalAmount,
                                                    'source': selectedSource,
                                                    'type': _role ==
                                                            'warehouse_admin'
                                                        ? 'Purchase'
                                                        : 'Customer',
                                                    'status': _role ==
                                                            'warehouse_admin'
                                                        ? 'Completed'
                                                        : 'Processing',
                                                    'paymentStatus': 'Paid',
                                                    if (_role ==
                                                            'warehouse_admin' &&
                                                        _myWarehouseId != null)
                                                      'warehouseId':
                                                          _myWarehouseId,
                                                  });
                                                  Navigator.pop(ctx);
                                                  _fetchOrders();
                                                  ScaffoldMessenger.of(context)
                                                      .hideCurrentSnackBar();
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    SnackBar(
                                                      duration: const Duration(
                                                          seconds: 5),
                                                      behavior: SnackBarBehavior
                                                          .floating,
                                                      dismissDirection:
                                                          DismissDirection
                                                              .horizontal,
                                                      backgroundColor:
                                                          AppColors.secondary,
                                                      content: Column(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            '$selectedSource order created successfully!',
                                                            style: const TextStyle(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold),
                                                          ),
                                                          const SizedBox(
                                                              height: 8),
                                                          TweenAnimationBuilder<
                                                              double>(
                                                            duration:
                                                                const Duration(
                                                                    seconds: 5),
                                                            tween:
                                                                Tween<double>(
                                                                    begin: 1.0,
                                                                    end: 0.0),
                                                            builder: (context,
                                                                value, child) {
                                                              return ClipRRect(
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            1),
                                                                child:
                                                                    LinearProgressIndicator(
                                                                  value: value,
                                                                  backgroundColor: Colors
                                                                      .white
                                                                      .withOpacity(
                                                                          0.2),
                                                                  valueColor: const AlwaysStoppedAnimation<
                                                                          Color>(
                                                                      Colors
                                                                          .white),
                                                                  minHeight: 2,
                                                                ),
                                                              );
                                                            },
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  );
                                                } catch (e) {
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    SnackBar(
                                                        content:
                                                            Text('Error: $e'),
                                                        duration:
                                                            const Duration(
                                                                seconds: 5),
                                                        backgroundColor:
                                                            Colors.red),
                                                  );
                                                }
                                              },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.primary,
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12)),
                                        ),
                                        child: const Text(
                                            'Confirm & Place Order',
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
          },
        );
      },
    );
  }

  Widget _buildDialogField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isNumber = false,
    bool isCompact = false,
    bool showIcon = true,
    int? maxLength,
    int maxLines = 1,
    String? prefixText,
    Function(String)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isCompact) ...[
          Text(label,
              style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                  color: AppColors.textGray)),
          const SizedBox(height: 8),
        ],
        TextField(
          controller: controller,
          onChanged: onChanged,
          maxLength: maxLength,
          maxLines: maxLines,
          inputFormatters: [
            if (isNumber) FilteringTextInputFormatter.digitsOnly,
            if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
          ],
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            counterText: "", // Hide the counter
            labelText: isCompact ? label : null,
            labelStyle:
                const TextStyle(fontSize: 12, color: AppColors.textGray),
            prefixIcon: showIcon
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(width: 12),
                      Icon(icon, size: 18),
                      if (prefixText != null) ...[
                        const SizedBox(width: 8),
                        Text(prefixText,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textBlack)),
                      ],
                      const SizedBox(width: 12),
                      Container(width: 1, height: 20, color: Colors.grey[200]),
                      const SizedBox(width: 12),
                    ],
                  )
                : (prefixText != null
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(width: 12),
                          Text(prefixText,
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textBlack)),
                          const SizedBox(width: 4),
                        ],
                      )
                    : null),
            hintText: isCompact ? null : 'Enter $label',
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
            contentPadding: EdgeInsets.symmetric(
              horizontal: 16,
              vertical: isCompact ? 10 : 12,
            ),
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
                    style: TextStyle(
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

class _CartItemRow extends StatefulWidget {
  final Map<String, dynamic> item;
  final VoidCallback onUpdate;
  final VoidCallback onRemove;

  const _CartItemRow({
    required this.item,
    required this.onUpdate,
    required this.onRemove,
  });

  @override
  State<_CartItemRow> createState() => _CartItemRowState();
}

class _CartItemRowState extends State<_CartItemRow> {
  late TextEditingController _nameController;
  late TextEditingController _priceController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.item['name']);
    _priceController =
        TextEditingController(text: widget.item['price'].toString());
  }

  @override
  void didUpdateWidget(_CartItemRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.item['name'] != _nameController.text &&
        !_nameController.selection.isValid) {
      _nameController.text = widget.item['name'];
    }
    if (widget.item['price'].toString() != _priceController.text &&
        !_priceController.selection.isValid) {
      _priceController.text = widget.item['price'].toString();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              widget.item['image'] ?? 'https://via.placeholder.com/50',
              width: 50,
              height: 50,
              fit: BoxFit.cover,
              errorBuilder: (c, e, s) => const Icon(Icons.inventory_2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _nameController,
                  onChanged: (val) {
                    widget.item['name'] = val;
                    widget.onUpdate();
                  },
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13),
                  decoration: const InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    hintText: 'Product Name',
                  ),
                ),
                Row(
                  children: [
                    const Text('₹',
                        style: TextStyle(color: Colors.grey, fontSize: 12)),
                    SizedBox(
                      width: 60,
                      child: TextField(
                        controller: _priceController,
                        onChanged: (val) {
                          widget.item['price'] = double.tryParse(val) ?? 0;
                          widget.onUpdate();
                        },
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        style:
                            const TextStyle(color: Colors.grey, fontSize: 12),
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                          hintText: '0.00',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Row(
            children: [
              IconButton(
                onPressed: () {
                  if (widget.item['quantity'] > 1) {
                    widget.item['quantity'] -= 1;
                    widget.onUpdate();
                  } else {
                    widget.onRemove();
                  }
                },
                icon: const Icon(Icons.remove_circle_outline, size: 20),
              ),
              Text('${widget.item['quantity']}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              IconButton(
                onPressed: () {
                  widget.item['quantity'] += 1;
                  widget.onUpdate();
                },
                icon: const Icon(Icons.add_circle_outline, size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Small Reusable Widgets ─────────────────────────────────────

class _HeaderCell extends StatelessWidget {
  final String text;
  const _HeaderCell(this.text);
  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        color: AppColors.textGray,
        fontSize: 12,
      ),
    );
  }
}

class _ActionIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;
  const _ActionIconButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
      ),
    );
  }
}

// Redundant widgets removed

class _SourceIndicator extends StatelessWidget {
  final String source;
  const _SourceIndicator({required this.source});

  @override
  Widget build(BuildContext context) {
    IconData icon = OrderDialogs.getSourceIcon(source);
    Color color = OrderDialogs.getSourceColor(source);

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, size: 12, color: color),
        ),
        const SizedBox(width: 6),
        Text(
          source,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _OrderStatsRow extends StatelessWidget {
  final List<dynamic> orders;
  final String selectedStatus;
  final Function(String) onStatusChanged;

  const _OrderStatsRow({
    required this.orders,
    required this.selectedStatus,
    required this.onStatusChanged,
  });

  @override
  Widget build(BuildContext context) {
    final total = orders.length;
    final processing = orders
        .where((o) => o['status'] == 'Processing' || o['status'] == 'Pending')
        .length;
    final shipped = orders.where((o) => o['status'] == 'Shipped').length;
    final completed = orders.where((o) => o['status'] == 'Completed').length;
    final cancelled = orders.where((o) => o['status'] == 'Cancelled').length;

    return LayoutBuilder(
      builder: (context, constraints) {
        int crossAxisCount = 5;
        if (constraints.maxWidth < 600) {
          crossAxisCount = 1;
        } else if (constraints.maxWidth < 900) {
          crossAxisCount = 2;
        } else if (constraints.maxWidth < 1300) {
          crossAxisCount = 3;
        }

        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: (crossAxisCount == 1) ? 3.5 : 2.5,
          children: [
            _StatBox(
              label: 'Total Orders',
              value: total.toString(),
              icon: Icons.shopping_basket,
              color: AppColors.primary,
              isActive: selectedStatus == 'All',
              onTap: () => onStatusChanged('All'),
            ),
            _StatBox(
              label: 'Processing',
              value: processing.toString(),
              icon: Icons.sync,
              color: Colors.orange,
              isActive: selectedStatus == 'Processing',
              onTap: () => onStatusChanged('Processing'),
            ),
            _StatBox(
              label: 'Shipped',
              value: shipped.toString(),
              icon: Icons.local_shipping,
              color: Colors.blue,
              isActive: selectedStatus == 'Shipped',
              onTap: () => onStatusChanged('Shipped'),
            ),
            _StatBox(
              label: 'Completed',
              value: completed.toString(),
              icon: Icons.check_circle,
              color: AppColors.secondary,
              isActive: selectedStatus == 'Completed',
              onTap: () => onStatusChanged('Completed'),
            ),
            _StatBox(
              label: 'Cancelled',
              value: cancelled.toString(),
              icon: Icons.cancel,
              color: Colors.red,
              isActive: selectedStatus == 'Cancelled',
              onTap: () => onStatusChanged('Cancelled'),
            ),
          ],
        );
      },
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final bool isActive;
  final VoidCallback onTap;

  const _StatBox({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive ? color : Colors.transparent,
            width: 2,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: color.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ]
              : [],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.textGray,
                      fontSize: 11,
                    ),
                  ),
                  Text(
                    value,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});
  @override
  Widget build(BuildContext context) {
    Color color = OrderDialogs.getStatusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
