import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

Object? openBlankTab() {
  return web.window.open('about:blank', '_blank');
}

void showPdf(Object? tab, Uint8List bytes) {
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: 'application/pdf'),
  );

  final blobUrl = web.URL.createObjectURL(blob);

  if (tab != null) {
    (tab as web.Window).location.href = blobUrl;
  } else {
    web.window.open(blobUrl, '_blank');
  }
}
