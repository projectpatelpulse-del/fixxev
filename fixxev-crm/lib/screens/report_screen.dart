import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _allOrders = [];
  List<dynamic> _allParties = [];
  List<dynamic> _filteredParties = [];
  dynamic _selectedReportParty;
  bool _isLoading = true;

  DateTime _startDate = DateTime.now().subtract(const Duration(days: 7));
  DateTime _endDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _fetchReportData();
  }

  Future<void> _fetchReportData() async {
    try {
      final orders = await _apiService.getOrders();
      final parties = await _apiService.getParties();

      if (mounted) {
        setState(() {
          _allOrders = orders;
          _allParties = parties;
          _filteredParties = parties;
          if (parties.isNotEmpty) {
            _selectedReportParty = parties.first;
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching report data: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _filterParties(String query) {
    setState(() {
      _filteredParties = _allParties
          .where((p) => (p['name'] ?? '')
              .toString()
              .toLowerCase()
              .contains(query.toLowerCase()))
          .toList();
    });
  }

  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textBlack,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);

    return Scaffold(
      drawer: !isDesktop
          ? const Drawer(child: Sidebar(activePage: 'Report', isDrawer: true))
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop)
            const SizedBox(width: 250, child: Sidebar(activePage: 'Report')),
          Expanded(
            child: Container(
              color: AppColors.mainBackground,
              child: Column(
                children: [
                  if (_isLoading) const LinearProgressIndicator(),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(isMobile ? 16 : 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const DashboardHeader(showSearch: false),
                          const SizedBox(height: 32),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Parties Performance Report',
                                    style: (isMobile
                                            ? Theme.of(context)
                                                .textTheme
                                                .headlineSmall
                                            : Theme.of(context)
                                                .textTheme
                                                .headlineMedium)
                                        ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textBlack,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                      'In-depth revenue and order analysis for specific parties',
                                      style: TextStyle(
                                          color: AppColors.textGray,
                                          fontSize: 13)),
                                ],
                              ),
                              Row(
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: _selectDateRange,
                                    icon: const Icon(Icons.calendar_today,
                                        size: 16),
                                    label: Text(
                                      '${DateFormat('dd MMM').format(_startDate)} - ${DateFormat('dd MMM').format(_endDate)}',
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.primary,
                                      side: BorderSide(
                                          color: AppColors.primary
                                              .withOpacity(0.5)),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 12),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8)),
                                    ),
                                  ),
                                  if (!isMobile) ...[
                                    const SizedBox(width: 12),
                                    Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: AppColors.cardBackground,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const _TypeButton(
                                          label: 'Report View',
                                          isActive: true,
                                          onTap: null),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          // Split View starts here
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Parties Selection Sidebar
                              _buildPartiesSelectorPanel(),
                              const SizedBox(width: 24),
                              // Party Detail Report
                              Expanded(
                                child: _selectedReportParty == null
                                    ? const Center(
                                        child: Text(
                                            'Please select a party to view the report'))
                                    : _buildPartyReportDetail(),
                              ),
                            ],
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
    );
  }

  Widget _buildPartiesSelectorPanel() {
    return Container(
      width: 280,
      height: 700,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: _filterParties,
              decoration: InputDecoration(
                hintText: 'Search Party...',
                prefixIcon: const Icon(Icons.search, size: 18),
                filled: true,
                fillColor: AppColors.mainBackground,
                isDense: true,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none),
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.separated(
              itemCount: _filteredParties.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final party = _filteredParties[index];
                final isSelected = _selectedReportParty?['_id'] == party['_id'];
                return ListTile(
                  title: Text(party['name'] ?? '',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal)),
                  subtitle: Text(party['gstin'] ?? 'No GSTIN',
                      style: const TextStyle(fontSize: 11)),
                  selected: isSelected,
                  selectedTileColor: AppColors.primary.withOpacity(0.05),
                  onTap: () => setState(() => _selectedReportParty = party),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPartyReportDetail() {
    final partyName = _selectedReportParty['name']?.toString() ?? '';

    // Filter orders by party name and date range
    final partyOrders = _allOrders.where((order) {
      final matchesName = (order['customerName'] ?? '').toString() == partyName;
      if (!matchesName) return false;

      final date = DateTime.parse(order['createdAt']).toLocal();
      final start = DateTime(_startDate.year, _startDate.month, _startDate.day);
      final end =
          DateTime(_endDate.year, _endDate.month, _endDate.day, 23, 59, 59);

      return date.isAfter(start) && date.isBefore(end);
    }).toList();

    double totalRev = 0;
    for (var o in partyOrders) {
      totalRev += (o['totalAmount'] as num).toDouble();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _NewSummaryCard(
                title: 'Revenue for $partyName',
                value: '₹${totalRev.toStringAsFixed(2)}',
                icon: Icons.attach_money,
                color: Colors.green,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _NewSummaryCard(
                title: 'Orders Count',
                value: partyOrders.length.toString(),
                icon: Icons.shopping_bag_outlined,
                color: Colors.orange,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: 10,
                  offset: const Offset(0, 4))
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Orders Breakdown',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 20),
              if (partyOrders.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                      child: Text(
                          'No orders found for this party in the selected period')),
                )
              else
                Table(
                  columnWidths: const {
                    0: FlexColumnWidth(2),
                    1: FlexColumnWidth(2),
                    2: FlexColumnWidth(2),
                    3: FlexColumnWidth(1),
                  },
                  children: [
                    TableRow(
                      decoration: BoxDecoration(color: Colors.grey.shade50),
                      children: const [
                        Padding(
                            padding: EdgeInsets.all(12),
                            child: Text('Order ID',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13))),
                        Padding(
                            padding: EdgeInsets.all(12),
                            child: Text('Date',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13))),
                        Padding(
                            padding: EdgeInsets.all(12),
                            child: Text('Amount',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13))),
                        Padding(
                            padding: EdgeInsets.all(12),
                            child: Text('Status',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13))),
                      ],
                    ),
                    ...partyOrders
                        .map((o) => TableRow(
                              children: [
                                Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Text(o['orderId'] ?? '-',
                                        style: const TextStyle(fontSize: 12))),
                                Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Text(
                                        DateFormat('dd MMM yyyy').format(
                                            DateTime.parse(o['createdAt'])
                                                .toLocal()),
                                        style: const TextStyle(fontSize: 12))),
                                Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Text('₹${o['totalAmount']}',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600))),
                                Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: _buildStatusBatch(
                                        o['status'] ?? 'Pending')),
                              ],
                            ))
                        .toList(),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBatch(String status) {
    Color color = Colors.grey;
    if (status == 'Completed')
      color = Colors.green;
    else if (status == 'Processing' || status == 'Pending')
      color = Colors.orange;
    else if (status == 'Cancelled') color = Colors.red;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(4)),
      child: Text(status,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center),
    );
  }
}

class _NewSummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _NewSummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textGray,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                    color: AppColors.textBlack,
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

class _TypeButton extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback? onTap;
  const _TypeButton({required this.label, required this.isActive, this.onTap});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isActive
              ? [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2))
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? AppColors.primary : AppColors.textGray,
            fontSize: 13,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
