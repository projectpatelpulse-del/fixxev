import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../services/api_service.dart';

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
    bool isViewOnly = false,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => ExpenseInvoiceDialog(
        invoice: invoice,
        onSave: onSave,
        isViewOnly: isViewOnly,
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
  final _formKey = GlobalKey<FormState>();
  final _customerNameController = TextEditingController();
  final _customerPhoneController = TextEditingController();
  final List<Map<String, dynamic>> _items = [];
  String _status = 'Pending';
  String _paymentStatus = 'Pending';

  @override
  void initState() {
    super.initState();
    if (widget.invoice != null) {
      _customerNameController.text = widget.invoice!['customerName'] ?? widget.invoice!['clientName'] ?? '';
      _customerPhoneController.text = widget.invoice!['customerPhone'] ?? widget.invoice!['phone'] ?? '';
      _status = widget.invoice!['status'] ?? 'Pending';
      _paymentStatus = widget.invoice!['paymentStatus'] ?? 'Pending';
      if (widget.invoice!['items'] != null) {
        _items.addAll(List<Map<String, dynamic>>.from(widget.invoice!['items']));
      }
    } else {
      _items.add({'name': '', 'price': 0.0, 'quantity': 1});
    }
  }

  double get _total {
    return _items.fold(0, (sum, item) => sum + (item['price'] * item['quantity']));
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 800,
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
                    widget.isViewOnly ? 'View Sales Invoice' : (widget.invoice == null ? 'Create Sales Invoice' : 'Edit Sales Invoice'),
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
                    child: _buildTextField(
                      controller: _customerNameController,
                      label: 'Customer',
                      enabled: !widget.isViewOnly,
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTextField(
                      controller: _customerPhoneController,
                      label: 'Phone Number',
                      keyboardType: TextInputType.phone,
                      enabled: !widget.isViewOnly,
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text('Items', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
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
                              flex: 3,
                              child: _buildTextField(
                                label: 'Item Name',
                                initialValue: _items[index]['name'],
                                enabled: !widget.isViewOnly,
                                onChanged: (v) => _items[index]['name'] = v,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 1,
                              child: _buildTextField(
                                label: 'Price',
                                initialValue: _items[index]['price'].toString(),
                                keyboardType: TextInputType.number,
                                enabled: !widget.isViewOnly,
                                onChanged: (v) => setState(() => _items[index]['price'] = double.tryParse(v) ?? 0),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 1,
                              child: _buildTextField(
                                label: 'Qty',
                                initialValue: _items[index]['quantity'].toString(),
                                keyboardType: TextInputType.number,
                                enabled: !widget.isViewOnly,
                                onChanged: (v) => setState(() => _items[index]['quantity'] = int.tryParse(v) ?? 1),
                              ),
                            ),
                            if (!widget.isViewOnly)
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
              if (!widget.isViewOnly)
                TextButton.icon(
                  onPressed: () {
                    setState(() => _items.add({'name': '', 'price': 0.0, 'quantity': 1}));
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Add Item'),
                ),
              const SizedBox(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Payment Status', style: TextStyle(fontWeight: FontWeight.bold)),
                        Row(
                          children: [
                            Radio<String>(
                              value: 'Paid',
                              groupValue: _paymentStatus,
                              onChanged: widget.isViewOnly ? null : (v) => setState(() => _paymentStatus = v!),
                            ),
                            const Text('Paid'),
                            Radio<String>(
                              value: 'Pending',
                              groupValue: _paymentStatus,
                              onChanged: widget.isViewOnly ? null : (v) => setState(() => _paymentStatus = v!),
                            ),
                            const Text('Pending'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 200,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        _buildSummaryRow('Total', '₹ ${_total.toStringAsFixed(2)}', isBold: true),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: () => Navigator.pop(context), child: Text(widget.isViewOnly ? 'Close' : 'Cancel')),
                  const SizedBox(width: 16),
                  if (!widget.isViewOnly)
                    ElevatedButton(
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          widget.onSave({
                            'customerName': _customerNameController.text,
                            'customerPhone': _customerPhoneController.text,
                            'items': _items,
                            'totalAmount': _total,
                            'status': _status,
                            'paymentStatus': _paymentStatus,
                            'date': widget.invoice?['date'] ?? DateTime.now().toIso8601String(),
                          });
                          Navigator.pop(context);
                        }
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                      child: const Text('Save Invoice', style: TextStyle(color: Colors.white)),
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
    TextEditingController? controller,
    String? initialValue,
    required String label,
    TextInputType keyboardType = TextInputType.text,
    bool enabled = true,
    Function(String)? onChanged,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      initialValue: initialValue,
      enabled: enabled,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      keyboardType: keyboardType,
      onChanged: onChanged,
      validator: validator,
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool isBold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text(value, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: color)),
        ],
      ),
    );
  }
}

class ExpenseInvoiceDialog extends StatefulWidget {
  final Map<String, dynamic>? invoice;
  final Function(Map<String, dynamic>) onSave;
  final bool isViewOnly;

  const ExpenseInvoiceDialog({
    super.key,
    this.invoice,
    required this.onSave,
    this.isViewOnly = false,
  });

  @override
  State<ExpenseInvoiceDialog> createState() => _ExpenseInvoiceDialogState();
}

class _ExpenseInvoiceDialogState extends State<ExpenseInvoiceDialog> {
  final _formKey = GlobalKey<FormState>();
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
      _vendorNameController.text = inv['vendorName'] ?? '';
      _categoryController.text = inv['category'] ?? '';
      _amountController.text = inv['totalAmount']?.toString() ?? '';
      _referenceIdController.text = inv['referenceId'] ?? '';
      _notesController.text = inv['notes'] ?? '';
      _paymentStatus = inv['paymentStatus'] ?? 'Pending';
      _paymentMethod = inv['paymentMethod'] ?? 'Others';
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
    final isReadOnly = widget.isViewOnly;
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
                      isReadOnly
                          ? 'View Expense Invoice'
                          : (widget.invoice == null ? 'Create Expense Invoice' : 'Edit Expense Invoice'),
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
                        controller: _vendorNameController,
                        label: 'Vendor Name',
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                        enabled: !isReadOnly,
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
                            onTap: isReadOnly ? null : () async {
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
                        enabled: !isReadOnly,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildTextField(
                        controller: _amountController,
                        label: 'Amount',
                        keyboardType: TextInputType.number,
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                        enabled: !isReadOnly,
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
                                onChanged: isReadOnly ? null : (v) => setState(() => _paymentMethod = v!),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildTextField(
                        controller: _referenceIdController,
                        label: 'Reference / Receipt ID',
                        enabled: !isReadOnly,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: _notesController,
                  label: 'Notes / Description',
                  maxLines: 2,
                  enabled: !isReadOnly,
                ),
                const SizedBox(height: 16),
                const Text('Payment Status', style: TextStyle(fontWeight: FontWeight.bold)),
                Row(
                  children: [
                    Radio<String>(
                      value: 'Paid',
                      groupValue: _paymentStatus,
                      onChanged: isReadOnly ? null : (v) => setState(() => _paymentStatus = v!),
                    ),
                    const Text('Paid'),
                    Radio<String>(
                      value: 'Pending',
                      groupValue: _paymentStatus,
                      onChanged: isReadOnly ? null : (v) => setState(() => _paymentStatus = v!),
                    ),
                    const Text('Pending'),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(isReadOnly ? 'Close' : 'Cancel'),
                    ),
                    if (!isReadOnly) ...[
                      const SizedBox(width: 16),
                      ElevatedButton(
                        onPressed: () {
                          if (_formKey.currentState!.validate()) {
                            widget.onSave({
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
    bool enabled = true,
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
          enabled: enabled,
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
      if (widget.challan!['items'] != null) {
        final items = List<Map<String, dynamic>>.from(widget.challan!['items']);
        _items.addAll(items.map((e) => e['name']?.toString() ?? '').toList());
      }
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
