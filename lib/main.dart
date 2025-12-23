import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'screens/main_screen.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'IPO Manager',
      theme: ThemeData(primarySwatch: Colors.green),
      home: MainScreen(),
    );
  }
}
