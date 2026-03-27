import 'package:flutter/material.dart';

class BillOfSupplyDialog extends StatefulWidget {
  final Map<String, dynamic>? bill;
  final Function(Map<String, dynamic>) onSave;

  const BillOfSupplyDialog({super.key, this.bill, required this.onSave});

  @override
  State<BillOfSupplyDialog> createState() => _BillOfSupplyDialogState();
}

class _BillOfSupplyDialogState extends State<BillOfSupplyDialog> {
  final _formKey = GlobalKey<FormState>();
  final _customerNameController = TextEditingController();
  final _billOfSupplyNoController = TextEditingController();
  final _orderNumberController = TextEditingController();
  final _dateController = TextEditingController();
  final _placeOfSupplyController = TextEditingController();
  final _termsController = TextEditingController();
  final _billingAddressController = TextEditingController();
  final _shippingAddressController = TextEditingController();

  final Color _bgColor = const Color(0xFFEAE8EE);
  final Color _labelColor = const Color(0xFF8D6868);
  final Color _borderColor = Colors.black12;

  @override
  void initState() {
    super.initState();
    _billOfSupplyNoController.text = 'BOS-000002';
    _dateController.text = _formatDate(DateTime.now());
    _placeOfSupplyController.text = '[DL] - Delhi';
    _termsController.text = 'Due on Receipt';
    _billingAddressController.text = 'Block BE, Hari Nagar,\nNew Delhi\n110064\nIndia';
    _shippingAddressController.text = 'Block BE, Hari Nagar,\nNew Delhi\n110064\nIndia';

    if (widget.bill != null) {
      _customerNameController.text = widget.bill!['partyName'] ?? '';
      _billOfSupplyNoController.text = widget.bill!['invoiceId'] ?? 'BOS-000002';
      _orderNumberController.text = widget.bill!['orderNumber'] ?? '';
      _placeOfSupplyController.text = widget.bill!['supplyPlace'] ?? '[DL] - Delhi';
      _termsController.text = widget.bill!['terms'] ?? 'Due on Receipt';
      _billingAddressController.text = widget.bill!['billingAddress'] ?? _billingAddressController.text;
      _shippingAddressController.text = widget.bill!['shippingAddress'] ?? _shippingAddressController.text;
      _dateController.text = widget.bill!['date'] != null 
          ? _formatDate(DateTime.parse(widget.bill!['date'].toString())) 
          : _formatDate(DateTime.now());
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      backgroundColor: _bgColor,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 40),
      child: Container(
        width: 850,
        padding: const EdgeInsets.all(32),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 32),
                _buildFieldRow('Customer Name', _buildCustomerField()),
                const SizedBox(height: 12),
                _buildAddressRow(),
                const SizedBox(height: 16),
                _buildFieldRow('Place Of Supply', _buildTextField(_placeOfSupplyController, suffixIcon: Icons.arrow_drop_down)),
                const SizedBox(height: 16),
                const Divider(color: Colors.black12),
                const SizedBox(height: 24),
                _buildFieldRow('Bill Of Supply Number', _buildTextField(_billOfSupplyNoController, suffixIcon: Icons.settings_outlined, suffixColor: Colors.lightBlue)),
                const SizedBox(height: 16),
                _buildFieldRow('Order Number', _buildTextField(_orderNumberController)),
                const SizedBox(height: 16),
                _buildFieldRow('Bill Of Supply Date', Row(
                  children: [
                    Expanded(child: _buildDateField(_dateController)),
                    const SizedBox(width: 24),
                    Text('Terms', style: TextStyle(color: _labelColor, fontSize: 13, fontWeight: FontWeight.w500)),
                    const SizedBox(width: 16),
                    SizedBox(
                      width: 180,
                      child: _buildTextField(_termsController, suffixIcon: Icons.arrow_drop_down),
                    ),
                  ],
                )),
                const SizedBox(height: 40),
                _buildActionButtons(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const Icon(Icons.description_outlined, size: 22, color: Colors.black54),
        const SizedBox(width: 12),
        const Text(
          'New Bill Of Supply',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.normal, color: Colors.black87),
        ),
        const Spacer(),
        IconButton(
          onPressed: () => Navigator.pop(context), 
          icon: const Icon(Icons.close, color: Colors.black54),
          splashRadius: 24,
        ),
      ],
    );
  }

  Widget _buildFieldRow(String label, Widget field) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 200,
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(label, style: TextStyle(color: _labelColor, fontSize: 13, fontWeight: FontWeight.w500)),
          ),
        ),
        Expanded(child: field),
      ],
    );
  }

  Widget _buildCustomerField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTextField(
          _customerNameController,
          suffixIcon: Icons.arrow_drop_down,
          hintText: 'Search or select a customer',
        ),
        const SizedBox(height: 6),
        const Text('Consumer', style: TextStyle(color: Colors.blueAccent, fontSize: 12)),
      ],
    );
  }

  Widget _buildAddressRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(width: 200),
        Expanded(child: _buildAddressSection('BILLING ADDRESS', _billingAddressController)),
        const SizedBox(width: 32),
        Expanded(child: _buildAddressSection('SHIPPING ADDRESS', _shippingAddressController)),
      ],
    );
  }

  Widget _buildAddressSection(String title, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.black54)),
            TextButton(
              onPressed: () {
                final editController = TextEditingController(text: controller.text);
                showDialog(
                  context: context,
                  builder: (context) {
                    return AlertDialog(
                      title: Text('Edit $title', style: const TextStyle(fontSize: 16)),
                      content: TextField(
                        controller: editController,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          hintText: 'Enter complete address...',
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              controller.text = editController.text;
                            });
                            Navigator.pop(context);
                          },
                          child: const Text('Save'),
                        ),
                      ],
                    );
                  },
                );
              },
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 0),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('CHANGE', style: TextStyle(fontSize: 11, color: Colors.blueAccent, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          maxLines: null,
          readOnly: true,
          style: const TextStyle(fontSize: 11, color: Colors.black87, height: 1.5),
          decoration: const InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.zero,
            border: InputBorder.none,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(TextEditingController controller, {IconData? suffixIcon, Color? suffixColor, String? hintText}) {
    return SizedBox(
      height: 38,
      child: TextField(
        controller: controller,
        style: const TextStyle(fontSize: 13, color: Colors.black87),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(fontSize: 13, color: Colors.black54),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          border: OutlineInputBorder(borderSide: BorderSide(color: _borderColor), borderRadius: BorderRadius.circular(4)),
          enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: _borderColor), borderRadius: BorderRadius.circular(4)),
          focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.blueAccent), borderRadius: BorderRadius.circular(4)),
          suffixIcon: suffixIcon != null ? Icon(suffixIcon, size: 18, color: suffixColor ?? Colors.black54) : null,
          filled: true,
          fillColor: Colors.transparent,
        ),
      ),
    );
  }

  Widget _buildDateField(TextEditingController controller) {
    return SizedBox(
      height: 38,
      child: TextField(
        controller: controller,
        readOnly: true,
        style: const TextStyle(fontSize: 13, color: Colors.black87),
        onTap: () async {
          final date = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
          if (date != null) setState(() => controller.text = _formatDate(date));
        },
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          border: OutlineInputBorder(borderSide: BorderSide(color: _borderColor), borderRadius: BorderRadius.circular(4)),
          enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: _borderColor), borderRadius: BorderRadius.circular(4)),
          focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.blueAccent), borderRadius: BorderRadius.circular(4)),
          filled: true,
          fillColor: Colors.transparent,
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel', style: TextStyle(color: Colors.black54, fontWeight: FontWeight.normal)),
        ),
        const SizedBox(width: 16),
        ElevatedButton(
          onPressed: () {
            widget.onSave({
              'partyName': _customerNameController.text,
              'supplyPlace': _placeOfSupplyController.text,
              'invoiceId': _billOfSupplyNoController.text,
              'orderNumber': _orderNumberController.text,
              'date': _dateController.text,
              'terms': _termsController.text,
              'billingAddress': _billingAddressController.text,
              'shippingAddress': _shippingAddressController.text,
              'type': 'Bill To Supply',
            });
            Navigator.pop(context);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF5A8DEE),
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            elevation: 0,
          ),
          child: const Text('Save Bill', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}
