import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Satu-satunya pintu akses SQLite untuk seluruh modul EventRent.
class AppDatabase {
  AppDatabase({
    DatabaseFactory? factory,
    String? path,
    int version = databaseVersion,
    Map<int, List<String>> migrations = const <int, List<String>>{},
  }) : _factory = factory ?? databaseFactorySqflitePlugin,
       _pathOverride = path,
       _version = version,
       _migrations = migrations;

  static const int databaseVersion = 1;
  static const String databaseFileName = 'eventrent.db';

  final DatabaseFactory _factory;
  final String? _pathOverride;
  final int _version;
  final Map<int, List<String>> _migrations;

  Database? _database;
  Future<Database>? _opening;

  bool get isOpen => _database?.isOpen ?? false;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null) {
      return existing;
    }

    final opening = _opening;
    if (opening != null) {
      return opening;
    }

    final future = _open();
    _opening = future;
    try {
      final db = await future;
      _database = db;
      return db;
    } finally {
      _opening = null;
    }
  }

  Future<Database> _open() async {
    final path =
        _pathOverride ??
        p.join(await _factory.getDatabasesPath(), databaseFileName);

    return _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _version,
        onConfigure: _onConfigure,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
        onDowngrade: _onDowngrade,
      ),
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    for (final statement in _schemaStatements) {
      await db.execute(statement);
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    for (var target = oldVersion + 1; target <= newVersion; target++) {
      final statements = _migrations[target];
      if (statements == null) {
        throw StateError(
          'Migration untuk database versi $target tidak ditemukan.',
        );
      }
      for (final statement in statements) {
        await db.execute(statement);
      }
    }
  }

  Future<void> _onDowngrade(Database db, int oldVersion, int newVersion) async {
    throw StateError(
      'Database downgrade dari versi $oldVersion ke $newVersion tidak diizinkan.',
    );
  }

  Future<T> transaction<T>(Future<T> Function(Transaction txn) action) async {
    final db = await database;
    return db.transaction(action);
  }

  Future<void> close() async {
    final db = _database;
    _database = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}

