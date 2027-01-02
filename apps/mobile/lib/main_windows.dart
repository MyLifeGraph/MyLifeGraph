import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'core/widgets/app_backdrop.dart';
import 'features/focus_protection/application/windows_blocking.dart';
import 'features/focus_protection/presentation/pages/windows_blocking_page.dart';
import 'main.dart' as guest;

// Only the packaged, offline WebView can enter this device-only surface.
// It needs neither a guest onboarding nor access to the signed-in profile.
Future<void> main() async {
  if (!windowsBlockingAvailable || Uri.base.fragment != '/device-blocking') {
    return guest.main();
  }
  runApp(
    ProviderScope(
      child: MaterialApp(
        title: 'App blocking',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.liquidGlass,
        home: const Scaffold(
          body: AppBackdrop(child: WindowsBlockingPage(standalone: true)),
        ),
      ),
    ),
  );
}
