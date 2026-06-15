import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import 'package:pdfx/pdfx.dart' as px;
import 'package:http/http.dart' as http;
import 'api_service.dart';
import 'tax_service.dart';

class PdfService {
  static const PdfColor primaryPurple = PdfColor.fromInt(0xFF7E89F1);
  static const PdfColor lightPurple = PdfColor.fromInt(0xFFF3F4FE);
  static const PdfColor templateYellow = PdfColor.fromInt(0xFFFFA500);
  static const PdfColor templateNavy = PdfColor.fromInt(0xFF1A1F36);
  static const PdfColor textGray = PdfColor.fromInt(0xFF666666);
  static const PdfColor textBlack = PdfColor.fromInt(0xFF333333);
  static const PdfColor bloodRed = PdfColor.fromInt(0xFFC0392B);

  Future<Uint8List> generateDeliveryChallan(Map<String, dynamic> data) async {
    final pdf = pw.Document();

    // Load logo
    pw.ImageProvider? logo;
    try {
      final logoData = await rootBundle.load('assets/images/logo.png');
      logo = pw.MemoryImage(logoData.buffer.asUint8List());
    } catch (_) {}

    pw.Font font;
    pw.Font fontBold;
    try {
      font = await PdfGoogleFonts.poppinsRegular();
      fontBold = await PdfGoogleFonts.poppinsBold();
    } catch (_) {
      font = pw.Font.helvetica();
      fontBold = pw.Font.helveticaBold();
    }

    // Mapping keys to match Purchase Invoice helpers
    final mappedData = {
      ...data,
      'invoiceNumber': data['invoiceId'],
      'customerAddress': data['shippingAddress'],
      'totalAmount': data['totalAmount']?.toString() ?? '0',
    };

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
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
            _buildTopHeader(logo, mappedData, font, fontBold),
            pw.SizedBox(height: 10),
            _buildCenteredTitle('Delivery Challan', fontBold),
            pw.SizedBox(height: 20),
            _buildChallanInfoSection(mappedData, font, fontBold),
            pw.SizedBox(height: 15),
            _buildLogisticsSection(mappedData, font, fontBold),
            pw.SizedBox(height: 20),
            _buildChallanItemsTable(mappedData['items'] ?? [], font, fontBold),
            pw.SizedBox(height: 20),
            _buildChallanFooter(mappedData, font, fontBold),
          ];
        },
      ),
    );

    return pdf.save();
  }

  Future<Uint8List> generateBillOfSupply(Map<String, dynamic> data,
      {Uint8List? signatureImage}) async {
    final pdf = pw.Document();

    // Load logo
    pw.ImageProvider? logo;
    try {
      final logoData = await rootBundle.load('assets/images/logo.png');
      logo = pw.MemoryImage(logoData.buffer.asUint8List());
    } catch (_) {}

    // Fonts
    pw.Font font;
    pw.Font fontBold;
    try {
      font = await PdfGoogleFonts.poppinsRegular();
      fontBold = await PdfGoogleFonts.poppinsBold();
    } catch (_) {
      font = pw.Font.helvetica();
      fontBold = pw.Font.helveticaBold();
    }

    pw.ImageProvider? signature;
    if (signatureImage != null && signatureImage.isNotEmpty) {
      try {
        signature = pw.MemoryImage(signatureImage);
      } catch (_) {}
    }

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(20),
        ),
        build: (pw.Context context) {
          return [
            // Outer Border Container
            pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.black, width: 1),
              ),
              child: pw.Column(
                children: [
                  // Header Section
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(10),
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        // Left: Company Logo & Basic Info
                        pw.Expanded(
                          flex: 2,
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              if (logo != null)
                                pw.Image(logo, width: 80, height: 40),
                              pw.SizedBox(height: 5),
                              pw.Text('FIXX EV Technologies Pvt Ltd',
                                  style: pw.TextStyle(
                                      font: fontBold, fontSize: 13)),
                              pw.Text('(DRIVING INDIA\'S EV FUTURE)',
                                  style: pw.TextStyle(font: font, fontSize: 7)),
                            ],
                          ),
                        ),
                        // Center: BILL OF SUPPLY & Office Details
                        pw.Expanded(
                          flex: 3,
                          child: pw.Column(
                            children: [
                              pw.Text('BILL OF SUPPLY',
                                  style: pw.TextStyle(
                                      font: fontBold, fontSize: 15)),
                              pw.SizedBox(height: 5),
                              pw.Text('Regd.Office:',
                                  style: pw.TextStyle(
                                      font: fontBold, fontSize: 8)),
                              pw.Text(
                                  '704, 7th Floor Palm Court Sector 16, MG Road Gurugram, Haryana - 122001',
                                  style: pw.TextStyle(font: font, fontSize: 8),
                                  textAlign: pw.TextAlign.center),
                              pw.Text('Ph: 9311081137',
                                  style: pw.TextStyle(font: font, fontSize: 8)),
                              pw.Text(
                                  'E-mail: Sales@fixxev.in website : www.fixxev.in',
                                  style: pw.TextStyle(font: font, fontSize: 8)),
                              pw.SizedBox(height: 5),
                              pw.Text('Ware House :',
                                  style: pw.TextStyle(
                                      font: fontBold, fontSize: 8)),
                              pw.Text('MG Road Gurugram, Haryana 122001',
                                  style: pw.TextStyle(font: font, fontSize: 8),
                                  textAlign: pw.TextAlign.center),
                            ],
                          ),
                        ),
                        // Right: GSTIN & PAN
                        pw.Expanded(
                          flex: 2,
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.end,
                            children: [
                              pw.Text('GSTIN No. : 06AAGCF6995G1Z7',
                                  style: pw.TextStyle(
                                      font: fontBold, fontSize: 9)),
                              pw.Text('PAN No.   : AAGCF6995G',
                                  style: pw.TextStyle(
                                      font: fontBold, fontSize: 9)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.Divider(height: 0, thickness: 1, color: PdfColors.black),

                  // Customer & Invoice Details Row
                  pw.Table(
                    border: const pw.TableBorder(
                      verticalInside:
                          pw.BorderSide(color: PdfColors.black, width: 1),
                    ),
                    columnWidths: {
                      0: const pw.FlexColumnWidth(3),
                      1: const pw.FlexColumnWidth(2),
                    },
                    children: [
                      pw.TableRow(
                        children: [
                          // Left: Customer Info
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text(
                                    data['partyName']
                                            ?.toString()
                                            .toUpperCase() ??
                                        'CUSTOMER NAME',
                                    style: pw.TextStyle(
                                        font: fontBold, fontSize: 10)),
                                pw.Text(
                                    data['billingAddress'] ??
                                        'Address details not available',
                                    style:
                                        pw.TextStyle(font: font, fontSize: 9),
                                    maxLines: 3),
                                if (data['customerPhone'] != null)
                                  pw.Text('Ph: ${data['customerPhone']}',
                                      style: pw.TextStyle(
                                          font: font, fontSize: 9)),
                                pw.SizedBox(height: 5),
                                pw.Row(children: [
                                  pw.Container(
                                    padding: const pw.EdgeInsets.symmetric(
                                        horizontal: 4, vertical: 2),
                                    decoration: pw.BoxDecoration(
                                        border: pw.Border.all(
                                            color: PdfColors.black,
                                            width: 0.5)),
                                    child: pw.Text(
                                        'GSTIN NO : ${data['gstNumber'] ?? ""}',
                                        style: pw.TextStyle(
                                            font: fontBold, fontSize: 8)),
                                  ),
                                  pw.SizedBox(width: 10),
                                  pw.Container(
                                    padding: const pw.EdgeInsets.symmetric(
                                        horizontal: 4, vertical: 2),
                                    decoration: pw.BoxDecoration(
                                        border: pw.Border.all(
                                            color: PdfColors.black,
                                            width: 0.5)),
                                    child: pw.Text(
                                        'State Code : ${data['supplyPlace'] ?? ""}',
                                        style: pw.TextStyle(
                                            font: fontBold, fontSize: 8)),
                                  ),
                                ]),
                              ],
                            ),
                          ),
                          // Right: Invoice Details Box
                          pw.Column(
                            children: [
                              _infoRow('Inv.No. : ', data['billId'] ?? 'N/A',
                                  font, fontBold),
                              _infoRow('Date:', data['invoiceDate'] ?? '', font, fontBold),
                              if (data['invoiceTime'] != null && data['invoiceTime'].toString().isNotEmpty)
                                _infoRow('Time:', data['invoiceTime'], font, fontBold),
                              _infoRow(
                                  'Dispatch Through', 'SELF', font, fontBold),
                              _infoRow('Destination',
                                  data['supplyPlace'] ?? '-', font, fontBold),
                              _infoRow('Order Reference',
                                  data['orderId'] ?? '-', font, fontBold),
                              _infoRow('Bdl. : ', '0', font, fontBold),
                              _infoRow('Customer Name',
                                  data['partyName'] ?? '-', font, fontBold),
                              _infoRow('GR No. : ', '-', font, fontBold),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                  pw.Divider(height: 0, thickness: 1, color: PdfColors.black),

                  // Items Table
                  _buildBOSItemsTable(data['items'] ?? [], font, fontBold),

                  // Footer Section (Total, Words, Bank)
                  pw.Divider(height: 0, thickness: 1, color: PdfColors.black),
                  pw.Table(
                    border: const pw.TableBorder(
                      verticalInside:
                          pw.BorderSide(color: PdfColors.black, width: 1),
                    ),
                    columnWidths: {
                      0: const pw.FlexColumnWidth(3),
                      1: const pw.FlexColumnWidth(1),
                    },
                    children: [
                      pw.TableRow(
                        children: [
                          // Left: Dispatch Instructions & Bank Info
                          pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Padding(
                                padding: const pw.EdgeInsets.all(5),
                                child: pw.Text('DISPATCH INSTRUCTIONS',
                                    style: pw.TextStyle(
                                        font: fontBold, fontSize: 9)),
                              ),
                              pw.Divider(
                                  height: 0,
                                  thickness: 0.5,
                                  color: PdfColors.black),
                              pw.Padding(
                                padding: const pw.EdgeInsets.all(5),
                                child: pw.Text(
                                    data['notes']?.toString().isNotEmpty == true
                                        ? data['notes']
                                        : '-',
                                    style:
                                        pw.TextStyle(font: font, fontSize: 8)),
                              ),
                              pw.SizedBox(height: 10),
                              pw.Padding(
                                padding: const pw.EdgeInsets.all(5),
                                child: pw.Text(
                                    _amountToWords(double.tryParse(
                                                data['totalAmount']
                                                        ?.toString() ??
                                                    '0') ??
                                            0)
                                        .toUpperCase(),
                                    style: pw.TextStyle(
                                        font: fontBold, fontSize: 8)),
                              ),
                              pw.Divider(
                                  height: 0,
                                  thickness: 0.5,
                                  color: PdfColors.black),
                              pw.Padding(
                                padding: const pw.EdgeInsets.all(5),
                                child: pw.Text(
                                    data['accountDetails']
                                                ?.toString()
                                                .isNotEmpty ==
                                            true
                                        ? data['accountDetails']
                                        : 'Axis Bank Ltd., TAJ LINK ROAD, Agra A/c No. 923020034639261. IFSC - UTIB0000643',
                                    style:
                                        pw.TextStyle(font: font, fontSize: 8)),
                              ),
                            ],
                          ),
                          // Right: Totals
                          pw.Column(
                            children: [
                              _totalRow(
                                  'Packing & Forwarding', '-', font, fontBold),
                              _totalRow('Postage', '-', font, fontBold),
                              pw.SizedBox(height: 20),
                              pw.Container(
                                padding: const pw.EdgeInsets.all(5),
                                decoration: const pw.BoxDecoration(
                                    border: pw.Border(
                                        top: pw.BorderSide(
                                            color: PdfColors.black))),
                                child: pw.Row(
                                  mainAxisAlignment:
                                      pw.MainAxisAlignment.spaceBetween,
                                  children: [
                                    pw.Text('Amount Due',
                                        style: pw.TextStyle(
                                            font: fontBold, fontSize: 10)),
                                    pw.Text(
                                        data['dueAmount']?.toString() ??
                                            (data['totalAmount'] as num?)
                                                ?.toStringAsFixed(2) ??
                                            '0.00',
                                        style: pw.TextStyle(
                                            font: fontBold, fontSize: 10)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                  pw.Divider(height: 0, thickness: 1, color: PdfColors.black),

                  // Bottom Terms Section
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(5),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                            '1) Maximum Returning of Books Acceptable is 8 to 10 % from the Core Distributors Only (2) Old Books will not be accepted.',
                            style: pw.TextStyle(font: fontBold, fontSize: 7)),
                        pw.SizedBox(height: 4),
                        pw.Text(
                            '1. Security ceases when the goods leave our godown. 2. Interest @4% per month Cl. will be charged if payment is not received As Per Terms. 3. SUBJECT TO AGRA JURISDICTION ONLY.',
                            style: pw.TextStyle(font: font, fontSize: 6)),
                      ],
                    ),
                  ),

                  // Signature Area
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(10),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.end,
                      children: [
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.center,
                          children: [
                            pw.Text('Pre - Authenticated',
                                style: pw.TextStyle(
                                    font: font,
                                    fontSize: 7,
                                    color: PdfColors.grey700)),
                            pw.Text('FOR FIXX EV Technologies Pvt Ltd',
                                style:
                                    pw.TextStyle(font: fontBold, fontSize: 8)),
                            pw.SizedBox(height: 20),
                            if (signature != null)
                              pw.Image(signature, width: 80, height: 30),
                            pw.Container(
                                width: 150, height: 1, color: PdfColors.black),
                            pw.Text('Authorised Signatory',
                                style:
                                    pw.TextStyle(font: fontBold, fontSize: 8)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  pw.Widget _infoRow(
      String label, String value, pw.Font font, pw.Font fontBold) {
    return pw.Container(
      decoration: const pw.BoxDecoration(
          border: pw.Border(
              bottom: pw.BorderSide(color: PdfColors.black, width: 0.5))),
      child: pw.Row(
        children: [
          pw.Expanded(
            flex: 4,
            child: pw.Padding(
              padding:
                  const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child:
                  pw.Text(label, style: pw.TextStyle(font: font, fontSize: 8)),
            ),
          ),
          pw.Container(width: 0.5, height: 15, color: PdfColors.black),
          pw.Expanded(
            flex: 5,
            child: pw.Padding(
              padding:
                  const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: pw.Text(value,
                  style: pw.TextStyle(font: fontBold, fontSize: 8)),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _totalRow(
      String label, String value, pw.Font font, pw.Font fontBold) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(font: font, fontSize: 8)),
          pw.Text(value, style: pw.TextStyle(font: font, fontSize: 8)),
        ],
      ),
    );
  }

  pw.Widget _buildBOSItemsTable(
      List<dynamic> items, pw.Font font, pw.Font fontBold) {
    return pw.Table(
      border: const pw.TableBorder(
        horizontalInside: pw.BorderSide(color: PdfColors.black, width: 0.5),
        verticalInside: pw.BorderSide(color: PdfColors.black, width: 0.5),
      ),
      columnWidths: {
        0: const pw.FixedColumnWidth(30),
        1: const pw.FlexColumnWidth(4),
        2: const pw.FixedColumnWidth(60),
        3: const pw.FixedColumnWidth(40),
        4: const pw.FixedColumnWidth(40),
        5: const pw.FixedColumnWidth(60),
        6: const pw.FixedColumnWidth(60),
        7: const pw.FixedColumnWidth(70),
      },
      children: [
        // Header
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey100),
          children: [
            _bosTableHeader('SlNo', fontBold),
            _bosTableHeader('TITLE NAME', fontBold),
            _bosTableHeader('HSN', fontBold),
            _bosTableHeader('QTY.', fontBold),
            _bosTableHeader('UOM', fontBold),
            _bosTableHeader('PRICE', fontBold),
            _bosTableHeader('DISCOUNT', fontBold),
            _bosTableHeader('NET VALUE', fontBold),
          ],
        ),
        // Rows
        ...List.generate(items.length, (index) {
          final item = items[index];
          final double price = double.tryParse(item['price'].toString()) ?? 0;
          final double qty = (item['quantity'] as num?)?.toDouble() ?? 1.0;
          final double discount = (item['discount'] as num?)?.toDouble() ?? 0.0;
          final double netValue = (price * qty) * (1 - (discount / 100));

          return pw.TableRow(
            children: [
              _bosTableCell('${index + 1}', font),
              _bosTableCell(item['name'] ?? '', font,
                  align: pw.Alignment.centerLeft),
              _bosTableCell(item['hsn'] ?? '-', font),
              _bosTableCell(qty.toStringAsFixed(0), font),
              _bosTableCell(item['uom'] ?? 'PCS', font),
              _bosTableCell(price.toStringAsFixed(2), font,
                  align: pw.Alignment.centerRight),
              _bosTableCell('${discount.toStringAsFixed(1)}%', font,
                  align: pw.Alignment.centerRight),
              _bosTableCell(netValue.toStringAsFixed(2), font,
                  align: pw.Alignment.centerRight, fBold: fontBold),
            ],
          );
        }),
        // Grand Total row
        pw.TableRow(
          children: [
            _bosTableCell('', font),
            _bosTableCell('TOTAL', fontBold, align: pw.Alignment.centerRight),
            _bosTableCell('', font),
            _bosTableCell(
                items
                    .fold<double>(
                        0,
                        (sum, i) =>
                            sum + ((i['quantity'] as num?)?.toDouble() ?? 0))
                    .toStringAsFixed(0),
                fontBold),
            _bosTableCell('', font),
            _bosTableCell('', font),
            _bosTableCell('', font),
            _bosTableCell(
                items.fold<double>(0.0, (sum, i) {
                  final double p = double.tryParse(i['price'].toString()) ?? 0;
                  final double q = (i['quantity'] as num?)?.toDouble() ?? 1;
                  final double d = (i['discount'] as num?)?.toDouble() ?? 0;
                  return sum + (p * q) * (1 - (d / 100));
                }).toStringAsFixed(2),
                fontBold,
                align: pw.Alignment.centerRight),
          ],
        ),
      ],
    );
  }

  pw.Widget _bosTableHeader(String text, pw.Font fontBold) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(4),
      child: pw.Center(
          child:
              pw.Text(text, style: pw.TextStyle(font: fontBold, fontSize: 8))),
    );
  }

  pw.Widget _bosTableCell(String text, pw.Font font,
      {pw.Alignment align = pw.Alignment.center, pw.Font? fBold}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(4),
      child: pw.Container(
        alignment: align,
        child: pw.Text(text,
            style: pw.TextStyle(font: fBold ?? font, fontSize: 8)),
      ),
    );
  }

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

    pw.Font font;
    pw.Font fontBold;
    try {
      font = await PdfGoogleFonts.poppinsRegular();
      fontBold = await PdfGoogleFonts.poppinsBold();
    } catch (e) {
      print(
          'Warning: Could not load Google Fonts, falling back to standard fonts: $e');
      font = pw.Font.helvetica();
      fontBold = pw.Font.helveticaBold();
    }

    pw.ImageProvider? signature;
    if (signatureImage != null && signatureImage.isNotEmpty) {
      try {
        signature = pw.MemoryImage(signatureImage);
      } catch (e) {
        print('Error parsing signature image: $e');
      }
    }

    pw.ImageProvider? backgroundTemplate;
    bool hasCustomTemplate = templateUrl != null && templateUrl.isNotEmpty;

    if (hasCustomTemplate) {
      try {
        String fullUrl = templateUrl;
        if (!fullUrl.startsWith('http')) {
          final base = ApiService.baseUrl.split('/api').first;
          fullUrl = '$base$templateUrl';
        }

        print('Attempting to fetch template from: $fullUrl');
        final fetchResponse = await http.get(Uri.parse(fullUrl));
        if (fetchResponse.statusCode == 200) {
          final bytes = fetchResponse.bodyBytes;
          print('Template fetched: ${bytes.length} bytes');

          if (fullUrl.toLowerCase().contains('.pdf') ||
              fullUrl.toLowerCase().endsWith('.pdf')) {
            final document = await px.PdfDocument.openData(bytes);
            final page = await document.getPage(1);
            final pageImage = await page.render(
              width: page.width * 2,
              height: page.height * 2,
              format: px.PdfPageImageFormat.png,
            );
            if (pageImage != null) {
              backgroundTemplate = pw.MemoryImage(pageImage.bytes);
            }
            await page.close();
            await document.close();
          } else {
            backgroundTemplate = pw.MemoryImage(bytes);
          }
        } else {
          print(
              'Failed to load template background. Status: ${fetchResponse.statusCode}');
        }
      } catch (e) {
        print(
            'CRITICAL: Could not load background template ($templateUrl): $e');
        print('Check if CORS is enabled on the storage bucket.');
      }
    }

    if (hasCustomTemplate) {
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.zero,
          build: (pw.Context context) {
            return pw.Stack(
              children: [
                // 1. BACKGROUND IMAGE (Fills entire page)
                if (backgroundTemplate != null)
                  pw.Positioned.fill(
                    child: pw.Image(backgroundTemplate, fit: pw.BoxFit.fill),
                  ),

                // 2. DATA OVERLAY (Coordinates relative to the background)
                pw.SizedBox(
                  width: PdfPageFormat.a4.width,
                  height: PdfPageFormat.a4.height,
                  child: _buildTemplateOverlayStack(
                      invoiceData, font, fontBold, signature, logo),
                ),
              ],
            );
          },
        ),
      );
    } else {
      pdf.addPage(
        pw.MultiPage(
          pageTheme: pw.PageTheme(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(32),
          ),
          header: (pw.Context context) => pw.SizedBox(),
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
              _buildTopHeader(logo, invoiceData, font, fontBold),
              pw.SizedBox(height: 10),
              _buildCenteredTitle(title, fontBold),
              pw.SizedBox(height: 20),
              _buildInfoSection(invoiceData, font, fontBold,
                  title: title, hasCustomTemplate: false),
              pw.SizedBox(height: 20),
              _buildItemsTable(invoiceData, font, fontBold,
                  hasCustomTemplate: false),
              pw.SizedBox(height: 20),
              _buildMainFooter(invoiceData, font, fontBold, signature,
                  hasCustomTemplate: false),
            ];
          },
        ),
      );
    }

    return pdf.save();
  }

  pw.Widget _buildTemplateOverlayStack(Map<String, dynamic> data, pw.Font font,
      pw.Font fontBold, pw.ImageProvider? signature, pw.ImageProvider? logo) {
    final items = data['items'] as List<dynamic>? ?? [];

    return pw.Stack(
      children: [
        // 1. COMPANY LOGO (Placed over "YOUR LOGO SLOGAN")
        if (logo != null)
          pw.Positioned(
            left: 45,
            top: 40,
            child:
                pw.Image(logo, width: 120, height: 60, fit: pw.BoxFit.contain),
          ),

        // 2. CUSTOMER INFO (Hides "William L. Clark" info)
        pw.Positioned(
          left: 55,
          top: 228,
          child: pw.Container(
            width: 160,
            height: 50,
            color: PdfColors.white, // Hides the fake background text
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(data['customerName']?.toUpperCase() ?? '',
                    style: pw.TextStyle(font: fontBold, fontSize: 10)),
                if (data['customerDesignation'] != null && data['customerDesignation'].toString().isNotEmpty)
                  pw.Text(data['customerDesignation'],
                      style: pw.TextStyle(font: font, fontSize: 7, color: PdfColors.grey700)),
                pw.SizedBox(height: 2),
                pw.Text(data['customerAddress'] ?? data['customerTitle'] ?? '',
                    style: pw.TextStyle(font: font, fontSize: 8), maxLines: 3),
                if (data['customerGst'] != null)
                  pw.Text('GST: ${data['customerGst']}',
                      style: pw.TextStyle(font: font, fontSize: 7)),
                if (data['customerPhone'] != null && data['customerPhone'].toString().isNotEmpty)
                  pw.Text('Phone: ${data['customerPhone']}',
                      style: pw.TextStyle(font: font, fontSize: 7)),
                if (data['customerEmail'] != null && data['customerEmail'].toString().isNotEmpty)
                  pw.Text('Email: ${data['customerEmail']}',
                      style: pw.TextStyle(font: font, fontSize: 7)),
              ],
            ),
          ),
        ),

        // 3. COMPANY INFO / DETAILS (Hides "Fernando Cruz" area and aligns Invoice Details)
        pw.Positioned(
          right: 35,
          top: 228,
          child: pw.Container(
            width: 140,
            height: 65,
            color: PdfColors.white,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text('No: ${data['invoiceNumber'] ?? ''}',
                    style: pw.TextStyle(font: fontBold, fontSize: 9)),
                pw.Text('Date: ${data['date'] ?? data['invoiceDate'] ?? ''}',
                    style: pw.TextStyle(font: font, fontSize: 8)),
                if (data['invoiceTime'] != null && data['invoiceTime'].toString().isNotEmpty)
                  pw.Text('Time: ${data['invoiceTime']}',
                      style: pw.TextStyle(font: font, fontSize: 8)),
                pw.Text('Supply: ${data['placeOfSupply'] ?? ''}',
                    style: pw.TextStyle(font: font, fontSize: 8),
                    textAlign: pw.TextAlign.right),
              ],
            ),
          ),
        ),

        // 4. ITEMS TABLE (Aligned with lines below the orange header)
        pw.Positioned(
          left: 45,
          right: 45,
          top:
              338, // Moves data rows down to start correctly on the template's lines
          child: pw.Table(
            columnWidths: {
              0: const pw.FixedColumnWidth(25),
              1: const pw.FlexColumnWidth(3),
              2: const pw.FixedColumnWidth(75), // Aligns with PRICE
              3: const pw.FixedColumnWidth(65), // Aligns with 2X
              4: const pw.FixedColumnWidth(75), // Aligns with TOTAL
            },
            children: [
              ...List.generate(items.length, (index) {
                final item = items[index];
                final double price =
                    double.tryParse(item['price'].toString()) ?? 0;
                final int qty = (item['qty'] as num?)?.toInt() ?? 0;
                final calc = TaxCalculation.calculate(
                  price: price,
                  quantity: qty,
                  taxRate: 18.0, // Default for template or extract from item if available
                  taxType: item['taxType']?.toString() ?? 'GST',
                  isInclusive: data['gstMode'] == 'GST Inclusive',
                );

                return pw.TableRow(
                  children: [
                    _tableCellNoBorder((index + 1).toString(), font,
                        height: 26),
                    _tableCellNoBorder(item['name'] ?? '', font,
                        align: pw.Alignment.centerLeft, height: 26),
                    _tableCellNoBorder(price.toStringAsFixed(2), font,
                        height: 26),
                    _tableCellNoBorder(qty.toString(), font, height: 26),
                    _tableCellNoBorder(calc.subtotal.toStringAsFixed(2), font,
                        height: 26),
                  ],
                );
              }),
            ],
          ),
        ),

        // 5. BANK DETAILS (Hides the fake account info in bottom left box)
        pw.Positioned(
          left: 55,
          bottom: 110,
          child: pw.Container(
            width: 120,
            height: 45,
            padding: const pw.EdgeInsets.all(2),
            color: PdfColors.white,
            child: pw.Text(
                data['accountDetails'] ??
                    'Bank: PNB\nA/C: ${data['accountNumber'] ?? ''}',
                style: pw.TextStyle(
                    font: font, fontSize: 7, color: PdfColors.black)),
          ),
        ),

        // 6. CONTACT INFO (Hides the fake email/web in bottom center box)
        pw.Positioned(
          left: 215,
          bottom: 110,
          child: pw.Container(
            width: 100,
            height: 45,
            color: PdfColors.white,
            padding: const pw.EdgeInsets.all(2),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Sales@fixxev.in',
                    style: pw.TextStyle(font: font, fontSize: 7)),
                pw.Text('www.fixxev.in',
                    style: pw.TextStyle(font: font, fontSize: 7)),
              ],
            ),
          ),
        ),

        // 7. SIGNATURE (Placed accurately below the Calculations area)
        if (signature != null)
          pw.Positioned(
            right: 55,
            bottom: 60,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Image(signature,
                    width: 80, height: 30, fit: pw.BoxFit.contain),
                pw.SizedBox(height: 2),
                pw.Text('Authorized Signatory',
                    style: pw.TextStyle(font: fontBold, fontSize: 7)),
              ],
            ),
          ),

        // 8. GRAND TOTAL (Placed perfectly in the bottom right yellow area)
        pw.Positioned(
          right: 50,
          bottom: 116,
          child: pw.Container(
            width: 100,
            height: 48,
            color: PdfColors.white, // Covers fake calculation rows
            alignment: pw.Alignment.centerRight,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text('Subtotal: Rs ${data['subtotal'] ?? '0'}',
                    style: pw.TextStyle(font: font, fontSize: 7)),
                pw.Text(
                    'Tax: Rs ${(double.tryParse(data['totalAmount'].toString()) ?? 0) - (double.tryParse(data['subtotal'].toString()) ?? 0)}',
                    style: pw.TextStyle(font: font, fontSize: 7)),
                pw.SizedBox(height: 2),
                pw.Text('Rs ${data['totalAmount'] ?? '0'}',
                    style: pw.TextStyle(
                        font: fontBold, fontSize: 13, color: PdfColors.black)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  pw.Widget _tableCellNoBorder(String text, pw.Font font,
      {pw.Alignment align = pw.Alignment.center, double height = 25}) {
    return pw.Container(
      height: height,
      alignment: align,
      padding: const pw.EdgeInsets.symmetric(horizontal: 5),
      child: pw.Text(text, style: pw.TextStyle(font: font, fontSize: 8)),
    );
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
                'Fixx Ev Technologies Pvt Ltd',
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
    else if (title.toUpperCase().contains('DELIVERY'))
      displayTitle = 'Delivery Challan';
    else if (title.toUpperCase().contains('BILL'))
      displayTitle = 'Bill Of Supply';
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
      {required String title, bool hasCustomTemplate = false}) {
    final bool isEstimate = title.toUpperCase().contains('ESTIMATE');
    final bool isProforma = title.toUpperCase().contains('PROFORMA');
    final PdfColor headerColor =
        hasCustomTemplate ? templateNavy : PdfColors.white;
    final PdfColor textColor =
        hasCustomTemplate ? PdfColors.white : PdfColors.black;

    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Estimate For
        pw.Expanded(
          flex: 1,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (!hasCustomTemplate)
                pw.Container(
                  padding:
                      const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: pw.BoxDecoration(
                    color: headerColor,
                    borderRadius: hasCustomTemplate
                        ? const pw.BorderRadius.all(pw.Radius.circular(2))
                        : null,
                  ),
                  child: pw.Text(
                    '${isEstimate ? 'Estimate' : isProforma ? 'Proforma' : 'Invoice'} To :',
                    style: pw.TextStyle(
                        font: fontBold, fontSize: 11, color: textColor),
                  ),
                ),
              pw.SizedBox(height: 5),
              pw.Text(
                data['customerName']?.toUpperCase() ?? 'CUSTOMER NAME',
                style: pw.TextStyle(font: fontBold, fontSize: 11),
              ),
              if (data['customerDesignation'] != null && data['customerDesignation'].toString().isNotEmpty)
                pw.Text(
                  data['customerDesignation'],
                  style: pw.TextStyle(font: font, fontSize: 9, color: textGray),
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
              if (data['customerPhone'] != null && data['customerPhone'].toString().isNotEmpty)
                pw.Text(
                  'Phone: ${data['customerPhone']}',
                  style: pw.TextStyle(font: font, fontSize: 10, color: textGray),
                ),
              if (data['customerEmail'] != null && data['customerEmail'].toString().isNotEmpty)
                pw.Text(
                  'Email: ${data['customerEmail']}',
                  style: pw.TextStyle(font: font, fontSize: 10, color: textGray),
                ),
            ],
          ),
        ),
        pw.SizedBox(width: 60),
        // Details
        pw.Expanded(
          flex: 1,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (!hasCustomTemplate)
                pw.Container(
                  padding:
                      const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: pw.BoxDecoration(
                    color: headerColor,
                    borderRadius: hasCustomTemplate
                        ? const pw.BorderRadius.all(pw.Radius.circular(2))
                        : null,
                  ),
                  child: pw.Text(
                    '${isEstimate ? 'Estimate' : isProforma ? 'Proforma' : 'Invoice'} Details :',
                    style: pw.TextStyle(
                        font: fontBold, fontSize: 11, color: textColor),
                  ),
                ),
              pw.SizedBox(height: 5),
              _detailRow(
                  '${isEstimate ? 'Estimate' : isProforma ? 'Proforma' : 'Invoice'} No.:',
                  data['invoiceNumber'] ?? data['invoiceId'] ?? 'N/A',
                  font,
                  fontBold),
              _detailRow(
                  'Date:',
                  data['invoiceDate'] ??
                      data['date'] ??
                      DateFormat('dd-MM-yyyy').format(DateTime.now()),
                  font,
                  fontBold),
              _detailRow(
                  'Time:',
                  data['invoiceTime'] ??
                      DateFormat('hh:mm a').format(DateTime.now()),
                  font,
                  fontBold),
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 2),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Place of Supply:',
                        style: pw.TextStyle(font: font, fontSize: 10)),
                    pw.Text(
                      data['placeOfSupply'] ??
                          data['customerState'] ??
                          'Haryana',
                      style: pw.TextStyle(font: font, fontSize: 10),
                    ),
                  ],
                ),
              ),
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
        mainAxisAlignment: pw.MainAxisAlignment.start,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: pw.TextStyle(font: font, fontSize: 10)),
          pw.SizedBox(width: 4),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(font: font, fontSize: 10),
              textAlign: pw.TextAlign.left,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildItemsTable(
      Map<String, dynamic> data, pw.Font font, pw.Font fontBold,
      {bool hasCustomTemplate = false}) {
    final items = data['items'] as List<dynamic>? ?? [];
    final PdfColor headerColor =
        hasCustomTemplate ? templateYellow : primaryPurple;

    return pw.Table(
      border: hasCustomTemplate
          ? null
          : pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      columnWidths: {
        0: const pw.FixedColumnWidth(25), // #
        1: const pw.FlexColumnWidth(5.5), // Item Name
        2: const pw.FixedColumnWidth(75), // HSN
        3: const pw.FixedColumnWidth(65), // Qty
        4: const pw.FixedColumnWidth(85), // Price
        5: const pw.FixedColumnWidth(100), // Total
      },
      children: [
        // Header
        if (!hasCustomTemplate)
          pw.TableRow(
            decoration: pw.BoxDecoration(color: headerColor),
            children: [
              _tableHeader('#', fontBold),
              _tableHeader('ITEM NAME', fontBold),
              _tableHeader('HSN/ SAC', fontBold),
              _tableHeader('QUANTITY', fontBold),
              _tableHeader('PRICE', fontBold),
              _tableHeader('TOTAL', fontBold),
            ],
          ),
        // Rows
        ...List.generate(items.length, (index) {
          final item = items[index];
          final double price = double.tryParse(item['price'].toString()) ?? 0;
          final int qty =
              (item['qty'] as num? ?? item['quantity'] as num?)?.toInt() ?? 0;
          final double taxRate = double.tryParse(
                  item['taxPercent']?.toString() ??
                      item['taxRate']?.toString() ??
                      '18.0') ??
              18.0;
          final String taxType = item['taxType']?.toString() ?? 'GST';

          final calc = TaxCalculation.calculate(
            price: price,
            quantity: qty,
            taxRate: taxRate,
            taxType: taxType,
            isInclusive: data['gstMode'] == 'GST Inclusive',
          );

          final double amount = calc.subtotal;

          return pw.TableRow(
            decoration: hasCustomTemplate
                ? const pw.BoxDecoration(
                    border: pw.Border(
                        bottom: pw.BorderSide(
                            color: PdfColors.grey200, width: 0.5)))
                : null,
            children: [
              _tableCell((index + 1).toString(), font),
              _tableCell(item['name'] ?? '', font,
                  align: pw.Alignment.centerLeft),
              _tableCell(item['hsn'] ?? '-', font),
              _tableCell(qty.toString(), font),
              _tableCell('Rs ${price.toStringAsFixed(2)}', font),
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
                      0,
                      (prev, i) =>
                          prev +
                          ((i['qty'] as num? ?? i['quantity'] as num?)
                                  ?.toInt() ??
                              0))
                  .toString(),
              fontBold,
            ),
            _tableCell('', font),
            _tableCell(
              'Rs ${items.fold<double>(0, (prev, i) {
                final double p = double.tryParse(i['price']?.toString() ?? '0') ?? 0;
                final int q = (i['qty'] as num? ?? i['quantity'] as num?)?.toInt() ?? 0;
                final double r = double.tryParse(i['taxPercent']?.toString() ?? i['taxRate']?.toString() ?? '18.0') ?? 18.0;
                final String t = i['taxType']?.toString() ?? 'GST';
                
                final c = TaxCalculation.calculate(
                  price: p,
                  quantity: q,
                  taxRate: r,
                  taxType: t,
                  isInclusive: data['gstMode'] == 'GST Inclusive',
                );
                return prev + c.subtotal;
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
      pw.Font fontBold, pw.ImageProvider? signature,
      {bool hasCustomTemplate = false}) {
    double subtotal = 0;
    double cgstTotal = 0;
    double sgstTotal = 0;
    double igstTotal = 0;

    final items = (data['items'] as List<dynamic>?) ??
        (data['customItems'] as List<dynamic>?) ??
        [];
    for (var item in items) {
      final double price =
          double.tryParse(item['price']?.toString() ?? '0') ?? 0;
      final int qty =
          (item['quantity'] as num? ?? item['qty'] as num?)?.toInt() ?? 0;
      final double taxRate = double.tryParse(item['taxPercent']?.toString() ??
              item['taxRate']?.toString() ??
              '18.0') ??
          18.0;
      final String taxType = item['taxType']?.toString() ?? 'GST';

      final calc = TaxCalculation.calculate(
        price: price,
        quantity: qty,
        taxRate: taxRate,
        taxType: taxType,
        isInclusive: data['gstMode'] == 'GST Inclusive',
      );

      subtotal += calc.subtotal;
      cgstTotal += calc.cgstAmount;
      sgstTotal += calc.sgstAmount;
      igstTotal += calc.igstAmount;
    }

    final double discountPercent = double.tryParse(
            data['discountPercentage']?.toString() ??
                data['discountPercent']?.toString() ??
                '0') ??
        0;
    
    final double totalBeforeDiscount = subtotal + cgstTotal + sgstTotal + igstTotal;
    final double discountAmount = totalBeforeDiscount * (discountPercent / 100);
    final double total = totalBeforeDiscount - discountAmount;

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
                  if (hasCustomTemplate) ...[
                    pw.Row(
                      children: [
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              if (!hasCustomTemplate)
                                pw.Container(
                                  padding: const pw.EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: pw.BoxDecoration(
                                      color: templateNavy,
                                      borderRadius: const pw.BorderRadius.all(
                                          pw.Radius.circular(2))),
                                  child: pw.Text('Payment Method :',
                                      style: pw.TextStyle(
                                          font: fontBold,
                                          fontSize: 10,
                                          color: PdfColors.white)),
                                ),
                              pw.SizedBox(height: 5),
                              if (data['accountDetails'] != null &&
                                  data['accountDetails'].toString().isNotEmpty)
                                pw.Text(data['accountDetails'],
                                    style: pw.TextStyle(
                                        font: font,
                                        fontSize: 8,
                                        color: textGray)),
                            ],
                          ),
                        ),
                        pw.SizedBox(width: 20),
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              if (!hasCustomTemplate)
                                pw.Container(
                                  padding: const pw.EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: pw.BoxDecoration(
                                      color: templateNavy,
                                      borderRadius: const pw.BorderRadius.all(
                                          pw.Radius.circular(2))),
                                  child: pw.Text('Contact Info :',
                                      style: pw.TextStyle(
                                          font: fontBold,
                                          fontSize: 10,
                                          color: PdfColors.white)),
                                ),
                              pw.SizedBox(height: 5),
                              pw.Text('Phone: Sales@fixxev.in',
                                  style: pw.TextStyle(
                                      font: font,
                                      fontSize: 8,
                                      color: textGray)),
                              pw.Text('Web: www.fixxev.in',
                                  style: pw.TextStyle(
                                      font: font,
                                      fontSize: 8,
                                      color: textGray)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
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
                  ],
                  pw.SizedBox(height: 15),
                  pw.Text('Terms And Conditions',
                      style: pw.TextStyle(font: fontBold, fontSize: 10)),
                  pw.Text(
                      data['termsAndConditions']?.toString().isNotEmpty == true
                          ? data['termsAndConditions']
                          : 'Thank you for doing business with us.',
                      style: pw.TextStyle(
                          font: font, fontSize: 10, color: textGray)),
                  if (data['notes'] != null &&
                      data['notes'].toString().isNotEmpty) ...[
                    pw.SizedBox(height: 10),
                    pw.Text('Notes',
                        style: pw.TextStyle(font: fontBold, fontSize: 10)),
                    pw.Text(data['notes'].toString(),
                        style: pw.TextStyle(
                            font: font, fontSize: 10, color: textGray)),
                  ],
                ],
              ),
            ),
            // Right Summary Table
            pw.Expanded(
              flex: 2,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Table(
                    columnWidths: {
                      0: const pw.FlexColumnWidth(1),
                      1: const pw.FlexColumnWidth(1),
                    },
                    children: [
                      _summaryRow('Sub Total',
                          'Rs ${subtotal.toStringAsFixed(2)}', fontBold),
                      if (cgstTotal > 0)
                        _summaryRow(
                            'CGST (${((cgstTotal / subtotal) * 100).toStringAsFixed(1)}%)',
                            'Rs ${cgstTotal.toStringAsFixed(2)}',
                            font,
                            labelFont: fontBold),
                      if (sgstTotal > 0)
                        _summaryRow(
                            'SGST (${((sgstTotal / subtotal) * 100).toStringAsFixed(1)}%)',
                            'Rs ${sgstTotal.toStringAsFixed(2)}',
                            font,
                            labelFont: fontBold),
                      if (igstTotal > 0)
                        _summaryRow(
                            'IGST (${((igstTotal / subtotal) * 100).toStringAsFixed(0)}%)',
                            'Rs ${igstTotal.toStringAsFixed(2)}',
                            font,
                            labelFont: fontBold),
                      if (discountPercent > 0)
                        _summaryRow(
                            'Discount (${discountPercent.toStringAsFixed(1)}%)',
                            'Rs ${discountAmount.toStringAsFixed(2)}',
                            font,
                            labelFont: fontBold),
                      pw.TableRow(
                        decoration: pw.BoxDecoration(
                            color: hasCustomTemplate
                                ? PdfColors.white
                                : (hasCustomTemplate
                                    ? templateYellow
                                    : primaryPurple)),
                        children: [
                          _summaryCell('Total Amount', fontBold,
                              color: hasCustomTemplate
                                  ? PdfColors.black
                                  : PdfColors.white),
                          _summaryCell(
                              'Rs ${total.toStringAsFixed(2)}', fontBold,
                              align: pw.Alignment.centerRight,
                              color: hasCustomTemplate
                                  ? PdfColors.black
                                  : PdfColors.white),
                        ],
                      ),
                      _summaryRow(
                          'Due Amount',
                          'Rs ${data['dueAmount']?.toString() ?? total.toStringAsFixed(2)}',
                          font),
                    ],
                  ),
                  pw.SizedBox(height: 30),
                  // Signature Block moved here
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text('For: Fixx Ev Technologies Pvt Ltd',
                          style: pw.TextStyle(font: fontBold, fontSize: 10)),
                      pw.SizedBox(height: 5),
                      if (signature != null)
                        pw.Container(
                          height: 35,
                          width: 100,
                          alignment: pw.Alignment.center,
                          child: pw.Image(signature, fit: pw.BoxFit.contain),
                        )
                      else
                        pw.SizedBox(height: 35),
                      pw.SizedBox(height: 8),
                      pw.Container(
                        width: 130,
                        decoration: const pw.BoxDecoration(
                          border: pw.Border(
                              top: pw.BorderSide(color: PdfColors.grey300)),
                        ),
                        child: pw.Padding(
                          padding: const pw.EdgeInsets.only(top: 2),
                          child: pw.Center(
                            child: pw.Text('Authorized Signatory',
                                style:
                                    pw.TextStyle(font: fontBold, fontSize: 10)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  pw.TableRow _summaryRow(String label, String value, pw.Font font,
      {pw.Font? labelFont}) {
    return pw.TableRow(
      children: [
        _summaryCell(label, labelFont ?? font),
        _summaryCell(value, font, align: pw.Alignment.centerRight),
      ],
    );
  }

  pw.Widget _summaryCell(String text, pw.Font font,
      {pw.Alignment align = pw.Alignment.centerLeft, PdfColor? color}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Container(
        alignment: align,
        child: pw.Text(
          text,
          style: pw.TextStyle(
            font: font,
            fontSize: 10,
            color: color ?? PdfColors.black,
          ),
        ),
      ),
    );
  }

  String _amountToWords(double amount) {
    if (amount.isNaN || amount.isInfinite) return "Rupees Invalid Amount";
    if (amount == 0) return "Rupees Zero Only";

    final bool isNegative = amount < 0;
    final double absAmount = amount.abs();

    final int wholePart = absAmount.floor();
    final int fractionalPart = ((absAmount - wholePart) * 100).round();

    String result = _convertNumberToWords(wholePart);
    result = "Rupees $result";

    if (fractionalPart > 0) {
      result += " and ${_convertNumberToWords(fractionalPart)} Paise";
    }

    return "${isNegative ? "Negative " : ""}$result Only";
  }

  String _convertNumberToWords(int number) {
    if (number == 0) return "Zero";

    final List<String> units = [
      "",
      "One",
      "Two",
      "Three",
      "Four",
      "Five",
      "Six",
      "Seven",
      "Eight",
      "Nine",
      "Ten",
      "Eleven",
      "Twelve",
      "Thirteen",
      "Fourteen",
      "Fifteen",
      "Sixteen",
      "Seventeen",
      "Eighteen",
      "Nineteen"
    ];

    final List<String> tens = [
      "",
      "",
      "Twenty",
      "Thirty",
      "Forty",
      "Fifty",
      "Sixty",
      "Seventy",
      "Eighty",
      "Ninety"
    ];

    String convert(int n) {
      if (n < 20) {
        return units[n];
      } else if (n < 100) {
        return tens[n ~/ 10] + (n % 10 != 0 ? " ${units[n % 10]}" : "");
      } else if (n < 1000) {
        return "${units[n ~/ 100]} Hundred" +
            (n % 100 != 0 ? " and ${convert(n % 100)}" : "");
      } else if (n < 100000) {
        return "${convert(n ~/ 1000)} Thousand" +
            (n % 1000 != 0 ? " ${convert(n % 1000)}" : "");
      } else if (n < 10000000) {
        return "${convert(n ~/ 100000)} Lakh" +
            (n % 100000 != 0 ? " ${convert(n % 100000)}" : "");
      } else {
        return "${convert(n ~/ 10000000)} Crore" +
            (n % 10000000 != 0 ? " ${convert(n % 10000000)}" : "");
      }
    }

    return convert(number);
  }

  pw.Widget _buildChallanInfoSection(
      Map<String, dynamic> data, pw.Font font, pw.Font fontBold) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        // Consignor (Supplier)
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('CONSIGNOR (Supplier Details):',
                  style: pw.TextStyle(
                      font: fontBold, fontSize: 10, color: primaryPurple)),
              pw.Divider(height: 10, thickness: 0.5, color: PdfColors.grey300),
              pw.Text('Fixx Ev Technologies Pvt Ltd',
                  style: pw.TextStyle(font: fontBold, fontSize: 11)),
              pw.Text('704, 7th Floor Palm Court Sector 16, MG Road Gurugram.',
                  style: pw.TextStyle(font: font, fontSize: 9)),
              pw.Text('Phone: 9311081137',
                  style: pw.TextStyle(font: font, fontSize: 9)),
              pw.Text('GSTIN: 06AAGCF6995GIZ7',
                  style: pw.TextStyle(font: fontBold, fontSize: 9)),
            ],
          ),
        ),
        pw.SizedBox(width: 60),
        // Consignee (Recipient)
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('CONSIGNEE (Recipient Details):',
                  style: pw.TextStyle(
                      font: fontBold, fontSize: 10, color: primaryPurple)),
              pw.Divider(height: 10, thickness: 0.5, color: PdfColors.grey300),
              pw.Text(data['customerName'] ?? 'N/A',
                  style: pw.TextStyle(font: fontBold, fontSize: 11)),
              pw.Text(data['customerAddress'] ?? 'N/A',
                  style: pw.TextStyle(font: font, fontSize: 9)),
              pw.Text('State: ${data['placeOfSupply'] ?? ""}',
                  style: pw.TextStyle(font: font, fontSize: 9)),
              if (data['customerGst'] != null)
                pw.Text('GSTIN: ${data['customerGst']}',
                    style: pw.TextStyle(font: fontBold, fontSize: 9)),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _buildLogisticsSection(
      Map<String, dynamic> data, pw.Font font, pw.Font fontBold) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: lightPurple,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
        border: pw.Border.all(color: primaryPurple, width: 0.5),
      ),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _logisticsRow('Challan No:', data['invoiceNumber'] ?? 'N/A',
                    font, fontBold),
                _logisticsRow(
                    'Challan Date:', _formatDate(data['date']), font, fontBold),
              ],
            ),
          ),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _logisticsRow('Vehicle No:', data['vehicleNumber'] ?? 'N/A',
                    font, fontBold),
                _logisticsRow('Purpose:', data['purposeOfMovement'] ?? 'N/A',
                    font, fontBold),
              ],
            ),
          ),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _logisticsRow('Transport Mode:', data['transportMode'] ?? 'N/A',
                    font, fontBold),
                _logisticsRow('Place of Supply:',
                    data['placeOfSupply'] ?? 'N/A', font, fontBold),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _logisticsRow(
      String label, String value, pw.Font font, pw.Font fontBold) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('$label ', style: pw.TextStyle(font: fontBold, fontSize: 8)),
          pw.Expanded(
            child: pw.Text(value, style: pw.TextStyle(font: font, fontSize: 8)),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildChallanItemsTable(
      List<dynamic> items, pw.Font font, pw.Font fontBold) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      columnWidths: {
        0: const pw.FixedColumnWidth(25), // #
        1: const pw.FlexColumnWidth(5.5), // Description
        2: const pw.FixedColumnWidth(75), // HSN
        3: const pw.FixedColumnWidth(65), // Qty
        4: const pw.FixedColumnWidth(85), // Rate
        5: const pw.FixedColumnWidth(100), // Total
      },
      children: [
        // Header
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: primaryPurple),
          children: [
            _tableHeader('#', fontBold),
            _tableHeader('DESCRIPTION OF GOODS', fontBold),
            _tableHeader('HSN/ SAC', fontBold),
            _tableHeader('QUANTITY', fontBold),
            _tableHeader('RATE', fontBold),
            _tableHeader('TOTAL', fontBold),
          ],
        ),
        // Rows
        ...List.generate(items.length, (index) {
          final item = items[index];
          final double price =
              double.tryParse(item['price']?.toString() ?? '0') ?? 0;
          final int qty =
              (item['quantity'] as num? ?? item['qty'] as num?)?.toInt() ?? 0;
          final double total = price * qty;

          return pw.TableRow(
            children: [
              _tableCell((index + 1).toString(), font),
              _tableCell(item['name'] ?? 'N/A', font,
                  align: pw.Alignment.centerLeft),
              _tableCell(item['hsn'] ?? '-', font),
              _tableCell(qty.toString(), font),
              _tableCell('Rs ${price.toStringAsFixed(2)}', font),
              _tableCell('Rs ${total.toStringAsFixed(2)}', font),
            ],
          );
        }),
        // Grand Total Row
        pw.TableRow(
          children: [
            _tableCell('', font),
            _tableCell('Grand Total', fontBold, align: pw.Alignment.centerLeft),
            _tableCell('', font),
            _tableCell(
              items
                  .fold<int>(
                      0,
                      (prev, i) =>
                          prev +
                          ((i['quantity'] as num? ?? i['qty'] as num?)
                                  ?.toInt() ??
                              0))
                  .toString(),
              fontBold,
            ),
            _tableCell('', font),
            _tableCell(
              'Rs ${items.fold<double>(0, (prev, i) {
                final double p =
                    double.tryParse(i['price']?.toString() ?? '0') ?? 0;
                final int q =
                    (i['quantity'] as num? ?? i['qty'] as num?)?.toInt() ?? 0;
                return prev + (p * q);
              }).toStringAsFixed(2)}',
              fontBold,
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildChallanFooter(
      Map<String, dynamic> data, pw.Font font, pw.Font fontBold) {
    final double total =
        double.tryParse(data['totalAmount']?.toString() ?? '0') ?? 0;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              flex: 2,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Amount In Words',
                      style: pw.TextStyle(font: fontBold, fontSize: 10)),
                  pw.Text(_amountToWords(total),
                      style: pw.TextStyle(
                          font: font, fontSize: 10, color: textGray)),
                  pw.SizedBox(height: 15),
                  pw.Text('Notes',
                      style: pw.TextStyle(font: fontBold, fontSize: 10)),
                  pw.Text(
                      data['notes']?.toString().isNotEmpty == true
                          ? data['notes']
                          : 'No special notes.',
                      style: pw.TextStyle(
                          font: font, fontSize: 9, color: textGray)),
                ],
              ),
            ),
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.SizedBox(height: 40),
                  pw.Text('For: Fixx Ev Technologies Pvt Ltd',
                      style: pw.TextStyle(font: fontBold, fontSize: 10)),
                  pw.SizedBox(height: 40),
                  pw.Container(
                      width: 120,
                      decoration: const pw.BoxDecoration(
                          border: pw.Border(
                              top: pw.BorderSide(
                                  color: PdfColors.grey500, width: 0.5)))),
                  pw.Text('Authorized Signatory',
                      style: pw.TextStyle(font: font, fontSize: 9)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatDate(dynamic date) {
    if (date == null) return 'N/A';
    try {
      final d = DateTime.parse(date.toString());
      return DateFormat('dd-MM-yyyy').format(d);
    } catch (_) {
      return date.toString();
    }
  }
}
