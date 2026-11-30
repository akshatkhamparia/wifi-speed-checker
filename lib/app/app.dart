import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'routes/app_pages.dart';
import 'routes/app_routes.dart';
import 'theme/app_theme.dart';

class WifiIndiaApp extends StatelessWidget {
  const WifiIndiaApp({super.key, this.useGoogleFonts = true});

  final bool useGoogleFonts;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'WiFi India',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(useGoogleFonts: useGoogleFonts),
      themeMode: ThemeMode.light,
      initialRoute: Routes.shell,
      getPages: AppPages.pages,
      defaultTransition: Transition.cupertino,
    );
  }
}
