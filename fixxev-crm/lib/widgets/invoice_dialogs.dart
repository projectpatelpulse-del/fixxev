import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../constants/colors.dart';
import '../services/api_service.dart';
import '../widgets/responsive.dart';
import '../services/tax_service.dart';

class InvoiceDialogs {
  static void showSalesInvoiceDialog({
    required BuildContext context,
    Map<String, dynamic>? invoice,
    required Function(Map<String, dynamic>) onSave,
    bool isViewOnly = false,
  }) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => SalesInvoiceDialog(
        invoice: invoice,
        onSave: onSave,
        isViewOnly: isViewOnly,
      ),
    );
  }

  static void showExpenseInvoiceDialog({
    required BuildContext context,
    Map<String, dynamic>? invoice,
    required Function(Map<String, dynamic>) onSave,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => ExpenseInvoiceDialog(
        invoice: invoice,
        onSave: onSave,
      ),
    );
  }

  static void showDeliveryChallanDialog({
    required BuildContext context,
    Map<String, dynamic>? challan,
    required Function(Map<String, dynamic>) onSave,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => DeliveryChallanDialog(
        challan: challan,
        onSave: onSave,
      ),
    );
  }

  static void showBillToSupplyDialog({
    required BuildContext context,
    Map<String, dynamic>? bill,
    required Function(Map<String, dynamic>) onSave,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => BillToSupplyDialog(
        bill: bill,
        onSave: onSave,
      ),
    );
  }
}

class SalesInvoiceDialog extends StatefulWidget {
  final Map<String, dynamic>? invoice;
  final Function(Map<String, dynamic>) onSave;
  final bool isViewOnly;

  const SalesInvoiceDialog({super.key, this.invoice, required this.onSave, this.isViewOnly = false});

  @override
  State<SalesInvoiceDialog> createState() => _SalesInvoiceDialogState();
}

class _SalesInvoiceDialogState extends State<SalesInvoiceDialog> {
  final _apiService = ApiService();
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _customerNameController = TextEditingController();
  final _designationController = TextEditingController(text: 'Managing Director');
  final _emailController = TextEditingController();
  final _customerPhoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _customerGstController = TextEditingController();

  final _bankNameController = TextEditingController();
  final _accountNameController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _ifscCodeController = TextEditingController();

  final _termsController = TextEditingController(text: 'Thank you for doing business with us.');
  final _notesController = TextEditingController();
  final _invoiceNumberController = TextEditingController();
  final _discountController = TextEditingController(text: '0');
  final _placeOfSupplyController = TextEditingController(text: 'Haryana');

  // Items State
  final List<TextEditingController> _itemNames = [];
  final List<TextEditingController> _itemPrices = [];
  final List<TextEditingController> _itemQtys = [];
  final List<TextEditingController> _itemHsns = [];
  final List<TextEditingController> _itemTaxes = [];
  final List<String> _itemTaxTypes = [];

  String _status = 'Pending';
  String _paymentStatus = 'Pending';
  String _gstMode = 'GST Exclusive';
  List<Map<String, dynamic>> _templates = [];
  String? _selectedTemplateUrl;
  bool _isLoadingInitial = true;

