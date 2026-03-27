import 'package:flutter/material.dart';
import '../../constants/colors.dart';
import '../../services/api_service.dart';

class AddDeliveryChallanDialog extends StatefulWidget {
  final Map<String, dynamic>? challan;
  const AddDeliveryChallanDialog({super.key, this.challan});

  @override
  State<AddDeliveryChallanDialog> createState() => _AddDeliveryChallanDialogState();
}

class _AddDeliveryChallanDialogState extends State<AddDeliveryChallanDialog> {
  final ApiService _apiService = ApiService();
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _customerController = TextEditingController();
  final _shippingAddressController = TextEditingController();
  final _challanNoController = TextEditingController();
  final _dateController = TextEditingController();
  final _dueDateController = TextEditingController();
  final _clientNoteController = TextEditingController();
  final _privateNoteController = TextEditingController();

  // State
  String _itemType = 'Product';
  String _invoiceType = 'Item wise discount and tax';
  String _challanType = 'Job Work';
  List<Map<String, dynamic>> _items = [];
  
  @override
  void initState() {
    super.initState();
    _dateController.text = _formatDate(DateTime.now());
    _dueDateController.text = _formatDate(DateTime.now());
    if (widget.challan != null) {
      _customerController.text = widget.challan!['customerName'] ?? '';
      _challanNoController.text = widget.challan!['invoiceId'] ?? '';
      // Populate more fields if editing
    }
  }

  String _formatDate(DateTime date) {
    return '${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}/${date.year}';
  }

  void _addItem() {
    setState(() {
      _items.add({
        'name': '',
        'quantity': 1,
        'netPrice': 0.0,
        'discount': 0.0,
        'amount': 0.0,
        'tax': 0.0,
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 40),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: BoxDecoration(
          color: AppColors.mainBackground,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            _buildDialogHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFormFields(),
                      const SizedBox(height: 24),
                      _buildItemsTable(),
                      const SizedBox(height: 24),
                      _buildSummaryAndNotes(),
                      const SizedBox(height: 24),
                      _buildActionButtons(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDialogHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            widget.challan == null ? 'Add Delivery Challan' : 'Edit Delivery Challan',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }
  
  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        const SizedBox(width: 12),
        ElevatedButton(
          onPressed: () {
             // Save logic
             Navigator.pop(context);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2E3192),
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          ),
          child: const Text('Save Challan', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }

  Widget _buildFormFields() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _buildDropdownField('Item Type', _itemType, ['Product', 'Service'], (v) => setState(() => _itemType = v!))),
              const SizedBox(width: 16),
              Expanded(child: _buildDropdownField('* Invoice Type', _invoiceType, ['Item wise discount and tax'], (v) => setState(() => _invoiceType = v!))),
              const SizedBox(width: 16),
              Expanded(child: _buildDateField('Date', _dateController)),
              const SizedBox(width: 16),
              Expanded(child: _buildDateField('Due Date', _dueDateController)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildDropdownField('* Customer +', '', [], (v) {}, hint: 'Select Customer')),
              const SizedBox(width: 16),
              Expanded(child: _buildTextField('Shipping Address', _shippingAddressController, maxLines: 2)),
              const SizedBox(width: 16),
              Expanded(child: _buildDropdownField('* Challan Type', _challanType, ['Job Work', 'Supply on Approval'], (v) => setState(() => _challanType = v!))),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildTextField('Challan No.', _challanNoController)),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: Row(
                  children: [
                    Expanded(child: _buildDropdownField('Item +', '', [], (v) {}, hint: 'Select...')),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _addItem,
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2E3192)),
                      child: const Text('Add', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),
              const Expanded(child: SizedBox()),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownField(String label, String value, List<String> items, Function(String?) onChanged, {String? hint}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.blueGrey)),
        const SizedBox(height: 8),
        Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(4),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value.isEmpty ? null : value,
              hint: hint != null ? Text(hint, style: const TextStyle(fontSize: 13)) : null,
              isExpanded: true,
              items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 13)))).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.blueGrey)),
        const SizedBox(height: 8),
        SizedBox(
          height: 40,
          child: TextField(
            controller: controller,
            readOnly: true,
            style: const TextStyle(fontSize: 13),
            onTap: () async {
              final date = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (date != null) setState(() => controller.text = _formatDate(date));
            },
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              suffixIcon: const Icon(Icons.calendar_today, size: 14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: BorderSide(color: Colors.grey.shade300)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.blueGrey)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: BorderSide(color: Colors.grey.shade300)),
          ),
        ),
      ],
    );
  }

  Widget _buildItemsTable() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
      child: Column(
        children: [
          Table(
            columnWidths: const {
              0: FlexColumnWidth(0.5),
              1: FlexColumnWidth(2),
              2: FlexColumnWidth(1),
              3: FlexColumnWidth(1),
              4: FlexColumnWidth(1),
              5: FlexColumnWidth(1),
              6: FlexColumnWidth(1),
              7: FlexColumnWidth(0.5),
            },
            children: [
              TableRow(
                decoration: BoxDecoration(color: Colors.grey.shade50),
                children: [
                  _buildTableCell('S.NO.', isHeader: true),
                  _buildTableCell('ITEM', isHeader: true),
                  _buildTableCell('QUANTITY', isHeader: true),
                  _buildTableCell('NET PRICE', isHeader: true),
                  _buildTableCell('DISCOUNT', isHeader: true),
                  _buildTableCell('AMOUNT', isHeader: true),
                  _buildTableCell('TAX +', isHeader: true),
                  _buildTableCell('ACTION', isHeader: true),
                ],
              ),
              ..._items.asMap().entries.map((entry) {
                int index = entry.key;
                return TableRow(
                  children: [
                    _buildTableCell((index + 1).toString()),
                    _buildTableCell('Select Item...'),
                    _buildTableCell('1'),
                    _buildTableCell('0.00'),
                    _buildTableCell('0.00'),
                    _buildTableCell('0.00'),
                    _buildTableCell('0.00'),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                      onPressed: () => setState(() => _items.removeAt(index)),
                    ),
                  ],
                );
              }),
            ],
          ),
          if (_items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20.0),
              child: Text('No data found', style: TextStyle(color: Colors.grey)),
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryAndNotes() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Column(
            children: [
              Row(
                children: [
                  Checkbox(value: false, onChanged: (v) {}),
                  const Text('Shipping Charges (₹)', style: TextStyle(fontSize: 12)),
                  const SizedBox(width: 20),
                  Checkbox(value: false, onChanged: (v) {}),
                  const Text('Round Off', style: TextStyle(fontSize: 12)),
                ],
              ),
              const SizedBox(height: 16),
              _buildTextField('Note For Client', _clientNoteController),
              const SizedBox(height: 16),
              _buildTextField('Private Note', _privateNoteController),
            ],
          ),
        ),
        const SizedBox(width: 24),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
            ),
            child: const Column(
              children: [
                 _SummaryRow('Sub Total', '₹ 0.00'),
                 Divider(),
                 _SummaryRow('Grand Total', '₹ 0.00', isBold: true),
                 Divider(),
                 _SummaryRow('Amount Due', '₹ 0.00', isBold: true),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

  Widget _buildTableCell(String text, {bool isHeader = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
          color: isHeader ? Colors.blueGrey : Colors.black87,
        ),
      ),
    );
  }

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  const _SummaryRow(this.label, this.value, {this.isBold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 12, fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text(value, style: TextStyle(fontSize: 12, fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }
}
