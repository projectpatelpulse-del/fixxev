import 'package:flutter/material.dart';
import '../../widgets/sidebar.dart';
import '../../widgets/dashboard_header.dart';
import '../../widgets/responsive.dart';
import '../../constants/colors.dart';
import '../../widgets/invoice_dialogs.dart';
import '../../widgets/bill_of_supply_dialog.dart';
import '../../services/pdf_service.dart';
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import 'add_delivery_challan_screen.dart';

class SalesInvoiceScreen extends StatefulWidget {
  const SalesInvoiceScreen({super.key});

  @override
  State<SalesInvoiceScreen> createState() => _SalesInvoiceScreenState();
}

class _SalesInvoiceScreenState extends State<SalesInvoiceScreen> {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> _invoices = [];
  bool _isLoading = true;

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
                  value: 'FY 2025-26',
                  icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF2E3192), size: 16),
                  isDense: true,
                  style: const TextStyle(color: Color(0xFF2E3192), fontWeight: FontWeight.bold, fontSize: 13),
                  items: ['FY 2024-25', 'FY 2025-26']
                      .map((fy) => DropdownMenuItem(value: fy, child: Text(fy)))
                      .toList(),
                  onChanged: (v) {},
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
                      _fetchInvoices();
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to create invoice: $e')),
                      );
                    }
                  },
                );
              },
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Add Sales Invoice', style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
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
                child: _buildFilterField('Customer', 'Search by customer name...', _customerSearchController),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: _buildFilterField('Invoice Number', 'Search by invoice number...', _invoiceSearchController),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildFilterField('Start Date', 'DD-MM-YYYY', _startDateController),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildFilterField('End Date', 'DD-MM-YYYY', _endDateController),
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
                    const Text('Status', style: TextStyle(fontSize: 12, color: Colors.grey)),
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
                          hint: const Text('--select--', style: TextStyle(fontSize: 13)),
                          isExpanded: true,
                          style: const TextStyle(fontSize: 13, color: Colors.black),
                          items: ['Payment Received', 'Pending', 'Processing', 'Shipped', 'Completed', 'Cancelled']
                              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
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
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Search', style: TextStyle(color: Colors.white)),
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
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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

  Widget _buildFilterField(String label, String hint, TextEditingController controller) {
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
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: DataTable(
          headingRowColor: MaterialStateProperty.all(Colors.grey.shade50),
          horizontalMargin: 20,
          columnSpacing: 20,
          headingTextStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87, fontSize: 13),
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
          rows: _invoices.asMap().entries.map((entry) {
            int index = entry.key;
            Map<String, dynamic> inv = entry.value;
            
            Color statusColor = AppColors.warning;
            if (inv['status'] == 'Paid' || inv['status'] == 'Completed') statusColor = AppColors.success;
            if (inv['status'] == 'Cancelled') statusColor = AppColors.error;

            final dateStr = inv['date'] != null 
              ? DateTime.parse(inv['date'].toString()).toString().split(' ')[0].split('-').reversed.join('-')
              : 'N/A';

            double total = (inv['totalAmount'] is num) ? (inv['totalAmount'] as num).toDouble() : 0.0;

            return _buildDataRow(
              (index + 1).toString(),
              inv['displayInvoiceNo'] ?? inv['invoiceId'] ?? 'N/A',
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
      DataCell(Text(status, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold))),
      DataCell(Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // View
          IconButton(
            icon: const Icon(Icons.visibility_outlined, size: 18, color: AppColors.primary),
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
            icon: const Icon(Icons.receipt_long_outlined, size: 18, color: Colors.teal),
            tooltip: 'Download Invoice PDF',
            onPressed: () => _downloadInvoicePdf(invoice),
          ),
          // Generate Bill of Supply
          IconButton(
            icon: const Icon(Icons.description_outlined, size: 18, color: Colors.deepPurple),
            tooltip: 'Generate Bill of Supply',
            onPressed: () => _generateBillOfSupply(invoice),
          ),
          // Generate Delivery Challan
          IconButton(
            icon: const Icon(Icons.local_shipping_outlined, size: 18, color: Color(0xFFFFA500)),
            tooltip: 'Generate Delivery Challan',
            onPressed: () => _generateDeliveryChallan(invoice),
          ),
          // Edit
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 18, color: Colors.blue),
            tooltip: 'Edit',
            onPressed: () {
              if (invoice['isOrder'] == true) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Regular orders must be edited in the Orders section.')),
                );
                return;
              }
              InvoiceDialogs.showSalesInvoiceDialog(
                context: context,
                invoice: invoice,
                onSave: (updatedInv) async {
                  try {
                    await _apiService.updateCRMInvoice(invoice['_id'], updatedInv);
                    _fetchInvoices();
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Failed to update invoice: $e')),
                    );
                  }
                },
              );
            },
          ),
          // Delete
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
            tooltip: 'Delete',
            onPressed: () async {
              if (invoice['isOrder'] == true) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Cannot delete regular orders from here. Please go to Orders section.')),
                );
                return;
              }
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Confirm Delete'),
                  content: const Text('Are you sure you want to delete this invoice?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Delete', style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                try {
                  await _apiService.deleteCRMInvoice(invoice['_id']);
                  _fetchInvoices();
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to delete invoice: $e')),
                  );
                }
              }
            },
          ),
        ],
      )),
    ]);
  }

  Future<void> _downloadInvoicePdf(Map<String, dynamic> invoice) async {
    if (invoice['isOrder'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Regular orders must be downloaded in the Orders section.')),
      );
      return;
    }

    try {
      final items = (invoice['items'] as List<dynamic>?) ?? [];
      double subtotal = 0;
      
      final pdfItems = items.map((item) {
        final price = double.tryParse(item['price']?.toString() ?? '0') ?? 0.0;
        final qty = (item['quantity'] as num?)?.toInt() ?? 1;
        subtotal += (price * qty);
        
        return {
          'name': item['name'] ?? 'Item',
          'description': item['description'] ?? '',
          'price': price.toStringAsFixed(2),
          'qty': qty,
          'total': (price * qty).toStringAsFixed(2),
          'taxPercent': 0.0,
          'taxType': 'GST',
          'hsn': item['hsn'] ?? '-',
        };
      }).toList();

      final totalAmount = invoice['totalAmount'] ?? subtotal;

      final invoiceData = {
        'currency': '₹',
        'invoiceNumber': invoice['displayInvoiceNo'] ?? invoice['invoiceId'] ?? 'N/A',
        'date': invoice['date'] != null 
            ? DateTime.parse(invoice['date'].toString()).toString().split(' ')[0].split('-').reversed.join('-')
            : DateFormat('dd-MM-yyyy').format(DateTime.now()),
        'customerName': invoice['customerName'] ?? invoice['clientName'] ?? 'Customer',
        'customerTitle': '',
        'customerAddress': invoice['billingAddress'] ?? 'No Address Provided',
        'customerState': '',
        'customerEmail': invoice['customerEmail'] ?? 'customer@email.com',
        'customerPhone': invoice['customerPhone'] ?? '+91 0000000000',
        'supplierName': 'Fixxev technologies Pvt Ltd',
        'supplierEmail': 'Sales@fixxev.in',
        'supplierPhone': '9311081137',
        'items': pdfItems,
        'subtotal': subtotal.toStringAsFixed(2),
        'discountPercentage': '0.00',
        'tax': '0.00',
        'taxLabel': 'Total Tax:',
        'totalAmount': totalAmount.toString(),
        'placeOfSupply': '',
        'termsAndConditions': 'Thank you for doing business with us.',
        'notes': invoice['notes'] ?? '',
      };

      final pdfBytes = await PdfService().generatePurchaseInvoice(invoiceData, title: 'INVOICE');
      await Printing.layoutPdf(
        onLayout: (format) async => pdfBytes,
        name: 'INVOICE-${invoiceData['invoiceNumber']}.pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to generate PDF: $e')),
        );
      }
    }
  }

  void _generateBillOfSupply(Map<String, dynamic> invoice) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => BillOfSupplyDialog(
        order: invoice,
        onSave: (data) async {
          try {
            await _apiService.createBillOfSupply(data);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Bill of Supply created successfully! View it in Invoices → Bill To Supply.'),
                  backgroundColor: Colors.green,
                  duration: Duration(seconds: 4),
                ),
              );
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Failed to create Bill of Supply: $e'), backgroundColor: Colors.red),
              );
            }
          }
        },
      ),
    );
  }

  void _generateDeliveryChallan(Map<String, dynamic> invoice) {
    showDialog(
      context: context,
      builder: (context) => AddDeliveryChallanDialog(order: invoice),
    ).then((saved) {
      if (saved == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Delivery Challan created successfully! View it in Invoices → Delivery Challan.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    });
  }
}

