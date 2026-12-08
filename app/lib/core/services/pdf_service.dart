import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/scan_model.dart';

/// Builds multi-page PDFs with the page image plus an invisible text layer.
///
/// The text layer is what makes the PDF searchable: it is drawn at opacity 0 on
/// top of the image, so copy/search finds the words but nothing extra is visible.
class PdfService {
  const PdfService();

  Future<Uint8List> build(List<ScanModel> scans, {String title = 'Scribbl scan'}) async {
    final document = pw.Document(title: title, producer: 'Scribbl', creator: 'Scribbl');
    for (final scan in scans) {
      final file = File(scan.processedPath);
      if (!await file.exists()) continue;
      final bytes = await file.readAsBytes();
      final image = pw.MemoryImage(bytes);
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (context) => pw.Stack(
            children: [
              pw.Center(
                child: pw.Image(image, fit: pw.BoxFit.contain),
              ),
              if (scan.ocrText.trim().isNotEmpty)
                pw.Positioned(
                  left: 0,
                  top: 0,
                  right: 0,
                  bottom: 0,
                  child: pw.Opacity(
                    opacity: 0,
                    child: pw.Text(
                      scan.ocrText,
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return document.save();
  }
}
