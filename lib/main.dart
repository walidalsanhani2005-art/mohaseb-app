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
  String dbPath = '';
  Database get db => _db!;

  Future<void> init() async {
    if (_db != null) return;
    final dir = await getDatabasesPath();
    dbPath = p.join(dir, 'daftari_erp.db');

    _db = await openDatabase(
      dbPath,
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

        await database.execute('''
          CREATE TABLE accounts (
            id TEXT PRIMARY KEY,
            code TEXT NOT NULL,
            name TEXT NOT NULL,
            category TEXT NOT NULL,
            balance REAL NOT NULL DEFAULT 0
          )
        ''');

        await database.execute('''
          CREATE TABLE journal_entries (
            id TEXT PRIMARY KEY,
            date TEXT NOT NULL,
            description TEXT NOT NULL,
            debit_account TEXT NOT NULL,
            credit_account TEXT NOT NULL,
            amount REAL NOT NULL
          )
        ''');

        await database.execute('''
          CREATE TABLE vouchers (
            id TEXT PRIMARY KEY,
            party TEXT NOT NULL,
            account_name TEXT NOT NULL,
            date TEXT NOT NULL,
            amount REAL NOT NULL,
            notes TEXT NOT NULL DEFAULT ''
          )
        ''');

        await database.execute('''
          CREATE TABLE quotations (
            id TEXT PRIMARY KEY,
            customer TEXT NOT NULL,
            date TEXT NOT NULL,
            amount REAL NOT NULL,
            notes TEXT NOT NULL DEFAULT ''
          )
        ''');

        await database.execute('''
          CREATE TABLE app_settings (
            k TEXT PRIMARY KEY,
            v TEXT NOT NULL
          )
        ''');
      },
    );

    await Future.wait([
      InvoiceStore.instance.loadFromDb(),
      PurchaseStore.instance.loadFromDb(),
      WarehouseStore.instance.loadFromDb(),
      CashboxStore.instance.loadFromDb(),
      AccountingStore.instance.loadFromDb(),
      SettingsStore.instance.loadFromDb(),
    ]);
  }
}

// ============================================================================
// النماذج والمخازن المرتبطة بـ SQLite (بدون بيانات وهمية)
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

  String get initial => customer.trim().isNotEmpty ? customer.trim()[0] : 'ف';
  String get meta => '$id • $date';
  String get formattedAmount => '${amount.toStringAsFixed(0)} ر.ي';
}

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

class WarehouseItem {
  final String id;
  final String name;
  final String location;
  int itemsCount;
  double value;
  bool isAvailable;

  WarehouseItem({
    required this.id,
    required this.name,
    required this.location,
    required this.itemsCount,
    required this.value,
    this.isAvailable = true,
  });
}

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

class LedgerAccount {
  final String id;
  final String code;
  final String name;
  final String category;
  double balance;

  LedgerAccount({
    required this.id,
    required this.code,
    required this.name,
    required this.category,
    required this.balance,
  });
}

class JournalEntry {
  final String id;
  final String date;
  final String description;
  final String debitAccount;
  final String creditAccount;
  final double amount;

  JournalEntry({
    required this.id,
    required this.date,
    required this.description,
    required this.debitAccount,
    required this.creditAccount,
    required this.amount,
  });
}

class VoucherRecord {
  final String id;
  final String party;
  final String accountName;
  final String date;
  final double amount;
  final String notes;

  VoucherRecord({
    required this.id,
    required this.party,
    required this.accountName,
    required this.date,
    required this.amount,
    this.notes = '',
  });
}

class QuotationRecord {
  final String id;
  final String customer;
  final String date;
  final double amount;
  final String notes;

  QuotationRecord({
    required this.id,
    required this.customer,
    required this.date,
    required this.amount,
    this.notes = '',
  });
}

class InvoiceStore extends ChangeNotifier {
  static final InvoiceStore instance = InvoiceStore._internal();
  InvoiceStore._internal();

  final List<InvoiceItem> _invoices = [];
  List<InvoiceItem> get invoices => List.unmodifiable(_invoices);

  double get totalSales => _invoices.fold(0, (s, e) => s + e.amount);
  double get totalPaid => _invoices.fold(0, (s, e) => s + e.paidAmount);
  double get profitMarginPercent =>
      totalSales <= 0 ? 0 : (totalPaid / totalSales) * 100;

  String get topCustomer {
    if (_invoices.isEmpty) return '-';
    final Map<String, double> m = {};
    for (final i in _invoices) {
      m[i.customer] = (m[i.customer] ?? 0) + i.amount;
    }
    var best = m.entries.first;
    for (final e in m.entries) {
      if (e.value > best.value) best = e;
    }
    return best.key;
  }

  String get topProduct {
    if (_invoices.isEmpty) return '-';
    final Map<String, int> m = {};
    for (final i in _invoices) {
      for (final l in i.items) {
        m[l.name] = (m[l.name] ?? 0) + l.quantity;
      }
    }
    if (m.isEmpty) return '-';
    var best = m.entries.first;
    for (final e in m.entries) {
      if (e.value > best.value) best = e;
    }
    return best.key;
  }

  Future<void> loadFromDb() async {
    final db = DaftariDatabase.instance.db;
    final rows = await db.query('invoices', orderBy: 'rowid DESC');
    final itemRows = await db.query('invoice_items');
    final Map<String, List<InvoiceLineItem>> map = {};
    for (final r in itemRows) {
      map.putIfAbsent(r['invoice_id'] as String, () => []).add(
            InvoiceLineItem(
              name: r['name'] as String,
              quantity: (r['quantity'] as num).toInt(),
              price: (r['price'] as num).toDouble(),
            ),
          );
    }
    _invoices
      ..clear()
      ..addAll(rows.map((r) => InvoiceItem(
            id: r['id'] as String,
            customer: r['customer'] as String,
            salesRep: (r['sales_rep'] as String?) ?? '',
            branch: (r['branch'] as String?) ?? '',
            date: r['date'] as String,
            amount: (r['amount'] as num).toDouble(),
            paidAmount: (r['paid_amount'] as num).toDouble(),
            discount: (r['discount'] as num?)?.toDouble() ?? 0,
            notes: (r['notes'] as String?) ?? '',
            items: map[r['id'] as String] ?? const [],
            status: _statusFromDb(r['status'] as String),
          )));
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

  List<InvoiceItem> search(String q) {
    final s = q.trim().toLowerCase();
    if (s.isEmpty) return invoices;
    return _invoices
        .where((i) =>
            i.customer.toLowerCase().contains(s) ||
            i.id.toLowerCase().contains(s) ||
            i.branch.toLowerCase().contains(s) ||
            i.salesRep.toLowerCase().contains(s) ||
            i.items.any((l) => l.name.toLowerCase().contains(s)))
        .toList();
  }

  Future<void> addInvoice(InvoiceItem inv) async {
    final db = DaftariDatabase.instance.db;
    await db.transaction((txn) async {
      await txn.insert(
        'invoices',
        {
          'id': inv.id,
          'customer': inv.customer,
          'sales_rep': inv.salesRep,
          'branch': inv.branch,
          'date': inv.date,
          'amount': inv.amount,
          'paid_amount': inv.paidAmount,
          'discount': inv.discount,
          'notes': inv.notes,
          'status': inv.status.name,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.delete('invoice_items', where: 'invoice_id = ?', whereArgs: [inv.id]);
      for (final l in inv.items) {
        await txn.insert('invoice_items', {
          'invoice_id': inv.id,
          'name': l.name,
          'quantity': l.quantity,
          'price': l.price,
        });
      }
    });
    _invoices.removeWhere((e) => e.id == inv.id);
    _invoices.insert(0, inv);
    notifyListeners();
  }

  Future<void> togglePaidStatus(String id) async {
    final idx = _invoices.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    final inv = _invoices[idx];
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
          await txn.update('invoices', {'status': InvoicePaymentStatus.paid.name}, where: 'id = ?', whereArgs: [inv.id]);
        }
      }
    });
    notifyListeners();
  }

  Future<void> deleteSelected() async {
    final ids = _invoices.where((e) => e.selected).map((e) => e.id).toList();
    if (ids.isEmpty) return;
    final db = DaftariDatabase.instance.db;
    await db.transaction((txn) async {
      for (final id in ids) {
        await txn.delete('invoices', where: 'id = ?', whereArgs: [id]);
      }
    });
    _invoices.removeWhere((e) => ids.contains(e.id));
    notifyListeners();
  }

  void setAllSelected(List<InvoiceItem> target, bool v) {
    for (final i in target) {
      i.selected = v;
    }
    notifyListeners();
  }

  Future<void> deleteInvoice(String id) async {
    await DaftariDatabase.instance.db.delete('invoices', where: 'id = ?', whereArgs: [id]);
    _invoices.removeWhere((e) => e.id == id);
    notifyListeners();
  }
}

