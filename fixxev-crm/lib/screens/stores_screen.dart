import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';
import 'franchise_detail_screen.dart';
import '../widgets/franchise_dialogs.dart';

import 'package:shared_preferences/shared_preferences.dart';

class StoresScreen extends StatefulWidget {
  const StoresScreen({super.key});

  @override
  State<StoresScreen> createState() => _StoresScreenState();
}

class _StoresScreenState extends State<StoresScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> _stores = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _role = 'super_admin';
  String? _myStoreId;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    await _loadSessionInfo();
    await _fetchStores();
  }

  Future<void> _loadSessionInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _role = prefs.getString('role') ?? 'super_admin';
      _myStoreId = prefs.getString('storeId');
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchStores() async {
    try {
      final stores = await _apiService.getStores();
      if (mounted) {
        setState(() {
          _stores = stores;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching stores: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _createFranchise(Map<String, dynamic> data) async {
    try {
      await _apiService.createStore(data);
      _fetchStores();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Franchise created successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating franchise: $e')),
        );
      }
    }
  }

  Future<void> _updateFranchise(String id, Map<String, dynamic> data) async {
    try {
      await _apiService.updateStore(id, data);
      _fetchStores();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Franchise updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating franchise: $e')),
        );
      }
    }
  }

  Future<void> _deleteFranchise(String id) async {
    try {
      await _apiService.deleteStore(id);
      _fetchStores();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Franchise deleted successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting franchise: $e')),
        );
      }
    }
  }

  List<dynamic> get _filteredStores {
    List<dynamic> filtered = _stores;
    if (_role == 'franchise_admin' && _myStoreId != null) {
      filtered = filtered.where((s) => s['_id'] == _myStoreId).toList();
    }
    if (_searchQuery.isEmpty) return filtered;
    return filtered.where((store) {
      final name = (store['name'] ?? '').toString().toLowerCase();
      final owner = (store['ownerName'] ?? '').toString().toLowerCase();
      final location = (store['location'] ?? '').toString().toLowerCase();
      final query = _searchQuery.toLowerCase();
      return name.contains(query) ||
          owner.contains(query) ||
          location.contains(query);
    }).toList();
  }

  Widget _buildPageHeader(bool isMobile) {
    bool isFranchiseAdmin = _role == 'franchise_admin';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isFranchiseAdmin ? 'My Franchise' : 'Our Franchises',
                  style: TextStyle(
                    fontSize: isMobile ? 24 : 32,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textBlack,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isFranchiseAdmin
                      ? 'View and manage your franchise details'
                      : 'Manage and monitor all ${_stores.length} active franchise locations',
                  style: const TextStyle(
                    color: AppColors.textGray,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            if (!isMobile && !isFranchiseAdmin)
              ElevatedButton.icon(
                onPressed: () {
                  FranchiseDialogs.showFranchiseDialog(context,
                      onSave: _createFranchise);
                },
                icon: const Icon(Icons.add_business_outlined,
                    color: Colors.white, size: 20),
                label: const Text('Add New Franchise',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),
        _buildFilterBar(isMobile),
      ],
    );
  }

  Widget _buildFilterBar(bool isMobile) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.grey.withOpacity(0.1)),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              decoration: const InputDecoration(
                hintText: 'Search by name, owner or location...',
                border: InputBorder.none,
                icon: Icon(Icons.search, size: 20, color: AppColors.textGray),
                hintStyle: TextStyle(fontSize: 14, color: AppColors.textGray),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        _buildFilterButton(Icons.filter_list, 'Filters'),
        const SizedBox(width: 12),
        _buildFilterButton(Icons.sort, 'Sort'),
      ],
    );
  }

  Widget _buildFilterButton(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textBlack),
          const SizedBox(width: 8),
          Text(label,
              style:
                  const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);

    return Scaffold(
      drawer: !isDesktop
          ? const Drawer(
              child: Sidebar(activePage: 'Franchises', isDrawer: true))
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop)
            const SizedBox(
                width: 250, child: Sidebar(activePage: 'Franchises')),
          Expanded(
            child: Container(
              color: AppColors.mainBackground,
              child: SingleChildScrollView(
                padding: EdgeInsets.all(isMobile ? 16 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DashboardHeader(
                      onSearch: (query) {
                        setState(() {
                          _searchQuery = query;
                          _searchController.text = query;
                        });
                      },
                    ),
                    const SizedBox(height: 32),
                    _buildPageHeader(isMobile),
                    if (isMobile) ...[
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            FranchiseDialogs.showFranchiseDialog(context,
                                onSave: _createFranchise);
                          },
                          icon: const Icon(Icons.add_business_outlined,
                              color: Colors.white, size: 20),
                          label: const Text('Add New Franchise',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    _isLoading
                        ? const Center(
                            child: Padding(
                            padding: EdgeInsets.all(100.0),
                            child: CircularProgressIndicator(),
                          ))
                        : _filteredStores.isEmpty
                            ? const Center(child: Text('No stores found'))
                            : LayoutBuilder(
                                builder: (context, constraints) {
                                  int crossAxisCount = 3;

                                  if (constraints.maxWidth < 650) {
                                    crossAxisCount = 1;
                                  } else if (constraints.maxWidth < 1200) {
                                    crossAxisCount = 2;
                                  }

                                  return GridView.builder(
                                    itemCount: _filteredStores.length,
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: crossAxisCount,
                                      crossAxisSpacing: 24,
                                      mainAxisSpacing: 24,
                                      childAspectRatio: isDesktop ? 1.5 : 1.3,
                                    ),
                                    itemBuilder: (context, index) {
                                      final store = _filteredStores[index];
                                      return StoreCard(
                                        name: store['name'] ?? 'Unknown',
                                        ownerName: store['ownerName'] ?? 'N/A',
                                        email: store['email'] ?? 'N/A',
                                        location:
                                            store['location'] ?? 'Unknown',
                                        type: store['type'] ?? 'Franchise',
                                        inventory:
                                            '${store['inventoryCount'] ?? 0} Units',
                                        techs:
                                            '${store['techCount'] ?? 0} Techs',
                                        value: '₹0', // Placeholder
                                        status: store['status'] ?? 'Active',
                                        imageColor: AppColors.primary,
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  FranchiseDetailScreen(
                                                franchiseId: store['_id'],
                                              ),
                                            ),
                                          );
                                        },
                                        onEdit: () {
                                          FranchiseDialogs.showFranchiseDialog(
                                            context,
                                            franchise: store,
                                            onSave: (data) => _updateFranchise(
                                                store['_id'], data),
                                          );
                                        },
                                        onDelete: () {
                                          _deleteFranchise(store['_id']);
                                        },
                                      );
                                    },
                                  );
                                },
                              ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StoreCard extends StatefulWidget {
  final String name;
  final String ownerName;
  final String email;
  final String location;
  final String type;
  final String inventory;
  final String techs;
  final String value;
  final String status;
  final Color imageColor;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const StoreCard({
    super.key,
    required this.name,
    required this.ownerName,
    required this.email,
    required this.location,
    required this.type,
    required this.inventory,
    required this.techs,
    required this.value,
    required this.status,
    required this.imageColor,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<StoreCard> createState() => _StoreCardState();
}

class _StoreCardState extends State<StoreCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        transform: _isHovered
            ? (Matrix4.identity()..translate(0, -4, 0))
            : Matrix4.identity(),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _isHovered
                ? AppColors.primary.withOpacity(0.3)
                : Colors.grey.withOpacity(0.1),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: _isHovered
                  ? AppColors.primary.withOpacity(0.1)
                  : Colors.black.withOpacity(0.04),
              blurRadius: _isHovered ? 20 : 12,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.business_center_outlined,
                        color: AppColors.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textBlack,
                              letterSpacing: -0.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.grey.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              widget.type.toUpperCase(),
                              style: TextStyle(
                                color: AppColors.textGray.withOpacity(0.8),
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildStatusBadge(widget.status),
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert,
                          size: 20, color: AppColors.textGray),
                      padding: EdgeInsets.zero,
                      onSelected: (value) {
                        if (value == 'edit') {
                          widget.onEdit();
                        } else if (value == 'delete') {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Delete Franchise'),
                              content: const Text(
                                  'Are you sure you want to delete this franchise? This action cannot be undone.'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () {
                                    widget.onDelete();
                                    Navigator.pop(context);
                                  },
                                  child: const Text('Delete',
                                      style: TextStyle(color: AppColors.error)),
                                ),
                              ],
                            ),
                          );
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined,
                                  size: 18, color: AppColors.primary),
                              SizedBox(width: 12),
                              Text('Edit Details'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline,
                                  size: 18, color: AppColors.error),
                              SizedBox(width: 12),
                              Text('Delete Franchise',
                                  style: TextStyle(color: AppColors.error)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _buildInfoRow(Icons.person_outline, widget.ownerName),
                const SizedBox(height: 10),
                _buildInfoRow(Icons.alternate_email, widget.email),
                const SizedBox(height: 10),
                _buildInfoRow(Icons.location_on_outlined, widget.location),
                const Spacer(),
                const Divider(height: 32, thickness: 1),
                Row(
                  children: [
                    _buildCompactStat(widget.techs, 'Staff', Colors.orange),
                    const SizedBox(width: 16),
                    _buildCompactStat(
                        widget.inventory, 'Stock', AppColors.secondary),
                    const Spacer(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'VALUATION',
                          style: TextStyle(
                              color: AppColors.textGray,
                              fontSize: 10,
                              fontWeight: FontWeight.bold),
                        ),
                        Text(
                          widget.value,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textGray.withOpacity(0.6)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.textGray,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildCompactStat(String value, String label, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label.toUpperCase(),
          style: TextStyle(
            color: AppColors.textGray.withOpacity(0.6),
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(String status) {
    final bool isActive =
        status.toLowerCase() == 'active' || status.toLowerCase() == 'approved';
    final Color color = isActive ? AppColors.secondary : Colors.orange;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            status,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
