import 'package:excel/excel.dart';
import 'package:intl/intl.dart';

class ExcelService {
  Future<List<int>> exportPurchaseHistory(List<dynamic> history) async {
    final excel = Excel.createExcel();
    final sheet = excel['Purchase History'];
    excel.delete('Sheet1'); // Remove default sheet

    // Header cells
    final List<String> headers = [
      'Date',
      'Invoice Number',
      'Supplier Name',
      'Company Name',
      'GST Number',
      'Product Name',
      'Quantity',
      'Unit Cost (₹)',
      'Tax (%)',
      'Total Amount (₹)',
      'Payment Status',
      'Notes'
    ];

    for (var i = 0; i < headers.length; i++) {
      var cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = CellStyle(bold: true);

    }

    // Group by supplier
    final Map<String, List<dynamic>> groupedData = {};
    for (var p in history) {
      final supplier = p['supplierName']?.toString() ?? 'Unknown';
      final company = p['companyName']?.toString() ?? '';
      final key = company.isNotEmpty ? '$supplier ($company)' : supplier;
      if (!groupedData.containsKey(key)) groupedData[key] = [];
      groupedData[key]!.add(p);
    }

    int rowIndex = 1;
    groupedData.forEach((supplierGroup, purchases) {
      double supplierTotal = 0;

      for (var purchase in purchases) {
        final items = (purchase['items'] as List<dynamic>?) ?? [];
        final dateStr = purchase['purchaseDate'] ?? purchase['createdAt'] ?? '';
        String formattedDate = '';
        try {
          formattedDate = DateFormat('dd-MM-yyyy').format(DateTime.parse(dateStr).toLocal());
        } catch (_) {
          formattedDate = dateStr.toString();
        }

        final invoiceNum = purchase['purchaseId']?.toString() ?? '-';

        for (var item in items) {
          final totalCost = (item['totalCost'] as num?)?.toDouble() ?? 0.0;
          supplierTotal += totalCost;

          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: rowIndex)).value = TextCellValue(formattedDate);
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: rowIndex)).value = TextCellValue(invoiceNum);
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: rowIndex)).value = TextCellValue(purchase['supplierName']?.toString() ?? '-');
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: rowIndex)).value = TextCellValue(purchase['companyName']?.toString() ?? '-');
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: rowIndex)).value = TextCellValue(purchase['gstNumber']?.toString() ?? '-');
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: rowIndex)).value = TextCellValue(item['name']?.toString() ?? '-');
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: rowIndex)).value = IntCellValue((item['quantity'] as num?)?.toInt() ?? 0);
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: rowIndex)).value = DoubleCellValue((item['unitCost'] as num?)?.toDouble() ?? 0.0);
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 8, rowIndex: rowIndex)).value = DoubleCellValue((item['tax'] as num?)?.toDouble() ?? 0.0);
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 9, rowIndex: rowIndex)).value = DoubleCellValue(totalCost);
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 10, rowIndex: rowIndex)).value = TextCellValue(purchase['paymentStatus']?.toString() ?? '-');
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 11, rowIndex: rowIndex)).value = TextCellValue(purchase['notes']?.toString() ?? '');
          
          rowIndex++;
        }
      }

      // Add Total row for this supplier
      var totalLabelCell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: 8, rowIndex: rowIndex));
      totalLabelCell.value = TextCellValue("TOTAL (${supplierGroup})");
      totalLabelCell.cellStyle = CellStyle(bold: true);

      var totalValueCell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: 9, rowIndex: rowIndex));
      totalValueCell.value = DoubleCellValue(supplierTotal);
      totalValueCell.cellStyle = CellStyle(bold: true);

      rowIndex += 2; // Add a space between suppliers
    });


    return excel.encode()!;
  }
}
