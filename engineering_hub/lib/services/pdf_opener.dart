
import 'dart:typed_data';

import 'pdf_opener_stub.dart'
    if (dart.library.js_interop) 'pdf_opener_web.dart' as platform;

class PdfOpener {
  static Object? openBlankTab() {
    return platform.openBlankTab();
  }

  static void showPdf(Object? tab, Uint8List bytes) {
    platform.showPdf(tab, bytes);
  }
}
