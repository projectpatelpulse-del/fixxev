import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:franchise_app/core/api_service.dart';
import 'package:franchise_app/core/app_colors.dart';
import 'package:franchise_app/core/app_text_styles.dart';
import 'package:franchise_app/widgets/common/dark_stat_card.dart';
import 'package:image_picker/image_picker.dart';

class ServicesManagementScreen extends StatefulWidget {
  const ServicesManagementScreen({super.key});

  @override
  State<ServicesManagementScreen> createState() =>
      _ServicesManagementScreenState();
}

class _ServicesManagementScreenState extends State<ServicesManagementScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  List<dynamic> _approvedServices = [];
  List<dynamic> _pendingRequests = [];
  List<dynamic> _masterServices = [];

  // Multi-select and Custom services state
  final Set<String> _selectedMasterIds = {};
  final List<Map<String, dynamic>> _customServices = [];

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    try {
      final myServices = await _apiService.getMyServices();
      final allServicesList = await _apiService.getAllServices();

      if (mounted) {
        setState(() {
          _approvedServices = myServices['approved'] ?? [];
          _pendingRequests = myServices['requests'] ?? [];
          _masterServices = allServicesList;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading services: $e')));
      }
    }
  }

  void _showAddServiceDialog() {
    _selectedMasterIds.clear();
    _customServices.clear();

    final approvedIds = _approvedServices.map((s) => s['_id']).toList();
    final pendingIds = _pendingRequests
        .map((r) => r['service']?['_id'])
        .toList();

    final availableServices = _masterServices.where((s) {
      return !approvedIds.contains(s['_id']) && !pendingIds.contains(s['_id']);
    }).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          height: MediaQuery.of(context).size.height * 0.9,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('New Application', style: AppTextStyles.heading2),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const CircleAvatar(
                        backgroundColor: AppColors.scaffoldBackground,
                        child: Icon(Icons.close, size: 20, color: Colors.black),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: DefaultTabController(
                  length: 2,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: TabBar(
                          labelColor: AppColors.primaryBlack,
                          unselectedLabelColor: Colors.grey,
                          indicatorColor: AppColors.primaryGreen,
                          indicatorWeight: 3,
                          tabs: [
                            const Tab(text: 'MASTER LIST'),
                            Tab(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text('CUSTOM'),
                                  if (_customServices.isNotEmpty) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: AppColors.primaryGreen,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(
                                        '${_customServices.length}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: TabBarView(
                          children: [
                            _buildMasterSelectorList(
                              availableServices,
                              setModalState,
                            ),
                            _buildCustomServiceCreator(setModalState),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: ElevatedButton(
                    onPressed:
                        (_selectedMasterIds.isEmpty && _customServices.isEmpty)
                        ? null
                        : () => _submitAllRequests(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlack,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'SUBMIT APPLICATION (${_selectedMasterIds.length + _customServices.length})',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMasterSelectorList(
    List<dynamic> available,
    StateSetter setModalState,
  ) {
    if (available.isEmpty) {
      return const Center(child: Text('No new services available to add'));
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      itemCount: available.length,
      itemBuilder: (context, index) {
        final service = available[index];
        final isSelected = _selectedMasterIds.contains(service['_id']);
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primaryGreen.withOpacity(0.05)
                : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? AppColors.primaryGreen.withOpacity(0.3)
                  : Colors.grey[200]!,
            ),
          ),
          child: CheckboxListTile(
            activeColor: AppColors.primaryGreen,
            secondary: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: service['image'] != null
                  ? Image.network(
                      service['image'],
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      width: 40,
                      height: 40,
                      color: Colors.grey[100],
                      child: const Icon(Icons.build_circle_outlined, size: 24),
                    ),
            ),
            title: Text(
              service['name'] ?? 'Unnamed Service',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(service['category']?.toString() ?? 'General'),
                Text(
                  '₹${service['price'] ?? '0'}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ],
            ),
            value: isSelected,
            onChanged: (val) {
              setModalState(() {
                if (val == true) {
                  _selectedMasterIds.add(service['_id']);
                } else {
                  _selectedMasterIds.remove(service['_id']);
                }
              });
            },
          ),
        );
      },
    );
  }

  Widget _buildCustomServiceCreator(StateSetter setModalState) {
    return Column(
      children: [
        if (_customServices.isNotEmpty)
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: _customServices.length,
              itemBuilder: (context, index) {
                final cs = _customServices[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListTile(
                    leading: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.blueGrey.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: cs['xFile'] != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: kIsWeb
                                  ? Image.network(
                                      cs['xFile'].path,
                                      fit: BoxFit.cover,
                                    )
                                  : Image.file(
                                      File(cs['xFile'].path),
                                      fit: BoxFit.cover,
                                    ),
                            )
                          : const Icon(Icons.add_task, color: Colors.blueGrey),
                    ),
                    title: Text(
                      cs['name'],
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(cs['category']),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () {
                        setModalState(() {
                          _customServices.removeAt(index);
                        });
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              if (_customServices.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(bottom: 24),
                  child: Text(
                    'Can\'t find a service in the list?\nAdd your own specialized service here.',
                    style: TextStyle(color: Colors.grey, height: 1.5),
                    textAlign: TextAlign.center,
                  ),
                ),
              OutlinedButton.icon(
                onPressed: () => _showCustomForm(setModalState),
                icon: const Icon(Icons.add_a_photo_outlined),
                label: const Text('CREATE NEW CUSTOM SERVICE'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 60),
                  padding: const EdgeInsets.all(16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  side: const BorderSide(color: AppColors.primaryBlack),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showCustomForm(StateSetter setModalState) {
    final nameController = TextEditingController();
    final catController = TextEditingController();
    final descController = TextEditingController();
    final priceController = TextEditingController();
    XFile? selectedXFile;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setInternalState) => Container(
          height: MediaQuery.of(context).size.height * 0.8,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Custom Service Details', style: AppTextStyles.heading2),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: () async {
                    final XFile? image = await _picker.pickImage(
                      source: ImageSource.gallery,
                    );
                    if (image != null) {
                      setInternalState(() {
                        selectedXFile = image;
                      });
                    }
                  },
                  child: Container(
                    height: 150,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: selectedXFile == null
                        ? const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.camera_alt_outlined,
                                size: 40,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Click to upload image',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ],
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: kIsWeb
                                ? Image.network(
                                    selectedXFile!.path,
                                    fit: BoxFit.cover,
                                  )
                                : Image.file(
                                    File(selectedXFile!.path),
                                    fit: BoxFit.cover,
                                  ),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Service Name',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: catController,
                  decoration: InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descController,
                  decoration: InputDecoration(
                    labelText: 'Description',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Price (₹)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () {
                      if (nameController.text.isNotEmpty) {
                        setModalState(() {
                          _customServices.add({
                            'name': nameController.text,
                            'category': catController.text.isEmpty
                                ? 'General'
                                : catController.text,
                            'description': descController.text,
                            'price': double.tryParse(priceController.text) ?? 0,
                            'xFile': selectedXFile,
                          });
                        });
                        Navigator.pop(context);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlack,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'ADD TO APPLICATION',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submitAllRequests() async {
    Navigator.pop(context);
    setState(() => _isLoading = true);
    try {
      List<Map<String, dynamic>> processedCustom = [];
      for (var cs in _customServices) {
        String? base64Image;
        if (cs['xFile'] != null) {
          final bytes = await (cs['xFile'] as XFile).readAsBytes();
          base64Image = 'data:image/png;base64,${base64Encode(bytes)}';
        }
        processedCustom.add({
          'name': cs['name'],
          'category': cs['category'],
          'description': cs['description'],
          'price': cs['price'] ?? 0,
          'image': base64Image,
        });
      }

      await _apiService.requestService(
        serviceIds: _selectedMasterIds.toList(),
        customServices: processedCustom,
      );
      await _loadAllData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Application successfully sent to admin'),
            backgroundColor: AppColors.primaryGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to request services: $e')),
        );
      }
    }
  }

  String _getServiceName(bool isCustom, dynamic customData, dynamic service) {
    if (isCustom) {
      return customData?['name']?.toString() ?? 'Unnamed Service';
    }
    return service?['name']?.toString() ?? 'Unnamed Service';
  }

  String _getServiceCategory(
    bool isCustom,
    dynamic customData,
    dynamic service,
  ) {
    if (isCustom) {
      return customData?['category']?.toString() ?? 'General';
    }
    return service?['category']?.toString() ?? 'General';
  }

  Widget _buildServiceImage(
    bool isCustom,
    dynamic customData,
    dynamic service,
  ) {
    dynamic imageUrl;
    if (isCustom) {
      imageUrl = customData?['image'];
    } else {
      imageUrl = service?['image'];
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: imageUrl != null
          ? (isCustom && imageUrl.toString().startsWith('data:image'))
                ? Image.memory(
                    base64Decode(imageUrl.toString().split(',')[1]),
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                  )
                : Image.network(
                    imageUrl.toString(),
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 48,
                      height: 48,
                      color: Colors.grey[100],
                      child: const Icon(Icons.broken_image, color: Colors.grey),
                    ),
                  )
          : Container(
              width: 48,
              height: 48,
              color: isCustom
                  ? Colors.blueGrey.withOpacity(0.1)
                  : Colors.grey[100],
              child: Icon(
                isCustom ? Icons.add_task : Icons.history,
                color: Colors.blueGrey,
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: Text('Manage Services', style: AppTextStyles.heading2),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.black),
            onPressed: _loadAllData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  height: 185,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  color: Colors.white,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        DarkStatCard(
                          title: 'Active Services',
                          value: _approvedServices.length.toString(),
                          icon: Icons.verified_user_outlined,
                          gradientColors: const [
                            Color(0xFF00B09B),
                            Color(0xFF96C93D),
                          ],
                        ),
                        const SizedBox(width: 12),
                        DarkStatCard(
                          title: 'In Review',
                          value: _pendingRequests.length.toString(),
                          icon: Icons.access_time_rounded,
                          subtext: 'PENDING',
                          gradientColors: const [
                            Color(0xFFFF9233),
                            Color(0xFFFF5E33),
                          ],
                        ),
                        const SizedBox(width: 12),
                        DarkStatCard(
                          title: 'Total Earnings',
                          value: '₹ 12.5k',
                          icon: Icons.account_balance_wallet_outlined,
                          gradientColors: const [
                            Color(0xFF4F46E5),
                            Color(0xFF7C3AED),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: DefaultTabController(
                    length: 2,
                    child: Column(
                      children: [
                        Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TabBar(
                            labelColor: Colors.white,
                            unselectedLabelColor: Colors.grey,
                            indicator: BoxDecoration(
                              color: AppColors.primaryBlack,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            indicatorSize: TabBarIndicatorSize.tab,
                            tabs: const [
                              Tab(text: 'APPROVED'),
                              Tab(text: 'HISTORY'),
                            ],
                          ),
                        ),
                        Expanded(
                          child: TabBarView(
                            children: [
                              _buildApprovedList(),
                              _buildPendingList(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddServiceDialog,
        backgroundColor: AppColors.primaryBlack,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Apply for Services',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildApprovedList() {
    if (_approvedServices.isEmpty) {
      return _buildEmptyState(
        'No active services yet. Apply now to get started!',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _approvedServices.length,
      itemBuilder: (context, index) {
        final service = _approvedServices[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: service['image'] != null
                  ? Image.network(
                      service['image'],
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      width: 48,
                      height: 48,
                      color: AppColors.scaffoldBackground,
                      child: const Icon(
                        Icons.build,
                        color: AppColors.primaryBlack,
                      ),
                    ),
            ),
            title: Text(
              service['name'] ?? 'Service',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(service['category']?.toString() ?? 'Category'),
                Text(
                  '₹${service['price'] ?? '0'}',
                  style: const TextStyle(
                    color: AppColors.primaryBlack,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            trailing: const CircleAvatar(
              backgroundColor: Color(0xFFDCFCE7),
              radius: 14,
              child: Icon(Icons.check, color: Color(0xFF166534), size: 14),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPendingList() {
    if (_pendingRequests.isEmpty) {
      return _buildEmptyState('No past applications found.');
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _pendingRequests.length,
      itemBuilder: (context, index) {
        final request = _pendingRequests[index];
        final service = request['service'];
        final isCustom = request['isCustom'] == true;
        final customData = request['customData'];
        final status = request['status'] ?? 'Pending';

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey[100]!),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: _buildServiceImage(isCustom, customData, service),
            title: Text(
              _getServiceName(isCustom, customData, service),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_getServiceCategory(isCustom, customData, service)),
                Text(
                  '₹${(isCustom ? (customData?['price'] ?? 0) : (service?['price'] ?? 0))}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                _buildStatusChip(status),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    switch (status) {
      case 'Approved':
        color = Colors.green;
        break;
      case 'Rejected':
        color = Colors.red;
        break;
      default:
        color = Colors.orange;
    }
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          status,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.layers_clear_outlined, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
