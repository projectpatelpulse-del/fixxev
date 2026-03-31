import 'package:flutter/material.dart';
import '../../widgets/sidebar.dart';
import '../../widgets/dashboard_header.dart';
import '../../widgets/responsive.dart';
import '../../constants/colors.dart';
import '../../services/api_service.dart';
import '../../services/pdf_service.dart';
import 'package:printing/printing.dart';
import '../../widgets/bill_of_supply_dialog.dart';

class BillToSupplyScreen extends StatefulWidget {
  const BillToSupplyScreen({super.key});

  @override
  State<BillToSupplyScreen> createState() => _BillToSupplyScreenState();
}

class _BillToSupplyScreenState extends State<BillToSupplyScreen> {
  final ApiService _apiService = ApiService();
  final PdfService _pdfService = PdfService();
  List<Map<String, dynamic>> _bills = [];
  bool _isLoading = true;

  // Filters
  final _partySearchCtrl = TextEditingController();
  final _billIdSearchCtrl = TextEditingController();
  final _startDateCtrl = TextEditingController();
  final _endDateCtrl = TextEditingController();
  String? _statusFilter;
  String _selectedFY = 'FY 2025-26';

  List<Map<String, dynamic>> get _filteredBills {
    return _bills.where((bill) {
      if (bill['date'] == null) return false;
      try {
        final date = DateTime.parse(bill['date'].toString());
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
    _fetchBills();
  }

  @override
  void dispose() {
    _partySearchCtrl.dispose();
    _billIdSearchCtrl.dispose();
    _startDateCtrl.dispose();
    _endDateCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchBills() async {
    setState(() => _isLoading = true);
    try {
      final data = await _apiService.getBillsOfSupply(
        partyName: _partySearchCtrl.text,
        billId: _billIdSearchCtrl.text,
        startDate: _startDateCtrl.text,
        endDate: _endDateCtrl.text,
        status: _statusFilter,
      );
      if (mounted) {
        setState(() {
          _bills = List<Map<String, dynamic>>.from(data);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading bills: $e')),
        );
      }
    }
  }

  void _openDialog({Map<String, dynamic>? bill, Map<String, dynamic>? order, bool viewOnly = false}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => BillOfSupplyDialog(
        bill: bill,
        order: order,
        isViewOnly: viewOnly,
        onSave: (data) async {
          try {
            if (bill != null && bill['_id'] != null) {
              await _apiService.updateBillOfSupply(bill['_id'], data);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Bill updated successfully'), backgroundColor: Colors.green),
                );
              }
            } else {
              await _apiService.createBillOfSupply(data);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Bill of Supply created'), backgroundColor: Colors.green),
                );
              }
            }
            _fetchBills();
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red),
              );
            }
          }
        },
      ),
    );
  }

  Future<void> _deleteBill(Map<String, dynamic> bill) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        title: const Text('Confirm Delete'),
        content: Text('Delete Bill ${bill['billId'] ?? ''}? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await _apiService.deleteBillOfSupply(bill['_id']);
        _fetchBills();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Bill deleted'), backgroundColor: Colors.green),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _downloadBill(Map<String, dynamic> bill) async {
    try {
      final totalAmount = double.tryParse(bill['totalAmount']?.toString() ?? '0') ?? 0.0;
      final status = (bill['status'] ?? '').toString().toLowerCase();
      final bool isPaid = status == 'paid' || status == 'completed' || status == 'payment received';
      final double dueAmount = isPaid ? 0.0 : totalAmount;
      
      final mappedBill = {
        ...bill,
        'dueAmount': dueAmount.toStringAsFixed(2),
        'totalAmount': totalAmount, // Pass as double
      };

      final pdfBytes = await _pdfService.generateBillOfSupply(mappedBill);
      await Printing.layoutPdf(
        onLayout: (format) async => pdfBytes,
        name: 'Bill_${bill['billId'] ?? 'Supply'}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error generating PDF: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: Responsive.isMobile(context)
          ? const Sidebar(activePage: 'Bill To Supply', isDrawer: true)
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (Responsive.isDesktop(context))
            const Expanded(flex: 1, child: Sidebar(activePage: 'Bill To Supply')),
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
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildPageHeader(),
                                const SizedBox(height: 20),
                                _buildSummaryRow(),
                                const SizedBox(height: 20),
                                _buildFilters(),
                                const SizedBox(height: 20),
                                _buildTable(),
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
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Bill of Supply',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textBlack),
            ),
            Text(
              '${_bills.length} bill(s) found',
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
          ],
        ),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFEAEBFF),
                borderRadius: BorderRadius.circular(6),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedFY,
                  icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF2E3192), size: 16),
                  isDense: true,
                  style: const TextStyle(color: Color(0xFF2E3192), fontWeight: FontWeight.bold, fontSize: 13),
                  items: ['FY 2024-25', 'FY 2025-26']
                      .map((fy) => DropdownMenuItem(value: fy, child: Text(fy)))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedFY = v!),
                ),
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed: () => _openDialog(),
              icon: const Icon(Icons.add, color: Colors.white, size: 18),
              label: const Text('+ New Bill', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                elevation: 0,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryRow() {
    // Separate actual BOS records from order entries
    final actualBills = _bills.where((b) => b['isOrder'] != true).toList();
    final orderEntries = _bills.where((b) => b['isOrder'] == true).toList();
    final total = actualBills.fold<double>(0, (s, b) => s + ((b['totalAmount'] as num?)?.toDouble() ?? 0));
    final issued = actualBills.where((b) => b['status'] == 'Issued').length;
    final paid = actualBills.where((b) => b['status'] == 'Paid').length;
    final hasBOS = orderEntries.where((b) => b['hasBOS'] == true).length;

    return Row(
      children: [
        _buildStatCard('Total Orders', '${orderEntries.length}', Icons.shopping_cart_outlined, Colors.indigo),
        const SizedBox(width: 12),
        _buildStatCard('BOS Generated', '${actualBills.length}', Icons.receipt_long_outlined, AppColors.primary),
        const SizedBox(width: 12),
        _buildStatCard('BOS Linked', '$hasBOS', Icons.link, Colors.deepPurple),
        const SizedBox(width: 12),
        _buildStatCard('Total BOS Value', '₹ ${total.toStringAsFixed(0)}', Icons.currency_rupee, Colors.green),
        const SizedBox(width: 12),
        _buildStatCard('Issued', '$issued', Icons.check_circle_outline, Colors.blue),
        const SizedBox(width: 12),
        _buildStatCard('Paid', '$paid', Icons.done_all, Colors.teal),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.2)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
                Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(flex: 2, child: _buildFilterField('Search Party / Customer', 'Name...', _partySearchCtrl)),
              const SizedBox(width: 12),
              Expanded(flex: 2, child: _buildFilterField('Search Bill ID', 'BOS/...', _billIdSearchCtrl)),
              const SizedBox(width: 12),
              Expanded(child: _buildFilterField('Start Date', 'DD-MM-YYYY', _startDateCtrl)),
              const SizedBox(width: 12),
              Expanded(child: _buildFilterField('End Date', 'DD-MM-YYYY', _endDateCtrl)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Status', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 6),
                    Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _statusFilter,
                          hint: const Text('All Statuses', style: TextStyle(fontSize: 13)),
                          isExpanded: true,
                          style: const TextStyle(fontSize: 13, color: Colors.black),
                          items: ['Draft', 'Issued', 'Paid', 'Cancelled']
                              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                              .toList(),
                          onChanged: (v) => setState(() => _statusFilter = v),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: _fetchBills,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: const Size(100, 40),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Search', style: TextStyle(color: Colors.white)),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () {
                  _partySearchCtrl.clear();
                  _billIdSearchCtrl.clear();
                  _startDateCtrl.clear();
                  _endDateCtrl.clear();
                  setState(() => _statusFilter = null);
                  _fetchBills();
                },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(80, 40),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Clear'),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _fetchBills,
                icon: const Icon(Icons.refresh, color: AppColors.primary),
                tooltip: 'Refresh',
              ),
              const Spacer(flex: 3),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterField(String label, String hint, TextEditingController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade400),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
          ),
        ),
      ],
    );
  }

  Widget _buildTable() {
    final displayedBills = _filteredBills;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: displayedBills.isEmpty
          ? _buildEmptyState()
          : LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: constraints.maxWidth),
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(Colors.grey.shade50),
                      horizontalMargin: 20,
                      columnSpacing: 15,
                      headingTextStyle: const TextStyle(fontWeight: FontWeight.w700, color: Colors.black87, fontSize: 12),
                      dataTextStyle: const TextStyle(fontSize: 13),
                      columns: const [
                        DataColumn(label: SizedBox(width: 30, child: Text('SR.'))),
                        DataColumn(label: SizedBox(width: 80, child: Text('BILL ID'))),
                        DataColumn(label: SizedBox(width: 130, child: Text('ORDER ID'))),
                        DataColumn(label: Text('PARTY / CUSTOMER')),
                        DataColumn(label: Text('GST NUMBER')),
                        DataColumn(label: Text('PLACE OF SUPPLY')),
                        DataColumn(label: SizedBox(width: 90, child: Text('AMOUNT'))),
                        DataColumn(label: SizedBox(width: 90, child: Text('DATE'))),
                        DataColumn(label: SizedBox(width: 100, child: Text('STATUS'))),
                        DataColumn(label: SizedBox(width: 120, child: Text('ACTIONS'))),
                      ],
                      rows: displayedBills.asMap().entries.map((entry) => _buildRow(entry.key, entry.value)).toList(),
                    ),
                  ),
                );
              },
            ),
    );
  }

  DataRow _buildRow(int index, Map<String, dynamic> bill) {
    final isOrder = bill['isOrder'] == true;
    final hasBOS = bill['hasBOS'] == true;

    final dateStr = bill['date'] != null
        ? (() {
            try {
              final d = DateTime.parse(bill['date'].toString());
              return '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';
            } catch (_) {
              return 'N/A';
            }
          })()
        : 'N/A';

    final status = bill['status'] ?? (isOrder ? 'Order' : 'Draft');
    Color statusColor;
    Color statusBg;
    switch (status) {
      case 'Paid':
      case 'Payment Received':
      case 'Completed':
        statusColor = Colors.green.shade700;
        statusBg = Colors.green.shade50;
        break;
      case 'Issued':
      case 'Processing':
      case 'Confirmed':
        statusColor = Colors.blue.shade700;
        statusBg = Colors.blue.shade50;
        break;
      case 'Shipped':
        statusColor = Colors.teal.shade700;
        statusBg = Colors.teal.shade50;
        break;
      case 'Cancelled':
        statusColor = Colors.red.shade700;
        statusBg = Colors.red.shade50;
        break;
      default:
        statusColor = Colors.orange.shade700;
        statusBg = Colors.orange.shade50;
    }

    // For order rows show a different billId badge
    Widget billIdWidget;
    if (isOrder) {
      billIdWidget = Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: hasBOS ? Colors.green.shade50 : Colors.indigo.shade50,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: hasBOS ? Colors.green.shade200 : Colors.indigo.shade200),
        ),
        child: Text(
          hasBOS ? 'BOS Linked' : 'Order',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: hasBOS ? Colors.green.shade700 : Colors.indigo.shade700,
          ),
        ),
      );
    } else {
      billIdWidget = Text(
        bill['billId'] ?? 'N/A',
        style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary, fontSize: 13),
      );
    }

    return DataRow(
      color: isOrder
          ? MaterialStateProperty.all(Colors.indigo.shade50.withOpacity(0.3))
          : MaterialStateProperty.all(Colors.transparent),
      cells: [
        DataCell(Text('${index + 1}', style: const TextStyle(color: Colors.grey))),
        DataCell(billIdWidget),
        DataCell(Text(bill['orderId'] ?? '-',
            style: TextStyle(fontSize: 12, color: isOrder ? AppColors.primary : Colors.grey, fontWeight: isOrder ? FontWeight.w600 : FontWeight.normal))),
        DataCell(Text(bill['partyName'] ?? 'N/A')),
        DataCell(Text(bill['gstNumber'] ?? '-', style: const TextStyle(fontSize: 12))),
        DataCell(Text(bill['supplyPlace'] ?? '-')),
        DataCell(Text('₹ ${((bill['totalAmount'] as num?)?.toStringAsFixed(0)) ?? '0'}',
            style: const TextStyle(fontWeight: FontWeight.w600))),
        DataCell(Text(dateStr, style: const TextStyle(fontSize: 12))),
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(20)),
            child: Text(status, style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w600)),
          ),
        ),
        DataCell(Row(
          mainAxisSize: MainAxisSize.min,
          children: isOrder
              ? [
                  _actionBtn(Icons.download_outlined, Colors.green, 'Download PDF (Preview)', () => _downloadBill(bill)),
                  _actionBtn(
                    Icons.visibility_outlined,
                    AppColors.primary,
                    'Preview Order Details',
                    () => _openDialog(order: bill, viewOnly: true),
                  ),
                ]
              : [
                  // For actual BOS records: show download / view / edit / delete
                  _actionBtn(Icons.download_outlined, Colors.green, 'Download PDF', () => _downloadBill(bill)),
                  _actionBtn(Icons.visibility_outlined, AppColors.primary, 'View', () => _openDialog(bill: bill, viewOnly: true)),
                  _actionBtn(Icons.edit_outlined, Colors.blue, 'Edit', () => _openDialog(bill: bill)),
                  _actionBtn(Icons.delete_outline, Colors.redAccent, 'Delete', () => _deleteBill(bill)),
                ],
        )),
      ],
    );
  }

  Widget _actionBtn(IconData icon, Color color, String tooltip, VoidCallback onTap) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.all(6),
          margin: const EdgeInsets.only(right: 4),
          decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(6)),
          child: Icon(icon, size: 16, color: color),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return SizedBox(
      height: 260,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_outlined, size: 52, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            const Text('No Bills of Supply Found', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black54)),
            const SizedBox(height: 8),
            Text('There are no bills of supply available for $_selectedFY.',
                style: const TextStyle(fontSize: 13, color: Colors.grey)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => _openDialog(),
              icon: const Icon(Icons.add, color: Colors.white, size: 16),
              label: const Text('Create Bill', style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
