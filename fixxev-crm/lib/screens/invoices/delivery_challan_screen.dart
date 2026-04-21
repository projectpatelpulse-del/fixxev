import 'package:flutter/material.dart';
import '../../widgets/sidebar.dart';
import '../../widgets/dashboard_header.dart';
import '../../widgets/responsive.dart';
import '../../constants/colors.dart';
import '../../services/api_service.dart';
import '../../services/pdf_service.dart';
import 'package:printing/printing.dart';
import 'add_delivery_challan_screen.dart';

class DeliveryChallanScreen extends StatefulWidget {
  const DeliveryChallanScreen({super.key});

  @override
  State<DeliveryChallanScreen> createState() => _DeliveryChallanScreenState();
}

class _DeliveryChallanScreenState extends State<DeliveryChallanScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _customerController = TextEditingController();
  final TextEditingController _challanNoController = TextEditingController();
  final TextEditingController _startDateController = TextEditingController();
  final TextEditingController _endDateController = TextEditingController();
  List<Map<String, dynamic>> _challans = [];
  bool _isLoading = true;
  String? _statusFilter;
  late String _selectedFY;

  List<Map<String, dynamic>> get _filteredChallans {
    return _challans.where((ch) {
      if (ch['date'] == null) return false;
      try {
        final date = DateTime.parse(ch['date'].toString());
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

  @override
  void initState() {
    super.initState();
    _selectedFY = _getFinancialYear(DateTime.now());
    _fetchChallans();
  }

  String _getFinancialYear(DateTime date) {
    final int startYear = date.month >= 4 ? date.year : date.year - 1;
    final int endYear = startYear + 1;
    return 'FY $startYear-${endYear.toString().substring(2)}';
  }

  List<String> _financialYearsFromData() {
    final years = <String>{'FY 2024-25', 'FY 2025-26', _getFinancialYear(DateTime.now())};
    for (final ch in _challans) {
      final raw = ch['date'];
      if (raw == null) continue;
      try {
        years.add(_getFinancialYear(DateTime.parse(raw.toString())));
      } catch (_) {}
    }
    final sorted = years.toList()
      ..sort((a, b) {
        final aStart = int.tryParse(a.replaceAll('FY ', '').split('-').first) ?? 0;
        final bStart = int.tryParse(b.replaceAll('FY ', '').split('-').first) ?? 0;
        return bStart.compareTo(aStart);
      });
    return sorted;
  }

  @override
  void dispose() {
    _customerController.dispose();
    _challanNoController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    super.dispose();
  }

  Future<void> _fetchChallans() async {
    setState(() => _isLoading = true);
    try {
      final data = await _apiService.getCRMInvoices(
        type: 'Delivery Challan',
        customerName: _customerController.text,
        invoiceId: _challanNoController.text,
        status: _statusFilter,
        startDate: _startDateController.text,
        endDate: _endDateController.text,
      );
      setState(() {
        _challans = List<Map<String, dynamic>>.from(data);
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading challans: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: Responsive.isMobile(context)
          ? const Sidebar(activePage: 'Delivery Challan', isDrawer: true)
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (Responsive.isDesktop(context))
            const Expanded(
              flex: 1,
              child: Sidebar(activePage: 'Delivery Challan'),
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
                              _buildChallanTable(),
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
          'Delivery Challan',
          style: TextStyle(
            fontSize: 20,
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
                  items: _financialYearsFromData()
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
                showDialog(
                  context: context,
                  builder: (context) => const AddDeliveryChallanDialog(),
                ).then((_) => _fetchChallans());
              },
              icon: const Icon(Icons.add, color: Colors.white, size: 16),
              label: const Text('Add Delivery Challan', style: TextStyle(color: Colors.white, fontSize: 12)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E3192), // Dark blue from image
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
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
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 24,
            runSpacing: 24,
            children: [
              _buildFilterField('Customer Name', _customerController),
              _buildFilterField('Challan Number', _challanNoController),
              _buildDateField('Start Date', _startDateController),
              _buildDateField('End Date', _endDateController),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () {
                  _customerController.clear();
                  _challanNoController.clear();
                  _startDateController.clear();
                  _endDateController.clear();
                  _fetchChallans();
                },
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF2E3192),
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                ),
                child: const Text('Reset', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: _fetchChallans,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E3192),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                ),
                child: const Text('search', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterField(String label, TextEditingController controller) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 250),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.blueGrey)),
          const SizedBox(height: 10),
          SizedBox(
            height: 42,
            child: TextField(
              controller: controller,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Color(0xFF2E3192), width: 1.5),
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateField(String label, TextEditingController controller) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 250),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.blueGrey)),
          const SizedBox(height: 10),
          SizedBox(
            height: 42,
            child: TextField(
              controller: controller,
              readOnly: true,
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (date != null) {
                  controller.text = '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';
                }
              },
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                suffixIcon: const Icon(Icons.calendar_month_outlined, size: 20, color: Color(0xFF2E3192)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Color(0xFF2E3192), width: 1.5),
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
            ),
          ),
        ],
      ),
    );
  }



  Widget _buildChallanTable() {
    final displayedChallans = _filteredChallans;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: displayedChallans.isEmpty
          ? _buildEmptyState()
          : Column(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minWidth: constraints.maxWidth),
                        child: DataTable(
                          headingRowColor: MaterialStateProperty.all(Colors.grey.shade50),
                          columnSpacing: 24,
                          horizontalMargin: 24,
                          columns: const [
                            DataColumn(label: Text('S.No.', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('CHALLAN. NO.', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('NAME', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('DATE', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('TOTAL', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('PAID', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('BALANCE', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('STATUS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('ACTIONS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                          ],
                          rows: displayedChallans.asMap().entries.map((entry) {
                            int index = entry.key;
                            Map<String, dynamic> ch = entry.value;
                            
                            Color statusColor = AppColors.warning;
                            if (ch['status'] == 'Delivered' || ch['status'] == 'Paid') statusColor = AppColors.success;
                            if (ch['status'] == 'Cancelled') statusColor = AppColors.error;

                            final dateStr = ch['date'] != null 
                              ? DateTime.parse(ch['date'].toString()).toString().split(' ')[0].split('-').reversed.join('-')
                              : 'N/A';

                            double total = (ch['totalAmount'] is num) ? (ch['totalAmount'] as num).toDouble() : 0.0;

                            return _buildDataRow(
                              (index + 1).toString(),
                              ch['invoiceId'] ?? 'N/A',
                              ch['customerName'] ?? ch['clientName'] ?? 'N/A',
                              dateStr,
                              '₹ ${total.toStringAsFixed(2)}',
                              '₹ 0.00',
                              '₹ ${total.toStringAsFixed(2)}',
                              ch['status'] ?? 'Pending',
                              statusColor,
                              ch,
                            );
                          }).toList(),
                        ),
                      ),
                    );
                  },
                ),
                _buildPagination(),
              ],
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
          Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          const Text(
            'No Delivery Challans Found',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black54),
          ),
          const SizedBox(height: 8),
          Text(
            'There are no delivery challans available for $_selectedFY.',
            style: const TextStyle(fontSize: 14, color: Colors.grey),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => const AddDeliveryChallanDialog(),
              ).then((_) => _fetchChallans());
            },
            icon: const Icon(Icons.add, color: Colors.white, size: 16),
            label: const Text('New Delivery Challan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E3192),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPagination() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              IconButton(onPressed: () {}, icon: const Icon(Icons.chevron_left, size: 20, color: Colors.grey)),
              const Text('Page 1 of 1', style: TextStyle(fontSize: 12, color: Colors.black54)),
              IconButton(onPressed: () {}, icon: const Icon(Icons.chevron_right, size: 20, color: Colors.grey)),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(4),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: 10,
                items: [10, 20, 50].map((i) => DropdownMenuItem(value: i, child: Text(i.toString(), style: const TextStyle(fontSize: 12)))).toList(),
                onChanged: (_) {},
              ),
            ),
          ),
        ],
      ),
    );
  }

  DataRow _buildDataRow(
    String srNo,
    String id,
    String name,
    String date,
    String total,
    String paid,
    String balance,
    String status,
    Color statusColor,
    Map<String, dynamic> challan,
  ) {
    return DataRow(cells: [
      DataCell(Text(srNo)),
      DataCell(Text(id, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
      DataCell(Text(name, style: const TextStyle(fontSize: 13))),
      DataCell(Text(date, style: const TextStyle(fontSize: 13))),
      DataCell(Text(total, style: const TextStyle(fontSize: 13))),
      DataCell(Text(paid, style: const TextStyle(fontSize: 13))),
      DataCell(Text(balance, style: const TextStyle(fontSize: 13))),
      DataCell(_buildStatusBadge(status, statusColor)),
      DataCell(Row(
        children: [
          IconButton(
            icon: const Icon(Icons.print_outlined, size: 20, color: Color(0xFF2E3192)),
            onPressed: () async {
              try {
                final pdfBytes = await PdfService().generateDeliveryChallan(challan);
                await Printing.layoutPdf(onLayout: (format) => pdfBytes);
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20, color: Colors.blue),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AddDeliveryChallanDialog(challan: challan),
              ).then((_) => _fetchChallans());
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.error),
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Confirm Delete'),
                  content: const Text('Are you sure you want to delete this challan?'),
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
                  await _apiService.deleteCRMInvoice(challan['_id']);
                  _fetchChallans();
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to delete challan: $e')),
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
}
