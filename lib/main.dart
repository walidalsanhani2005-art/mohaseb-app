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
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF1F4F8),
        useMaterial3: true,
      ),
      home: const HomePage(),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        );
      },
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int currentIndex = 0;

  void _openPage(Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F4F8),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // الهيدر بنفس تصميم الصورة
            Container(
              padding: const EdgeInsets.fromLTRB(16, 48, 16, 22),
              decoration: const BoxDecoration(
                color: Color(0xFF0B3B6E),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.check_box, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'دفتري ERP',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _openPage(const NotificationsPage()),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Icon(Icons.notifications, color: Colors.white, size: 28),
                          Positioned(
                            right: -2,
                            top: -2,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: Color(0xFFEF4444),
                                shape: BoxShape.circle,
                              ),
                              child: const Text(
                                '3',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  height: 1,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => _openPage(const ProfilePage()),
                    child: const CircleAvatar(
                      radius: 21,
                      backgroundColor: Colors.white,
                      child: Icon(Icons.person, color: Color(0xFF0B3B6E), size: 26),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // شريط البحث
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: TextField(
                  textInputAction: TextInputAction.search,
                  onSubmitted: (value) {
                    final q = value.trim();
                    if (q.isNotEmpty) {
                      _openPage(SearchResultsPage(query: q));
                    }
                  },
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: 'ابحث عن عميل - منتج - مورد',
                    hintStyle: TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                    prefixIcon: Icon(Icons.search, color: Color(0xFF9CA3AF)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // الصف الأول - 3 كروت
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _bigButton(
                    'المشتريات',
                    Icons.inventory_2_rounded,
                    const Color(0xFFF59E0B),
                    onTap: () => _openPage(const PurchasesPage()),
                  ),
                  const SizedBox(width: 12),
                  _bigButton(
                    'المخازن',
                    Icons.warehouse_rounded,
                    const Color(0xFF7C3AED),
                    onTap: () => _openPage(const WarehousesPage()),
                  ),
                  const SizedBox(width: 12),
                  _bigButton(
                    'المبيعات',
                    Icons.shopping_cart_rounded,
                    const Color(0xFF0B6FE0),
                    onTap: () => _openPage(const SalesPage()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // الصف الثاني - كرتين
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _bigButton(
                    'الصندوق',
                    Icons.account_balance_wallet_rounded,
                    const Color(0xFF16A34A),
                    onTap: () => _openPage(const CashboxPage()),
                  ),
                  const SizedBox(width: 12),
                  _bigButton(
                    'الحسابات',
                    Icons.calculate_rounded,
                    const Color(0xFF0B3B6E),
                    onTap: () => _openPage(const AccountsPage()),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(child: SizedBox()),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // الأزرار الصغيرة
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _smallButton(
                    'قيد يومي',
                    Icons.receipt_long_rounded,
                    const Color(0xFF7C3AED),
                    onTap: () => _openPage(const DailyJournalPage()),
                  ),
                  _smallButton(
                    'فاتورة جديدة',
                    Icons.add_circle_rounded,
                    const Color(0xFF0B6FE0),
                    onTap: () => _openPage(const NewInvoicePage()),
                  ),
                  _smallButton(
                    'سند قبض',
                    Icons.receipt_rounded,
                    const Color(0xFF16A34A),
                    onTap: () => _openPage(const ReceiptVoucherPage()),
                  ),
                  _smallButton(
                    'عرض سعر',
                    Icons.description_rounded,
                    const Color(0xFFF59E0B),
                    onTap: () => _openPage(const QuotationPage()),
                  ),
                  _smallButton(
                    'كشف حساب',
                    Icons.account_balance_rounded,
                    const Color(0xFF0B3B6E),
                    onTap: () => _openPage(const AccountStatementPage()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // بطاقة إجمالي المبيعات
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'إجمالي المبيعات',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF334155),
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              '248,500 ر.س',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            '▲ +12.5%',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              color: Color(0xFF16A34A),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 76,
                      width: double.infinity,
                      child: CustomPaint(painter: _ChartPainter()),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // أحدث الفواتير
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'أحدث الفواتير',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  InkWell(
                    onTap: () => _openPage(const InvoicesPage()),
                    child: const Text(
                      'عرض الكل ←',
                      style: TextStyle(
                        color: Color(0xFF0B6FE0),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            _invoiceCard(
              'فاتورة #10234',
              'شركة النور للتجارة - 21 أغسطس 2024',
              '8,200 ر.س',
              'معلقة',
              const Color(0xFFF59E0B),
            ),
            _invoiceCard(
              'فاتورة #10232',
              'شركة البيان - 20 أغسطس 2024',
              '21,000 ر.س',
              'مدفوعة',
              const Color(0xFF16A34A),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: (i) {
          setState(() => currentIndex = i);
          if (i == 1) _openPage(const InvoicesPage());
          if (i == 2) _openPage(const AddNewPage());
          if (i == 3) _openPage(const ReportsPage());
          if (i == 4) _openPage(const SettingsPage());
        },
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF0B3B6E),
        unselectedItemColor: const Color(0xFF9CA3AF),
        selectedLabelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
        unselectedLabelStyle: const TextStyle(fontSize: 11),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'الرئيسية'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long_rounded), label: 'الفواتير'),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_rounded, size: 42, color: Color(0xFF0B6FE0)),
            label: 'إضافة',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart_rounded), label: 'التقارير'),
          BottomNavigationBarItem(icon: Icon(Icons.settings_rounded), label: 'الإعدادات'),
        ],
      ),
    );
  }

  Widget _bigButton(
    String title,
    IconData icon,
    Color color, {
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        elevation: 0,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            height: 112,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.025),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 46, color: color),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _smallButton(
    String title,
    IconData icon,
    Color color, {
    VoidCallback? onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }

  Widget _invoiceCard(
    String title,
    String subtitle,
    String price,
    String status,
    Color statusColor,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openPage(
            InvoiceDetailsPage(
              title: title,
              subtitle: subtitle,
              price: price,
              status: status,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Color(0xFF0B3B6E),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      price,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// صفحات الأزرار الكبيرة
class PurchasesPage extends StatelessWidget {
  const PurchasesPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المشتريات'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة المشتريات', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
    );
  }
}

class WarehousesPage extends StatelessWidget {
  const WarehousesPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المخازن'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة المخازن', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
    );
  }
}

class SalesPage extends StatelessWidget {
  const SalesPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المبيعات'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة المبيعات', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
    );
  }
}

class CashboxPage extends StatelessWidget {
  const CashboxPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الصندوق'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة الصندوق', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
    );
  }
}

