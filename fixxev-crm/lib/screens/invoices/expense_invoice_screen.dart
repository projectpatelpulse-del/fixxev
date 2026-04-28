import 'package:flutter/material.dart';
import '../../widgets/sidebar.dart';
import '../../widgets/dashboard_header.dart';
import '../../widgets/responsive.dart';
import '../../constants/colors.dart';
import '../../widgets/invoice_dialogs.dart';
import '../../services/api_service.dart';
import '../../services/pdf_service.dart';
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

class ExpenseInvoiceScreen extends StatefulWidget {
  const ExpenseInvoiceScreen({super.key});

  @override
  State<ExpenseInvoiceScreen> createState() => _ExpenseInvoiceScreenState();
}

class _ExpenseInvoiceScreenState extends State<ExpenseInvoiceScreen> {
  final ApiService _apiService = ApiService();
  final PdfService _pdfService = PdfService();
  List<Map<String, dynamic>> _expenses = [];
  bool _isLoading = true;
  String _selectedFY = 'FY 2026-27';

  List<Map<String, dynamic>> get _filteredExpenses {
    return _expenses.where((exp) {
      if (exp['date'] == null) return false;
      try {
        final date = DateTime.parse(exp['date'].toString());
        if (_selectedFY == 'FY 2024-25') {
          return date.isAfter(DateTime(2024, 3, 31, 23, 59, 59)) &&
                 date.isBefore(DateTime(2025, 4, 1));
        } else if (_selectedFY == 'FY 2025-26') {
          return date.isAfter(DateTime(2025, 3, 31, 23, 59, 59)) &&
                 date.isBefore(DateTime(2026, 4, 1));
        } else if (_selectedFY == 'FY 2026-27') {
          return date.isAfter(DateTime(2026, 3, 31, 23, 59, 59)) &&
                 date.isBefore(DateTime(2027, 4, 1));
        }
      } catch (_) {}
      return true;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _fetchExpenses();
  }

  Future<void> _fetchExpenses() async {
    try {
      final data = await _apiService.getCRMInvoices(type: 'Expense');
      setState(() {
        _expenses = List<Map<String, dynamic>>.from(data);
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading expenses: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: Responsive.isMobile(context)
          ? const Sidebar(activePage: 'Expense', isDrawer: true)
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (Responsive.isDesktop(context))
            const Expanded(
              flex: 1,
              child: Sidebar(activePage: 'Expense'),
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
          'Expense',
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
                  icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF2E3192), size: 16),
                  isDense: true,
                  style: const TextStyle(color: Color(0xFF2E3192), fontWeight: FontWeight.bold, fontSize: 13),
                  items: ['FY 2024-25', 'FY 2025-26', 'FY 2026-27']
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
                InvoiceDialogs.showExpenseInvoiceDialog(
                  context: context,
                  onSave: (newExpense) async {
                    try {
                      newExpense['type'] = 'Expense';
                      await _apiService.createCRMInvoice(newExpense);
                      _fetchExpenses();
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to create expense: $e')),
                      );
                    }
                  },
                );
              },
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Add Expense', style: TextStyle(color: Colors.white)),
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
      padding: const EdgeInsets.all(16),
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
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search by vendor, expense ID...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),
          const SizedBox(width: 16),
          _buildFilterDropdown('All Category'),
          const SizedBox(width: 16),
          _buildFilterDropdown('Payment Status'),
        ],
      ),
    );
  }

  Widget _buildFilterDropdown(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Text(label, style: const TextStyle(color: AppColors.textBlack)),
          const SizedBox(width: 8),
          const Icon(Icons.keyboard_arrow_down, size: 20),
        ],
      ),
    );
  }

  Widget _buildInvoiceTable() {
    final displayedExpenses = _filteredExpenses;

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
      child: displayedExpenses.isEmpty
          ? _buildEmptyState()
          : ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: constraints.maxWidth > 1000 ? constraints.maxWidth : 1000),
                      child: DataTable(
                    headingRowColor: MaterialStateProperty.all(Colors.grey.shade50),
                    columns: const [
                      DataColumn(label: Text('Expense ID')),
                      DataColumn(label: Text('Vendor Name')),
                      DataColumn(label: Text('Category')),
                      DataColumn(label: Text('Amount')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Date')),
                      DataColumn(label: Text('Actions')),
                    ],
                    rows: displayedExpenses.map((exp) {
                      Color statusColor = AppColors.warning;
                      if (exp['paymentStatus'] == 'Paid') statusColor = AppColors.success;
                      if (exp['paymentStatus'] == 'Cancelled') statusColor = AppColors.error;

                      final dateStr = exp['date'] != null 
                        ? DateTime.parse(exp['date'].toString()).toString().split(' ')[0]
                        : 'N/A';

                      return _buildDataRow(
                        exp['invoiceId'] ?? 'N/A',
                        exp['vendorName'] ?? 'N/A',
                        exp['category'] ?? 'N/A',
                        '₹ ${exp['totalAmount']?.toStringAsFixed(2) ?? '0.00'}',
                        exp['paymentStatus'] ?? 'Pending',
                        dateStr,
                        statusColor,
                        exp,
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
          Icon(Icons.request_quote_outlined, size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          const Text(
            'No Expenses Found',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black54),
          ),
          const SizedBox(height: 8),
          Text(
            'There are no expense records available for $_selectedFY.',
            style: const TextStyle(fontSize: 14, color: Colors.grey),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              InvoiceDialogs.showExpenseInvoiceDialog(
                context: context,
                onSave: (newExpense) async {
                  try {
                    newExpense['type'] = 'Expense';
                    await _apiService.createCRMInvoice(newExpense);
                    _fetchExpenses();
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Failed to create expense: $e')),
                    );
                  }
                },
              );
            },
            icon: const Icon(Icons.add, color: Colors.white, size: 16),
            label: const Text('Add Expense', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }

  DataRow _buildDataRow(
    String id,
    String vendor,
    String category,
    String amount,
    String status,
    String date,
    Color statusColor,
    Map<String, dynamic> expense,
  ) {
    return DataRow(cells: [
      DataCell(Text(id, style: const TextStyle(fontWeight: FontWeight.bold))),
      DataCell(Text(vendor)),
      DataCell(Text(category)),
      DataCell(Text(amount)),
      DataCell(_buildStatusBadge(status, statusColor)),
      DataCell(Text(date)),
      DataCell(Row(
        children: [
          IconButton(
            icon: const Icon(Icons.visibility_outlined, size: 20, color: AppColors.primary),
            tooltip: 'View Expense',
            onPressed: () => _viewExpense(expense),
          ),
          IconButton(
            icon: const Icon(Icons.file_download_outlined, size: 20, color: Colors.teal),
            tooltip: 'Download Expense PDF',
            onPressed: () => _downloadExpensePdf(expense),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20, color: Colors.blue),
            tooltip: 'Edit Expense',
            onPressed: () {
              InvoiceDialogs.showExpenseInvoiceDialog(
                context: context,
                invoice: expense,
                onSave: (updatedExp) async {
                  try {
                    await _apiService.updateCRMInvoice(expense['_id'], updatedExp);
                    _fetchExpenses();
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Failed to update expense: $e')),
                    );
                  }
                },
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.error),
            tooltip: 'Delete Expense',
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Confirm Delete'),
                  content: const Text('Are you sure you want to delete this expense?'),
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
                  await _apiService.deleteCRMInvoice(expense['_id']);
                  _fetchExpenses();
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to delete expense: $e')),
                  );
                }
              }
            },
          ),
        ],
      )),
    ]);
  }

  Widget _buildStatusBadge(String status, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        status,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold),
      ),
    );
  }

  void _viewExpense(Map<String, dynamic> expense) {
    InvoiceDialogs.showExpenseInvoiceDialog(
      context: context,
      invoice: expense,
      isViewOnly: true,
      onSave: (_) {},
    );
  }

  Future<void> _downloadExpensePdf(Map<String, dynamic> expense) async {
    try {
      final totalAmount = double.tryParse(expense['totalAmount']?.toString() ?? '0') ?? 0.0;
      final mappedExpense = {
        'invoiceNumber': expense['invoiceId'] ?? expense['referenceId'] ?? 'N/A',
        'invoiceDate': expense['date'] != null
            ? DateFormat('dd-MM-yyyy').format(DateTime.parse(expense['date'].toString()))
            : DateFormat('dd-MM-yyyy').format(DateTime.now()),
        'invoiceTime': expense['date'] != null
            ? DateFormat('hh:mm a').format(DateTime.parse(expense['date'].toString()))
            : DateFormat('hh:mm a').format(DateTime.now()),
        'customerName': expense['vendorName'] ?? 'Expense Vendor',
        'customerAddress': expense['category'] ?? expense['notes'] ?? '',
        'customerPhone': '',
        'customerGst': expense['gstNumber'] ?? '-',
        'customerState': '',
        'supplierName': 'Fixxev technologies Pvt Ltd',
        'supplierEmail': 'Sales@fixxev.in',
        'supplierPhone': '9311081137',
        'items': [
          {
            'name': expense['category'] ?? 'Expense',
            'hsn': '-',
            'qty': 1,
            'price': totalAmount,
            'total': totalAmount,
            'taxRate': 0,
            'taxType': 'GST',
          }
        ],
        'subtotal': totalAmount,
        'discountPercentage': '0.00',
        'tax': 0.0,
        'taxLabel': 'Total Tax:',
        'totalAmount': totalAmount,
        'dueAmount': expense['paymentStatus'] == 'Paid' ? 0.0 : totalAmount,
        'placeOfSupply': '',
        'notes': expense['notes'] ?? '',
      };

      final pdfBytes = await _pdfService.generatePurchaseInvoice(
        mappedExpense,
        title: 'EXPENSE',
      );
      await Printing.layoutPdf(
        onLayout: (format) async => pdfBytes,
        name: 'EXPENSE-${mappedExpense['invoiceNumber']}.pdf',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to download expense PDF: $e')),
      );
    }
  }
}
