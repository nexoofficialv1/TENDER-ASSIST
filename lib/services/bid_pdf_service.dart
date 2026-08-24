import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:public_file_saver/public_file_saver.dart';

class BidPdfService {
  final PublicFileSaver _saver = PublicFileSaver();

  String _safe(String value) => value
      .replaceAll(RegExp(r'[\\/:*?"<>|]+'), '_')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  Future<Uint8List?> _readLocalImage(dynamic value) async {
    final path = value?.toString();
    if (path == null || path.isEmpty) return null;

    final file = File(path);
    if (!await file.exists()) return null;
    return file.readAsBytes();
  }

  Future<pw.Widget> _header(
    Map<String, dynamic> company,
    Map<String, dynamic> branding,
  ) async {
    final letterheadBytes =
        await _readLocalImage(branding['letterhead_path']);

    if (letterheadBytes != null) {
      return pw.Column(
        children: [
          pw.Image(
            pw.MemoryImage(letterheadBytes),
            fit: pw.BoxFit.contain,
            width: 510,
            height: 115,
          ),
          pw.SizedBox(height: 8),
        ],
      );
    }

    final logoBytes = await _readLocalImage(branding['logo_path']);
    final address = company['address'] is Map
        ? (company['address'] as Map)['full_address']?.toString()
        : null;

    return pw.Column(
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            if (logoBytes != null)
              pw.Container(
                width: 56,
                height: 56,
                margin: const pw.EdgeInsets.only(right: 12),
                child: pw.Image(
                  pw.MemoryImage(logoBytes),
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
                    pw.Text(address, style: const pw.TextStyle(fontSize: 9)),
                  pw.Text(
                    [
                      if ((company['pan'] ?? '').toString().isNotEmpty)
                        'PAN: ${company['pan']}',
                      if ((company['gstin'] ?? '').toString().isNotEmpty)
                        'GSTIN: ${company['gstin']}',
                      if ((company['phone'] ?? '').toString().isNotEmpty)
                        'Phone: ${company['phone']}',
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
        pw.SizedBox(height: 6),
      ],
    );
  }

  Future<Map<String, dynamic>> generate({
    required Map<String, dynamic> company,
    required Map<String, dynamic> tender,
    required String documentTitle,
    required String body,
  }) async {
    final branding = company['branding'] is Map
        ? Map<String, dynamic>.from(company['branding'] as Map)
        : <String, dynamic>{};

    final document = pw.Document();
    final header = await _header(company, branding);

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(42, 36, 42, 42),
        header: (_) => header,
        build: (_) => [
          pw.Text(
            documentTitle,
            style: const pw.TextStyle(
              fontSize: 15,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 14),
          ...body
              .split('\n')
              .map(
                (line) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 7),
                  child: pw.Text(
                    line.isEmpty ? ' ' : line,
                    style: const pw.TextStyle(
                      fontSize: 11,
                      lineSpacing: 3,
                    ),
                  ),
                ),
              ),
          pw.SizedBox(height: 25),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text('For ${(company['legal_name'] ?? 'Company')}'),
                pw.SizedBox(height: 22),
                pw.Text('Authorised Signatory'),
              ],
            ),
          ),
        ],
      ),
    );

    final bytes = await document.save();

    final companyName = _safe(
      (company['legal_name'] ?? 'Company').toString(),
    );
    final reference = tender['raw_metadata'] is Map
        ? ((tender['raw_metadata'] as Map)['reference_no'] ?? tender['id'])
            .toString()
        : tender['id'].toString();

    final fileName = '${_safe(documentTitle)}.pdf';
    final subDir =
        'TenderAssist/$companyName/Bid Packs/${_safe(reference)}';

    final saved = await _saver.saveBytes(
      bytes: bytes,
      fileName: fileName,
      mimeType: 'application/pdf',
      subDir: subDir,
    );

    if (saved == null) {
      throw Exception('Could not save generated PDF.');
    }

    return {
      'file_name': saved.fileName,
      'local_uri': saved.uri ?? saved.path,
      'local_path': saved.path,
      'mime_type': 'application/pdf',
      'storage_mode': 'local',
      'generated_at': DateTime.now().toIso8601String(),
    };
  }
}
