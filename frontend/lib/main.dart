import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'package:provider/provider.dart';
import 'providers/dashboard_provider.dart';

void main() {
  runApp(
    ChangeNotifierProvider(create: (_) => DashboardProvider(), child: MyApp()),
  );
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Agency CRM',
      debugShowCheckedModeBanner: false,
      home: LoginScreen(),
    );
  }
}
