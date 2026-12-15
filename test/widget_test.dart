import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_pos/app.dart';
import 'package:restaurant_pos/data/storage.dart';
import 'package:restaurant_pos/data/store.dart';

void useLargeWindow(WidgetTester tester) {
  tester.view.physicalSize = const Size(1400, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Future<AppStore> buildStore() async {
  final store = AppStore(storage: MemoryStorage());
  await store.load();
  return store;
}

void main() {
  testWidgets('starts on the role screen', (tester) async {
    useLargeWindow(tester);
    final store = await buildStore();
    await tester.pumpWidget(RestaurantPosApp(store: store));
    await tester.pumpAndSettle();

    expect(find.text('دخول كاشير'), findsOneWidget);
    expect(find.text('دخول مدير (PIN)'), findsOneWidget);
    expect(find.text('مطعمي'), findsOneWidget);
  });

  testWidgets('manager PIN is checked before the till opens', (tester) async {
    useLargeWindow(tester);
    final store = await buildStore();
    await tester.pumpWidget(RestaurantPosApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('دخول مدير (PIN)'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, '0000');
    await tester.tap(find.widgetWithText(FilledButton, 'دخول'));
    await tester.pumpAndSettle();
    expect(find.text('الرقم غلط، جرب تاني'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '2468');
    await tester.tap(find.widgetWithText(FilledButton, 'دخول'));
    await tester.pumpAndSettle();

    expect(find.text('الطلب'), findsOneWidget);
    expect(find.text('الإدارة'), findsOneWidget);
  });

  testWidgets('a cashier can add an item and see the total', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    useLargeWindow(tester);
    final store = await buildStore();
    await tester.pumpWidget(RestaurantPosApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('دخول كاشير'));
    await tester.pumpAndSettle();

    expect(find.text('السلة فاضية'), findsOneWidget);

    await tester.tap(find.text('كباب مشوي').first);
    await tester.pumpAndSettle();

    expect(find.text('السلة فاضية'), findsNothing);
    expect(find.textContaining('تحصيل'), findsOneWidget);
    expect(store.orders, isEmpty, reason: 'the cart is not an order until it is paid');
  });
}
