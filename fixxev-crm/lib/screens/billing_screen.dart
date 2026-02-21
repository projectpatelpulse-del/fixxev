import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';
import '../services/pdf_service.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  final ApiService _apiService = ApiService();
  final PdfService _pdfService = PdfService();
  List<dynamic> _invoices = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchBilling();
  }

  Future<void> _fetchBilling() async {
    try {
      final billing = await _apiService.getBilling();
      if (mounted) {
        setState(() {
          _invoices = billing;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching billing: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return 'N/A';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('MMM dd, yyyy').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  Future<void> _showDownloadDialog(dynamic data) async {
    final nameController = TextEditingController(text: data['customer'] ?? '');
    final emailController = TextEditingController(text: 'customer@email.com');
    final phoneController = TextEditingController(text: '+91 00000 00000');
    final discountController = TextEditingController(text: '0');
    final designationController =
        TextEditingController(text: 'Managing Director');
    final taxPercentController = TextEditingController(text: '10');
    final accountNoController = TextEditingController(text: '1234 5678 910');
    final accountNameController = TextEditingController(text: 'Jhone Doe.');
    final branchNameController = TextEditingController(text: 'XYZ');

    final subtotalValue =
        double.tryParse(data['amount']?.toString() ?? '0') ?? 0.0;
    final priceController =
        TextEditingController(text: subtotalValue.toStringAsFixed(2));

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
                      const Text(
                        'Invoice Details',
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
                        const SizedBox(height: 16),
                        _buildDialogField(
                          controller: priceController,
                          label: 'Service Price',
                          icon: Icons.currency_rupee,
                          isNumber: true,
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
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _downloadPdf(
                            data,
                            name: nameController.text,
                            designation: designationController.text,
                            email: emailController.text,
                            phone: phoneController.text,
                            discount:
                                double.tryParse(discountController.text) ?? 0.0,
                            taxPercent:
                                double.tryParse(taxPercentController.text) ??
                                    10.0,
                            customPrice:
                                double.tryParse(priceController.text) ?? 0.0,
                            accountNo: accountNoController.text,
                            accountName: accountNameController.text,
                            branchName: branchNameController.text,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 28, vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        icon: const Icon(Icons.download_rounded, size: 20),
                        label: const Text('Download Invoice',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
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

  Future<void> _downloadPdf(dynamic data,
      {String? name,
      String? designation,
      String? email,
      String? phone,
      double discount = 0.0,
      double taxPercent = 10.0,
      double? customPrice,
      String? accountNo,
      String? accountName,
      String? branchName}) async {
    try {
      final subtotal = customPrice ??
          (double.tryParse(data['amount']?.toString() ?? '0') ?? 0.0);
      final tax = (subtotal - discount) * (taxPercent / 100);
      final total = (subtotal - discount) + tax;

      // Mock data matching the design template
      final invoiceData = {
        'currency': '₹',
        'invoiceNumber':
            data['invoiceNumber'] ?? '#${100000 + (data['id'] ?? 0)}',
        'date': _formatDate(data['date']),
        'customerName': name ?? data['customer'] ?? 'Unknown Customer',
        'customerTitle': designation ?? 'Managing Director',
        'customerEmail': email ?? 'customer@example.com',
        'customerPhone': phone ?? '+91 00000 00000',
        'supplierName': 'Fixxev Ltd.',
        'supplierEmail': 'sales@fixxev.in',
        'supplierPhone': '+91 9311081137',
        'items': [
          {
            'name': 'Service Item 1',
            'description': 'Description for the first item in the list.',
            'price': subtotal.toStringAsFixed(2),
            'qty': 1,
            'total': subtotal.toStringAsFixed(2),
          },
        ],
        'subtotal': subtotal.toStringAsFixed(2),
        'discount': discount.toStringAsFixed(2),
        'tax': tax.toStringAsFixed(2),
        'taxLabel': 'Tax (${taxPercent.toStringAsFixed(0)}%):',
        'totalAmount': total.toStringAsFixed(2),
        'accountNo': accountNo,
        'accountName': accountName,
        'branchName': branchName,
      };

      final pdfBytes = await _pdfService.generatePurchaseInvoice(invoiceData);
      await Printing.layoutPdf(
        onLayout: (format) async => pdfBytes,
        name: 'Invoice-${invoiceData['invoiceNumber']}.pdf',
      );
    } catch (e) {
      debugPrint('Error generating PDF: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to generate PDF: $e'),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);

    return Scaffold(
      drawer: !isDesktop
          ? const Drawer(child: Sidebar(activePage: 'Billing', isDrawer: true))
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop)
            const SizedBox(width: 250, child: Sidebar(activePage: 'Billing')),
          Expanded(
            child: Container(
              color: AppColors.mainBackground,
              child: SingleChildScrollView(
                padding: EdgeInsets.all(isMobile ? 16 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DashboardHeader(),
                    const SizedBox(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Billing & Invoices',
                          style: isMobile
                              ? Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.bold)
                              : Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        ElevatedButton.icon(
                          onPressed: () {},
                          icon: const Icon(Icons.download, color: Colors.white),
                          label: const Text('Export All',
                              style: TextStyle(color: Colors.white)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        int crossAxisCount = 3;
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
                          children: const [
                            _BillingStat(
                              title: 'Total Revenue',
                              value: '\$1,000,000',
                              change: '+12%',
                              isPositive: true,
                            ),
                            _BillingStat(
                              title: 'Outstanding',
                              value: '\$45,200',
                              change: '-4%',
                              isPositive: false,
                            ),
                            _BillingStat(
                              title: 'Paid Invoices',
                              value: '1,284',
                              change: '+8%',
                              isPositive: true,
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 32),
                    _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : _buildInvoicesTable(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInvoicesTable() {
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
          const Text(
            'Recent Invoices',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 20),
          _invoices.isEmpty
              ? const Text('No invoices found')
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: 800, // Minimum width for the table
                    child: Table(
                      columnWidths: const {
                        0: FixedColumnWidth(100),
                        1: FlexColumnWidth(2),
                        2: FlexColumnWidth(1.5),
                        3: FlexColumnWidth(1.5),
                        4: FixedColumnWidth(100),
                      },
                      children: [
                        _buildTableHeader(),
                        ..._invoices.map((data) => _buildInvoiceRow(data)),
                      ],
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  TableRow _buildTableHeader() {
    return const TableRow(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('Invoice #',
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.textGray)),
        ),
        Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('Client/Supplier',
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.textGray)),
        ),
        Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('Date',
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.textGray)),
        ),
        Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('Amount',
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.textGray)),
        ),
        Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('Action',
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.textGray)),
        ),
      ],
    );
  }

  TableRow _buildInvoiceRow(dynamic data) {
    return TableRow(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey[50]!)),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text(
            data['invoiceNumber'] ?? 'N/A',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text(data['customer'] ?? 'Unknown'),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text(_formatDate(data['date'])),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text('\$${data['amount']}'),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: () {},
                icon: const Icon(
                  Icons.visibility_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
              IconButton(
                onPressed: () => _showDownloadDialog(data),
                icon: const Icon(
                  Icons.download_outlined,
                  size: 20,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDialogField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isNumber = false,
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
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 18),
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
}

class _BillingStat extends StatelessWidget {
  final String title;
  final String value;
  final String change;
  final bool isPositive;
  const _BillingStat({
    required this.title,
    required this.value,
    required this.change,
    required this.isPositive,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[100]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: const TextStyle(color: AppColors.textGray, fontSize: 11),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: (isPositive ? AppColors.secondary : Colors.red)
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  change,
                  style: TextStyle(
                    color: isPositive ? AppColors.secondary : Colors.red,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
