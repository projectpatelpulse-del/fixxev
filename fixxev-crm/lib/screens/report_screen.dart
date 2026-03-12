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
  DateTime? _selectedSpecificDay;

  DateTime _startDate = DateTime.now().subtract(const Duration(days: 7));
  DateTime _endDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _fetchReportData();
  }

  Future<void> _fetchReportData() async {
    try {
      final ordersResponse = await _apiService.getOrders();
      final parties = await _apiService.getParties();
      final orders = ordersResponse['orders'] ?? [];
      if (mounted) {
        setState(() {
          _allOrders = orders;
          _allParties = parties;
          _filteredParties = parties;
          if (parties.isNotEmpty) _selectedReportParty = parties.first;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error: $e');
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
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            onSurface: AppColors.textBlack,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
        _selectedSpecificDay = null;
      });
    }
  }

  Future<void> _selectSpecificDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedSpecificDay ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            onSurface: AppColors.textBlack,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _selectedSpecificDay = picked);
    }
  }

  Future<void> _updateOrderStatus(String orderId, String newStatus) async {
    final idx = _allOrders.indexWhere((o) => o['_id'] == orderId);
    if (idx == -1) return;
    final old = _allOrders[idx]['status'];
    setState(() => _allOrders[idx]['status'] = newStatus);
    try {
      await _apiService.updateOrderStatus(orderId, newStatus);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status updated to $newStatus'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _allOrders[idx]['status'] = old);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red),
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
                          // Header row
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
                                        fontSize: 13),
                                  ),
                                ],
                              ),
                              // Date filters
                              Wrap(
                                spacing: 8,
                                children: [
                                  if (_selectedSpecificDay != null)
                                    GestureDetector(
                                        onTap: () => setState(
                                            () => _selectedSpecificDay = null),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary,
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                'Day: ${DateFormat('dd MMM').format(_selectedSpecificDay!)}',
                                                style: const TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.white,
                                                    fontWeight:
                                                        FontWeight.w500),
                                              ),
                                              const SizedBox(width: 4),
                                              const Icon(Icons.close,
                                                  size: 13,
                                                  color: Colors.white),
                                            ],
                                          ),
                                        )),
                                  OutlinedButton.icon(
                                    onPressed: _selectSpecificDay,
                                    icon: const Icon(Icons.today, size: 15),
                                    label: const Text('Pick Day',
                                        style: TextStyle(fontSize: 12)),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.primary,
                                      side: const BorderSide(
                                          color: AppColors.primary),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 10),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8)),
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: _selectDateRange,
                                    icon: const Icon(Icons.calendar_today,
                                        size: 15),
                                    label: Text(
                                      '${DateFormat('dd MMM').format(_startDate)} – ${DateFormat('dd MMM').format(_endDate)}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.primary,
                                      side: const BorderSide(
                                          color: AppColors.primary),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 10),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8)),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildPartiesSelectorPanel(),
                              const SizedBox(width: 24),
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
      width: 260,
      height: 700,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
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
            child: _filteredParties.isEmpty
                ? const Center(
                    child: Text('No parties found',
                        style:
                            TextStyle(color: AppColors.textGray, fontSize: 13)))
                : ListView.separated(
                    itemCount: _filteredParties.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final party = _filteredParties[index];
                      final isSelected =
                          _selectedReportParty?['_id'] == party['_id'];
                      return InkWell(
                        onTap: () =>
                            setState(() => _selectedReportParty = party),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary.withOpacity(0.06)
                                : Colors.transparent,
                            border: isSelected
                                ? const Border(
                                    left: BorderSide(
                                        color: AppColors.primary, width: 3))
                                : null,
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor:
                                    AppColors.primary.withOpacity(0.1),
                                child: Text(
                                    (party['name'] ?? 'P')
                                        .toString()
                                        .substring(0, 1)
                                        .toUpperCase(),
                                    style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12)),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(party['name'] ?? '',
                                        style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: isSelected
                                                ? FontWeight.bold
                                                : FontWeight.normal),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis),
                                    if ((party['gstin'] ?? '').isNotEmpty)
                                      Text(party['gstin'],
                                          style: const TextStyle(
                                              fontSize: 10,
                                              color: AppColors.textGray)),
                                  ],
                                ),
                              ),
                              if (isSelected)
                                const Icon(Icons.arrow_forward_ios,
                                    size: 12, color: AppColors.primary),
                            ],
                          ),
                        ),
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
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // All orders for this party (no date filter) for today revenue
    final allPartyOrders = _allOrders
        .where((o) => (o['customerName'] ?? '').toString() == partyName)
        .toList();

    // Today's orders
    final todayOrders = allPartyOrders.where((o) {
      try {
        final d = DateTime.parse(o['createdAt']).toLocal();
        return DateTime(d.year, d.month, d.day) == today;
      } catch (_) {
        return false;
      }
    }).toList();
    final todayRevenue = todayOrders.fold<double>(
        0, (sum, o) => sum + (o['totalAmount'] as num? ?? 0).toDouble());

    // Specific day filter takes priority over range
    List<dynamic> filteredOrders;
    if (_selectedSpecificDay != null) {
      final sd = _selectedSpecificDay!;
      final dayStart = DateTime(sd.year, sd.month, sd.day);
      final dayEnd = dayStart.add(const Duration(days: 1));
      filteredOrders = allPartyOrders.where((o) {
        try {
          final d = DateTime.parse(o['createdAt']).toLocal();
          return d.isAfter(dayStart) && d.isBefore(dayEnd);
        } catch (_) {
          return false;
        }
      }).toList();
    } else {
      final start = DateTime(_startDate.year, _startDate.month, _startDate.day);
      final end =
          DateTime(_endDate.year, _endDate.month, _endDate.day, 23, 59, 59);
      filteredOrders = allPartyOrders.where((o) {
        try {
          final d = DateTime.parse(o['createdAt']).toLocal();
          return d.isAfter(start) && d.isBefore(end);
        } catch (_) {
          return false;
        }
      }).toList();
    }

    final totalRev = filteredOrders.fold<double>(
        0, (sum, o) => sum + (o['totalAmount'] as num? ?? 0).toDouble());

    // Build day-wise revenue map
    final Map<String, double> dayRevMap = {};
    if (_selectedSpecificDay == null) {
      // iterate over range
      final rangeStart =
          DateTime(_startDate.year, _startDate.month, _startDate.day);
      final rangeEnd = DateTime(_endDate.year, _endDate.month, _endDate.day);
      for (var d = rangeStart;
          !d.isAfter(rangeEnd);
          d = d.add(const Duration(days: 1))) {
        dayRevMap[DateFormat('dd MMM').format(d)] = 0;
      }
      for (final o in filteredOrders) {
        try {
          final d = DateTime.parse(o['createdAt']).toLocal();
          final key = DateFormat('dd MMM').format(d);
          dayRevMap[key] = (dayRevMap[key] ?? 0) +
              (o['totalAmount'] as num? ?? 0).toDouble();
        } catch (_) {}
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Summary Cards ──
        Row(
          children: [
            Expanded(
              child: _SummaryCard(
                title: 'Today\'s Revenue',
                value: '₹${todayRevenue.toStringAsFixed(0)}',
                subtitle:
                    '${todayOrders.length} order${todayOrders.length == 1 ? '' : 's'} today',
                icon: Icons.wb_sunny_rounded,
                color: Colors.amber.shade700,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SummaryCard(
                title: _selectedSpecificDay != null
                    ? 'Revenue on ${DateFormat('dd MMM').format(_selectedSpecificDay!)}'
                    : 'Total Revenue',
                value: '₹${totalRev.toStringAsFixed(0)}',
                subtitle:
                    '${filteredOrders.length} order${filteredOrders.length == 1 ? '' : 's'}',
                icon: Icons.currency_rupee_rounded,
                color: Colors.green,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SummaryCard(
                title: 'Avg Order Value',
                value: filteredOrders.isEmpty
                    ? '₹0'
                    : '₹${(totalRev / filteredOrders.length).toStringAsFixed(0)}',
                subtitle: 'per order',
                icon: Icons.trending_up_rounded,
                color: Colors.blue,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // ── Orders Table ──
        _buildOrdersTable(filteredOrders, partyName),
      ],
    );
  }

  Widget _buildOrdersTable(List<dynamic> orders, String partyName) {
    final label = _selectedSpecificDay != null
        ? 'Orders on ${DateFormat('dd MMM yyyy').format(_selectedSpecificDay!)}'
        : 'Orders Breakdown';

    const statusOptions = [
      'Processing',
      'Confirmed',
      'Shipped',
      'Completed',
      'Cancelled',
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 16),
          if (orders.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                  child: Text('No orders found',
                      style: TextStyle(color: AppColors.textGray))),
            )
          else
            Table(
              columnWidths: const {
                0: FlexColumnWidth(2.5),
                1: FlexColumnWidth(1.5),
                2: FlexColumnWidth(1.5),
                3: FlexColumnWidth(2),
              },
              children: [
                TableRow(
                  decoration: BoxDecoration(color: Colors.grey.shade50),
                  children: const [
                    Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Text('Order ID',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 12))),
                    Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Text('Date',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 12))),
                    Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Text('Amount',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 12))),
                    Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Text('Status',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 12))),
                  ],
                ),
                ...orders.map((o) {
                  final currentStatus = o['status'] ?? 'Processing';
                  final color = _statusColor(currentStatus);
                  return TableRow(
                    decoration: BoxDecoration(
                        border: Border(
                            bottom: BorderSide(color: Colors.grey.shade100))),
                    children: [
                      Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 12),
                          child: Text(o['orderId'] ?? '-',
                              style: const TextStyle(fontSize: 12))),
                      Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 12),
                          child: Text(
                            (() {
                              try {
                                return DateFormat('dd MMM yy').format(
                                    DateTime.parse(o['createdAt']).toLocal());
                              } catch (_) {
                                return '-';
                              }
                            })(),
                            style: const TextStyle(fontSize: 12),
                          )),
                      Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 12),
                          child: Text(
                              '₹${(o['totalAmount'] as num? ?? 0).toStringAsFixed(0)}',
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600))),
                      // ── Inline Status Dropdown ──
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 6),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: statusOptions.contains(currentStatus)
                                ? currentStatus
                                : statusOptions.first,
                            isDense: true,
                            isExpanded: true,
                            icon:
                                Icon(Icons.expand_more, size: 14, color: color),
                            selectedItemBuilder: (_) => statusOptions.map((s) {
                              final c = _statusColor(
                                  o['status'] ?? statusOptions.first);
                              return Container(
                                alignment: Alignment.centerLeft,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: c.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(o['status'] ?? s,
                                    style: TextStyle(
                                        color: c,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold),
                                    overflow: TextOverflow.ellipsis),
                              );
                            }).toList(),
                            items: statusOptions.map((s) {
                              final c = _statusColor(s);
                              return DropdownMenuItem(
                                value: s,
                                child: Text(s,
                                    style: TextStyle(
                                        color: c,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold)),
                              );
                            }).toList(),
                            onChanged: (currentStatus == 'Completed' || currentStatus == 'Cancelled') ? null : (v) {
                              if (v != null && v != o['status']) {
                                _updateOrderStatus(o['_id'], v);
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Completed':
        return Colors.green;
      case 'Processing':
        return Colors.orange;
      case 'Confirmed':
        return Colors.blue;
      case 'Shipped':
        return Colors.purple;
      case 'Cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}

// ── Summary Card ──────────────────────────────────────────
class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 4))
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: AppColors.textGray,
                        fontSize: 11,
                        fontWeight: FontWeight.w500),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(value,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                        color: AppColors.textBlack)),
                Text(subtitle,
                    style: const TextStyle(
                        fontSize: 10, color: AppColors.textGray)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
