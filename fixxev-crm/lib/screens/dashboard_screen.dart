import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/stat_section.dart';
import '../widgets/charts_section.dart';
import '../widgets/restock_section.dart';
import '../widgets/product_table.dart';
import '../widgets/right_panel.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';
import 'products_screen.dart';
import 'package:audioplayers/audioplayers.dart';
import '../services/socket_service.dart';
import 'orders_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final ApiService _apiService = ApiService();
  final SocketService _socketService = SocketService();
  final AudioPlayer _audioPlayer = AudioPlayer();
  
  Map<String, dynamic> _stats = {};
  List<dynamic> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchStats();
    _initSocket();
  }

  void _initSocket() {
    _socketService.initSocket((data) async {
      if (mounted) {
        // Play notification sound
        try {
          await _audioPlayer.play(UrlSource('https://assets.mixkit.co/active_storage/sfx/2869/2869-preview.mp3'));
        } catch (e) {
          debugPrint('Error playing sound: $e');
        }

        setState(() {
          // Add to local notifications list for immediate UI update
          _notifications.insert(0, {
            'id': data['_id'] ?? DateTime.now().millisecondsSinceEpoch,
            'title': 'New Order Received',
            'message': 'Order #${data["orderId"] ?? "Unknown"} from ${data["customerName"] ?? "Customer"}',
            'time': 'Just now',
            'isRead': false,
            'type': 'order',
            'data': data
          });
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('New Order Received! ID: ${data["orderId"] ?? "Unknown"}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'View',
              textColor: Colors.white,
              onPressed: () {
                _navigateToOrder(data);
              },
            ),
          ),
        );
        
        // Refresh full stats
        _fetchStats();
      }
    });
  }

  void _navigateToOrder(dynamic orderData) {
     Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const OrdersScreen(), 
      ),
    );
  }

  @override
  void dispose() {
    _socketService.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _fetchStats() async {
    try {
      final data = await _apiService.getDashboardStats();
      if (mounted) {
        setState(() {
          _stats = data;
          // Merge server notifications with local ones if needed, or just use server's
          // For now, let's prioritize server's but keep local structure if server sends them
          if (data['notifications'] != null) {
            _notifications = List.from(data['notifications']);
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching dashboard stats: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);
    final bool isTablet = Responsive.isTablet(context);

    // Default values if API fails or is loading
    final totalProducts = _stats['totalProducts']?.toString() ?? '...';
    final availableStock = _stats['availableStock']?.toString() ?? '...';
    final lowStock = _stats['lowStock']?.toString() ?? '...';
    final outOfStock = _stats['outOfStock']?.toString() ?? '...';

    return Scaffold(
      drawer: !isDesktop
          ? const Drawer(
              child: Sidebar(activePage: 'Dashboard', isDrawer: true))
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop)
            const SizedBox(width: 250, child: Sidebar(activePage: 'Dashboard')),
          Expanded(
            child: Container(
              color: AppColors.mainBackground,
              child: Column(
                children: [
                  if (_isLoading) const LinearProgressIndicator(),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 4,
                          child: SingleChildScrollView(
                            padding: EdgeInsets.all(isMobile ? 16 : 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                DashboardHeader(
                                  user: _stats['adminProfile'],
                                  notifications: _notifications,
                                  onNotificationTap: (n) {
                                     // Navigate based on notification type
                                     if (n['type'] == 'order' || (n['message'] ?? '').toString().toLowerCase().contains('order')) {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(builder: (_) => const OrdersScreen()),
                                        );
                                     }
                                  },
                                  onSearch: (query) {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ProductsScreen(
                                          searchQuery: query,
                                          user: _stats['adminProfile'],
                                          notifications:
                                              _stats['notifications'],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(height: 24),
                                StatSection(
                                  totalProducts: totalProducts,
                                  availableStock: availableStock,
                                  lowStock: lowStock,
                                  outOfStock: outOfStock,
                                ),
                                const SizedBox(height: 24),
                                ChartsSection(
                                  categoryData: _stats['categoryData'],
                                  ordersData: _stats['ordersChartData'],
                                ),
                                const SizedBox(height: 24),
                                if (isMobile || isTablet)
                                  const Column(
                                    children: [
                                      RestockSection(),
                                      SizedBox(height: 24),
                                      ProductTable(),
                                    ],
                                  )
                                else
                                  const Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                          flex: 2, child: RestockSection()),
                                      SizedBox(width: 24),
                                      Expanded(flex: 3, child: ProductTable()),
                                    ],
                                  ),
                                if (!isDesktop) ...[
                                  const SizedBox(height: 24),
                                  RightPanel(
                                    isEmbedded: true,
                                    orderSources: _stats['orderSourceData'],
                                    recentOrders: _stats['recentOrders'],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (isDesktop)
                          Expanded(
                            flex: 1,
                            child: RightPanel(
                              orderSources: _stats['orderSourceData'],
                              recentOrders: _stats['recentOrders'],
                            ),
                          ),
                      ],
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
}