const List<String> _schemaStatements = <String>[
  '''
  CREATE TABLE rental_items (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL CHECK(length(trim(name)) > 0),
    category TEXT,
    total_stock INTEGER NOT NULL CHECK(total_stock >= 0),
    daily_rent_price INTEGER NOT NULL CHECK(daily_rent_price >= 0),
    replacement_price INTEGER NOT NULL CHECK(replacement_price >= 0),
    description TEXT,
    is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1)),
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
  )
  ''',
  '''
  CREATE TABLE customers (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL CHECK(length(trim(name)) > 0),
    phone TEXT NOT NULL DEFAULT '',
    address TEXT,
    notes TEXT,
    is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1)),
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
  )
  ''',
  '''
  CREATE TABLE bookings (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    booking_code TEXT NOT NULL UNIQUE CHECK(length(trim(booking_code)) > 0),
    customer_id INTEGER NOT NULL,
    start_date TEXT NOT NULL CHECK(start_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
    end_date TEXT NOT NULL CHECK(end_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
    duration_days INTEGER NOT NULL CHECK(duration_days >= 1),
    rental_subtotal INTEGER NOT NULL CHECK(rental_subtotal >= 0),
    discount_percent INTEGER NOT NULL CHECK(discount_percent IN (0, 10)),
    discount_amount INTEGER NOT NULL CHECK(discount_amount >= 0),
    rental_total INTEGER NOT NULL CHECK(rental_total >= 0),
    deposit_amount INTEGER NOT NULL CHECK(deposit_amount >= 0),
    status TEXT NOT NULL CHECK(status IN ('booked', 'ongoing', 'returned', 'cancelled', 'rejected')),
    rejection_reason TEXT,
    notes TEXT,
    actual_return_date TEXT CHECK(actual_return_date IS NULL OR actual_return_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    CHECK(end_date >= start_date),
    FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE RESTRICT ON UPDATE RESTRICT
  )
  ''',
  '''
  CREATE TABLE booking_items (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    booking_id INTEGER NOT NULL,
    rental_item_id INTEGER NOT NULL,
    item_name_snapshot TEXT NOT NULL CHECK(length(trim(item_name_snapshot)) > 0),
    daily_rent_price_snapshot INTEGER NOT NULL CHECK(daily_rent_price_snapshot >= 0),
    replacement_price_snapshot INTEGER NOT NULL CHECK(replacement_price_snapshot >= 0),
    quantity INTEGER NOT NULL CHECK(quantity > 0),
    line_subtotal INTEGER NOT NULL CHECK(line_subtotal >= 0),
    UNIQUE (booking_id, rental_item_id),
    FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    FOREIGN KEY (rental_item_id) REFERENCES rental_items(id) ON DELETE RESTRICT ON UPDATE RESTRICT
  )
  ''',
  '''
  CREATE TABLE return_records (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    booking_id INTEGER NOT NULL UNIQUE,
    actual_return_date TEXT NOT NULL CHECK(actual_return_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
    damage_penalty_total INTEGER NOT NULL CHECK(damage_penalty_total >= 0),
    notes TEXT,
    created_at TEXT NOT NULL,
    FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE RESTRICT ON UPDATE RESTRICT
  )
  ''',
  '''
  CREATE TABLE return_items (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    return_record_id INTEGER NOT NULL,
    booking_item_id INTEGER NOT NULL UNIQUE,
    good_quantity INTEGER NOT NULL CHECK(good_quantity >= 0),
    damaged_quantity INTEGER NOT NULL CHECK(damaged_quantity >= 0),
    lost_quantity INTEGER NOT NULL CHECK(lost_quantity >= 0),
    replacement_price_snapshot INTEGER NOT NULL CHECK(replacement_price_snapshot >= 0),
    penalty_amount INTEGER NOT NULL CHECK(penalty_amount >= 0),
    FOREIGN KEY (return_record_id) REFERENCES return_records(id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    FOREIGN KEY (booking_item_id) REFERENCES booking_items(id) ON DELETE RESTRICT ON UPDATE RESTRICT
  )
  ''',
  '''
  CREATE TABLE stock_movements (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    rental_item_id INTEGER NOT NULL,
    movement_type TEXT NOT NULL CHECK(movement_type IN ('restock', 'damage', 'loss', 'correction')),
    quantity_delta INTEGER NOT NULL CHECK(quantity_delta <> 0),
    reference_booking_id INTEGER,
    notes TEXT,
    created_at TEXT NOT NULL,
    CHECK(
      (movement_type = 'restock' AND quantity_delta > 0)
      OR (movement_type IN ('damage', 'loss') AND quantity_delta < 0)
      OR (movement_type = 'correction' AND quantity_delta <> 0)
    ),
    FOREIGN KEY (rental_item_id) REFERENCES rental_items(id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    FOREIGN KEY (reference_booking_id) REFERENCES bookings(id) ON DELETE RESTRICT ON UPDATE RESTRICT
  )
  ''',
  'CREATE INDEX idx_customers_phone ON customers(phone)',
  'CREATE INDEX idx_bookings_status ON bookings(status)',
  'CREATE INDEX idx_bookings_start_date ON bookings(start_date)',
  'CREATE INDEX idx_bookings_end_date ON bookings(end_date)',
  'CREATE INDEX idx_bookings_customer_id ON bookings(customer_id)',
  'CREATE INDEX idx_booking_items_rental_item_id ON booking_items(rental_item_id)',
  'CREATE INDEX idx_return_records_actual_return_date ON return_records(actual_return_date)',
  'CREATE INDEX idx_return_items_return_record_id ON return_items(return_record_id)',
  'CREATE INDEX idx_stock_movements_rental_item_id ON stock_movements(rental_item_id)',
  'CREATE INDEX idx_stock_movements_reference_booking_id ON stock_movements(reference_booking_id)',
];
