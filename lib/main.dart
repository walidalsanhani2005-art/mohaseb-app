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

// نموذج المخزن
class WarehouseItem {
  final String id;
  final String name;
  final String location;
  int itemsCount;
  double value;
  bool isAvailable;
  final Color accentColor;
  final IconData icon;

  WarehouseItem({
    required this.id,
    required this.name,
    required this.location,
    required this.itemsCount,
    required this.value,
    this.isAvailable = true,
    this.accentColor = const Color(0xFF0B3B6E),
    this.icon = Icons.warehouse_rounded,
  });
}

// مخزن بيانات مركزي للفواتير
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

// مخزن بيانات مركزي للمخازن والحركات المخزنية
class WarehouseStore extends ChangeNotifier {
  static final WarehouseStore instance = WarehouseStore._internal();
  WarehouseStore._internal();

  final List<WarehouseItem> _warehouses = [
    WarehouseItem(
      id: 'WH-1',
      name: 'المخزن الرئيسي',
      location: 'صنعاء - المنطقة الصناعية',
      itemsCount: 2450,
      value: 1284500,
      isAvailable: true,
      accentColor: const Color(0xFF0B6FE0),
      icon: Icons.warehouse_rounded,
    ),
    WarehouseItem(
      id: 'WH-2',
      name: 'مخزن المواد الخام',
      location: 'عدن - المنطقة الحرة',
      itemsCount: 1820,
      value: 856300,
      isAvailable: true,
      accentColor: const Color(0xFF16A34A),
      icon: Icons.inventory_2_rounded,
    ),
    WarehouseItem(
      id: 'WH-3',
      name: 'مخزن المنتجات التامة',
      location: 'تعز - الحوبان',
      itemsCount: 3120,
      value: 2150750,
      isAvailable: true,
      accentColor: const Color(0xFFF59E0B),
      icon: Icons.storefront_rounded,
    ),
    WarehouseItem(
      id: 'WH-4',
      name: 'مخزن قطع الغيار',
      location: 'الحديدة - شارع الميناء',
      itemsCount: 980,
      value: 320400,
      isAvailable: false,
      accentColor: const Color(0xFF7C3AED),
      icon: Icons.settings_suggest_rounded,
    ),
  ];

  List<WarehouseItem> get warehouses => List.unmodifiable(_warehouses);

  int get totalItems =>
      _warehouses.fold(0, (sum, w) => sum + w.itemsCount);

  double get totalValue =>
      _warehouses.fold(0, (sum, w) => sum + w.value);

  void addWarehouse(WarehouseItem item) {
    _warehouses.insert(0, item);
    notifyListeners();
  }

  void toggleAvailability(String id) {
    final idx = _warehouses.indexWhere((w) => w.id == id);
    if (idx != -1) {
      _warehouses[idx].isAvailable = !_warehouses[idx].isAvailable;
      notifyListeners();
    }
  }

