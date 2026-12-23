import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme/app_theme.dart';
import 'features/splash/splash_page.dart';
import 'shared/widgets/floating_menu.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const KweedJobOrderApp());
}

class KweedJobOrderApp extends StatelessWidget {
  const KweedJobOrderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Job Order',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      navigatorKey: appNavigatorKey,
      navigatorObservers: [floatingMenuObserver],
      // Tombol melayang berada di atas semua halaman.
      builder: (context, child) => FloatingMenu(child: child!),
      home: const SplashPage(),
    );
  }
}