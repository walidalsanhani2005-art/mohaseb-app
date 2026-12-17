import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F4F8),
        body: SingleChildScrollView(
          child: Column(
            children: [
              // الهيدر الازرق
              Container(
                padding: const EdgeInsets.only(top: 45, left: 16, right: 16, bottom: 20),
                decoration: const BoxDecoration(
                  color: Color(0xFF1A4B7A),
                  borderRadius: BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.check_box, color: Colors.white, size: 26),
                    ),
                    const SizedBox(width: 10),
                    const Text('دفتري ERP', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    Stack(
                      children: [
                        const Icon(Icons.notifications, color: Colors.white, size: 32),
                        Positioned(
                          top: 0, left: 0,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                            child: const Text('3', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    const CircleAvatar(radius: 22, backgroundColor: Colors.white, child: Icon(Icons.person, color: Color(0xFF1A4B7A), size: 28)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // البحث
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                  child: const TextField(
                    textAlign: TextAlign.right,
                    decoration: InputDecoration(
                      hintText: 'ابحث عن عميل * منتج * مورد',
                      hintStyle: TextStyle(color: Colors.grey),
                      suffixIcon: Icon(Icons.search, color: Colors.grey),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.all(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // الكروت الكبيرة - صف اول
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: const [
                    MainCard(title: 'المشتريات', icon: Icons.inventory, color: Colors.orange),
                    SizedBox(width: 10),
                    MainCard(title: 'المخازن', icon: Icons.store, color: Colors.purple),
                    SizedBox(width: 10),
                    MainCard(title: 'المبيعات', icon: Icons.shopping_cart, color: Colors.blue),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // صف ثاني
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: const [
                    MainCard(title: 'الصندوق', icon: Icons.account_balance_wallet, color: Colors.green),
                    SizedBox(width: 10),
                    MainCard(title: 'الحسابات', icon: Icons.calculate, color: Color(0xFF1A4B7A)),
                    SizedBox(width: 10),
                    Opacity(opacity: 0, child: MainCard(title: '', icon: Icons.add, color: Colors.white)),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              // الاجراءات السريعة
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    SmallAction(title: 'قيد يومي', icon: Icons.receipt, color: Colors.purple),
                    SmallAction(title: 'فاتورة جديدة', icon: Icons.add_circle, color: Colors.blue),
                    SmallAction(title: 'سند قبض', icon: Icons.list_alt, color: Colors.green),
                    SmallAction(title: 'عرض سعر', icon: Icons.description, color: Colors.orange),
                    SmallAction(title: 'كشف حساب', icon: Icons.account_balance, color: Color(0xFF1A4B7A)),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              // الرسم البياني
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('إجمالي المبيعات', style: TextStyle(fontSize: 16, color: Colors.black87)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: Colors.green.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
                            child: const Text('+12.5% ▲', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                      const Text('248,500 ر.س', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF1A4B7A))),
                      const SizedBox(height: 10),
                      const SizedBox(height: 90, width: double.infinity, child: CustomPaint(painter: ChartPainter())),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
        floatingActionButton: Container(
          decoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
          child: IconButton(icon: const Icon(Icons.add, color: Colors.white, size: 30), onPressed: () {}),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        bottomNavigationBar: BottomAppBar(
          shape: const CircularNotchedRectangle(),
          notchMargin: 8,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: const [
              BottomItem(icon: Icons.home, label: 'الرئيسية', active: true),
              BottomItem(icon: Icons.receipt_long, label: 'الفواتير', active: false),
              SizedBox(width: 40),
              BottomItem(icon: Icons.bar_chart, label: 'التقارير', active: false),
              BottomItem(icon: Icons.settings, label: 'الإعدادات', active: false),
            ],
          ),
        ),
      ),
    );
  }
}

class MainCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  const MainCard({super.key, required this.title, required this.icon, required this.color});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 105,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 42),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          ],
        ),
      ),
    );
  }
}

class SmallAction extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  const SmallAction({super.key, required this.title, required this.icon, required this.color});
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 6),
        Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

class BottomItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  const BottomItem({super.key, required this.icon, required this.label, required this.active});
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: active ? Colors.blue : Colors.grey, size: 26),
        Text(label, style: TextStyle(fontSize: 11, color: active ? Colors.blue : Colors.grey)),
      ],
    );
  }
}

class ChartPainter extends CustomPainter {
  const ChartPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF2196F3)..strokeWidth = 3..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    final path = Path();
    path.moveTo(0, size.height * 0.7);
    path.lineTo(size.width * 0.15, size.height * 0.4);
    path.lineTo(size.width * 0.3, size.height * 0.6);
    path.lineTo(size.width * 0.45, size.height * 0.3);
    path.lineTo(size.width * 0.6, size.height * 0.55);
    path.lineTo(size.width * 0.75, size.height * 0.35);
    path.lineTo(size.width * 0.9, size.height * 0.5);
    path.lineTo(size.width, size.height * 0.2);
    canvas.drawPath(path, paint);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
