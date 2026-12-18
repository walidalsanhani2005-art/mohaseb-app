import 'package:flutter/material.dart';

void main() {
  runApp(const DaftariApp());
}

// نموذج الصنف داخل الفاتورة
class InvoiceLineItem {
  String name;
  int quantity;
  double price;

  InvoiceLineItem({
    required this.name,
    required this.quantity,
    required this.price,
  });

  double get total => quantity * price;
}

// نموذج الفاتورة الموحد للتطبيق
class InvoiceItem {
  final String id;
  final String customer;
  final String date;
  final double amount;
  final double discount;
  final String notes;
  final List<InvoiceLineItem> items;
  bool isPaid;

  InvoiceItem({
    required this.id,
    required this.customer,
    required this.date,
    required this.amount,
    this.discount = 0,
    this.notes = '',
    this.items = const [],
    required this.isPaid,
  });

  String get initial => customer.trim().isNotEmpty ? customer.trim()[0] : 'ف';
  String get meta => '$id • $date';
  String get formattedAmount => '${amount.toStringAsFixed(0)} ر.ي';
}

// مخزن بيانات مركزي لتحديث الفواتير وإجمالي المبيعات تلقائياً
class InvoiceStore extends ChangeNotifier {
  static final InvoiceStore instance = InvoiceStore._internal();
  InvoiceStore._internal();

  final List<InvoiceItem> _invoices = [];

  List<InvoiceItem> get invoices => List.unmodifiable(_invoices);

  double get totalSales => _invoices.fold(0, (sum, item) => sum + item.amount);

  void addInvoice(InvoiceItem invoice) {
    _invoices.insert(0, invoice);
    notifyListeners();
  }

  void togglePaidStatus(String id) {
    final index = _invoices.indexWhere((e) => e.id == id);
    if (index != -1) {
      _invoices[index].isPaid = !_invoices[index].isPaid;
      notifyListeners();
    }
  }

  void deleteInvoice(String id) {
    _invoices.removeWhere((e) => e.id == id);
    notifyListeners();
  }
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
          child: child ?? const SizedBox.shrink(),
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

  @override
  void initState() {
    super.initState();
    InvoiceStore.instance.addListener(_onStoreChanged);
  }

