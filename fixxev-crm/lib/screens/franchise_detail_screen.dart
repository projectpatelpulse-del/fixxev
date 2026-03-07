import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';
import 'package:intl/intl.dart';

class FranchiseDetailScreen extends StatefulWidget {
  final String franchiseId;
  const FranchiseDetailScreen({super.key, required this.franchiseId});

  @override
  State<FranchiseDetailScreen> createState() => _FranchiseDetailScreenState();
}

class _FranchiseDetailScreenState extends State<FranchiseDetailScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  Map<String, dynamic>? _franchise;
  bool _isLoading = true;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    try {
      final data = await _apiService.getStoreDetail(widget.franchiseId);
      if (mounted) {
        setState(() {
          _franchise = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching franchise detail: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _allocateStock(String productId, int quantity) async {
    try {
      final List<dynamic> currentInvRaw = _franchise!['inventory'] ?? [];
      final List<Map<String, dynamic>> currentInventory = [];

      for (var item in currentInvRaw) {
        if (item is Map) {
          final pid =
              item['product'] is Map ? item['product']['_id'] : item['product'];
          currentInventory.add({
            'product': pid,
            'stock': item['stock'] ?? 0,
          });
        }
      }

      int existingIndex =
          currentInventory.indexWhere((item) => item['product'] == productId);

      if (existingIndex != -1) {
        currentInventory[existingIndex]['stock'] =
            (currentInventory[existingIndex]['stock'] ?? 0) + quantity;
      } else {
        currentInventory.add({
          'product': productId,
          'stock': quantity,
        });
      }

      await _apiService
          .updateStore(widget.franchiseId, {'inventory': currentInventory});
      await _fetchDetails();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Stock allocated successfully!')),
        );
      }
    } catch (e) {
      debugPrint('Error allocating stock: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to allocate stock: $e')),
        );
      }
    }
  }

  void _showAllocateStockDialog({String? initialProductSearch}) {
    String? selectedProductId;
    dynamic selectedProduct;
    String searchQuery = initialProductSearch ?? '';
    final quantityController = TextEditingController(text: '10');
    bool isSaving = false;
    List<dynamic> allProducts = [];
    bool isFetchingProducts = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) {
          if (isFetchingProducts && allProducts.isEmpty) {
            _apiService.getProducts(limit: 100).then((resp) {
              if (ctx.mounted) {
                setStateDialog(() {
                  allProducts = resp['products'] ?? [];
                  isFetchingProducts = false;
                  // If we had an initial search, try to pre-select if exactly 1 match
                  if (initialProductSearch != null &&
                      selectedProductId == null) {
                    final matches = allProducts.where((p) => p['name']
                        .toString()
                        .toLowerCase()
                        .contains(initialProductSearch.toLowerCase()));
                    if (matches.length == 1) {
                      selectedProduct = matches.first;
                      selectedProductId = matches.first['_id'];
                    }
                  }
                });
              }
            }).catchError((e) {
              if (ctx.mounted) setStateDialog(() => isFetchingProducts = false);
            });
          }

          final filteredProducts = allProducts.where((p) {
            final name = p['name']?.toString().toLowerCase() ?? '';
            return name.contains(searchQuery.toLowerCase());
          }).toList();

          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: const Text('Allocate Stock',
                style: TextStyle(fontWeight: FontWeight.bold)),
            content: SizedBox(
              width: 500,
              child: isFetchingProducts
                  ? const SizedBox(
                      height: 200,
                      child: Center(child: CircularProgressIndicator()))
                  : SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (selectedProductId == null) ...[
                            TextField(
                              onChanged: (val) =>
                                  setStateDialog(() => searchQuery = val),
                              decoration: InputDecoration(
                                hintText: 'Search product...',
                                prefixIcon: const Icon(Icons.search),
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              constraints: const BoxConstraints(maxHeight: 250),
                              decoration: BoxDecoration(
                                color: Colors.grey[50],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey[200]!),
                              ),
                              child: filteredProducts.isEmpty
                                  ? const Center(
                                      child: Padding(
                                      padding: EdgeInsets.all(24),
                                      child: Text('No products found'),
                                    ))
                                  : ListView.builder(
                                      shrinkWrap: true,
                                      itemCount: filteredProducts.length,
                                      itemBuilder: (context, index) {
                                        final p = filteredProducts[index];
                                        return ListTile(
                                          leading: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(6),
                                            child: Image.network(
                                              ApiService.getImageUrl(
                                                  p['image']),
                                              width: 36,
                                              height: 36,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) =>
                                                  const Icon(Icons.inventory_2),
                                            ),
                                          ),
                                          title: Text(p['name'] ?? ''),
                                          subtitle: Text('₹${p['price'] ?? 0}'),
                                          trailing: const Icon(
                                              Icons.add_circle_outline,
                                              color: AppColors.primary),
                                          onTap: () {
                                            setStateDialog(() {
                                              selectedProduct = p;
                                              selectedProductId = p['_id'];
                                            });
                                          },
                                        );
                                      },
                                    ),
                            ),
                          ] else ...[
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: AppColors.primary.withOpacity(0.1)),
                              ),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.network(
                                      ApiService.getImageUrl(
                                          selectedProduct['image']),
                                      width: 48,
                                      height: 48,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          const Icon(Icons.inventory_2),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(selectedProduct['name'] ?? '',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15)),
                                        Text(
                                            '₹${selectedProduct['price'] ?? 0}',
                                            style: const TextStyle(
                                                color: AppColors.primary,
                                                fontWeight: FontWeight.w600)),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.close),
                                    onPressed: () => setStateDialog(() {
                                      selectedProductId = null;
                                      selectedProduct = null;
                                    }),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                            TextField(
                              controller: quantityController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'Quantity to Allocate',
                                prefixIcon: const Icon(Icons.numbers),
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel',
                    style: TextStyle(color: AppColors.textGray)),
              ),
              ElevatedButton(
                onPressed: (selectedProductId == null || isSaving)
                    ? null
                    : () async {
                        setStateDialog(() => isSaving = true);
                        final qty = int.tryParse(quantityController.text) ?? 0;
                        if (qty <= 0) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(
                                content: Text('Please enter a valid quantity')),
                          );
                          setStateDialog(() => isSaving = false);
                          return;
                        }
                        await _allocateStock(selectedProductId!, qty);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Text('Confirm Allocation'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_franchise == null) {
      return const Scaffold(body: Center(child: Text('Franchise not found')));
    }

    return Scaffold(
      backgroundColor: AppColors.mainBackground,
      appBar: AppBar(
        title: Text(_franchise!['name'] ?? 'Franchise Details'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textBlack,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          _buildHeader(),
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textGray,
              indicatorColor: AppColors.primary,
              indicatorWeight: 3,
              labelStyle:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              unselectedLabelStyle:
                  const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
              tabs: const [
                Tab(text: 'Overview'),
                Tab(text: 'Inventory & Stock'),
                Tab(text: 'Performance'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(),
                _buildInventoryTab(),
                _buildPerformanceTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primary.withOpacity(0.1)),
            ),
            child: const Icon(Icons.business_center_outlined,
                color: AppColors.primary, size: 40),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _franchise!['name'] ?? '',
                      style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5),
                    ),
                    const SizedBox(width: 12),
                    _buildStatusBadge(_franchise!['status'] ?? 'Active'),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.person_outline,
                        size: 16, color: AppColors.textGray),
                    const SizedBox(width: 6),
                    Text(
                      'Owner: ${_franchise!['ownerName'] ?? 'N/A'}',
                      style: const TextStyle(
                          color: AppColors.textGray,
                          fontSize: 14,
                          fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(width: 20),
                    const Icon(Icons.location_on_outlined,
                        size: 16, color: AppColors.textGray),
                    const SizedBox(width: 6),
                    Text(
                      _franchise!['location'] ??
                          _franchise!['city'] ??
                          'Unknown',
                      style: const TextStyle(
                          color: AppColors.textGray,
                          fontSize: 14,
                          fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (Responsive.isDesktop(context))
            Row(
              children: [
                _buildHeaderStat('Valuation', '₹0', AppColors.primary,
                    Icons.account_balance_wallet_outlined),
                const SizedBox(width: 16),
                _buildHeaderStat('Inventory', '${_calculateTotalStock()} Units',
                    AppColors.secondary, Icons.inventory_2_outlined),
                const SizedBox(width: 16),
                _buildHeaderStat(
                    'Technicians',
                    '${_franchise!['technicianCount'] ?? 0}',
                    Colors.orange,
                    Icons.engineering_outlined),
              ],
            ),
        ],
      ),
    );
  }

  int _calculateTotalStock() {
    final inventory = _franchise!['inventory'] as List?;
    if (inventory == null) return 0;
    return inventory.fold(0, (sum, item) => sum + (item['stock'] as int? ?? 0));
  }

  Widget _buildHeaderStat(
      String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: color.withOpacity(0.8),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textBlack,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color = status == 'Active' ? AppColors.secondary : Colors.orange;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            status,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab() {
    final bool isDesktop = Responsive.isDesktop(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionHeader(
                          'General Information', Icons.info_outline),
                      const SizedBox(height: 16),
                      _buildInfoCardGroup([
                        _buildModernInfoItem(
                            'Owner Name',
                            _franchise!['ownerName'] ?? 'N/A',
                            Icons.person_outline),
                        _buildModernInfoItem(
                            'Email Address',
                            _franchise!['email'] ?? 'N/A',
                            Icons.alternate_email),
                        _buildModernInfoItem(
                            'Mobile Number',
                            _franchise!['mobile'] ?? 'N/A',
                            Icons.phone_android_outlined),
                      ]),
                      const SizedBox(height: 32),
                      _buildSectionHeader('Business Identification',
                          Icons.verified_user_outlined),
                      const SizedBox(height: 16),
                      _buildInfoCardGroup([
                        _buildModernInfoItem(
                            'GST Number',
                            _franchise!['gstNumber'] ?? 'N/A',
                            Icons.receipt_long_outlined),
                        _buildModernInfoItem(
                            'Category',
                            _franchise!['category'] ?? 'N/A',
                            Icons.business_outlined),
                        _buildModernInfoItem(
                            'Business Experience',
                            '${_franchise!['yearsInBusiness'] ?? 'N/A'} Years',
                            Icons.history_edu_outlined),
                        _buildModernInfoItem(
                            'Registration Date',
                            DateFormat('dd MMM yyyy').format(DateTime.parse(
                                _franchise!['joinedDate'] ??
                                    DateTime.now().toString())),
                            Icons.event_available_outlined),
                      ]),
                    ],
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  flex: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionHeader(
                          'Workshop Capacity', Icons.build_circle_outlined),
                      const SizedBox(height: 16),
                      _buildWorkshopStatusCard(),
                      const SizedBox(height: 32),
                      _buildSectionHeader('Available Facilities',
                          Icons.settings_suggest_outlined),
                      const SizedBox(height: 16),
                      _buildFacilitiesView(),
                    ],
                  ),
                ),
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionHeader('General Information', Icons.info_outline),
                const SizedBox(height: 16),
                _buildInfoCardGroup([
                  _buildModernInfoItem('Owner Name',
                      _franchise!['ownerName'] ?? 'N/A', Icons.person_outline),
                  _buildModernInfoItem('Email Address',
                      _franchise!['email'] ?? 'N/A', Icons.alternate_email),
                  _buildModernInfoItem(
                      'Mobile Number',
                      _franchise!['mobile'] ?? 'N/A',
                      Icons.phone_android_outlined),
                ]),
                const SizedBox(height: 32),
                _buildSectionHeader(
                    'Business Identification', Icons.verified_user_outlined),
                const SizedBox(height: 16),
                _buildInfoCardGroup([
                  _buildModernInfoItem(
                      'GST Number',
                      _franchise!['gstNumber'] ?? 'N/A',
                      Icons.receipt_long_outlined),
                  _buildModernInfoItem(
                      'Category',
                      _franchise!['category'] ?? 'N/A',
                      Icons.business_outlined),
                  _buildModernInfoItem(
                      'Business Experience',
                      '${_franchise!['yearsInBusiness'] ?? 'N/A'} Years',
                      Icons.history_edu_outlined),
                ]),
                const SizedBox(height: 32),
                _buildSectionHeader(
                    'Workshop Capacity', Icons.build_circle_outlined),
                const SizedBox(height: 16),
                _buildWorkshopStatusCard(),
                const SizedBox(height: 32),
                _buildSectionHeader(
                    'Available Facilities', Icons.settings_suggest_outlined),
                const SizedBox(height: 16),
                _buildFacilitiesView(),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textBlack,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCardGroup(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: children.asMap().entries.map((entry) {
          final int idx = entry.key;
          final Widget widget = entry.value;
          return Column(
            children: [
              widget,
              if (idx < children.length - 1)
                Divider(
                    height: 1, color: Colors.grey.withOpacity(0.1), indent: 56),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildModernInfoItem(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: AppColors.primary),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textGray,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.textBlack,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkshopStatusCard() {
    final details = _franchise!['workshopDetails'] ?? {};
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primary.withOpacity(0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildWorkshopStatRow('Workshop Type',
              details['workshopType'] ?? 'N/A', Icons.home_repair_service),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: Colors.white24),
          ),
          _buildWorkshopStatRow('Daily Capacity',
              '${details['maxVehiclesPerDay'] ?? 0} Vehicles', Icons.speed),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: Colors.white24),
          ),
          _buildWorkshopStatRow(
              'Technicians',
              '${_franchise!['technicianCount'] ?? 0} Staff',
              Icons.people_outline),
        ],
      ),
    );
  }

  Widget _buildWorkshopStatRow(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.white70),
        const SizedBox(width: 12),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildFacilitiesView() {
    final details = _franchise!['workshopDetails'] ?? {};
    final facilities = details['facilities'] ?? {};
    final activeFacilities =
        facilities.entries.where((e) => e.value == true).toList();

    if (activeFacilities.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.withOpacity(0.1)),
        ),
        child: const Center(
          child: Text(
            'No facilities listed',
            style: TextStyle(color: AppColors.textGray, fontSize: 14),
          ),
        ),
      );
    }

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: activeFacilities.map<Widget>((e) {
        String label = '';
        IconData icon = Icons.check_circle_outline;

        switch (e.key) {
          case 'pickupDrop':
            label = 'Pickup & Drop';
            icon = Icons.local_shipping_outlined;
            break;
          case 'evCharging':
            label = 'EV Charging';
            icon = Icons.ev_station_outlined;
            break;
          case 'spareParts':
            label = 'Spare Parts';
            icon = Icons.settings_input_component_outlined;
            break;
          case 'softwareDiagnostics':
            label = 'Software Diagnostics';
            icon = Icons.computer_outlined;
            break;
          default:
            label = e.key.toString();
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary.withOpacity(0.1)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textBlack,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildInventoryTab() {
    final inventory = _franchise!['inventory'] as List? ?? [];

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Stock Details & Products',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              ElevatedButton.icon(
                onPressed: () => _showAllocateStockDialog(),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Allocate Stock'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (inventory.isEmpty)
            _buildEmptyInventory()
          else
            _buildInventoryTable(inventory),
        ],
      ),
    );
  }

  Widget _buildEmptyInventory() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inventory_2_outlined, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text('No products allocated to this franchise yet.',
              style: TextStyle(color: AppColors.textGray)),
          const SizedBox(height: 24),
          // Suggested products for allocation
          const Text('Suggested Products for Initial Stock:',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              _buildSuggestionChip('EV Battery 48V'),
              _buildSuggestionChip('Charging Controller'),
              _buildSuggestionChip('Motor Sensor Kit'),
              _buildSuggestionChip('Brake Pads (Set)'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestionChip(String label) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 11)),
      backgroundColor: Colors.white,
      side: BorderSide(color: Colors.grey[200]!),
      avatar: const Icon(Icons.add_circle_outline,
          size: 16, color: AppColors.primary),
      onPressed: () => _showAllocateStockDialog(initialProductSearch: label),
    );
  }

  Widget _buildInventoryTable(List inventory) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.grey.withOpacity(0.05),
        ),
        child: DataTable(
          headingRowHeight: 56,
          headingRowColor:
              WidgetStateProperty.all(AppColors.primary.withOpacity(0.03)),
          dataRowMaxHeight: 64,
          columnSpacing: 24,
          columns: [
            DataColumn(label: _buildTableHeader('Product')),
            DataColumn(label: _buildTableHeader('Category')),
            DataColumn(label: _buildTableHeader('Stock')),
            DataColumn(label: _buildTableHeader('Unit Price')),
            DataColumn(label: _buildTableHeader('Total Value')),
            DataColumn(label: _buildTableHeader('Status')),
          ],
          rows: inventory.map((item) {
            final product = item['product'] ?? {};
            final stock = item['stock'] ?? 0;
            final price = product['price'] ?? 0;
            final total = stock * price;

            return DataRow(cells: [
              DataCell(Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[100]!),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        product['image'] ?? '',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Icon(
                            Icons.image_not_supported,
                            size: 18,
                            color: Colors.grey[300]),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        product['name'] ?? 'Unknown',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      Text(
                        'ID: ${product['_id']?.toString().substring(0, 8).toUpperCase() ?? 'N/A'}',
                        style: const TextStyle(
                            color: AppColors.textGray, fontSize: 10),
                      ),
                    ],
                  ),
                ],
              )),
              DataCell(Text(product['categoryName'] ?? 'General',
                  style: const TextStyle(fontSize: 13))),
              DataCell(Text(stock.toString(),
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 13))),
              DataCell(Text('₹$price', style: const TextStyle(fontSize: 13))),
              DataCell(Text('₹$total',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                      fontSize: 13))),
              DataCell(_buildStockStatus(stock)),
            ]);
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildTableHeader(String text) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.bold,
        color: AppColors.textGray,
        letterSpacing: 1.0,
      ),
    );
  }

  Widget _buildStockStatus(int stock) {
    Color color = stock > 20
        ? AppColors.secondary
        : (stock > 5 ? Colors.orange : Colors.red);
    String label = stock > 20 ? 'Optimal' : (stock > 5 ? 'Low' : 'Critical');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
                color: color, fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceTab() {
    return const Center(
        child: Text('Sales & Performance charts coming soon...'));
  }
}
