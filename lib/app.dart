import 'package:flutter/material.dart';

import 'screens/permission_gate.dart';
import 'theme/app_theme.dart';

class PhotoSweepApp extends StatelessWidget {
  const PhotoSweepApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Photo Sweep',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const PermissionGate(),
    );
  }
}