  @override
  void dispose() {
    InvoiceStore.instance.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  void _openPage(Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = InvoiceStore.instance;
    final latestInvoices = store.invoices.take(5).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF1F4F8),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // الهيدر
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
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'إجمالي المبيعات',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF334155),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${store.totalSales.toStringAsFixed(0)} ر.ي',
                              style: const TextStyle(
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
                    const SizedBox(
                      height: 76,
                      width: double.infinity,
                      child: CustomPaint(painter: _ChartPainter(isDarkBackground: false)),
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

            if (latestInvoices.isEmpty)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.receipt_long_rounded, size: 40, color: Color(0xFF94A3B8)),
                    const SizedBox(height: 8),
                    const Text(
                      'لا توجد فواتير بعد',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'اضغط على "فاتورة جديدة" لإضافة أول فاتورة',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () => _openPage(const NewInvoicePage()),
                      icon: const Icon(Icons.add),
                      label: const Text('إضافة فاتورة'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0B6FE0),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...latestInvoices.map((inv) => _invoiceCard(inv)),
            const SizedBox(height: 20),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: (i) {
          setState(() => currentIndex = i);
          if (i == 1) _openPage(const InvoicesPage());
          if (i == 2) _openPage(const NewInvoicePage());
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

  Widget _invoiceCard(InvoiceItem inv) {
    final statusColor = inv.isPaid ? const Color(0xFF16A34A) : const Color(0xFFF59E0B);
    final statusText = inv.isPaid ? 'مدفوعة' : 'معلقة';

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
          onTap: () => _openPage(InvoiceDetailsPage(invoice: inv)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      inv.customer,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Color(0xFF0B3B6E),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      inv.meta,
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
                        statusText,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      inv.formattedAmount,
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

// صفحة المبيعات
class SalesPage extends StatefulWidget {
  const SalesPage({super.key});

  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  final TextEditingController _searchController = TextEditingController();
  int _navIndex = 0;

  @override
  void initState() {
    super.initState();
    InvoiceStore.instance.addListener(_onStoreChanged);
  }

  @override
  void dispose() {
    InvoiceStore.instance.removeListener(_onStoreChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  void _open(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final store = InvoiceStore.instance;
    final String q = _searchController.text.trim().toLowerCase();
    final List<InvoiceItem> filtered = q.isEmpty
        ? store.invoices
        : store.invoices
            .where((item) =>
                item.customer.toLowerCase().contains(q) ||
                item.meta.toLowerCase().contains(q))
            .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // رأس الصفحة
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_forward_ios_rounded, size: 20),
                    tooltip: 'رجوع',
                  ),
                  const SizedBox(width: 4),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'المبيعات',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      Row(
                        children: [
                          Icon(Icons.location_on, size: 14, color: Color(0xFF64748B)),
                          SizedBox(width: 2),
                          Text(
                            'عدن - اليمن',
                            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: IconButton(
                      onPressed: () => _open(const NotificationsPage()),
                      icon: const Icon(Icons.notifications_none_rounded, size: 22),
                    ),
                  ),
                  const SizedBox(width: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => _open(const ProfilePage()),
                    child: const CircleAvatar(
                      radius: 20,
                      backgroundColor: Color(0xFFDBEAFE),
                      child: Icon(Icons.person, color: Color(0xFF1D4ED8)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // شريط البحث والفلترة
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: IconButton(
                      onPressed: () => _open(const InvoicesPage()),
                      icon: const Icon(Icons.tune_rounded, color: Color(0xFF334155)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          hintText: 'ابحث عن عميل - فاتورة',
                          hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                          prefixIcon: Icon(Icons.search, color: Color(0xFF94A3B8), size: 20),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // بطاقة إجمالي مبيعات اليوم الزرقاء
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF2563EB).withValues(alpha: 0.28),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.calendar_today_rounded, color: Colors.white70, size: 15),
                        SizedBox(width: 6),
                        Text(
                          'إجمالي مبيعات اليوم',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${store.totalSales.toStringAsFixed(0)} ريال يمني',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'مقارنة بالأمس',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            '▲ +12.5%',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const SizedBox(
                      height: 64,
                      width: double.infinity,
                      child: CustomPaint(painter: _ChartPainter(isDarkBackground: true)),
                    ),
                    const SizedBox(height: 6),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('السبت', style: TextStyle(color: Colors.white70, fontSize: 10)),
                        Text('الأحد', style: TextStyle(color: Colors.white70, fontSize: 10)),
                        Text('الإثنين', style: TextStyle(color: Colors.white70, fontSize: 10)),
                        Text('الثلاثاء', style: TextStyle(color: Colors.white70, fontSize: 10)),
                        Text('الأربعاء', style: TextStyle(color: Colors.white70, fontSize: 10)),
                        Text('الخميس', style: TextStyle(color: Colors.white70, fontSize: 10)),
                        Text('الجمعة', style: TextStyle(color: Colors.white70, fontSize: 10)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // إجراءات سريعة
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'إجراءات سريعة',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                  ),
                  InkWell(
                    onTap: () => _open(const InvoicesPage()),
                    child: const Text(
                      'عرض الكل <',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF2563EB)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _quickActionTile(
                      title: 'ابدأ البيع',
                      subtitle: 'نقطة بيع سريعة',
                      icon: Icons.point_of_sale_rounded,
                      color: const Color(0xFF16A34A),
                      bg: Colors.white,
                      onTap: () => _open(const NewInvoicePage()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _quickActionTile(
                      title: 'فاتورة جديدة',
                      subtitle: 'إنشاء فاتورة الآن',
                      icon: Icons.post_add_rounded,
                      color: const Color(0xFF2563EB),
                      bg: const Color(0xFFEFF6FF),
                      onTap: () => _open(const NewInvoicePage()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _quickActionTile(
                      title: 'الفواتير',
                      subtitle: 'عرض وسجل الفواتير',
                      icon: Icons.description_rounded,
                      color: const Color(0xFFD97706),
                      bg: Colors.white,
                      onTap: () => _open(const InvoicesPage()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _quickActionTile(
                      title: 'العملاء',
                      subtitle: 'إدارة العملاء',
                      icon: Icons.groups_rounded,
                      color: const Color(0xFF0284C7),
                      bg: Colors.white,
                      onTap: () => _open(const AccountsPage()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // أحدث الفواتير
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'أحدث الفواتير',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                  ),
                  InkWell(
                    onTap: () => _open(const InvoicesPage()),
                    child: const Text(
                      'عرض الكل <',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF2563EB)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: filtered.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            'لا توجد فواتير حالياً، أضف فاتورة جديدة',
                            style: TextStyle(color: Color(0xFF64748B)),
                          ),
                        ),
                      )
                    : Column(
                        children: filtered.map((item) {
                          final statusColor = item.isPaid ? const Color(0xFF16A34A) : const Color(0xFFD97706);
                          final statusBg = item.isPaid ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7);
                          final statusText = item.isPaid ? 'مدفوعة •' : 'غير مدفوعة •';

                          return InkWell(
                            onTap: () => _open(InvoiceDetailsPage(invoice: item)),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: const Color(0xFFEEF2FF),
                                    child: Text(
                                      item.initial,
                                      style: const TextStyle(
                                        color: Color(0xFF1D4ED8),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.customer,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF1E293B),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          item.meta,
                                          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        item.formattedAmount,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: statusBg,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          statusText,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: statusColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _navIndex,
        onTap: (i) {
          setState(() => _navIndex = i);
          if (i == 0) Navigator.pop(context);
          if (i == 1) _open(const InvoicesPage());
          if (i == 2) _open(const NewInvoicePage());
          if (i == 3) _open(const ReportsPage());
          if (i == 4) _open(const SettingsPage());
        },
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF2563EB),
        unselectedItemColor: const Color(0xFF94A3B8),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'الرئيسية'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long_rounded), label: 'الفواتير'),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_rounded, size: 40, color: Color(0xFF16A34A)),
            label: 'إضافة',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart_rounded), label: 'التقارير'),
          BottomNavigationBarItem(icon: Icon(Icons.settings_rounded), label: 'الإعدادات'),
        ],
      ),
    );
  }

  Widget _quickActionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color bg,
    required VoidCallback onTap,
  }) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// رسم بياني بسيط للبطاقات
class _ChartPainter extends CustomPainter {
  final bool isDarkBackground;
  const _ChartPainter({this.isDarkBackground = false});

  @override
  void paint(Canvas canvas, Size size) {
    final lineColor = isDarkBackground ? Colors.white : const Color(0xFF0B6FE0);
    final fillColor = isDarkBackground
        ? Colors.white.withValues(alpha: 0.18)
        : const Color(0xFF0B6FE0).withValues(alpha: 0.12);

    final points = [
      Offset(0, size.height * 0.72),
      Offset(size.width * 0.16, size.height * 0.56),
      Offset(size.width * 0.33, size.height * 0.65),
      Offset(size.width * 0.5, size.height * 0.38),
      Offset(size.width * 0.66, size.height * 0.45),
      Offset(size.width * 0.83, size.height * 0.22),
      Offset(size.width, size.height * 0.15),
    ];

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      final p0 = points[i - 1];
      final p1 = points[i];
      final controlX = (p0.dx + p1.dx) / 2;
      path.cubicTo(controlX, p0.dy, controlX, p1.dy, p1.dx, p1.dy);
    }

    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, linePaint);

    final dotPaint = Paint()..color = lineColor;
    canvas.drawCircle(points.last, 4.5, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _ChartPainter oldDelegate) =>
      oldDelegate.isDarkBackground != isDarkBackground;
}

// صفحة إنشاء فاتورة جديدة (متكاملة)
class NewInvoicePage extends StatefulWidget {
  const NewInvoicePage({super.key});

  @override
  State<NewInvoicePage> createState() => _NewInvoicePageState();
}

class _NewInvoicePageState extends State<NewInvoicePage> {
  final _formKey = GlobalKey<FormState>();
  final _customerController = TextEditingController();
  final _idController = TextEditingController();
  final _discountController = TextEditingController(text: '0');
  final _notesController = TextEditingController();

  // حقول إضافة صنف جديد
  final _itemNameController = TextEditingController();
  final _itemQtyController = TextEditingController(text: '1');
  final _itemPriceController = TextEditingController();

  final List<InvoiceLineItem> _lineItems = [];
  bool _isPaid = true;

  @override
  void initState() {
    super.initState();
    final nextNum = 1001 + InvoiceStore.instance.invoices.length;
    _idController.text = 'INV-$nextNum';
  }

  @override
  void dispose() {
    _customerController.dispose();
    _idController.dispose();
    _discountController.dispose();
    _notesController.dispose();
    _itemNameController.dispose();
    _itemQtyController.dispose();
    _itemPriceController.dispose();
    super.dispose();
  }

  double get _subTotal => _lineItems.fold(0, (sum, item) => sum + item.total);
  double get _discount => double.tryParse(_discountController.text.trim()) ?? 0;
  double get _grandTotal {
    final total = _subTotal - _discount;
    return total < 0 ? 0 : total;
  }

  void _addLineItem() {
    final name = _itemNameController.text.trim();
    final qty = int.tryParse(_itemQtyController.text.trim()) ?? 1;
    final price = double.tryParse(_itemPriceController.text.trim()) ?? 0;

    if (name.isEmpty || qty <= 0 || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى إدخال اسم الصنف وكمية وسعر صحيحين'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

    setState(() {
      _lineItems.add(InvoiceLineItem(name: name, quantity: qty, price: price));
      _itemNameController.clear();
      _itemQtyController.text = '1';
      _itemPriceController.clear();
    });
  }

  void _saveInvoice() {
    if (!_formKey.currentState!.validate()) return;

    if (_lineItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى إضافة صنف واحد على الأقل للفاتورة'),
          backgroundColor: Color(0xFFF59E0B),
        ),
      );
      return;
    }

    final now = DateTime.now();
    final dateStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final invoice = InvoiceItem(
      id: _idController.text.trim(),
      customer: _customerController.text.trim(),
      date: dateStr,
      amount: _grandTotal,
      discount: _discount,
      notes: _notesController.text.trim(),
      items: List<InvoiceLineItem>.from(_lineItems),
      isPaid: _isPaid,
    );

    InvoiceStore.instance.addInvoice(invoice);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم حفظ الفاتورة وتحديث إجمالي المبيعات تلقائياً'),
        backgroundColor: Color(0xFF16A34A),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F4F8),
      appBar: AppBar(
        title: const Text('فاتورة جديدة'),
        backgroundColor: const Color(0xFF0B3B6E),
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. البيانات الأساسية للفاتورة
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'بيانات الفاتورة',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0B3B6E),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _idController,
                      decoration: InputDecoration(
                        labelText: 'رقم الفاتورة',
                        prefixIcon: const Icon(Icons.tag_rounded),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'أدخل رقم الفاتورة' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _customerController,
                      decoration: InputDecoration(
                        labelText: 'اسم العميل',
                        prefixIcon: const Icon(Icons.person_outline_rounded),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'أدخل اسم العميل' : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 2. إضافة أصناف الفاتورة
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'الأصناف والمنتجات',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0B3B6E),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _itemNameController,
                      decoration: InputDecoration(
                        labelText: 'اسم الصنف / الخدمة',
                        prefixIcon: const Icon(Icons.inventory_2_outlined),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _itemQtyController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'الكمية',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: _itemPriceController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: 'سعر الوحدة (ر.ي)',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _addLineItem,
                        icon: const Icon(Icons.add_shopping_cart_rounded),
                        label: const Text('إضافة الصنف للفاتورة'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0B6FE0),
                          side: const BorderSide(color: Color(0xFF0B6FE0)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    if (_lineItems.isNotEmpty) ...[
                      const Divider(height: 24),
                      ..._lineItems.asMap().entries.map((entry) {
                        final index = entry.key;
                        final item = entry.value;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.name,
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      '${item.quantity} × ${item.price.toStringAsFixed(0)} ر.ي',
                                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${item.total.toStringAsFixed(0)} ر.ي',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0B3B6E),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close, color: Colors.red, size: 18),
                                onPressed: () {
                                  setState(() => _lineItems.removeAt(index));
                                },
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 3. الخصم والملاحظات وحالة الدفع
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    TextField(
                      controller: _discountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'الخصم (ر.ي)',
                        prefixIcon: const Icon(Icons.discount_outlined),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _notesController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'ملاحظات (اختياري)',
                        prefixIcon: const Icon(Icons.notes_rounded),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('حالة الدفع', style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(_isPaid ? 'مدفوعة بالكامل' : 'معلقة / آجل'),
                      activeThumbColor: const Color(0xFF16A34A),
                      value: _isPaid,
                      onChanged: (val) => setState(() => _isPaid = val),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 4. ملخص الفاتورة
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B3B6E),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('المجموع الفرعي', style: TextStyle(color: Colors.white70)),
                        Text(
                          '${_subTotal.toStringAsFixed(0)} ر.ي',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('الخصم', style: TextStyle(color: Colors.white70)),
                        Text(
                          '- ${_discount.toStringAsFixed(0)} ر.ي',
                          style: const TextStyle(color: Color(0xFFFCD34D), fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white24, height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'الإجمالي النهائي',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${_grandTotal.toStringAsFixed(0)} ر.ي',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // زر الحفظ
              ElevatedButton.icon(
                onPressed: _saveInvoice,
                icon: const Icon(Icons.save_rounded),
                label: const Text(
                  'حفظ الفاتورة',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// صفحات الأزرار الكبيرة والصغيرة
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

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإشعارات'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('لا توجد إشعارات جديدة', style: TextStyle(fontSize: 18))),
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الملف الشخصي'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة الملف الشخصي', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
    );
  }
}

class SearchResultsPage extends StatelessWidget {
  final String query;
  const SearchResultsPage({super.key, required this.query});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('نتائج البحث: $query'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: Center(child: Text('لا توجد نتائج مطابقة لـ "$query"', style: const TextStyle(fontSize: 18))),
    );
  }
}

class DailyJournalPage extends StatelessWidget {
  const DailyJournalPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('قيد يومي'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة القيود اليومية', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
    );
  }
}

class ReceiptVoucherPage extends StatelessWidget {
  const ReceiptVoucherPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سند قبض'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة سند القبض', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
    );
  }
}

class QuotationPage extends StatelessWidget {
  const QuotationPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('عرض سعر'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة عرض السعر', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
    );
  }
}

class AccountStatementPage extends StatelessWidget {
  const AccountStatementPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('كشف حساب'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة كشف الحساب', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
    );
  }
}

class InvoicesPage extends StatefulWidget {
  const InvoicesPage({super.key});

  @override
  State<InvoicesPage> createState() => _InvoicesPageState();
}

class _InvoicesPageState extends State<InvoicesPage> {
  @override
  void initState() {
    super.initState();
    InvoiceStore.instance.addListener(_onStoreChanged);
  }

  @override
  void dispose() {
    InvoiceStore.instance.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final invoices = InvoiceStore.instance.invoices;
    return Scaffold(
      appBar: AppBar(
        title: const Text('الفواتير'),
        backgroundColor: const Color(0xFF0B3B6E),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const NewInvoicePage()));
        },
        backgroundColor: const Color(0xFF0B6FE0),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('فاتورة جديدة'),
      ),
      body: invoices.isEmpty
          ? const Center(child: Text('لا توجد فواتير مضافة بعد', style: TextStyle(fontSize: 18)))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: invoices.length,
              itemBuilder: (context, index) {
                final inv = invoices[index];
                final statusColor = inv.isPaid ? const Color(0xFF16A34A) : const Color(0xFFF59E0B);
                return Card(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  child: ListTile(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => InvoiceDetailsPage(invoice: inv)),
                      );
                    },
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFEEF2FF),
                      child: Text(inv.initial, style: const TextStyle(color: Color(0xFF0B3B6E), fontWeight: FontWeight.bold)),
                    ),
                    title: Text(inv.customer, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(inv.meta),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(inv.formattedAmount, style: const TextStyle(fontWeight: FontWeight.bold)),
                        Text(
                          inv.isPaid ? 'مدفوعة' : 'معلقة',
                          style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                );
              },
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
      body: const Center(child: Text('صفحة الإضافة السريعة', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
    );
  }
}

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التقارير'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة التقارير', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: const Center(child: Text('صفحة الإعدادات', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
    );
  }
}

class InvoiceDetailsPage extends StatefulWidget {
  final InvoiceItem invoice;

  const InvoiceDetailsPage({
    super.key,
    required this.invoice,
  });

  @override
  State<InvoiceDetailsPage> createState() => _InvoiceDetailsPageState();
}

class _InvoiceDetailsPageState extends State<InvoiceDetailsPage> {
  @override
  Widget build(BuildContext context) {
    final inv = widget.invoice;
    final statusColor = inv.isPaid ? const Color(0xFF16A34A) : const Color(0xFFF59E0B);

    return Scaffold(
      appBar: AppBar(
        title: Text(inv.id),
        backgroundColor: const Color(0xFF0B3B6E),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(inv.customer, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(inv.meta, style: const TextStyle(fontSize: 15, color: Colors.grey)),
                  const SizedBox(height: 16),
                  Text('المبلغ النهائي: ${inv.formattedAmount}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  if (inv.discount > 0) ...[
                    const SizedBox(height: 6),
                    Text('الخصم: ${inv.discount.toStringAsFixed(0)} ر.ي', style: const TextStyle(color: Colors.grey)),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Text('الحالة: ', style: TextStyle(fontSize: 16)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          inv.isPaid ? 'مدفوعة' : 'معلقة',
                          style: TextStyle(color: statusColor, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  if (inv.notes.isNotEmpty) ...[
                    const Divider(height: 24),
                    Text('ملاحظات: ${inv.notes}', style: const TextStyle(fontSize: 14)),
                  ],
                  if (inv.items.isNotEmpty) ...[
                    const Divider(height: 24),
                    const Text('الأصناف:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 8),
                    ...inv.items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${item.name} (${item.quantity} × ${item.price.toStringAsFixed(0)})'),
                            Text('${item.total.toStringAsFixed(0)} ر.ي', style: const TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: () {
                InvoiceStore.instance.togglePaidStatus(inv.id);
                setState(() {});
              },
              icon: const Icon(Icons.sync_rounded),
              label: Text(inv.isPaid ? 'تغيير إلى معلقة' : 'تغيير إلى مدفوعة'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0B6FE0),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () {
                InvoiceStore.instance.deleteInvoice(inv.id);
                Navigator.pop(context);
              },
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
              label: const Text('حذف الفاتورة', style: TextStyle(color: Colors.red)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.red),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
