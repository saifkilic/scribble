import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';

import 'app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // GetStorage backs settings, XP and the onboarding flag. It must be ready
  // before the first frame so the app opens straight into the right screen.
  await GetStorage.init();
  runApp(const ScribblApp());
}
