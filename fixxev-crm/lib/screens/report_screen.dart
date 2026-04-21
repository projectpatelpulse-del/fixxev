import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';
import '../services/report_service.dart';
import '../widgets/report_tab_card.dart';
import 'package:excel/excel.dart' as excel_pkg;
import 'package:universal_html/html.dart' as html;
import 'dart:async';

// ═══════════════════════════════════════════════════════════
//  REPORT SCREEN – Tabbed multi-report dashboard
// ═══════════════════════════════════════════════════════════
class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ReportService _reportService = ReportService();
  final ApiService _apiService = ApiService();

  // Shared date filter
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();

  // Each tab has its own data & loading state
  final List<Map<String, dynamic>> _reportData = List.generate(6, (_) => {});
  final List<bool> _loading = List.generate(6, (_) => false);
  final List<String?> _errors = List.generate(6, (_) => null);

  // For Party/Warehouse tab
  dynamic _selectedParty;
  List<dynamic> _allWarehouses = [];
  String? _selectedWarehouseId;
  bool _isWarehouseAdmin = false;
  final TextEditingController _searchController = TextEditingController();

  // Tab definitions
  static const _tabs = [
    {'label': 'Party', 'icon': Icons.people_alt_outlined, 'type': ReportType.party},
    {'label': 'Sales', 'icon': Icons.trending_up_rounded, 'type': ReportType.sales},
    {'label': 'Expense', 'icon': Icons.receipt_long_outlined, 'type': ReportType.expense},
    {'label': 'Purchase', 'icon': Icons.shopping_cart_outlined, 'type': ReportType.purchase},
    {'label': 'P & L', 'icon': Icons.account_balance_outlined, 'type': ReportType.profitLoss},
    {'label': 'Warehouse', 'icon': Icons.warehouse_outlined, 'type': ReportType.warehouse},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _fetchCurrentTab();
      }
    });
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    final prefs = await SharedPreferences.getInstance();
    final String? userWarehouseId = prefs.getString('warehouseId');
    final String? userRole = prefs.getString('role');

    // Load parties and warehouses
    try {
      await _apiService.getParties();
      final warehouses = await _apiService.getWarehouses();
      if (mounted) {
        setState(() {
          _isWarehouseAdmin = userRole == 'warehouse_admin' || userWarehouseId != null;
          // Don't auto-select a party, default to null (All Parties)
          _selectedParty = null;
          _allWarehouses = warehouses;
          
          // If logged in as Warehouse Admin, lock the view to their own warehouse
          if (userWarehouseId != null && userWarehouseId.isNotEmpty) {
            _selectedWarehouseId = userWarehouseId;
          }
        });
      }
    } catch (_) {}
    _fetchCurrentTab();
  }

  Future<void> _fetchCurrentTab() async {
    final idx = _tabController.index;
    setState(() {
      _loading[idx] = true;
      _errors[idx] = null;
    });
    try {
      Map<String, dynamic> data;
      switch (idx) {
        case 0: // Party
          data = await _reportService.getPartyReport(
            startDate: _startDate,
            endDate: _endDate,
            partyId: _selectedParty?['_id'],
            warehouseId: _selectedWarehouseId,
          );
          break;
        case 1: // Sales Detailed
          data = await _reportService.getSalesReportDetailed(
            startDate: _startDate,
            endDate: _endDate,
            warehouseId: _selectedWarehouseId,
          );
          break;
        case 2: // Expense
          data = await _reportService.getExpenseReport(
            startDate: _startDate,
            endDate: _endDate,
            warehouseId: _selectedWarehouseId,
          );
          break;
        case 3: // Purchase Detailed
          data = await _reportService.getPurchaseReportDetailed(
            startDate: _startDate,
            endDate: _endDate,
            warehouseId: _selectedWarehouseId,
          );
          break;
        case 4: // P&L
          data = await _reportService.getProfitLoss(
            startDate: _startDate,
            endDate: _endDate,
            warehouseId: _selectedWarehouseId,
          );
          break;
        case 5: // Warehouse
          data = await _reportService.getWarehouseReport(
            startDate: _startDate,
            endDate: _endDate,
            warehouseId: _selectedWarehouseId,
            search: _searchController.text,
          );
          break;
        default:
          data = {};
      }
      if (mounted) {
        setState(() {
          _reportData[idx] = data;
          _loading[idx] = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errors[idx] = e.toString().replaceFirst('Exception: ', '');
          _loading[idx] = false;
        });
      }
    }
  }

  Future<void> _pickDateRange() async {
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
    if (picked != null && mounted) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
      _fetchCurrentTab();
    }
  }

  Future<void> _exportToExcel() async {
    final idx = _tabController.index;
    final report = _reportData[idx];
    if (report['data'] == null || (report['data'] as List).isEmpty) {
       ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No data available to export')),
      );
      return;
    }

    final rows = List<dynamic>.from(report['data']);
    final excel = excel_pkg.Excel.createExcel();
    final sheetName = _tabs[idx]['label'] as String;
    excel.rename('Sheet1', sheetName);
    final sheet = excel[sheetName];

    // 1. Define Headers based on Tab
    List<String> headers = [];
    if (idx == 0) { // Party
      headers = ['Party Name', 'Orders', 'Total Order Value', 'Avg Value', 'Completed', 'Last Order'];
    } else if (idx == 1) { // Sales
      headers = ['Date', 'Invoice', 'Customer', 'Product', 'Qty', 'Price', 'Total', 'GST %', 'GST Amt', 'Pay Mode', 'Status'];
    } else if (idx == 2) { // Expense
      headers = ['Date', 'Purchases', 'Total Expense'];
    } else if (idx == 3) { // Purchase
      headers = ['Date', 'Invoice', 'Supplier', 'Product', 'Qty', 'Unit Price', 'Total', 'GST %', 'GST Amt', 'Status', 'Mode'];
    } else if (idx == 4) { // Profit & Loss
      headers = ['Month', 'Revenue', 'Expense', 'Net P&L', 'Orders', 'Purchases'];
    } else if (idx == 5) { // Warehouse
      headers = ['Product', 'SKU', 'Quantity', 'In (Period)', 'Out (Period)', 'Value', 'Status'];
    } else {
      headers = ['Report Data'];
    }

    // Add Header Row
    sheet.appendRow(headers.map((h) => excel_pkg.TextCellValue(h)).toList());

    // 2. Add Data Rows
    double totalValue = 0;
    double totalRevenue = 0;
    double totalExpense = 0;
    double totalProfit = 0;

    for (var r in rows) {
      List<excel_pkg.CellValue?> rowValues = [];
      if (idx == 0) {
        final val = (r['totalRevenue'] ?? 0).toDouble();
        totalValue += val;
        rowValues = [
          excel_pkg.TextCellValue(r['customerName']?.toString() ?? '-'),
          excel_pkg.IntCellValue(r['orderCount'] ?? 0),
          excel_pkg.DoubleCellValue(val),
          excel_pkg.DoubleCellValue((r['avgOrderValue'] ?? 0).toDouble()),
          excel_pkg.IntCellValue(r['completedOrders'] ?? 0),
          excel_pkg.TextCellValue(_fmtDate(r['lastOrderDate'])),
        ];
      } else if (idx == 1) {
        final val = (r['total'] ?? 0).toDouble();
        totalValue += val;
        rowValues = [
          excel_pkg.TextCellValue(_fmtDate(r['date'])),
          excel_pkg.TextCellValue(r['invoiceNumber']?.toString() ?? '-'),
          excel_pkg.TextCellValue(r['customerName']?.toString() ?? '-'),
          excel_pkg.TextCellValue(r['productName']?.toString() ?? '-'),
          excel_pkg.IntCellValue(r['quantity'] ?? 0),
          excel_pkg.DoubleCellValue((r['price'] ?? 0).toDouble()),
          excel_pkg.DoubleCellValue(val),
          excel_pkg.TextCellValue('${r['gst']}%'),
          excel_pkg.DoubleCellValue((r['gstAmount'] ?? 0).toDouble()),
          excel_pkg.TextCellValue(r['paymentMode']?.toString() ?? '-'),
          excel_pkg.TextCellValue(r['status']?.toString() ?? '-'),
        ];
      } else if (idx == 2) {
        final val = (r['totalExpense'] ?? 0).toDouble();
        totalValue += val;
        rowValues = [
          excel_pkg.TextCellValue(_fmtDateStr(r['date'])),
          excel_pkg.IntCellValue(r['purchaseCount'] ?? 0),
          excel_pkg.DoubleCellValue(val),
        ];
      } else if (idx == 3) {
        final val = (r['total'] ?? 0).toDouble();
        totalValue += val;
        rowValues = [
          excel_pkg.TextCellValue(_fmtDate(r['date'])),
          excel_pkg.TextCellValue(r['invoiceNumber']?.toString() ?? '-'),
          excel_pkg.TextCellValue(r['supplierName']?.toString() ?? '-'),
          excel_pkg.TextCellValue(r['productName']?.toString() ?? '-'),
          excel_pkg.IntCellValue(r['quantity'] ?? 0),
          excel_pkg.DoubleCellValue((r['price'] ?? 0).toDouble()),
          excel_pkg.DoubleCellValue(val),
          excel_pkg.TextCellValue('${r['gst']}%'),
          excel_pkg.DoubleCellValue((r['gstAmount'] ?? 0).toDouble()),
          excel_pkg.TextCellValue(r['paymentStatus']?.toString() ?? '-'),
          excel_pkg.TextCellValue(r['paymentMode']?.toString() ?? '-'),
        ];
      } else if (idx == 4) {
        final rev = (r['revenue'] ?? 0).toDouble();
        final exp = (r['expense'] ?? 0).toDouble();
        final prof = (r['profit'] ?? 0).toDouble();
        totalRevenue += rev;
        totalExpense += exp;
        totalProfit += prof;
        rowValues = [
          excel_pkg.TextCellValue(_fmtMonth(r['month'])),
          excel_pkg.DoubleCellValue(rev),
          excel_pkg.DoubleCellValue(exp),
          excel_pkg.DoubleCellValue(prof),
          excel_pkg.IntCellValue(r['orderCount'] ?? 0),
          excel_pkg.IntCellValue(r['purchaseCount'] ?? 0),
        ];
      } else if (idx == 5) {
        final val = (r['value'] ?? 0).toDouble();
        totalValue += val;
        rowValues = [
          excel_pkg.TextCellValue(r['productName']?.toString() ?? '-'),
          excel_pkg.TextCellValue(r['sku']?.toString() ?? '-'),
          excel_pkg.IntCellValue(r['quantity'] ?? 0),
          excel_pkg.IntCellValue(r['inStock'] ?? 0),
          excel_pkg.IntCellValue(r['outStock'] ?? 0),
          excel_pkg.DoubleCellValue(val),
          excel_pkg.TextCellValue(r['status']?.toString() ?? '-'),
        ];
      }
      
      if (rowValues.isNotEmpty) {
        sheet.appendRow(rowValues);
      }
    }

    // 2.5 Add Grand Total Row
    if (idx == 4) { // P&L
      sheet.appendRow([
        excel_pkg.TextCellValue('GRAND TOTAL'),
        excel_pkg.DoubleCellValue(totalRevenue),
        excel_pkg.DoubleCellValue(totalExpense),
        excel_pkg.DoubleCellValue(totalProfit),
        excel_pkg.TextCellValue(''),
        excel_pkg.TextCellValue(''),
      ]);
    } else if (idx < 6) {
       List<excel_pkg.CellValue?> totalRow = List.generate(headers.length, (_) => excel_pkg.TextCellValue(''));
       totalRow[0] = excel_pkg.TextCellValue('GRAND TOTAL');
       // Financial column indices per tab
       int colIdx = -1;
       if (idx == 0) colIdx = 2; // Total Order Value
       if (idx == 1) colIdx = 6; // Total
       if (idx == 2) colIdx = 2; // Total Expense
       if (idx == 3) colIdx = 6; // Total
       if (idx == 5) colIdx = 5; // Value
       
       if (colIdx != -1) {
         totalRow[colIdx] = excel_pkg.DoubleCellValue(totalValue);
       }
       sheet.appendRow(totalRow);
    }

    // 3. Trigger Web Download
    final fileBytes = excel.save();
    if (fileBytes != null) {
      final fileName = '${sheetName}_Report_${DateFormat('dd_MMM_yy').format(DateTime.now())}.xlsx';
      final blob = html.Blob([fileBytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);
      html.AnchorElement(href: url)
        ..setAttribute("download", fileName)
        ..click();
      html.Url.revokeObjectUrl(url);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$sheetName Report Downloaded')),
      );
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // ──────────────────────────────────────────────────────────
  // BUILD
  // ──────────────────────────────────────────────────────────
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
              color: const Color(0xFFF4F6FA),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Top Header ──
                  Container(
                    color: Colors.white,
                    padding: EdgeInsets.fromLTRB(
                        isMobile ? 16 : 28, 0, isMobile ? 16 : 28, 0),
                    child: const DashboardHeader(showSearch: false),
                  ),
                  // ── Page Title + Date Filter ──
                  Container(
                    color: Colors.white,
                    padding: EdgeInsets.fromLTRB(
                        isMobile ? 16 : 28, 12, isMobile ? 16 : 28, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Reports Center',
                                style: TextStyle(
                                  fontSize: isMobile ? 20 : 24,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textBlack,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Detailed analytics across your business',
                                style: TextStyle(
                                    color: AppColors.textGray, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        // Export CSV Action
                        IconButton(
                          onPressed: _exportToExcel,
                          icon: const Icon(Icons.file_download_outlined),
                          color: AppColors.primary,
                          tooltip: 'Export to Excel',
                        ),
                        const SizedBox(width: 8),
                        // Date Range Chip
                        GestureDetector(
                          onTap: _pickDateRange,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 9),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.07),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: AppColors.primary.withOpacity(0.2)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.calendar_today,
                                    size: 14, color: AppColors.primary),
                                const SizedBox(width: 6),
                                Text(
                                  '${DateFormat('dd MMM').format(_startDate)} – ${DateFormat('dd MMM yy').format(_endDate)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // ── Tab Bar ──
                  // ── Tab Bar (Modern Cards) ──
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: SizedBox(
                      height: 130,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 28),
                        physics: const BouncingScrollPhysics(),
                        itemCount: _tabs.length,
                        separatorBuilder: (context, index) => const SizedBox(width: 16),
                        itemBuilder: (context, index) {
                          final tab = _tabs[index];
                          return ReportTabCard(
                            type: tab['type'] as ReportType,
                            title: tab['label'] as String,
                            icon: tab['icon'] as IconData,
                            isActive: _tabController.index == index,
                            onTap: () {
                              setState(() {
                                _tabController.animateTo(index);
                              });
                              _fetchCurrentTab();
                            },
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // ── Report Content Area (Animated Switching) ──
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 12 : 0), // Extra breathing room for mobile
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        transitionBuilder: (Widget child, Animation<double> animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: child,
                          );
                        },
                        child: Container(
                          key: ValueKey<int>(_tabController.index),
                          child: _buildActiveTabContent(_tabController.index),
                        ),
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

  Widget _buildActiveTabContent(int index) {
    switch (index) {
      case 0: return _buildTabContent(0, _buildPartyTab);
      case 1: return _buildTabContent(1, _buildSalesTab);
      case 2: return _buildTabContent(2, _buildExpenseTab);
      case 3: return _buildTabContent(3, _buildPurchaseTab);
      case 4: return _buildTabContent(4, _buildProfitLossTab);
      case 5: return _buildTabContent(5, _buildWarehouseTab);
      default: return const SizedBox.shrink();
    }
  }

  Widget _buildTabContent(int idx, Widget Function() builder) {
    if (_loading[idx]) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (_errors[idx] != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 12),
            Text(_errors[idx]!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                _tabController.index = idx;
                _fetchCurrentTab();
              },
              child: const Text('Retry'),
            )
          ],
        ),
      );
    }
    return builder();
  }

  // ══════════════════════════════════════════
  //  TAB 0 – PARTY REPORT
  // ══════════════════════════════════════════
  Widget _buildPartyTab() {
    final data = _reportData[0];
    final rows = List<dynamic>.from(data['data'] ?? []);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Summary Cards
        _SummaryRow(cards: [
          _CardData(
            label: 'Total Order Value',
            value: _fmt(data['totalRevenue']),
            icon: Icons.currency_rupee_rounded,
            color: Colors.green.shade600,
            sub: '${data['totalOrders'] ?? 0} orders',
          ),
          _CardData(
            label: 'Top Parties',
            value: '${data['topParties'] ?? 0}',
            icon: Icons.people_alt_outlined,
            color: AppColors.primary,
            sub: 'active parties',
          ),
          _CardData(
            label: 'Avg Order Value / Party',
            value: _fmt(data['summary']?['avgRevenuePerParty']),
            icon: Icons.analytics_outlined,
            color: Colors.purple,
            sub: 'per party',
          ),
        ]),
        const SizedBox(height: 20),
        // Chart & Table Row
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!Responsive.isMobile(context)) ...[
              Expanded(
                flex: 1,
                child: _buildPartyRevenueChart(data),
              ),
              const SizedBox(width: 24),
            ],
            Expanded(
              flex: 2,
              child: _ReportTable(
                title: 'Party-wise Order Value Breakdown',
                columns: const ['Party Name', 'Orders', 'Total Order Value', 'Avg Value', 'Completed', 'Last Order'],
                widths: const {0: 2.5, 1: 1.0, 2: 1.5, 3: 1.5, 4: 1.2, 5: 1.8},
                rows: rows.map<List<dynamic>>((r) => [
                  r['customerName'] ?? '-',
                  r['orderCount'] ?? 0,
                  _fmt(r['totalRevenue']),
                  _fmt(r['avgOrderValue']),
                  r['completedOrders'] ?? 0,
                  _fmtDate(r['lastOrderDate']),
                ]).toList(),
                highlightCol: 2,
                onRowTap: (idx) {
                  final party = rows[idx];
                  _showPartyTransactionsDialog(party['partyId']?.toString(), party['customerName']?.toString() ?? '');
                },
              ),
            ),
          ],
        ),
        if (Responsive.isMobile(context)) ...[
          const SizedBox(height: 24),
          _buildPartyRevenueChart(data),
        ],
      ]);
  }

  Widget _buildPartyRevenueChart(Map<String, dynamic> data) {
    final List<dynamic> parties = List<dynamic>.from(data['data'] ?? []);
    if (parties.isEmpty) return const SizedBox.shrink();

    // Take top 5 and group others
    final top5 = parties.take(5).toList();
    final othersValue = parties.skip(5).fold(0.0, (s, p) => s + (p['totalRevenue'] ?? 0));
    final total = (data['totalRevenue'] ?? 1.0).toDouble();

    final colors = [
      AppColors.primary,
      Colors.green.shade500,
      Colors.orange.shade500,
      Colors.purple.shade500,
      Colors.blue.shade500,
      Colors.grey.shade400,
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      height: 440,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          const Text('Revenue Breakdown', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 32),
          Expanded(
            child: PieChart(
              PieChartData(
                sectionsSpace: 4,
                centerSpaceRadius: 50,
                pieTouchData: PieTouchData(
                  touchCallback: (FlTouchEvent event, pieTouchResponse) {
                    if (!event.isInterestedForInteractions ||
                        pieTouchResponse == null ||
                        pieTouchResponse.touchedSection == null) {
                      return;
                    }
                    final index = pieTouchResponse.touchedSection!.touchedSectionIndex;
                    if (index >= 0 && index < top5.length) {
                       _showPartyTransactionsDialog(
                         top5[index]['partyId']?.toString(), 
                         top5[index]['customerName']?.toString() ?? ''
                       );
                    }
                  },
                ),
                sections: [
                  ...top5.asMap().entries.map((e) {
                    final val = (e.value['totalRevenue'] ?? 0).toDouble();
                    return PieChartSectionData(
                      color: colors[e.key],
                      value: val,
                      title: '${((val / total) * 100).toInt()}%',
                      radius: 60,
                      titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                    );
                  }),
                  if (othersValue > 0)
                    PieChartSectionData(
                      color: colors.last,
                      value: othersValue,
                      title: '${((othersValue / total) * 100).toInt()}%',
                      radius: 50,
                      titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          ...top5.asMap().entries.map((e) => _buildChartLegend(e.value['customerName'] ?? '-', colors[e.key])),
          if (othersValue > 0) _buildChartLegend('Others', colors.last),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  //  TAB 1 – SALES REPORT
  // ══════════════════════════════════════════
  Widget _buildSalesTab() {
    final data = _reportData[1];
    final rows = List<dynamic>.from(data['data'] ?? []);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _SummaryRow(cards: [
          _CardData(
            label: 'Total Sales',
            value: _fmt(data['totalSales']),
            icon: Icons.currency_rupee_rounded,
            color: Colors.green.shade600,
            sub: '${data['totalOrders'] ?? 0} orders',
          ),
          _CardData(
            label: 'Total GST',
            value: _fmt(data['totalGST']),
            icon: Icons.account_balance_wallet_outlined,
            color: Colors.blue,
            sub: 'Tax collected',
          ),
          _CardData(
            label: 'Total Orders',
            value: '${data['totalOrders'] ?? 0}',
            icon: Icons.receipt_long_outlined,
            color: Colors.purple,
            sub: 'Transactions',
          ),
        ]),
        const SizedBox(height: 20),
        _ReportTable(
          title: 'Detailed Sales Transactions',
          columns: const ['Date', 'Invoice', 'Customer', 'Product', 'Qty', 'Price', 'Total', 'GST %', 'GST Amt', 'Pay Mode', 'Status'],
          widths: const {0: 1.5, 1: 1.5, 2: 2, 3: 2.5, 4: 0.8, 5: 1.2, 6: 1.4, 7: 0.8, 8: 1.2, 9: 1.2, 10: 1.4},
          rows: rows.map<List<dynamic>>((r) => [
            _fmtDate(r['date']),
            r['invoiceNumber'] ?? '-',
            r['customerName'] ?? '-',
            r['productName'] ?? '-',
            r['quantity'] ?? 0,
            _fmt(r['price']),
            _fmt(r['total']),
            '${r['gst']}%',
            _fmt(r['gstAmount']),
            r['paymentMode'] ?? '-',
            r['status'] ?? '-',
          ]).toList(),
          highlightCol: 6,
          statusCol: 10,
          statusColorFn: (val) {
             if (val == 'Completed') return Colors.green;
             if (val == 'Cancelled') return Colors.red;
             return Colors.orange;
          },
        ),
      ]);
  }

  // ══════════════════════════════════════════
  //  TAB 2 – EXPENSE REPORT
  // ══════════════════════════════════════════
  Widget _buildExpenseTab() {
    final data = _reportData[2];
    final rows = List<dynamic>.from(data['data'] ?? []);
    final suppliers = List<dynamic>.from(data['summary']?['topSuppliers'] ?? []);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _SummaryRow(cards: [
          _CardData(
            label: 'Total Expense',
            value: _fmt(data['totalExpense']),
            icon: Icons.receipt_long_outlined,
            color: Colors.red.shade600,
            sub: '${data['totalPurchases'] ?? 0} purchases',
          ),
          _CardData(
            label: 'Avg Daily Expense',
            value: _fmt(data['avgDailyExpense']),
            icon: Icons.today_outlined,
            color: Colors.orange,
            sub: 'per day',
          ),
          _CardData(
            label: 'Top Supplier',
            value: suppliers.isNotEmpty
                ? (suppliers.first['supplierName'] ?? '-').toString()
                : '-',
            icon: Icons.local_shipping_outlined,
            color: Colors.indigo,
            sub: suppliers.isNotEmpty
                ? _fmt(suppliers.first['totalExpense'])
                : '',
          ),
        ]),
        const SizedBox(height: 20),
        _ReportTable(
          title: 'Daily Expense Breakdown',
          columns: const ['Date', 'Purchases', 'Total Expense'],
          widths: const {0: 2.5, 1: 1.5, 2: 2},
          rows: rows.map<List<dynamic>>((r) => [
            _fmtDateStr(r['date']),
            r['purchaseCount'] ?? 0,
            _fmt(r['totalExpense']),
          ]).toList(),
          highlightCol: 2,
        ),
        const SizedBox(height: 20),
        if (suppliers.isNotEmpty)
          _ReportTable(
            title: 'Top Suppliers by Spend',
            columns: const ['Supplier', 'Purchases', 'Total Spend'],
            widths: const {0: 3, 1: 1.5, 2: 2},
            rows: suppliers.map<List<dynamic>>((s) => [
              s['supplierName'] ?? '-',
              s['purchaseCount'] ?? 0,
              _fmt(s['totalExpense']),
            ]).toList(),
            highlightCol: 2,
          ),
      ]);
  }

  // ══════════════════════════════════════════
  //  TAB 3 – PURCHASE REPORT
  // ══════════════════════════════════════════
  Widget _buildPurchaseTab() {
    final data = _reportData[3];
    final rows = List<dynamic>.from(data['data'] ?? []);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _SummaryRow(cards: [
          _CardData(
            label: 'Total Purchase',
            value: _fmt(data['totalPurchase']),
            icon: Icons.shopping_basket_outlined,
            color: Colors.blue.shade700,
            sub: '${data['totalOrders'] ?? 0} bills',
          ),
          _CardData(
            label: 'Total GST Paid',
            value: _fmt(data['totalGST']),
            icon: Icons.account_balance_wallet_outlined,
            color: Colors.orange,
            sub: 'Input tax credit',
          ),
          _CardData(
            label: 'Orders Count',
            value: '${data['totalOrders'] ?? 0}',
            icon: Icons.receipt_long_outlined,
            color: Colors.teal,
            sub: 'Total transactions',
          ),
        ]),
        const SizedBox(height: 20),
        _ReportTable(
          title: 'Detailed Purchase Transactions',
          columns: const ['Date', 'Invoice', 'Supplier', 'Product', 'Qty', 'Unit Price', 'Total', 'GST %', 'GST Amt', 'Status', 'Mode'],
          widths: const {0: 1.5, 1: 1.5, 2: 2, 3: 2.5, 4: 0.8, 5: 1.2, 6: 1.4, 7: 0.8, 8: 1.2, 9: 1.2, 10: 1.2},
          rows: rows.map<List<dynamic>>((r) => [
            _fmtDate(r['date']),
            r['invoiceNumber'] ?? '-',
            r['supplierName'] ?? '-',
            r['productName'] ?? '-',
            r['quantity'] ?? 0,
            _fmt(r['price']),
            _fmt(r['total']),
            '${r['gst']}%',
            _fmt(r['gstAmount']),
            r['paymentStatus'] ?? '-',
            r['paymentMode'] ?? '-',
          ]).toList(),
          highlightCol: 6,
          statusCol: 9,
          statusColorFn: (val) {
             if (val == 'Paid') return Colors.green;
             if (val == 'Pending') return Colors.orange;
             return Colors.red;
          },
        ),
      ]);
  }

  // ══════════════════════════════════════════
  //  TAB 4 – PROFIT & LOSS
  // ══════════════════════════════════════════
  Widget _buildProfitLossTab() {
    final data = _reportData[4];
    final rows = List<dynamic>.from(data['data'] ?? []);
    final profit = (data['profit'] as num? ?? 0).toDouble();
    final isProfit = profit >= 0;
    final profitMargin = (data['profitMargin'] as num? ?? 0).toDouble();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Big P&L highlight card
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isProfit
                  ? [Colors.green.shade600, Colors.teal.shade500]
                  : [Colors.red.shade600, Colors.orange.shade700],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: (isProfit ? Colors.green : Colors.red).withOpacity(0.25),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                isProfit ? Icons.trending_up : Icons.trending_down,
                color: Colors.white,
                size: 32,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isProfit ? 'Net Profit' : 'Net Loss',
                    style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _fmt(profit.abs()),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Profit margin: ${profitMargin.toStringAsFixed(1)}%',
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        _SummaryRow(cards: [
          _CardData(
            label: 'Total Order Value',
            value: _fmt(data['totalRevenue']),
            icon: Icons.arrow_circle_up_outlined,
            color: Colors.green.shade600,
            sub: 'from orders',
          ),
          _CardData(
            label: 'Total Expense',
            value: _fmt(data['totalExpense']),
            icon: Icons.arrow_circle_down_outlined,
            color: Colors.red.shade500,
            sub: 'from purchases',
          ),
          _CardData(
            label: 'Net ${isProfit ? "Profit" : "Loss"}',
            value: _fmt(profit.abs()),
            icon: isProfit
                ? Icons.sentiment_satisfied_alt
                : Icons.sentiment_dissatisfied,
            color: isProfit ? Colors.teal : Colors.orange,
            sub: '${profitMargin.toStringAsFixed(1)}% margin',
          ),
        ]),
        const SizedBox(height: 20),
        _ReportTable(
          title: 'Monthly Profit & Loss Breakdown',
          columns: const ['Month', 'Revenue', 'Expense', 'Net P&L', 'Orders', 'Purchases'],
          widths: const {0: 1.5, 1: 1.5, 2: 1.5, 3: 1.5, 4: 1, 5: 1.2},
          rows: rows.map<List<dynamic>>((r) {
            final p = (r['profit'] as num? ?? 0).toDouble();
            return [
              _fmtMonth(r['month']),
              _fmt(r['revenue']),
              _fmt(r['expense']),
              _fmt(p.abs()),
              r['orderCount'] ?? 0,
              r['purchaseCount'] ?? 0,
            ];
          }).toList(),
          highlightCol: 3,
          profitLossCol: 3,
          profitLossData: rows.map((r) => (r['profit'] as num? ?? 0).toDouble()).toList(),
        ),
      ]);
  }

  // ══════════════════════════════════════════
  //  TAB 5 – WAREHOUSE REPORT
  // ══════════════════════════════════════════
  Widget _buildWarehouseTab() {
    final bool isMobile = Responsive.isMobile(context);
    final data = _reportData[5];
    final rows = List<dynamic>.from(data['data'] ?? []);

    // Filter controls for Warehouse
    final filterRow = Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // Warehouse Dropdown or Label
          _isWarehouseAdmin 
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.warehouse_outlined, size: 16, color: AppColors.primary),
                      const SizedBox(width: 10),
                      Text(
                        _allWarehouses.firstWhere(
                          (w) => w['_id']?.toString() == _selectedWarehouseId,
                          orElse: () => {'name': 'My Warehouse'},
                        )['name'],
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ],
                  ),
                )
              : Container(
                  width: 220,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedWarehouseId,
                      hint: const Text('All Warehouses', style: TextStyle(fontSize: 13)),
                      isExpanded: true,
                      items: [
                        const DropdownMenuItem<String>(value: null, child: Text('All Warehouses', style: TextStyle(fontSize: 13))),
                        ..._allWarehouses.map((w) => DropdownMenuItem<String>(
                              value: w['_id']?.toString(),
                              child: Text(w['name'] ?? 'Warehouse', style: const TextStyle(fontSize: 13)),
                            )),
                      ],
                      onChanged: (v) {
                        setState(() => _selectedWarehouseId = v);
                        _fetchCurrentTab();
                      },
                    ),
                  ),
                ),
          // Search Box
          Container(
            width: 250,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: TextField(
              controller: _searchController,
              onSubmitted: (v) => _fetchCurrentTab(),
              decoration: InputDecoration(
                hintText: 'Search SKU or name...',
                hintStyle: const TextStyle(fontSize: 13),
                icon: const Icon(Icons.search, size: 18),
                border: InputBorder.none,
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () {
                          _searchController.clear();
                          _fetchCurrentTab();
                        })
                    : null,
              ),
            ),
          ),
        ],
      ),
    );

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        filterRow,
        // Summary Cards
        _SummaryRow(cards: [
          _CardData(
            label: 'Total Stock',
            value: (data['totalStock'] ?? 0).toString(),
            icon: Icons.inventory_2_outlined,
            color: Colors.blue,
            sub: 'items across all',
          ),
          _CardData(
            label: 'Low Stock',
            value: (data['lowStock'] ?? 0).toString(),
            icon: Icons.warning_amber_rounded,
            color: Colors.orange.shade700,
            sub: 'require reorder',
          ),
          _CardData(
            label: 'Out of Stock',
            value: (data['outOfStock'] ?? 0).toString(),
            icon: Icons.error_outline_rounded,
            color: Colors.red.shade600,
            sub: 'zero inventory',
          ),
          _CardData(
            label: 'Inventory Value',
            value: _fmt(data['inventoryValue']),
            icon: Icons.account_balance_wallet_outlined,
            color: Colors.green.shade700,
            sub: 'current valuation',
          ),
        ]),
        const SizedBox(height: 24),
        
        // Distribution Chart & Movement (Simplified for now)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMobile) ...[
              Expanded(
                flex: 1,
                child: _buildInventoryStatusChart(data),
              ),
              const SizedBox(width: 24),
            ],
            Expanded(
              flex: 2,
              child: _ReportTable(
                title: 'Product-wise Inventory Distribution',
                columns: const ['Product', 'SKU', 'Quantity', 'In (Period)', 'Out (Period)', 'Value', 'Status'],
                widths: const {0: 2.5, 1: 1.2, 2: 1.0, 3: 1.0, 4: 1.0, 5: 1.2, 6: 1.5},
                rows: rows.map<List<dynamic>>((r) => [
                  r['productName'] ?? '-',
                  r['sku'] ?? '-',
                  r['quantity'] ?? 0,
                  '+${r['inStock'] ?? 0}',
                  '-${r['outStock'] ?? 0}',
                  _fmt(r['value']),
                  r['status'] ?? '-',
                ]).toList(),
                highlightCol: 2,
                statusCol: 6,
                statusColorFn: (v) {
                  if (v == 'Available') return Colors.green;
                  if (v == 'Low Stock') return Colors.orange;
                  if (v == 'Out of Stock') return Colors.red;
                  return Colors.grey;
                },
              ),
            ),
          ],
        ),
        if (isMobile) ...[
          const SizedBox(height: 24),
          _buildInventoryStatusChart(data),
        ],
      ]);
  }

  Widget _buildInventoryStatusChart(Map<String, dynamic> data) {
    final double low = (data['lowStock'] ?? 0).toDouble();
    final double out = (data['outOfStock'] ?? 0).toDouble();
    final double total = (data['data'] as List? ?? []).length.toDouble();
    final double available = total - low - out;

    if (total == 0) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(20),
      height: 440,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          const Text('Inventory Health', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 32),
          Expanded(
            child: PieChart(
              PieChartData(
                sectionsSpace: 4,
                centerSpaceRadius: 50,
                sections: [
                  if (available > 0)
                    PieChartSectionData(
                      color: Colors.green.shade500,
                      value: available,
                      title: '${((available / total) * 100).toInt()}%',
                      radius: 60,
                      titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  if (low > 0)
                    PieChartSectionData(
                      color: Colors.orange.shade500,
                      value: low,
                      title: '${((low / total) * 100).toInt()}%',
                      radius: 60,
                      titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  if (out > 0)
                    PieChartSectionData(
                      color: Colors.red.shade500,
                      value: out,
                      title: '${((out / total) * 100).toInt()}%',
                      radius: 60,
                      titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          _buildChartLegend('Available', Colors.green.shade500),
          _buildChartLegend('Low Stock', Colors.orange.shade500),
          _buildChartLegend('Out of Stock', Colors.red.shade500),
        ],
      ),
    );
  }

  void _showPartyTransactionsDialog(String? partyId, String partyName) {
    showDialog(
      context: context,
      builder: (context) => _PartyTransactionsDialog(
        partyId: partyId,
        partyName: partyName,
        startDate: _startDate,
        endDate: _endDate,
        warehouseId: _selectedWarehouseId,
        reportService: _reportService,
      ),
    );
  }

  Widget _buildChartLegend(String label, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────
  //  HELPERS
  // ──────────────────────────────────────────────────────────
  String _fmt(dynamic val) {
    if (val == null) return '₹0';
    final n = (val is num) ? val.toDouble() : double.tryParse(val.toString()) ?? 0;
    if (n >= 10000000) return '₹${(n / 10000000).toStringAsFixed(2)}Cr';
    if (n >= 100000) return '₹${(n / 100000).toStringAsFixed(2)}L';
    if (n >= 1000) return '₹${(n / 1000).toStringAsFixed(1)}K';
    return '₹${n.toStringAsFixed(0)}';
  }

  String _fmtDate(dynamic raw) {
    if (raw == null) return '-';
    try {
      return DateFormat('dd MMM yy').format(DateTime.parse(raw.toString()).toLocal());
    } catch (_) {
      return '-';
    }
  }

  String _fmtDateStr(dynamic raw) {
    if (raw == null) return '-';
    try {
      return DateFormat('dd MMM yy').format(DateTime.parse(raw.toString()));
    } catch (_) {
      return raw.toString();
    }
  }

  String _fmtMonth(dynamic raw) {
    if (raw == null) return '-';
    try {
      final parts = raw.toString().split('-');
      if (parts.length < 2) return raw.toString();
      final dt = DateTime(int.parse(parts[0]), int.parse(parts[1]));
      return DateFormat('MMM yyyy').format(dt);
    } catch (_) {
      return raw.toString();
    }
  }
}

// ═══════════════════════════════════════════════════════════
//  DIIALOG: PARTY TRANSACTIONS
// ═══════════════════════════════════════════════════════════
class _PartyTransactionsDialog extends StatefulWidget {
  final String? partyId;
  final String partyName;
  final DateTime startDate;
  final DateTime endDate;
  final String? warehouseId;
  final ReportService reportService;

  const _PartyTransactionsDialog({
    this.partyId,
    required this.partyName,
    required this.startDate,
    required this.endDate,
    this.warehouseId,
    required this.reportService,
  });

  @override
  State<_PartyTransactionsDialog> createState() => _PartyTransactionsDialogState();
}

class _PartyTransactionsDialogState extends State<_PartyTransactionsDialog> {
  bool _loading = true;
  List<dynamic> _transactions = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    try {
      final res = await widget.reportService.getSalesReportDetailed(
        startDate: widget.startDate,
        endDate: widget.endDate,
        warehouseId: widget.warehouseId,
        customerId: widget.partyId,
        customerName: widget.partyName,
      );
      if (mounted) {
        setState(() {
          _transactions = List<dynamic>.from(res['data'] ?? []);
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _exportToExcel() async {
    if (_transactions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No data available to export')),
      );
      return;
    }

    final excel = excel_pkg.Excel.createExcel();
    final sheetName = 'Transactions';
    excel.rename('Sheet1', sheetName);
    final sheet = excel[sheetName];

    // 1. Define Headers
    final headers = ['Date', 'Invoice', 'Product', 'Qty', 'Total', 'Status'];
    sheet.appendRow(headers.map((h) => excel_pkg.TextCellValue(h)).toList());

    // 2. Add Data Rows
    double grandTotal = 0;
    for (var t in _transactions) {
      final total = (t['total'] ?? 0).toDouble();
      grandTotal += total;
      sheet.appendRow([
        excel_pkg.TextCellValue(_fmtLedgerDate(t['date'])),
        excel_pkg.TextCellValue(t['invoiceNumber']?.toString() ?? '-'),
        excel_pkg.TextCellValue(t['productName']?.toString() ?? '-'),
        excel_pkg.IntCellValue(t['quantity'] ?? 0),
        excel_pkg.DoubleCellValue(total),
        excel_pkg.TextCellValue(t['status']?.toString() ?? '-'),
      ]);
    }

    // 2.5 Add Grand Total Row
    sheet.appendRow([
      excel_pkg.TextCellValue('GRAND TOTAL'),
      excel_pkg.TextCellValue(''),
      excel_pkg.TextCellValue(''),
      excel_pkg.TextCellValue(''),
      excel_pkg.DoubleCellValue(grandTotal),
      excel_pkg.TextCellValue(''),
    ]);

    // 3. Trigger Web Download
    final fileBytes = excel.save();
    if (fileBytes != null) {
      final fileName = 'Transactions_${widget.partyName}_${DateFormat('dd_MMM_yy').format(DateTime.now())}.xlsx';
      final blob = html.Blob([fileBytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);
      html.AnchorElement(href: url)
        ..setAttribute("download", fileName)
        ..click();
      html.Url.revokeObjectUrl(url);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Transactions for ${widget.partyName} Downloaded')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.8,
        height: MediaQuery.of(context).size.height * 0.8,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Ledger Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('FIX EV TECHNOLOGIES PVT LTD',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 1.1)),
                      const Text('704, 7th Floor Palm Court Sector 16, MG Road Gurugram',
                          style: TextStyle(fontSize: 11, color: AppColors.textGray)),
                      const SizedBox(height: 12),
                      Text(widget.partyName.toUpperCase(),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const Text('Ledger Account',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 4),
                      Text(
                        'Period: ${DateFormat('dd-MMM-yy').format(widget.startDate)} to ${DateFormat('dd-MMM-yy').format(widget.endDate)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    IconButton(
                      onPressed: _exportToExcel,
                      icon: const Icon(Icons.file_download_outlined),
                      color: AppColors.primary,
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 32, thickness: 1, color: Colors.black),
            
            // Ledger Table Headers
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              decoration: const BoxDecoration(
                border: Border.symmetric(horizontal: BorderSide(color: Colors.black54, width: 0.5)),
              ),
              child: Row(
                children: [
                  _ledgerCell('Date', flex: 2, bold: true),
                  _ledgerCell('Particulars', flex: 3, bold: true),
                  _ledgerCell('Vch Type', flex: 2, bold: true),
                  _ledgerCell('Vch No.', flex: 2, bold: true),
                  _ledgerCell('Status', flex: 2, bold: true),
                  _ledgerCell('Debit', flex: 2, bold: true, align: TextAlign.right),
                  _ledgerCell('Credit', flex: 2, bold: true, align: TextAlign.right),
                ],
              ),
            ),

            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
                      : ListView(
                          children: [
                            // Opening Balance (Conceptual)
                            _ledgerRow('', 'Opening Balance', '', '', debit: 0, credit: 0, isBold: true),
                            ..._buildLedgerEntries(),
                            // Closing Balance Calculation
                            _buildClosingBalanceRow(),
                          ],
                        ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildLedgerEntries() {
    List<Widget> entries = [];
    
    // Sort transactions by date
    final sorted = List.from(_transactions);
    sorted.sort((a, b) => (a['date'] ?? '').toString().compareTo((b['date'] ?? '').toString()));

    for (var t in sorted) {
      final double amount = (t['total'] ?? 0).toDouble();
      final date = _fmtLedgerDate(t['date']);
      final invNo = t['invoiceNumber']?.toString() ?? '-';
      final status = t['status']?.toString() ?? 'Pending';
      
      // Sales Entry (Debit)
      entries.add(_ledgerRow(date, 'Sales GST', 'Sales', invNo, status: status, debit: amount));
      
      // If payment received, add a Receipt entry (Credit)
      if (status == 'Payment Received' || status == 'Completed') {
        entries.add(_ledgerRow(date, 'ICICI Bank', 'Receipt', '', status: 'Received', credit: amount));
      }
    }
    return entries;
  }

  Widget _buildClosingBalanceRow() {
    double totalDebit = 0;
    double totalCredit = 0;
    
    for (var t in _transactions) {
      totalDebit += (t['total'] ?? 0).toDouble();
      if (t['status'] == 'Payment Received' || t['status'] == 'Completed') {
        totalCredit += (t['total'] ?? 0).toDouble();
      }
    }

    final double balance = (totalDebit - totalCredit).abs();
    final bool isDebitBalance = totalDebit > totalCredit;

    return Column(
      children: [
        const Divider(color: Colors.black54),
        _ledgerRow('', 'Closing Balance', '', '', 
            debit: isDebitBalance ? 0 : balance, 
            credit: isDebitBalance ? balance : 0, 
            isBold: true),
        const Divider(thickness: 1, color: Colors.black),
        _ledgerRow('', '', '', '', debit: totalDebit > totalCredit ? totalDebit : totalCredit, 
            credit: totalDebit > totalCredit ? totalDebit : totalCredit, isBold: true),
      ],
    );
  }

  Widget _ledgerRow(String date, String particular, String type, String vchNo, 
      {String status = '', double debit = 0, double credit = 0, bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      child: Row(
        children: [
          _ledgerCell(date, flex: 2, bold: isBold),
          _ledgerCell(particular, flex: 3, bold: isBold),
          _ledgerCell(type, flex: 2, bold: isBold),
          _ledgerCell(vchNo, flex: 2, bold: isBold),
          _ledgerCell(status, flex: 2, bold: isBold, color: _getStatusColor(status)),
          _ledgerCell(debit > 0 ? _fmtNum(debit) : '', flex: 2, align: TextAlign.right, bold: isBold),
          _ledgerCell(credit > 0 ? _fmtNum(credit) : '', flex: 2, align: TextAlign.right, bold: isBold),
        ],
      ),
    );
  }

  Widget _ledgerCell(String text, {int flex = 1, TextAlign align = TextAlign.left, bool bold = false, Color? color}) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Text(
          text,
          textAlign: align,
          style: TextStyle(
            fontSize: 10,
            color: color,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );
  }

  Color? _getStatusColor(String status) {
    if (status == 'Completed' || status == 'Received' || status == 'Payment Received') return Colors.green.shade700;
    if (status == 'Cancelled') return Colors.red.shade700;
    if (status == 'Pending' || status == 'Processing') return Colors.orange.shade700;
    return null;
  }

  String _fmtLedgerDate(dynamic raw) {
    if (raw == null) return '';
    try {
      return DateFormat('dd-MMM-yy').format(DateTime.parse(raw.toString()).toLocal());
    } catch (_) {
      return '';
    }
  }

  String _fmtNum(double val) {
    final formatter = NumberFormat("#,##,##0.00", "en_IN");
    return formatter.format(val);
  }
}

// ═══════════════════════════════════════════════════════════
//  REUSABLE WIDGETS
// ═══════════════════════════════════════════════════════════

// ── Summary card data model ──
class _CardData {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String sub;
  const _CardData({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.sub,
  });
}

// ── Summary row of cards ──
class _SummaryRow extends StatelessWidget {
  final List<_CardData> cards;
  const _SummaryRow({required this.cards});

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    if (isMobile) {
      return Column(
        children: cards.map((c) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _SummaryCard(data: c),
        )).toList(),
      );
    }
    return Row(
      children: cards.expand((c) => [
        Expanded(child: _SummaryCard(data: c)),
        if (c != cards.last) const SizedBox(width: 14),
      ]).toList(),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final _CardData data;
  const _SummaryCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))
        ],
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: data.color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(data.icon, color: data.color, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(data.label,
                  style: const TextStyle(color: AppColors.textGray, fontSize: 11, fontWeight: FontWeight.w500),
                  maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 3),
              Text(data.value,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: AppColors.textBlack),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              if (data.sub.isNotEmpty)
                Text(data.sub, style: const TextStyle(fontSize: 10, color: AppColors.textGray), maxLines: 1),
            ],
          ),
        ),
      ]),
    );
  }
}

// ── Report Table Widget ──
class _ReportTable extends StatelessWidget {
  final String title;
  final List<String> columns;
  final Map<int, double> widths;
  final List<List<dynamic>> rows;
  final int? highlightCol;
  final int? statusCol;
  final Color Function(String)? statusColorFn;
  final int? profitLossCol;
  final List<double>? profitLossData;
  final Function(int)? onRowTap;

  const _ReportTable({
    required this.title,
    required this.columns,
    required this.widths,
    required this.rows,
    this.highlightCol,
    this.statusCol,
    this.statusColorFn,
    this.profitLossCol,
    this.profitLossData,
    this.onRowTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Row(children: [
            Container(
              width: 4, height: 18,
              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(4)),
            ),
            const SizedBox(width: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textBlack)),
            const Spacer(),
            Text('${rows.length} records', style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
          ]),
        ),
        const Divider(height: 1, color: Color(0xFFF0F0F0)),
        if (rows.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.inbox_outlined, size: 40, color: AppColors.textGray),
                  SizedBox(height: 8),
                  Text('No data for selected period', style: TextStyle(color: AppColors.textGray, fontSize: 13)),
                ],
              ),
            ),
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width - 300),
              child: Table(
                columnWidths: {for (final e in widths.entries) e.key: FlexColumnWidth(e.value)},
                children: [
                  // Header
                  TableRow(
                    decoration: const BoxDecoration(color: Color(0xFFF8F9FC)),
                    children: columns.map((label) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppColors.textGray, letterSpacing: 0.4)),
                    )).toList(),
                  ),
                  // Rows
                  ...rows.asMap().entries.map((entry) {
                    final rowIdx = entry.key;
                    final row = entry.value;
                    return TableRow(
                      decoration: BoxDecoration(
                        color: rowIdx.isOdd ? const Color(0xFFFBFBFE) : Colors.white,
                        border: const Border(bottom: BorderSide(color: Color(0xFFF0F0F0))),
                      ),
                      children: row.asMap().entries.map((cellEntry) {
                        final colIdx = cellEntry.key;
                        final cell = cellEntry.value;
                        final cellStr = cell?.toString() ?? '-';


                        return TableCell(
                          verticalAlignment: TableCellVerticalAlignment.middle,
                          child: InkWell(
                            onTap: onRowTap != null ? () => onRowTap!(rowIdx) : null,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              child: _buildCellContent(colIdx, cellStr, rowIdx),
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  }),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
      ]),
    );
  }
  Widget _buildCellContent(int colIdx, String cellStr, int rowIdx) {
    if (statusCol != null && colIdx == statusCol && statusColorFn != null) {
      final color = statusColorFn!(cellStr);
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          cellStr,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    if (profitLossCol != null &&
        colIdx == profitLossCol &&
        profitLossData != null &&
        rowIdx < profitLossData!.length) {
      final isPos = profitLossData![rowIdx] >= 0;
      return Text(
        '${isPos ? "+" : "-"}$cellStr',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: isPos ? Colors.green.shade700 : Colors.red.shade600,
        ),
      );
    }

    return Text(
      cellStr,
      style: TextStyle(
        fontSize: 12,
        fontWeight: colIdx == highlightCol ? FontWeight.bold : FontWeight.normal,
        color: colIdx == highlightCol ? AppColors.textBlack : const Color(0xFF555555),
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}
