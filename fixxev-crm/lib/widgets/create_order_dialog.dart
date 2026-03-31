import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/colors.dart';
import '../services/api_service.dart';

class CreateOrderDialog extends StatefulWidget {
  final ApiService apiService;
  final List<dynamic> categories;
  final VoidCallback onOrderCreated;
  final String? warehouseId;

  const CreateOrderDialog({
    super.key,
    required this.apiService,
    required this.categories,
    required this.onOrderCreated,
    this.warehouseId,
  });

  @override
  State<CreateOrderDialog> createState() => _CreateOrderDialogState();

  static void show({
    required BuildContext context,
    required ApiService apiService,
    required List<dynamic> categories,
    required VoidCallback onOrderCreated,
    String? warehouseId,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => CreateOrderDialog(
        apiService: apiService,
        categories: categories,
        onOrderCreated: onOrderCreated,
        warehouseId: warehouseId,
      ),
    );
  }
}

class _CreateOrderDialogState extends State<CreateOrderDialog> {
  final List<Map<String, dynamic>> selectedItems = [];
  final customerNameController = TextEditingController();
  final customerPhoneController = TextEditingController();
  final gstController = TextEditingController();
  final searchController = TextEditingController();
  final billingAddressController = TextEditingController();
  final billingCityController = TextEditingController();
  final stateController = TextEditingController();
  final billingZipController = TextEditingController();

  final shippingAddressController = TextEditingController();
  final shippingCityController = TextEditingController();
  final shippingStateController = TextEditingController();
  final shippingZipController = TextEditingController();

  // Manual Product Controllers
  final manualNameController = TextEditingController();
  final manualPriceController = TextEditingController();
  final manualQtyController = TextEditingController(text: '1');
  final manualTaxController = TextEditingController(text: '0');
  final manualHsnController = TextEditingController();

  List<dynamic> searchResults = [];
  bool isSearching = false;
  String selectedSource = 'Offline';
  String _role = 'super_admin';
  String? _myStoreId;
  String? _myWarehouseId;
  String? selectedCategoryId;
  bool isFetchingInitial = true;
  final categoryScrollController = ScrollController();

  // Party selection
  List<dynamic> _parties = [];
  dynamic _selectedParty;
  bool _loadingParties = true;
  String _partySearch = '';
  bool _sameAsBilling = true;

  @override
  void initState() {
    super.initState();
    if (widget.warehouseId != null) {
      selectedSource = 'Warehouse Request';
    }
    _loadProfile();
    _loadParties();
  }

  Future<void> _loadParties() async {
    try {
      final parties = await widget.apiService.getParties();
      if (mounted)
        setState(() {
          _parties = parties;
          _loadingParties = false;
        });
    } catch (e) {
      if (mounted) setState(() => _loadingParties = false);
    }
  }

