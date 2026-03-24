import 'package:flutter/material.dart';
import '../../constants/colors.dart';
import '../../widgets/report_tab_card.dart';
import '../../widgets/dashboard_header.dart';
import '../../widgets/responsive.dart';
import '../../widgets/sidebar.dart';
// Note: We might import screens from report_screen.dart or copy the logic if necessary
// but for now, we'll provide the clean UI as requested.

class ReportDashboard extends StatefulWidget {
  const ReportDashboard({super.key});

  @override
  State<ReportDashboard> createState() => _ReportDashboardState();
}

class _ReportDashboardState extends State<ReportDashboard> {
  ReportType _activeTab = ReportType.party;

  final List<Map<String, dynamic>> _tabs = [
    {
      'type': ReportType.party,
      'title': 'Party',
      'icon': Icons.people_outline,
    },
    {
      'type': ReportType.sales,
      'title': 'Sales',
      'icon': Icons.trending_up,
    },
    {
      'type': ReportType.expense,
      'title': 'Expense',
      'icon': Icons.receipt_long,
    },
    {
      'type': ReportType.purchase,
      'title': 'Purchase',
      'icon': Icons.shopping_cart_outlined,
    },
    {
      'type': ReportType.profitLoss,
      'title': 'P & L',
      'icon': Icons.account_balance,
    },
    {
      'type': ReportType.warehouse,
      'title': 'Warehouse',
      'icon': Icons.warehouse_outlined,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      drawer: !Responsive.isDesktop(context) ? const Sidebar() : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (Responsive.isDesktop(context)) const Sidebar(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DashboardHeader(showSearch: false),
                  const SizedBox(height: 24),
                  const Text(
                    'Reports Center',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textBlack,
                    ),
                  ),
                  const Text(
                    'Detailed analytics across your business',
                    style: TextStyle(color: AppColors.textGray, fontSize: 14),
                  ),
                  const SizedBox(height: 32),
                  
                  // Report Tab Selection
                  _buildTabSelection(),
                  
                  const SizedBox(height: 32),
                  
                  // Report Content Area
                  _buildReportContent(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabSelection() {
    return SizedBox(
      height: 150,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _tabs.length,
        separatorBuilder: (context, index) => const SizedBox(width: 20),
        itemBuilder: (context, index) {
          final tab = _tabs[index];
          final type = tab['type'] as ReportType;
          return ReportTabCard(
            type: type,
            title: tab['title'],
            icon: tab['icon'],
            isActive: _activeTab == type,
            onTap: () {
              setState(() {
                _activeTab = type;
              });
            },
          );
        },
      ),
    );
  }

  Widget _buildReportContent() {
    // Placeholder for content switching
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        children: [
          Icon(
            _tabs.firstWhere((t) => t['type'] == _activeTab)['icon'],
            size: 64,
            color: AppColors.primary.withOpacity(0.5),
          ),
          const SizedBox(height: 20),
          Text(
            '${_tabs.firstWhere((t) => t['type'] == _activeTab)['title']} Report Content',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textBlack,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'This area will dynamically load the report data tables and filters.',
            style: TextStyle(color: AppColors.textGray),
          ),
        ],
      ),
    );
  }
}
