import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../services/api_service.dart';

class BillOfSupplyDialog extends StatefulWidget {
  final Map<String, dynamic>? bill;
  final Map<String, dynamic>? order; // pre-fill from an order
  final Function(Map<String, dynamic>) onSave;
  final bool isViewOnly;

  const BillOfSupplyDialog({
    super.key,
    this.bill,
    this.order,
    required this.onSave,
    this.isViewOnly = false,
  });

  @override
  State<BillOfSupplyDialog> createState() => _BillOfSupplyDialogState();
}

class _BillOfSupplyDialogState extends State<BillOfSupplyDialog> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();

  // Controllers
  final _partyNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _gstCtrl = TextEditingController();
  final _supplyPlaceCtrl = TextEditingController();
  final _billingAddrCtrl = TextEditingController();
  final _shippingAddrCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _termsCtrl = TextEditingController();
  final _orderIdCtrl = TextEditingController();

  String _status = 'Draft';
  DateTime _date = DateTime.now();
  List<Map<String, dynamic>> _items = [];
  bool _isSaving = false;

  // order reference (MongoDB _id) for auto-populate
  String? _orderRefId;

  // available orders for dropdown
  List<Map<String, dynamic>> _orders = [];
  bool _loadingOrders = true;

  @override
  void initState() {
    super.initState();
    _termsCtrl.text = 'Due on Receipt';

    // Pre-fill from existing bill
    if (widget.bill != null) {
      final b = widget.bill!;
      _partyNameCtrl.text = b['partyName'] ?? '';
      _phoneCtrl.text = b['customerPhone'] ?? '';
      _emailCtrl.text = b['customerEmail'] ?? '';
      _gstCtrl.text = b['gstNumber'] ?? '';
      _supplyPlaceCtrl.text = b['supplyPlace'] ?? '';
      _billingAddrCtrl.text = b['billingAddress'] ?? '';
      _shippingAddrCtrl.text = b['shippingAddress'] ?? '';
      _notesCtrl.text = b['notes'] ?? '';
      _termsCtrl.text = b['terms'] ?? 'Due on Receipt';
      _orderIdCtrl.text = b['orderId'] ?? '';
      _status = b['status'] ?? 'Draft';
      _orderRefId = b['orderRef'];
      if (b['date'] != null) {
        try { _date = DateTime.parse(b['date'].toString()); } catch (_) {}
      }
      final rawItems = b['items'] as List<dynamic>? ?? [];
      _items = rawItems.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }

    // Pre-fill from order passed directly
    if (widget.order != null) {
      _prefillFromOrder(widget.order!);
    }

    _fetchOrders();
  }

  void _prefillFromOrder(Map<String, dynamic> order) {
    _partyNameCtrl.text = order['customerName'] ?? '';
    _phoneCtrl.text = order['customerPhone'] ?? '';
    _emailCtrl.text = order['customerEmail'] ?? '';
    _gstCtrl.text = order['gstNumber'] ?? '';
    _supplyPlaceCtrl.text = order['state'] ?? '';
    _billingAddrCtrl.text = [
      order['billingAddress'],
      order['billingCity'],
      order['billingZip']
    ].where((v) => v != null && v.toString().isNotEmpty).join(', ');
    _shippingAddrCtrl.text = [
      order['shippingAddress'],
      order['shippingCity'],
      order['shippingZip']
    ].where((v) => v != null && v.toString().isNotEmpty).join(', ');
    _orderIdCtrl.text = order['orderId'] ?? order['displayOrderId'] ?? '';
    _orderRefId = order['_id']?.toString();

    final rawItems = order['items'] as List<dynamic>? ?? [];
    _items = rawItems.map((e) {
      final item = Map<String, dynamic>.from(e as Map);
      final price = (item['price'] as num?)?.toDouble() ?? 0.0;
      final qty = (item['quantity'] as num?)?.toInt() ?? 1;
      final discount = (item['discount'] as num?)?.toDouble() ?? 0.0;
      return {
        'name': item['name'] ?? '',
        'hsn': item['hsn'] ?? '',
        'description': item['description'] ?? '',
        'quantity': qty,
        'uom': item['uom'] ?? 'PCS',
        'price': price,
        'discount': discount,
        'totalAmount': (price * qty) * (1 - (discount / 100)),
      };
    }).toList();
  }

  Future<void> _fetchOrders() async {
    try {
      final data = await _apiService.getOrders(page: 1, limit: 100);
      if (mounted) {
        setState(() {
          _orders = List<Map<String, dynamic>>.from(data['orders'] ?? []);
          _loadingOrders = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingOrders = false);
    }
  }

  double get _grandTotal {
    return _items.fold(0.0, (sum, item) {
      final price = (item['price'] as num?)?.toDouble() ?? 0.0;
      final qty = (item['quantity'] as num?)?.toInt() ?? 1;
      final discount = (item['discount'] as num?)?.toDouble() ?? 0.0;
      return sum + (price * qty) * (1 - (discount / 100));
    });
  }

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

  void _addItem() {
    setState(() {
      _items.add({
        'name': '',
        'hsn': '',
        'description': '',
        'quantity': 1,
        'uom': 'PCS',
        'price': 0.0,
        'discount': 0.0,
        'totalAmount': 0.0
      });
    });
  }

  void _removeItem(int index) => setState(() => _items.removeAt(index));

  void _updateItem(int index, String field, dynamic value) {
    setState(() {
      _items[index][field] = value;
      final price = ((_items[index]['price']) as num?)?.toDouble() ?? 0.0;
      final qty = ((_items[index]['quantity']) as num?)?.toInt() ?? 1;
      final discount = ((_items[index]['discount']) as num?)?.toDouble() ?? 0.0;
      _items[index]['totalAmount'] = (price * qty) * (1 - (discount / 100));
    });
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    // Recalculate totals
    for (int i = 0; i < _items.length; i++) {
      final price = ((_items[i]['price']) as num?)?.toDouble() ?? 0.0;
      final qty = ((_items[i]['quantity']) as num?)?.toInt() ?? 1;
      final discount = ((_items[i]['discount']) as num?)?.toDouble() ?? 0.0;
      _items[i]['totalAmount'] = (price * qty) * (1 - (discount / 100));
    }

    final data = {
      'partyName': _partyNameCtrl.text,
      'customerPhone': _phoneCtrl.text,
      'customerEmail': _emailCtrl.text,
      'gstNumber': _gstCtrl.text,
      'supplyPlace': _supplyPlaceCtrl.text,
      'billingAddress': _billingAddrCtrl.text,
      'shippingAddress': _shippingAddrCtrl.text,
      'notes': _notesCtrl.text,
      'terms': _termsCtrl.text,
      'orderId': _orderIdCtrl.text,
      if (_orderRefId != null) 'orderRef': _orderRefId,
      'status': _status,
      'date': _date.toIso8601String(),
      'items': _items,
      'totalAmount': _grandTotal,
      'type': 'Bill To Supply',
    };

    widget.onSave(data);
    if (mounted) Navigator.pop(context);
    setState(() => _isSaving = false);
  }

  @override
  void dispose() {
    _partyNameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _gstCtrl.dispose();
    _supplyPlaceCtrl.dispose();
    _billingAddrCtrl.dispose();
    _shippingAddrCtrl.dispose();
    _notesCtrl.dispose();
    _termsCtrl.dispose();
    _orderIdCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Container(
        width: 920,
        constraints: const BoxConstraints(maxHeight: 820),
        child: Column(
          children: [
            _buildDialogHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 20),
                      _buildSectionTitle('Order Reference'),
                      const SizedBox(height: 12),
                      _buildOrderSelector(),
                      const SizedBox(height: 20),
                      const Divider(),
                      const SizedBox(height: 16),
                      _buildSectionTitle('Party Details'),
                      const SizedBox(height: 12),
                      _buildPartySection(),
                      const SizedBox(height: 20),
                      const Divider(),
                      const SizedBox(height: 16),
                      _buildSectionTitle('Address & Supply Details'),
                      const SizedBox(height: 12),
                      _buildAddressSection(),
                      const SizedBox(height: 20),
                      const Divider(),
                      const SizedBox(height: 16),
                      _buildSectionTitle('Items (No GST - Bill of Supply)'),
                      const SizedBox(height: 12),
                      _buildItemsTable(),
                      const SizedBox(height: 12),
                      if (!widget.isViewOnly)
                        TextButton.icon(
                          onPressed: _addItem,
                          icon: const Icon(Icons.add_circle_outline, size: 18, color: AppColors.primary),
                          label: const Text('Add Item', style: TextStyle(color: AppColors.primary)),
                        ),
                      const SizedBox(height: 16),
                      _buildTotalRow(),
                      const SizedBox(height: 20),
                      const Divider(),
                      const SizedBox(height: 16),
                      _buildSectionTitle('Other Details'),
                      const SizedBox(height: 12),
                      _buildOtherDetails(),
                    ],
                  ),
                ),
              ),
            ),
            if (!widget.isViewOnly) _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildDialogHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(28, 20, 20, 16),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.06),
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(12), topRight: Radius.circular(12)),
        border: const Border(bottom: BorderSide(color: Color(0xFFE0E0E0))),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.receipt_long_outlined, size: 22, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.isViewOnly
                    ? 'View Bill of Supply'
                    : (widget.bill == null ? 'New Bill of Supply' : 'Edit Bill of Supply'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E)),
              ),
              const Text('Issued for exempt / unregistered supply', style: TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
          const Spacer(),
          if (!widget.isViewOnly) ...[
            const Text('Status: ', style: TextStyle(fontSize: 13, color: Colors.grey)),
            const SizedBox(width: 8),
            _buildStatusDropdown(),
            const SizedBox(width: 16),
          ],
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close, color: Colors.black54),
            splashRadius: 20,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(6),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _status,
          isDense: true,
          style: const TextStyle(fontSize: 13, color: Colors.black87),
          items: ['Draft', 'Issued', 'Paid', 'Cancelled']
              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
              .toList(),
          onChanged: widget.isViewOnly ? null : (v) => setState(() => _status = v!),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF2E3192), letterSpacing: 0.3));
  }

  Widget _buildOrderSelector() {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: _buildField(
            label: 'Linked Order ID',
            controller: _orderIdCtrl,
            readOnly: true,
            hint: 'Select order or enter manually',
          ),
        ),
        const SizedBox(width: 16),
        if (!widget.isViewOnly)
          ElevatedButton.icon(
            onPressed: _loadingOrders ? null : _showOrderPickerDialog,
            icon: const Icon(Icons.search, size: 16, color: Colors.white),
            label: const Text('Pick Order', style: TextStyle(color: Colors.white, fontSize: 13)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
              elevation: 0,
            ),
          ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Date', style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 6),
              InkWell(
                onTap: widget.isViewOnly ? null : () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setState(() => _date = picked);
                },
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined, size: 14, color: Colors.grey),
                      const SizedBox(width: 8),
                      Text(_formatDate(_date), style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showOrderPickerDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        String search = '';
        return StatefulBuilder(builder: (ctx, setSearchState) {
          final filtered = _orders.where((o) {
            final name = (o['customerName'] ?? '').toString().toLowerCase();
            final id = (o['orderId'] ?? '').toString().toLowerCase();
            return search.isEmpty || name.contains(search) || id.contains(search);
          }).toList();

          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            child: Container(
              width: 520,
              constraints: const BoxConstraints(maxHeight: 500),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Select Order', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  TextField(
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'Search by order ID or customer...',
                      prefixIcon: const Icon(Icons.search, size: 18),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    onChanged: (v) => setSearchState(() => search = v.toLowerCase()),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final o = filtered[i];
                        return ListTile(
                          dense: true,
                          leading: const Icon(Icons.receipt_outlined, size: 18, color: AppColors.primary),
                          title: Text(o['orderId'] ?? 'N/A', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          subtitle: Text('${o['customerName'] ?? ''} • ₹${((o['totalAmount'] as num?)?.toStringAsFixed(0) ?? '0')}',
                              style: const TextStyle(fontSize: 12)),
                          trailing: Text(o['status'] ?? '', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                          onTap: () {
                            setState(() => _prefillFromOrder(o));
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                  )
                ],
              ),
            ),
          );
        });
      },
    );
  }

  Widget _buildPartySection() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _buildField(label: 'Party / Customer Name *', controller: _partyNameCtrl, required: true)),
            const SizedBox(width: 16),
            Expanded(child: _buildField(label: 'Phone', controller: _phoneCtrl)),
            const SizedBox(width: 16),
            Expanded(child: _buildField(label: 'Email', controller: _emailCtrl)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildField(label: 'GST Number', controller: _gstCtrl)),
            const SizedBox(width: 16),
            const Expanded(flex: 2, child: SizedBox()),
          ],
        ),
      ],
    );
  }

  Widget _buildAddressSection() {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildMultilineField(label: 'Billing Address', controller: _billingAddrCtrl)),
            const SizedBox(width: 16),
            Expanded(child: _buildMultilineField(label: 'Shipping Address', controller: _shippingAddrCtrl)),
            const SizedBox(width: 16),
            Expanded(child: _buildField(label: 'Place of Supply', controller: _supplyPlaceCtrl)),
          ],
        ),
      ],
    );
  }

  Widget _buildItemsTable() {
    if (_items.isEmpty) {
      return Container(
        height: 60,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade200),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Center(
          child: Text('No items added yet. Click "Add Item" to begin.', style: TextStyle(color: Colors.grey, fontSize: 13)),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), topRight: Radius.circular(8)),
            ),
            child: const Row(
              children: [
                Expanded(flex: 3, child: Text('Item Name', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey))),
                SizedBox(width: 8),
                Expanded(child: Text('HSN', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey))),
                SizedBox(width: 8),
                SizedBox(width: 80, child: Text('Qty', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey), textAlign: TextAlign.center)),
                SizedBox(width: 8),
                SizedBox(width: 60, child: Text('UOM', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey), textAlign: TextAlign.center)),
                SizedBox(width: 8),
                SizedBox(width: 90, child: Text('Price (₹)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey), textAlign: TextAlign.right)),
                SizedBox(width: 8),
                SizedBox(width: 70, child: Text('Disc %', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey), textAlign: TextAlign.right)),
                SizedBox(width: 8),
                SizedBox(width: 100, child: Text('Net Value (₹)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey), textAlign: TextAlign.right)),
                SizedBox(width: 40),
              ],
            ),
          ),
          const Divider(height: 1),
          ...List.generate(_items.length, (i) => _buildItemRow(i)),
        ],
      ),
    );
  }

  Widget _buildItemRow(int i) {
    final item = _items[i];
    final price = (item['price'] as num?)?.toDouble() ?? 0.0;
    final qty = (item['quantity'] as num?)?.toInt() ?? 1;
    final total = price * qty;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 3,
            child: _buildProductAutocomplete(i),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildInlineEditField(
              item: item,
              field: 'hsn',
              hint: 'HSN',
              readOnly: widget.isViewOnly,
              onChanged: (v) => _updateItem(i, 'hsn', v),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 80,
            child: _buildInlineEditField(
              item: item,
              field: 'quantity',
              hint: '1',
              isNumber: true,
              readOnly: widget.isViewOnly,
              textAlign: TextAlign.center,
              onChanged: (v) => _updateItem(i, 'quantity', int.tryParse(v) ?? 1),
              keyboardType: TextInputType.number,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 60,
            child: _buildInlineEditField(
              item: item,
              field: 'uom',
              hint: 'PCS',
              readOnly: widget.isViewOnly,
              textAlign: TextAlign.center,
              onChanged: (v) => _updateItem(i, 'uom', v),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 90,
            child: _buildInlineEditField(
              item: item,
              field: 'price',
              hint: '0.00',
              isNumber: true,
              readOnly: widget.isViewOnly,
              textAlign: TextAlign.right,
              onChanged: (v) => _updateItem(i, 'price', double.tryParse(v) ?? 0.0),
              keyboardType: TextInputType.number,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 70,
            child: _buildInlineEditField(
              item: item,
              field: 'discount',
              hint: '0.0',
              isNumber: true,
              readOnly: widget.isViewOnly,
              textAlign: TextAlign.right,
              onChanged: (v) => _updateItem(i, 'discount', double.tryParse(v) ?? 0.0),
              keyboardType: TextInputType.number,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 100,
            child: Text(
              '₹ ${total.toStringAsFixed(2)}',
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF2E3192)),
            ),
          ),
          SizedBox(
            width: 40,
            child: widget.isViewOnly
                ? const SizedBox()
                : IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                    onPressed: () => _removeItem(i),
                    splashRadius: 16,
                    tooltip: 'Remove',
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductAutocomplete(int index) {
    return LayoutBuilder(
      builder: (context, constraints) => RawAutocomplete<Map<String, dynamic>>(
        initialValue: TextEditingValue(text: _items[index]['name'] ?? ''),
        optionsBuilder: (TextEditingValue textEditingValue) async {
          if (textEditingValue.text.isEmpty) return const Iterable.empty();
          try {
            final res = await _apiService.getProducts(search: textEditingValue.text, limit: 10);
            return List<Map<String, dynamic>>.from(res['products'] ?? []);
          } catch (_) {
            return const Iterable.empty();
          }
        },
        displayStringForOption: (option) => option['name'] ?? '',
        onSelected: (option) {
          setState(() {
            _items[index]['name'] = option['name'] ?? '';
            _items[index]['hsn'] = option['hsnCode'] ?? option['hsn'] ?? '';
            _items[index]['price'] = (option['price'] as num?)?.toDouble() ?? 0.0;
            _items[index]['totalAmount'] = (_items[index]['price'] as double) * (_items[index]['quantity'] as int);
          });
        },
        fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
          // Sync controller with state if needed (when state is updated elsewhere like _save)
          // But usually we just want local control here.
          return SizedBox(
            height: 34,
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              readOnly: widget.isViewOnly,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Search product...',
                hintStyle: const TextStyle(fontSize: 12, color: Colors.grey),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(4)),
                enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(4)),
                filled: true,
                fillColor: widget.isViewOnly ? Colors.grey.shade50 : Colors.white,
              ),
              onChanged: (v) {
                _items[index]['name'] = v;
              },
            ),
          );
        },
        optionsViewBuilder: (context, onSelected, options) {
          return Align(
            alignment: Alignment.topLeft,
            child: Material(
              elevation: 4,
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: constraints.maxWidth,
                child: ListView.builder(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  itemCount: options.length,
                  itemBuilder: (context, i) {
                    final option = options.elementAt(i);
                    return ListTile(
                      dense: true,
                      title: Text(option['name'] ?? '', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      subtitle: Text('₹ ${option['price']} | HSN: ${option['hsnCode'] ?? '-'}', style: const TextStyle(fontSize: 11)),
                      onTap: () => onSelected(option),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInlineEditField({
    required Map<String, dynamic> item,
    required String field,
    required String hint,
    bool readOnly = false,
    bool isNumber = false,
    TextAlign textAlign = TextAlign.left,
    void Function(String)? onChanged,
    TextInputType? keyboardType,
  }) {
    // We create the controller from current value but don't re-create it every frame if we can help it.
    // Actually, in a dialog list, it's better to store controllers, but let's see.
    final value = item[field]?.toString() ?? '';
    final ctrl = TextEditingController.fromValue(TextEditingValue(
      text: value,
      selection: TextSelection.fromPosition(TextPosition(offset: value.length)),
    ));

    return SizedBox(
      height: 34,
      child: TextField(
        controller: ctrl,
        readOnly: readOnly,
        textAlign: textAlign,
        keyboardType: keyboardType,
        style: const TextStyle(fontSize: 13),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 12, color: Colors.grey),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(4)),
          enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(4)),
          filled: true,
          fillColor: readOnly ? Colors.grey.shade50 : Colors.white,
        ),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildTotalRow() {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.06),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.primary.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Grand Total (No GST):', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.black87)),
            const SizedBox(width: 16),
            Text(
              '₹ ${_grandTotal.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOtherDetails() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _buildField(label: 'Terms', controller: _termsCtrl)),
        const SizedBox(width: 16),
        Expanded(flex: 2, child: _buildMultilineField(label: 'Notes', controller: _notesCtrl, maxLines: 3)),
      ],
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    bool required = false,
    bool readOnly = false,
    String? hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        SizedBox(
          height: 40,
          child: TextFormField(
            controller: controller,
            readOnly: widget.isViewOnly || readOnly,
            style: const TextStyle(fontSize: 13),
            validator: required ? (v) => (v == null || v.isEmpty) ? 'Required' : null : null,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(fontSize: 12, color: Colors.grey),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: Colors.grey.shade300)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: Colors.grey.shade300)),
              filled: widget.isViewOnly || readOnly,
              fillColor: Colors.grey.shade50,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMultilineField({
    required String label,
    required TextEditingController controller,
    int maxLines = 2,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          readOnly: widget.isViewOnly,
          maxLines: maxLines,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: Colors.grey.shade300)),
            filled: widget.isViewOnly,
            fillColor: Colors.grey.shade50,
          ),
        ),
      ],
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(28, 16, 28, 20),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFEEEEEE))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            onPressed: _isSaving ? null : _save,
            icon: _isSaving
                ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.save_outlined, size: 16, color: Colors.white),
            label: Text(widget.bill == null ? 'Create Bill' : 'Update Bill',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }
}
