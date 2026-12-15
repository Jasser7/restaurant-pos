import 'package:material_ui/material_ui.dart';

import 'core/theme.dart';
import 'data/store.dart';
import 'ui/screens/login_screen.dart';

class RestaurantPosApp extends StatelessWidget {
  const RestaurantPosApp({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Restaurant POS',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: LoginScreen(store: store),
    );
  }
}
