import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DaftariDatabase.instance.init();
  runApp(const DaftariApp());
}

// ============================================================================
// طبقة قاعدة البيانات المحلية SQLite
// ============================================================================
class DaftariDatabase {
  static final DaftariDatabase instance = DaftariDatabase._internal();
  DaftariDatabase._internal();

  Database? _db;
  Database get db => _db!;

  Future<void> init() async {
    if (_db != null) return;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'daftari_erp.db');

    _db = await openDatabase(
      fullPath,
      version: 1,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE invoices (
            id TEXT PRIMARY KEY,
            customer TEXT NOT NULL,
            sales_rep TEXT NOT NULL DEFAULT '',
            branch TEXT NOT NULL DEFAULT '',
            date TEXT NOT NULL,
            amount REAL NOT NULL,
            paid_amount REAL NOT NULL,
            discount REAL NOT NULL DEFAULT 0,
            notes TEXT NOT NULL DEFAULT '',
            status TEXT NOT NULL
          )
        ''');

        await database.execute('''
          CREATE TABLE invoice_items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            invoice_id TEXT NOT NULL,
            name TEXT NOT NULL,
            quantity INTEGER NOT NULL,
            price REAL NOT NULL,
            FOREIGN KEY (invoice_id) REFERENCES invoices (id) ON DELETE CASCADE
          )
        ''');

        await database.execute('''
          CREATE TABLE purchases (
            id TEXT PRIMARY KEY,
            supplier TEXT NOT NULL,
            branch TEXT NOT NULL DEFAULT '',
            date TEXT NOT NULL,
            amount REAL NOT NULL,
            paid_amount REAL NOT NULL,
            notes TEXT NOT NULL DEFAULT ''
          )
        ''');

        await database.execute('''
          CREATE TABLE warehouses (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            location TEXT NOT NULL DEFAULT '',
            items_count INTEGER NOT NULL DEFAULT 0,
            value REAL NOT NULL DEFAULT 0,
            is_available INTEGER NOT NULL DEFAULT 1
          )
        ''');

        await database.execute('''
          CREATE TABLE cash_accounts (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            branch TEXT NOT NULL DEFAULT '',
            type TEXT NOT NULL,
            masked_number TEXT NOT NULL DEFAULT '',
            balance REAL NOT NULL DEFAULT 0,
            is_active INTEGER NOT NULL DEFAULT 1
          )
        ''');

        await database.execute('''
          CREATE TABLE cash_transactions (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            account_name TEXT NOT NULL,
            branch TEXT NOT NULL DEFAULT '',
            time_label TEXT NOT NULL,
            amount REAL NOT NULL,
            type TEXT NOT NULL
          )
        ''');
      },
    );

    await Future.wait([
      InvoiceStore.instance.loadFromDb(),
      PurchaseStore.instance.loadFromDb(),
      WarehouseStore.instance.loadFromDb(),
      CashboxStore.instance.loadFromDb(),
    ]);
  }
}

// ============================================================================
// نماذج الفواتير (المبيعات)
// ============================================================================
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

enum InvoicePaymentStatus { paid, partial, overdue }

class InvoiceItem {
  final String id;
  final String customer;
  final String salesRep;
  final String branch;
  final String date;
  final double amount;
  final double paidAmount;
  final double discount;
  final String notes;
  final List<InvoiceLineItem> items;
  InvoicePaymentStatus status;
  bool selected;

  InvoiceItem({
    required this.id,
    required this.customer,
    this.salesRep = '',
    this.branch = '',
    required this.date,
    required this.amount,
    double? paidAmount,
    this.discount = 0,
    this.notes = '',
    this.items = const [],
    InvoicePaymentStatus? status,
    bool isPaid = true,
    this.selected = false,
  })  : paidAmount = paidAmount ?? (isPaid ? amount : 0),
        status = status ??
            (isPaid ? InvoicePaymentStatus.paid : InvoicePaymentStatus.overdue);

  bool get isPaid => status == InvoicePaymentStatus.paid;

  String get initial => customer.trim().isNotEmpty ? customer.trim()[0] : 'ف';
  String get meta => '$id • $date';
  String get formattedAmount => '${amount.toStringAsFixed(0)} ر.ي';
}

// ============================================================================
// نماذج المشتريات
// ============================================================================
enum PurchasePaymentStatus { paid, partial, unpaid }

class PurchaseItem {
  final String id;
  final String supplier;
  final String branch;
  final String date;
  final double amount;
  double paidAmount;
  final String notes;

  PurchaseItem({
    required this.id,
    required this.supplier,
    this.branch = '',
    required this.date,
    required this.amount,
    required this.paidAmount,
    this.notes = '',
  });

  double get remainingAmount =>
      (amount - paidAmount) < 0 ? 0 : (amount - paidAmount);

  PurchasePaymentStatus get status {
    if (remainingAmount <= 0 && amount > 0) return PurchasePaymentStatus.paid;
    if (paidAmount > 0) return PurchasePaymentStatus.partial;
    return PurchasePaymentStatus.unpaid;
  }

  String get initial => supplier.trim().isNotEmpty ? supplier.trim()[0] : 'م';
  String get formattedAmount => '${amount.toStringAsFixed(0)} ر.ي';
  String get formattedPaid => '${paidAmount.toStringAsFixed(0)} ر.ي';
  String get formattedRemaining => '${remainingAmount.toStringAsFixed(0)} ر.ي';
}

class PurchaseStore extends ChangeNotifier {
  static final PurchaseStore instance = PurchaseStore._internal();
  PurchaseStore._internal();

  final List<PurchaseItem> _purchases = [];

  List<PurchaseItem> get purchases => List.unmodifiable(_purchases);

  double get totalPurchases =>
      _purchases.fold(0, (sum, item) => sum + item.amount);

  double get totalPaid =>
      _purchases.fold(0, (sum, item) => sum + item.paidAmount);

  double get totalRemaining =>
      _purchases.fold(0, (sum, item) => sum + item.remainingAmount);

  Future<void> loadFromDb() async {
    final rows = await DaftariDatabase.instance.db.query(
      'purchases',
      orderBy: 'rowid DESC',
    );
    _purchases
      ..clear()
      ..addAll(
        rows.map(
          (r) => PurchaseItem(
            id: r['id'] as String,
            supplier: r['supplier'] as String,
            branch: (r['branch'] as String?) ?? '',
            date: r['date'] as String,
            amount: (r['amount'] as num).toDouble(),
            paidAmount: (r['paid_amount'] as num).toDouble(),
            notes: (r['notes'] as String?) ?? '',
          ),
        ),
      );
    notifyListeners();
  }

  Future<void> addPurchase(PurchaseItem item) async {
    await DaftariDatabase.instance.db.insert(
      'purchases',
      {
        'id': item.id,
        'supplier': item.supplier,
        'branch': item.branch,
        'date': item.date,
        'amount': item.amount,
        'paid_amount': item.paidAmount,
        'notes': item.notes,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _purchases.removeWhere((e) => e.id == item.id);
    _purchases.insert(0, item);
    notifyListeners();
  }

  Future<void> addPayment(String id, double payment) async {
    final idx = _purchases.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    final item = _purchases[idx];
    item.paidAmount = (item.paidAmount + payment).clamp(0, item.amount);
    await DaftariDatabase.instance.db.update(
      'purchases',
      {'paid_amount': item.paidAmount},
      where: 'id = ?',
      whereArgs: [id],
    );
    notifyListeners();
  }

  Future<void> deletePurchase(String id) async {
    await DaftariDatabase.instance.db.delete(
      'purchases',
      where: 'id = ?',
      whereArgs: [id],
    );
    _purchases.removeWhere((e) => e.id == id);
    notifyListeners();
  }
}

// ============================================================================
// نماذج المخازن
// ============================================================================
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

// ============================================================================
// نماذج الصندوق والحسابات البنكية
// ============================================================================
enum CashAccountType { cash, bank }

enum CashTxType { incoming, outgoing, bankDeposit, transfer }

class CashAccount {
  final String id;
  final String name;
  final String branch;
  final CashAccountType type;
  final String maskedNumber;
  double balance;
  bool isActive;

  CashAccount({
    required this.id,
    required this.name,
    required this.branch,
    required this.type,
    this.maskedNumber = '',
    required this.balance,
    this.isActive = true,
  });
}

class CashTransaction {
  final String id;
  final String title;
  final String accountName;
  final String branch;
  final String timeLabel;
  final double amount;
  final CashTxType type;

  CashTransaction({
    required this.id,
    required this.title,
    required this.accountName,
    required this.branch,
    required this.timeLabel,
    required this.amount,
    required this.type,
  });
}

class CashboxStore extends ChangeNotifier {
  static final CashboxStore instance = CashboxStore._internal();
  CashboxStore._internal();

  final List<CashAccount> _accounts = [];
  final List<CashTransaction> _transactions = [];

  List<CashAccount> get accounts => List.unmodifiable(_accounts);
  List<CashTransaction> get transactions => List.unmodifiable(_transactions);

  List<CashAccount> get cashAccounts =>
      _accounts.where((a) => a.type == CashAccountType.cash).toList();

  List<CashAccount> get bankAccounts =>
      _accounts.where((a) => a.type == CashAccountType.bank).toList();

  double totalCash([String? branch]) => _accounts
      .where((a) =>
          a.type == CashAccountType.cash &&
          (branch == null || a.branch == branch))
      .fold(0, (sum, a) => sum + a.balance);

  double totalBank([String? branch]) => _accounts
      .where((a) =>
          a.type == CashAccountType.bank &&
          (branch == null || a.branch == branch))
      .fold(0, (sum, a) => sum + a.balance);

  double incomingSum([String? branch]) => _transactions
      .where((t) =>
          t.type == CashTxType.incoming &&
          (branch == null || t.branch == branch))
      .fold(0, (sum, t) => sum + t.amount);

  double outgoingSum([String? branch]) => _transactions
      .where((t) =>
          t.type == CashTxType.outgoing &&
          (branch == null || t.branch == branch))
      .fold(0, (sum, t) => sum + t.amount);

  double bankDepositSum([String? branch]) => _transactions
      .where((t) =>
          t.type == CashTxType.bankDeposit &&
          (branch == null || t.branch == branch))
      .fold(0, (sum, t) => sum + t.amount);

  Future<void> loadFromDb() async {
    final db = DaftariDatabase.instance.db;
    final accRows = await db.query('cash_accounts', orderBy: 'rowid DESC');
    final txRows = await db.query('cash_transactions', orderBy: 'rowid DESC');

    _accounts
      ..clear()
      ..addAll(
        accRows.map(
          (r) => CashAccount(
            id: r['id'] as String,
            name: r['name'] as String,
            branch: (r['branch'] as String?) ?? '',
            type: (r['type'] as String) == 'bank'
                ? CashAccountType.bank
                : CashAccountType.cash,
            maskedNumber: (r['masked_number'] as String?) ?? '',
            balance: (r['balance'] as num).toDouble(),
            isActive: ((r['is_active'] as int?) ?? 1) == 1,
          ),
        ),
      );

    _transactions
      ..clear()
      ..addAll(
        txRows.map(
          (r) => CashTransaction(
            id: r['id'] as String,
            title: r['title'] as String,
            accountName: r['account_name'] as String,
            branch: (r['branch'] as String?) ?? '',
            timeLabel: r['time_label'] as String,
            amount: (r['amount'] as num).toDouble(),
            type: _txTypeFromDb(r['type'] as String),
          ),
        ),
      );

    notifyListeners();
  }

  Future<void> addAccount(CashAccount account) async {
    await DaftariDatabase.instance.db.insert(
      'cash_accounts',
      {
        'id': account.id,
        'name': account.name,
        'branch': account.branch,
        'type': account.type == CashAccountType.bank ? 'bank' : 'cash',
        'masked_number': account.maskedNumber,
        'balance': account.balance,
        'is_active': account.isActive ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _accounts.removeWhere((a) => a.id == account.id);
    _accounts.insert(0, account);
    notifyListeners();
  }

  Future<void> recordTransaction({
    required String accountId,
    required CashTxType type,
    required double amount,
    required String title,
    String? targetAccountId,
  }) async {
    final idx = _accounts.indexWhere((a) => a.id == accountId);
    if (idx == -1 || amount <= 0) return;

    final source = _accounts[idx];
    final now = TimeOfDay.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    CashAccount? target;
    if (type == CashTxType.incoming) {
      source.balance += amount;
    } else if (type == CashTxType.outgoing) {
      source.balance = (source.balance - amount).clamp(0, double.infinity);
    } else if (type == CashTxType.bankDeposit || type == CashTxType.transfer) {
      source.balance = (source.balance - amount).clamp(0, double.infinity);
      if (targetAccountId != null) {
        final tIdx = _accounts.indexWhere((a) => a.id == targetAccountId);
        if (tIdx != -1) {
          target = _accounts[tIdx];
          target.balance += amount;
        }
      }
    }

    final tx = CashTransaction(
      id: 'TX-${DateTime.now().microsecondsSinceEpoch}',
      title: title.trim().isEmpty ? _defaultTxTitle(type) : title.trim(),
      accountName: source.name,
      branch: source.branch,
      timeLabel: timeStr,
      amount: amount,
      type: type,
    );

    final db = DaftariDatabase.instance.db;
    await db.transaction((txn) async {
      await txn.update(
        'cash_accounts',
        {'balance': source.balance},
        where: 'id = ?',
        whereArgs: [source.id],
      );
      if (target != null) {
        await txn.update(
          'cash_accounts',
          {'balance': target.balance},
          where: 'id = ?',
          whereArgs: [target.id],
        );
      }
      await txn.insert('cash_transactions', {
        'id': tx.id,
        'title': tx.title,
        'account_name': tx.accountName,
        'branch': tx.branch,
        'time_label': tx.timeLabel,
        'amount': tx.amount,
        'type': tx.type.name,
      });
    });

    _transactions.insert(0, tx);
    notifyListeners();
  }

  CashTxType _txTypeFromDb(String raw) {
    switch (raw) {
      case 'incoming':
        return CashTxType.incoming;
      case 'outgoing':
        return CashTxType.outgoing;
      case 'bankDeposit':
        return CashTxType.bankDeposit;
      default:
        return CashTxType.transfer;
    }
  }

  String _defaultTxTitle(CashTxType type) {
    switch (type) {
      case CashTxType.incoming:
        return 'نقد وارد';
      case CashTxType.outgoing:
        return 'نقد منصرف';
      case CashTxType.bankDeposit:
        return 'إيداع بنكي';
      case CashTxType.transfer:
        return 'تحويل بين الحسابات';
    }
  }
}

// ============================================================================
// مخازن البيانات المركزية المرتبطة بـ SQLite (بدون بيانات وهمية)
// ============================================================================
class InvoiceStore extends ChangeNotifier {
  static final InvoiceStore instance = InvoiceStore._internal();
  InvoiceStore._internal();

  final List<InvoiceItem> _invoices = [];

  List<InvoiceItem> get invoices => List.unmodifiable(_invoices);

  double get totalSales => _invoices.fold(0, (sum, item) => sum + item.amount);

  double get totalPaid => _invoices.fold(0, (sum, item) => sum + item.paidAmount);

  double get profitMarginPercent {
    final sales = totalSales;
    if (sales <= 0) return 0;
    return (totalPaid / sales) * 100;
  }

  String get topCustomer {
    if (_invoices.isEmpty) return '-';
    final Map<String, double> totals = {};
    for (final inv in _invoices) {
      totals[inv.customer] = (totals[inv.customer] ?? 0) + inv.amount;
    }
    var best = totals.entries.first;
    for (final e in totals.entries) {
      if (e.value > best.value) best = e;
    }
    return best.key;
  }

  String get topProduct {
    if (_invoices.isEmpty) return '-';
    final Map<String, int> counts = {};
    for (final inv in _invoices) {
      for (final line in inv.items) {
        counts[line.name] = (counts[line.name] ?? 0) + line.quantity;
      }
    }
    if (counts.isEmpty) return '-';
    var best = counts.entries.first;
    for (final e in counts.entries) {
      if (e.value > best.value) best = e;
    }
    return best.key;
  }

  Future<void> loadFromDb() async {
    final db = DaftariDatabase.instance.db;
    final invRows = await db.query('invoices', orderBy: 'rowid DESC');
    final itemRows = await db.query('invoice_items');

    final Map<String, List<InvoiceLineItem>> itemsByInv = {};
    for (final r in itemRows) {
      final invId = r['invoice_id'] as String;
      itemsByInv.putIfAbsent(invId, () => []).add(
            InvoiceLineItem(
              name: r['name'] as String,
              quantity: (r['quantity'] as num).toInt(),
              price: (r['price'] as num).toDouble(),
            ),
          );
    }

    _invoices
      ..clear()
      ..addAll(
        invRows.map(
          (r) => InvoiceItem(
            id: r['id'] as String,
            customer: r['customer'] as String,
            salesRep: (r['sales_rep'] as String?) ?? '',
            branch: (r['branch'] as String?) ?? '',
            date: r['date'] as String,
            amount: (r['amount'] as num).toDouble(),
            paidAmount: (r['paid_amount'] as num).toDouble(),
            discount: (r['discount'] as num?)?.toDouble() ?? 0,
            notes: (r['notes'] as String?) ?? '',
            items: itemsByInv[r['id'] as String] ?? const [],
            status: _statusFromDb(r['status'] as String),
          ),
        ),
      );
    notifyListeners();
  }

  InvoicePaymentStatus _statusFromDb(String raw) {
    switch (raw) {
      case 'paid':
        return InvoicePaymentStatus.paid;
      case 'partial':
        return InvoicePaymentStatus.partial;
      default:
        return InvoicePaymentStatus.overdue;
    }
  }

  List<InvoiceItem> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return invoices;
    return _invoices
        .where(
          (item) =>
              item.customer.toLowerCase().contains(q) ||
              item.id.toLowerCase().contains(q) ||
              item.salesRep.toLowerCase().contains(q) ||
              item.branch.toLowerCase().contains(q) ||
              item.date.toLowerCase().contains(q) ||
              item.notes.toLowerCase().contains(q) ||
              item.items.any((line) => line.name.toLowerCase().contains(q)),
        )
        .toList();
  }

  Future<void> addInvoice(InvoiceItem invoice) async {
    final db = DaftariDatabase.instance.db;
    await db.transaction((txn) async {
      await txn.insert(
        'invoices',
        {
          'id': invoice.id,
          'customer': invoice.customer,
          'sales_rep': invoice.salesRep,
          'branch': invoice.branch,
          'date': invoice.date,
          'amount': invoice.amount,
          'paid_amount': invoice.paidAmount,
          'discount': invoice.discount,
          'notes': invoice.notes,
          'status': invoice.status.name,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.delete(
        'invoice_items',
        where: 'invoice_id = ?',
        whereArgs: [invoice.id],
      );
      for (final line in invoice.items) {
        await txn.insert('invoice_items', {
          'invoice_id': invoice.id,
          'name': line.name,
          'quantity': line.quantity,
          'price': line.price,
        });
      }
    });
    _invoices.removeWhere((e) => e.id == invoice.id);
    _invoices.insert(0, invoice);
    notifyListeners();
  }

  Future<void> togglePaidStatus(String id) async {
    final index = _invoices.indexWhere((e) => e.id == id);
    if (index == -1) return;
    final inv = _invoices[index];
    inv.status = inv.status == InvoicePaymentStatus.paid
        ? InvoicePaymentStatus.overdue
        : InvoicePaymentStatus.paid;
    await DaftariDatabase.instance.db.update(
      'invoices',
      {'status': inv.status.name},
      where: 'id = ?',
      whereArgs: [id],
    );
    notifyListeners();
  }

  Future<void> markSelectedAsPaid() async {
    final db = DaftariDatabase.instance.db;
    await db.transaction((txn) async {
      for (final inv in _invoices) {
        if (inv.selected) {
          inv.status = InvoicePaymentStatus.paid;
          inv.selected = false;
          await txn.update(
            'invoices',
            {'status': InvoicePaymentStatus.paid.name},
            where: 'id = ?',
            whereArgs: [inv.id],
          );
        }
      }
    });
    notifyListeners();
  }

  Future<void> deleteSelected() async {
    final selectedIds =
        _invoices.where((inv) => inv.selected).map((e) => e.id).toList();
    if (selectedIds.isEmpty) return;
    final db = DaftariDatabase.instance.db;
    await db.transaction((txn) async {
      for (final id in selectedIds) {
        await txn.delete('invoices', where: 'id = ?', whereArgs: [id]);
      }
    });
    _invoices.removeWhere((inv) => selectedIds.contains(inv.id));
    notifyListeners();
  }

  void setAllSelected(List<InvoiceItem> target, bool value) {
    for (final inv in target) {
      inv.selected = value;
    }
    notifyListeners();
  }

  Future<void> deleteInvoice(String id) async {
    await DaftariDatabase.instance.db.delete(
      'invoices',
      where: 'id = ?',
      whereArgs: [id],
    );
    _invoices.removeWhere((e) => e.id == id);
    notifyListeners();
  }
}

class WarehouseStore extends ChangeNotifier {
  static final WarehouseStore instance = WarehouseStore._internal();
  WarehouseStore._internal();

  final List<WarehouseItem> _warehouses = [];

  List<WarehouseItem> get warehouses => List.unmodifiable(_warehouses);

  int get totalItems => _warehouses.fold(0, (sum, w) => sum + w.itemsCount);

  double get totalValue => _warehouses.fold(0, (sum, w) => sum + w.value);

  Future<void> loadFromDb() async {
    final rows = await DaftariDatabase.instance.db.query(
      'warehouses',
      orderBy: 'rowid DESC',
    );
    _warehouses
      ..clear()
      ..addAll(
        rows.map(
          (r) => WarehouseItem(
            id: r['id'] as String,
            name: r['name'] as String,
            location: (r['location'] as String?) ?? '',
            itemsCount: (r['items_count'] as num?)?.toInt() ?? 0,
            value: (r['value'] as num?)?.toDouble() ?? 0,
            isAvailable: ((r['is_available'] as int?) ?? 1) == 1,
          ),
        ),
      );
    notifyListeners();
  }

  Future<void> addWarehouse(WarehouseItem item) async {
    await DaftariDatabase.instance.db.insert(
      'warehouses',
      {
        'id': item.id,
        'name': item.name,
        'location': item.location,
        'items_count': item.itemsCount,
        'value': item.value,
        'is_available': item.isAvailable ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _warehouses.removeWhere((w) => w.id == item.id);
    _warehouses.insert(0, item);
    notifyListeners();
  }

  Future<void> toggleAvailability(String id) async {
    final idx = _warehouses.indexWhere((w) => w.id == id);
    if (idx == -1) return;
    final w = _warehouses[idx];
    w.isAvailable = !w.isAvailable;
    await DaftariDatabase.instance.db.update(
      'warehouses',
      {'is_available': w.isAvailable ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
    notifyListeners();
  }

  Future<void> applyMovement({
    required String warehouseId,
    required String type,
    required int qtyDelta,
    required double valueDelta,
    String? targetWarehouseId,
  }) async {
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

    WarehouseItem? target;
    if (type == 'تحويل مخزني' && targetWarehouseId != null) {
      final tIdx = _warehouses.indexWhere((w) => w.id == targetWarehouseId);
      if (tIdx != -1) {
        target = _warehouses[tIdx];
        target.itemsCount += qtyDelta;
        target.value += valueDelta;
      }
    }

    final db = DaftariDatabase.instance.db;
    await db.transaction((txn) async {
      await txn.update(
        'warehouses',
        {'items_count': source.itemsCount, 'value': source.value},
        where: 'id = ?',
        whereArgs: [source.id],
      );
      if (target != null) {
        await txn.update(
          'warehouses',
          {'items_count': target.itemsCount, 'value': target.value},
          where: 'id = ?',
          whereArgs: [target.id],
        );
      }
    });

    notifyListeners();
  }
}

// ============================================================================
// التطبيق الرئيسي والصفحة الرئيسية
// ============================================================================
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
    PurchaseStore.instance.addListener(_onStoreChanged);
  }

  @override
  void dispose() {
    InvoiceStore.instance.removeListener(_onStoreChanged);
    PurchaseStore.instance.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  void _openPage(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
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
                    style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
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
                              child: Text(
                                '${store.invoices.length + PurchaseStore.instance.purchases.length}',
                                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold, height: 1),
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: TextField(
                  textInputAction: TextInputAction.search,
                  onSubmitted: (value) {
                    final q = value.trim();
                    if (q.isNotEmpty) _openPage(SearchResultsPage(query: q));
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _bigButton('المشتريات', Icons.inventory_2_rounded, const Color(0xFFF59E0B), onTap: () => _openPage(const PurchasesPage())),
                  const SizedBox(width: 12),
                  _bigButton('المخازن', Icons.warehouse_rounded, const Color(0xFF7C3AED), onTap: () => _openPage(const WarehousesPage())),
                  const SizedBox(width: 12),
                  _bigButton('المبيعات', Icons.shopping_cart_rounded, const Color(0xFF0B6FE0), onTap: () => _openPage(const SalesPage())),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _bigButton('الصندوق', Icons.account_balance_wallet_rounded, const Color(0xFF16A34A), onTap: () => _openPage(const CashboxPage())),
                  const SizedBox(width: 12),
                  _bigButton('الحسابات', Icons.calculate_rounded, const Color(0xFF0B3B6E), onTap: () => _openPage(const AccountsPage())),
                  const SizedBox(width: 12),
                  const Expanded(child: SizedBox()),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _smallButton('قيد يومي', Icons.receipt_long_rounded, const Color(0xFF7C3AED), onTap: () => _openPage(const DailyJournalPage())),
                  _smallButton('فاتورة جديدة', Icons.add_circle_rounded, const Color(0xFF0B6FE0), onTap: () => _openPage(const NewInvoicePage())),
                  _smallButton('سند قبض', Icons.receipt_rounded, const Color(0xFF16A34A), onTap: () => _openPage(const ReceiptVoucherPage())),
                  _smallButton('عرض سعر', Icons.description_rounded, const Color(0xFFF59E0B), onTap: () => _openPage(const QuotationPage())),
                  _smallButton('كشف حساب', Icons.account_balance_rounded, const Color(0xFF0B3B6E), onTap: () => _openPage(const AccountStatementPage())),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('إجمالي المبيعات', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
                            const SizedBox(height: 4),
                            Text('${store.totalSales.toStringAsFixed(0)} ر.ي', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(20)),
                          child: Text('${store.invoices.length} فاتورة', style: const TextStyle(color: Color(0xFF16A34A), fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const SizedBox(height: 76, width: double.infinity, child: CustomPaint(painter: _ChartPainter(isDarkBackground: false))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('أحدث الفواتير', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                  InkWell(
                    onTap: () => _openPage(const InvoicesPage()),
                    child: const Text('عرض الكل ←', style: TextStyle(color: Color(0xFF0B6FE0), fontWeight: FontWeight.bold, fontSize: 14)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            if (latestInvoices.isEmpty)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: Column(
                  children: [
                    const Icon(Icons.receipt_long_rounded, size: 40, color: Color(0xFF94A3B8)),
                    const SizedBox(height: 8),
                    const Text('لا توجد فواتير بعد', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () => _openPage(const NewInvoicePage()),
                      icon: const Icon(Icons.add),
                      label: const Text('إضافة فاتورة'),
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0B6FE0), foregroundColor: Colors.white),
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
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'الرئيسية'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long_rounded), label: 'الفواتير'),
          BottomNavigationBarItem(icon: Icon(Icons.add_circle_rounded, size: 42, color: Color(0xFF0B6FE0)), label: 'إضافة'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart_rounded), label: 'التقارير'),
          BottomNavigationBarItem(icon: Icon(Icons.settings_rounded), label: 'الإعدادات'),
        ],
      ),
    );
  }

  Widget _bigButton(String title, IconData icon, Color color, {VoidCallback? onTap}) {
    return Expanded(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: SizedBox(
            height: 112,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 46, color: color),
                const SizedBox(height: 8),
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _smallButton(String title, IconData icon, Color color, {VoidCallback? onTap}) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
          Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
        ],
      ),
    );
  }

  Widget _invoiceCard(InvoiceItem inv) {
    final c = _statusColor(inv.status);
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        onTap: () => _openPage(InvoiceDetailsPage(invoice: inv)),
        title: Text(inv.customer, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0B3B6E))),
        subtitle: Text(inv.meta),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: c.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
              child: Text(_statusText(inv.status), style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 4),
            Text(inv.formattedAmount, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

Color _statusColor(InvoicePaymentStatus s) {
  switch (s) {
    case InvoicePaymentStatus.paid:
      return const Color(0xFF16A34A);
    case InvoicePaymentStatus.partial:
      return const Color(0xFFF59E0B);
    case InvoicePaymentStatus.overdue:
      return const Color(0xFFEF4444);
  }
}

String _statusText(InvoicePaymentStatus s) {
  switch (s) {
    case InvoicePaymentStatus.paid:
      return 'مدفوعة';
    case InvoicePaymentStatus.partial:
      return 'جزئية';
    case InvoicePaymentStatus.overdue:
      return 'متأخرة';
  }
}

// ============================================================================
// صفحة الصندوق (مرتبطة بـ SQLite)
// ============================================================================
class CashboxPage extends StatefulWidget {
  const CashboxPage({super.key});

  @override
  State<CashboxPage> createState() => _CashboxPageState();
}

class _CashboxPageState extends State<CashboxPage> {
  String? _selectedBranch;
  bool _showAllCash = false;
  bool _showAllBanks = false;
  int _navIndex = 0;

  @override
  void initState() {
    super.initState();
    CashboxStore.instance.addListener(_onStoreChanged);
  }

  @override
  void dispose() {
    CashboxStore.instance.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  String _fmt(num n) {
    final s = n.toStringAsFixed(0);
    return s.replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},');
  }

  void _open(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  void _openAddAccountDialog() {
    final nameCtrl = TextEditingController();
    final branchCtrl = TextEditingController();
    final balanceCtrl = TextEditingController(text: '0');
    final maskCtrl = TextEditingController();
    CashAccountType type = CashAccountType.cash;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('إضافة حساب نقدي أو بنكي'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<CashAccountType>(
                  value: type,
                  decoration: const InputDecoration(labelText: 'نوع الحساب'),
                  items: const [
                    DropdownMenuItem(value: CashAccountType.cash, child: Text('حساب نقدي')),
                    DropdownMenuItem(value: CashAccountType.bank, child: Text('حساب بنكي')),
                  ],
                  onChanged: (v) => setDialogState(() => type = v ?? CashAccountType.cash),
                ),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم الحساب')),
                TextField(controller: branchCtrl, decoration: const InputDecoration(labelText: 'الفرع')),
                if (type == CashAccountType.bank)
                  TextField(controller: maskCtrl, decoration: const InputDecoration(labelText: 'آخر 4 أرقام (مثال: 4521)')),
                TextField(controller: balanceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الرصيد الافتتاحي (ر.ي)')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                final store = CashboxStore.instance;
                await store.addAccount(
                  CashAccount(
                    id: 'ACC-${DateTime.now().microsecondsSinceEpoch}',
                    name: name,
                    branch: branchCtrl.text.trim(),
                    type: type,
                    maskedNumber: type == CashAccountType.bank ? maskCtrl.text.trim() : '',
                    balance: double.tryParse(balanceCtrl.text.trim()) ?? 0,
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  void _openTxDialog(CashTxType txType) {
    final store = CashboxStore.instance;
    if (store.accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أضف حساباً أولاً لتسجيل حركة مالية')),
      );
      return;
    }

    String sourceId = store.accounts.first.id;
    String? targetId = store.accounts.length > 1 ? store.accounts[1].id : null;
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            txType == CashTxType.incoming
                ? 'نقد وارد'
                : txType == CashTxType.outgoing
                    ? 'نقد منصرف'
                    : txType == CashTxType.bankDeposit
                        ? 'إيداع في البنك'
                        : 'تحويل بين الحسابات',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: sourceId,
                  decoration: const InputDecoration(labelText: 'من حساب'),
                  items: store.accounts.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))).toList(),
                  onChanged: (v) => setDialogState(() {
                    if (v != null) sourceId = v;
                  }),
                ),
                if ((txType == CashTxType.transfer || txType == CashTxType.bankDeposit) && store.accounts.length > 1)
                  DropdownButtonFormField<String>(
                    value: targetId,
                    decoration: const InputDecoration(labelText: 'إلى حساب'),
                    items: store.accounts.where((a) => a.id != sourceId).map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))).toList(),
                    onChanged: (v) => setDialogState(() => targetId = v),
                  ),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'البيان / الوصف')),
                TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ (ر.ي)')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
                if (amount <= 0) return;
                await store.recordTransaction(
                  accountId: sourceId,
                  type: txType,
                  amount: amount,
                  title: titleCtrl.text,
                  targetAccountId: targetId,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('تأكيد'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = CashboxStore.instance;
    final branches = store.accounts.map((a) => a.branch).where((b) => b.isNotEmpty).toSet().toList();

    final cashList = store.cashAccounts.where((a) => _selectedBranch == null || a.branch == _selectedBranch).toList();
    final bankList = store.bankAccounts.where((a) => _selectedBranch == null || a.branch == _selectedBranch).toList();
    final txList = store.transactions.where((t) => _selectedBranch == null || t.branch == _selectedBranch).toList();

    final visibleCash = _showAllCash ? cashList : cashList.take(5).toList();
    final visibleBanks = _showAllBanks ? bankList : bankList.take(3).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F9),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 44, 16, 16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Color(0xFF0A2E5C), Color(0xFF164E8A)], begin: Alignment.topRight, end: Alignment.bottomLeft),
              borderRadius: BorderRadius.only(bottomLeft: Radius.circular(24), bottomRight: Radius.circular(24)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    InkWell(onTap: () => _open(const ProfilePage()), child: const CircleAvatar(radius: 20, backgroundColor: Colors.white, child: Icon(Icons.person, color: Color(0xFF0A2E5C)))),
                    const SizedBox(width: 10),
                    IconButton(onPressed: () => _open(const NotificationsPage()), icon: const Icon(Icons.notifications, color: Colors.white, size: 26)),
                    const Spacer(),
                    const Text('دفتري ERP', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 8),
                    Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6)), child: const Icon(Icons.check, color: Color(0xFF0A2E5C), size: 18)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Spacer(),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('الصندوق', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                        Text('إدارة النقد والحسابات البنكية لكل الفروع', style: TextStyle(color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                    const SizedBox(width: 10),
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_forward_rounded, color: Colors.white)),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _branchChip('كل الفروع', null),
                      ...branches.map((b) => _branchChip(b, b)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                    child: Row(
                      children: [
                        _kpiCol(Icons.upload_rounded, const Color(0xFFEF4444), 'منصرف اليوم', '${_fmt(store.outgoingSum(_selectedBranch))} ر.ي', 'تشغيل ومصروفات'),
                        _vDiv(),
                        _kpiCol(Icons.download_rounded, const Color(0xFF16A34A), 'وارد اليوم', '${_fmt(store.incomingSum(_selectedBranch))} ر.ي', 'من العمليات'),
                        _vDiv(),
                        _kpiCol(Icons.account_balance_wallet_rounded, const Color(0xFF2563EB), 'إجمالي النقد', '${_fmt(store.totalCash(_selectedBranch))} ر.ي', 'متاح الآن'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _actionTile('إيداع بنكي', '${_fmt(store.bankDepositSum(_selectedBranch))} ر.ي', Icons.account_balance_rounded, const Color(0xFF0A2E5C), () => _openTxDialog(CashTxType.bankDeposit))),
                      const SizedBox(width: 8),
                      Expanded(child: _actionTile('نقد منصرف', '${_fmt(store.outgoingSum(_selectedBranch))} ر.ي', Icons.remove_circle_rounded, const Color(0xFFEF4444), () => _openTxDialog(CashTxType.outgoing))),
                      const SizedBox(width: 8),
                      Expanded(child: _actionTile('نقد وارد', '${_fmt(store.incomingSum(_selectedBranch))} ر.ي', Icons.add_circle_rounded, const Color(0xFF16A34A), () => _openTxDialog(CashTxType.incoming))),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      if (cashList.length > 5)
                        InkWell(
                          onTap: () => setState(() => _showAllCash = !_showAllCash),
                          child: Text(_showAllCash ? 'إخفاء' : 'عرض الكل <', style: const TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                      const Spacer(),
                      Text('كل حسابات النقد (${cashList.length})', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                    child: visibleCash.isEmpty
                        ? const Padding(padding: EdgeInsets.all(20), child: Center(child: Text('لا توجد حسابات نقدية مضافة بعد', style: TextStyle(color: Colors.grey))))
                        : Column(children: visibleCash.map((a) => _accountRow(a)).toList()),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      if (bankList.length > 3)
                        InkWell(
                          onTap: () => setState(() => _showAllBanks = !_showAllBanks),
                          child: Text(_showAllBanks ? 'إخفاء' : 'عرض الكل <', style: const TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                      const Spacer(),
                      Text('الحسابات البنكية (${bankList.length})', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                    child: visibleBanks.isEmpty
                        ? const Padding(padding: EdgeInsets.all(20), child: Center(child: Text('لا توجد حسابات بنكية مضافة بعد', style: TextStyle(color: Colors.grey))))
                        : Column(children: visibleBanks.map((a) => _accountRow(a)).toList()),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _openTxDialog(CashTxType.bankDeposit),
                          icon: const Icon(Icons.account_balance_rounded),
                          label: const Text('إيداع في البنك'),
                          style: OutlinedButton.styleFrom(backgroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _openTxDialog(CashTxType.transfer),
                          icon: const Icon(Icons.swap_horiz_rounded),
                          label: const Text('تحويل بين الحسابات'),
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1D63B8), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Row(
                    children: [
                      Text('الكل', style: TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.bold, fontSize: 13)),
                      Spacer(),
                      Text('أحدث الحركات', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                    child: txList.isEmpty
                        ? const Padding(padding: EdgeInsets.all(20), child: Center(child: Text('لا توجد حركات مالية بعد', style: TextStyle(color: Colors.grey))))
                        : Column(
                            children: txList.take(10).map((t) {
                              final isPos = t.type == CashTxType.incoming;
                              return ListTile(
                                leading: Text('${_fmt(t.amount)} ر.ي ${isPos ? "+" : "-"}', style: TextStyle(color: isPos ? const Color(0xFF16A34A) : const Color(0xFFEF4444), fontWeight: FontWeight.bold)),
                                title: Text(t.title, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Text('${t.accountName}${t.branch.isNotEmpty ? " • ${t.branch}" : ""} • ${t.timeLabel}', textAlign: TextAlign.right),
                                trailing: CircleAvatar(radius: 16, backgroundColor: (isPos ? const Color(0xFF16A34A) : const Color(0xFFEF4444)).withValues(alpha: 0.14), child: Icon(isPos ? Icons.arrow_downward : Icons.arrow_upward, size: 16, color: isPos ? const Color(0xFF16A34A) : const Color(0xFFEF4444))),
                              );
                            }).toList(),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddAccountDialog,
        backgroundColor: const Color(0xFF1D63B8),
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _navIndex,
        onTap: (i) {
          setState(() => _navIndex = i);
          if (i == 0) Navigator.pop(context);
          if (i == 1) _open(const InvoicesPage());
          if (i == 2) _openAddAccountDialog();
          if (i == 3) _open(const ReportsPage());
          if (i == 4) _open(const SettingsPage());
        },
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF0B3B6E),
        unselectedItemColor: const Color(0xFF94A3B8),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'الرئيسية'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long_rounded), label: 'الفواتير'),
          BottomNavigationBarItem(icon: Icon(Icons.add_circle_rounded, size: 40, color: Color(0xFF0B6FE0)), label: 'إضافة'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart_rounded), label: 'التقارير'),
          BottomNavigationBarItem(icon: Icon(Icons.settings_rounded), label: 'الإعدادات'),
        ],
      ),
    );
  }

  Widget _branchChip(String label, String? branch) {
    final active = _selectedBranch == branch;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: InkWell(
        onTap: () => setState(() => _selectedBranch = branch),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: active ? Colors.white : Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)),
          child: Text(label, style: TextStyle(color: active ? const Color(0xFF0A2E5C) : Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
        ),
      ),
    );
  }

  Widget _vDiv() => Container(width: 1, height: 64, color: const Color(0xFFE2E8F0));

  Widget _kpiCol(IconData icon, Color color, String title, String value, String sub) {
    return Expanded(
      child: Column(
        children: [
          Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(8)), child: Icon(icon, color: color, size: 18)),
          const SizedBox(height: 6),
          Text(title, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
          Text(value, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
          Text(sub, style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
        ],
      ),
    );
  }

  Widget _actionTile(String title, String value, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(title, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                  Text(value, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: color)),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(icon, color: color, size: 22),
          ],
        ),
      ),
    );
  }

  Widget _accountRow(CashAccount a) {
    final isBank = a.type == CashAccountType.bank;
    return ListTile(
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.chevron_left, color: Colors.grey),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('الرصيد', style: TextStyle(fontSize: 9.5, color: Colors.grey)),
              Text('${_fmt(a.balance)} ر.ي', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            ],
          ),
        ],
      ),
      title: Text(a.name, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (a.maskedNumber.isNotEmpty) Text('**** ${a.maskedNumber}  ', style: const TextStyle(fontSize: 11, color: Colors.grey)),
          if (a.branch.isNotEmpty)
            Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1), decoration: BoxDecoration(color: const Color(0xFFE0F2FE), borderRadius: BorderRadius.circular(6)), child: Text(a.branch, style: const TextStyle(fontSize: 10.5, color: Color(0xFF0369A1)))),
        ],
      ),
      trailing: CircleAvatar(radius: 18, backgroundColor: (isBank ? const Color(0xFF0A2E5C) : const Color(0xFF2563EB)).withValues(alpha: 0.14), child: Icon(isBank ? Icons.account_balance_rounded : Icons.account_balance_wallet_rounded, color: isBank ? const Color(0xFF0A2E5C) : const Color(0xFF2563EB), size: 19)),
    );
  }
}

// ============================================================================
// صفحة المشتريات (مرتبطة بـ SQLite)
// ============================================================================
class PurchasesPage extends StatefulWidget {
  const PurchasesPage({super.key});

  @override
  State<PurchasesPage> createState() => _PurchasesPageState();
}

class _PurchasesPageState extends State<PurchasesPage> {
  final TextEditingController _searchController = TextEditingController();
  String? _selectedBranch;
  PurchasePaymentStatus? _statusFilter;
  String _tab = 'all';
  int _navIndex = 0;

  @override
  void initState() {
    super.initState();
    PurchaseStore.instance.addListener(_onStoreChanged);
  }

  @override
  void dispose() {
    PurchaseStore.instance.removeListener(_onStoreChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  String _fmt(num n) {
    final s = n.toStringAsFixed(0);
    return s.replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},');
  }

  void _open(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final store = PurchaseStore.instance;
    final all = store.purchases;
    final branches = all.map((e) => e.branch).where((e) => e.isNotEmpty).toSet().toList();
    final q = _searchController.text.trim().toLowerCase();

    final filtered = all.where((p) {
      if (_selectedBranch != null && p.branch != _selectedBranch) return false;
      if (_statusFilter != null && p.status != _statusFilter) return false;
      if (_tab == 'cash' && p.status != PurchasePaymentStatus.paid) return false;
      if (_tab == 'credit' && p.status == PurchasePaymentStatus.paid) return false;
      if (q.isNotEmpty) {
        final match = p.supplier.toLowerCase().contains(q) || p.id.toLowerCase().contains(q) || p.branch.toLowerCase().contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F9),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 44, 16, 16),
            decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF0A2E5C), Color(0xFF164E8A)], begin: Alignment.topRight, end: Alignment.bottomLeft), borderRadius: BorderRadius.only(bottomLeft: Radius.circular(24), bottomRight: Radius.circular(24))),
            child: Column(
              children: [
                Row(
                  children: [
                    InkWell(onTap: () => _open(const ProfilePage()), child: const CircleAvatar(radius: 20, backgroundColor: Colors.white, child: Icon(Icons.person, color: Color(0xFF0A2E5C)))),
                    const SizedBox(width: 10),
                    IconButton(onPressed: () => _open(const NotificationsPage()), icon: const Icon(Icons.notifications, color: Colors.white, size: 26)),
                    const Spacer(),
                    const Text('دفتري ERP', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 8),
                    Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6)), child: const Icon(Icons.check, color: Color(0xFF0A2E5C), size: 18)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Spacer(),
                    const Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text('المشتريات', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)), Text('إدارة فواتير الشراء من الموردين', style: TextStyle(color: Colors.white70, fontSize: 12))]),
                    const SizedBox(width: 10),
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_forward_rounded, color: Colors.white)),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [_branchChip('كل الفروع', null), ...branches.map((b) => _branchChip(b, b))])),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                    child: Row(
                      children: [
                        _summaryCol(Icons.hourglass_bottom_rounded, const Color(0xFF2563EB), 'المتبقي للموردين', '${_fmt(store.totalRemaining)} ر.ي', 'مستحق للسداد'),
                        Container(width: 1, height: 64, color: const Color(0xFFE2E8F0)),
                        _summaryCol(Icons.payments_rounded, const Color(0xFF16A34A), 'المدفوع', '${_fmt(store.totalPaid)} ر.ي', 'من الموردين'),
                        Container(width: 1, height: 64, color: const Color(0xFFE2E8F0)),
                        _summaryCol(Icons.shopping_cart_rounded, const Color(0xFFF59E0B), 'إجمالي المشتريات', '${_fmt(store.totalPurchases)} ر.ي', '${all.length} فاتورة'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(padding: const EdgeInsets.symmetric(horizontal: 12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)), child: TextField(controller: _searchController, onChanged: (_) => setState(() {}), decoration: const InputDecoration(border: InputBorder.none, hintText: 'ابحث عن مورد - رقم فاتورة - فرع...', prefixIcon: Icon(Icons.search)))),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      PopupMenuButton<PurchasePaymentStatus?>(
                        onSelected: (v) => setState(() => _statusFilter = v),
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: null, child: Text('جميع الحالات')),
                          PopupMenuItem(value: PurchasePaymentStatus.paid, child: Text('مدفوعة')),
                          PopupMenuItem(value: PurchasePaymentStatus.partial, child: Text('جزئية')),
                          PopupMenuItem(value: PurchasePaymentStatus.unpaid, child: Text('غير مدفوعة')),
                        ],
                        child: Chip(label: const Text('تصفية'), avatar: const Icon(Icons.filter_alt_outlined, size: 16)),
                      ),
                      const Spacer(),
                      _tabChip('آجل', 'credit'),
                      const SizedBox(width: 6),
                      _tabChip('نقدي', 'cash'),
                      const SizedBox(width: 6),
                      _tabChip('الكل ${all.length}', 'all'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (filtered.isEmpty)
                    Container(padding: const EdgeInsets.all(28), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)), child: const Center(child: Text('لا توجد فواتير شراء مسجلة بعد', style: TextStyle(color: Colors.grey))))
                  else
                    ...filtered.map((p) => Card(color: Colors.white, child: ListTile(onTap: () => _open(PurchaseDetailsPage(purchaseId: p.id)), leading: CircleAvatar(child: Text(p.initial)), title: Text(p.supplier, style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text('فاتورة # ${p.id} • ${p.date}'), trailing: Text(p.formattedAmount, style: const TextStyle(fontWeight: FontWeight.w800))))),
                  const SizedBox(height: 14),
                  SizedBox(height: 54, child: ElevatedButton.icon(onPressed: () => _open(const NewPurchasePage()), icon: const Icon(Icons.add_shopping_cart_rounded), label: const Text('إضافة عملية الشراء', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1D63B8), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))))),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _open(const NewPurchasePage()), backgroundColor: const Color(0xFF1D63B8), foregroundColor: Colors.white, icon: const Icon(Icons.add), label: const Text('فاتورة شراء جديدة')),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _navIndex,
        onTap: (i) {
          setState(() => _navIndex = i);
          if (i == 0) Navigator.pop(context);
          if (i == 1) _open(const InvoicesPage());
          if (i == 2) _open(const NewPurchasePage());
          if (i == 3) _open(const ReportsPage());
          if (i == 4) _open(const SettingsPage());
        },
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF0B3B6E),
        unselectedItemColor: const Color(0xFF94A3B8),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'الرئيسية'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long_rounded), label: 'الفواتير'),
          BottomNavigationBarItem(icon: Icon(Icons.add_circle_rounded, size: 40, color: Color(0xFF0B6FE0)), label: 'إضافة'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart_rounded), label: 'التقارير'),
          BottomNavigationBarItem(icon: Icon(Icons.settings_rounded), label: 'الإعدادات'),
        ],
      ),
    );
  }

  Widget _branchChip(String label, String? branch) {
    final active = _selectedBranch == branch;
    return Padding(padding: const EdgeInsets.only(left: 8), child: InkWell(onTap: () => setState(() => _selectedBranch = branch), child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: active ? Colors.white : Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)), child: Text(label, style: TextStyle(color: active ? const Color(0xFF0A2E5C) : Colors.white, fontWeight: FontWeight.bold, fontSize: 12)))));
  }

  Widget _tabChip(String label, String key) {
    final active = _tab == key;
    return InkWell(onTap: () => setState(() => _tab = key), child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: active ? const Color(0xFF0A2E5C) : Colors.white, borderRadius: BorderRadius.circular(20)), child: Text(label, style: TextStyle(color: active ? Colors.white : const Color(0xFF334155), fontWeight: FontWeight.bold, fontSize: 12))));
  }

  Widget _summaryCol(IconData icon, Color color, String title, String value, String sub) {
    return Expanded(child: Column(children: [Icon(icon, color: color, size: 18), const SizedBox(height: 4), Text(title, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))), Text(value, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)), Text(sub, style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)))]));
  }
}

class NewPurchasePage extends StatefulWidget {
  const NewPurchasePage({super.key});

  @override
  State<NewPurchasePage> createState() => _NewPurchasePageState();
}

class _NewPurchasePageState extends State<NewPurchasePage> {
  final _formKey = GlobalKey<FormState>();
  final _idCtrl = TextEditingController();
  final _supplierCtrl = TextEditingController();
  final _branchCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _paidCtrl = TextEditingController(text: '0');

  @override
  void initState() {
    super.initState();
    _idCtrl.text = 'P-${1001 + PurchaseStore.instance.purchases.length}';
  }

  @override
  void dispose() {
    _idCtrl.dispose();
    _supplierCtrl.dispose();
    _branchCtrl.dispose();
    _amountCtrl.dispose();
    _paidCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    final paid = double.tryParse(_paidCtrl.text.trim()) ?? 0;
    final now = DateTime.now();
    final dateStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    await PurchaseStore.instance.addPurchase(
      PurchaseItem(
        id: _idCtrl.text.trim(),
        supplier: _supplierCtrl.text.trim(),
        branch: _branchCtrl.text.trim(),
        date: dateStr,
        amount: amount,
        paidAmount: paid.clamp(0, amount),
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('فاتورة شراء جديدة'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextFormField(controller: _idCtrl, decoration: const InputDecoration(labelText: 'رقم الفاتورة'), validator: (v) => (v == null || v.trim().isEmpty) ? 'مطلوب' : null),
              TextFormField(controller: _supplierCtrl, decoration: const InputDecoration(labelText: 'اسم المورد'), validator: (v) => (v == null || v.trim().isEmpty) ? 'مطلوب' : null),
              TextFormField(controller: _branchCtrl, decoration: const InputDecoration(labelText: 'الفرع')),
              TextFormField(controller: _amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الإجمالي (ر.ي)'), validator: (v) => (double.tryParse(v ?? '') ?? 0) <= 0 ? 'أدخل مبلغاً صحيحاً' : null),
              TextFormField(controller: _paidCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المدفوع (ر.ي)')),
              const SizedBox(height: 18),
              ElevatedButton(onPressed: _save, child: const Text('حفظ فاتورة الشراء')),
            ],
          ),
        ),
      ),
    );
  }
}

class PurchaseDetailsPage extends StatefulWidget {
  final String purchaseId;
  const PurchaseDetailsPage({super.key, required this.purchaseId});

  @override
  State<PurchaseDetailsPage> createState() => _PurchaseDetailsPageState();
}

class _PurchaseDetailsPageState extends State<PurchaseDetailsPage> {
  final _payCtrl = TextEditingController();

  @override
  void dispose() {
    _payCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = PurchaseStore.instance.purchases.firstWhere((e) => e.id == widget.purchaseId);
    return Scaffold(
      appBar: AppBar(title: Text('فاتورة ${p.id}'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(p.supplier, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text('الإجمالي: ${p.formattedAmount}'),
            Text('المدفوع: ${p.formattedPaid}'),
            Text('المتبقي: ${p.formattedRemaining}'),
            if (p.remainingAmount > 0) ...[
              TextField(controller: _payCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'دفعة جديدة')),
              ElevatedButton(
                onPressed: () async {
                  final v = double.tryParse(_payCtrl.text.trim()) ?? 0;
                  if (v <= 0) return;
                  await PurchaseStore.instance.addPayment(p.id, v);
                  _payCtrl.clear();
                  if (mounted) setState(() {});
                },
                child: const Text('تسجيل دفعة'),
              ),
            ],
            OutlinedButton(
              onPressed: () async {
                await PurchaseStore.instance.deletePurchase(p.id);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('حذف الفاتورة', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// صفحة المبيعات (مرتبطة بـ SQLite)
// ============================================================================
class SalesPage extends StatefulWidget {
  const SalesPage({super.key});

  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  final TextEditingController _searchController = TextEditingController();
  String _period = 'weekly';
  final InvoicePaymentStatus? _statusFilter = null;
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
    final filtered = store.search(_searchController.text).where((inv) {
      if (_statusFilter != null && inv.status != _statusFilter) return false;
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF1F4F8),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 42, 16, 16),
            decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF0A2E5C), Color(0xFF155E9C)], begin: Alignment.topRight, end: Alignment.bottomLeft)),
            child: Row(
              children: [
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
                const Spacer(),
                const Text('المبيعات', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      _kpiCard('إجمالي المبيعات', '${store.totalSales.toStringAsFixed(0)} ر.ي'),
                      const SizedBox(width: 8),
                      _kpiCard('نسبة التحصيل', '${store.profitMarginPercent.toStringAsFixed(1)}%'),
                      const SizedBox(width: 8),
                      _kpiCard('أفضل عميل', store.topCustomer),
                      const SizedBox(width: 8),
                      _kpiCard('الأكثر مبيعاً', store.topProduct),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            ChoiceChip(label: const Text('أسبوعي'), selected: _period == 'weekly', onSelected: (_) => setState(() => _period = 'weekly')),
                            const SizedBox(width: 6),
                            ChoiceChip(label: const Text('شهري'), selected: _period == 'monthly', onSelected: (_) => setState(() => _period = 'monthly')),
                            const SizedBox(width: 6),
                            ChoiceChip(label: const Text('سنوي'), selected: _period == 'yearly', onSelected: (_) => setState(() => _period = 'yearly')),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const SizedBox(height: 100, width: double.infinity, child: CustomPaint(painter: _ChartPainter(isDarkBackground: false))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(filled: true, fillColor: Colors.white, hintText: 'ابحث برقم فاتورة، عميل...', prefixIcon: const Icon(Icons.search), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
                  ),
                  const SizedBox(height: 10),
                  if (filtered.isEmpty)
                    const Padding(padding: EdgeInsets.all(24), child: Text('لا توجد فواتير مسجلة بعد', style: TextStyle(color: Colors.grey)))
                  else
                    ...filtered.map((inv) => Card(color: Colors.white, child: ListTile(onTap: () => _open(InvoiceDetailsPage(invoice: inv)), title: Text(inv.customer), subtitle: Text(inv.meta), trailing: Text(inv.formattedAmount)))),
                  const SizedBox(height: 12),
                  SizedBox(width: double.infinity, height: 50, child: ElevatedButton.icon(onPressed: () => _open(const NewInvoicePage()), icon: const Icon(Icons.add_circle_outline), label: const Text('إضافة عملية بيع'), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1D63B8), foregroundColor: Colors.white))),
                ],
              ),
            ),
          ),
        ],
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
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'الرئيسية'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long_rounded), label: 'الفواتير'),
          BottomNavigationBarItem(icon: Icon(Icons.add_circle_rounded), label: 'إضافة'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart_rounded), label: 'التقارير'),
          BottomNavigationBarItem(icon: Icon(Icons.settings_rounded), label: 'الإعدادات'),
        ],
      ),
    );
  }

  Widget _kpiCard(String title, String value) {
    return Expanded(child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)), child: Column(children: [Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: Colors.grey)), Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold))])));
  }
}

// ============================================================================
// صفحة المخازن (مرتبطة بـ SQLite)
// ============================================================================
class WarehousesPage extends StatefulWidget {
  const WarehousesPage({super.key});

  @override
  State<WarehousesPage> createState() => _WarehousesPageState();
}

class _WarehousesPageState extends State<WarehousesPage> {
  final TextEditingController _searchController = TextEditingController();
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

  void _openAddWarehouseDialog() {
    final nameCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    final itemsCtrl = TextEditingController(text: '0');
    final valCtrl = TextEditingController(text: '0');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة مخزن جديد'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم المخزن')),
            TextField(controller: locCtrl, decoration: const InputDecoration(labelText: 'الموقع')),
            TextField(controller: itemsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'عدد الأصناف')),
            TextField(controller: valCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'قيمة المخزون (ر.ي)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              final store = WarehouseStore.instance;
              await store.addWarehouse(
                WarehouseItem(
                  id: 'WH-${DateTime.now().microsecondsSinceEpoch}',
                  name: name,
                  location: locCtrl.text.trim(),
                  itemsCount: int.tryParse(itemsCtrl.text.trim()) ?? 0,
                  value: double.tryParse(valCtrl.text.trim()) ?? 0,
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  void _openMovementDialog(String type) {
    final store = WarehouseStore.instance;
    if (store.warehouses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('أضف مخزناً أولاً')));
      return;
    }
    String selectedId = store.warehouses.first.id;
    final qtyCtrl = TextEditingController(text: '0');
    final valCtrl = TextEditingController(text: '0');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(type),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: selectedId,
                items: store.warehouses.map((w) => DropdownMenuItem(value: w.id, child: Text(w.name))).toList(),
                onChanged: (v) => setDialogState(() => selectedId = v ?? selectedId),
              ),
              TextField(controller: qtyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الكمية')),
              TextField(controller: valCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'القيمة')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                await store.applyMovement(
                  warehouseId: selectedId,
                  type: type,
                  qtyDelta: int.tryParse(qtyCtrl.text.trim()) ?? 0,
                  valueDelta: double.tryParse(valCtrl.text.trim()) ?? 0,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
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
    final q = _searchController.text.trim().toLowerCase();
    final filtered = store.warehouses.where((w) => q.isEmpty || w.name.toLowerCase().contains(q)).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('المخازن'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            TextField(controller: _searchController, onChanged: (_) => setState(() {}), decoration: const InputDecoration(filled: true, fillColor: Colors.white, hintText: 'ابحث عن مخزن...', prefixIcon: Icon(Icons.search))),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              children: [
                _opBtn('صرف مخزني', Icons.outbox_rounded, () => _openMovementDialog('صرف مخزني')),
                _opBtn('توريد مخزني', Icons.move_to_inbox_rounded, () => _openMovementDialog('توريد مخزني')),
                _opBtn('تحويل مخزني', Icons.swap_horiz_rounded, () => _openMovementDialog('تحويل مخزني')),
                _opBtn('تسوية مخزنية', Icons.balance_rounded, () => _openMovementDialog('تسوية مخزنية')),
                _opBtn('إضافة مخزن', Icons.add_business_rounded, _openAddWarehouseDialog),
                _opBtn('جرد مخزني', Icons.fact_check_rounded, () => _openMovementDialog('جرد مخزني')),
              ],
            ),
            const SizedBox(height: 12),
            if (filtered.isEmpty)
              const Padding(padding: EdgeInsets.all(24), child: Text('لا توجد مخازن مضافة بعد', style: TextStyle(color: Colors.grey)))
            else
              ...filtered.map((w) => Card(color: Colors.white, child: ListTile(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => WarehouseDetailsPage(warehouseId: w.id))), title: Text(w.name, style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text('${w.location} • ${w.itemsCount} صنف'), trailing: Text('${w.value.toStringAsFixed(0)} ر.ي')))),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _navIndex,
        onTap: (i) {
          setState(() => _navIndex = i);
          if (i == 0) Navigator.pop(context);
          if (i == 2) _openAddWarehouseDialog();
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.warehouse_rounded), label: 'المخازن'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart_rounded), label: 'التقارير'),
          BottomNavigationBarItem(icon: Icon(Icons.add_circle_rounded), label: 'إضافة'),
        ],
      ),
    );
  }

  Widget _opBtn(String title, IconData icon, VoidCallback onTap) {
    return InkWell(onTap: onTap, child: Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, color: const Color(0xFF0B3B6E)), const SizedBox(height: 6), Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))])));
  }
}

class WarehouseDetailsPage extends StatefulWidget {
  final String warehouseId;
  const WarehouseDetailsPage({super.key, required this.warehouseId});

  @override
  State<WarehouseDetailsPage> createState() => _WarehouseDetailsPageState();
}

class _WarehouseDetailsPageState extends State<WarehouseDetailsPage> {
  @override
  Widget build(BuildContext context) {
    final w = WarehouseStore.instance.warehouses.firstWhere((e) => e.id == widget.warehouseId);
    return Scaffold(
      appBar: AppBar(title: Text(w.name), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('الموقع: ${w.location}'),
            Text('عدد الأصناف: ${w.itemsCount}'),
            Text('قيمة المخزون: ${w.value.toStringAsFixed(0)} ر.ي'),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () async {
                await WarehouseStore.instance.toggleAvailability(w.id);
                if (mounted) setState(() {});
              },
              child: Text(w.isAvailable ? 'تحويل إلى قيد الجرد' : 'تحويل إلى متاح'),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// الرسم البياني وشاشات الفواتير والصفحات الفرعية
// ============================================================================
class _ChartPainter extends CustomPainter {
  final bool isDarkBackground;
  const _ChartPainter({this.isDarkBackground = false});

  @override
  void paint(Canvas canvas, Size size) {
    final lineColor = isDarkBackground ? Colors.white : const Color(0xFF1D63B8);
    final fillColor = isDarkBackground ? Colors.white.withValues(alpha: 0.18) : const Color(0xFF1D63B8).withValues(alpha: 0.12);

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
      final cx = (p0.dx + p1.dx) / 2;
      path.cubicTo(cx, p0.dy, cx, p1.dy, p1.dx, p1.dy);
    }

    final fillPath = Path.from(path)..lineTo(size.width, size.height)..lineTo(0, size.height)..close();
    canvas.drawPath(fillPath, Paint()..color = fillColor);
    canvas.drawPath(path, Paint()..color = lineColor..strokeWidth = 3..style = PaintingStyle.stroke..strokeCap = StrokeCap.round);
    canvas.drawCircle(points.last, 4.5, Paint()..color = lineColor);
  }

  @override
  bool shouldRepaint(covariant _ChartPainter oldDelegate) => oldDelegate.isDarkBackground != isDarkBackground;
}

class NewInvoicePage extends StatefulWidget {
  const NewInvoicePage({super.key});

  @override
  State<NewInvoicePage> createState() => _NewInvoicePageState();
}

class _NewInvoicePageState extends State<NewInvoicePage> {
  final _formKey = GlobalKey<FormState>();
  final _customerController = TextEditingController();
  final _repController = TextEditingController();
  final _branchController = TextEditingController();
  final _idController = TextEditingController();
  final _itemNameController = TextEditingController();
  final _itemQtyController = TextEditingController(text: '1');
  final _itemPriceController = TextEditingController();
  final List<InvoiceLineItem> _lineItems = [];
  InvoicePaymentStatus _status = InvoicePaymentStatus.paid;

  @override
  void initState() {
    super.initState();
    _idController.text = 'S-${1001 + InvoiceStore.instance.invoices.length}';
  }

  @override
  void dispose() {
    _customerController.dispose();
    _repController.dispose();
    _branchController.dispose();
    _idController.dispose();
    _itemNameController.dispose();
    _itemQtyController.dispose();
    _itemPriceController.dispose();
    super.dispose();
  }

  double get _grandTotal => _lineItems.fold(0, (sum, item) => sum + item.total);

  void _addLineItem() {
    final name = _itemNameController.text.trim();
    final qty = int.tryParse(_itemQtyController.text.trim()) ?? 1;
    final price = double.tryParse(_itemPriceController.text.trim()) ?? 0;
    if (name.isEmpty || qty <= 0 || price <= 0) return;
    setState(() {
      _lineItems.add(InvoiceLineItem(name: name, quantity: qty, price: price));
      _itemNameController.clear();
      _itemQtyController.text = '1';
      _itemPriceController.clear();
    });
  }

  Future<void> _saveInvoice() async {
    if (!_formKey.currentState!.validate() || _lineItems.isEmpty) return;
    final now = DateTime.now();
    final dateStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final paidAmount = _status == InvoicePaymentStatus.paid ? _grandTotal : (_status == InvoicePaymentStatus.partial ? _grandTotal * 0.5 : 0.0);

    await InvoiceStore.instance.addInvoice(
      InvoiceItem(
        id: _idController.text.trim(),
        customer: _customerController.text.trim(),
        salesRep: _repController.text.trim(),
        branch: _branchController.text.trim(),
        date: dateStr,
        amount: _grandTotal,
        paidAmount: paidAmount,
        items: List<InvoiceLineItem>.from(_lineItems),
        status: _status,
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('فاتورة جديدة'), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextFormField(controller: _idController, decoration: const InputDecoration(labelText: 'رقم الفاتورة'), validator: (v) => (v == null || v.trim().isEmpty) ? 'مطلوب' : null),
              TextFormField(controller: _customerController, decoration: const InputDecoration(labelText: 'اسم العميل'), validator: (v) => (v == null || v.trim().isEmpty) ? 'مطلوب' : null),
              TextFormField(controller: _repController, decoration: const InputDecoration(labelText: 'المندوب')),
              TextFormField(controller: _branchController, decoration: const InputDecoration(labelText: 'الفرع')),
              TextField(controller: _itemNameController, decoration: const InputDecoration(labelText: 'اسم الصنف')),
              Row(
                children: [
                  Expanded(child: TextField(controller: _itemQtyController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الكمية'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: _itemPriceController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'السعر'))),
                ],
              ),
              ElevatedButton(onPressed: _addLineItem, child: const Text('إضافة الصنف')),
              ..._lineItems.map((e) => ListTile(title: Text(e.name), trailing: Text('${e.total.toStringAsFixed(0)} ر.ي'))),
              DropdownButtonFormField<InvoicePaymentStatus>(
                value: _status,
                decoration: const InputDecoration(labelText: 'حالة الدفع'),
                items: const [
                  DropdownMenuItem(value: InvoicePaymentStatus.paid, child: Text('مدفوعة')),
                  DropdownMenuItem(value: InvoicePaymentStatus.partial, child: Text('جزئية')),
                  DropdownMenuItem(value: InvoicePaymentStatus.overdue, child: Text('متأخرة')),
                ],
                onChanged: (v) => setState(() => _status = v ?? InvoicePaymentStatus.paid),
              ),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _saveInvoice, child: const Text('حفظ الفاتورة')),
            ],
          ),
        ),
      ),
    );
  }
}

class AccountsPage extends StatelessWidget {
  const AccountsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('الحسابات')), body: const Center(child: Text('الحسابات')));
}

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('الإشعارات')), body: const Center(child: Text('لا توجد إشعارات جديدة')));
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('الملف الشخصي')), body: const Center(child: Text('الملف الشخصي')));
}

class SearchResultsPage extends StatelessWidget {
  final String query;
  const SearchResultsPage({super.key, required this.query});
  @override
  Widget build(BuildContext context) {
    final results = InvoiceStore.instance.search(query);
    return Scaffold(
      appBar: AppBar(title: Text('نتائج البحث: $query')),
      body: results.isEmpty
          ? Center(child: Text('لا توجد نتائج مطابقة لـ "$query"'))
          : ListView.builder(itemCount: results.length, itemBuilder: (_, i) => ListTile(title: Text(results[i].customer), subtitle: Text(results[i].meta), trailing: Text(results[i].formattedAmount))),
    );
  }
}

class DailyJournalPage extends StatelessWidget {
  const DailyJournalPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('قيد يومي')), body: const Center(child: Text('قيد يومي')));
}

class ReceiptVoucherPage extends StatelessWidget {
  const ReceiptVoucherPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('سند قبض')), body: const Center(child: Text('سند قبض')));
}

class QuotationPage extends StatelessWidget {
  const QuotationPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('عرض سعر')), body: const Center(child: Text('عرض سعر')));
}

class AccountStatementPage extends StatelessWidget {
  const AccountStatementPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('كشف حساب')), body: const Center(child: Text('كشف حساب')));
}

class InvoicesPage extends StatelessWidget {
  const InvoicesPage({super.key});
  @override
  Widget build(BuildContext context) {
    final invoices = InvoiceStore.instance.invoices;
    return Scaffold(
      appBar: AppBar(title: const Text('الفواتير')),
      body: ListView.builder(
        itemCount: invoices.length,
        itemBuilder: (_, i) => ListTile(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => InvoiceDetailsPage(invoice: invoices[i]))),
          title: Text(invoices[i].customer),
          subtitle: Text(invoices[i].meta),
          trailing: Text(invoices[i].formattedAmount),
        ),
      ),
    );
  }
}

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('التقارير')), body: const Center(child: Text('التقارير')));
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('الإعدادات')), body: const Center(child: Text('الإعدادات')));
}

class InvoiceDetailsPage extends StatefulWidget {
  final InvoiceItem invoice;
  const InvoiceDetailsPage({super.key, required this.invoice});

  @override
  State<InvoiceDetailsPage> createState() => _InvoiceDetailsPageState();
}

class _InvoiceDetailsPageState extends State<InvoiceDetailsPage> {
  @override
  Widget build(BuildContext context) {
    final inv = widget.invoice;
    final color = _statusColor(inv.status);
    return Scaffold(
      appBar: AppBar(title: Text(inv.id), backgroundColor: const Color(0xFF0B3B6E), foregroundColor: Colors.white),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(inv.customer, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    Text(inv.meta, style: const TextStyle(color: Colors.grey)),
                    const SizedBox(height: 12),
                    Text('المبلغ: ${inv.formattedAmount}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('الحالة: ${_statusText(inv.status)}', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: () async {
                await InvoiceStore.instance.togglePaidStatus(inv.id);
                if (mounted) setState(() {});
              },
              icon: const Icon(Icons.sync_rounded),
              label: const Text('تغيير حالة الدفع'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                await InvoiceStore.instance.deleteInvoice(inv.id);
                if (context.mounted) Navigator.pop(context);
              },
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
              label: const Text('حذف الفاتورة', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ),
    );
  }
}
