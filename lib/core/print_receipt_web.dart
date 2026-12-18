import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Opens a printable page with the receipt text and asks the browser to print it.
void printReceipt(String text) {
  final html = '<!doctype html><html dir="rtl" lang="ar"><head><meta charset="utf-8">'
      '<title>فاتورة</title>'
      '<style>body{font-family:Tahoma,"Segoe UI",sans-serif;padding:18px;}'
      'pre{font-size:15px;line-height:1.9;white-space:pre-wrap;margin:0;}'
      '@media print{body{padding:0;}}</style></head>'
      '<body><pre>${_escapeHtml(text)}</pre></body></html>';
  final win = web.window.open('', '_blank');
  if (win == null) return;
  win.document.open();
  win.document.write(html.toJS);
  win.document.close();
  win.focus();
  win.print();
}

String _escapeHtml(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');