  void applyMovement({
    required String warehouseId,
    required String type,
    required int qtyDelta,
    required double valueDelta,
    String? targetWarehouseId,
  }) {
    final idx = _warehouses.indexWhere((w) => w.id == warehouseId);
    if (idx == -1) return;

    final source = _warehouses[idx];
    if (type == 'صرف مخزني' || type == 'تحويل مخزني') {
      source.itemsCount = (source.itemsCount - qtyDelta).clamp(0, 999999999);
      source.value = (source.value - valueDelta).clamp(0, double.infinity);
    } else if (type == 'توريد مخزني') {
      source.itemsCount += qtyDelta;
      source.value += valueDelta;
    } else if (type == 'تسوية مخزنية' || type == 'جرد مخزني') {
      source.itemsCount = qtyDelta.clamp(0, 999999999);
      source.value = valueDelta.clamp(0, double.infinity);
    }

    if (type == 'تحويل مخزني' && targetWarehouseId != null) {
      final tIdx = _warehouses.indexWhere((w) => w.id == targetWarehouseId);
      if (tIdx != -1) {
        _warehouses[tIdx].itemsCount += qtyDelta;
        _warehouses[tIdx].value += valueDelta;
      }
    }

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

// ============================================================================
// صفحة المخازن (مطابقة لتصميم الصورة المرفقة)
// ============================================================================
class WarehousesPage extends StatefulWidget {
  const WarehousesPage({super.key});

  @override
  State<WarehousesPage> createState() => _WarehousesPageState();
}

class _WarehousesPageState extends State<WarehousesPage> {
  final TextEditingController _searchController = TextEditingController();
  String _statusFilter = 'all'; // all | available | counting
  bool _showAllWarehouses = false;
  int _navIndex = 0;

  @override
  void initState() {
    super.initState();
    WarehouseStore.instance.addListener(_onStoreChanged);
  }

  @override
  void dispose() {
    WarehouseStore.instance.removeListener(_onStoreChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  String _formatNumber(num n) {
    final s = n.toStringAsFixed(0);
    final reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return s.replaceAllMapped(reg, (m) => '${m[1]},');
  }

  void _openFilterSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'فلترة المخازن حسب الحالة',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0B3B6E)),
            ),
            const SizedBox(height: 12),
            RadioListTile<String>(
              value: 'all',
              groupValue: _statusFilter,
              title: const Text('جميع المخازن'),
              onChanged: (v) {
                setState(() => _statusFilter = v!);
                Navigator.pop(ctx);
              },
            ),
            RadioListTile<String>(
              value: 'available',
              groupValue: _statusFilter,
              title: const Text('متاح فقط'),
              onChanged: (v) {
                setState(() => _statusFilter = v!);
                Navigator.pop(ctx);
              },
            ),
            RadioListTile<String>(
              value: 'counting',
              groupValue: _statusFilter,
              title: const Text('قيد الجرد فقط'),
              onChanged: (v) {
                setState(() => _statusFilter = v!);
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openAddWarehouseDialog() {
    final nameCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    final itemsCtrl = TextEditingController(text: '0');
    final valCtrl = TextEditingController(text: '0');
    bool isAvailable = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('إضافة مخزن جديد'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'اسم المخزن'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: locCtrl,
                  decoration: const InputDecoration(labelText: 'الموقع / المدينة'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: itemsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'عدد الأصناف'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: valCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'قيمة المخزون (ر.ي)'),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('حالة المخزن: متاح'),
                  value: isAvailable,
                  onChanged: (v) => setDialogState(() => isAvailable = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                final store = WarehouseStore.instance;
                store.addWarehouse(
                  WarehouseItem(
                    id: 'WH-${store.warehouses.length + 1}',
                    name: name,
                    location: locCtrl.text.trim().isEmpty ? 'الفرع الرئيسي' : locCtrl.text.trim(),
                    itemsCount: int.tryParse(itemsCtrl.text.trim()) ?? 0,
                    value: double.tryParse(valCtrl.text.trim()) ?? 0,
                    isAvailable: isAvailable,
                    accentColor: const Color(0xFFF59E0B),
                    icon: Icons.warehouse_rounded,
                  ),
                );
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تمت إضافة المخزن بنجاح')),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0B3B6E),
                foregroundColor: Colors.white,
              ),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  void _openMovementDialog(String movementType) {
    final store = WarehouseStore.instance;
    if (store.warehouses.isEmpty) return;

    String selectedId = store.warehouses.first.id;
    String? targetId = store.warehouses.length > 1 ? store.warehouses[1].id : null;
    final qtyCtrl = TextEditingController(text: '10');
    final valCtrl = TextEditingController(text: '5000');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(movementType),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedId,
                  decoration: const InputDecoration(labelText: 'المخزن'),
                  items: store.warehouses
                      .map((w) => DropdownMenuItem(value: w.id, child: Text(w.name)))
                      .toList(),
                  onChanged: (v) => setDialogState(() => selectedId = v!),
                ),
                if (movementType == 'تحويل مخزني' && store.warehouses.length > 1) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: targetId,
                    decoration: const InputDecoration(labelText: 'إلى مخزن'),
                    items: store.warehouses
                        .where((w) => w.id != selectedId)
                        .map((w) => DropdownMenuItem(value: w.id, child: Text(w.name)))
                        .toList(),
                    onChanged: (v) => setDialogState(() => targetId = v),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: (movementType == 'تسوية مخزنية' || movementType == 'جرد مخزني')
                        ? 'الرصيد الفعلي (عدد الأصناف)'
                        : 'الكمية',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: valCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: (movementType == 'تسوية مخزنية' || movementType == 'جرد مخزني')
                        ? 'القيمة الفعلية (ر.ي)'
                        : 'قيمة الحركة (ر.ي)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () {
                final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                final val = double.tryParse(valCtrl.text.trim()) ?? 0;
                store.applyMovement(
                  warehouseId: selectedId,
                  type: movementType,
                  qtyDelta: qty,
                  valueDelta: val,
                  targetWarehouseId: targetId,
                );
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('تم تنفيذ $movementType بنجاح')),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0B3B6E),
                foregroundColor: Colors.white,
              ),
              child: const Text('تأكيد'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = WarehouseStore.instance;
    final query = _searchController.text.trim().toLowerCase();

    final filtered = store.warehouses.where((w) {
      final matchesQuery = query.isEmpty ||
          w.name.toLowerCase().contains(query) ||
          w.location.toLowerCase().contains(query);
      final matchesStatus = _statusFilter == 'all' ||
          (_statusFilter == 'available' && w.isAvailable) ||
          (_statusFilter == 'counting' && !w.isAvailable);
      return matchesQuery && matchesStatus;
    }).toList();

    final visibleWarehouses =
        _showAllWarehouses ? filtered : filtered.take(4).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F9),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // الهيدر الأزرق الداكن المطابق للصورة
            Container(
              padding: const EdgeInsets.fromLTRB(16, 46, 16, 22),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0A2E5C), Color(0xFF0F4C81)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.apps_rounded, color: Colors.white, size: 22),
                        ),
                      ),
                      const Spacer(),
                      _headerCircleIcon(
                        Icons.search_rounded,
                        onTap: () => FocusScope.of(context).requestFocus(FocusNode()),
                      ),
                      const SizedBox(width: 10),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          _headerCircleIcon(
                            Icons.notifications_none_rounded,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const NotificationsPage()),
                            ),
                          ),
                          Positioned(
                            top: 2,
                            right: 2,
                            child: Container(
                              width: 9,
                              height: 9,
                              decoration: const BoxDecoration(
                                color: Color(0xFFEF4444),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'المخازن',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'إدارة المخزون والحركات المخزنية',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.warehouse_rounded, color: Colors.white, size: 15),
                        const SizedBox(width: 6),
                        Text(
                          '${store.warehouses.length} مخازن نشطة  •  إجمالي الأصناف ${_formatNumber(store.totalItems)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // شريط البحث والفلترة
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.search_rounded, color: Color(0xFF94A3B8)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                hintText: 'ابحث عن مخزن...',
                                hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _openFilterSheet,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.tune_rounded,
                        color: _statusFilter == 'all'
                            ? const Color(0xFF0B3B6E)
                            : const Color(0xFF0B6FE0),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // شبكة العمليات المخزنية (6 كروت)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.92,
                children: [
                  _operationCard(
                    title: 'صرف مخزني',
                    subtitle: 'صرف الأصناف للجهات',
                    icon: Icons.outbox_rounded,
                    color: const Color(0xFFEF4444),
                    bg: const Color(0xFFFEE2E2),
                    onTap: () => _openMovementDialog('صرف مخزني'),
                  ),
                  _operationCard(
                    title: 'توريد مخزني',
                    subtitle: 'استلام وتوريد الأصناف',
                    icon: Icons.move_to_inbox_rounded,
                    color: const Color(0xFF16A34A),
                    bg: const Color(0xFFDCFCE7),
                    onTap: () => _openMovementDialog('توريد مخزني'),
                  ),
                  _operationCard(
                    title: 'تحويل مخزني',
                    subtitle: 'نقل بين المخازن',
                    icon: Icons.swap_horiz_rounded,
                    color: const Color(0xFF2563EB),
                    bg: const Color(0xFFDBEAFE),
                    onTap: () => _openMovementDialog('تحويل مخزني'),
                  ),
                  _operationCard(
                    title: 'تسوية مخزنية',
                    subtitle: 'تصحيح فروقات الجرد',
                    icon: Icons.balance_rounded,
                    color: const Color(0xFF7C3AED),
                    bg: const Color(0xFFEDE9FE),
                    onTap: () => _openMovementDialog('تسوية مخزنية'),
                  ),
                  _operationCard(
                    title: 'إضافة مخزن',
                    subtitle: 'إنشاء مخزن جديد',
                    icon: Icons.add_business_rounded,
                    color: const Color(0xFFF59E0B),
                    bg: const Color(0xFFFEF3C7),
                    onTap: _openAddWarehouseDialog,
                  ),
                  _operationCard(
                    title: 'جرد مخزني',
                    subtitle: 'جرد فعلي للأصناف',
                    icon: Icons.fact_check_rounded,
                    color: const Color(0xFF0D9488),
                    bg: const Color(0xFFCCFBF1),
                    onTap: () => _openMovementDialog('جرد مخزني'),
                  ),
                ],
              ),
            ),

            // عنوان قائمة المخازن
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 18,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0B6FE0),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'قائمة المخازن',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const Spacer(),
                  if (filtered.length > 4)
                    InkWell(
                      onTap: () => setState(() => _showAllWarehouses = !_showAllWarehouses),
                      child: Text(
                        _showAllWarehouses ? 'إخفاء <' : 'عرض الكل <',
                        style: const TextStyle(
                          color: Color(0xFF0B6FE0),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // بطاقات المخازن
            if (visibleWarehouses.isEmpty)
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Text('لا توجد مخازن مطابقة للبحث أو الفلتر'),
                ),
              )
            else
              ...visibleWarehouses.map(_warehouseTile),

            const SizedBox(height: 20),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _navIndex,
        onTap: (i) {
          setState(() => _navIndex = i);
          if (i == 0) Navigator.pop(context);
          if (i == 1) {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsPage()));
          }
          if (i == 2) _openAddWarehouseDialog();
          if (i == 3) {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage()));
          }
        },
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF0B3B6E),
        unselectedItemColor: const Color(0xFF94A3B8),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.warehouse_rounded), label: 'المخازن'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart_rounded), label: 'التقارير'),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_rounded, size: 38, color: Color(0xFF0B6FE0)),
            label: 'إضافة',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.settings_rounded), label: 'الإعدادات'),
        ],
      ),
    );
  }

  Widget _headerCircleIcon(IconData icon, {required VoidCallback onTap}) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _operationCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color bg,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
          child: Column(
            children: [
              Row(
                children: [
                  const Spacer(),
                  Icon(Icons.chevron_left_rounded, size: 16, color: Colors.grey.shade400),
                ],
              ),
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 25),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
