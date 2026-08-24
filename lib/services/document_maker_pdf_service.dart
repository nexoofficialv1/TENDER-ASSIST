import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:public_file_saver/public_file_saver.dart';

class InvoiceItemData {
  const InvoiceItemData({
    required this.description,
    required this.quantity,
    required this.rate,
    required this.gstPercent,
  });

  final String description;
  final double quantity;
  final double rate;
  final double gstPercent;

  double get taxable => quantity * rate;
  double get gstAmount => taxable * gstPercent / 100;
  double get total => taxable + gstAmount;
}

class DocumentMakerPdfService {
  final PublicFileSaver _saver = PublicFileSaver();

  String _safe(String value) => value
      .replaceAll(RegExp(r'[\\/:*?"<>|]+'), '_')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  Future<Uint8List?> _readImage(dynamic value) async {
    final path = value?.toString();
    if (path == null || path.isEmpty) return null;
    final file = File(path);
    if (!await file.exists()) return null;
    return file.readAsBytes();
  }

  Future<pw.Widget> _header(Map<String, dynamic> company) async {
    final branding = company['branding'] is Map
        ? Map<String, dynamic>.from(company['branding'] as Map)
        : <String, dynamic>{};

    final letterhead = await _readImage(branding['letterhead_path']);
    if (letterhead != null) {
      return pw.Column(
        children: [
          pw.Image(
            pw.MemoryImage(letterhead),
            width: 510,
            height: 115,
            fit: pw.BoxFit.contain,
          ),
          pw.SizedBox(height: 7),
        ],
      );
    }

    final logo = await _readImage(branding['logo_path']);
    final address = company['address'] is Map
        ? (company['address'] as Map)['full_address']?.toString()
        : null;

    return pw.Column(
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            if (logo != null)
              pw.Container(
                width: 55,
                height: 55,
                margin: const pw.EdgeInsets.only(right: 12),
                child: pw.Image(
                  pw.MemoryImage(logo),
                  fit: pw.BoxFit.contain,
                ),
              ),
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    (company['legal_name'] ?? 'Company').toString(),
                    style: const pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  if (address != null && address.isNotEmpty)
                    pw.Text(
                      address,
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  pw.Text(
                    [
                      if ((company['gstin'] ?? '').toString().isNotEmpty)
                        'GSTIN: ${company['gstin']}',
                      if ((company['pan'] ?? '').toString().isNotEmpty)
                        'PAN: ${company['pan']}',
                      if ((company['phone'] ?? '').toString().isNotEmpty)
                        'Phone: ${company['phone']}',
                      if ((company['email'] ?? '').toString().isNotEmpty)
                        'Email: ${company['email']}',
                    ].join('  |  '),
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ],
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Divider(),
        pw.SizedBox(height: 5),
      ],
    );
  }

  Future<Map<String, dynamic>> _save({
    required Map<String, dynamic> company,
    required Uint8List bytes,
    required String category,
    required String fileName,
  }) async {
    final companyName =
        _safe((company['legal_name'] ?? 'Company').toString());

    final saved = await _saver.saveBytes(
      bytes: bytes,
      fileName: '${_safe(fileName)}.pdf',
      mimeType: 'application/pdf',
      subDir:
          'TenderAssist/$companyName/Document Maker/${_safe(category)}',
    );

    if (saved == null || !saved.isSuccess) {
      throw Exception('Could not save PDF to phone.');
    }

    return {
      'file_name': saved.fileName,
      'local_uri': saved.uri ?? saved.path,
      'local_path': saved.path,
      'bytes': bytes,
    };
  }

