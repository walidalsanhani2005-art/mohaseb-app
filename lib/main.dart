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
      title: 'دفتري',
      theme: ThemeData(fontFamily: 'Cairo', useMaterial3: true),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FB),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 90),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 10),
              const Center(
                child: Text('📖 دفتري',
                    style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0B3B6E))),
              ),
              // الترحيب
              Container(
                margin: const EdgeInsets.all(15),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFF8FD0C5), Color(0xFFE8F5F2)]),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('👋 مرحباً، أحمد',
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text('اليوم، الأربعاء 16 أكتوبر 2024',
                        style: TextStyle(color: Colors.black54)),
                  ],
                ),
              ),

              // الأزرار الصغيرة
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 5),
                child: Text('✨ الإجراءات السريعة',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0B3B6E))),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.4,
                  children: [
                    _quickBtn(context, '💸', 'سند صرف', const SarfPage(title: 'سند صرف')),
                    _quickBtn(context, '💵', 'سند قبض', const SarfPage(title: 'سند قبض')),
                    _quickBtn(context, '🧾', 'فاتورة جديدة', const FatooraPage()),
                    _quickBtn(context, '📋', 'كشف حساب', const SimplePage(title: 'كشف حساب')),
                    _quickBtn(context, '📝', 'مصروفات جديدة', const SimplePage(title: 'مصروفات جديدة')),
                    _quickBtn(context, '💰', 'عرض سعر', const SimplePage(title: 'عرض سعر')),
                  ],
                ),
              ),

              // الأزرار الكبيرة
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 20, 20, 5),
                child: Text('الرئيسية',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0B3B6E))),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.95,
                  children: [
                    _bigBtn(context, '🛒', 'المبيعات', const Color(0xFF3BB873), const SalesPage()),
                    _bigBtn(context, '📦', 'المشتريات', const Color(0xFF2A6FD4), const SimplePage(title: 'المشتريات')),
                    _bigBtn(context, '👛', 'الصندوق', const Color(0xFF2AA79B), const BoxPage()),
                    _bigBtn(context, '🏬', 'المخازن', const Color(0xFF2A6FD4), const StorePage()),
                    _bigBtn(context, '🧮', 'الحسابات', const Color(0xFF3BB873), const SimplePage(title: 'الحسابات')),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: 0,
        selectedItemColor: const Color(0xFF3BB873),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'الرئيسية'),
          BottomNavigationBarItem(icon: Icon(Icons.swap_horiz), label: 'الحركات'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'التقارير'),
          BottomNavigationBarItem(icon: Icon(Icons.notifications), label: 'الإشعارات'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'الإعدادات'),
        ],
      ),
    );
  }

  Widget _quickBtn(BuildContext context, String emoji, String label, Widget page) {
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
      child: Container(
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0B3B6E),
                    fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _bigBtn(BuildContext context, String emoji, String label, Color color, Widget page) {
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
      child: Container(
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 32)),
            const SizedBox(height: 8),
            Text(label,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16)),
          ],
        ),
      ),
    );
  }
}

// ============ صفحة المبيعات ============
class SalesPage extends StatelessWidget {
  const SalesPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('🛒 المبيعات')),
      body: ListView(
        padding: const EdgeInsets.all(15),
        children: [
          TextField(decoration: InputDecoration(hintText: '🔍 بحث عن عميل أو فاتورة...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)))),
          const SizedBox(height: 12),
          _card('مبيعات اليوم: 5,200 ر.س\nإجمالي الشهر: 48,750 ر.س\nعدد الفواتير: 27 فاتورة'),
          _invoiceRow('فاتورة 1021 - محمد علي', '2500 ر.س - مدفوعة ✅'),
          _invoiceRow('فاتورة 1020 - أحمد', '1800 ر.س - آجلة ⏳'),
          _invoiceRow('فاتورة 1019 - محل النور', '3200 ر.س - مدفوعة ✅'),
          const SizedBox(height: 15),
          ElevatedButton(onPressed: () {}, child: const Text('+ فاتورة جديدة')),
        ],
      ),
    );
  }
}

// ============ صفحة الصندوق ============
class BoxPage extends StatelessWidget {
  const BoxPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('👛 الصندوق')),
      body: ListView(
        padding: const EdgeInsets.all(15),
        children: [
          _card('رصيد الصندوق الحالي\n12,700 ر.س', center: true),
          _card('المقبوض اليوم: 5,700 ر.س\nالمدفوع اليوم: 1,500 ر.س\nالصافي: 4,200 ر.س'),
          _invoiceRow('قبض من محمد علي', '+2,500'),
          _invoiceRow('صرف إيجار محل', '-1,500'),
          _invoiceRow('قبض فاتورة 1021', '+3,200'),
        ],
      ),
    );
  }
}

// ============ صفحة المخازن ============
class StorePage extends StatelessWidget {
  const StorePage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('🏬 المخازن')),
      body: ListView(
        padding: const EdgeInsets.all(15),
        children: [
          TextField(decoration: InputDecoration(hintText: '🔍 بحث عن صنف...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)))),
          const SizedBox(height: 12),
          _card('إجمالي الأصناف: 128 صنف\nقيمة المخزون: 34,520 ر.س\nأصناف ناقصة: 3 أصناف ⚠️'),
          _invoiceRow('رز بسمتي 10 كيلو - 45 حبة', '120 ر.س - متوفر ✅'),
          _invoiceRow('زيت طبخ 5 لتر - 12 حبة', '85 ر.س - ناقص 🔴'),
          _invoiceRow('سكر 5 كيلو - 60 حبة', '40 ر.س - متوفر ✅'),
        ],
      ),
    );
  }
}

// ============ صفحة سند / فاتورة ============
class SarfPage extends StatelessWidget {
  final String title;
  const SarfPage({super.key, required this.title});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          children: [
            const TextField(decoration: InputDecoration(labelText: 'المبلغ', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            const TextField(decoration: InputDecoration(labelText: 'البيان / العميل', border: OutlineInputBorder())),
            const SizedBox(height: 20),
            SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () {}, child: const Text('حفظ السند'))),
          ],
        ),
      ),
    );
  }
}

class FatooraPage extends StatelessWidget {
  const FatooraPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('🧾 فاتورة جديدة')),
      body: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          children: [
            const TextField(decoration: InputDecoration(labelText: 'اسم العميل', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            const TextField(decoration: InputDecoration(labelText: 'الصنف', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            const TextField(decoration: InputDecoration(labelText: 'السعر', border: OutlineInputBorder())),
            const SizedBox(height: 20),
            SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () {}, child: const Text('إصدار الفاتورة'))),
          ],
        ),
      ),
    );
  }
}

class SimplePage extends StatelessWidget {
  final String title;
  const SimplePage({super.key, required this.title});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text('صفحة $title', style: const TextStyle(fontSize: 22))),
    );
  }
}

Widget _card(String text, {bool center = false}) {
  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
    child: Text(text, textAlign: center ? TextAlign.center : TextAlign.start, style: const TextStyle(fontSize: 16, height: 1.6)),
  );
}

Widget _invoiceRow(String title, String subtitle) {
  return Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [Expanded(child: Text(title)), Text(subtitle, style: const TextStyle(fontWeight: FontWeight.bold))],
    ),
  );
}
