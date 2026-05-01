import 'dart:async';
import 'dart:math' as math;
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

import '../widgets/create_order_dialog.dart';
import '../services/profile_manager.dart';
import '../services/notification_manager.dart';
import 'package:http/http.dart' as http;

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
  final ProfileManager _profileManager = ProfileManager();

  // Pagination state
  int _currentPage = 1;
  int _totalOrders = 0;
  int _processingCount = 0;
  int _pendingCount = 0;
  int _shippedCount = 0;
  int _completedCount = 0;
  int _cancelledCount = 0;
  bool _hasMore = false;
  final int _limit = 20;
  bool _isLoadingMore = false;
  final ScrollController _scrollController = ScrollController();
  List<dynamic> _invoiceTemplates = [];
  List<dynamic> _warehouses = [];

  StreamSubscription? _notifSubscription;

  void _scrollListener() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  void _setupNotificationListener() {
    _notifSubscription =
        NotificationManager().notificationsStream.listen((notifications) {
      if (notifications.isNotEmpty) {
        final lastNotif = notifications.first;
        // Refresh on new orders, assignments, or specific refresh triggers
        if (lastNotif['type'] == 'order' ||
            lastNotif['type'] == 'refresh_trigger') {
          _fetchOrders();
        }
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _loadSessionInfo();
    _scrollController.addListener(_scrollListener);
    _setupNotificationListener();
    _fetchOrders();
    _fetchCategories();
    _fetchTemplates();
    _fetchWarehouses();
  }

  @override
  void dispose() {
    _notifSubscription?.cancel();
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadSessionInfo() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _role = prefs.getString('role') ?? 'super_admin';
        _selectedFilter = 'All';
      });
    }

    try {
      if (_profileManager.profile == null) {
        final profile = await _apiService.getProfile();
        if (profile != null) {
          _profileManager.setProfile(profile);
        }
      }
    } catch (e) {
      debugPrint('Error fetching admin profile: $e');
    }
  }

  Future<void> _fetchOrders({bool loadMore = false}) async {
    if (loadMore) {
      if (_isLoadingMore) return;
      setState(() => _isLoadingMore = true);
    } else {
      if (mounted) {
        setState(() {
          _isLoading = true;
          _currentPage = 1;
          _orders = [];
        });
      }
    }

    try {
      final response = await _apiService.getOrders(
        page: _currentPage,
        limit: _limit,
      );

      final List<dynamic> newOrders = response['orders'] ?? [];
      final int total = response['total'] ?? 0;

      if (mounted) {
        setState(() {
          if (loadMore) {
            _orders.addAll(newOrders);
          } else {
            _orders = newOrders;
          }
          _totalOrders = total;
          _pendingCount = response['pendingCount'] ?? 
              _orders.where((o) => o['status'] == 'Pending').length;
          _processingCount = (response['processingCount'] ?? 0) > 0 
              ? (response['processingCount'] - (_pendingCount > response['processingCount'] ? 0 : _pendingCount))
              : _orders.where((o) => o['status'] == 'Processing' || o['status'] == 'Payment Received').length;
          _shippedCount = response['shippedCount'] ?? 0;
          _completedCount = response['completedCount'] ?? 0;
          _cancelledCount = response['cancelledCount'] ?? 0;
          _hasMore = _orders.length < total;
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching orders: $e');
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
      _fetchOrders(loadMore: true);
    }
  }

  Future<void> _fetchTemplates() async {
    try {
      final templates = await _apiService.getInvoiceTemplates();
      if (mounted) {
        setState(() {
          _invoiceTemplates = templates;
        });
      }
    } catch (e) {
      debugPrint('Error fetching invoice templates: $e');
    }
  }

  Future<void> _fetchWarehouses() async {
    try {
      final warehouses = await _apiService.getWarehouses();
      if (mounted) {
        setState(() {
          _warehouses = warehouses;
        });
      }
    } catch (e) {
      debugPrint('Error fetching warehouses: $e');
    }
  }

  Future<void> _assignWarehouse(Map<String, dynamic> order) async {
    if (_warehouses.isEmpty) {
      await _fetchWarehouses();
    }

    final assignedWarehouseId = order['warehouseId'] is Map
        ? order['warehouseId']['_id']?.toString()
        : order['warehouseId']?.toString();

    String? selectedWarehouseId = assignedWarehouseId;
    final searchCtrl = TextEditingController();
    List<dynamic> filtered = List.from(_warehouses);

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.all(32),
            child: Container(
              width: 500,
              constraints: const BoxConstraints(maxHeight: 580),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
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
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.teal.shade600, Colors.teal.shade400],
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
                          child: const Icon(Icons.warehouse_outlined,
                              color: Colors.white, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Assign Warehouse',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 2),
                              Text(
                                'Order #${order['orderId'] ?? ''}',
                                style: TextStyle(
                                    color: Colors.white.withOpacity(0.8),
                                    fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  // Search
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: TextField(
                      controller: searchCtrl,
                      onChanged: (v) {
                        setDialogState(() {
                          filtered = _warehouses.where((w) {
                            final name = (w['name'] ?? '').toString().toLowerCase();
                            final city = (w['location']?['city'] ?? '').toString().toLowerCase();
                            return name.contains(v.toLowerCase()) ||
                                city.contains(v.toLowerCase());
                          }).toList();
                        });
                      },
                      decoration: InputDecoration(
                        hintText: 'Search warehouse by name or city...',
                        prefixIcon: const Icon(Icons.search, size: 20),
                        isDense: true,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                      ),
                    ),
                  ),
                  // Option: Remove assignment
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: InkWell(
                      onTap: () => setDialogState(() => selectedWarehouseId = null),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: selectedWarehouseId == null
                              ? Colors.red.withOpacity(0.07)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selectedWarehouseId == null
                                ? Colors.red.withOpacity(0.3)
                                : Colors.grey[200]!,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.remove_circle_outline,
                                size: 18, color: Colors.red[400]),
                            const SizedBox(width: 10),
                            const Text('No Warehouse (Remove Assignment)',
                                style: TextStyle(
                                    fontSize: 13, color: Colors.red)),
                            const Spacer(),
                            if (selectedWarehouseId == null)
                              const Icon(Icons.check_circle,
                                  size: 18, color: Colors.red),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Divider(height: 8),
                  // Warehouse list
                  Flexible(
                    child: filtered.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text('No warehouses found',
                                  style: TextStyle(color: Colors.grey)),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (ctx, i) {
                              final w = filtered[i];
                              final wId = w['_id']?.toString();
                              final isSelected = selectedWarehouseId == wId;
                              final city = w['location']?['city'] ?? '';
                              final state = w['location']?['state'] ?? '';
                              final location = [city, state]
                                  .where((s) => s.isNotEmpty)
                                  .join(', ');
                              return InkWell(
                                onTap: () => setDialogState(
                                    () => selectedWarehouseId = wId),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 12),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? Colors.teal.withOpacity(0.12)
                                              : Colors.grey[100],
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Icon(Icons.warehouse_outlined,
                                            size: 18,
                                            color: isSelected
                                                ? Colors.teal.shade600
                                                : Colors.grey),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(w['name'] ?? 'Warehouse',
                                                style: TextStyle(
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 13,
                                                    color: isSelected
                                                        ? Colors.teal.shade700
                                                        : AppColors.textBlack)),
                                            if (location.isNotEmpty)
                                              Text(location,
                                                  style: const TextStyle(
                                                      fontSize: 11,
                                                      color:
                                                          AppColors.textGray)),
                                          ],
                                        ),
                                      ),
                                      if (isSelected)
                                        Icon(Icons.check_circle,
                                            size: 20,
                                            color: Colors.teal.shade600),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  // Confirm button
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          try {
                            await _apiService.assignWarehouseToOrder(
                              order['_id']?.toString() ?? order['id']?.toString() ?? '',
                              selectedWarehouseId,
                            );
                            _fetchOrders();
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(selectedWarehouseId == null
                                      ? 'Warehouse assignment removed'
                                      : 'Warehouse assigned successfully'),
                                  backgroundColor: Colors.teal,
                                ),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Error: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        },
                        icon: const Icon(Icons.check, size: 18),
                        label: const Text('Confirm Assignment',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal.shade600,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _fetchCategories() async {
    try {
      final response = await _apiService.getCategories(
          limit: 100); // Fetch more categories for filter
      if (mounted) {
        setState(() {
          _categories = response['categories'] ?? [];
        });
      }
    } catch (e) {
      debugPrint('Error fetching categories: $e');
    }
  }

  String _getFormattedInvoiceNumber(Map<String, dynamic> order, {int? sequenceNumber}) {
    try {
      final now = order['createdAt'] != null
          ? DateTime.parse(order['createdAt'].toString()).toLocal()
          : DateTime.now();

      int year = now.year % 100;
      int nextYear = (year + 1) % 100;
      int prevYear = (year - 1) % 100;

      String fy = now.month >= 4
          ? "${year.toString().padLeft(2, '0')}${nextYear.toString().padLeft(2, '0')}"
          : "${prevYear.toString().padLeft(2, '0')}${year.toString().padLeft(2, '0')}";

      String sequence = '001';
      if (sequenceNumber != null) {
        sequence = sequenceNumber.toString().padLeft(3, '0');
      } else {
        final id = order['orderId']?.toString() ?? '';
        if (id.isNotEmpty) {
          final numbers = id.replaceAll(RegExp(r'[^0-9]'), '');
          if (numbers.length >= 3) {
            sequence = numbers.substring(numbers.length - 3);
          } else if (numbers.isNotEmpty) {
            sequence = numbers.padLeft(3, '0');
          }
        }
      }

      return "FIXX/$fy/$sequence";
    } catch (e) {
      return order['orderId']?.toString() ??
          'FIXX/${DateTime.now().year % 100}${DateTime.now().year % 100 + 1}/001';
    }
  }

  List<dynamic> get _baseFilteredOrders {
    List<dynamic> filtered = _orders;

    // 0. Role based filtering (Pre-filter)
    // Backend already filters correctly for warehouse_admin and franchise_admin.
    // No additional client-side role filter needed here.

    // 1. Filter by Source or Pending Status
    if (_selectedFilter != 'All') {
      filtered = filtered.where((o) {
        if (_selectedFilter == 'Pending Payment') {
          return (o['status'] ?? '') == 'Pending';
        }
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
        if (_selectedStatus == 'Pending') {
          return status == 'Pending';
        } else if (_selectedStatus == 'Processing') {
          return status == 'Processing' || status == 'Payment Received';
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
        String msg = e.toString();
        if (msg.startsWith('Exception: ')) {
          msg = msg.replaceAll('Exception: ', '');
        }

        // Properly handle Inventory Shortage with a specialized Dialog
        if (msg.contains('Inventory Shortage')) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: [
                   Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.inventory_2_outlined, color: Colors.red, size: 22),
                  ),
                  const SizedBox(width: 12),
                  const Text('Stock Shortage', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'The following items do not have enough stock to fulfill this order:',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.withOpacity(0.1)),
                    ),
                    child: Text(
                      msg.replaceAll('Inventory Shortage:\n', ''),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        color: Colors.red,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Okay'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    // Open Purchases screen maybe or just close
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Close'),
                ),
              ],
            ),
          );
        } else {
          // Normal error Snack
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.error_outline, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(child: Text(msg)),
                ],
              ),
              backgroundColor: Colors.red.shade700,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 4),
              shape:
                  RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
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

  Future<void> _showDownloadDialog(
    Map<String, dynamic> order, {
    String invoiceType = 'All',
    int? sequenceNumber,
  }) async {
    // Extract franchise/warehouse data for auto-fill
    final franchise = order['franchiseId'] is Map
        ? order['franchiseId'] as Map<String, dynamic>
        : null;
    final warehouse = order['warehouseId'] is Map
        ? order['warehouseId'] as Map<String, dynamic>
        : null;

    final user =
        order['userId'] is Map ? order['userId'] as Map<String, dynamic> : null;

    // Auto-fill customer name
    String autoName = order['customerName'] ?? '';
    if (autoName.isEmpty) {
      if (user != null) {
        autoName = user['name'] ?? '';
      } else if (franchise != null) {
        autoName = franchise['ownerName'] ?? franchise['name'] ?? '';
      } else if (warehouse != null) {
        autoName = warehouse['contactPerson'] ?? warehouse['name'] ?? '';
      }
    }

    // Auto-fill designation
    String autoDesignation = 'Managing Director';
    if (user != null && (user['designation'] ?? '').toString().isNotEmpty) {
      autoDesignation = user['designation'];
    } else if (franchise != null) {
      autoDesignation = 'Owner';
    } else if (warehouse != null) {
      autoDesignation = 'Manager';
    }

    // Auto-fill email
    String autoEmail = order['customerEmail'] ?? '';
    if (autoEmail.isEmpty) {
      if (user != null) {
        autoEmail = user['email'] ?? '';
      } else if (franchise != null) {
        autoEmail = franchise['email'] ?? '';
      } else if (warehouse != null) {
        autoEmail = warehouse['adminEmail'] ?? '';
      }
    }
    if (autoEmail.isEmpty) {
      autoEmail = 'customer@email.com';
    }

    // Auto-fill phone
    String autoPhone = order['customerPhone'] ?? '';
    if (autoPhone.isEmpty) {
      if (user != null) {
        autoPhone = user['phone'] ?? '';
      } else if (franchise != null) {
        autoPhone = franchise['mobile'] ?? '';
      } else if (warehouse != null) {
        autoPhone = warehouse['phone'] ?? '';
      }
    }

    // Auto-fill GST
    String autoGst = order['gstNumber'] ?? '';
    if (autoGst.isEmpty) {
      if (user != null) {
        autoGst = user['gstin'] ?? '';
      } else if (franchise != null) {
        autoGst = franchise['gstNumber'] ?? '';
      } else if (warehouse != null) {
        autoGst = warehouse['gstNumber'] ?? '';
      }
    }

    // Auto-fill address
    String autoAddress = '';
    if (order['billingAddress'] != null) {
      final ba = order['billingAddress'];
      final parts = <String>[];

      if (ba != null && ba is Map) {
        final street = ba['street'];
        final city = ba['city'];
        final state = ba['state'];
        final zipCode = ba['zipCode'];
        if ((street ?? '').toString().isNotEmpty) parts.add(street.toString());
        if ((city ?? '').toString().isNotEmpty) parts.add(city.toString());
        if ((state ?? '').toString().isNotEmpty) parts.add(state.toString());
        if ((zipCode ?? '').toString().isNotEmpty) {
          parts.add(zipCode.toString());
        }
        autoAddress = parts.join(', ');
      } else if (ba != null && ba.toString().isNotEmpty) {
        // If it's a string, check for separate city/state/zip fields too
        parts.add(ba.toString());
        if (order['billingCity']?.toString().isNotEmpty == true)
          parts.add(order['billingCity'].toString());
        if (order['state']?.toString().isNotEmpty == true)
          parts.add(order['state'].toString());
        if (order['billingZip']?.toString().isNotEmpty == true)
          parts.add(order['billingZip'].toString());

        autoAddress = parts.join(', ');
      }
    } else if (order['customerAddress']?.toString().isNotEmpty == true) {
      autoAddress = order['customerAddress'];
    }
    if (autoAddress.isEmpty) {
      if (user != null) {
        final parts = <String>[];
        if ((user['billingAddress'] ?? '').toString().isNotEmpty)
          parts.add(user['billingAddress']);
        if ((user['city'] ?? '').toString().isNotEmpty) parts.add(user['city']);
        if ((user['state'] ?? '').toString().isNotEmpty)
          parts.add(user['state']);
        if ((user['zipCode'] ?? '').toString().isNotEmpty)
          parts.add(user['zipCode']);
        autoAddress = parts.join(', ');
      } else if (franchise != null) {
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

    // 1. Initial detection for Place of Supply (ONLY from Pincode in address)
    String autoPlaceOfSupply = '';
    String addressForDetection = '';

    if (order['billingAddress'] != null) {
      if (order['billingAddress'] is Map) {
        addressForDetection =
            (order['billingAddress']['street'] ?? '').toString();
      } else {
        addressForDetection = order['billingAddress'].toString();
      }
    } else if (order['customerAddress'] != null) {
      addressForDetection = order['customerAddress'].toString();
    }

    if (addressForDetection.isNotEmpty) {
      autoPlaceOfSupply = _getStateFromAddress(addressForDetection);
    }

    // Default to empty for Proforma if no clear customer state is found
    if (invoiceType == 'Proforma Invoice' && autoPlaceOfSupply.isEmpty) {
      autoPlaceOfSupply = '';
    }

    final invoiceDetailsMap = order['invoiceDetails'] is Map
        ? order['invoiceDetails'] as Map<String, dynamic>
        : null;

    final invoiceDetails = invoiceDetailsMap?[invoiceType] is Map
        ? invoiceDetailsMap![invoiceType] as Map<String, dynamic>
        : null;

    final nameController =
        TextEditingController(text: invoiceDetails?['name'] ?? autoName);
    final emailController =
        TextEditingController(text: invoiceDetails?['email'] ?? autoEmail);
    final phoneController = TextEditingController(
        text: invoiceDetails?['phone'] != null
            ? invoiceDetails!['phone'].toString().replaceAll('+91 ', '')
            : autoPhone);
    final discountController = TextEditingController(
        text: invoiceDetails?['discountAmount']?.toString() ?? '0');
    final designationController = TextEditingController(
        text: invoiceDetails?['designation'] ?? autoDesignation);
    final addressController =
        TextEditingController(text: invoiceDetails?['address'] ?? autoAddress);

    final customerGstController =
        TextEditingController(text: invoiceDetails?['customerGst'] ?? autoGst);

    // Account Details - 4 separate fields
    final accountingDetails =
        _profileManager.profile?['accountingDetails'] ?? {};

    final bankNameController = TextEditingController(
        text:
            invoiceDetails?['bankName'] ?? accountingDetails['bankName'] ?? '');
    final accountNumberController = TextEditingController(
        text: invoiceDetails?['accountNumber'] ??
            accountingDetails['accountNumber'] ??
            '');
    final ifscCodeController = TextEditingController(
        text:
            invoiceDetails?['ifscCode'] ?? accountingDetails['ifscCode'] ?? '');
    final accountNameController = TextEditingController(
        text: invoiceDetails?['accountName'] ??
            accountingDetails['accountHolderName'] ??
            '');
    final defaultInvoiceId =
        _getFormattedInvoiceNumber(order, sequenceNumber: sequenceNumber);
    final invoiceIdController = TextEditingController(
        text: invoiceDetails?['invoiceNumber'] ?? defaultInvoiceId);
    final termsController = TextEditingController(
        text: invoiceDetails?['termsAndConditions'] ??
            'Thank you for doing business with us.');
    final notesController = TextEditingController(
        text: invoiceDetails?['notes'] ?? '');

    final items = (order['items'] as List<dynamic>?) ?? [];
    final customItems = invoiceDetails?['customItems'] as List<dynamic>?;

    final templates = _invoiceTemplates;
    String? selectedTemplateUrl = templates.isNotEmpty
        ? (templates.firstWhere((t) => t['isDefault'] == true,
                orElse: () => templates.first)['fileUrl'])
        : null;

    final priceControllers = items.asMap().entries.map((entry) {
      final idx = entry.key;
      final item = entry.value;
      final customItem = (customItems != null && customItems.length > idx)
          ? customItems[idx]
          : null;
      return TextEditingController(
          text: customItem?['price']?.toString() ??
              item['price']?.toString() ??
              '0');
    }).toList();

    final taxControllers = items.asMap().entries.map((entry) {
      final idx = entry.key;
      final item = entry.value;
      final customItem = (customItems != null && customItems.length > idx)
          ? customItems[idx]
          : null;
      
      // Prioritize saved custom details, then order item details, then specific fields
      final taxVal = customItem?['taxRate'] ?? 
                    customItem?['taxPercent'] ?? 
                    item['tax'] ?? 
                    item['taxRate'] ?? 
                    item['taxPercent'] ?? 
                    '18';
                    
      return TextEditingController(text: taxVal.toString());
    }).toList();

    // GST or IGST per item
    final taxTypeSelections = items.asMap().entries.map((entry) {
      final idx = entry.key;
      final item = entry.value;
      final customItem = (customItems != null && customItems.length > idx)
          ? customItems[idx]
          : null;
      final saved = customItem?['taxType']?.toString() ?? 
                    item['taxType']?.toString() ?? 'GST';
      return (saved == 'IGST') ? 'IGST' : 'GST';
    }).toList();

    final qtyControllers = items.asMap().entries.map((entry) {
      final idx = entry.key;
      final item = entry.value;
      final customItem = (customItems != null && customItems.length > idx)
          ? customItems[idx]
          : null;
      return TextEditingController(
          text: customItem?['quantity']?.toString() ??
              item['quantity']?.toString() ??
              '1');
    }).toList();

    final hsnControllers = items.asMap().entries.map((entry) {
      final idx = entry.key;
      final item = entry.value;
      final customItem = (customItems != null && customItems.length > idx)
          ? customItems[idx]
          : null;
      
      final hsnVal = customItem?['hsnCode'] ?? 
                     item['hsn'] ?? 
                     item['hsnCode'] ?? 
                     '8512';
                     
      return TextEditingController(text: hsnVal.toString());
    }).toList();

    return showDialog(
      context: context,
      builder: (ctx) {
        bool isLoadingPdf = false;
        return StatefulBuilder(builder: (ctx, setDialogState) {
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
                                ? 'Invoice Details'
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

                        const SizedBox(height: 20),
                        const Text(
                          'Account Details',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppColors.textBlack,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (isDesktop)
                          Row(
                            children: [
                              Expanded(
                                child: _buildDialogField(
                                  controller: bankNameController,
                                  label: 'Bank Name',
                                  icon: Icons.account_balance_outlined,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildDialogField(
                                  controller: accountNameController,
                                  label: 'Account Name',
                                  icon: Icons.person_outline,
                                ),
                              ),
                            ],
                          )
                        else ...[
                          _buildDialogField(
                            controller: bankNameController,
                            label: 'Bank Name',
                            icon: Icons.account_balance_outlined,
                          ),
                          const SizedBox(height: 12),
                          _buildDialogField(
                            controller: accountNameController,
                            label: 'Account Name',
                            icon: Icons.person_outline,
                          ),
                        ],
                        const SizedBox(height: 12),
                        if (isDesktop)
                          Row(
                            children: [
                              Expanded(
                                child: _buildDialogField(
                                  controller: accountNumberController,
                                  label: 'Account Number',
                                  icon: Icons.pin_outlined,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildDialogField(
                                  controller: ifscCodeController,
                                  label: 'IFSC Code',
                                  icon: Icons.code_outlined,
                                ),
                              ),
                            ],
                          )
                        else ...[
                          _buildDialogField(
                            controller: accountNumberController,
                            label: 'Account Number',
                            icon: Icons.pin_outlined,
                          ),
                          const SizedBox(height: 12),
                          _buildDialogField(
                            controller: ifscCodeController,
                            label: 'IFSC Code',
                            icon: Icons.code_outlined,
                          ),
                        ],
                        const SizedBox(height: 20),
                        // Terms & Conditions
                        const Row(
                          children: [
                            Icon(Icons.gavel_outlined,
                                color: AppColors.primary, size: 18),
                            SizedBox(width: 8),
                            Text(
                              'Terms & Conditions',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: AppColors.textBlack,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildDialogField(
                          controller: termsController,
                          label: 'Terms & Conditions',
                          icon: Icons.article_outlined,
                          maxLines: 4,
                        ),
                        const SizedBox(height: 16),
                        const Row(
                          children: [
                            Icon(Icons.notes_outlined,
                                color: AppColors.primary, size: 18),
                            SizedBox(width: 8),
                            Text(
                              'Notes',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: AppColors.textBlack,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildDialogField(
                          controller: notesController,
                          label: 'Notes (optional)',
                          icon: Icons.edit_note_outlined,
                          maxLines: 3,
                        ),
                        const SizedBox(height: 20),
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
                                  label: 'Discount (%)',
                                  icon: Icons.percent,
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
                            label: 'Discount (%)',
                            icon: Icons.percent,
                            isNumber: true,
                          ),
                        ],
                        const SizedBox(height: 32),

                        // Template Selection
                        if (templates.isNotEmpty) ...[
                          const Row(
                            children: [
                              Icon(Icons.style_outlined,
                                  color: AppColors.primary, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'Choose Background Template',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            height: 120,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: templates.length + 1,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (context, index) {
                                if (index == 0) {
                                  // Default Template (None)
                                  final isSelected = selectedTemplateUrl == null;
                                  return GestureDetector(
                                    onTap: () => setDialogState(
                                        () => selectedTemplateUrl = null),
                                    child: _buildTemplatePickerItem(
                                        'Standard', null, isSelected),
                                  );
                                }
                                final t = templates[index - 1];
                                final isSelected =
                                    selectedTemplateUrl == t['fileUrl'];
                                return GestureDetector(
                                  onTap: () => setDialogState(
                                      () => selectedTemplateUrl = t['fileUrl']),
                                  child: _buildTemplatePickerItem(
                                      t['name'], t['fileUrl'], isSelected),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 32),
                        ],

                        // Item Prices Section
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
                                                onChanged: (v) => setDialogState(() {}),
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
                                                onChanged: (v) => setDialogState(() {}),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            // Tax Type Dropdown
                                            Container(
                                              height: 48,
                                              padding: const EdgeInsets.symmetric(horizontal: 10),
                                              decoration: BoxDecoration(
                                                color: Colors.grey[50],
                                                borderRadius: BorderRadius.circular(12),
                                                border: Border.all(color: Colors.grey[300]!),
                                              ),
                                              child: DropdownButtonHideUnderline(
                                                child: DropdownButton<String>(
                                                  value: taxTypeSelections[index],
                                                  isDense: true,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.black87,
                                                  ),
                                                  items: const [
                                                    DropdownMenuItem(value: 'GST', child: Text('GST')),
                                                    DropdownMenuItem(value: 'IGST', child: Text('IGST')),
                                                  ],
                                                  onChanged: (val) {
                                                    if (val != null) {
                                                      setDialogState(() {
                                                        taxTypeSelections[index] = val;
                                                      });
                                                    }
                                                  },
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            // Tax Rate field
                                            Expanded(
                                              child: _buildDialogField(
                                                controller: taxControllers[index],
                                                label: '${taxTypeSelections[index]} %',
                                                icon: Icons.percent,
                                                isNumber: true,
                                                isCompact: true,
                                                showIcon: false,
                                                onChanged: (v) => setDialogState(() {}),
                                              ),
                                            ),
                                          ],
                                        ),
                                        
                                        // Tax Breakdown Summary
                                        Builder(
                                          builder: (context) {
                                            final double p = double.tryParse(controller.text) ?? 0.0;
                                            final double q = double.tryParse(qtyControllers[index].text) ?? 0.0;
                                            final double r = double.tryParse(taxControllers[index].text) ?? 0.0;
                                            final String type = taxTypeSelections[index];
                                            
                                            final double subtotal = p * q;
                                            final double totalTax = subtotal * (r / 100);
                                            
                                            if (subtotal == 0) return const SizedBox.shrink();

                                            return Container(
                                              margin: const EdgeInsets.only(top: 16),
                                              padding: const EdgeInsets.all(12),
                                              decoration: BoxDecoration(
                                                color: AppColors.primary.withOpacity(0.03),
                                                borderRadius: BorderRadius.circular(12),
                                                border: Border.all(color: AppColors.primary.withOpacity(0.05)),
                                              ),
                                              child: Column(
                                                children: [
                                                  _buildSimpleRow('Item Subtotal', '₹${subtotal.toStringAsFixed(2)}'),
                                                  if (type == 'GST') ...[
                                                    _buildSimpleRow('CGST (${(r/2).toStringAsFixed(1)}%)', '₹${(totalTax/2).toStringAsFixed(2)}'),
                                                    _buildSimpleRow('SGST (${(r/2).toStringAsFixed(1)}%)', '₹${(totalTax/2).toStringAsFixed(2)}'),
                                                  ] else ...[
                                                    _buildSimpleRow('IGST ($r%)', '₹${totalTax.toStringAsFixed(2)}'),
                                                  ],
                                                  const Divider(height: 16),
                                                  _buildSimpleRow('Total for Item', '₹${(subtotal + totalTax).toStringAsFixed(2)}', isBold: true),
                                                ],
                                              ),
                                            );
                                          },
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
                  child: isLoadingPdf 
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Generating PDF...',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Row(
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
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () async {
                          // Validation
                          for (int i = 0; i < items.length; i++) {
                            final rate = double.tryParse(taxControllers[i].text);
                            if (rate == null || rate <= 0) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Please enter a valid ${taxTypeSelections[i]}% for item ${i + 1}'),
                                  backgroundColor: Colors.orange,
                                ),
                              );
                              return;
                            }
                          }

                          final details = {
                            'invoiceNumber': invoiceIdController.text,
                            'discountPercentage':
                                double.tryParse(discountController.text) ?? 0.0,
                            'name': nameController.text,
                            'designation': designationController.text,
                            'email': emailController.text,
                            'phone': phoneController.text,
                            'address': addressController.text,
                            'customerGst': customerGstController.text.isEmpty
                                ? null
                                : customerGstController.text,
                            'bankName': bankNameController.text,
                            'accountNumber': accountNumberController.text,
                            'ifscCode': ifscCodeController.text,
                            'accountName': accountNameController.text,
                            'termsAndConditions': termsController.text,
                            'notes': notesController.text,
                            'accountDetails': [
                              if (bankNameController.text.isNotEmpty)
                                'Bank Name: ${bankNameController.text}',
                              if (accountNameController.text.isNotEmpty)
                                'Account Name: ${accountNameController.text}',
                              if (accountNumberController.text.isNotEmpty)
                                'Account No: ${accountNumberController.text}',
                              if (ifscCodeController.text.isNotEmpty)
                                'IFSC Code: ${ifscCodeController.text}',
                            ].join('\n'),
                            'customItems': List.generate(items.length, (idx) {
                              return {
                                'productId': items[idx]['productId'] ?? '',
                                'name': items[idx]['name'] ?? '',
                                'hsnCode': hsnControllers[idx].text,
                                'quantity':
                                    int.tryParse(qtyControllers[idx].text) ?? 1,
                                'price': double.tryParse(
                                        priceControllers[idx].text) ??
                                    0.0,
                                'taxRate':
                                    double.tryParse(taxControllers[idx].text) ??
                                        18.0,
                                'taxType': taxTypeSelections[idx],
                              };
                            }),
                          };

                          try {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Saving details...')),
                            );
                            await _apiService.saveInvoiceDetails(order['_id'], {
                              'invoiceType': invoiceType,
                              'details': details,
                            });
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Saved successfully!'),
                                backgroundColor: Colors.green,
                              ),
                            );
                            _fetchOrders(); // Refresh table
                          } catch (e) {
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Failed to save: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueGrey,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        icon: const Icon(Icons.save, size: 20),
                        label: const Text('Save Fields',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      if (invoiceType == 'All' ||
                          invoiceType == 'Purchase Invoice') ...[
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                              onPressed: () async {
                                setDialogState(() => isLoadingPdf = true);
                                try {
                                  await _downloadPdf(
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
                                    taxTypes: List<String>.from(taxTypeSelections),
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
                                    accountDetails: [
                                      if (bankNameController.text.isNotEmpty)
                                        'Bank Name: ${bankNameController.text}',
                                      if (accountNameController.text.isNotEmpty)
                                        'Account Name: ${accountNameController.text}',
                                      if (accountNumberController.text.isNotEmpty)
                                        'Account No: ${accountNumberController.text}',
                                      if (ifscCodeController.text.isNotEmpty)
                                        'IFSC Code: ${ifscCodeController.text}',
                                    ].join('\n'),
                                    invoiceNumber: invoiceIdController.text,
                                    sequenceNumber: sequenceNumber,
                                    templateUrl: selectedTemplateUrl,
                                    termsAndConditions: termsController.text,
                                    notes: notesController.text,
                                  );
                                  if (context.mounted) Navigator.pop(ctx);
                                } finally {
                                  if (context.mounted) setDialogState(() => isLoadingPdf = false);
                                }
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
                              label: const Text('Invoice',
                                  style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                      ],
                      if (invoiceType == 'All' ||
                          invoiceType == 'Proforma Invoice') ...[
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                              onPressed: () async {
                                setDialogState(() => isLoadingPdf = true);
                                try {
                                  await _downloadPdf(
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
                                    taxTypes: List<String>.from(taxTypeSelections),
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
                                    accountDetails: [
                                      if (bankNameController.text.isNotEmpty)
                                        'Bank Name: ${bankNameController.text}',
                                      if (accountNameController.text.isNotEmpty)
                                        'Account Name: ${accountNameController.text}',
                                      if (accountNumberController.text.isNotEmpty)
                                        'Account No: ${accountNumberController.text}',
                                      if (ifscCodeController.text.isNotEmpty)
                                        'IFSC Code: ${ifscCodeController.text}',
                                    ].join('\n'),
                                    invoiceNumber: invoiceIdController.text,
                                    sequenceNumber: sequenceNumber,
                                    templateUrl: selectedTemplateUrl,
                                    termsAndConditions: termsController.text,
                                    notes: notesController.text,
                                  );
                                  if (context.mounted) Navigator.pop(ctx);
                                } finally {
                                  if (context.mounted) setDialogState(() => isLoadingPdf = false);
                                }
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
                              onPressed: () async {
                                setDialogState(() => isLoadingPdf = true);
                                try {
                                  await _downloadPdf(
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
                                    taxTypes: List<String>.from(taxTypeSelections),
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
                                    accountDetails: [
                                      if (bankNameController.text.isNotEmpty)
                                        'Bank Name: ${bankNameController.text}',
                                      if (accountNameController.text.isNotEmpty)
                                        'Account Name: ${accountNameController.text}',
                                      if (accountNumberController.text.isNotEmpty)
                                        'Account No: ${accountNumberController.text}',
                                      if (ifscCodeController.text.isNotEmpty)
                                        'IFSC Code: ${ifscCodeController.text}',
                                    ].join('\n'),
                                    invoiceNumber: invoiceIdController.text,
                                    sequenceNumber: sequenceNumber,
                                    templateUrl: selectedTemplateUrl,
                                    termsAndConditions: termsController.text,
                                    notes: notesController.text,
                                  );
                                  if (context.mounted) Navigator.pop(ctx);
                                } finally {
                                  if (context.mounted) setDialogState(() => isLoadingPdf = false);
                                }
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
      });
    },
  );
}

  Future<void> _downloadPdf(Map<String, dynamic> order,
      {required String title,
      String? name,
      String? designation,
      String? email,
      String? phone,
      String? address,
      double discount = 0.0,
      List<double>? taxPercents,
      List<String>? taxTypes,
      List<double>? customPrices,
      List<int>? customQuantities,
      List<String>? customHsnCodes,
      String? customerGst,
      String? placeOfSupply,
      String? validity,
      String? paymentTerms,
      String? declaration,
      String? accountDetails,
      String? invoiceNumber,
      int? sequenceNumber,
      String? templateUrl,
      String? termsAndConditions,
      String? notes}) async {
    try {
      Uint8List? signatureBytes;
      if (_profileManager.profile != null &&
          _profileManager.profile!['signatureUrl'] != null) {
        try {
          final response = await http
              .get(Uri.parse(_profileManager.profile!['signatureUrl']));
          if (response.statusCode == 200) {
            signatureBytes = response.bodyBytes;
          }
        } catch (e) {
          debugPrint('Error fetching signature image: $e');
        }
      }

      final items = (order['items'] as List<dynamic>?) ?? [];
      double subtotal = 0;
      double totalTax = 0;

      final pdfItems = List.generate(items.length, (index) {
        final item = items[index];
        if (item is! Map) {
          return {
            'name': item.toString(),
            'description': '',
            'price': '0.00',
            'qty': 1,
            'total': '0.00',
            'taxPercent': 18.0,
            'taxType': 'GST',
            'hsn': '-',
          };
        }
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
        final itemTaxType = (taxTypes != null && taxTypes.length > index)
            ? taxTypes[index]
            : 'GST';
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
          'taxType': itemTaxType,
          'hsn': hsnCode,
        };
      });

      final total = (subtotal - discount) + totalTax;

      final invoiceData = {
        'currency': '₹',
        'invoiceNumber': invoiceNumber ??
            _getFormattedInvoiceNumber(order, sequenceNumber: sequenceNumber),
        'date': () {
          try {
            return DateFormat('dd-MM-yyyy').format(DateTime.parse(
                    order['createdAt']?.toString() ?? DateTime.now().toIso8601String())
                .toLocal());
          } catch (_) {
            return DateFormat('dd-MM-yyyy').format(DateTime.now());
          }
        }(),
        'customerName': name ?? order['customerName'] ?? 'Guest',
        'customerTitle': designation ?? '',
        'customerAddress': (address != null && address.isNotEmpty)
            ? address
            : 'No Address Provided',
        'customerState': (address != null && address.isNotEmpty) ? address : '',
        'customerEmail':
            email ?? order['customerEmail'] ?? 'customer@email.com',
        'customerPhone': phone ?? order['customerPhone'] ?? '+91 00000 00000',
        'supplierName': 'Fixxev Technologies Pvt Ltd',
        'supplierEmail': 'Sales@fixxev.in',
        'supplierPhone': '9311081137',
        'items': pdfItems
            .map((it) => {
                  ...it,
                  'hsn': it['hsn'] ?? '-',
                })
            .toList(),
        'subtotal': subtotal.toStringAsFixed(2),
        'discountPercentage': discount.toStringAsFixed(2),
        'tax': totalTax.toStringAsFixed(2),
        'taxLabel': 'Total Tax:',
        'totalAmount': total.toStringAsFixed(2),
        'customerGst': customerGst,
        'placeOfSupply': (placeOfSupply != null && placeOfSupply.isNotEmpty)
            ? placeOfSupply
            : (address != null && address.isNotEmpty)
                ? address
                : '',
        'validity': validity,
        'paymentTerms': paymentTerms,
        'declaration': declaration,
        'accountDetails': accountDetails,
        'termsAndConditions': termsAndConditions?.isNotEmpty == true
            ? termsAndConditions
            : 'Thank you for doing business with us.',
        'notes': notes ?? '',
      };

      final pdfBytes = await _pdfService.generatePurchaseInvoice(invoiceData,
          title: title,
          signatureImage: signatureBytes,
          templateUrl: templateUrl);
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
      onUpdateStatus: (o, s) => _updateStatus(o, s),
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
                controller: _scrollController,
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
                      total: _totalOrders,
                      pending: _pendingCount,
                      processing: _processingCount,
                      shipped: _shippedCount,
                      completed: _completedCount,
                      cancelled: _cancelledCount,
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
              'count': _orders
                  .where((o) =>
                      o['status'] == 'Pending')
                  .length,
            },
          ]
        : [
            {
              'label': 'All',
              'icon': Icons.dashboard_outlined,
              'count': _totalOrders
            },
            {
              'label': 'Pending Payment',
              'icon': Icons.pending_actions,
              'count': _pendingCount,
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
              'count': _orders.where((o) {
                final src = o['source'] ?? 'Offline';
                return src == 'Warehouse' || src == 'Warehouse Request';
              }).length,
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
            LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: constraints.maxWidth > 1300 ? constraints.maxWidth : 1300,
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
                              Expanded(flex: 6, child: _HeaderCell('Sl.')),
                              Expanded(flex: 12, child: _HeaderCell('Order ID')),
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
                        ...orders.asMap().entries.map((entry) {
                          final index = entry.key;
                          final order = entry.value;
                          final slNo = math.max(_totalOrders, orders.length) - index;
                          return _buildOrderRow(order, slNo);
                        }),
                        if (_isLoadingMore) ...[
                          const SizedBox(height: 24),
                          const Center(
                            child: CircularProgressIndicator(),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildOrderRow(Map<String, dynamic> order, int slNo) {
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
            // Use GestureDetector around children to stop row tap
            children: [
              Expanded(
                flex: 6,
                child: Text(
                  slNo.toString().padLeft(2, '0'),
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(
                flex: 12,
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
                child: GestureDetector(
                  onTap: () {}, // Stop event propagation for this column
                  child: Row(
                    children: [
                      // View Detail
                      _ActionIconButton(
                        icon: Icons.visibility_outlined,
                        tooltip: 'View Details',
                        color: AppColors.primary,
                        onTap: () => _showOrderDetail(order),
                      ),
                      const SizedBox(width: 4),

                      const SizedBox(width: 4),
                      // Download Proforma
                      _ActionIconButton(
                        icon: Icons.description_outlined,
                        tooltip: 'Download Proforma Invoice',
                        color: AppColors.secondary,
                        onTap: () => _showDownloadDialog(order,
                            invoiceType: 'Proforma Invoice',
                            sequenceNumber: slNo),
                      ),
                      const SizedBox(width: 4),
                      // Download Invoice (locked until Payment Received)
                      _ActionIconButton(
                        icon: Icons.receipt_long_outlined,
                        tooltip: 'Download Invoice',
                        color: Colors.teal,
                        isDisabled: status != 'Payment Received',
                        disabledTooltip:
                            'Invoice available only after Payment Received',
                        onTap: () => _showDownloadDialog(order,
                            invoiceType: 'Purchase Invoice',
                            sequenceNumber: slNo),
                      ),
                      const SizedBox(width: 4),
                      // Quick Status Update dropdown
                      _buildStatusDropdown(order),
                      const SizedBox(width: 4),
                      // Assign Warehouse (super_admin only)
                      if (_role == 'super_admin')
                        _ActionIconButton(
                          icon: Icons.warehouse_outlined,
                          tooltip: 'Assign Warehouse',
                          color: Colors.teal,
                          onTap: () => _assignWarehouse(order),
                        ),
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
      'Payment Received',
      'Processing',
      'Shipped',
      'Completed',
      'Cancelled'
    ];

    final isLocked = currentStatus == 'Completed' || currentStatus == 'Cancelled';

    return PopupMenuButton<String>(
      tooltip: isLocked ? 'Status cannot be changed' : 'Change Status',
      enabled: !isLocked,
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
          border: Border.all(color: isLocked ? Colors.grey[200]! : Colors.grey[300]!),
        ),
        child: Icon(Icons.edit_note, size: 16, color: isLocked ? Colors.grey[300] : AppColors.textGray),
      ),
    );
  }

  void _showCreateOrderDialog() {
    CreateOrderDialog.show(
      context: context,
      apiService: _apiService,
      categories: _categories,
      onOrderCreated: () {
        _fetchOrders();
      },
    );
  }

  Widget _buildTemplatePickerItem(String name, String? url, bool isSelected) {
    return Container(
      width: 100,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? AppColors.primary : Colors.grey[200]!,
          width: isSelected ? 2 : 1,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                    color: AppColors.primary.withOpacity(0.2), blurRadius: 8)
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            child: url != null
                ? (url.toLowerCase().endsWith('.pdf')
                    ? Container(
                        color: Colors.red.withOpacity(0.05),
                        child: const Center(
                          child: Icon(Icons.picture_as_pdf,
                              color: Colors.red, size: 30),
                        ),
                      )
                    : Image.network(url,
                        fit: BoxFit.cover,
                        errorBuilder: (ctx, _, __) => Container(
                              color: Colors.grey[50],
                              child: const Icon(Icons.broken_image_outlined,
                                  color: Colors.grey),
                            )))
                : Container(
                    color: Colors.grey[50],
                    child: const Icon(Icons.description_outlined,
                        color: Colors.grey),
                  ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
            color: isSelected ? AppColors.primary : Colors.transparent,
            width: double.infinity,
            child: Text(
              name,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : AppColors.textGray,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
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
}

String _getStateFromAddress(String address) {
  if (address.isEmpty) return '';
  final pincodeMatch = RegExp(r'\b\d{6}\b').firstMatch(address);
  if (pincodeMatch == null) return '';

  String pincode = pincodeMatch.group(0)!;
  String prefix = pincode.substring(0, 2);

  // Comprehensive GST State Mapping
  Map<String, String> stateMap = {
    '01': 'Jammu & Kashmir (01)',
    '02': 'Himachal Pradesh (02)',
    '03': 'Punjab (03)',
    '04': 'Chandigarh (04)',
    '05': 'Uttarakhand (05)',
    '06': 'Haryana (06)',
    '07': 'Delhi (07)',
    '08': 'Rajasthan (08)',
    '09': 'Uttar Pradesh (09)',
    '10': 'Bihar (10)',
    '11': 'Sikkim (11)',
    '12': 'Arunachal Pradesh (12)',
    '13': 'Nagaland (13)',
    '14': 'Manipur (14)',
    '15': 'Mizoram (15)',
    '16': 'Tripura (16)',
    '17': 'Meghalaya (17)',
    '18': 'Assam (18)',
    '19': 'West Bengal (19)',
    '20': 'Jharkhand (20)',
    '21': 'Odisha (21)',
    '22': 'Chhattisgarh (22)',
    '23': 'Madhya Pradesh (23)',
    '24': 'Gujarat (24)',
    '25': 'Daman & Diu (25)',
    '26': 'Dadra & Nagar Haveli (26)',
    '27': 'Maharashtra (27)',
    '29': 'Karnataka (29)',
    '30': 'Goa (30)',
    '31': 'Lakshadweep (31)',
    '32': 'Kerala (32)',
    '33': 'Tamil Nadu (33)',
    '34': 'Puducherry (34)',
    '35': 'Andaman & Nicobar (35)',
    '36': 'Telangana (36)',
    '37': 'Andhra Pradesh (37)',
    '38': 'Ladakh (38)',
  };

  // Pincode range mapping (First 2 digits)
  Map<String, String> pincodeMap = {
    '11': '07', // Delhi
    '12': '06', // Haryana
    '13': '06', // Haryana
    '14': '03', // Punjab
    '15': '03', // Punjab
    '16': '03', // Punjab
    '17': '02', // Himachal
    '18': '01', // J&K
    '19': '01', // J&K
    '20': '09', // UP
    '21': '09', // UP
    '22': '09', // UP
    '23': '09', // UP
    '24': '09', // UP
    '25': '09', // UP
    '26': '09', // UP
    '27': '09', // UP
    '28': '09', // UP
    '30': '08', // Rajasthan
    '31': '08', // Rajasthan
    '32': '08', // Rajasthan
    '33': '08', // Rajasthan
    '34': '08', // Rajasthan
    '36': '24', // Gujarat
    '37': '24', // Gujarat
    '38': '24', // Gujarat
    '39': '24', // Gujarat
    '40': '27', // Maharashtra
    '41': '27', // Maharashtra
    '42': '27', // Maharashtra
    '43': '27', // Maharashtra
    '44': '27', // Maharashtra
    '45': '23', // MP
    '46': '23', // MP
    '47': '23', // MP
    '48': '23', // MP
    '49': '22', // Chhattisgarh
    '50': '36', // Telangana
    '51': '37', // Andhra
    '52': '37', // Andhra
    '53': '37', // Andhra
    '56': '29', // Karnataka
    '57': '29', // Karnataka
    '58': '29', // Karnataka
    '59': '29', // Karnataka
    '60': '33', // Tamil Nadu
    '61': '33', // Tamil Nadu
    '62': '33', // Tamil Nadu
    '63': '33', // Tamil Nadu
    '64': '33', // Tamil Nadu
    '67': '32', // Kerala
    '68': '32', // Kerala
    '69': '32', // Kerala
    '70': '19', // West Bengal
    '71': '19', // West Bengal
    '72': '19', // West Bengal
    '73': '19', // West Bengal
    '74': '19', // West Bengal
    '75': '21', // Odisha
    '76': '21', // Odisha
    '77': '21', // Odisha
    '78': '18', // Assam
    '79': '17', // Meghalaya (partly)
    '80': '10', // Bihar
    '81': '10', // Bihar
    '82': '10', // Bihar
    '83': '20', // Jharkhand
    '84': '10', // Bihar
    '85': '10', // Bihar
  };

  String? stateCode = pincodeMap[prefix];
  if (stateCode == null) return '';

  return stateMap[stateCode] ?? '';
}

  Widget _buildSimpleRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textGray,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              color: isBold ? AppColors.primary : AppColors.textBlack,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

// Reusable widgets continue below...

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
  final bool isDisabled;
  final String? disabledTooltip;

  const _ActionIconButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
    this.isDisabled = false,
    this.disabledTooltip,
  });

  @override
  Widget build(BuildContext context) {
    if (isDisabled) {
      return Tooltip(
        message: disabledTooltip ?? tooltip,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 16, color: Colors.grey[400]),
            ),
            Positioned(
              bottom: -2,
              right: -2,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: Colors.orange.shade700,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.lock, size: 7, color: Colors.white),
              ),
            ),
          ],
        ),
      );
    }

    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(4),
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
  final int total;
  final int pending;
  final int processing;
  final int shipped;
  final int completed;
  final int cancelled;
  final String selectedStatus;
  final Function(String) onStatusChanged;

  const _OrderStatsRow({
    required this.total,
    required this.pending,
    required this.processing,
    required this.shipped,
    required this.completed,
    required this.cancelled,
    required this.selectedStatus,
    required this.onStatusChanged,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        int crossAxisCount = 6;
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
              label: 'Pending',
              value: pending.toString(),
              icon: Icons.pending_actions,
              color: const Color(0xFFFFA500),
              isActive: selectedStatus == 'Pending',
              onTap: () => onStatusChanged('Pending'),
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
