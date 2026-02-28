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
  String _searchQuery = '';
  List<dynamic> _categories = [];

  @override
  void initState() {
    super.initState();
    _fetchOrders();
    _fetchCategories();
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

  List<dynamic> get _filteredOrders {
    List<dynamic> filtered = _orders;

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

    // 2. Filter by Order ID
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered
          .where((o) =>
              (o['orderId'] ?? '').toString().toLowerCase().contains(query))
          .toList();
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

  Future<void> _showDownloadDialog(Map<String, dynamic> order,
      {String invoiceType = 'All'}) async {
    final nameController =
        TextEditingController(text: order['customerName'] ?? '');
    final emailController = TextEditingController(text: 'customer@email.com');
    final phoneController =
        TextEditingController(text: order['customerPhone'] ?? '');
    final discountController = TextEditingController(text: '0');
    final taxPercentController = TextEditingController(text: '10');
    final designationController =
        TextEditingController(text: 'Managing Director');
    final accountNoController = TextEditingController(text: '1234 5678 910');
    final accountNameController = TextEditingController(text: 'Jhone Doe.');
    final branchNameController = TextEditingController(text: 'XYZ');
    final customerGstController = TextEditingController();
    final placeOfSupplyController = TextEditingController(text: 'Haryana (06)');
    final validityController = TextEditingController(text: '15 Days');
    final paymentTermsController = TextEditingController(
        text:
            '1. 100% Advance Payment.\n2. Payment should be made via Bank Transfer.');
    final declarationController = TextEditingController(
        text:
            'We declare that this proforma invoice shows the actual price of the goods described and that all particulars are true and correct. This is a computer-generated document and does not require a physical signature.');

    final items = (order['items'] as List<dynamic>?) ?? [];
    final priceControllers = items.map((item) {
      return TextEditingController(text: item['price']?.toString() ?? '0');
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
                  color: Colors.black.withValues(alpha: 0.1),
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
                        AppColors.primary.withValues(alpha: 0.85),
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
                          color: Colors.white.withValues(alpha: 0.2),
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
                        if (invoiceType != 'Purchase Invoice') ...[
                          const SizedBox(height: 16),
                          _buildDialogField(
                            controller: customerGstController,
                            label: 'Customer GSTIN (Optional)',
                            icon: Icons.assignment_outlined,
                          ),
                        ],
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
                        const SizedBox(height: 32),
                        const Text(
                          'Payment Details',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppColors.textBlack,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildDialogField(
                          controller: accountNoController,
                          label: 'Account Number',
                          icon: Icons.account_balance_wallet_outlined,
                        ),
                        const SizedBox(height: 16),
                        if (isDesktop)
                          Row(
                            children: [
                              Expanded(
                                child: _buildDialogField(
                                  controller: accountNameController,
                                  label: 'Account Name',
                                  icon: Icons.person_pin_outlined,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildDialogField(
                                  controller: branchNameController,
                                  label: 'Branch Name',
                                  icon: Icons.account_balance_outlined,
                                ),
                              ),
                            ],
                          )
                        else ...[
                          _buildDialogField(
                            controller: accountNameController,
                            label: 'Account Name',
                            icon: Icons.person_pin_outlined,
                          ),
                          const SizedBox(height: 16),
                          _buildDialogField(
                            controller: branchNameController,
                            label: 'Branch Name',
                            icon: Icons.account_balance_outlined,
                          ),
                        ],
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
                                  controller: discountController,
                                  label: 'Discount Amount',
                                  icon: Icons.discount_outlined,
                                  isNumber: true,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildDialogField(
                                  controller: taxPercentController,
                                  label: 'Tax Percentage (%)',
                                  icon: Icons.percent_outlined,
                                  isNumber: true,
                                ),
                              ),
                            ],
                          )
                        else ...[
                          _buildDialogField(
                            controller: discountController,
                            label: 'Discount Amount',
                            icon: Icons.discount_outlined,
                            isNumber: true,
                          ),
                          const SizedBox(height: 16),
                          _buildDialogField(
                            controller: taxPercentController,
                            label: 'Tax Percentage (%)',
                            icon: Icons.percent_outlined,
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
                              return GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 1,
                                  crossAxisSpacing: 16,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: isDesktop ? 6.5 : 4.2,
                                ),
                                itemCount: items.length,
                                itemBuilder: (context, index) {
                                  final item = items[index];
                                  final controller = priceControllers[index];
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 20, vertical: 14),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                          color: Colors.grey[200]!
                                              .withOpacity(0.5)),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.03),
                                          blurRadius: 15,
                                          offset: const Offset(0, 5),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary
                                                .withOpacity(0.08),
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                          child: Icon(
                                            Icons.receipt_outlined,
                                            size: 22,
                                            color: AppColors.primary
                                                .withOpacity(0.8),
                                          ),
                                        ),
                                        const SizedBox(width: 20),
                                        Expanded(
                                          flex: 4,
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item['name'] ?? 'Item $index',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                  color: AppColors.textBlack,
                                                  letterSpacing: -0.2,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 6),
                                              Row(
                                                children: [
                                                  Text(
                                                    'Qty: ${item['quantity'] ?? 1}',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: AppColors.primary
                                                          .withOpacity(0.7),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 12),
                                                  Container(
                                                      width: 1,
                                                      height: 10,
                                                      color: Colors.grey[300]),
                                                  const SizedBox(width: 12),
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
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 24),
                                        Container(
                                          width: 160,
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                'Unit Price',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.textGray,
                                                  letterSpacing: 0.5,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              _buildDialogField(
                                                controller: controller,
                                                label: '',
                                                icon: Icons.currency_rupee,
                                                isNumber: true,
                                                isCompact: true,
                                              ),
                                            ],
                                          ),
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
                              discount:
                                  double.tryParse(discountController.text) ??
                                      0.0,
                              taxPercent:
                                  double.tryParse(taxPercentController.text) ??
                                      10.0,
                              customPrices: priceControllers
                                  .map((c) => double.tryParse(c.text) ?? 0.0)
                                  .toList(),
                              accountNo: accountNoController.text,
                              accountName: accountNameController.text,
                              branchName: branchNameController.text,
                              customerGst: customerGstController.text.isEmpty
                                  ? null
                                  : customerGstController.text,
                              placeOfSupply: placeOfSupplyController.text,
                              validity: validityController.text,
                              paymentTerms: paymentTermsController.text,
                              declaration: declarationController.text,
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
                              discount:
                                  double.tryParse(discountController.text) ??
                                      0.0,
                              taxPercent:
                                  double.tryParse(taxPercentController.text) ??
                                      10.0,
                              customPrices: priceControllers
                                  .map((c) => double.tryParse(c.text) ?? 0.0)
                                  .toList(),
                              accountNo: accountNoController.text,
                              accountName: accountNameController.text,
                              branchName: branchNameController.text,
                              customerGst: customerGstController.text.isEmpty
                                  ? null
                                  : customerGstController.text,
                              placeOfSupply: placeOfSupplyController.text,
                              validity: validityController.text,
                              paymentTerms: paymentTermsController.text,
                              declaration: declarationController.text,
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
                              discount:
                                  double.tryParse(discountController.text) ??
                                      0.0,
                              taxPercent:
                                  double.tryParse(taxPercentController.text) ??
                                      10.0,
                              customPrices: priceControllers
                                  .map((c) => double.tryParse(c.text) ?? 0.0)
                                  .toList(),
                              accountNo: accountNoController.text,
                              accountName: accountNameController.text,
                              branchName: branchNameController.text,
                              customerGst: customerGstController.text.isEmpty
                                  ? null
                                  : customerGstController.text,
                              placeOfSupply: placeOfSupplyController.text,
                              validity: validityController.text,
                              paymentTerms: paymentTermsController.text,
                              declaration: declarationController.text,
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
      double discount = 0.0,
      double taxPercent = 10.0,
      List<double>? customPrices,
      String? accountNo,
      String? accountName,
      String? branchName,
      String? customerGst,
      String? placeOfSupply,
      String? validity,
      String? paymentTerms,
      String? declaration}) async {
    try {
      final items = (order['items'] as List<dynamic>?) ?? [];
      double subtotal = 0;

      final pdfItems = List.generate(items.length, (index) {
        final item = items[index];
        final price = (customPrices != null && customPrices.length > index)
            ? customPrices[index]
            : (double.tryParse(item['price']?.toString() ?? '0') ?? 0.0);
        final qty = (item['quantity'] as num?)?.toInt() ?? 0;
        final itemTotal = price * qty;
        subtotal += itemTotal;

        return {
          'name': item['name'] ?? 'Product',
          'description': 'Product ID: ${item['productId'] ?? 'N/A'}',
          'price': price.toStringAsFixed(2),
          'qty': qty,
          'total': itemTotal.toStringAsFixed(2),
        };
      });

      final tax = (subtotal - discount) * (taxPercent / 100);
      final total = (subtotal - discount) + tax;

      final invoiceData = {
        'currency': '₹',
        'invoiceNumber':
            order['orderId'] ?? 'ORD-${DateTime.now().millisecondsSinceEpoch}',
        'date': DateFormat('MMM dd, yyyy').format(DateTime.parse(
                order['createdAt'] ?? DateTime.now().toIso8601String())
            .toLocal()),
        'customerName': name ?? order['customerName'] ?? 'Guest',
        'customerTitle': designation ?? 'Managing Director',
        'customerEmail': email ?? 'customer@email.com',
        'customerPhone': phone ?? '+91 00000 00000',
        'supplierName': 'Fixxev Techno Pvt Ltd',
        'supplierEmail': 'sales@fixxev.in',
        'supplierPhone': '+91 9311081137',
        'items': pdfItems,
        'subtotal': subtotal.toStringAsFixed(2),
        'discount': discount.toStringAsFixed(2),
        'tax': tax.toStringAsFixed(2),
        'taxLabel': 'Tax (${taxPercent.toStringAsFixed(0)}%):',
        'totalAmount': total.toStringAsFixed(2),
        'accountNo': accountNo,
        'accountName': accountName,
        'branchName': branchName,
        'customerGst': customerGst,
        'placeOfSupply': placeOfSupply,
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
                    _OrderStatsRow(orders: _orders),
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
    final filters = [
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
                                  color:
                                      AppColors.primary.withValues(alpha: 0.3),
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
                                  ? Colors.white.withValues(alpha: 0.25)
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: const Row(
        children: [
          Icon(Icons.calendar_today, size: 16, color: AppColors.textGray),
          SizedBox(width: 8),
          Text(
            'Jan 1, 2026 - Jan 13, 2026',
            style: TextStyle(fontSize: 13, color: AppColors.textBlack),
          ),
          SizedBox(width: 8),
          Icon(Icons.keyboard_arrow_down, size: 16, color: AppColors.textGray),
        ],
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
                _selectedFilter == 'All'
                    ? 'All Orders'
                    : '$_selectedFilter Orders',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${orders.length}',
                  style: TextStyle(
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
        hoverColor: AppColors.primary.withValues(alpha: 0.04),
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
                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                      child: Text(
                        customer.isNotEmpty ? customer[0].toUpperCase() : '?',
                        style: TextStyle(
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

  void _showCreateOrderDialog() {
    List<Map<String, dynamic>> selectedItems = [];
    final customerNameController = TextEditingController();
    final customerPhoneController = TextEditingController();
    final searchController = TextEditingController();
    List<dynamic> searchResults = [];
    bool isSearching = false;
    String selectedSource = 'Offline';
    String? selectedCategoryId;
    bool isFetchingInitial = true;
    final categoryScrollController = ScrollController();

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
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 20),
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
                                                    fontWeight: FontWeight.w500,
                                                    fontSize: 13,
                                                    color: AppColors.textGray)),
                                            const SizedBox(height: 8),
                                            DropdownButtonFormField<String>(
                                              value: selectedSource,
                                              items: [
                                                'Offline',
                                                'Franchise',
                                                'Warehouse'
                                              ]
                                                  .map((s) => DropdownMenuItem(
                                                      value: s, child: Text(s)))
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
                                                    const EdgeInsets.symmetric(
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
                                      setStateDialog(() => isSearching = true);
                                      try {
                                        final results =
                                            await _apiService.getProducts(
                                                search: val,
                                                categoryId: selectedCategoryId,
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
                                                padding: const EdgeInsets.only(
                                                    right: 8),
                                                child: ChoiceChip(
                                                  label: const Text('All'),
                                                  selected:
                                                      selectedCategoryId ==
                                                          null,
                                                  onSelected: (selected) async {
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
                                                                    search:
                                                                        searchController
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
                                                    label:
                                                        Text(cat['name'] ?? ''),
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
                                  Expanded(
                                    child: searchResults.isEmpty
                                        ? Center(
                                            child: Text(
                                              searchController.text.isEmpty
                                                  ? 'Search for products to add'
                                                  : 'No products found',
                                              style: const TextStyle(
                                                  color: Colors.grey),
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
                                              return _buildSearchResultCard(p,
                                                  () {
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
                                                return Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                          bottom: 12),
                                                  child: Row(
                                                    children: [
                                                      ClipRRect(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(8),
                                                        child: Image.network(
                                                          item['image'] ??
                                                              'https://via.placeholder.com/50',
                                                          width: 50,
                                                          height: 50,
                                                          fit: BoxFit.cover,
                                                          errorBuilder: (c, e,
                                                                  s) =>
                                                              const Icon(Icons
                                                                  .inventory_2),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 12),
                                                      Expanded(
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Text(item['name'],
                                                                style: const TextStyle(
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold),
                                                                maxLines: 1,
                                                                overflow:
                                                                    TextOverflow
                                                                        .ellipsis),
                                                            Text(
                                                                '₹${(item['price'] as num).toDouble().toStringAsFixed(2)}',
                                                                style: const TextStyle(
                                                                    color: Colors
                                                                        .grey,
                                                                    fontSize:
                                                                        12)),
                                                          ],
                                                        ),
                                                      ),
                                                      Row(
                                                        children: [
                                                          IconButton(
                                                            onPressed: () =>
                                                                setStateDialog(
                                                                    () {
                                                              if (item[
                                                                      'quantity'] >
                                                                  1) {
                                                                item['quantity'] -=
                                                                    1;
                                                              } else {
                                                                selectedItems
                                                                    .removeAt(
                                                                        index);
                                                              }
                                                            }),
                                                            icon: const Icon(
                                                                Icons
                                                                    .remove_circle_outline,
                                                                size: 20),
                                                          ),
                                                          Text(
                                                              '${item['quantity']}',
                                                              style: const TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold)),
                                                          IconButton(
                                                            onPressed: () =>
                                                                setStateDialog(
                                                                    () => item[
                                                                        'quantity'] += 1),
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
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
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
                                                customerNameController
                                                    .text.isEmpty ||
                                                customerPhoneController
                                                        .text.length !=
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
                                                    'items': selectedItems,
                                                    'totalAmount': total,
                                                    'source': selectedSource,
                                                    'status': 'Processing',
                                                    'paymentStatus': 'Paid',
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
                                                                      .withValues(
                                                                          alpha:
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
            color: color.withValues(alpha: 0.08),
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
            color: color.withValues(alpha: 0.1),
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
  const _OrderStatsRow({required this.orders});

  @override
  Widget build(BuildContext context) {
    final total = orders.length;
    final processing = orders
        .where((o) => o['status'] == 'Processing' || o['status'] == 'Pending')
        .length;
    final shipped = orders
        .where((o) => o['status'] == 'Shipped' || o['status'] == 'Completed')
        .length;
    final cancelled = orders.where((o) => o['status'] == 'Cancelled').length;

    return LayoutBuilder(
      builder: (context, constraints) {
        int crossAxisCount = 4;
        if (constraints.maxWidth < 600) {
          crossAxisCount = 1;
        } else if (constraints.maxWidth < 1100) {
          crossAxisCount = 2;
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
            ),
            _StatBox(
              label: 'Processing',
              value: processing.toString(),
              icon: Icons.sync,
              color: Colors.orange,
            ),
            _StatBox(
              label: 'Shipped',
              value: shipped.toString(),
              icon: Icons.local_shipping,
              color: AppColors.secondary,
            ),
            _StatBox(
              label: 'Cancelled',
              value: cancelled.toString(),
              icon: Icons.cancel,
              color: Colors.red,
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
  const _StatBox({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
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
        color: color.withValues(alpha: 0.1),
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
