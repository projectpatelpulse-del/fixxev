import 'package:flutter/material.dart';
import '../../widgets/sidebar.dart';
import '../../widgets/dashboard_header.dart';
import '../../widgets/responsive.dart';
import '../../constants/colors.dart';
import '../../services/api_service.dart';
import '../../widgets/bill_of_supply_dialog.dart';

class BillToSupplyScreen extends StatefulWidget {
  const BillToSupplyScreen({super.key});

  @override
  State<BillToSupplyScreen> createState() => _BillToSupplyScreenState();
}

class _BillToSupplyScreenState extends State<BillToSupplyScreen> {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> _bills = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchBills();
  }

  Future<void> _fetchBills() async {
    try {
      final data = await _apiService.getCRMInvoices(type: 'Bill To Supply');
      setState(() {
        _bills = List<Map<String, dynamic>>.from(data);
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading bills: $e')),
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
            const Expanded(
              flex: 1,
              child: Sidebar(activePage: 'Bill To Supply'),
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
                              _buildBillTable(),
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
          'Bill To Supply',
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
                showDialog(
                  context: context,
                  builder: (context) => BillOfSupplyDialog(
                    onSave: (newBill) async {
                      try {
                        await _apiService.createCRMInvoice(newBill);
                        _fetchBills();
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Failed to create bill: $e')),
                        );
                      }
                    },
                  ),
                );
              },
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('New Bill', style: TextStyle(color: Colors.white)),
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
                hintText: 'Search by party name, GST...',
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
          _buildFilterDropdown('Place of Supply'),
          const SizedBox(width: 16),
          _buildFilterDropdown('Date Range'),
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

  Widget _buildBillTable() {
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
          columns: const [
            DataColumn(label: Text('Bill ID')),
            DataColumn(label: Text('Party Name')),
            DataColumn(label: Text('GST Number')),
            DataColumn(label: Text('Supply Place')),
            DataColumn(label: Text('Amount')),
            DataColumn(label: Text('Date')),
            DataColumn(label: Text('Actions')),
          ],
          rows: _bills.map((bill) {
            final dateStr = bill['date'] != null 
              ? DateTime.parse(bill['date'].toString()).toString().split(' ')[0]
              : 'N/A';

            return _buildDataRow(
              bill['invoiceId'] ?? 'N/A',
              bill['partyName'] ?? 'N/A',
              bill['gstNumber'] ?? 'N/A',
              bill['supplyPlace'] ?? 'N/A',
              '₹ ${bill['totalAmount']?.toStringAsFixed(2) ?? '0.00'}',
              dateStr,
              bill,
            );
          }).toList(),
        ),
      ),
    );
  }

  DataRow _buildDataRow(
    String id,
    String party,
    String gst,
    String place,
    String amount,
    String date,
    Map<String, dynamic> bill,
  ) {
    return DataRow(cells: [
      DataCell(Text(id, style: const TextStyle(fontWeight: FontWeight.bold))),
      DataCell(Text(party)),
      DataCell(Text(gst)),
      DataCell(Text(place)),
      DataCell(Text(amount)),
      DataCell(Text(date)),
      DataCell(Row(
        children: [
          IconButton(
            icon: const Icon(Icons.visibility_outlined, size: 20, color: AppColors.primary),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20, color: Colors.blue),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => BillOfSupplyDialog(
                  bill: bill,
                  onSave: (updatedBill) async {
                    try {
                      await _apiService.updateCRMInvoice(bill['_id'], updatedBill);
                      _fetchBills();
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to update bill: $e')),
                      );
                    }
                  },
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.error),
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Confirm Delete'),
                  content: const Text('Are you sure you want to delete this bill?'),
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
                  await _apiService.deleteCRMInvoice(bill['_id']);
                  _fetchBills();
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to delete bill: $e')),
                  );
                }
              }
            },
          ),
        ],
      )),
    ]);
  }
}
