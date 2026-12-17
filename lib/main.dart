import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final List<Map<String, dynamic>> items = [
    {'title': 'المبيعات', 'subtitle': 'اجمالي 142 فاتورة', 'icon': Icons.shopping_cart, 'color': Colors.blue},
    {'title': 'المخازن', 'subtitle': '324 منتج', 'icon': Icons.inventory_2, 'color': Colors.green},
    {'title': 'المشتريات', 'subtitle': '86 طلب', 'icon': Icons.shopping_bag, 'color': Colors.orange},
    {'title': 'الصندوق', 'subtitle': 'الرصيد: 82400', 'icon': Icons.account_balance_wallet, 'color': Colors.purple},
    {'title': 'الحسابات', 'subtitle': '12 عميل نشط', 'icon': Icons.people, 'color': Colors.teal},
    {'title': 'التقارير', 'subtitle': 'عرض الكل', 'icon': Icons.bar_chart, 'color': Colors.red},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            const CircleAvatar(
              backgroundColor: Colors.blue
