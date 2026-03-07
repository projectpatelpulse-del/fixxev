import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/responsive.dart';
import '../constants/colors.dart';

class PartiesScreen extends StatefulWidget {
  const PartiesScreen({super.key});

  @override
  State<PartiesScreen> createState() => _PartiesScreenState();
}

class _PartiesScreenState extends State<PartiesScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _allParties = [];
  List<dynamic> _filteredParties = [];
  dynamic _selectedParty;
  bool _isLoading = false;

  bool _dialogShown = false;

  @override
  void initState() {
    super.initState();
    _fetchParties();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_dialogShown) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args == 'add') {
        _dialogShown = true;
        // Schedule dialog after frame to avoid build phase issues
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showAddPartyDialog();
        });
      }
    }
  }

  Future<void> _fetchParties({dynamic selectId}) async {
    final bool isInitial = _allParties.isEmpty;
    if (isInitial) setState(() => _isLoading = true);

    try {
      final parties = await _apiService.getParties();
      if (!mounted) return;

      setState(() {
        _allParties = parties;
        _filteredParties = parties;

        final targetId = selectId?.toString();

        if (targetId != null) {
          _selectedParty = _allParties.firstWhere(
              (p) => p['_id']?.toString() == targetId,
              orElse: () => _allParties.isNotEmpty ? _allParties.first : null);
        } else if (_allParties.isNotEmpty &&
            (_selectedParty == null ||
                !_allParties.any((p) =>
                    p['_id']?.toString() ==
                    _selectedParty?['_id']?.toString()))) {
          _selectedParty = _allParties.first;
        }
        if (isInitial) _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching parties: $e');
      if (isInitial && mounted) setState(() => _isLoading = false);
    }
  }

  void _filterParties(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredParties = _allParties;
      } else {
        _filteredParties = _allParties
            .where((p) => (p['name'] ?? '')
                .toString()
                .toLowerCase()
                .contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);

    return Scaffold(
      drawer: !isDesktop
          ? const Drawer(child: Sidebar(activePage: 'Parties'))
          : null,
      backgroundColor: AppColors.mainBackground,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Sidebar with FIXED WIDTH to prevent constraint loops
          if (isDesktop)
            const SizedBox(width: 260, child: Sidebar(activePage: 'Parties')),

          // 2. Main Content
          Expanded(
            child: Column(
              children: [
                // Fixed height header
                SizedBox(
                  height: 70,
                  child: DashboardHeader(
                    showSearch: false,
                    onRefresh: () => _fetchParties(),
                  ),
                ),

                // Sub-header Row
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  color: Colors.white,
                  child: Row(
                    children: [
                      const Text('Parties',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(width: 4),
                      const Icon(Icons.keyboard_arrow_down,
                          size: 20, color: Colors.blue),
                      const Spacer(),
                      ElevatedButton.icon(
                        onPressed: _showAddPartyDialog,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add Party'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),

                // Content Panels
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : Row(
                          children: [
                            _buildPartiesListPanel(),
                            Expanded(
                                child: _selectedParty == null
                                    ? const Center(
                                        child: Text('Select a party'))
                                    : _buildPartyDetailPanel()),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteParty(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Party'),
        content: const Text(
            'Are you sure you want to delete this party? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _isLoading = true);
      try {
        await _apiService.deleteParty(id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Party deleted successfully')),
          );
          _selectedParty = null;
          await _fetchParties();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: ${e.toString()}')),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildPartiesListPanel() {
    return Container(
      width: 280,
      decoration: BoxDecoration(
          border: Border(right: BorderSide(color: Colors.grey.shade200)),
          color: Colors.white),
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
                fillColor: Colors.grey.shade50,
                isDense: true,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _filteredParties.length,
              itemBuilder: (context, index) {
                final party = _filteredParties[index];
                final isSelected = _selectedParty?['_id']?.toString() ==
                    party['_id']?.toString();
                return ListTile(
                  title: Text('${party['name']}',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal)),
                  selected: isSelected,
                  selectedTileColor: Colors.blue.withOpacity(0.05),
                  onTap: () => setState(() => _selectedParty = party),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPartyDetailPanel() {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('${_selectedParty?['name']}',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => _showEditPartyDialog(_selectedParty),
                      icon: const Icon(Icons.edit_outlined,
                          size: 18, color: Colors.blue),
                      tooltip: 'Edit Party',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () =>
                          _deleteParty(_selectedParty?['_id'].toString() ?? ''),
                      icon: const Icon(Icons.delete_outline,
                          size: 18, color: Colors.red),
                      tooltip: 'Delete Party',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 40,
                  runSpacing: 16,
                  children: [
                    _info('Phone Number', '${_selectedParty?['phone'] ?? '-'}'),
                    _info('Email', '${_selectedParty?['email'] ?? '-'}'),
                    _info('GSTIN', '${_selectedParty?['gstin'] ?? '-'}'),
                    _info('Designation',
                        '${_selectedParty?['designation'] ?? '-'}'),
                    _info('Billing Address',
                        '${_selectedParty?['billingAddress'] ?? '-'}'),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1).paddingOnly(bottom: 0),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Text('Transactions',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const Spacer(),
                const Icon(Icons.search, size: 20),
                const SizedBox(width: 12),
                const Icon(Icons.print_outlined, size: 20),
              ],
            ),
          ),
          Container(
            color: Colors.grey.shade50,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            child: Row(
              children: const [
                Expanded(
                    flex: 2,
                    child: Text('Type',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textGray))),
                Expanded(
                    flex: 2,
                    child: Text('Number',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textGray))),
                Expanded(
                    flex: 2,
                    child: Text('Date',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textGray))),
                Expanded(
                    flex: 2,
                    child: Text('Total',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textGray))),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long_outlined,
                      size: 60, color: Colors.blue.withOpacity(0.5)),
                  const SizedBox(height: 12),
                  const Text('No Transactions to show',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _info(String l, String v) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l,
              style: const TextStyle(fontSize: 10, color: AppColors.textGray)),
          const SizedBox(height: 4),
          Text(v,
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      );

  void _showAddPartyDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AddPartyDialog(
        onSuccess: (newParty) {
          _fetchParties(selectId: newParty['_id']);
        },
      ),
    );
  }

  void _showEditPartyDialog(dynamic party) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AddPartyDialog(
        party: party,
        onSuccess: (updatedParty) {
          _fetchParties(selectId: updatedParty['_id']);
        },
      ),
    );
  }
}

class AddPartyDialog extends StatefulWidget {
  final Function(dynamic) onSuccess;
  final dynamic party;
  const AddPartyDialog({super.key, required this.onSuccess, this.party});

  @override
  State<AddPartyDialog> createState() => _AddPartyDialogState();
}

class _AddPartyDialogState extends State<AddPartyDialog> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();
  bool _isLoading = false;

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _gstinController = TextEditingController();
  final _designationController = TextEditingController();
  final _billingAddressController = TextEditingController();
  final _shippingAddressController = TextEditingController();

  String _gstType = 'Unregistered/Consumer';

  @override
  void initState() {
    super.initState();
    if (widget.party != null) {
      _nameController.text = widget.party['name']?.toString() ?? '';
      _phoneController.text = widget.party['phone']?.toString() ?? '';
      _emailController.text = widget.party['email']?.toString() ?? '';
      _gstinController.text = widget.party['gstin']?.toString() ?? '';
      _designationController.text =
          widget.party['designation']?.toString() ?? '';
      _billingAddressController.text =
          widget.party['billingAddress']?.toString() ?? '';
      _shippingAddressController.text =
          widget.party['shippingAddress']?.toString() ?? '';

      final rawSavedGstType =
          widget.party['gstType']?.toString() ?? 'Unregistered/Consumer';
      final savedGstType = rawSavedGstType.trim();

      // Safety check to ensure the value exists in the dropdown items list
      if (_gstTypes.contains(savedGstType)) {
        _gstType = savedGstType;
      } else if (savedGstType
              .replaceAll(' ', '')
              .replaceAll('-', '')
              .toLowerCase() ==
          'registeredregular') {
        _gstType = 'Registered Business - Regular';
      } else if (savedGstType
              .replaceAll(' ', '')
              .replaceAll('-', '')
              .toLowerCase() ==
          'registeredcomposition') {
        _gstType = 'Registered Business - Composition';
      } else {
        _gstType = 'Unregistered/Consumer';
      }
    }
  }

  final List<String> _gstTypes = [
    'Registered Business - Regular',
    'Registered Business - Composition',
    'Unregistered/Consumer',
    'Overseas'
  ];

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        width: 800,
        constraints: const BoxConstraints(maxHeight: 700),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(widget.party != null ? 'Edit Party' : 'Add Party',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    splashRadius: 20,
                  ),
                ],
              ),
            ),

            // Form Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _buildTextField(
                              label: 'Party Name',
                              controller: _nameController,
                              hint: 'Enter Business/Person Name',
                              required: true,
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: _buildTextField(
                              label: 'Phone Number',
                              controller: _phoneController,
                              hint: 'Enter 10 digit number',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _buildTextField(
                              label: 'Email',
                              controller: _emailController,
                              hint: 'Enter email address',
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: _buildTextField(
                              label: 'GSTIN',
                              controller: _gstinController,
                              hint: 'Enter GST number',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _buildTextField(
                              label: 'Designation',
                              controller: _designationController,
                              hint: 'e.g. Director, Owner',
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: _buildDropdownField(
                              label: 'GST Type',
                              value: _gstType,
                              items: _gstTypes,
                              onChanged: (val) =>
                                  setState(() => _gstType = val!),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _buildTextField(
                        label: 'Billing Address',
                        controller: _billingAddressController,
                        hint: 'Enter complete billing address',
                        maxLines: 2,
                      ),
                      const SizedBox(height: 20),
                      _buildTextField(
                        label: 'Shipping Address',
                        controller: _shippingAddressController,
                        hint: 'Same as billing if empty',
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _handleSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 32, vertical: 16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : Text(widget.party != null
                            ? 'Update Party'
                            : 'Save Party'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    String? hint,
    bool required = false,
    bool isNumber = false,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label + (required ? ' *' : ''),
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textBlack)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          validator: required
              ? (value) => value == null || value.isEmpty
                  ? 'This field is required'
                  : null
              : null,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.primary),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String value,
    required List<String> items,
    required Function(String?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textBlack)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              onChanged: onChanged,
              items: items.map((String val) {
                return DropdownMenuItem<String>(
                  value: val,
                  child: Text(val, style: const TextStyle(fontSize: 13)),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final Map<String, dynamic> partyData = {
        'name': _nameController.text,
        'phone': _phoneController.text,
        'email': _emailController.text,
        'gstin': _gstinController.text,
        'designation': _designationController.text,
        'gstType': _gstType,
        'shippingAddress': _shippingAddressController.text.isEmpty
            ? _billingAddressController.text
            : _shippingAddressController.text,
        'openingBalance': 0.0,
      };

      dynamic result;
      if (widget.party != null) {
        result = await _apiService.updateParty(
            widget.party['_id'].toString(), partyData);
      } else {
        result = await _apiService.createParty(partyData);
      }

      if (mounted) {
        widget.onSuccess(result);
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Party added successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}

extension PaddingExtension on Widget {
  Widget paddingOnly({double bottom = 0}) =>
      Padding(padding: EdgeInsets.only(bottom: bottom), child: this);
}
