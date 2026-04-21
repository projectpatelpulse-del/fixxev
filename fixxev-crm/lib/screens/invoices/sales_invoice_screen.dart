import 'package:flutter/material.dart';
import '../../widgets/sidebar.dart';
import '../../widgets/dashboard_header.dart';
import '../../widgets/responsive.dart';
import '../../constants/colors.dart';
import '../../widgets/invoice_dialogs.dart';
import '../../services/pdf_service.dart';
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';

class SalesInvoiceScreen extends StatefulWidget {
  const SalesInvoiceScreen({super.key});

  @override
  State<SalesInvoiceScreen> createState() => _SalesInvoiceScreenState();
}

class _SalesInvoiceScreenState extends State<SalesInvoiceScreen> {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> _invoices = [];
  bool _isLoading = true;
  String _selectedFY = 'FY 2025-26';

  List<Map<String, dynamic>> get _filteredInvoices {
    return _invoices.where((inv) {
      if (inv['date'] == null) return false;
      try {
        final date = DateTime.parse(inv['date'].toString());
        if (_selectedFY == 'FY 2024-25') {
          return date.isAfter(DateTime(2024, 3, 31, 23, 59, 59)) &&
              date.isBefore(DateTime(2025, 4, 1));
        } else if (_selectedFY == 'FY 2025-26') {
          return date.isAfter(DateTime(2025, 3, 31, 23, 59, 59)) &&
              date.isBefore(DateTime(2026, 4, 1));
        }
      } catch (_) {}
      return true;
    }).toList();
  }

  // Search controllers
  final _customerSearchController = TextEditingController();
  final _invoiceSearchController = TextEditingController();
  final _startDateController = TextEditingController();
  final _endDateController = TextEditingController();
  String? _statusSearch;

  @override
  void initState() {
    super.initState();
    _fetchInvoices();
  }

  @override
  void dispose() {
    _customerSearchController.dispose();
    _invoiceSearchController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    super.dispose();
  }

