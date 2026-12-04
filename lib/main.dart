import 'package:flutter/material.dart';

void main() {
  runApp(const DaftariApp());
}

class DaftariApp extends StatelessWidget {
  const DaftariApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        return Directionality(textDirection: TextDirection.rtl, child: child!);
      },
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('دفتري ERP'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: Center(
        child: ElevatedButton(
          onPressed: () {
            Navigator.push(context, MaterialPageRoute(builder: (context) => const SalesPage()));
          },
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0B6FE0), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20)),
          child: const Text('المبيعات', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}

// ===== صفحة المبيعات - فيها الخانات =====
class SalesPage extends StatefulWidget {
  const SalesPage({super.key});
  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  // الخانات
  final customerController = TextEditingController();
  final itemController = TextEditingController();
  final qtyController = TextEditingController();
  final priceController = TextEditingController();

  double total = 0; // الإجمالي
  List<String> salesList = []; // قائمة المبيعات المحفوظة

  // دالة تحسب الإجمالي
  void calcTotal() {
    double qty = double.tryParse(qtyController.text) ?? 0;
    double price = double.tryParse(priceController.text) ?? 0;
    setState(() {
      total = qty * price;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المبيعات'), backgroundColor: const Color(0xFF0B6FE0), foregroundColor: Colors.white),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // 1 - اسم العميل
            _myField(customerController, 'اسم العميل', Icons.person, 'مثال: شركة النور'),
            const SizedBox(height: 12),

            // 2 - اسم الصنف
            _myField(itemController, 'اسم الصنف', Icons.inventory, 'مثال: سكر - رز - ز
