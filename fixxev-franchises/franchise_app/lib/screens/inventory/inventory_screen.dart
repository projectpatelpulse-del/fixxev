import 'dart:async';
import 'package:flutter/material.dart';
import 'package:franchise_app/core/api_service.dart';
import 'package:franchise_app/core/app_colors.dart';
import 'package:franchise_app/core/app_text_styles.dart';
import 'package:franchise_app/core/socket_service.dart';
import 'package:franchise_app/models/inventory_model.dart';
import 'package:franchise_app/screens/inventory/widgets/inventory_card.dart';
import 'package:franchise_app/widgets/common/dark_stat_card.dart';
import 'package:go_router/go_router.dart';

class InventoryScreen extends StatefulWidget {
  final bool showAppBar;
  const InventoryScreen({super.key, this.showAppBar = true});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final ApiService _apiService = ApiService();
  StreamSubscription? _inventorySubscription;
  bool _isLoading = true;
  List<InventoryItem> _items = [];
  double _totalValue = 0;
  int _lowStockCount = 0;
  int _outOfStockCount = 0;

  @override
  void initState() {
    super.initState();
    _fetchInventory();
    _inventorySubscription = SocketService().inventoryUpdateStream.listen(
      (_) => _fetchInventory(),
    );
  }

  @override
  void dispose() {
    _inventorySubscription?.cancel();
    super.dispose();
  }

  Future<void> _fetchInventory() async {
    try {
      final profile = await _apiService.getProfile();
      final List<dynamic> inventoryData = profile['inventory'] ?? [];

      final List<InventoryItem> loadedItems = [];
      double totalVal = 0;
      int lowStock = 0;
      int outOfStock = 0;

      for (var item in inventoryData) {
        final product = item['product'];
        if (product == null) continue;

        final stock = item['stock'] ?? 0;
        final price = product['price']?.toDouble() ?? 0.0;

        StockStatus status = StockStatus.inStock;
        if (stock == 0) {
          status = StockStatus.outOfStock;
          outOfStock++;
        } else if (stock < 10) {
          status = StockStatus.lowStock;
          lowStock++;
        }

        loadedItems.add(
          InventoryItem(
            id: product['_id'],
            name: product['name'] ?? 'Unknown',
            sku: product['_id'].toString().substring(0, 8).toUpperCase(),
            category: product['categoryName'] ?? 'General',
            quantity: stock,
            minLevel: 10,
            price: price,
            status: status,
          ),
        );

        totalVal += price * stock;
      }

      if (mounted) {
        setState(() {
          _items = loadedItems;
          _totalValue = totalVal;
          _lowStockCount = lowStock;
          _outOfStockCount = outOfStock;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        // Fallback to mock data if API fails to keep UI alive during dev
        _loadMockData();
      }
    }
  }

  void _loadMockData() {
    setState(() {
      _items = [
        InventoryItem(
          id: 'I-001',
          name: 'Li-Ion Cell (NMC)',
          sku: 'BAT-LIB-001',
          category: 'Battery',
          quantity: 150,
          minLevel: 50,
          price: 450.00,
          status: StockStatus.inStock,
        ),
      ];
      _totalValue = 67500;
      _lowStockCount = 0;
      _outOfStockCount = 0;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: widget.showAppBar
          ? AppBar(
              title: Text('Inventory', style: AppTextStyles.heading2),
              backgroundColor: Colors.white,
              elevation: 0,
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh, color: Colors.black),
                  onPressed: _fetchInventory,
                ),
              ],
            )
          : null,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Top Stats
                Container(
                  height: 185,
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      DarkStatCard(
                        title: 'Total Value',
                        value: '₹${(_totalValue / 1000).toStringAsFixed(1)}k',
                        icon: Icons.currency_rupee,
                      ),
                      const SizedBox(width: 8),
                      DarkStatCard(
                        title: 'Low Stock',
                        value: '$_lowStockCount',
                        icon: Icons.warning_amber,
                        subtext: _lowStockCount > 0 ? 'ORDER NOW' : '',
                      ),
                      const SizedBox(width: 8),
                      DarkStatCard(
                        title: 'Out of Stock',
                        value: '$_outOfStockCount',
                        icon: Icons.remove_shopping_cart,
                      ),
                      const SizedBox(width: 8),
                      const DarkStatCard(
                        title: 'Categories',
                        value: '6',
                        icon: Icons.category,
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: _items.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.inventory_2_outlined,
                                size: 64,
                                color: Colors.grey[200],
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Inventory is empty. Order parts from store!',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _items.length,
                          itemBuilder: (context, index) {
                            return InventoryCard(
                              item: _items[index],
                              onTap: () {
                                context.push(
                                  '/inventory-details/${_items[index].id}',
                                );
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // Add Item manually (optional)
        },
        backgroundColor: AppColors.primaryBlack,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Item', style: TextStyle(color: Colors.white)),
      ),
    );
  }
}