  // Products for dropdown
  List<dynamic> _allProducts = [];
  bool _isLoadingProducts = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    try {
      final results = await Future.wait([
        _apiService.getProfile(),
        _apiService.getInvoiceTemplates(),
        if (widget.invoice == null) _apiService.getNextCRMInvoiceId('Sales') else Future.value(null),
      ]);

      final profile = results[0] as Map<String, dynamic>?;
      final templates = List<Map<String, dynamic>>.from(results[1] as List? ?? []);
      final nextId = results[2] as String?;

      if (mounted) {
        setState(() {
          _templates = templates;
          if (templates.isNotEmpty) {
            final def = templates.firstWhere((t) => t['isDefault'] == true, orElse: () => templates.first);
            _selectedTemplateUrl = def['fileUrl'];
          }

          if (profile != null) {
            final acc = profile['accountingDetails'] ?? {};
            _bankNameController.text = acc['bankName'] ?? '';
            _accountNameController.text = acc['accountHolderName'] ?? '';
            _accountNumberController.text = acc['accountNumber'] ?? '';
            _ifscCodeController.text = acc['ifscCode'] ?? '';
          }

          if (widget.invoice != null) {
            final inv = widget.invoice!;
            _customerNameController.text = inv['customerName'] ?? inv['clientName'] ?? '';
            _designationController.text = inv['designation'] ?? 'Managing Director';
            _emailController.text = inv['customerEmail'] ?? inv['email'] ?? '';
            _customerPhoneController.text = (inv['customerPhone'] ?? inv['phone'] ?? '').toString().replaceAll('+91 ', '');
            _addressController.text = inv['address'] ?? inv['billingAddress'] ?? '';
            _customerGstController.text = inv['customerGst'] ?? inv['gstNumber'] ?? '';
            _bankNameController.text = inv['bankName'] ?? _bankNameController.text;
            _accountNameController.text = inv['accountName'] ?? _accountNameController.text;
            _accountNumberController.text = inv['accountNumber'] ?? _accountNumberController.text;
            _ifscCodeController.text = inv['ifscCode'] ?? _ifscCodeController.text;
            _termsController.text = inv['termsAndConditions'] ?? _termsController.text;
            _notesController.text = inv['notes'] ?? '';
            _invoiceNumberController.text = inv['displayInvoiceNo'] ?? inv['invoiceId'] ?? '';
            _discountController.text = inv['discountPercentage']?.toString() ?? inv['discountPercent']?.toString() ?? '0';
            _status = inv['status'] ?? 'Pending';
            _paymentStatus = inv['paymentStatus'] ?? 'Pending';
            _gstMode = inv['gstMode'] ?? 'GST Exclusive';
            _selectedTemplateUrl = inv['templateUrl'] ?? _selectedTemplateUrl;
            _placeOfSupplyController.text = inv['placeOfSupply'] ?? inv['state'] ?? inv['supplyPlace'] ?? 'Haryana';

            final rawItems = inv['items'] as List? ?? inv['customItems'] as List? ?? [];
            for (var item in rawItems) {
              _addItem(
                name: item['name'] ?? item['productName'] ?? '',
                price: item['price']?.toString() ?? '0',
                qty: (item['quantity'] ?? item['qty'])?.toString() ?? '1',
                hsn: item['hsnCode'] ?? item['hsn'] ?? '8512',
                tax: (item['taxRate'] ?? item['taxPercent'] ?? '18').toString(),
                taxType: item['taxType'] ?? 'GST',
              );
            }
          } else {
            if (nextId != null) _invoiceNumberController.text = nextId;
            _addItem();
          }
          _isLoadingInitial = false;
        });
      }
      
      // Fetch initial products
      setState(() => _isLoadingProducts = true);
      _apiService.getProducts(onlyActive: true).then((response) {
        if (mounted) {
          setState(() {
            _allProducts = response['products'] ?? [];
            _isLoadingProducts = false;
          });
        }
      }).catchError((_) {
        if (mounted) setState(() => _isLoadingProducts = false);
      });
    } catch (e) {
      if (mounted) setState(() => _isLoadingInitial = false);
    }
  }

  void _addItem({String name = '', String price = '0', String qty = '1', String hsn = '8512', String tax = '18', String taxType = 'GST'}) {
    _itemNames.add(TextEditingController(text: name));
    _itemPrices.add(TextEditingController(text: price));
    _itemQtys.add(TextEditingController(text: qty));
    _itemHsns.add(TextEditingController(text: hsn));
    _itemTaxes.add(TextEditingController(text: tax));
    _itemTaxTypes.add(taxType);
  }

  double get _total {
    return _summary['total'] ?? 0.0;
  }

  Map<String, double> get _summary {
    double subtotal = 0;
    double tax = 0;
    for (int i = 0; i < _itemNames.length; i++) {
      final p = double.tryParse(_itemPrices[i].text) ?? 0;
      final q = int.tryParse(_itemQtys[i].text) ?? 1;
      final r = double.tryParse(_itemTaxes[i].text) ?? 18.0;
      final t = _itemTaxTypes[i];
      
      final calc = TaxCalculation.calculate(
        price: p,
        quantity: q,
        taxRate: r,
        taxType: t,
        isInclusive: _gstMode == 'GST Inclusive',
      );
      subtotal += calc.subtotal;
      tax += calc.totalTax;
    }
    final discountPercent = double.tryParse(_discountController.text) ?? 0;
    final totalBeforeDiscount = subtotal + tax;
    final discountAmount = totalBeforeDiscount * (discountPercent / 100);
    final finalTotal = totalBeforeDiscount - discountAmount;
    
    return {
      'subtotal': subtotal,
      'tax': tax,
      'discount': discountAmount,
      'total': finalTotal,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingInitial) return const Center(child: CircularProgressIndicator());
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 24, vertical: 24),
      child: Container(
        width: isDesktop ? 900 : (isMobile ? double.infinity : 700),
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 30, offset: const Offset(0, 10)),
          ],
        ),
        child: Column(
          children: [
            // Header
            _buildHeader(),
            
            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionTitle('Customer Information'),
                      const SizedBox(height: 16),
                      _buildResponsiveRow([
                        _buildField(controller: _customerNameController, label: 'Customer Name', icon: Icons.person_outline, isRequired: true),
                        _buildField(controller: _designationController, label: 'Designation', icon: Icons.badge_outlined),
                      ], isDesktop),
                      const SizedBox(height: 16),
                      _buildResponsiveRow([
                        _buildField(controller: _emailController, label: 'Customer Email', icon: Icons.alternate_email),
                        _buildField(controller: _customerPhoneController, label: 'Customer Phone', icon: Icons.phone_android, prefixText: '+91 ', isNumber: true, maxLength: 10),
                      ], isDesktop),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(flex: 2, child: _buildField(controller: _addressController, label: 'Customer Address', icon: Icons.location_on_outlined, maxLines: 2, isRequired: true)),
                          const SizedBox(width: 16),
                          Expanded(child: _buildField(controller: _placeOfSupplyController, label: 'Place of Supply', icon: Icons.map_outlined, isRequired: true)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildField(controller: _customerGstController, label: 'GSTIN (Optional)', icon: Icons.assignment_outlined),

                      const SizedBox(height: 24),
                      _buildSectionTitle('Account Details'),
                      const SizedBox(height: 12),
                      _buildResponsiveRow([
                        _buildField(controller: _bankNameController, label: 'Bank Name', icon: Icons.account_balance_outlined, isRequired: true),
                        _buildField(controller: _accountNameController, label: 'Account Name', icon: Icons.person_outline, isRequired: true),
                      ], isDesktop),
                      const SizedBox(height: 12),
                      _buildResponsiveRow([
                        _buildField(controller: _accountNumberController, label: 'Account Number', icon: Icons.pin_outlined, isRequired: true),
                        _buildField(controller: _ifscCodeController, label: 'IFSC Code', icon: Icons.code_outlined, isRequired: true),
                      ], isDesktop),

                      const SizedBox(height: 24),
                      _buildSectionTitle('Terms & Notes'),
                      const SizedBox(height: 12),
                      _buildField(controller: _termsController, label: 'Terms & Conditions', icon: Icons.article_outlined, maxLines: 3),
                      const SizedBox(height: 12),
                      _buildField(controller: _notesController, label: 'Notes (Optional)', icon: Icons.edit_note_outlined, maxLines: 2),

                      const SizedBox(height: 24),
                      _buildSectionTitle('Invoice Settings'),
                      const SizedBox(height: 16),
                      _buildResponsiveRow([
                        _buildField(controller: _invoiceNumberController, label: 'Invoice Number', icon: Icons.numbers, isRequired: true),
                        _buildField(controller: _discountController, label: 'Discount (%)', icon: Icons.percent, isNumber: true),
                      ], isDesktop),
                      const SizedBox(height: 16),
                      _buildGstModeToggle(),

                      if (_templates.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        _buildSectionTitle('Template'),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 100,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _templates.length + 1,
                            separatorBuilder: (_, __) => const SizedBox(width: 12),
                            itemBuilder: (context, index) {
                              if (index == 0) return _buildTemplateItem('Standard', null);
                              final t = _templates[index - 1];
                              return _buildTemplateItem(t['name'], t['fileUrl']);
                            },
                          ),
                        ),
                      ],

                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildSectionTitle('Selected Items'),
                          if (!widget.isViewOnly)
                            TextButton.icon(
                              onPressed: () => setState(() => _addItem()),
                              icon: const Icon(Icons.add),
                              label: const Text('Add Manual Item'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _itemNames.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) => _buildItemRow(index),
                      ),

                      const SizedBox(height: 32),
                      _buildSummarySection(),
                    ],
                  ),
                ),
              ),
            ),

            // Footer Actions
            _buildFooter(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [AppColors.primary, AppColors.primary.withOpacity(0.85)]),
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
      ),
      child: Row(
        children: [
          const Icon(Icons.receipt_long, color: Colors.white, size: 20),
          const SizedBox(width: 16),
          Text(
            widget.isViewOnly ? 'View Sales Invoice' : (widget.invoice == null ? 'Create Sales Invoice' : 'Edit Sales Invoice'),
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.white)),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textBlack));
  }

  Widget _buildResponsiveRow(List<Widget> children, bool isDesktop) {
    if (isDesktop) return Row(children: children.map((c) => Expanded(child: Padding(padding: const EdgeInsets.only(right: 16), child: c))).toList());
    return Column(children: children.map((c) => Padding(padding: const EdgeInsets.only(bottom: 12), child: c)).toList());
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isNumber = false,
    int? maxLength,
    int maxLines = 1,
    String? prefixText,
    bool isCompact = false,
    bool isRequired = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isCompact) ...[
          RichText(
            text: TextSpan(
              text: label,
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12, color: AppColors.textGray),
              children: [
                if (isRequired)
                  const TextSpan(text: ' *', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(height: 6),
        ],
        TextFormField(
          controller: controller,
          enabled: !widget.isViewOnly,
          maxLength: maxLength,
          maxLines: maxLines,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
            counterText: "",
            prefixIcon: Icon(icon, size: 16),
            prefixText: prefixText,
            hintText: 'Enter $label',
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey[300]!)),
          ),
          validator: (v) {
            if (isRequired && (v == null || v.isEmpty)) {
              return 'This field is required';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildItemRow(int index) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _buildProductAutocomplete(index),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 1,
                child: _buildField(
                  controller: _itemHsns[index],
                  label: 'HSN',
                  icon: Icons.numbers,
                  isCompact: true,
                ),
              ),
              if (!widget.isViewOnly)
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                  onPressed: () {
                    if (_itemNames.length > 1) {
                      setState(() {
                        _itemNames.removeAt(index);
                        _itemPrices.removeAt(index);
                        _itemQtys.removeAt(index);
                        _itemHsns.removeAt(index);
                        _itemTaxes.removeAt(index);
                        _itemTaxTypes.removeAt(index);
                      });
                    }
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildField(
                  controller: _itemPrices[index],
                  label: 'Price',
                  icon: Icons.currency_rupee,
                  isNumber: true,
                  isCompact: true,
                  isRequired: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildField(
                  controller: _itemQtys[index],
                  label: 'Qty',
                  icon: Icons.unfold_more,
                  isNumber: true,
                  isCompact: true,
                  isRequired: true,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _itemTaxTypes[index],
                    isDense: true,
                    style: const TextStyle(fontSize: 12, color: Colors.black),
                    items: const [
                      DropdownMenuItem(value: 'GST', child: Text('GST')),
                      DropdownMenuItem(value: 'IGST', child: Text('IGST')),
                    ],
                    onChanged: widget.isViewOnly ? null : (v) => setState(() => _itemTaxTypes[index] = v!),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildField(
                  controller: _itemTaxes[index],
                  label: '%',
                  icon: Icons.percent,
                  isNumber: true,
                  isCompact: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTemplateItem(String name, String? url) {
    final isSelected = _selectedTemplateUrl == url;
    return GestureDetector(
      onTap: widget.isViewOnly ? null : () => setState(() => _selectedTemplateUrl = url),
      child: Container(
        width: 80,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? AppColors.primary : Colors.grey[300]!, width: isSelected ? 2 : 1),
        ),
        child: Column(
          children: [
            Expanded(child: url != null ? Image.network(url, fit: BoxFit.cover) : const Icon(Icons.description_outlined, color: Colors.grey)),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(2),
              color: isSelected ? AppColors.primary : Colors.grey[100],
              child: Text(name, style: TextStyle(fontSize: 9, color: isSelected ? Colors.white : Colors.black), textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGstModeToggle() {
    final bool isInclusive = _gstMode == 'GST Inclusive';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('GST Mode', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 12, color: AppColors.textGray)),
        const SizedBox(height: 8),
        Row(
          children: [
            _buildGstModeOption('GST Exclusive', !isInclusive),
            const SizedBox(width: 16),
            _buildGstModeOption('GST Inclusive', isInclusive),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          isInclusive 
            ? 'Inclusive: GST is extracted from the entered amount.' 
            : 'Exclusive: GST is added on top of the entered amount.',
          style: TextStyle(fontSize: 11, color: Colors.grey[600], fontStyle: FontStyle.italic),
        ),
      ],
    );
  }

  Widget _buildGstModeOption(String mode, bool isSelected) {
    return InkWell(
      onTap: widget.isViewOnly ? null : () => setState(() => _gstMode = mode),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withOpacity(0.1) : Colors.transparent,
          border: Border.all(color: isSelected ? AppColors.primary : Colors.grey[300]!),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 16,
              color: isSelected ? AppColors.primary : Colors.grey,
            ),
            const SizedBox(width: 8),
            Text(
              mode,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? AppColors.primary : Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummarySection() {
    final summary = _summary;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey[200]!)),
      child: Column(
        children: [
          _buildSummaryRow('Subtotal (Taxable Amount)', summary['subtotal']!),
          const SizedBox(height: 8),
          _buildSummaryRow('Total Tax', summary['tax']!),
          if (summary['discount']! > 0) ...[
            const SizedBox(height: 8),
            _buildSummaryRow('Discount', -summary['discount']!, color: Colors.red),
          ],
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total Amount', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Text('₹ ${summary['total']!.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Text('Payment Status:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(width: 12),
              _buildChoiceChip('Paid', _paymentStatus == 'Paid', (v) => setState(() => _paymentStatus = 'Paid')),
              const SizedBox(width: 8),
              _buildChoiceChip('Pending', _paymentStatus == 'Pending', (v) => setState(() => _paymentStatus = 'Pending')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, double amount, {Color? color}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textGray)),
        Text(
          '₹ ${amount.abs().toStringAsFixed(2)}', 
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color ?? AppColors.textBlack)
        ),
      ],
    );
  }

  Widget _buildChoiceChip(String label, bool isSelected, Function(bool) onSelected) {
    return ChoiceChip(
      label: Text(label, style: TextStyle(color: isSelected ? Colors.white : Colors.black, fontSize: 12)),
      selected: isSelected,
      onSelected: widget.isViewOnly ? null : onSelected,
      selectedColor: AppColors.primary,
      backgroundColor: Colors.white,
    );
  }

  Widget _buildSearchResultCard(dynamic p, VoidCallback onAdd) {
    return Container(
      width: 250,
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
              width: 50,
              height: 50,
              fit: BoxFit.cover,
              errorBuilder: (c, e, s) => const Icon(Icons.inventory_2, size: 30, color: Colors.grey),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(p['name'] ?? '',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text('₹${(p['price'] ?? 0).toDouble().toStringAsFixed(2)}',
                    style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 11)),
                if (p['hsn'] != null && p['hsn'].isNotEmpty)
                  Text('HSN: ${p['hsn']}', style: const TextStyle(color: Colors.grey, fontSize: 10)),
              ],
            ),
          ),
          IconButton(
            onPressed: onAdd,
            icon: const Icon(Icons.add_circle, color: AppColors.primary, size: 24),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  Widget _buildProductAutocomplete(int index) {
    return LayoutBuilder(
      builder: (context, constraints) => RawAutocomplete<Map<String, dynamic>>(
        textEditingController: _itemNames[index],
        focusNode: FocusNode(),
        optionsBuilder: (TextEditingValue textEditingValue) {
          if (_allProducts.isEmpty) return const Iterable<Map<String, dynamic>>.empty();
          
          return _allProducts.where((dynamic p) {
            final name = (p['name'] ?? '').toString().toLowerCase();
            final search = textEditingValue.text.toLowerCase();
            return name.contains(search);
          }).map((e) => Map<String, dynamic>.from(e));
        },
        displayStringForOption: (Map<String, dynamic> option) => option['name']!,
        fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
          return TextFormField(
            controller: controller,
            focusNode: focusNode,
            enabled: !widget.isViewOnly,
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.shopping_bag_outlined, size: 16),
              hintText: 'Enter Item Name',
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey[300]!)),
            ),
            validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
          );
        },
        optionsViewBuilder: (context, onSelected, options) {
          return Align(
            alignment: Alignment.topLeft,
            child: Material(
              elevation: 4.0,
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: constraints.maxWidth,
                child: ListView.builder(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  itemCount: options.length,
                  itemBuilder: (BuildContext context, int i) {
                    final Map<String, dynamic> option = options.elementAt(i);
                    return InkWell(
                      onTap: () => onSelected(option),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Image.network(
                                option['image'] ?? 'https://via.placeholder.com/40',
                                width: 35,
                                height: 35,
                                fit: BoxFit.cover,
                                errorBuilder: (c, e, s) => const Icon(Icons.inventory_2, size: 20, color: Colors.grey),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    option['name'],
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    'HSN: ${option['hsn'] ?? 'N/A'}',
                                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '₹${(option['price'] ?? 0).toDouble().toStringAsFixed(2)}',
                              style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        },
        onSelected: (Map<String, dynamic> selection) {
          setState(() {
            _itemPrices[index].text = (selection['price'] ?? 0).toString();
            _itemHsns[index].text = selection['hsn'] ?? '8512';
            _itemTaxes[index].text = (selection['tax'] ?? 18).toString();
          });
        },
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.grey[50], border: Border(top: BorderSide(color: Colors.grey[200]!)), borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(24), bottomRight: Radius.circular(24))),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(widget.isViewOnly ? 'Close' : 'Cancel')),
          if (!widget.isViewOnly) ...[
            const SizedBox(width: 16),
            ElevatedButton(
              onPressed: _handleSave,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Text('Save Invoice', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ],
      ),
    );
  }

  void _handleSave() {
    final summary = _summary;
    if (_formKey.currentState!.validate()) {
      if (_itemNames.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please add at least one item to the invoice.')),
        );
        return;
      }
      final items = List.generate(_itemNames.length, (i) {
        final price = double.tryParse(_itemPrices[i].text) ?? 0.0;
        final qty = int.tryParse(_itemQtys[i].text) ?? 1;
        final taxRate = double.tryParse(_itemTaxes[i].text) ?? 18.0;
        final taxType = _itemTaxTypes[i];
        
        final calc = TaxCalculation.calculate(
          price: price,
          quantity: qty,
          taxRate: taxRate,
          taxType: taxType,
          isInclusive: _gstMode == 'GST Inclusive',
        );
        
        return {
          'name': _itemNames[i].text,
          'price': price,
          'quantity': qty,
          'hsn': _itemHsns[i].text,
          'hsnCode': _itemHsns[i].text,
          'taxRate': taxRate,
          'placeOfSupply': _placeOfSupplyController.text,
          'state': _placeOfSupplyController.text,
          'taxType': taxType,
          'taxableValue': calc.subtotal,
          'totalTax': calc.totalTax,
          'gstMode': _gstMode,
          if (taxType == 'GST') ...{
            'cgstRate': taxRate / 2,
            'cgstAmount': calc.cgstAmount,
            'sgstRate': taxRate / 2,
            'sgstAmount': calc.sgstAmount,
          } else ...{
            'igstRate': taxRate,
            'igstAmount': calc.igstAmount,
          }
        };
      });

      final data = {
        'customerName': _customerNameController.text,
        'designation': _designationController.text,
        'customerEmail': _emailController.text,
        'customerPhone': _customerPhoneController.text,
        'address': _addressController.text,
        'billingAddress': _addressController.text,
        'customerGst': _customerGstController.text,
        'gstNumber': _customerGstController.text,
        'bankName': _bankNameController.text,
        'accountName': _accountNameController.text,
        'accountNumber': _accountNumberController.text,
        'ifscCode': _ifscCodeController.text,
        'termsAndConditions': _termsController.text,
        'notes': _notesController.text,
        'invoiceId': _invoiceNumberController.text,
        'displayInvoiceNo': _invoiceNumberController.text,
        'discountPercent': double.tryParse(_discountController.text) ?? 0.0,
        'discountPercentage': double.tryParse(_discountController.text) ?? 0.0,
        'paymentStatus': _paymentStatus,
        'templateUrl': _selectedTemplateUrl,
        'date': widget.invoice?['date'] ?? DateTime.now().toIso8601String(),
        'items': items,
        'subtotal': summary['subtotal'],
        'totalTax': summary['tax'],
        'discountAmount': summary['discount'],
        'gstMode': _gstMode,
        'totalAmount': summary['total'],
      };
      widget.onSave(data);
      Navigator.pop(context);
    }
  }
}

class ExpenseInvoiceDialog extends StatefulWidget {
  final Map<String, dynamic>? invoice;
  final Function(Map<String, dynamic>) onSave;

  const ExpenseInvoiceDialog({super.key, this.invoice, required this.onSave});

  @override
  State<ExpenseInvoiceDialog> createState() => _ExpenseInvoiceDialogState();
}

class _ExpenseInvoiceDialogState extends State<ExpenseInvoiceDialog> {
  final _formKey = GlobalKey<FormState>();
  final _expenseTypeController = TextEditingController();
  final _vendorNameController = TextEditingController();
  final _categoryController = TextEditingController();
  final _amountController = TextEditingController();
  final _referenceIdController = TextEditingController();
  final _notesController = TextEditingController();
  
  String _paymentStatus = 'Pending';
  String _paymentMethod = 'Others';
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    if (widget.invoice != null) {
      final inv = widget.invoice!;
      final invType = inv['expenseType']?.toString() ?? '';
      final invVendor = inv['vendorName']?.toString() ?? '';
      final invCategory = (inv['category'] ?? inv['categoryName'])?.toString() ?? '';
      
      if (invType.isNotEmpty) {
        _expenseTypeController.text = invType;
        _vendorNameController.text = invVendor;
      } else {
        // Fallback for older records where type might be in vendorName
        _expenseTypeController.text = invVendor;
        _vendorNameController.text = '';
      }
      _categoryController.text = invCategory;
      _amountController.text = inv['totalAmount']?.toString() ?? '';
      _referenceIdController.text = (inv['referenceId'] ?? inv['invoiceId'])?.toString() ?? '';
      _notesController.text = inv['notes']?.toString() ?? '';
      
      final status = inv['paymentStatus']?.toString() ?? 'Pending';
      _paymentStatus = (status == 'Paid' || status == 'Pending') ? status : 'Pending';
      
      final method = inv['paymentMethod']?.toString() ?? 'Others';
      const methods = ['Cash', 'Bank Transfer', 'Online/UPI', 'Card', 'Others'];
      _paymentMethod = methods.contains(method) ? method : 'Others';

      _selectedDate = inv['date'] != null 
          ? DateTime.parse(inv['date'].toString()) 
          : DateTime.now();
    } else {
      _fetchNextId();
    }
  }

  Future<void> _fetchNextId() async {
    try {
      final nextId = await ApiService().getNextCRMInvoiceId('Expense');
      setState(() => _referenceIdController.text = nextId);
    } catch (e) {
      debugPrint('Error fetching next ID: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 700,
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.invoice == null ? 'Create Expense Invoice' : 'Edit Expense Invoice',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: _buildTextField(
                        controller: _expenseTypeController,
                        label: 'Expense Type',
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 1,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Date', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          InkWell(
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _selectedDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2100),
                              );
                              if (picked != null) setState(() => _selectedDate = picked);
                            },
                            child: Container(
                              height: 40,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade400),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.calendar_today, size: 14, color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Text("${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}", style: const TextStyle(fontSize: 13)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        controller: _categoryController,
                        label: 'Category',
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildTextField(
                        controller: _amountController,
                        label: 'Amount',
                        keyboardType: TextInputType.number,
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        controller: _vendorNameController,
                        label: 'Vendor Name (Optional)',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildTextField(
                        controller: _referenceIdController,
                        label: 'Reference / Receipt ID',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Payment Method', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade400),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _paymentMethod,
                                isExpanded: true,
                                style: const TextStyle(fontSize: 13, color: Colors.black),
                                items: ['Cash', 'Bank Transfer', 'Online/UPI', 'Card', 'Others']
                                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                                    .toList(),
                                onChanged: (v) => setState(() => _paymentMethod = v!),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(child: SizedBox()),
                  ],
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: _notesController,
                  label: 'Notes / Description',
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                const Text('Payment Status', style: TextStyle(fontWeight: FontWeight.bold)),
                Row(
                  children: [
                    Radio<String>(
                      value: 'Paid',
                      groupValue: _paymentStatus,
                      onChanged: (v) => setState(() => _paymentStatus = v!),
                    ),
                    const Text('Paid'),
                    Radio<String>(
                      value: 'Pending',
                      groupValue: _paymentStatus,
                      onChanged: (v) => setState(() => _paymentStatus = v!),
                    ),
                    const Text('Pending'),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                    const SizedBox(width: 16),
                    ElevatedButton(
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          widget.onSave({
                            'expenseType': _expenseTypeController.text,
                            'vendorName': _vendorNameController.text,
                            'category': _categoryController.text,
                            'totalAmount': double.tryParse(_amountController.text) ?? 0.0,
                            'paymentStatus': _paymentStatus,
                            'paymentMethod': _paymentMethod,
                            'referenceId': _referenceIdController.text,
                            'invoiceId': _referenceIdController.text,
                            'notes': _notesController.text,
                            'date': _selectedDate.toIso8601String(),
                          });
                          Navigator.pop(context);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('Save Expense', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            isDense: true,
            hintText: 'Enter $label',
            hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade400),
          ),
          style: const TextStyle(fontSize: 13),
          keyboardType: keyboardType,
          validator: validator,
        ),
      ],
    );
  }
}

class DeliveryChallanDialog extends StatefulWidget {
  final Map<String, dynamic>? challan;
  final Function(Map<String, dynamic>) onSave;

  const DeliveryChallanDialog({super.key, this.challan, required this.onSave});

  @override
  State<DeliveryChallanDialog> createState() => _DeliveryChallanDialogState();
}

class _DeliveryChallanDialogState extends State<DeliveryChallanDialog> {
  final _formKey = GlobalKey<FormState>();
  final _customerNameController = TextEditingController();
  final List<String> _items = [];
  String _deliveryStatus = 'In Transit';
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    if (widget.challan != null) {
      _customerNameController.text = widget.challan!['customerName'] ?? widget.challan!['clientName'] ?? '';
      _deliveryStatus = widget.challan!['status'] ?? 'In Transit';
      _selectedDate = widget.challan!['date'] != null 
          ? DateTime.parse(widget.challan!['date'].toString()) 
          : DateTime.now();
      if (widget.challan!['items'] != null) {
        _items.clear();
        final items = List<Map<String, dynamic>>.from(widget.challan!['items']);
        _items.addAll(items.map((e) => e['name']?.toString() ?? '').toList());
      }
      if (_items.isEmpty) _items.add('');
    } else {
      _items.add('');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 600,
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.challan == null ? 'Create Delivery Challan' : 'Edit Delivery Challan',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
              const Divider(),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _customerNameController,
                label: 'Customer',
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              const Text('Items', style: TextStyle(fontWeight: FontWeight.bold)),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _items.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              initialValue: _items[index],
                              onChanged: (v) => _items[index] = v,
                              decoration: const InputDecoration(
                                labelText: 'Item Description',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: AppColors.error),
                            onPressed: () {
                              if (_items.length > 1) {
                                setState(() => _items.removeAt(index));
                              }
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() => _items.add('')),
                icon: const Icon(Icons.add),
                label: const Text('Add Item'),
              ),
              const SizedBox(height: 16),
              const Text('Delivery Status', style: TextStyle(fontWeight: FontWeight.bold)),
              DropdownButton<String>(
                value: _deliveryStatus,
                isExpanded: true,
                items: ['Delivered', 'In Transit', 'Pending', 'Cancelled']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) => setState(() => _deliveryStatus = v!),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        widget.onSave({
                          'customerName': _customerNameController.text,
                          'items': _items.map((desc) => {'name': desc, 'price': 0, 'quantity': 1}).toList(),
                          'status': _deliveryStatus,
                          'date': _selectedDate.toIso8601String(),
                        });
                        Navigator.pop(context);
                      }
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                    child: const Text('Save Challan', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      validator: validator,
    );
  }
}

class BillToSupplyDialog extends StatefulWidget {
  final Map<String, dynamic>? bill;
  final Function(Map<String, dynamic>) onSave;

  const BillToSupplyDialog({super.key, this.bill, required this.onSave});

  @override
  State<BillToSupplyDialog> createState() => _BillToSupplyDialogState();
}

class _BillToSupplyDialogState extends State<BillToSupplyDialog> {
  final _formKey = GlobalKey<FormState>();
  final _partyNameController = TextEditingController();
  final _gstNumberController = TextEditingController();
  final _supplyPlaceController = TextEditingController();
  final _amountController = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    if (widget.bill != null) {
      _partyNameController.text = widget.bill!['partyName'] ?? '';
      _gstNumberController.text = widget.bill!['gstNumber'] ?? '';
      _supplyPlaceController.text = widget.bill!['supplyPlace'] ?? '';
      _amountController.text = widget.bill!['totalAmount']?.toString() ?? '';
      _selectedDate = widget.bill!['date'] != null 
          ? DateTime.parse(widget.bill!['date'].toString()) 
          : DateTime.now();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 600,
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.bill == null ? 'Create Bill To Supply' : 'Edit Bill To Supply',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
              const Divider(),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _partyNameController,
                label: 'Party Name',
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _gstNumberController,
                label: 'GST Number',
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller: _supplyPlaceController,
                      label: 'Place of Supply',
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTextField(
                      controller: _amountController,
                      label: 'Amount',
                      keyboardType: TextInputType.number,
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        widget.onSave({
                          'partyName': _partyNameController.text,
                          'gstNumber': _gstNumberController.text,
                          'supplyPlace': _supplyPlaceController.text,
                          'totalAmount': double.tryParse(_amountController.text) ?? 0.0,
                          'date': _selectedDate.toIso8601String(),
                        });
                        Navigator.pop(context);
                      }
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                    child: const Text('Save Bill', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      keyboardType: keyboardType,
      validator: validator,
    );
  }
}