  void _applyPartyAutofill(dynamic party) {
    setState(() {
      _selectedParty = party;
      customerNameController.text = party['name'] ?? '';
      // Extract 10-digit number from phone
      final rawPhone =
          (party['phone'] ?? '').toString().replaceAll(RegExp(r'\D'), '');
      customerPhoneController.text = rawPhone.length >= 10
          ? rawPhone.substring(rawPhone.length - 10)
          : rawPhone;
      gstController.text = party['gstin'] ?? '';

      billingAddressController.text = party['billingAddress'] ?? '';
      billingCityController.text = party['city'] ?? '';
      stateController.text = party['state'] ?? '';
      billingZipController.text = party['zipCode'] ?? '';

      if (_sameAsBilling) {
        shippingAddressController.text = billingAddressController.text;
        shippingCityController.text = billingCityController.text;
        shippingStateController.text = stateController.text;
        shippingZipController.text = billingZipController.text;
      } else {
        shippingAddressController.text =
            party['shippingAddress'] ?? party['billingAddress'] ?? '';
        shippingCityController.text = party['city'] ?? '';
        shippingStateController.text = party['state'] ?? '';
        shippingZipController.text = party['zipCode'] ?? '';
      }
    });
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await widget.apiService.getProfile();
      if (profile != null) {
        final role = profile['role'] ?? 'super_admin';
        if (mounted) {
          setState(() {
            _role = role;
            final store = profile['storeId'];
            _myStoreId =
                store is Map ? store['_id']?.toString() : store?.toString();
            final warehouse = profile['warehouseId'];
            _myWarehouseId = warehouse is Map
                ? warehouse['_id']?.toString()
                : warehouse?.toString();

            if (_role == 'franchise_admin' && widget.warehouseId == null) {
              selectedSource = 'Franchise';
            }
          });
        }
        if (role == 'warehouse_admin' && profile['warehouseId'] != null) {
          final wh = profile['warehouseId'];
          if (mounted) {
            setState(() {
              customerNameController.text = wh['name'] ?? '';
              // Sanitize phone to 10 digits
              final rawPhone =
                  (wh['phone'] ?? '').toString().replaceAll(RegExp(r'\D'), '');
              customerPhoneController.text = rawPhone.length >= 10
                  ? rawPhone.substring(rawPhone.length - 10)
                  : rawPhone;

              gstController.text = wh['gstNumber'] ?? '';
              if (wh['location'] != null) {
                billingAddressController.text = wh['location']['address'] ?? '';
                billingCityController.text = wh['location']['city'] ?? '';
                stateController.text = wh['location']['state'] ?? '';
                billingZipController.text = wh['location']['zipCode'] ?? '';
              }
              if (_sameAsBilling) {
                shippingAddressController.text = billingAddressController.text;
                shippingCityController.text = billingCityController.text;
                shippingStateController.text = stateController.text;
                shippingZipController.text = billingZipController.text;
              }
            });
          }
        } else if (role == 'franchise_admin' && profile['storeId'] != null) {
          final store = profile['storeId'];
          if (mounted) {
            setState(() {
              customerNameController.text = store['name'] ?? '';
              // Sanitize phone to 10 digits
              final rawPhone = (store['mobile'] ?? '')
                  .toString()
                  .replaceAll(RegExp(r'\D'), '');
              customerPhoneController.text = rawPhone.length >= 10
                  ? rawPhone.substring(rawPhone.length - 10)
                  : rawPhone;

              gstController.text = store['gstNumber'] ?? '';
              billingAddressController.text = store['address'] ?? '';
              billingCityController.text = store['city'] ?? '';
              billingZipController.text = store['pincode'] ?? '';
              if (billingZipController.text.isNotEmpty) {
                stateController.text =
                    _getStateFromAddress(billingZipController.text);
              }
              if (_sameAsBilling) {
                shippingAddressController.text = billingAddressController.text;
                shippingCityController.text = billingCityController.text;
                shippingZipController.text = billingZipController.text;
                shippingStateController.text = stateController.text;
              }
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading profile for GST autofill: $e');
    }
  }

  String _getStateFromAddress(String address) {
    if (address.isEmpty) return '';
    final pincodeMatch = RegExp(r'\b\d{6}\b').firstMatch(address);
    if (pincodeMatch == null) return '';

    String pincode = pincodeMatch.group(0)!;
    String prefix = pincode.substring(0, 2);

    Map<String, String> stateMap = {
      '01': 'Jammu & Kashmir (01)',
      '02': 'Himachal Pradesh (02)',
      '03': 'Punjab (03)',
      '04': 'Chandigarh (04)',
      '05': 'Uttarakhand (05)',
      '06': 'Haryana (06)',
      '07': 'Delhi (07)',
      '08': 'Rajasthan (08)',
      '09': 'Uttar Pradesh (09)',
      '10': 'Bihar (10)',
      '11': 'Sikkim (11)',
      '12': 'Arunachal Pradesh (12)',
      '13': 'Nagaland (13)',
      '14': 'Manipur (14)',
      '15': 'Mizoram (15)',
      '16': 'Tripura (16)',
      '17': 'Meghalaya (17)',
      '18': 'Assam (18)',
      '19': 'West Bengal (19)',
      '20': 'Jharkhand (20)',
      '21': 'Odisha (21)',
      '22': 'Chhattisgarh (22)',
      '23': 'Madhya Pradesh (23)',
      '24': 'Gujarat (24)',
      '25': 'Daman & Diu (25)',
      '26': 'Dadra & Nagar Haveli (26)',
      '27': 'Maharashtra (27)',
      '29': 'Karnataka (29)',
      '30': 'Goa (30)',
      '31': 'Lakshadweep (31)',
      '32': 'Kerala (32)',
      '33': 'Tamil Nadu (33)',
      '34': 'Puducherry (34)',
      '35': 'Andaman & Nicobar (35)',
      '36': 'Telangana (36)',
      '37': 'Andhra Pradesh (37)',
      '38': 'Ladakh (38)',
    };

    Map<String, String> pincodeMap = {
      '11': '07',
      '12': '06',
      '13': '06',
      '14': '03',
      '15': '03',
      '16': '03',
      '17': '02',
      '18': '01',
      '19': '01',
      '20': '09',
      '21': '09',
      '22': '09',
      '23': '09',
      '24': '09',
      '25': '09',
      '26': '09',
      '27': '09',
      '28': '09',
      '30': '08',
      '31': '08',
      '32': '08',
      '33': '08',
      '34': '08',
      '36': '24',
      '37': '24',
      '38': '24',
      '39': '24',
      '40': '27',
      '41': '27',
      '42': '27',
      '43': '27',
      '44': '27',
      '45': '23',
      '46': '23',
      '47': '23',
      '48': '23',
      '49': '22',
      '50': '36',
      '51': '37',
      '52': '37',
      '53': '37',
      '56': '29',
      '57': '29',
      '58': '29',
      '59': '29',
      '60': '33',
      '61': '33',
      '62': '33',
      '63': '33',
      '64': '33',
      '67': '32',
      '68': '32',
      '69': '32',
      '70': '19',
      '71': '19',
      '72': '19',
      '73': '19',
      '74': '19',
      '75': '21',
      '76': '21',
      '77': '21',
      '78': '18',
      '79': '17',
      '80': '10',
      '81': '10',
      '82': '10',
      '83': '20',
      '84': '10',
      '85': '10',
    };

    String? stateCode = pincodeMap[prefix];
    if (stateCode == null) return '';

    return stateMap[stateCode] ?? '';
  }

  @override
  Widget build(BuildContext context) {
    if (isFetchingInitial) {
      isFetchingInitial = false;
      widget.apiService.getProducts(onlyActive: true).then((response) {
        if (mounted) {
          setState(() {
            searchResults = response['products'] ?? [];
          });
        }
      });
    }

    double total = 0;
    for (var item in selectedItems) {
      total += (item['price'] as num) * (item['quantity'] as int);
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: Container(
        width: 1250,
        height: 800,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary,
                    AppColors.primary.withOpacity(0.9)
                  ],
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.add_shopping_cart, color: Colors.white),
                  const SizedBox(width: 12),
                  const Text(
                    'Create Order',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left Column: Customer & Search
                    Expanded(
                      flex: 6,
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Order Information',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const SizedBox(height: 12),
                            // ── Party Selector ──
                            _buildPartySelector(),
                            const SizedBox(height: 16),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text('Source',
                                          style: TextStyle(
                                              fontWeight: FontWeight.w500,
                                              fontSize: 13,
                                              color: AppColors.textGray)),
                                      const SizedBox(height: 8),
                                      DropdownButtonFormField<String>(
                                        value: selectedSource,
                                        isExpanded: true,
                                        items: (widget.warehouseId != null
                                                ? [
                                                    'Warehouse Request',
                                                    'Warehouse'
                                                  ]
                                                : _role == 'franchise_admin'
                                                    ? ['Franchise']
                                                    : [
                                                        'Offline',
                                                        'Franchise',
                                                        'Warehouse'
                                                      ])
                                            .map((s) => DropdownMenuItem(
                                                value: s,
                                                child: Text(
                                                  s,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                )))
                                            .toList(),
                                        onChanged: (val) => setState(
                                            () => selectedSource = val!),
                                        decoration: InputDecoration(
                                          prefixIcon: const Icon(Icons.source,
                                              size: 20),
                                          border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12)),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 16, vertical: 12),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildField(
                                    controller: customerNameController,
                                    label: 'Customer Name',
                                    icon: Icons.person_outline,
                                    onChanged: (val) => setState(() {}),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildField(
                                    controller: customerPhoneController,
                                    label: 'Phone Number',
                                    icon: Icons.phone_android,
                                    prefixText: '+91 ',
                                    isNumber: true,
                                    maxLength: 10,
                                    onChanged: (val) => setState(() {}),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            // Billing & GST Details
                            const Text('Billing & GST Details',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 15)),
                            const SizedBox(height: 12),
                            _buildField(
                              controller: gstController,
                              label: 'GST Number (Optional)',
                              icon: Icons.assignment_outlined,
                              onChanged: (val) => setState(() {}),
                            ),
                            const SizedBox(height: 12),
                            _buildField(
                              controller: billingAddressController,
                              label: 'Billing Street Address',
                              icon: Icons.location_on_outlined,
                              onChanged: (val) {
                                if (_sameAsBilling) {
                                  shippingAddressController.text = val;
                                }
                                setState(() {});
                              },
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildField(
                                    controller: billingCityController,
                                    label: 'City',
                                    icon: Icons.location_city_outlined,
                                    onChanged: (val) {
                                      if (_sameAsBilling) {
                                        shippingCityController.text = val;
                                      }
                                      setState(() {});
                                    },
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildField(
                                    controller: stateController,
                                    label: 'State',
                                    icon: Icons.map_outlined,
                                    onChanged: (val) {
                                      if (_sameAsBilling) {
                                        shippingStateController.text = val;
                                      }
                                      setState(() {});
                                    },
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildField(
                                    controller: billingZipController,
                                    label: 'Zip Code',
                                    icon: Icons.pin_drop_outlined,
                                    isNumber: true,
                                    maxLength: 6,
                                    onChanged: (val) {
                                      if (_sameAsBilling) {
                                        shippingZipController.text = val;
                                      }
                                      if (val.length == 6) {
                                        final guessedState =
                                            _getStateFromAddress(val);
                                        if (guessedState.isNotEmpty) {
                                          stateController.text = guessedState;
                                          if (_sameAsBilling) {
                                            shippingStateController.text =
                                                guessedState;
                                          }
                                        }
                                      }
                                      setState(() {});
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Shipping Address
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Shipping Address',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15)),
                                Row(
                                  children: [
                                    Checkbox(
                                      value: _sameAsBilling,
                                      onChanged: (v) => setState(() {
                                        _sameAsBilling = v ?? true;
                                        if (_sameAsBilling) {
                                          shippingAddressController.text =
                                              billingAddressController.text;
                                          shippingCityController.text =
                                              billingCityController.text;
                                          shippingStateController.text =
                                              stateController.text;
                                          shippingZipController.text =
                                              billingZipController.text;
                                        }
                                      }),
                                      activeColor: AppColors.primary,
                                    ),
                                    const Text('Same as Billing',
                                        style: TextStyle(
                                            fontSize: 13,
                                            color: AppColors.textGray)),
                                  ],
                                ),
                              ],
                            ),
                            if (!_sameAsBilling) ...[
                              const SizedBox(height: 8),
                              _buildField(
                                controller: shippingAddressController,
                                label: 'Shipping Address',
                                icon: Icons.local_shipping_outlined,
                                onChanged: (val) => setState(() {}),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildField(
                                      controller: shippingCityController,
                                      label: 'City',
                                      icon: Icons.location_city_outlined,
                                      onChanged: (val) => setState(() {}),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: _buildField(
                                      controller: shippingStateController,
                                      label: 'State',
                                      icon: Icons.map_outlined,
                                      onChanged: (val) => setState(() {}),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: _buildField(
                                      controller: shippingZipController,
                                      label: 'Zip Code',
                                      icon: Icons.pin_drop_outlined,
                                      isNumber: true,
                                      maxLength: 6,
                                      onChanged: (val) => setState(() {}),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 24),
                            const Divider(),
                            const SizedBox(height: 16),
                            const Text(
                              'Add Manual Product',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: AppColors.primary),
                            ),
                            const SizedBox(height: 12),
                            Column(
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: _buildField(
                                        controller: manualNameController,
                                        label: 'Product Name',
                                        icon: Icons.shopping_bag_outlined,
                                        onChanged: (v) => setState(() {}),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 2,
                                      child: _buildField(
                                        controller: manualHsnController,
                                        label: 'HSN Code',
                                        icon: Icons.inventory_outlined,
                                        onChanged: (v) => setState(() {}),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Expanded(
                                      flex: 2,
                                      child: _buildField(
                                        controller: manualPriceController,
                                        label: 'Price',
                                        icon: Icons.currency_rupee,
                                        isDecimal: true,
                                        onChanged: (v) => setState(() {}),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 1,
                                      child: _buildField(
                                        controller: manualQtyController,
                                        label: 'Quantity',
                                        icon: Icons.unfold_more,
                                        isNumber: true,
                                        onChanged: (v) => setState(() {}),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 1,
                                      child: _buildField(
                                        controller: manualTaxController,
                                        label: 'Tax %',
                                        icon: Icons.percent,
                                        isDecimal: true,
                                        onChanged: (v) => setState(() {}),
                                      ),
                                    ),
                                    const SizedBox(width: 24),
                                    Container(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            AppColors.secondary,
                                            AppColors.secondary.withOpacity(0.8)
                                          ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.secondary
                                                .withOpacity(0.3),
                                            blurRadius: 8,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          onTap: () {
                                            final name = manualNameController
                                                .text
                                                .trim();
                                            final priceStr =
                                                manualPriceController.text
                                                    .trim();
                                            final qtyStr =
                                                manualQtyController.text.trim();
                                            final taxStr =
                                                manualTaxController.text.trim();

                                            if (name.isNotEmpty &&
                                                priceStr.isNotEmpty &&
                                                qtyStr.isNotEmpty) {
                                              setState(() {
                                                selectedItems.add({
                                                  'name': name,
                                                  'hsn': manualHsnController.text
                                                      .trim(),
                                                  'price': double.tryParse(
                                                          priceStr) ??
                                                      0.0,
                                                  'quantity':
                                                      int.tryParse(qtyStr) ?? 1,
                                                  'tax': double.tryParse(taxStr) ?? 0.0,
                                                  'taxRate': double.tryParse(taxStr) ?? 0.0,
                                                  'taxPercent': double.tryParse(taxStr) ?? 0.0,
                                                  'image': null,
                                                });
                                                manualNameController.clear();
                                                manualHsnController.clear();
                                                manualPriceController.clear();
                                                manualQtyController.text = '1';
                                                manualTaxController.text = '0';
                                              });
                                            } else {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                      'Please fill name, price and quantity'),
                                                ),
                                              );
                                            }
                                          },
                                          child: const Padding(
                                            padding: EdgeInsets.symmetric(
                                                horizontal: 24, vertical: 14),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.add,
                                                    color: Colors.white,
                                                    size: 20),
                                                SizedBox(width: 8),
                                                Text(
                                                  'Add Product',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'Add Products',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: searchController,
                              onChanged: (val) async {
                                setState(() => isSearching = true);
                                try {
                                  final response = await widget.apiService
                                      .getProducts(
                                          search: val,
                                          categoryId: selectedCategoryId,
                                          onlyActive: true);
                                  setState(() {
                                    searchResults = response['products'] ?? [];
                                    isSearching = false;
                                  });
                                } catch (e) {
                                  setState(() => isSearching = false);
                                }
                              },
                              decoration: InputDecoration(
                                hintText: 'Search product by name or SKU...',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: isSearching
                                    ? const Padding(
                                        padding: EdgeInsets.all(12.0),
                                        child: SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                                strokeWidth: 2)),
                                      )
                                    : null,
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                filled: true,
                                fillColor: Colors.grey[50],
                              ),
                            ),
                            const SizedBox(height: 16),
                            // Category Selector
                            Row(
                              children: [
                                IconButton(
                                  onPressed: () {
                                    categoryScrollController.animateTo(
                                      categoryScrollController.offset - 200,
                                      duration:
                                          const Duration(milliseconds: 300),
                                      curve: Curves.easeInOut,
                                    );
                                  },
                                  icon: const Icon(Icons.chevron_left,
                                      color: AppColors.primary),
                                ),
                                Expanded(
                                  child: SizedBox(
                                    height: 45,
                                    child: ListView(
                                      controller: categoryScrollController,
                                      scrollDirection: Axis.horizontal,
                                      children: [
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(right: 8),
                                          child: ChoiceChip(
                                            label: const Text('All'),
                                            selected:
                                                selectedCategoryId == null,
                                            onSelected: (selected) async {
                                              if (selected) {
                                                setState(() {
                                                  selectedCategoryId = null;
                                                  isSearching = true;
                                                });
                                                try {
                                                  final response = await widget
                                                      .apiService
                                                      .getProducts(
                                                          search:
                                                              searchController
                                                                  .text,
                                                          onlyActive: true);
                                                  setState(() {
                                                    searchResults =
                                                        response['products'] ??
                                                            [];
                                                    isSearching = false;
                                                  });
                                                } catch (e) {
                                                  setState(() =>
                                                      isSearching = false);
                                                }
                                              }
                                            },
                                          ),
                                        ),
                                        ...widget.categories
                                            .where((cat) =>
                                                cat['isActive'] == true)
                                            .map((cat) {
                                          final isSelected =
                                              selectedCategoryId == cat['_id'];
                                          return Padding(
                                            padding:
                                                const EdgeInsets.only(right: 8),
                                            child: ChoiceChip(
                                              label: Text(cat['name'] ?? ''),
                                              selected: isSelected,
                                              onSelected: (selected) async {
                                                if (selected) {
                                                  setState(() {
                                                    selectedCategoryId =
                                                        cat['_id'];
                                                    isSearching = true;
                                                  });
                                                  try {
                                                    final response = await widget
                                                        .apiService
                                                        .getProducts(
                                                            categoryId:
                                                                selectedCategoryId,
                                                            search:
                                                                searchController
                                                                    .text,
                                                            onlyActive: true);
                                                    setState(() {
                                                      searchResults = response[
                                                              'products'] ??
                                                          [];
                                                      isSearching = false;
                                                    });
                                                  } catch (e) {
                                                    setState(() =>
                                                        isSearching = false);
                                                  }
                                                }
                                              },
                                            ),
                                          );
                                        }).toList(),
                                      ],
                                    ),
                                  ),
                                ),
                                IconButton(
                                  onPressed: () {
                                    categoryScrollController.animateTo(
                                      categoryScrollController.offset + 200,
                                      duration:
                                          const Duration(milliseconds: 300),
                                      curve: Curves.easeInOut,
                                    );
                                  },
                                  icon: const Icon(Icons.chevron_right,
                                      color: AppColors.primary),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 320,
                              child: searchResults.isEmpty &&
                                      searchController.text.isNotEmpty
                                  ? Center(
                                      child: Text(
                                        searchController.text.isEmpty
                                            ? 'Search for products to add'
                                            : 'No products found',
                                        style:
                                            const TextStyle(color: Colors.grey),
                                      ),
                                    )
                                  : GridView.builder(
                                      gridDelegate:
                                          const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 12,
                                        childAspectRatio: 2.2,
                                      ),
                                      itemCount: searchResults.length,
                                      itemBuilder: (context, index) {
                                        final p = searchResults[index];
                                        return _buildSearchResultCard(p, () {
                                          setState(() {
                                            final existingIndex =
                                                selectedItems.indexWhere((i) =>
                                                    i['productId'] == p['_id']);
                                            if (existingIndex >= 0) {
                                              selectedItems[existingIndex]
                                                  ['quantity'] += 1;
                                            } else {
                                              selectedItems.add({
                                                'productId': p['_id'],
                                                'name': p['name'],
                                                'hsn': p['hsn'],
                                                'price': p['price'],
                                                'tax': p['tax'],
                                                'taxRate': p['tax'],
                                                'taxPercent': p['tax'],
                                                'image': p['image'],
                                                'quantity': 1,
                                              });
                                            }
                                          });
                                        });
                                      },
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 32),
                    // Right Column: Cart Summary
                    Expanded(
                      flex: 4,
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.grey[200]!),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Selected Items',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16),
                                ),
                                Text('${selectedItems.length} styles'),
                              ],
                            ),
                            const Divider(height: 32),
                            Expanded(
                              child: selectedItems.isEmpty
                                  ? const Center(
                                      child: Text(
                                          'Add items from the search results'))
                                  : ListView.builder(
                                      itemCount: selectedItems.length,
                                      itemBuilder: (context, index) {
                                        final item = selectedItems[index];
                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 12),
                                          child: Row(
                                            children: [
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                child: Image.network(
                                                  item['image'] ??
                                                      'https://via.placeholder.com/50',
                                                  width: 50,
                                                  height: 50,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (c, e, s) =>
                                                      const Icon(
                                                          Icons.inventory_2),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(item['name'],
                                                        style: const TextStyle(
                                                            fontWeight:
                                                                FontWeight
                                                                    .bold),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis),
                                                    Text(
                                                        '₹${(item['price'] as num).toDouble().toStringAsFixed(2)}',
                                                        style: const TextStyle(
                                                            color: Colors.grey,
                                                            fontSize: 12)),
                                                    if (item['hsn'] != null &&
                                                        item['hsn'].isNotEmpty)
                                                      Text(
                                                          'HSN: ${item['hsn']}',
                                                          style: const TextStyle(
                                                              color: AppColors
                                                                  .primary,
                                                              fontSize: 10,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold)),
                                                  ],
                                                ),
                                              ),
                                              Row(
                                                children: [
                                                  IconButton(
                                                    onPressed: () =>
                                                        setState(() {
                                                      if (item['quantity'] >
                                                          1) {
                                                        item['quantity'] -= 1;
                                                      } else {
                                                        selectedItems
                                                            .removeAt(index);
                                                      }
                                                    }),
                                                    icon: const Icon(
                                                        Icons
                                                            .remove_circle_outline,
                                                        size: 20),
                                                  ),
                                                  Text('${item['quantity']}',
                                                      style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold)),
                                                  IconButton(
                                                    onPressed: () => setState(
                                                        () =>
                                                            item['quantity'] +=
                                                                1),
                                                    icon: const Icon(
                                                        Icons
                                                            .add_circle_outline,
                                                        size: 20),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                            ),
                            const Divider(height: 32),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Total Amount',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16)),
                                Text('₹${total.toStringAsFixed(2)}',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 24,
                                        color: AppColors.primary)),
                              ],
                            ),
                            const SizedBox(height: 24),
                            SizedBox(
                              width: double.infinity,
                              height: 54,
                              child: ElevatedButton(
                                onPressed: selectedItems.isEmpty ||
                                        customerNameController.text.isEmpty ||
                                        customerPhoneController.text
                                                .replaceAll(RegExp(r'\D'), '')
                                                .length !=
                                            10 ||
                                        billingAddressController.text.isEmpty ||
                                        billingCityController.text.isEmpty ||
                                        stateController.text.isEmpty ||
                                        billingZipController.text.isEmpty
                                    ? null
                                    : () async {
                                        try {
                                          await widget.apiService.createOrder({
                                            'customerName':
                                                customerNameController.text
                                                    .trim(),
                                            'customerPhone':
                                                '+91 ${customerPhoneController.text.trim()}',
                                            'gstNumber':
                                                gstController.text.trim(),
                                            'billingAddress':
                                                billingAddressController.text
                                                    .trim(),
                                            'billingCity': billingCityController
                                                .text
                                                .trim(),
                                            'billingZip': billingZipController
                                                .text
                                                .trim(),
                                            'shippingAddress': _sameAsBilling
                                                ? billingAddressController.text
                                                    .trim()
                                                : shippingAddressController.text
                                                    .trim(),
                                            'shippingCity': _sameAsBilling
                                                ? billingCityController.text
                                                    .trim()
                                                : shippingCityController.text
                                                    .trim(),
                                            'shippingZip': _sameAsBilling
                                                ? billingZipController.text
                                                    .trim()
                                                : shippingZipController.text
                                                    .trim(),
                                            'state':
                                                stateController.text.trim(),
                                            'partyId': _selectedParty?['_id'],
                                            'items': selectedItems,
                                            'totalAmount': total,
                                            'source': selectedSource,
                                            'type': widget.warehouseId != null
                                                ? 'Purchase'
                                                : 'Customer',
                                            'warehouseId': widget.warehouseId ??
                                                _myWarehouseId,
                                            'franchiseId': _myStoreId,
                                            'status': widget.warehouseId != null
                                                ? 'Completed'
                                                : 'Processing',
                                            'paymentStatus': 'Paid',
                                          });
                                          if (mounted) {
                                            Navigator.pop(context);
                                            widget.onOrderCreated();
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                    'Order created successfully!'),
                                                backgroundColor:
                                                    AppColors.secondary,
                                              ),
                                            );
                                          }
                                        } catch (e) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                                content: Text('Error: $e'),
                                                backgroundColor: Colors.red),
                                          );
                                        }
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                                child: const Text('Confirm & Place Order',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16)),
                              ),
                            ),
                            const SizedBox(height: 16),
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
      ),
    );
  }

  Widget _buildPartySelector() {
    final filtered = _parties.where((p) {
      if (_partySearch.isEmpty) return true;
      return (p['name'] ?? '')
          .toString()
          .toLowerCase()
          .contains(_partySearch.toLowerCase());
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.people_alt_outlined,
                size: 18, color: AppColors.primary),
            const SizedBox(width: 8),
            const Text('Select Party (Optional)',
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: AppColors.textBlack)),
            const Spacer(),
            if (_selectedParty != null)
              GestureDetector(
                onTap: () => setState(() {
                  _selectedParty = null;
                  _partySearch = '';
                }),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.close, size: 14, color: Colors.red),
                      SizedBox(width: 4),
                      Text('Clear',
                          style: TextStyle(
                              fontSize: 12,
                              color: Colors.red,
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (_selectedParty != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.primary.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle,
                    size: 18, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_selectedParty['name'] ?? '',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: AppColors.textBlack)),
                      if ((_selectedParty['phone'] ?? '').isNotEmpty)
                        Text(_selectedParty['phone'],
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textGray)),
                    ],
                  ),
                ),
                if ((_selectedParty['gstin'] ?? '').isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(_selectedParty['gstin'],
                        style: const TextStyle(
                            fontSize: 11,
                            color: Colors.green,
                            fontWeight: FontWeight.w600)),
                  ),
              ],
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Column(
              children: [
                // Search box
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                  child: TextField(
                    onChanged: (v) => setState(() => _partySearch = v),
                    decoration: InputDecoration(
                      hintText: 'Search party by name...',
                      prefixIcon: const Icon(Icons.search, size: 18),
                      suffixIcon: _partySearch.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 16),
                              onPressed: () =>
                                  setState(() => _partySearch = ''),
                            )
                          : null,
                      filled: true,
                      fillColor: Colors.white,
                      isDense: true,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                    ),
                  ),
                ),
                const Divider(height: 1),
                // Party list
                _loadingParties
                    ? const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(
                            child: CircularProgressIndicator(strokeWidth: 2)))
                    : filtered.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: Center(
                              child: Text('No parties found',
                                  style: TextStyle(
                                      color: AppColors.textGray, fontSize: 13)),
                            ),
                          )
                        : SizedBox(
                            height: 160,
                            child: ListView.separated(
                              shrinkWrap: true,
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1),
                              itemBuilder: (ctx, i) {
                                final p = filtered[i];
                                return InkWell(
                                  onTap: () => _applyPartyAutofill(p),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 10),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 16,
                                          backgroundColor: AppColors.primary
                                              .withOpacity(0.1),
                                          child: Text(
                                              (p['name'] ?? 'P')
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
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(p['name'] ?? '',
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      fontSize: 13),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis),
                                              if ((p['phone'] ?? '')
                                                      .isNotEmpty ||
                                                  (p['state'] ?? '').isNotEmpty)
                                                Text(
                                                  [
                                                    if ((p['phone'] ?? '')
                                                        .isNotEmpty)
                                                      p['phone'],
                                                    if ((p['state'] ?? '')
                                                        .isNotEmpty)
                                                      p['state'],
                                                  ].join(' • '),
                                                  style: const TextStyle(
                                                      fontSize: 11,
                                                      color:
                                                          AppColors.textGray),
                                                ),
                                            ],
                                          ),
                                        ),
                                        if ((p['gstin'] ?? '').isNotEmpty)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color:
                                                  Colors.green.withOpacity(0.1),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text('GST',
                                                style: TextStyle(
                                                    fontSize: 9,
                                                    color: Colors.green[700],
                                                    fontWeight:
                                                        FontWeight.bold)),
                                          ),
                                        const SizedBox(width: 4),
                                        const Icon(Icons.arrow_forward_ios,
                                            size: 12,
                                            color: AppColors.textGray),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    IconData? icon,
    bool isNumber = false,
    bool isDecimal = false,
    int? maxLength,
    String? prefixText,
    Function(String)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 13,
                color: AppColors.textGray)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          onChanged: onChanged,
          maxLength: maxLength,
          inputFormatters: [
            if (isNumber) FilteringTextInputFormatter.digitsOnly,
            if (isDecimal)
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
          ],
          keyboardType: (isNumber || isDecimal)
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            counterText: "",
            prefixIcon: (icon == null && prefixText == null)
                ? null
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(width: 12),
                      if (icon != null) Icon(icon, size: 18),
                      if (prefixText != null) ...[
                        const SizedBox(width: 8),
                        Text(prefixText,
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textBlack)),
                        const SizedBox(width: 4),
                      ],
                    ],
                  ),
            hintText: 'Enter $label',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: AppColors.primary, width: 1.5),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchResultCard(dynamic p, VoidCallback onAdd) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              p['image'] ?? 'https://via.placeholder.com/60',
              width: 60,
              height: 60,
              fit: BoxFit.cover,
              errorBuilder: (c, e, s) => const Icon(Icons.inventory_2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(p['name'] ?? '',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text('₹${(p['price'] ?? 0).toDouble().toStringAsFixed(2)}',
                    style: const TextStyle(
                        color: AppColors.primary, fontWeight: FontWeight.bold)),
                if (p['hsn'] != null && p['hsn'].isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text('HSN: ${p['hsn']}',
                        style: const TextStyle(
                            color: Colors.grey, fontSize: 10)),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: onAdd,
            icon: const Icon(Icons.add_circle, color: AppColors.primary),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }
}
