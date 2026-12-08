import 'dart:io';

import 'package:flutter/foundation.dart';

/// On-device text recognition boundary.
///
/// The production implementation wraps Google ML Kit (`google_mlkit_text_recognition`),
/// which is Android/iOS only. It is not wired yet because this machine has no
/// Android SDK; the app must still build and run, so the default implementation
/// reports "unavailable" instead of pretending to return text.
abstract interface class OcrService {
  bool get isAvailable;

  /// Recognised text for [imagePath], or an empty string when unavailable.
  Future<String> recognize(String imagePath);
}

/// Used until the ML Kit plugin is added. Never fakes output: a scan with no OCR
/// shows an empty Text tab and the PDF omits the invisible text layer.
class UnavailableOcrService implements OcrService {
  const UnavailableOcrService();

  @override
  bool get isAvailable => false;

  @override
  Future<String> recognize(String imagePath) async {
    if (!File(imagePath).existsSync()) {
      debugPrint('OCR skipped: file missing at $imagePath');
    }
    return '';
  }
}
