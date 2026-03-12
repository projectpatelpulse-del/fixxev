import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

class PdfService {
  static const PdfColor primaryPurple = PdfColor.fromInt(0xFF7E89F1);
  static const PdfColor lightPurple = PdfColor.fromInt(0xFFF3F4FE);
  static const PdfColor textGray = PdfColor.fromInt(0xFF666666);
  static const PdfColor textBlack = PdfColor.fromInt(0xFF333333);

  Future<Uint8List> generatePurchaseInvoice(Map<String, dynamic> invoiceData,
      {String title = 'INVOICE',
      Uint8List? signatureImage,
      String? templateUrl}) async {
    invoiceData['invoiceTitle'] = title;
    final pdf = pw.Document();

    // Load logo if exists
    pw.ImageProvider? logo;
    try {
      final logoData = await rootBundle.load('assets/images/logo.png');
      logo = pw.MemoryImage(logoData.buffer.asUint8List());
    } catch (e) {
      print('Could not load logo: $e');
    }

    final font = await PdfGoogleFonts.poppinsRegular();
    final fontBold = await PdfGoogleFonts.poppinsBold();

    pw.ImageProvider? signature;
    if (signatureImage != null) {
      signature = pw.MemoryImage(signatureImage);
    }

    pw.ImageProvider? backgroundTemplate;
    if (templateUrl != null && templateUrl.isNotEmpty) {
      try {
        final response = await NetworkAssetBundle(Uri.parse(templateUrl)).load("");
        backgroundTemplate = pw.MemoryImage(response.buffer.asUint8List());
      } catch (e) {
        print('Could not load background template: $e');
      }
    }

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          buildBackground: (pw.Context context) {
            if (backgroundTemplate != null) {
              return pw.FullPage(
                ignoreMargins: true,
                child: pw.Image(backgroundTemplate, fit: pw.BoxFit.fill),
              );
            }
            return pw.SizedBox();
          },
        ),
        footer: (pw.Context context) {
          return pw.Container(
            alignment: pw.Alignment.centerLeft,
            margin: const pw.EdgeInsets.only(top: 20),
            child: pw.Text(
              'www.fixxev.in',
              style: pw.TextStyle(
                  font: fontBold, fontSize: 10, color: primaryPurple),
            ),
          );
        },
        build: (pw.Context context) {
          return [
            // TOP HEADER: Company Info Left, Logo Right
            _buildTopHeader(logo, invoiceData, font, fontBold),
            pw.SizedBox(height: 10),

            // CENTERED TITLE
            _buildCenteredTitle(title, fontBold),
            pw.SizedBox(height: 20),

            // INFO SECTION: Estimate For | Details
            _buildInfoSection(invoiceData, font, fontBold, title: title),
            pw.SizedBox(height: 20),

            // ITEMS TABLE
            _buildItemsTable(invoiceData['items'] ?? [], font, fontBold),
            pw.SizedBox(height: 20),

            // FOOTER: Summary, Amount In Words, Signature
            _buildMainFooter(invoiceData, font, fontBold, signature),
          ];
        },
      ),
    );

    return pdf.save();
  }

  pw.Widget _buildTopHeader(pw.ImageProvider? logo, Map<String, dynamic> data,
      pw.Font font, pw.Font fontBold) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Left: Company Info
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Fixx Ev technologies Pvt Ltd',
                style: pw.TextStyle(font: fontBold, fontSize: 16),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                '704 , 7th Floor Palm Court Sector 16 , MG Road Gurugram .',
                style: pw.TextStyle(font: font, fontSize: 10, color: textGray),
              ),
              pw.Text(
                'Phone no.: 9311081137',
                style: pw.TextStyle(font: font, fontSize: 10, color: textGray),
              ),
              pw.Text(
                'Email: Sales@fixxev.in',
                style: pw.TextStyle(font: font, fontSize: 10, color: textGray),
              ),
              pw.Text(
                'GSTIN: 06AAGCF6995G1Z7',
                style: pw.TextStyle(font: font, fontSize: 10, color: textGray),
              ),
              pw.Text(
                'State: 06-Haryana',
                style: pw.TextStyle(font: font, fontSize: 10, color: textGray),
              ),
            ],
          ),
        ),
        // Right: Logo
        if (logo != null)
          pw.Container(
            width: 200,
            height: 100,
            child: pw.Image(logo, fit: pw.BoxFit.contain),
          ),
      ],
    );
  }

  pw.Widget _buildCenteredTitle(String title, pw.Font fontBold) {
    String displayTitle = title;
    if (title.toUpperCase().contains('PROFORMA'))
      displayTitle = 'Proforma Invoice';
    else if (title.toUpperCase().contains('PURCHASE'))
      displayTitle = 'Invoice';
    else if (title.toUpperCase().contains('ESTIMATE'))
      displayTitle = 'Estimate';
    else
      displayTitle = 'Invoice';

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: primaryPurple, width: 0.5),
          bottom: pw.BorderSide(color: primaryPurple, width: 0.5),
        ),
      ),
      child: pw.Center(
        child: pw.Text(
          displayTitle,
          style: pw.TextStyle(
            font: fontBold,
            fontSize: 16,
            color: primaryPurple,
          ),
        ),
      ),
    );
  }

  pw.Widget _buildInfoSection(
      Map<String, dynamic> data, pw.Font font, pw.Font fontBold,
      {required String title}) {
    final bool isEstimate = title.toUpperCase().contains('ESTIMATE');
    final bool isProforma = title.toUpperCase().contains('PROFORMA');

    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Estimate For
        pw.Expanded(
          flex: 2,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                '${isEstimate ? 'Estimate' : isProforma ? 'Proforma' : 'Bill'} For',
                style: pw.TextStyle(font: fontBold, fontSize: 11),
              ),
              pw.SizedBox(height: 5),
              pw.Text(
                data['customerName']?.toUpperCase() ?? 'CUSTOMER NAME',
                style: pw.TextStyle(font: fontBold, fontSize: 11),
              ),
              pw.Text(
                '${data['customerAddress'] ?? data['customerTitle'] ?? 'Address Details'}',
                style: pw.TextStyle(font: font, fontSize: 10, color: textGray),
              ),
              if (data['customerGst'] != null)
                pw.Text(
                  'GSTIN Number: ${data['customerGst']}',
                  style:
                      pw.TextStyle(font: font, fontSize: 10, color: textGray),
                ),
              pw.Text(
                'State: ${data['customerState'] ?? data['placeOfSupply'] ?? 'State Name'}',
                style: pw.TextStyle(font: font, fontSize: 10, color: textGray),
              ),
            ],
          ),
        ),
        // Details
        pw.Expanded(
          flex: 1,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                '${isEstimate ? 'Estimate' : isProforma ? 'Proforma' : 'Invoice'} Details',
                style: pw.TextStyle(font: fontBold, fontSize: 11),
              ),
              pw.SizedBox(height: 5),
              _detailRow(
                  '${isEstimate ? 'Estimate' : isProforma ? 'Proforma' : 'Invoice'} No.:',
                  data['invoiceNumber'] ?? '0',
                  font,
                  fontBold),
              _detailRow('Date:', data['date'] ?? 'N/A', font, fontBold),
              _detailRow('Time:', DateFormat('hh:mm a').format(DateTime.now()),
                  font, fontBold),
              _detailRow('Place of Supply:', data['placeOfSupply'] ?? 'Haryana',
                  font, fontBold),
              if (data['validity'] != null &&
                  data['validity'].toString().isNotEmpty)
                _detailRow('Quote Validity:', data['validity'], font, fontBold),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _detailRow(
      String label, String value, pw.Font font, pw.Font fontBold) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.end,
        children: [
          pw.Text('$label ', style: pw.TextStyle(font: font, fontSize: 10)),
          pw.Text(value, style: pw.TextStyle(font: font, fontSize: 10)),
        ],
      ),
    );
  }

  pw.Widget _buildItemsTable(
      List<dynamic> items, pw.Font font, pw.Font fontBold) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      columnWidths: {
        0: const pw.FixedColumnWidth(25), // #
        1: const pw.FlexColumnWidth(4), // Item Name
        2: const pw.FixedColumnWidth(60), // HSN
        3: const pw.FixedColumnWidth(40), // Count
        4: const pw.FixedColumnWidth(40), // Qty
        5: const pw.FixedColumnWidth(65), // Unit Price
        6: const pw.FixedColumnWidth(75), // GST
        7: const pw.FixedColumnWidth(75), // Amount
      },
      children: [
        // Header
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: primaryPurple),
          children: [
            _tableHeader('#', fontBold),
            _tableHeader('Item Name', fontBold),
            _tableHeader('HSN/ SAC', fontBold),
            _tableHeader('Count', fontBold),
            _tableHeader('Quantity', fontBold),
            _tableHeader('Price/ Unit', fontBold),
            _tableHeader('GST', fontBold),
            _tableHeader('Amount', fontBold),
          ],
        ),
        // Rows
        ...List.generate(items.length, (index) {
          final item = items[index];
          final double price = double.tryParse(item['price'].toString()) ?? 0;
          final int qty = (item['qty'] as num?)?.toInt() ?? 0;
          final double amount = price * qty;
          final double taxRate =
              double.tryParse(item['taxPercent']?.toString() ?? '18.0') ?? 18.0;
          final double gstAmount = amount * (taxRate / 100);

          return pw.TableRow(
            children: [
              _tableCell((index + 1).toString(), font),
              _tableCell(item['name'] ?? '', font,
                  align: pw.Alignment.centerLeft),
              _tableCell(item['hsn'] ?? '-', font),
              _tableCell(qty.toString(), font),
              _tableCell(qty.toString(), font),
              _tableCell('Rs ${price.toStringAsFixed(2)}', font),
              _tableCell(
                'Rs ${gstAmount.toStringAsFixed(2)}\n($taxRate%)',
                font,
                fontSize: 8,
              ),
              _tableCell('Rs ${amount.toStringAsFixed(2)}', font),
            ],
          );
        }),
        // Total Row
        pw.TableRow(
          children: [
            _tableCell('', font),
            _tableCell('Total', fontBold, align: pw.Alignment.centerLeft),
            _tableCell('', font),
            _tableCell(
              items
                  .fold<int>(
                      0, (prev, i) => prev + ((i['qty'] as num?)?.toInt() ?? 0))
                  .toString(),
              fontBold,
            ),
            _tableCell(
              items
                  .fold<int>(
                      0, (prev, i) => prev + ((i['qty'] as num?)?.toInt() ?? 0))
                  .toString(),
              fontBold,
            ),
            _tableCell('', font),
            _tableCell(
              'Rs ${items.fold<double>(0, (prev, i) {
                final a = (double.tryParse(i['price'].toString()) ?? 0) *
                    ((i['qty'] as num?)?.toInt() ?? 0);
                final rate =
                    double.tryParse(i['taxPercent']?.toString() ?? '18.0') ??
                        18.0;
                return prev + (a * (rate / 100));
              }).toStringAsFixed(2)}',
              fontBold,
            ),
            _tableCell(
              'Rs ${items.fold<double>(0, (prev, i) {
                return prev +
                    ((double.tryParse(i['price'].toString()) ?? 0) *
                        ((i['qty'] as num?)?.toInt() ?? 0));
              }).toStringAsFixed(2)}',
              fontBold,
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget _tableHeader(String text, pw.Font fontBold) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Center(
        child: pw.Text(
          text,
          style:
              pw.TextStyle(font: fontBold, fontSize: 9, color: PdfColors.white),
        ),
      ),
    );
  }

  pw.Widget _tableCell(String text, pw.Font font,
      {pw.Alignment align = pw.Alignment.center,
      pw.Font? fontBold,
      double fontSize = 9}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Container(
        alignment: align,
        child: pw.Text(
          text,
          style: pw.TextStyle(font: fontBold ?? font, fontSize: fontSize),
        ),
      ),
    );
  }

  pw.Widget _buildMainFooter(Map<String, dynamic> data, pw.Font font,
      pw.Font fontBold, pw.ImageProvider? signature) {
    final double subtotal =
        double.tryParse(data['subtotal']?.toString() ?? '0') ?? 0;
    final double total =
        double.tryParse(data['totalAmount']?.toString() ?? '0') ?? 0;
    final gstTotal = total - subtotal;
    final sgst = gstTotal / 2;
    final cgst = gstTotal / 2;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Left part
            pw.Expanded(
              flex: 3,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Amount In Words',
                      style: pw.TextStyle(font: fontBold, fontSize: 10)),
                  pw.Text(_amountToWords(total),
                      style: pw.TextStyle(
                          font: font, fontSize: 10, color: textGray)),
                  if (data['accountDetails'] != null &&
                      data['accountDetails'].toString().isNotEmpty) ...[
                    pw.SizedBox(height: 15),
                    pw.Text('Account Details',
                        style: pw.TextStyle(font: fontBold, fontSize: 10)),
                    pw.Text(data['accountDetails'],
                        style: pw.TextStyle(
                            font: font, fontSize: 9, color: textGray)),
                  ],
                  pw.SizedBox(height: 15),
                  pw.Text('Terms And Conditions',
                      style: pw.TextStyle(font: fontBold, fontSize: 10)),
                  pw.Text('Thank you for doing business with us.',
                      style: pw.TextStyle(
                          font: font, fontSize: 10, color: textGray)),
                  if (data['declaration'] != null &&
                      data['declaration'].toString().isNotEmpty) ...[
                    pw.SizedBox(height: 15),
                    pw.Text('Declaration',
                        style: pw.TextStyle(font: fontBold, fontSize: 10)),
                    pw.Text(data['declaration'],
                        style: pw.TextStyle(
                            font: font, fontSize: 9, color: textGray)),
                  ],
                ],
              ),
            ),
            // Right Summary Table
            pw.Expanded(
              flex: 2,
              child: pw.Table(
                columnWidths: {
                  0: const pw.FlexColumnWidth(1),
                  1: const pw.FlexColumnWidth(1),
                },
                children: [
                  _summaryRow(
                      'Sub Total', 'Rs ${subtotal.toStringAsFixed(2)}', font),
                  _summaryRow(
                      'SGST@9.0%', 'Rs ${sgst.toStringAsFixed(2)}', font),
                  _summaryRow(
                      'CGST@9.0%', 'Rs ${cgst.toStringAsFixed(2)}', font),
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: primaryPurple),
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Text('Total',
                            style: pw.TextStyle(
                                font: fontBold,
                                fontSize: 10,
                                color: PdfColors.white)),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Container(
                          alignment: pw.Alignment.centerRight,
                          child: pw.Text('Rs ${total.toStringAsFixed(2)}',
                              style: pw.TextStyle(
                                  font: fontBold,
                                  fontSize: 10,
                                  color: PdfColors.white)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 30),
        // Signature Block
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text('For: Fixx Ev technologies Pvt Ltd',
                  style: pw.TextStyle(font: fontBold, fontSize: 10)),
              pw.SizedBox(height: 5),
              if (signature != null)
                pw.Container(
                  height: 40,
                  width: 120,
                  alignment: pw.Alignment.center,
                  child: pw.Image(signature, fit: pw.BoxFit.contain),
                )
              else
                pw.SizedBox(height: 40),
              pw.Container(
                width: 150,
                decoration: const pw.BoxDecoration(
                  border:
                      pw.Border(top: pw.BorderSide(color: PdfColors.grey300)),
                ),
                child: pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 4),
                  child: pw.Center(
                    child: pw.Text('Authorized Signatory',
                        style: pw.TextStyle(font: fontBold, fontSize: 10)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  pw.TableRow _summaryRow(String label, String value, pw.Font font) {
    return pw.TableRow(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.all(6),
          child: pw.Text(label, style: pw.TextStyle(font: font, fontSize: 10)),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(6),
          child: pw.Container(
            alignment: pw.Alignment.centerRight,
            child:
                pw.Text(value, style: pw.TextStyle(font: font, fontSize: 10)),
          ),
        ),
      ],
    );
  }

  String _amountToWords(double amount) {
    // Very basic placeholder for amount to words
    return "Rupees ${amount.toStringAsFixed(2)} Only";
  }
}
