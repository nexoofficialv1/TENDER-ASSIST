import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

Future<void> showGeneratedPdfPreview(
  BuildContext context,
  Map<String, dynamic> result, {
  required String title,
}) async {
  final rawBytes = result['bytes'];

  if (rawBytes is! Uint8List || rawBytes.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'PDF was saved, but preview bytes are unavailable. '
          'Please regenerate the document.',
        ),
      ),
    );
    return;
  }

  final fileName =
      result['file_name']?.toString() ?? 'TenderAssist_Document.pdf';

  await Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => GeneratedPdfPreviewScreen(
        title: title,
        bytes: rawBytes,
        fileName: fileName,
      ),
    ),
  );
}

class GeneratedPdfPreviewScreen extends StatelessWidget {
  const GeneratedPdfPreviewScreen({
    super.key,
    required this.title,
    required this.bytes,
    required this.fileName,
  });

  final String title;
  final Uint8List bytes;
  final String fileName;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            color: const Color(0xFFEAF8F5),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  color: Color(0xFF159B82),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Saved to phone: $fileName',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: PdfPreview(
              build: (_) async => bytes,
              pdfFileName: fileName,
              canChangeOrientation: false,
              canChangePageFormat: false,
              allowPrinting: true,
              allowSharing: true,
              canDebug: false,
              maxPageWidth: 720,
              loadingWidget: const Center(
                child: CircularProgressIndicator(),
              ),
              onError: (context, error) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Could not render PDF preview.\n$error',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
