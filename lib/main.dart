import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pawrescue/auth_gate.dart';
import 'package:pawrescue/services.dart' show initFirebase;
import 'package:pawrescue/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await initFirebase();
  runApp(const PawRescueApp());
}

class PawRescueApp extends StatelessWidget {
  const PawRescueApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Paw Rescue',
      debugShowCheckedModeBanner: false,
      theme: PawRescueTheme.light(),
      home: const AuthGate(),
    );
  }
}