  Future<void> _fetchInvoices() async {
    setState(() => _isLoading = true);
    try {
      final data = await _apiService.getCRMInvoices(
        type: 'Sales',
        customerName: _customerSearchController.text,
        invoiceId: _invoiceSearchController.text,
        startDate: _startDateController.text,
        endDate: _endDateController.text,
        status: _statusSearch,
      );
      setState(() {
        _invoices = List<Map<String, dynamic>>.from(data);
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading invoices: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: Responsive.isMobile(context)
          ? const Sidebar(activePage: 'Sales Invoice', isDrawer: true)
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (Responsive.isDesktop(context))
            const Expanded(
              flex: 1,
              child: Sidebar(activePage: 'Sales Invoice'),
            ),
          Expanded(
            flex: 5,
            child: Container(
              color: AppColors.mainBackground,
              child: Column(
                children: [
                  const DashboardHeader(),
                  Expanded(
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : SingleChildScrollView(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildPageHeader(),
                                const SizedBox(height: 24),
                                _buildFilters(),
                                const SizedBox(height: 24),
                                _buildInvoiceTable(),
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

  Widget _buildPageHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Sales Invoices',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppColors.textBlack,
          ),
        ),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFEAEBFF),
                borderRadius: BorderRadius.circular(4),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedFY,
                  icon: const Icon(Icons.keyboard_arrow_down,
                      color: Color(0xFF2E3192), size: 16),
                  isDense: true,
                  style: const TextStyle(
                      color: Color(0xFF2E3192),
                      fontWeight: FontWeight.bold,
                      fontSize: 13),
                  items: ['FY 2024-25', 'FY 2025-26']
                      .map((fy) => DropdownMenuItem(value: fy, child: Text(fy)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _selectedFY = v);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(width: 16),
            ElevatedButton.icon(
              onPressed: () {
                InvoiceDialogs.showSalesInvoiceDialog(
                  context: context,
                  onSave: (newInvoice) async {
                    try {
                      newInvoice['type'] = 'Sales';
                      await _apiService.createCRMInvoice(newInvoice);
                      if (!mounted) return;
                      _fetchInvoices();
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to create invoice: $e')),
                      );
                    }
                  },
                );
              },
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Add Sales Invoice',
                  style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _buildFilterField('Customer',
                    'Search by customer name...', _customerSearchController),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: _buildFilterField('Invoice Number',
                    'Search by invoice number...', _invoiceSearchController),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildFilterField(
                    'Start Date', 'DD-MM-YYYY', _startDateController),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildFilterField(
                    'End Date', 'DD-MM-YYYY', _endDateController),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Status',
                        style: TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 8),
                    Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _statusSearch,
                          hint: const Text('--select--',
                              style: TextStyle(fontSize: 13)),
                          isExpanded: true,
                          style: const TextStyle(
                              fontSize: 13, color: Colors.black),
                          items: [
                            'Payment Received',
                            'Pending',
                            'Processing',
                            'Shipped',
                            'Completed',
                            'Cancelled'
                          ]
                              .map((s) =>
                                  DropdownMenuItem(value: s, child: Text(s)))
                              .toList(),
                          onChanged: (v) => setState(() => _statusSearch = v),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              ElevatedButton(
                onPressed: _fetchInvoices,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: const Size(120, 40),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child:
                    const Text('Search', style: TextStyle(color: Colors.white)),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () {
                  _customerSearchController.clear();
                  _invoiceSearchController.clear();
                  _startDateController.clear();
                  _endDateController.clear();
                  setState(() => _statusSearch = null);
                  _fetchInvoices();
                },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(120, 40),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Clear'),
              ),
              const Spacer(flex: 2),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterField(
      String label, String hint, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade400),
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInvoiceTable() {
    final displayedInvoices = _filteredInvoices;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: displayedInvoices.isEmpty
          ? _buildEmptyState()
          : ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                          minWidth: constraints.maxWidth > 1000
                              ? constraints.maxWidth
                              : 1000),
                      child: DataTable(
                        headingRowColor:
                            MaterialStateProperty.all(Colors.grey.shade50),
                        horizontalMargin: 20,
                        columnSpacing: 20,
                        headingTextStyle: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                            fontSize: 13),
                        dataTextStyle: const TextStyle(fontSize: 13),
                        columns: const [
                          DataColumn(label: Text('SR. No.')),
                          DataColumn(label: Text('INVOICE NO.')),
                          DataColumn(label: Text('ORDER ID')),
                          DataColumn(label: Text('CUSTOMER')),
                          DataColumn(label: Text('DATE')),
                          DataColumn(label: Text('AMOUNT')),
                          DataColumn(label: Text('STATUS')),
                          DataColumn(label: Text('ACTIONS')),
                        ],
                        rows: displayedInvoices.asMap().entries.map((entry) {
                          int index = entry.key;
                          Map<String, dynamic> inv = entry.value;

                          Color statusColor = AppColors.warning;
                          if (inv['status'] == 'Paid' ||
                              inv['status'] == 'Completed')
                            statusColor = AppColors.success;
                          if (inv['status'] == 'Cancelled')
                            statusColor = AppColors.error;

                          final dateStr = inv['date'] != null
                              ? DateTime.parse(inv['date'].toString())
                                  .toString()
                                  .split(' ')[0]
                                  .split('-')
                                  .reversed
                                  .join('-')
                              : 'N/A';

                          double total = (inv['totalAmount'] is num)
                              ? (inv['totalAmount'] as num).toDouble()
                              : 0.0;

                          return _buildDataRow(
                            (index + 1).toString(),
                            inv['displayInvoiceNo'] ??
                                inv['invoiceId'] ??
                                'N/A',
                            inv['displayOrderId'] ?? inv['orderId'] ?? 'N/A',
                            inv['customerName'] ?? inv['clientName'] ?? 'N/A',
                            dateStr,
                            '₹ ${total.toStringAsFixed(2)}',
                            inv['status'] ?? inv['paymentStatus'] ?? 'Unpaid',
                            statusColor,
                            inv,
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt_long_outlined,
              size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          const Text(
            'No Sales Invoices Found',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black54),
          ),
          const SizedBox(height: 8),
          Text(
            'There are no sales invoices available for $_selectedFY.',
            style: const TextStyle(fontSize: 14, color: Colors.grey),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              InvoiceDialogs.showSalesInvoiceDialog(
                context: context,
                onSave: (newInvoice) async {
                  try {
                    newInvoice['type'] = 'Sales';
                    await _apiService.createCRMInvoice(newInvoice);
                    if (!mounted) return;
                    _fetchInvoices();
                  } catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Failed to create invoice: $e')),
                    );
                  }
                },
              );
            },
            icon: const Icon(Icons.add, color: Colors.white, size: 16),
            label: const Text('Add Sales Invoice',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }

  DataRow _buildDataRow(
    String srNo,
    String invoiceNo,
    String orderId,
    String customer,
    String date,
    String amount,
    String status,
    Color statusColor,
    Map<String, dynamic> invoice,
  ) {
    return DataRow(cells: [
      DataCell(Text(srNo)),
      DataCell(Text(invoiceNo)),
      DataCell(Text(orderId)),
      DataCell(Text(customer)),
      DataCell(Text(date)),
      DataCell(Text(amount)),
      DataCell(Text(status,
          style: TextStyle(color: statusColor, fontWeight: FontWeight.bold))),
      DataCell(Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // View
          IconButton(
            icon: const Icon(Icons.visibility_outlined,
                size: 18, color: AppColors.primary),
            tooltip: 'View',
            onPressed: () {
              InvoiceDialogs.showSalesInvoiceDialog(
                context: context,
                invoice: invoice,
                isViewOnly: true,
                onSave: (_) {},
              );
            },
          ),
          // Download PDF
          IconButton(
            icon: const Icon(Icons.receipt_long_outlined,
                size: 18, color: Colors.teal),
            tooltip: 'Download Invoice PDF',
            onPressed: () => _downloadInvoicePdf(invoice),
          ),
          // Edit
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 18, color: Colors.blue),
            tooltip: 'Edit',
            onPressed: () => _editInvoice(invoice),
          ),
          // Delete
          IconButton(
            icon: const Icon(Icons.delete_outline,
                size: 18, color: AppColors.error),
            tooltip: 'Delete',
            onPressed: () => _deleteInvoice(invoice),
          ),
        ],
      )),
    ]);
  }

  Future<void> _editInvoice(Map<String, dynamic> invoice) async {
    InvoiceDialogs.showSalesInvoiceDialog(
      context: context,
      invoice: invoice,
      onSave: (updatedInv) async {
        try {
          if (invoice['isOrder'] == true) {
            final orderPayload = <String, dynamic>{
              'customerName': updatedInv['customerName'],
              'customerPhone': updatedInv['customerPhone'],
              'items': List<Map<String, dynamic>>.from(
                (updatedInv['items'] as List<dynamic>? ?? const [])
                    .map((item) => Map<String, dynamic>.from(item as Map)),
              ),
              'totalAmount': updatedInv['totalAmount'],
              'status': updatedInv['status'],
              'paymentStatus': updatedInv['paymentStatus'],
              'invoiceType': 'Proforma Invoice',
              'invoiceDetails': {
                'name': updatedInv['customerName'],
                'phone': updatedInv['customerPhone'],
                'customItems': List<Map<String, dynamic>>.from(
                  (updatedInv['items'] as List<dynamic>? ?? const [])
                      .map((item) => Map<String, dynamic>.from(item as Map)),
                ),
              },
            };

            await _apiService.updateOrder(
                invoice['_id'].toString(), orderPayload);
          } else {
            await _apiService.updateCRMInvoice(
                invoice['_id'].toString(), updatedInv);
          }

          await _fetchInvoices();
        } catch (e) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to update invoice: $e')),
          );
        }
      },
    );
  }

  Future<void> _deleteInvoice(Map<String, dynamic> invoice) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: Text(
          invoice['isOrder'] == true
              ? 'Are you sure you want to delete this order invoice?'
              : 'Are you sure you want to delete this invoice?',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      if (invoice['isOrder'] == true) {
        await _apiService.deleteOrder(invoice['_id'].toString());
      } else {
        await _apiService.deleteCRMInvoice(invoice['_id'].toString());
      }
      await _fetchInvoices();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete invoice: $e')),
      );
    }
  }

  /// Builds bank / UPI lines for the PDF footer when present on the invoice.
  String? _invoiceAccountDetailsText(Map<String, dynamic> invoice) {
    final dynamic raw = invoice['accountDetails'];
    if (raw is List && raw.isNotEmpty) {
      return raw.map((e) => e.toString()).where((s) => s.isNotEmpty).join('\n');
    }
    if (raw != null && raw.toString().trim().isNotEmpty) {
      return raw.toString().trim();
    }
    final bank = invoice['bankName']?.toString().trim();
    final acct = invoice['accountNumber']?.toString().trim();
    final ifsc = invoice['ifsc']?.toString().trim();
    final parts = <String>[];
    if (bank != null && bank.isNotEmpty) parts.add('Bank Name: $bank');
    if (acct != null && acct.isNotEmpty) parts.add('Bank Account: $acct');
    if (ifsc != null && ifsc.isNotEmpty) parts.add('IFSC: $ifsc');
    if (parts.isEmpty) return null;
    return parts.join('\n');
  }

  Future<void> _downloadInvoicePdf(Map<String, dynamic> invoice) async {
    print('Downloading PDF for invoice: ${invoice['displayInvoiceNo']}');
    try {
      // 1. Extract Items robustly (check items, customItems, or empty)
      final rawItems = (invoice['items'] as List<dynamic>?) ??
          (invoice['customItems'] as List<dynamic>?) ??
          [];
      final pdfItems = rawItems.map((item) {
        final price = double.tryParse(item['price']?.toString() ?? '0') ?? 0.0;
        final qty =
            (item['quantity'] as num? ?? item['qty'] as num?)?.toInt() ?? 1;

        return {
          'name': item['name'] ??
              item['productName'] ??
              item['description'] ??
              'Item',
          'hsn': item['hsn'] ?? item['hsnCode'] ?? '-',
          'qty': qty,
          'price': price,
          'total': qty * price,
          'taxRate': item['taxRate'] ?? item['taxPercent'] ?? 18.0,
          'taxType': item['taxType'] ?? 'GST',
        };
      }).toList();

      final double subtotal =
          pdfItems.fold(0.0, (sum, item) => sum + (item['total'] as double));
      final totalAmount = double.tryParse(
              invoice['totalAmount']?.toString() ?? subtotal.toString()) ??
          subtotal;

      final paymentStatus =
          invoice['paymentStatus']?.toString().toLowerCase() ?? 'pending';
      final status = invoice['status']?.toString().toLowerCase() ?? 'pending';

      // Calculate due amount: if paid, it's 0, otherwise it's the total amount
      final bool isPaid = paymentStatus == 'paid' ||
          paymentStatus == 'payment received' ||
          paymentStatus == 'completed' ||
          status == 'completed';
      final double dueAmount = isPaid ? 0.0 : totalAmount;

      // Extract Customer Info robustly
      String customerName = invoice['customerName'] ??
          invoice['clientName'] ??
          invoice['partyName'] ??
          'Customer';

      String customerAddress = 'No Address Provided';
      if (invoice['billingAddress'] != null &&
          invoice['billingAddress'].toString().isNotEmpty) {
        if (invoice['billingAddress'] is Map) {
          final ba = invoice['billingAddress'] as Map;
          final parts = [
            ba['street'] ?? ba['line1'] ?? ba['address'],
            ba['city'],
            ba['state'],
            ba['zipCode'] ?? ba['zip'] ?? ba['pincode'],
          ].where((s) => s != null && s.toString().isNotEmpty).toList();
          if (parts.isNotEmpty) customerAddress = parts.join(', ');
        } else {
          customerAddress = invoice['billingAddress'].toString().trim();
        }
      } else if (invoice['address'] != null &&
          invoice['address'].toString().isNotEmpty) {
        customerAddress = invoice['address'].toString().trim();
      } else if (invoice['billingCity'] != null || invoice['state'] != null) {
        final parts = [
          invoice['billingAddress'],
          invoice['billingCity'],
          invoice['state'],
          invoice['billingZip'] ?? invoice['billingPincode'],
        ].where((s) => s != null && s.toString().isNotEmpty).toList();
        if (parts.isNotEmpty) customerAddress = parts.join(', ');
      }

      final invoiceData = {
        'currency': '₹',
        'invoiceNumber': invoice['displayInvoiceNo'] ??
            invoice['displayOrderId'] ??
            invoice['invoiceId'] ??
            invoice['orderId'] ??
            'N/A',
        'invoiceDate': invoice['date'] != null
            ? DateFormat('dd-MM-yyyy')
                .format(DateTime.parse(invoice['date'].toString()))
            : DateFormat('dd-MM-yyyy').format(DateTime.now()),
        'invoiceTime': invoice['date'] != null
            ? DateFormat('hh:mm a')
                .format(DateTime.parse(invoice['date'].toString()))
            : DateFormat('hh:mm a').format(DateTime.now()),
        'customerName': customerName,
        'customerTitle': '',
        'customerAddress': customerAddress,
        'billingAddress': customerAddress,
        'customerGst': invoice['gstNumber'] ??
            invoice['gstin'] ??
            invoice['customerGst'] ??
            '-',
        'customerState': invoice['state'] ??
            invoice['billingState'] ??
            '',
        'customerEmail': invoice['customerEmail'] ??
            invoice['email'] ??
            'customer@email.com',
        'customerPhone': invoice['customerPhone'] ??
            invoice['phone'] ??
            invoice['billingPhone'] ??
            '+91 0000000000',
        'supplierName': 'Fixxev technologies Pvt Ltd',
        'supplierEmail': 'Sales@fixxev.in',
        'supplierPhone': '9311081137',
        'items': pdfItems,
        'subtotal': subtotal,
        'discountPercentage': invoice['discountPercent']?.toString() ?? '0.00',
        'tax': 0.0,
        'taxLabel': 'Total Tax:',
        'totalAmount': totalAmount,
        'dueAmount': dueAmount,
        'placeOfSupply': invoice['placeOfSupply'] ?? invoice['state'] ?? '',
        'termsAndConditions': invoice['termsAndConditions']?.toString() ??
            'Thank you for doing business with us.',
        'notes': invoice['notes'] ?? '',
        'accountDetails': _invoiceAccountDetailsText(invoice),
      };

      final String pdfTitle = () {
        final t = invoice['invoiceType']?.toString().toLowerCase() ?? '';
        if (t.contains('proforma')) return 'PROFORMA INVOICE';
        return 'INVOICE';
      }();

      final pdfBytes = await PdfService()
          .generatePurchaseInvoice(invoiceData, title: pdfTitle);
      await Printing.layoutPdf(
        onLayout: (format) async => pdfBytes,
        name: '${pdfTitle.replaceAll(' ', '_')}-${invoiceData['invoiceNumber']}.pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to generate PDF: $e')),
        );
      }
    }
  }

}
