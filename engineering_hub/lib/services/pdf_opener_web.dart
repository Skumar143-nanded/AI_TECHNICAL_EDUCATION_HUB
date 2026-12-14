
import 'dart:html' as html;
import 'dart:typed_data';

Object? openBlankTab() {
  return html.window.open('about:blank', '_blank');
}

void showPdf(Object? tab, Uint8List bytes) {
  final blob = html.Blob([bytes], 'application/pdf');
  final blobUrl = html.Url.createObjectUrlFromBlob(blob);

  if (tab is html.WindowBase) {
    tab.location.href = blobUrl;
  } else {
    html.window.open(blobUrl, '_blank');
  }
}
