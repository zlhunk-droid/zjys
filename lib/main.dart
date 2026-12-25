import 'package:flutter/material.dart';
import 'pages/home_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ZejinApp());
}

class ZejinApp extends StatelessWidget {
  const ZejinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '泽锦艺术',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E5EFF)),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}