class AccountsPage extends StatelessWidget {
  const AccountsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الحسابات'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة الحسابات', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
    );
  }
}

// صفحات الأزرار الصغيرة
class DailyJournalPage extends StatelessWidget {
  const DailyJournalPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('قيد يومي'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة قيد يومي', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
    );
  }
}

class NewInvoicePage extends StatelessWidget {
  const NewInvoicePage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('فاتورة جديدة'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة فاتورة جديدة', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
    );
  }
}

class ReceiptVoucherPage extends StatelessWidget {
  const ReceiptVoucherPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سند قبض'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة سند قبض', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
    );
  }
}

class QuotationPage extends StatelessWidget {
  const QuotationPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('عرض سعر'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة عرض سعر', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
    );
  }
}

class AccountStatementPage extends StatelessWidget {
  const AccountStatementPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('كشف حساب'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة كشف حساب', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
    );
  }
}

// صفحات الهيدر والبحث والفواتير والشريط السفلي
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الملف الشخصي'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة الملف الشخصي', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
    );
  }
}

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإشعارات'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة الإشعارات', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
    );
  }
}

class SearchResultsPage extends StatelessWidget {
  final String query;
  const SearchResultsPage({super.key, required this.query});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('نتائج البحث'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: Center(child: Text('نتائج البحث عن: $query', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
    );
  }
}

class InvoicesPage extends StatelessWidget {
  const InvoicesPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الفواتير'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة جميع الفواتير', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
    );
  }
}

class InvoiceDetailsPage extends StatelessWidget {
  final String title;
  final String subtitle;
  final String price;
  final String status;

  const InvoiceDetailsPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(subtitle, style: const TextStyle(fontSize: 16, color: Colors.grey)),
            const SizedBox(height: 8),
            Text('$price - $status', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class AddNewPage extends StatelessWidget {
  const AddNewPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إضافة جديدة'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة الإضافة', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
    );
  }
}

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التقارير'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة التقارير', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة الإعدادات', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
    );
  }
}

// رسم المخطط البياني بنفس التدرج الأزرق
class _ChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final points = [0.78, 0.56, 0.66, 0.42, 0.62, 0.36, 0.60, 0.28, 0.46, 0.22, 0.42, 0.14];
    final path = Path();
    final fillPath = Path();

    for (int i = 0; i < points.length; i++) {
      final x = size.width / (points.length - 1) * i;
      final y = size.height * points[i];
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF0B6FE0).withValues(alpha: 0.18),
          const Color(0xFF0B6FE0).withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final strokePaint = Paint()
      ..color = const Color(0xFF0B6FE0)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