class PurchaseStore extends ChangeNotifier {
  static final PurchaseStore instance = PurchaseStore._internal();
  PurchaseStore._internal();

  final List<PurchaseItem> _purchases = [];
  List<PurchaseItem> get purchases => List.unmodifiable(_purchases);

  double get totalPurchases => _purchases.fold(0, (s, e) => s + e.amount);
  double get totalPaid => _purchases.fold(0, (s, e) => s + e.paidAmount);
  double get totalRemaining => _purchases.fold(0, (s, e) => s + e.remainingAmount);

  Future<void> loadFromDb() async {
    final rows = await DaftariDatabase.instance.db.query('purchases', orderBy: 'rowid DESC');
    _purchases
      ..clear()
      ..addAll(rows.map((r) => PurchaseItem(
            id: r['id'] as String,
            supplier: r['supplier'] as String,
            branch: (r['branch'] as String?) ?? '',
            date: r['date'] as String,
            amount: (r['amount'] as num).toDouble(),
            paidAmount: (r['paid_amount'] as num).toDouble(),
            notes: (r['notes'] as String?) ?? '',
          )));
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
    final pItem = _purchases[idx];
    pItem.paidAmount = (pItem.paidAmount + payment).clamp(0, pItem.amount);
    await DaftariDatabase.instance.db.update('purchases', {'paid_amount': pItem.paidAmount}, where: 'id = ?', whereArgs: [id]);
    notifyListeners();
  }

  Future<void> deletePurchase(String id) async {
    await DaftariDatabase.instance.db.delete('purchases', where: 'id = ?', whereArgs: [id]);
    _purchases.removeWhere((e) => e.id == id);
    notifyListeners();
  }
}

class WarehouseStore extends ChangeNotifier {
  static final WarehouseStore instance = WarehouseStore._internal();
  WarehouseStore._internal();

  final List<WarehouseItem> _warehouses = [];
  List<WarehouseItem> get warehouses => List.unmodifiable(_warehouses);

