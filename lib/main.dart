import 'package:flutter/material.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        fontFamily: 'Cairo',
      ),
      home: HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;

  // بيانات الأقسام
  final List<Map<String, dynamic>> items = [
    {'title': 'المبيعات', 'subtitle': 'إجمالي 142 فاتورة', 'icon': Icons.shopping_cart, 'color': Colors.blue},
    {'title': 'المخازن', 'subtitle': '324 منتج', 'icon': Icons.inventory_2, 'color': Colors.green},
    {'title': 'المشتريات', 'subtitle': '86 طلب', 'icon': Icons.shopping_bag, 'color': Colors.orange},
    {'title': 'الصندوق', 'subtitle': 'الرصيد: 82,400', 'icon': Icons.account_balance_wallet, 'color': Colors.purple},
    {'title': 'الحسابات', 'subtitle': '12 عميل نشط', 'icon': Icons.people, 'color': Colors.teal},
    {'title': 'التقارير', 'subtitle': 'عرض الكل', 'icon': Icons.bar_chart, 'color': Colors.red},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF6F8FB),

      // الشريط العلوي
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.blue,
              child: Icon(Icons.store, color: Colors.white),
            ),
            SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('د
