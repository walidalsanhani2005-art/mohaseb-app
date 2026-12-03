import 'package:flutter/material.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: شاشة_الشراء(),
    );
  }
}

class شاشة_الشراء extends StatefulWidget {
  @override
  _شاشة_الشراءState createState() => _شاشة_الشراءState();
}

class _شاشة_الشراءState extends State<شاشة_الشراء> {
  // الكنترولر حق الخانات
  TextEditingController المورد = TextEditingController();
  TextEditingController رقم_الفاتورة = TextEditingController(text: '3');
  TextEditingController ملاحظات = TextEditingController();
  TextEditingController اسم_الصنف = TextEditingController();
  TextEditingController الكمية = TextEditingController();
  TextEditingController السعر = TextEditingController();

  // الجدول
  List<Map<String, String>> الجدول = [];

  // دالة حساب الاجمالي الكلي
  double الاجمالي_الكلي() {
    double المجموع = 0;
    for (var صنف in الجدول) {
      المجموع += double.parse(صنف['الاجمالي']!);
    }
    return المجموع;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('شراء آجل'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            // --- المورد ---
            TextField(
              controller: المورد,
              decoration: InputDecoration(
                labelText: 'المورد',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 10),

            // --- رقم الفاتورة ---
            TextField(
              controller: رقم_الفاتورة,
              decoration: InputDecoration(
                labelText: 'رقم',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 10),

            // --- ملاحظات ---
            TextField(
              controller: ملاحظات,
              decoration: InputDecoration(
                labelText: 'ملاحظات',
