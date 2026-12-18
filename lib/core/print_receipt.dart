/// Opens the browser print dialog with the receipt as plain text.
///
/// The web implementation lives in `print_receipt_web.dart`; everywhere else
/// (tests, other platforms) this resolves to a no-op so the app still compiles.
library;

export 'print_receipt_stub.dart' if (dart.library.js_interop) 'print_receipt_web.dart';