  Future<void> loadFromDb() async {
    final rows = await DaftariDatabase.instance.db.query('warehouses', orderBy: 'rowid DESC');
    _warehouses
      ..clear()
      ..addAll(rows.map((r) => WarehouseItem(
            id: r['id'] as String,
            name: r['name'] as String,
            location: (r['location'] as String?) ?? '',
            itemsCount: (r['items_count'] as num?)?.toInt() ?? 0,
            value: (r['value'] as num?)?.toDouble() ?? 0,
            isAvailable: ((r['is_available'] as int?) ?? 1) == 1,
          )));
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
    await DaftariDatabase.instance.db.update('warehouses', {'is_available': w.isAvailable ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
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
    final src = _warehouses[idx];
    if (type == 'صرف مخزني' || type == 'تحويل مخزني') {
      src.itemsCount = (src.itemsCount - qtyDelta).clamp(0, 999999999);
      src.value = (src.value - valueDelta).clamp(0, double.infinity);
    } else if (type == 'توريد مخزني') {
      src.itemsCount += qtyDelta;
      src.value += valueDelta;
    } else {
      src.itemsCount = qtyDelta.clamp(0, 999999999);
      src.value = valueDelta.clamp(0, double.infinity);
    }
    WarehouseItem? dst;
    if (type == 'تحويل مخزني' && targetWarehouseId != null) {
      final tIdx = _warehouses.indexWhere((w) => w.id == targetWarehouseId);
      if (tIdx != -1) {
        dst = _warehouses[tIdx];
        dst.itemsCount += qtyDelta;
        dst.value += valueDelta;
      }
    }
    await DaftariDatabase.instance.db.transaction((txn) async {
      await txn.update('warehouses', {'items_count': src.itemsCount, 'value': src.value}, where: 'id = ?', whereArgs: [src.id]);
      if (dst != null) {
        await txn.update('warehouses', {'items_count': dst.itemsCount, 'value': dst.value}, where: 'id = ?', whereArgs: [dst.id]);
      }
    });
    notifyListeners();
  }
}

class CashboxStore extends ChangeNotifier {
  static final CashboxStore instance = CashboxStore._internal();
  CashboxStore._internal();

  final List<CashAccount> _accounts = [];
  final List<CashTransaction> _transactions = [];

  List<CashAccount> get accounts => List.unmodifiable(_accounts);
  List<CashTransaction> get transactions => List.unmodifiable(_transactions);
  List<CashAccount> get cashAccounts => _accounts.where((a) => a.type == CashAccountType.cash).toList();
  List<CashAccount> get bankAccounts => _accounts.where((a) => a.type == CashAccountType.bank).toList();

  double totalCash([String? b]) => _accounts.where((a) => a.type == CashAccountType.cash && (b == null || a.branch == b)).fold(0, (s, a) => s + a.balance);
  double totalBank([String? b]) => _accounts.where((a) => a.type == CashAccountType.bank && (b == null || a.branch == b)).fold(0, (s, a) => s + a.balance);
  double incomingSum([String? b]) => _transactions.where((t) => t.type == CashTxType.incoming && (b == null || t.branch == b)).fold(0, (s, t) => s + t.amount);
  double outgoingSum([String? b]) => _transactions.where((t) => t.type == CashTxType.outgoing && (b == null || t.branch == b)).fold(0, (s, t) => s + t.amount);
  double bankDepositSum([String? b]) => _transactions.where((t) => t.type == CashTxType.bankDeposit && (b == null || t.branch == b)).fold(0, (s, t) => s + t.amount);

  Future<void> loadFromDb() async {
    final db = DaftariDatabase.instance.db;
    final accRows = await db.query('cash_accounts', orderBy: 'rowid DESC');
    final txRows = await db.query('cash_transactions', orderBy: 'rowid DESC');
    _accounts
      ..clear()
      ..addAll(accRows.map((r) => CashAccount(
            id: r['id'] as String,
            name: r['name'] as String,
            branch: (r['branch'] as String?) ?? '',
            type: (r['type'] as String) == 'bank' ? CashAccountType.bank : CashAccountType.cash,
            maskedNumber: (r['masked_number'] as String?) ?? '',
            balance: (r['balance'] as num).toDouble(),
            isActive: ((r['is_active'] as int?) ?? 1) == 1,
          )));
    _transactions
      ..clear()
      ..addAll(txRows.map((r) => CashTransaction(
            id: r['id'] as String,
            title: r['title'] as String,
            accountName: r['account_name'] as String,
            branch: (r['branch'] as String?) ?? '',
            timeLabel: r['time_label'] as String,
            amount: (r['amount'] as num).toDouble(),
            type: _txFromDb(r['type'] as String),
          )));
    notifyListeners();
  }

  CashTxType _txFromDb(String raw) {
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

  Future<void> addAccount(CashAccount acc) async {
    await DaftariDatabase.instance.db.insert(
      'cash_accounts',
      {
        'id': acc.id,
        'name': acc.name,
        'branch': acc.branch,
        'type': acc.type == CashAccountType.bank ? 'bank' : 'cash',
        'masked_number': acc.maskedNumber,
        'balance': acc.balance,
        'is_active': acc.isActive ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _accounts.removeWhere((a) => a.id == acc.id);
    _accounts.insert(0, acc);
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
    final src = _accounts[idx];
    CashAccount? dst;
    if (type == CashTxType.incoming) {
      src.balance += amount;
    } else if (type == CashTxType.outgoing) {
      src.balance = (src.balance - amount).clamp(0, double.infinity);
    } else {
      src.balance = (src.balance - amount).clamp(0, double.infinity);
      if (targetAccountId != null) {
        final tIdx = _accounts.indexWhere((a) => a.id == targetAccountId);
        if (tIdx != -1) {
          dst = _accounts[tIdx];
          dst.balance += amount;
        }
      }
    }
    final now = TimeOfDay.now();
    final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final tx = CashTransaction(
      id: 'TX-${DateTime.now().microsecondsSinceEpoch}',
      title: title.trim().isEmpty ? type.name : title.trim(),
      accountName: src.name,
      branch: src.branch,
      timeLabel: timeStr,
      amount: amount,
      type: type,
    );
    await DaftariDatabase.instance.db.transaction((txn) async {
      await txn.update('cash_accounts', {'balance': src.balance}, where: 'id = ?', whereArgs: [src.id]);
      if (dst != null) {
        await txn.update('cash_accounts', {'balance': dst.balance}, where: 'id = ?', whereArgs: [dst.id]);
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
}

class AccountingStore extends ChangeNotifier {
  static final AccountingStore instance = AccountingStore._internal();
  AccountingStore._internal();

  final List<LedgerAccount> accounts = [];
  final List<JournalEntry> entries = [];
  final List<VoucherRecord> vouchers = [];
  final List<QuotationRecord> quotations = [];

  Future<void> loadFromDb() async {
    final db = DaftariDatabase.instance.db;
    final aRows = await db.query('accounts', orderBy: 'rowid DESC');
    final jRows = await db.query('journal_entries', orderBy: 'rowid DESC');
    final vRows = await db.query('vouchers', orderBy: 'rowid DESC');
    final qRows = await db.query('quotations', orderBy: 'rowid DESC');

    accounts
      ..clear()
      ..addAll(aRows.map((r) => LedgerAccount(
            id: r['id'] as String,
            code: r['code'] as String,
            name: r['name'] as String,
            category: r['category'] as String,
            balance: (r['balance'] as num).toDouble(),
          )));
    entries
      ..clear()
      ..addAll(jRows.map((r) => JournalEntry(
            id: r['id'] as String,
            date: r['date'] as String,
            description: r['description'] as String,
            debitAccount: r['debit_account'] as String,
            creditAccount: r['credit_account'] as String,
            amount: (r['amount'] as num).toDouble(),
          )));
    vouchers
      ..clear()
      ..addAll(vRows.map((r) => VoucherRecord(
            id: r['id'] as String,
            party: r['party'] as String,
            accountName: r['account_name'] as String,
            date: r['date'] as String,
            amount: (r['amount'] as num).toDouble(),
            notes: (r['notes'] as String?) ?? '',
          )));
    quotations
      ..clear()
      ..addAll(qRows.map((r) => QuotationRecord(
            id: r['id'] as String,
            customer: r['customer'] as String,
            date: r['date'] as String,
            amount: (r['amount'] as num).toDouble(),
            notes: (r['notes'] as String?) ?? '',
          )));
    notifyListeners();
  }

  Future<void> addAccount(LedgerAccount a) async {
    await DaftariDatabase.instance.db.insert('accounts', {
      'id': a.id,
      'code': a.code,
      'name': a.name,
      'category': a.category,
      'balance': a.balance,
    });
    accounts.insert(0, a);
    notifyListeners();
  }

  Future<void> addJournalEntry(JournalEntry e) async {
    await DaftariDatabase.instance.db.insert('journal_entries', {
      'id': e.id,
      'date': e.date,
      'description': e.description,
      'debit_account': e.debitAccount,
      'credit_account': e.creditAccount,
      'amount': e.amount,
    });
    entries.insert(0, e);
    notifyListeners();
  }

  Future<void> addVoucher(VoucherRecord v) async {
    await DaftariDatabase.instance.db.insert('vouchers', {
      'id': v.id,
      'party': v.party,
      'account_name': v.accountName,
      'date': v.date,
      'amount': v.amount,
      'notes': v.notes,
    });
    vouchers.insert(0, v);
    notifyListeners();
  }

  Future<void> addQuotation(QuotationRecord q) async {
    await DaftariDatabase.instance.db.insert('quotations', {
      'id': q.id,
      'customer': q.customer,
      'date': q.date,
      'amount': q.amount,
      'notes': q.notes,
    });
    quotations.insert(0, q);
    notifyListeners();
  }
}

class SettingsStore extends ChangeNotifier {
  static final SettingsStore instance = SettingsStore._internal();
  SettingsStore._internal();

  String companyName = '';
  String userName = '';
  String currency = 'ر.ي';

  Future<void> loadFromDb() async {
    final rows = await DaftariDatabase.instance.db.query('app_settings');
    final map = {for (final r in rows) r['k'] as String: r['v'] as String};
    companyName = map['company_name'] ?? '';
    userName = map['user_name'] ?? '';
    currency = map['currency'] ?? 'ر.ي';
    notifyListeners();
  }

  Future<void> saveSettings({
    required String company,
    required String user,
    required String curr,
  }) async {
    companyName = company;
    userName = user;
    currency = curr;
    final db = DaftariDatabase.instance.db;
    await db.transaction((txn) async {
      for (final e in {
        'company_name': company,
        'user_name': user,
        'currency': curr,
      }.entries) {
        await txn.insert(
          'app_settings',
          {'k': e.key, 'v': e.value},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
    notifyListeners();
  }
}

// ============================================================================
// التطبيق والصفحة الرئيسية
// ============================================================================
class DaftariApp extends StatelessWidget {
  const DaftariApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(scaffoldBackgroundColor: const Color(0xFFF1F4F8), useMaterial3: true),
      home: const HomePage(),
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child ?? const SizedBox.shrink()),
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
    InvoiceStore.instance.addListener(_refresh);
    PurchaseStore.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    InvoiceStore.instance.removeListener(_refresh);
    PurchaseStore.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _open(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final store = InvoiceStore.instance;
    final latest = store.invoices.take(5).toList();
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 48, 16, 22),
              decoration: const BoxDecoration(color: Color(0xFF0B3B6E), borderRadius: BorderRadius.only(bottomLeft: Radius.circular(28), bottomRight: Radius.circular(28))),
              child: Row(
                children: [
                  const Icon(Icons.check_box, color: Colors.white, size: 26),
                  const SizedBox(width: 10),
                  const Text('دفتري ERP', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  InkWell(
                    onTap: () => _open(const NotificationsPage()),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const Icon(Icons.notifications, color: Colors.white, size: 28),
                        Positioned(
                          right: -2,
                          top: -2,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle),
                            child: Text('${store.invoices.length + PurchaseStore.instance.purchases.length}', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  InkWell(onTap: () => _open(const ProfilePage()), child: const CircleAvatar(radius: 21, backgroundColor: Colors.white, child: Icon(Icons.person, color: Color(0xFF0B3B6E)))),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                child: TextField(
                  onSubmitted: (v) {
                    if (v.trim().isNotEmpty) _open(SearchResultsPage(query: v.trim()));
                  },
                  decoration: const InputDecoration(border: InputBorder.none, hintText: 'ابحث عن عميل - منتج - مورد', prefixIcon: Icon(Icons.search)),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _bigBtn('المشتريات', Icons.inventory_2_rounded, const Color(0xFFF59E0B), () => _open(const PurchasesPage())),
                  const SizedBox(width: 10),
                  _bigBtn('المخازن', Icons.warehouse_rounded, const Color(0xFF7C3AED), () => _open(const WarehousesPage())),
                  const SizedBox(width: 10),
                  _bigBtn('المبيعات', Icons.shopping_cart_rounded, const Color(0xFF0B6FE0), () => _open(const SalesPage())),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _bigBtn('الصندوق', Icons.account_balance_wallet_rounded, const Color(0xFF16A34A), () => _open(const CashboxPage())),
                  const SizedBox(width: 10),
                  _bigBtn('الحسابات', Icons.calculate_rounded, const Color(0xFF0B3B6E), () => _open(const AccountsPage())),
                  const SizedBox(width: 10),
                  const Expanded(child: SizedBox()),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _smallBtn('قيد يومي', Icons.receipt_long_rounded, const Color(0xFF7C3AED), () => _open(const DailyJournalPage())),
                  _smallBtn('فاتورة جديدة', Icons.add_circle_rounded, const Color(0xFF0B6FE0), () => _open(const NewInvoicePage())),
                  _smallBtn('سند قبض', Icons.receipt_rounded, const Color(0xFF16A34A), () => _open(const ReceiptVoucherPage())),
                  _smallBtn('عرض سعر', Icons.description_rounded, const Color(0xFFF59E0B), () => _open(const QuotationPage())),
                  _smallBtn('كشف حساب', Icons.account_balance_rounded, const Color(0xFF0B3B6E), () => _open(const AccountStatementPage())),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('إجمالي المبيعات'), Text('${store.totalSales.toStringAsFixed(0)} ر.ي', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold))]),
                      Chip(label: Text('${store.invoices.length} فاتورة')),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const SizedBox(height: 70, width: double.infinity, child: CustomPaint(painter: _ChartPainter())),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('أحدث الفواتير', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  InkWell(onTap: () => _open(const InvoicesPage()), child: const Text('عرض الكل ←', style: TextStyle(color: Color(0xFF0B6FE0), fontWeight: FontWeight.bold))),
                ],
              ),
            ),
            if (latest.isEmpty)
              const Padding(padding: EdgeInsets.all(24), child: Text('لا توجد فواتير بعد', style: TextStyle(color: Colors.grey)))
            else
              ...latest.map((inv) => Card(
                    color: Colors.white,
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: ListTile(
                      onTap: () => _open(InvoiceDetailsPage(invoice: inv)),
                      title: Text(inv.customer),
                      subtitle: Text(inv.meta),
                      trailing: Text(inv.formattedAmount, style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  )),
            const SizedBox(height: 20),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: (i) {
          setState(() => currentIndex = i);
          if (i == 1) _open(const InvoicesPage());
          if (i == 2) _open(const NewInvoicePage());
          if (i == 3) _open(const ReportsPage());
          if (i == 4) _open(const SettingsPage());
        },
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF0B3B6E),
        unselectedItemColor: const Color(0xFF9CA3AF),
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

  Widget _bigBtn(String title, IconData icon, Color color, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 106,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, size: 42, color: color), const SizedBox(height: 6), Text(title, style: const TextStyle(fontWeight: FontWeight.bold))]),
        ),
      ),
    );
  }

  Widget _smallBtn(String title, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Column(children: [Container(width: 48, height: 48, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: color)), const SizedBox(height: 4), Text(title, style: const TextStyle(fontSize: 11))]),
    );
  }
}

// ============================================================================
// المشتريات
// ============================================================================
class PurchasesPage extends StatefulWidget {
  const PurchasesPage({super.key});
  @override
  State<PurchasesPage> createState() => _PurchasesPageState();
}

class _PurchasesPageState extends State<PurchasesPage> {
  final _search = TextEditingController();
  String? _branch;
  String _tab = 'all';

  @override
  void initState() {
    super.initState();
    PurchaseStore.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    PurchaseStore.instance.removeListener(_refresh);
    _search.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final store = PurchaseStore.instance;
    final all = store.purchases;
    final branches = all.map((e) => e.branch).where((e) => e.isNotEmpty).toSet().toList();
    final q = _search.text.trim().toLowerCase();
    final filtered = all.where((p) {
      if (_branch != null && p.branch != _branch) return false;
      if (_tab == 'cash' && p.status != PurchasePaymentStatus.paid) return false;
      if (_tab == 'credit' && p.status == PurchasePaymentStatus.paid) return false;
      if (q.isNotEmpty && !p.supplier.toLowerCase().contains(q) && !p.id.toLowerCase().contains(q)) return false;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('المشتريات'), backgroundColor: const Color(0xFF0A2E5C), foregroundColor: Colors.white),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                ChoiceChip(label: const Text('كل الفروع'), selected: _branch == null, onSelected: (_) => setState(() => _branch = null)),
                ...branches.map((b) => Padding(padding: const EdgeInsets.only(right: 6), child: ChoiceChip(label: Text(b), selected: _branch == b, onSelected: (_) => setState(() => _branch = b)))),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _stat('المتبقي', '${store.totalRemaining.toStringAsFixed(0)} ر.ي'),
              _stat('المدفوع', '${store.totalPaid.toStringAsFixed(0)} ر.ي'),
              _stat('الإجمالي', '${store.totalPurchases.toStringAsFixed(0)} ر.ي'),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: TextField(controller: _search, onChanged: (_) => setState(() {}), decoration: const InputDecoration(filled: true, fillColor: Colors.white, hintText: 'ابحث عن مورد أو رقم فاتورة...', prefixIcon: Icon(Icons.search))),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ChoiceChip(label: Text('الكل ${all.length}'), selected: _tab == 'all', onSelected: (_) => setState(() => _tab = 'all')),
              const SizedBox(width: 6),
              ChoiceChip(label: const Text('نقدي'), selected: _tab == 'cash', onSelected: (_) => setState(() => _tab = 'cash')),
              const SizedBox(width: 6),
              ChoiceChip(label: const Text('آجل'), selected: _tab == 'credit', onSelected: (_) => setState(() => _tab = 'credit')),
            ],
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('لا توجد فواتير شراء مسجلة بعد'))
                : ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final p = filtered[i];
                      return Card(
                        color: Colors.white,
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        child: ListTile(
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PurchaseDetailsPage(purchaseId: p.id))),
                          leading: CircleAvatar(child: Text(p.initial)),
                          title: Text(p.supplier),
                          subtitle: Text('فاتورة # ${p.id} • ${p.date}'),
                          trailing: Text(p.formattedAmount, style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewPurchasePage())),
        icon: const Icon(Icons.add),
        label: const Text('فاتورة شراء جديدة'),
      ),
    );
  }

  Widget _stat(String t, String v) => Column(children: [Text(t, style: const TextStyle(fontSize: 12, color: Colors.grey)), Text(v, style: const TextStyle(fontWeight: FontWeight.bold))]);
}

class NewPurchasePage extends StatefulWidget {
  const NewPurchasePage({super.key});
  @override
  State<NewPurchasePage> createState() => _NewPurchasePageState();
}

class _NewPurchasePageState extends State<NewPurchasePage> {
  final _id = TextEditingController();
  final _supplier = TextEditingController();
  final _branch = TextEditingController();
  final _amount = TextEditingController();
  final _paid = TextEditingController(text: '0');

  @override
  void initState() {
    super.initState();
    _id.text = 'P-${1001 + PurchaseStore.instance.purchases.length}';
  }

  @override
  void dispose() {
    _id.dispose();
    _supplier.dispose();
    _branch.dispose();
    _amount.dispose();
    _paid.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('فاتورة شراء جديدة')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(controller: _id, decoration: const InputDecoration(labelText: 'رقم الفاتورة')),
            TextField(controller: _supplier, decoration: const InputDecoration(labelText: 'اسم المورد')),
            TextField(controller: _branch, decoration: const InputDecoration(labelText: 'الفرع')),
            TextField(controller: _amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الإجمالي')),
            TextField(controller: _paid, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المدفوع')),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                final amount = double.tryParse(_amount.text.trim()) ?? 0;
                if (_supplier.text.trim().isEmpty || amount <= 0) return;
                final paid = (double.tryParse(_paid.text.trim()) ?? 0).clamp(0, amount).toDouble();
                final now = DateTime.now();
                await PurchaseStore.instance.addPurchase(PurchaseItem(
                  id: _id.text.trim(),
                  supplier: _supplier.text.trim(),
                  branch: _branch.text.trim(),
                  date: '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
                  amount: amount,
                  paidAmount: paid,
                ));
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('حفظ'),
            ),
          ],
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
  final _pay = TextEditingController();
  @override
  void dispose() {
    _pay.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pItem = PurchaseStore.instance.purchases.firstWhere((e) => e.id == widget.purchaseId);
    return Scaffold(
      appBar: AppBar(title: Text('فاتورة ${pItem.id}')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(pItem.supplier, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text('الإجمالي: ${pItem.formattedAmount}'),
            Text('المدفوع: ${pItem.formattedPaid}'),
            Text('المتبقي: ${pItem.formattedRemaining}'),
            if (pItem.remainingAmount > 0) ...[
              TextField(controller: _pay, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'دفعة جديدة')),
              ElevatedButton(
                onPressed: () async {
                  final v = double.tryParse(_pay.text.trim()) ?? 0;
                  if (v <= 0) return;
                  await PurchaseStore.instance.addPayment(pItem.id, v);
                  _pay.clear();
                  if (mounted) setState(() {});
                },
                child: const Text('تسجيل دفعة'),
              ),
            ],
            OutlinedButton(
              onPressed: () async {
                await PurchaseStore.instance.deletePurchase(pItem.id);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('حذف', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// الصندوق
// ============================================================================
class CashboxPage extends StatefulWidget {
  const CashboxPage({super.key});
  @override
  State<CashboxPage> createState() => _CashboxPageState();
}

class _CashboxPageState extends State<CashboxPage> {
  String? _branch;
  @override
  void initState() {
    super.initState();
    CashboxStore.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    CashboxStore.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _addAccountDialog() {
    final name = TextEditingController();
    final branch = TextEditingController();
    final bal = TextEditingController(text: '0');
    CashAccountType type = CashAccountType.cash;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('إضافة حساب'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<CashAccountType>(
                value: type,
                items: const [
                  DropdownMenuItem(value: CashAccountType.cash, child: Text('نقدي')),
                  DropdownMenuItem(value: CashAccountType.bank, child: Text('بنكي')),
                ],
                onChanged: (v) => setD(() => type = v ?? CashAccountType.cash),
              ),
              TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم الحساب')),
              TextField(controller: branch, decoration: const InputDecoration(labelText: 'الفرع')),
              TextField(controller: bal, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الرصيد')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                if (name.text.trim().isEmpty) return;
                await CashboxStore.instance.addAccount(CashAccount(
                  id: 'ACC-${DateTime.now().microsecondsSinceEpoch}',
                  name: name.text.trim(),
                  branch: branch.text.trim(),
                  type: type,
                  balance: double.tryParse(bal.text.trim()) ?? 0,
                ));
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  void _txDialog(CashTxType type) {
    final store = CashboxStore.instance;
    if (store.accounts.isEmpty) return;
    String src = store.accounts.first.id;
    String? dst = store.accounts.length > 1 ? store.accounts[1].id : null;
    final title = TextEditingController();
    final amt = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(type == CashTxType.incoming ? 'نقد وارد' : type == CashTxType.outgoing ? 'نقد منصرف' : type == CashTxType.bankDeposit ? 'إيداع بنكي' : 'تحويل'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: src,
                items: store.accounts.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))).toList(),
                onChanged: (v) => setD(() => src = v ?? src),
              ),
              if ((type == CashTxType.transfer || type == CashTxType.bankDeposit) && store.accounts.length > 1)
                DropdownButtonFormField<String>(
                  value: dst,
                  items: store.accounts.where((a) => a.id != src).map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))).toList(),
                  onChanged: (v) => setD(() => dst = v),
                ),
              TextField(controller: title, decoration: const InputDecoration(labelText: 'البيان')),
              TextField(controller: amt, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                final v = double.tryParse(amt.text.trim()) ?? 0;
                if (v <= 0) return;
                await store.recordTransaction(accountId: src, type: type, amount: v, title: title.text, targetAccountId: dst);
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
    return Scaffold(
      appBar: AppBar(title: const Text('الصندوق'), backgroundColor: const Color(0xFF0A2E5C), foregroundColor: Colors.white),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(label: const Text('كل الفروع'), selected: _branch == null, onSelected: (_) => setState(() => _branch = null)),
                ...branches.map((b) => Padding(padding: const EdgeInsets.only(right: 6), child: ChoiceChip(label: Text(b), selected: _branch == b, onSelected: (_) => setState(() => _branch = b)))),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton(onPressed: () => _txDialog(CashTxType.incoming), child: const Text('نقد وارد')),
              ElevatedButton(onPressed: () => _txDialog(CashTxType.outgoing), child: const Text('نقد منصرف')),
              ElevatedButton(onPressed: () => _txDialog(CashTxType.bankDeposit), child: const Text('إيداع بنكي')),
              ElevatedButton(onPressed: () => _txDialog(CashTxType.transfer), child: const Text('تحويل')),
            ],
          ),
          const SizedBox(height: 12),
          const Text('الحسابات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ...store.accounts.where((a) => _branch == null || a.branch == _branch).map((a) => Card(color: Colors.white, child: ListTile(title: Text(a.name), subtitle: Text(a.branch), trailing: Text('${a.balance.toStringAsFixed(0)} ر.ي')))),
          const SizedBox(height: 12),
          const Text('أحدث الحركات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ...store.transactions.where((t) => _branch == null || t.branch == _branch).map((t) => Card(color: Colors.white, child: ListTile(title: Text(t.title), subtitle: Text('${t.accountName} • ${t.timeLabel}'), trailing: Text('${t.amount.toStringAsFixed(0)} ر.ي')))),
        ],
      ),
      floatingActionButton: FloatingActionButton(onPressed: _addAccountDialog, child: const Icon(Icons.add)),
    );
  }
}

// ============================================================================
// المبيعات والمخازن والفواتير
// ============================================================================
class SalesPage extends StatefulWidget {
  const SalesPage({super.key});
  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  final _q = TextEditingController();
  @override
  void initState() {
    super.initState();
    InvoiceStore.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    InvoiceStore.instance.removeListener(_refresh);
    _q.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final store = InvoiceStore.instance;
    final list = store.search(_q.text);
    return Scaffold(
      appBar: AppBar(title: const Text('المبيعات'), backgroundColor: const Color(0xFF0A2E5C), foregroundColor: Colors.white),
      body: Column(
        children: [
          Padding(padding: const EdgeInsets.all(12), child: TextField(controller: _q, onChanged: (_) => setState(() {}), decoration: const InputDecoration(filled: true, fillColor: Colors.white, hintText: 'بحث...', prefixIcon: Icon(Icons.search)))),
          Expanded(
            child: list.isEmpty
                ? const Center(child: Text('لا توجد فواتير مبيعات'))
                : ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (_, i) => Card(color: Colors.white, child: ListTile(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => InvoiceDetailsPage(invoice: list[i]))), title: Text(list[i].customer), subtitle: Text(list[i].meta), trailing: Text(list[i].formattedAmount))),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewInvoicePage())), child: const Icon(Icons.add)),
    );
  }
}

class WarehousesPage extends StatefulWidget {
  const WarehousesPage({super.key});
  @override
  State<WarehousesPage> createState() => _WarehousesPageState();
}

class _WarehousesPageState extends State<WarehousesPage> {
  @override
  void initState() {
    super.initState();
    WarehouseStore.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    WarehouseStore.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _addDialog() {
    final name = TextEditingController();
    final loc = TextEditingController();
    final cnt = TextEditingController(text: '0');
    final val = TextEditingController(text: '0');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة مخزن'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم المخزن')),
            TextField(controller: loc, decoration: const InputDecoration(labelText: 'الموقع')),
            TextField(controller: cnt, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'عدد الأصناف')),
            TextField(controller: val, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'القيمة')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              if (name.text.trim().isEmpty) return;
              await WarehouseStore.instance.addWarehouse(WarehouseItem(
                id: 'WH-${DateTime.now().microsecondsSinceEpoch}',
                name: name.text.trim(),
                location: loc.text.trim(),
                itemsCount: int.tryParse(cnt.text.trim()) ?? 0,
                value: double.tryParse(val.text.trim()) ?? 0,
              ));
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = WarehouseStore.instance.warehouses;
    return Scaffold(
      appBar: AppBar(title: const Text('المخازن'), backgroundColor: const Color(0xFF0A2E5C), foregroundColor: Colors.white),
      body: list.isEmpty
          ? const Center(child: Text('لا توجد مخازن مضافة بعد'))
          : ListView.builder(
              itemCount: list.length,
              itemBuilder: (_, i) => Card(
                color: Colors.white,
                child: ListTile(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => WarehouseDetailsPage(warehouseId: list[i].id))),
                  title: Text(list[i].name),
                  subtitle: Text('${list[i].location} • ${list[i].itemsCount} صنف'),
                  trailing: Text('${list[i].value.toStringAsFixed(0)} ر.ي'),
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton(onPressed: _addDialog, child: const Icon(Icons.add)),
    );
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
      appBar: AppBar(title: Text(w.name)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('الموقع: ${w.location}'),
            Text('الأصناف: ${w.itemsCount}'),
            Text('القيمة: ${w.value.toStringAsFixed(0)} ر.ي'),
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

class NewInvoicePage extends StatefulWidget {
  const NewInvoicePage({super.key});
  @override
  State<NewInvoicePage> createState() => _NewInvoicePageState();
}

class _NewInvoicePageState extends State<NewInvoicePage> {
  final _id = TextEditingController();
  final _customer = TextEditingController();
  final _branch = TextEditingController();
  final _itemName = TextEditingController();
  final _qty = TextEditingController(text: '1');
  final _price = TextEditingController();
  final List<InvoiceLineItem> _items = [];
  InvoicePaymentStatus _status = InvoicePaymentStatus.paid;

  @override
  void initState() {
    super.initState();
    _id.text = 'S-${1001 + InvoiceStore.instance.invoices.length}';
  }

  @override
  void dispose() {
    _id.dispose();
    _customer.dispose();
    _branch.dispose();
    _itemName.dispose();
    _qty.dispose();
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = _items.fold<double>(0, (s, e) => s + e.total);
    return Scaffold(
      appBar: AppBar(title: const Text('فاتورة جديدة')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(controller: _id, decoration: const InputDecoration(labelText: 'رقم الفاتورة')),
            TextField(controller: _customer, decoration: const InputDecoration(labelText: 'العميل')),
            TextField(controller: _branch, decoration: const InputDecoration(labelText: 'الفرع')),
            Row(children: [
              Expanded(child: TextField(controller: _itemName, decoration: const InputDecoration(labelText: 'الصنف'))),
              const SizedBox(width: 6),
              SizedBox(width: 70, child: TextField(controller: _qty, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الكمية'))),
              const SizedBox(width: 6),
              SizedBox(width: 90, child: TextField(controller: _price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'السعر'))),
              IconButton(
                onPressed: () {
                  final q = int.tryParse(_qty.text) ?? 1;
                  final pr = double.tryParse(_price.text) ?? 0;
                  if (_itemName.text.trim().isEmpty || pr <= 0) return;
                  setState(() {
                    _items.add(InvoiceLineItem(name: _itemName.text.trim(), quantity: q, price: pr));
                    _itemName.clear();
                    _price.clear();
                  });
                },
                icon: const Icon(Icons.add_circle),
              ),
            ]),
            Expanded(child: ListView(children: _items.map((e) => ListTile(title: Text(e.name), trailing: Text('${e.total.toStringAsFixed(0)} ر.ي'))).toList())),
            DropdownButtonFormField<InvoicePaymentStatus>(
              value: _status,
              items: const [
                DropdownMenuItem(value: InvoicePaymentStatus.paid, child: Text('مدفوعة')),
                DropdownMenuItem(value: InvoicePaymentStatus.partial, child: Text('جزئية')),
                DropdownMenuItem(value: InvoicePaymentStatus.overdue, child: Text('متأخرة')),
              ],
              onChanged: (v) => setState(() => _status = v ?? InvoicePaymentStatus.paid),
            ),
            ElevatedButton(
              onPressed: () async {
                if (_customer.text.trim().isEmpty || _items.isEmpty) return;
                final now = DateTime.now();
                await InvoiceStore.instance.addInvoice(InvoiceItem(
                  id: _id.text.trim(),
                  customer: _customer.text.trim(),
                  branch: _branch.text.trim(),
                  date: '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
                  amount: total,
                  paidAmount: _status == InvoicePaymentStatus.paid ? total : (_status == InvoicePaymentStatus.partial ? total * 0.5 : 0),
                  items: List.from(_items),
                  status: _status,
                ));
                if (context.mounted) Navigator.pop(context);
              },
              child: Text('حفظ الفاتورة (${total.toStringAsFixed(0)} ر.ي)'),
            ),
          ],
        ),
      ),
    );
  }
}

class InvoicesPage extends StatelessWidget {
  const InvoicesPage({super.key});
  @override
  Widget build(BuildContext context) {
    final list = InvoiceStore.instance.invoices;
    return Scaffold(
      appBar: AppBar(title: const Text('الفواتير')),
      body: ListView.builder(
        itemCount: list.length,
        itemBuilder: (_, i) => ListTile(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => InvoiceDetailsPage(invoice: list[i]))),
          title: Text(list[i].customer),
          subtitle: Text(list[i].meta),
          trailing: Text(list[i].formattedAmount),
        ),
      ),
    );
  }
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
    return Scaffold(
      appBar: AppBar(title: Text(inv.id)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(inv.customer, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text('المبلغ: ${inv.formattedAmount}'),
            Text('الحالة: ${inv.status.name}'),
            ElevatedButton(
              onPressed: () async {
                await InvoiceStore.instance.togglePaidStatus(inv.id);
                if (mounted) setState(() {});
              },
              child: const Text('تغيير حالة الدفع'),
            ),
            OutlinedButton(
              onPressed: () async {
                await InvoiceStore.instance.deleteInvoice(inv.id);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('حذف', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// الحسابات، القيود، السندات، العروض، كشف الحساب، البحث، التقارير، الإعدادات
// ============================================================================
class AccountsPage extends StatefulWidget {
  const AccountsPage({super.key});
  @override
  State<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends State<AccountsPage> {
  @override
  void initState() {
    super.initState();
    AccountingStore.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    AccountingStore.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _addDialog() {
    final code = TextEditingController();
    final name = TextEditingController();
    final cat = TextEditingController();
    final bal = TextEditingController(text: '0');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة حساب'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: code, decoration: const InputDecoration(labelText: 'رمز الحساب')),
          TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم الحساب')),
          TextField(controller: cat, decoration: const InputDecoration(labelText: 'التصنيف')),
          TextField(controller: bal, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الرصيد')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              if (name.text.trim().isEmpty) return;
              await AccountingStore.instance.addAccount(LedgerAccount(
                id: 'LA-${DateTime.now().microsecondsSinceEpoch}',
                code: code.text.trim(),
                name: name.text.trim(),
                category: cat.text.trim(),
                balance: double.tryParse(bal.text.trim()) ?? 0,
              ));
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = AccountingStore.instance.accounts;
    return Scaffold(
      appBar: AppBar(title: const Text('الحسابات')),
      body: ListView.builder(itemCount: list.length, itemBuilder: (_, i) => ListTile(title: Text(list[i].name), subtitle: Text('${list[i].code} • ${list[i].category}'), trailing: Text('${list[i].balance.toStringAsFixed(0)} ر.ي'))),
      floatingActionButton: FloatingActionButton(onPressed: _addDialog, child: const Icon(Icons.add)),
    );
  }
}

class DailyJournalPage extends StatefulWidget {
  const DailyJournalPage({super.key});
  @override
  State<DailyJournalPage> createState() => _DailyJournalPageState();
}

class _DailyJournalPageState extends State<DailyJournalPage> {
  final _desc = TextEditingController();
  final _debit = TextEditingController();
  final _credit = TextEditingController();
  final _amt = TextEditingController();

  @override
  void dispose() {
    _desc.dispose();
    _debit.dispose();
    _credit.dispose();
    _amt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = AccountingStore.instance.entries;
    return Scaffold(
      appBar: AppBar(title: const Text('قيد يومي')),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            TextField(controller: _desc, decoration: const InputDecoration(labelText: 'البيان')),
            TextField(controller: _debit, decoration: const InputDecoration(labelText: 'حساب مدين')),
            TextField(controller: _credit, decoration: const InputDecoration(labelText: 'حساب دائن')),
            TextField(controller: _amt, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ')),
            ElevatedButton(
              onPressed: () async {
                final v = double.tryParse(_amt.text.trim()) ?? 0;
                if (_desc.text.trim().isEmpty || v <= 0) return;
                final now = DateTime.now();
                await AccountingStore.instance.addJournalEntry(JournalEntry(
                  id: 'JE-${DateTime.now().microsecondsSinceEpoch}',
                  date: '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
                  description: _desc.text.trim(),
                  debitAccount: _debit.text.trim(),
                  creditAccount: _credit.text.trim(),
                  amount: v,
                ));
                _desc.clear();
                _amt.clear();
                setState(() {});
              },
              child: const Text('تسجيل القيد'),
            ),
            Expanded(child: ListView.builder(itemCount: list.length, itemBuilder: (_, i) => ListTile(title: Text(list[i].description), subtitle: Text('${list[i].debitAccount} ← ${list[i].creditAccount}'), trailing: Text('${list[i].amount.toStringAsFixed(0)} ر.ي')))),
          ],
        ),
      ),
    );
  }
}

class ReceiptVoucherPage extends StatefulWidget {
  const ReceiptVoucherPage({super.key});
  @override
  State<ReceiptVoucherPage> createState() => _ReceiptVoucherPageState();
}

class _ReceiptVoucherPageState extends State<ReceiptVoucherPage> {
  final _party = TextEditingController();
  final _acc = TextEditingController();
  final _amt = TextEditingController();

  @override
  void dispose() {
    _party.dispose();
    _acc.dispose();
    _amt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = AccountingStore.instance.vouchers;
    return Scaffold(
      appBar: AppBar(title: const Text('سند قبض')),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            TextField(controller: _party, decoration: const InputDecoration(labelText: 'استلمنا من')),
            TextField(controller: _acc, decoration: const InputDecoration(labelText: 'الحساب')),
            TextField(controller: _amt, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ')),
            ElevatedButton(
              onPressed: () async {
                final v = double.tryParse(_amt.text.trim()) ?? 0;
                if (_party.text.trim().isEmpty || v <= 0) return;
                final now = DateTime.now();
                await AccountingStore.instance.addVoucher(VoucherRecord(
                  id: 'RV-${DateTime.now().microsecondsSinceEpoch}',
                  party: _party.text.trim(),
                  accountName: _acc.text.trim(),
                  date: '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
                  amount: v,
                ));
                _party.clear();
                _amt.clear();
                setState(() {});
              },
              child: const Text('حفظ السند'),
            ),
            Expanded(child: ListView.builder(itemCount: list.length, itemBuilder: (_, i) => ListTile(title: Text(list[i].party), subtitle: Text(list[i].date), trailing: Text('${list[i].amount.toStringAsFixed(0)} ر.ي')))),
          ],
        ),
      ),
    );
  }
}

class QuotationPage extends StatefulWidget {
  const QuotationPage({super.key});
  @override
  State<QuotationPage> createState() => _QuotationPageState();
}

class _QuotationPageState extends State<QuotationPage> {
  final _customer = TextEditingController();
  final _amt = TextEditingController();

  @override
  void dispose() {
    _customer.dispose();
    _amt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = AccountingStore.instance.quotations;
    return Scaffold(
      appBar: AppBar(title: const Text('عرض سعر')),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            TextField(controller: _customer, decoration: const InputDecoration(labelText: 'العميل')),
            TextField(controller: _amt, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ')),
            ElevatedButton(
              onPressed: () async {
                final v = double.tryParse(_amt.text.trim()) ?? 0;
                if (_customer.text.trim().isEmpty || v <= 0) return;
                final now = DateTime.now();
                await AccountingStore.instance.addQuotation(QuotationRecord(
                  id: 'Q-${DateTime.now().microsecondsSinceEpoch}',
                  customer: _customer.text.trim(),
                  date: '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
                  amount: v,
                ));
                _customer.clear();
                _amt.clear();
                setState(() {});
              },
              child: const Text('حفظ عرض السعر'),
            ),
            Expanded(child: ListView.builder(itemCount: list.length, itemBuilder: (_, i) => ListTile(title: Text(list[i].customer), subtitle: Text(list[i].date), trailing: Text('${list[i].amount.toStringAsFixed(0)} ر.ي')))),
          ],
        ),
      ),
    );
  }
}

class AccountStatementPage extends StatelessWidget {
  const AccountStatementPage({super.key});
  @override
  Widget build(BuildContext context) {
    final entries = AccountingStore.instance.entries;
    return Scaffold(
      appBar: AppBar(title: const Text('كشف حساب')),
      body: entries.isEmpty
          ? const Center(child: Text('لا توجد قيود مسجلة'))
          : ListView.builder(itemCount: entries.length, itemBuilder: (_, i) => ListTile(title: Text(entries[i].description), subtitle: Text(entries[i].date), trailing: Text('${entries[i].amount.toStringAsFixed(0)} ر.ي'))),
    );
  }
}

class SearchResultsPage extends StatelessWidget {
  final String query;
  const SearchResultsPage({super.key, required this.query});
  @override
  Widget build(BuildContext context) {
    final invs = InvoiceStore.instance.search(query);
    final purs = PurchaseStore.instance.purchases.where((p) => p.supplier.toLowerCase().contains(query.toLowerCase()) || p.id.toLowerCase().contains(query.toLowerCase())).toList();
    return Scaffold(
      appBar: AppBar(title: Text('نتائج البحث: $query')),
      body: ListView(
        children: [
          ...invs.map((i) => ListTile(title: Text('بيع: ${i.customer}'), subtitle: Text(i.meta), trailing: Text(i.formattedAmount))),
          ...purs.map((p) => ListTile(title: Text('شراء: ${p.supplier}'), subtitle: Text(p.id), trailing: Text(p.formattedAmount))),
        ],
      ),
    );
  }
}

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('الإشعارات')), body: Center(child: Text('فواتير مبيعات: ${InvoiceStore.instance.invoices.length} • فواتير شراء: ${PurchaseStore.instance.purchases.length}')));
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('الملف الشخصي')), body: Center(child: Text('المستخدم: ${SettingsStore.instance.userName.isEmpty ? "-" : SettingsStore.instance.userName}')));
}

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('التقارير')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ListTile(title: const Text('إجمالي المبيعات'), trailing: Text('${InvoiceStore.instance.totalSales.toStringAsFixed(0)} ر.ي')),
            ListTile(title: const Text('إجمالي المشتريات'), trailing: Text('${PurchaseStore.instance.totalPurchases.toStringAsFixed(0)} ر.ي')),
            ListTile(title: const Text('إجمالي النقد'), trailing: Text('${CashboxStore.instance.totalCash().toStringAsFixed(0)} ر.ي')),
            ListTile(title: const Text('إجمالي الحسابات البنكية'), trailing: Text('${CashboxStore.instance.totalBank().toStringAsFixed(0)} ر.ي')),
          ],
        ),
      );
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _company = TextEditingController(text: SettingsStore.instance.companyName);
  final _user = TextEditingController(text: SettingsStore.instance.userName);
  final _curr = TextEditingController(text: SettingsStore.instance.currency);

  @override
  void dispose() {
    _company.dispose();
    _user.dispose();
    _curr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(controller: _company, decoration: const InputDecoration(labelText: 'اسم المنشأة')),
            TextField(controller: _user, decoration: const InputDecoration(labelText: 'اسم المستخدم')),
            TextField(controller: _curr, decoration: const InputDecoration(labelText: 'العملة')),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () async {
                await SettingsStore.instance.saveSettings(company: _company.text.trim(), user: _user.text.trim(), curr: _curr.text.trim());
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم الحفظ في SQLite')));
              },
              child: const Text('حفظ الإعدادات'),
            ),
            const SizedBox(height: 16),
            SelectableText('ملف قاعدة البيانات: ${DaftariDatabase.instance.dbPath}'),
          ],
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final pts = [
      Offset(0, size.height * 0.72),
      Offset(size.width * 0.2, size.height * 0.55),
      Offset(size.width * 0.4, size.height * 0.65),
      Offset(size.width * 0.6, size.height * 0.35),
      Offset(size.width * 0.8, size.height * 0.42),
      Offset(size.width, size.height * 0.16),
    ];
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    canvas.drawPath(path, Paint()..color = const Color(0xFF1D63B8)..strokeWidth = 3..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
