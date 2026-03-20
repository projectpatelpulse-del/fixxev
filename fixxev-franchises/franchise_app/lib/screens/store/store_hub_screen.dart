import 'package:flutter/material.dart';
import 'package:franchise_app/core/app_colors.dart';
import 'package:franchise_app/screens/inventory/inventory_screen.dart';
import 'package:franchise_app/screens/store/store_screen.dart';
import 'package:franchise_app/screens/orders/orders_screen.dart';

class StoreHubScreen extends StatefulWidget {
  const StoreHubScreen({super.key});

  @override
  State<StoreHubScreen> createState() => _StoreHubScreenState();
}

class _StoreHubScreenState extends State<StoreHubScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: TabBar(
                controller: _tabController,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.grey,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: AppColors.primaryBlack,
                ),
                tabs: const [
                  Tab(text: 'Inventory'),
                  Tab(text: 'Store'),
                  Tab(text: 'Orders'),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                InventoryScreen(showAppBar: false),
                StoreScreen(showAppBar: false),
                OrdersScreen(showAppBar: false),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
