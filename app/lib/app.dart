import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'viewmodels/settings_viewmodel.dart';
import 'views/home_shell.dart';

class ReelCircleApp extends StatelessWidget {
  const ReelCircleApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<SettingsViewModel>().themeMode;
    return MaterialApp(
      title: 'ReelCircle',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      home: const HomeShell(),
    );
  }
}
