import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PdfService {
  static const PdfColor brandingBlue = PdfColor.fromInt(0xFF4C80FF);
  static const PdfColor brandingGreen = PdfColor.fromInt(0xFF36AB65);
  static const PdfColor lightGreen = PdfColor.fromInt(0xFFE8F5E9);
  static const PdfColor lightGray = PdfColor.fromInt(0xFFF5F5F5);

  Future<Uint8List> generatePurchaseInvoice(
      Map<String, dynamic> invoiceData) async {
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

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 20),
        build: (pw.Context context) {
          return [
            // HEADER SECTION
            _buildHeader(logo, invoiceData, font, fontBold),
            pw.SizedBox(height: 5),

            // BILLING INFO
            _buildBillingInfo(invoiceData, font, fontBold),
            pw.SizedBox(height: 15),

            // ITEMS TABLE
            _buildItemsTable(invoiceData['items'] ?? [], font, fontBold,
                invoiceData['currency'] ?? '\$'),
            pw.SizedBox(height: 20),

            // FOOTER INFO (Payment, Summary, Signature)
            _buildFooterInfo(invoiceData, font, fontBold),
          ];
        },
        footer: (pw.Context context) =>
            _buildBottomBar(invoiceData, font, fontBold),
      ),
    );

    return pdf.save();
  }

  pw.Widget _buildHeader(pw.ImageProvider? logo, Map<String, dynamic> data,
      pw.Font font, pw.Font fontBold) {
    return pw.Container(
      height: 140,
      padding: const pw.EdgeInsets.symmetric(vertical: 0),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          // Branding Section (Logo)
          if (logo != null)
            pw.Container(
              width: 400,
              height: 120,
              child: pw.Image(logo, fit: pw.BoxFit.contain),
            ),

          // Invoice Title & Details
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              pw.Text(
                'INVOICE',
                style: pw.TextStyle(
                  font: fontBold,
                  fontSize: 32,
                  color: brandingGreen,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Row(
                children: [
                  pw.Text('Invoice Number: ',
                      style: pw.TextStyle(
                          font: font, fontSize: 10, color: brandingBlue)),
                  pw.Text(data['invoiceNumber'] ?? '#123456',
                      style: pw.TextStyle(
                          font: fontBold, fontSize: 10, color: brandingBlue)),
                ],
              ),
              pw.Row(
                children: [
                  pw.Text('Invoice Date: ',
                      style: pw.TextStyle(
                          font: font, fontSize: 10, color: brandingBlue)),
                  pw.Text(data['date'] ?? 'April 05, 2020',
                      style: pw.TextStyle(
                          font: fontBold, fontSize: 10, color: brandingBlue)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildBillingInfo(
      Map<String, dynamic> data, pw.Font font, pw.Font fontBold) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('Invoice To:',
                style: pw.TextStyle(
                    font: fontBold, fontSize: 10, color: brandingGreen)),
            pw.SizedBox(height: 5),
            pw.Text(data['customerName'] ?? 'Jhone Doe.',
                style: pw.TextStyle(font: fontBold, fontSize: 18)),
            pw.Text(data['customerTitle'] ?? 'Managing Director, Company ltd.',
                style: pw.TextStyle(font: font, fontSize: 10)),
            pw.Text('Phone: ${data['customerPhone'] ?? '+123 4567 8910'}',
                style: pw.TextStyle(font: font, fontSize: 10)),
            pw.Text('Email: ${data['customerEmail'] ?? 'example@mail.com'}',
                style: pw.TextStyle(font: font, fontSize: 10)),
          ],
        ),
        pw.Column(
          crossAxisAlignment:
              pw.CrossAxisAlignment.end, // Changed to end to match layout
          children: [
            pw.Text('Invoice From:',
                style: pw.TextStyle(
                    font: fontBold, fontSize: 10, color: brandingGreen)),
            pw.SizedBox(height: 5),
            pw.Text(data['supplierName'] ?? 'FIXXEV Ltd.',
                style: pw.TextStyle(font: fontBold, fontSize: 18)),
            pw.Text(data['supplierTitle'] ?? "Driving India's EV Future",
                style: pw.TextStyle(font: font, fontSize: 10)),
            pw.Text('Phone: ${data['supplierPhone'] ?? '+91 9311081137'}',
                style: pw.TextStyle(font: font, fontSize: 10)),
            pw.Text('Email: ${data['supplierEmail'] ?? 'sales@fixxev.in'}',
                style: pw.TextStyle(font: font, fontSize: 10)),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildItemsTable(
      List<dynamic> items, pw.Font font, pw.Font fontBold, String currency) {
    return pw.Table(
      columnWidths: {
        0: const pw.FixedColumnWidth(40),
        1: const pw.FlexColumnWidth(3),
        2: const pw.FixedColumnWidth(80),
        3: const pw.FixedColumnWidth(80),
        4: const pw.FixedColumnWidth(80),
      },
      children: [
        // Table Header
        pw.TableRow(
          verticalAlignment: pw.TableCellVerticalAlignment.middle,
          children: [
            _tableHeaderCell('NO.', brandingGreen, fontBold, alignLeft: true),
            _tableHeaderCell('PRODUCT DESCRIPTION', brandingGreen, fontBold,
                alignLeft: true),
            _tableHeaderCell('PRICE', brandingBlue, fontBold),
            _tableHeaderCell('QTY.', brandingBlue, fontBold),
            _tableHeaderCell('TOTAL', brandingBlue, fontBold),
          ],
        ),
        // Table Rows
        ...List.generate(items.length, (index) {
          final item = items[index];
          final color = index % 2 == 0 ? PdfColors.white : PdfColors.blue50;
          return pw.TableRow(
            decoration: pw.BoxDecoration(color: color),
            children: [
              _tableCell((index + 1).toString().padLeft(2, '0'), font,
                  alignLeft: true),
              pw.Padding(
                padding: const pw.EdgeInsets.all(10),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(item['name'] ?? 'Business Card Design',
                        style: pw.TextStyle(font: fontBold, fontSize: 10)),
                    pw.Text(
                        item['description'] ??
                            'Lorem ipsum dolor sit amet, consectetur adipiscing elit.',
                        style: pw.TextStyle(
                            font: font, fontSize: 8, color: PdfColors.grey)),
                  ],
                ),
              ),
              _tableCell("$currency${item['price'] ?? '50'}", font),
              _tableCell(item['qty']?.toString() ?? '2', font),
              _tableCell("$currency${item['total'] ?? '100.00'}", fontBold),
            ],
          );
        }),
      ],
    );
  }

  pw.Widget _tableHeaderCell(String text, PdfColor color, pw.Font font,
      {bool alignLeft = false}) {
    return pw.Container(
      decoration: pw.BoxDecoration(color: color),
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      alignment: alignLeft ? pw.Alignment.centerLeft : pw.Alignment.center,
      child: pw.Text(
        text,
        style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.white),
      ),
    );
  }

  pw.Widget _tableCell(String text, pw.Font font, {bool alignLeft = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: pw.Container(
        alignment: alignLeft ? pw.Alignment.centerLeft : pw.Alignment.center,
        child: pw.Text(text, style: pw.TextStyle(font: font, fontSize: 10)),
      ),
    );
  }

  pw.Widget _buildFooterInfo(
      Map<String, dynamic> data, pw.Font font, pw.Font fontBold) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Left Column: Payment Method & Terms
        pw.Expanded(
          flex: 2,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Payment Method:',
                  style: pw.TextStyle(
                      font: fontBold, fontSize: 10, color: brandingGreen)),
              pw.SizedBox(height: 5),
              pw.Row(children: [
                pw.SizedBox(
                    width: 80,
                    child: pw.Text('Account No:',
                        style: pw.TextStyle(font: font, fontSize: 10))),
                pw.Text(data['accountNo'] ?? '1234 5678 910',
                    style: pw.TextStyle(font: font, fontSize: 10)),
              ]),
              pw.Row(children: [
                pw.SizedBox(
                    width: 80,
                    child: pw.Text('Account Name:',
                        style: pw.TextStyle(font: font, fontSize: 10))),
                pw.Text(data['accountName'] ?? 'Jhone Doe.',
                    style: pw.TextStyle(font: font, fontSize: 10)),
              ]),
              pw.Row(children: [
                pw.SizedBox(
                    width: 80,
                    child: pw.Text('Branch Name:',
                        style: pw.TextStyle(font: font, fontSize: 10))),
                pw.Text(data['branchName'] ?? 'XYZ',
                    style: pw.TextStyle(font: font, fontSize: 10)),
              ]),
              pw.SizedBox(height: 20),
              pw.Text('Terms & Conditions:',
                  style: pw.TextStyle(
                      font: fontBold, fontSize: 10, color: brandingGreen)),
              pw.SizedBox(height: 5),
              pw.Text(
                'Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Quis ipsum suspendisse ultrices gravida.',
                style: pw.TextStyle(font: font, fontSize: 8),
              ),
            ],
          ),
        ),

        pw.SizedBox(width: 40),

        // Middle: Signature
        pw.Expanded(
          child: pw.Column(
            children: [
              pw.SizedBox(height: 20),
              pw.Container(
                width: 100,
                height: 40,
                decoration: const pw.BoxDecoration(
                  border: pw.Border(
                      bottom: pw.BorderSide(color: PdfColors.grey300)),
                ),
                child: pw.Center(
                    child: pw.Text('Signature',
                        style: pw.TextStyle(
                            font: font,
                            fontSize: 8,
                            color: PdfColors.grey300))),
              ),
              pw.SizedBox(height: 5),
              pw.Text('Authorised sign',
                  style: pw.TextStyle(font: fontBold, fontSize: 10)),
            ],
          ),
        ),

        // Right: Totals
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              _summaryRow(
                  'Subtotal:',
                  "${data['currency'] ?? '\$'}${data['subtotal'] ?? '3150.00'}",
                  font),
              _summaryRow(
                  'Discount:',
                  "${data['currency'] ?? '\$'}${data['discount'] ?? '00.00'}",
                  font),
              _summaryRow(
                  data['taxLabel'] ?? 'Tax (10%):',
                  "${data['currency'] ?? '\$'}${data['tax'] ?? '315.00'}",
                  font),
              pw.SizedBox(height: 10),
              pw.Container(
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                decoration: pw.BoxDecoration(color: brandingGreen),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Total:',
                        style: pw.TextStyle(
                            font: fontBold,
                            fontSize: 12,
                            color: PdfColors.white)),
                    pw.Text(
                        "${data['currency'] ?? '\$'}${data['totalAmount'] ?? '3465.00'}",
                        style: pw.TextStyle(
                            font: fontBold,
                            fontSize: 12,
                            color: PdfColors.white)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _summaryRow(String label, String value, pw.Font font) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(font: font, fontSize: 10)),
          pw.Text(value, style: pw.TextStyle(font: font, fontSize: 10)),
        ],
      ),
    );
  }

  pw.Widget _buildBottomBar(
      Map<String, dynamic> data, pw.Font font, pw.Font fontBold) {
    return pw.Container(
      height: 50,
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border(top: pw.BorderSide(color: brandingGreen, width: 2)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Row(
            children: [
              pw.Text(data['phone'] ?? '+91 9311081137',
                  style: pw.TextStyle(
                      font: font, fontSize: 8, color: brandingBlue)),
              pw.SizedBox(width: 15),
              pw.Text(data['email'] ?? 'sales@fixxev.in',
                  style: pw.TextStyle(
                      font: font, fontSize: 8, color: brandingBlue)),
              pw.SizedBox(width: 15),
              pw.Text(
                  data['location'] ?? 'Palm Court MG Road , Sector 16 Gurugram',
                  style: pw.TextStyle(
                      font: font, fontSize: 8, color: brandingBlue)),
            ],
          ),
          pw.Text(
            'Thank You For Your Business',
            style: pw.TextStyle(
                font: fontBold, fontSize: 10, color: brandingGreen),
          ),
        ],
      ),
    );
  }
}
