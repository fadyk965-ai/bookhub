import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/demo/demo_preview_app.dart';
import 'core/app/appdart/app.dart';

const _isDemoMode = bool.fromEnvironment('BOOKHUB_DEMO');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    _isDemoMode
        ? const DemoPreviewApp()
        : const ProviderScope(child: BookHubApp()),
  );
}