  Future<Map<String, dynamic>> generateLetter({
    required Map<String, dynamic> company,
    required String category,
    required String documentTitle,
    required String body,
    String? to,
    String? subject,
    String? reference,
    String? place,
  }) async {
    final header = await _header(company);
    final document = pw.Document();

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(42, 34, 42, 42),
        header: (_) => header,
        build: (_) => [
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              'Date: ${DateFormat('dd MMM yyyy').format(DateTime.now())}',
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),
          if (place != null && place.trim().isNotEmpty)
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Text(
                'Place: ${place.trim()}',
                style: const pw.TextStyle(fontSize: 10),
              ),
            ),
          pw.SizedBox(height: 12),
          if (to != null && to.trim().isNotEmpty) ...[
            pw.Text(
              'To,',
              style: const pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.Text(to.trim()),
            pw.SizedBox(height: 10),
          ],
          if (reference != null && reference.trim().isNotEmpty)
            pw.Text(
              'Reference: ${reference.trim()}',
              style: const pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          if (subject != null && subject.trim().isNotEmpty) ...[
            pw.SizedBox(height: 7),
            pw.Text(
              'Subject: ${subject.trim()}',
              style: const pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
          pw.SizedBox(height: 14),
          pw.Center(
            child: pw.Text(
              documentTitle,
              style: const pw.TextStyle(
                fontSize: 15,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.SizedBox(height: 14),
          ...body.split('\n').map(
                (line) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 7),
                  child: pw.Text(
                    line.isEmpty ? ' ' : line,
                    textAlign: pw.TextAlign.justify,
                    style: const pw.TextStyle(
                      fontSize: 11,
                      lineSpacing: 3,
                    ),
                  ),
                ),
              ),
          pw.SizedBox(height: 26),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'For ${company['legal_name'] ?? 'Company'}',
                  style: const pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 24),
                pw.Text('Authorised Signatory'),
              ],
            ),
          ),
        ],
      ),
    );

    final bytes = await document.save();
    return _save(
      company: company,
      bytes: bytes,
      category: category,
      fileName:
          '${documentTitle}_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}',
    );
  }

  Future<Map<String, dynamic>> generateInvoice({
    required Map<String, dynamic> company,
    required String invoiceNo,
    required DateTime invoiceDate,
    required String billedTo,
    required String billingAddress,
    required List<InvoiceItemData> items,
    String? purchaseOrderNo,
    String? notes,
  }) async {
    final header = await _header(company);
    final document = pw.Document();

    final taxable =
        items.fold<double>(0, (sum, item) => sum + item.taxable);
    final gst =
        items.fold<double>(0, (sum, item) => sum + item.gstAmount);
    final grandTotal = taxable + gst;

    String money(double value) => NumberFormat.currency(
          locale: 'en_IN',
          symbol: 'Rs. ',
          decimalDigits: 2,
        ).format(value);

    pw.Widget cell(
      String text, {
      bool bold = false,
      pw.Alignment alignment = pw.Alignment.centerLeft,
    }) =>
        pw.Container(
          padding: const pw.EdgeInsets.all(5),
          alignment: alignment,
          child: pw.Text(
            text,
            style: bold
                ? const pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                  )
                : const pw.TextStyle(fontSize: 8.5),
          ),
        );

    pw.TableRow row(
      List<String> values, {
      bool headerRow = false,
    }) =>
        pw.TableRow(
          decoration: headerRow
              ? const pw.BoxDecoration(color: PdfColors.grey200)
              : null,
          children: [
            cell(values[0], bold: headerRow),
            cell(values[1], bold: headerRow),
            cell(values[2], bold: headerRow),
            cell(values[3], bold: headerRow),
            cell(values[4], bold: headerRow),
            cell(values[5], bold: headerRow),
            cell(values[6], bold: headerRow),
          ],
        );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(36, 32, 36, 40),
        header: (_) => header,
        build: (_) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'TAX INVOICE',
                style: const pw.TextStyle(
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Invoice No: $invoiceNo',
                    style: const pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'Date: ${DateFormat('dd MMM yyyy').format(invoiceDate)}',
                  ),
                  if (purchaseOrderNo != null &&
                      purchaseOrderNo.trim().isNotEmpty)
                    pw.Text('PO / Reference: ${purchaseOrderNo.trim()}'),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey400),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Billed To',
                  style: const pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(billedTo),
                if (billingAddress.trim().isNotEmpty)
                  pw.Text(billingAddress.trim()),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Table(
            border: pw.TableBorder.all(
              color: PdfColors.grey400,
              width: .5,
            ),
            columnWidths: const {
              0: pw.FlexColumnWidth(2.5),
              1: pw.FlexColumnWidth(.7),
              2: pw.FlexColumnWidth(1),
              3: pw.FlexColumnWidth(1.1),
              4: pw.FlexColumnWidth(.7),
              5: pw.FlexColumnWidth(1),
              6: pw.FlexColumnWidth(1.1),
            },
            children: [
              row(
                const [
                  'Description',
                  'Qty',
                  'Rate',
                  'Taxable',
                  'GST %',
                  'GST',
                  'Total',
                ],
                headerRow: true,
              ),
              ...items.map(
                (item) => row([
                  item.description,
                  item.quantity.toStringAsFixed(2),
                  money(item.rate),
                  money(item.taxable),
                  item.gstPercent.toStringAsFixed(2),
                  money(item.gstAmount),
                  money(item.total),
                ]),
              ),
            ],
          ),
          pw.SizedBox(height: 14),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.SizedBox(
              width: 230,
              child: pw.Column(
                children: [
                  _totalRow('Taxable Amount', money(taxable)),
                  _totalRow('GST', money(gst)),
                  pw.Divider(),
                  _totalRow(
                    'Grand Total',
                    money(grandTotal),
                    bold: true,
                  ),
                ],
              ),
            ),
          ),
          if (notes != null && notes.trim().isNotEmpty) ...[
            pw.SizedBox(height: 18),
            pw.Text(
              'Notes / Payment Terms',
              style: const pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.Text(notes.trim()),
          ],
          pw.SizedBox(height: 25),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'For ${company['legal_name'] ?? 'Company'}',
                  style: const pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 25),
                pw.Text('Authorised Signatory'),
              ],
            ),
          ),
        ],
      ),
    );

    final bytes = await document.save();
    return _save(
      company: company,
      bytes: bytes,
      category: 'Invoices',
      fileName: 'Invoice_${_safe(invoiceNo)}',
    );
  }

  pw.Widget _totalRow(
    String label,
    String value, {
    bool bold = false,
  }) {
    final style = bold
        ? const pw.TextStyle(fontWeight: pw.FontWeight.bold)
        : const pw.TextStyle();

    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: style),
          pw.Text(value, style: style),
        ],
      ),
    );
  }
}