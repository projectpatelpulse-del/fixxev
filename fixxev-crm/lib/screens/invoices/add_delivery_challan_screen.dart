import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../services/api_service.dart';
import '../../services/pdf_service.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:universal_html/html.dart' as html;

class AddDeliveryChallanDialog extends StatefulWidget {
  final Map<String, dynamic>? challan;
  final Map<String, dynamic>? order; // Added to support creating from order
  const AddDeliveryChallanDialog({super.key, this.challan, this.order});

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
  final _referenceIdController = TextEditingController();
  final _placeOfSupplyController = TextEditingController();
  final _vehicleNoController = TextEditingController();
  final _transportModeController = TextEditingController();
  final _clientNoteController = TextEditingController();
  
  DateTime _challanDate = DateTime.now();
  DateTime _orderDate = DateTime.now();
  DateTime _dispatchDate = DateTime.now();

  String _challanType = 'Job Work';
  List<Map<String, dynamic>> _items = [];
  
  List<dynamic> _products = [];
  List<dynamic> _parties = [];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    if (widget.challan != null) {
      final ch = widget.challan!;
      _customerController.text = ch['customerName'] ?? '';
      _shippingAddressController.text = ch['shippingAddress'] ?? '';
      _challanNoController.text = ch['invoiceId'] ?? '';
      _referenceIdController.text = ch['referenceId'] ?? '';
      _placeOfSupplyController.text = ch['placeOfSupply'] ?? '';
      _vehicleNoController.text = ch['vehicleNumber'] ?? '';
      _transportModeController.text = ch['transportMode'] ?? '';
      _clientNoteController.text = ch['notes'] ?? '';
      _challanType = ch['purposeOfMovement'] ?? ch['challanType'] ?? 'Job Work';
      
      if (ch['date'] != null) _challanDate = DateTime.parse(ch['date'].toString());
      if (ch['orderDate'] != null) _orderDate = DateTime.parse(ch['orderDate'].toString());
      if (ch['dispatchDate'] != null) _dispatchDate = DateTime.parse(ch['dispatchDate'].toString());
      
      if (ch['items'] != null) {
        _items = List<Map<String, dynamic>>.from(ch['items']);
      }
    } else if (widget.order != null) {
      final o = widget.order!;
      _customerController.text = o['customerName'] ?? '';
      
      // Better address mapping from different order models
      String address = '';
      if (o['shippingAddress'] != null && o['shippingAddress'].toString().isNotEmpty) {
        address = o['shippingAddress'].toString();
        // Append city/state/zip if they are separate
        if (o['shippingCity'] != null) address += ", ${o['shippingCity']}";
        if (o['shippingZip'] != null) address += " - ${o['shippingZip']}";
      } else if (o['billingAddress'] != null) {
        address = o['billingAddress'].toString();
        if (o['billingCity'] != null) address += ", ${o['billingCity']}";
        if (o['billingZip'] != null) address += " - ${o['billingZip']}";
      }
      _shippingAddressController.text = address;
      
      _referenceIdController.text = o['orderId'] ?? '';
      _placeOfSupplyController.text = o['state'] ?? '';
      if (o['createdAt'] != null) _orderDate = DateTime.parse(o['createdAt'].toString());
      
      if (o['items'] != null) {
        final orderItems = List<dynamic>.from(o['items']);
        _items = orderItems.map((item) {
          double price = (item['price'] is num) ? (item['price'] as num).toDouble() : 0.0;
          int qty = (item['quantity'] is num) ? (item['quantity'] as num).toInt() : 1;
          double taxable = price * qty;
          return {
            'name': item['name'] ?? '',
            'hsn': item['hsn'] ?? '',
            'price': price,
            'quantity': qty,
            'taxableValue': taxable,
            'cgstRate': 9.0,
            'cgstAmount': taxable * 0.09,
            'sgstRate': 9.0,
            'sgstAmount': taxable * 0.09,
            'igstRate': 0.0,
            'igstAmount': 0.0,
          };
        }).toList();
      }
      _fetchNextId();
    } else {
      _addItem();
      _fetchNextId();
    }
  }

  Future<void> _loadInitialData() async {
    try {
      final productsResponse = await _apiService.getProducts(onlyActive: true, limit: 100);
      _products = productsResponse['products'] ?? [];
      
      final partiesResponse = await _apiService.getParties();
      _parties = partiesResponse;
      
      setState(() {});
    } catch (e) {
      debugPrint('Error loading initial data: $e');
      if (mounted) {
        setState(() {});
      }
    }
  }

  Future<void> _fetchNextId() async {
    try {
      final nextId = await _apiService.getNextCRMInvoiceId('Delivery Challan');
      setState(() => _challanNoController.text = nextId);
    } catch (e) {
      debugPrint('Error fetching next ID: $e');
    }
  }

  void _addItem() {
    setState(() {
      _items.add({
        'name': '',
        'hsn': '',
        'quantity': 1,
        'price': 0.0,
        'taxableValue': 0.0,
        'cgstRate': 0.0,
        'cgstAmount': 0.0,
        'sgstRate': 0.0,
        'sgstAmount': 0.0,
        'igstRate': 0.0,
        'igstAmount': 0.0,
      });
    });
  }

  void _onProductSelected(int index, dynamic product) {
    setState(() {
      final item = _items[index];
      item['name'] = product['name'] ?? '';
      item['hsn'] = product['hsn'] ?? '';
      item['price'] = (product['sellingPrice'] is num) ? (product['sellingPrice'] as num).toDouble() : (product['price'] is num ? (product['price'] as num).toDouble() : 0.0);
      
      double taxRate = (product['tax'] is num) ? (product['tax'] as num).toDouble() : 18.0;
      // Default to CGST/SGST split if no specific IGST logic yet
      item['cgstRate'] = taxRate / 2;
      item['sgstRate'] = taxRate / 2;
      item['igstRate'] = 0.0;
      
      _calculateItem(index);
    });
  }

  void _onPartySelected(dynamic party) {
    setState(() {
      _customerController.text = party['name'] ?? '';
      String address = party['billingAddress'] ?? '';
      if (party['city'] != null) address += ", ${party['city']}";
      if (party['zipCode'] != null) address += " - ${party['zipCode']}";
      _shippingAddressController.text = address;
      if (party['state'] != null) _placeOfSupplyController.text = party['state'];
    });
  }

  double get _subTotal => _items.fold(0, (sum, item) => sum + (item['taxableValue'] ?? 0));
  double get _totalTax => _items.fold(0, (sum, item) => sum + (item['cgstAmount'] ?? 0) + (item['sgstAmount'] ?? 0) + (item['igstAmount'] ?? 0));
  double get _grandTotal => _subTotal + _totalTax;

  void _calculateItem(int index) {
    setState(() {
      final item = _items[index];
      double price = (item['price'] is num) ? (item['price'] as num).toDouble() : 0.0;
      int qty = (item['quantity'] is num) ? (item['quantity'] as num).toInt() : 0;
      double taxable = price * qty;
      item['taxableValue'] = taxable;
      
      double cgstR = (item['cgstRate'] is num) ? (item['cgstRate'] as num).toDouble() : 0.0;
      double sgstR = (item['sgstRate'] is num) ? (item['sgstRate'] as num).toDouble() : 0.0;
      double igstR = (item['igstRate'] is num) ? (item['igstRate'] as num).toDouble() : 0.0;
      
      item['cgstAmount'] = taxable * (cgstR / 100);
      item['sgstAmount'] = taxable * (sgstR / 100);
      item['igstAmount'] = taxable * (igstR / 100);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        width: 1000,
        height: MediaQuery.of(context).size.height * 0.9,
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _buildTopSection(),
                      const SizedBox(height: 24),
                      _buildItemsTable(),
                      const SizedBox(height: 24),
                      _buildBottomSection(),
                    ],
                  ),
                ),
              ),
            ),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            widget.challan == null ? 'Create Delivery Challan' : 'Edit Delivery Challan',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
        ],
      ),
    );
  }

  Widget _buildTopSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _buildTextField('Delivery Challan #', _challanNoController)),
              const SizedBox(width: 16),
              Expanded(child: _buildDatePicker('Order Date #', _orderDate, (d) => setState(() => _orderDate = d))),
              const SizedBox(width: 16),
              Expanded(child: _buildDatePicker('Dispatch Date #', _dispatchDate, (d) => setState(() => _dispatchDate = d))),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: [
                    _buildCustomerSearch(),
                    const SizedBox(height: 16),
                    _buildTextField('Shipping Address', _shippingAddressController, maxLines: 2),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    _buildDatePicker('Challan Date', _challanDate, (d) => setState(() => _challanDate = d)),
                    const SizedBox(height: 16),
                    _buildTextField('Ref #', _referenceIdController),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    _buildDropdownField('Purpose of Movement', _challanType, ['Job Work', 'Supply on Approval', 'Stock Transfer', 'Export'], (v) => setState(() => _challanType = v!)),
                    const SizedBox(height: 16),
                    _buildTextField('Place of Supply', _placeOfSupplyController),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildTextField('Vehicle Number', _vehicleNoController)),
              const SizedBox(width: 16),
              Expanded(child: _buildTextField('Transport Mode', _transportModeController)),
              const SizedBox(width: 16),
              const Spacer(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildItemsTable() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        children: [
          Container(
            color: const Color(0xFFFFA500),
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: const Row(
              children: [
                SizedBox(width: 40, child: Center(child: Text('SR', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)))),
                Expanded(flex: 3, child: Text('ITEM DESCRIPTION', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold))),
                Expanded(child: Text('HSN/SAC', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold))),
                SizedBox(width: 60, child: Text('QTY', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold))),
                Expanded(child: Text('PRICE', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold))),
                Expanded(child: Text('TOTAL', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold))),
                SizedBox(width: 40),
              ],
            ),
          ),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _items.length,
            itemBuilder: (context, index) {
              final item = _items[index];
              return Container(
                padding: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey.shade200))),
                child: Row(
                  children: [
                    SizedBox(width: 40, child: Center(child: Text('${index + 1}'))),
                    Expanded(flex: 3, child: _buildProductSearch(index)),
                    Expanded(child: _buildTableInput(initialValue: item['hsn'], onChanged: (v) => item['hsn'] = v)),
                    SizedBox(width: 60, child: _buildTableInput(initialValue: item['quantity'].toString(), onChanged: (v) {
                      item['quantity'] = int.tryParse(v) ?? 0;
                      _calculateItem(index);
                    })),
                    Expanded(child: _buildTableInput(initialValue: item['price'].toString(), onChanged: (v) {
                      item['price'] = double.tryParse(v) ?? 0.0;
                      _calculateItem(index);
                    })),
                    Expanded(child: Text('₹${(item['taxableValue'] as num).toStringAsFixed(0)}', style: const TextStyle(fontSize: 12))),
                    SizedBox(width: 40, child: IconButton(icon: const Icon(Icons.delete, color: Colors.red, size: 18), onPressed: () => setState(() => _items.removeAt(index)))),
                  ],
                ),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextButton.icon(onPressed: _addItem, icon: const Icon(Icons.add), label: const Text('Add Line')),
          ),
        ],
      ),
    );
  }

  Widget _buildTableInput({String? initialValue, required Function(String) onChanged}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: TextFormField(
        initialValue: initialValue,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 12),
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          border: OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget _buildBottomSection() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: _buildTextField('Notes', _clientNoteController, maxLines: 3),
        ),
        const SizedBox(width: 48),
        Expanded(
          child: Column(
            children: [
              _buildSummaryRow('Sub Total', '₹${_subTotal.toStringAsFixed(0)}'),
              _buildSummaryRow('Total Tax', '₹${_totalTax.toStringAsFixed(1)}'),
              _buildSummaryRow('Grand Total', '₹${_grandTotal.toStringAsFixed(0)}', isBold: true),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text(value, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          const SizedBox(width: 16),
          ElevatedButton(
            onPressed: _saveChallan,
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2E3192), padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16)),
            child: const Text('Save Delivery Challan', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _saveChallan() async {
    if (!_formKey.currentState!.validate()) return;
    
    final challanData = {
      'type': 'Delivery Challan',
      'invoiceId': _challanNoController.text,
      'referenceId': _referenceIdController.text,
      'customerName': _customerController.text,
      'shippingAddress': _shippingAddressController.text,
      'placeOfSupply': _placeOfSupplyController.text,
      'date': _challanDate.toIso8601String(),
      'orderDate': _orderDate.toIso8601String(),
      'dispatchDate': _dispatchDate.toIso8601String(),
      'purposeOfMovement': _challanType,
      'vehicleNumber': _vehicleNoController.text,
      'transportMode': _transportModeController.text,
      'items': _items,
      'subTotal': _subTotal,
      'totalTax': _totalTax,
      'totalAmount': _grandTotal,
      'notes': _clientNoteController.text,
    };

    try {
      dynamic savedInvoice;
      if (widget.challan != null) {
        savedInvoice =
            await _apiService.updateCRMInvoice(widget.challan!['_id'], challanData);
      } else {
        savedInvoice = await _apiService.createCRMInvoice(challanData);
      }

      // Auto-download PDF immediately after successful save
      try {
        final payload = <String, dynamic>{...challanData};
        if (savedInvoice is Map<String, dynamic>) {
          payload.addAll(savedInvoice);
        }
        final pdfBytes = await PdfService().generateDeliveryChallan(payload);
        final fileName =
            'Delivery_Challan_${_challanNoController.text.trim().isEmpty ? 'FIXX-DC' : _challanNoController.text.trim()}.pdf';

        if (kIsWeb) {
          final blob = html.Blob([pdfBytes], 'application/pdf');
          final url = html.Url.createObjectUrlFromBlob(blob);
          html.AnchorElement(href: url)
            ..setAttribute('download', fileName)
            ..click();
          html.Url.revokeObjectUrl(url);
        } else {
          await Printing.sharePdf(bytes: pdfBytes, filename: fileName);
        }
      } catch (e) {
        debugPrint('Delivery challan PDF download failed: $e');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Delivery Challan saved successfully')),
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Widget _buildCustomerSearch() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Bill To (Customer Name)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 6),
        Autocomplete<Map<String, dynamic>>(
          optionsBuilder: (TextEditingValue textEditingValue) {
            if (textEditingValue.text.isEmpty) return const Iterable<Map<String, dynamic>>.empty();
            return _parties.map((e) => Map<String, dynamic>.from(e)).where((p) => p['name'].toString().toLowerCase().contains(textEditingValue.text.toLowerCase()));
          },
          displayStringForOption: (p) => p['name'] ?? '',
          onSelected: _onPartySelected,
          fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
            // Synchronize with _customerController
            if (controller.text.isEmpty && _customerController.text.isNotEmpty) {
              controller.text = _customerController.text;
            }
            controller.addListener(() {
              _customerController.text = controller.text;
            });
            return TextFormField(
              controller: controller,
              focusNode: focusNode,
              style: const TextStyle(fontSize: 13),
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                hintText: 'Search for customer...',
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildProductSearch(int index) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Autocomplete<Map<String, dynamic>>(
        optionsBuilder: (TextEditingValue textEditingValue) {
          if (textEditingValue.text.isEmpty) return const Iterable<Map<String, dynamic>>.empty();
          return _products.map((e) => Map<String, dynamic>.from(e)).where((p) => p['name'].toString().toLowerCase().contains(textEditingValue.text.toLowerCase()));
        },
        displayStringForOption: (p) => p['name'] ?? '',
        onSelected: (p) => _onProductSelected(index, p),
        fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
          if (controller.text.isEmpty && _items[index]['name'].toString().isNotEmpty) {
            controller.text = _items[index]['name'];
          }
          controller.addListener(() {
             _items[index]['name'] = controller.text;
          });
          return TextFormField(
            controller: controller,
            focusNode: focusNode,
            style: const TextStyle(fontSize: 12),
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              border: OutlineInputBorder(),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          style: const TextStyle(fontSize: 13),
          decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12)),
        ),
      ],
    );
  }

  Widget _buildDatePicker(String label, DateTime value, Function(DateTime) onPicked) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 6),
        InkWell(
          onTap: () async {
            final picked = await showDatePicker(context: context, initialDate: value, firstDate: DateTime(2020), lastDate: DateTime(2100));
            if (picked != null) onPicked(picked);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade400), borderRadius: BorderRadius.circular(4)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(DateFormat('dd/MM/yyyy').format(value), style: const TextStyle(fontSize: 13)),
                const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField(String label, String value, List<String> items, Function(String?) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: value,
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 13)))).toList(),
          onChanged: onChanged,
          decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12)),
        ),
      ],
    );
  }
}
