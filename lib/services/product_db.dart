import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/product.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('marketplace.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
      onOpen: (db) async {
        // Safe migration: add new columns if they don't exist
        final info = await db.rawQuery('PRAGMA table_info(products)');
        final cols = info.map((e) => (e['name'] as String).toLowerCase()).toSet();
        if (!cols.contains('gender')) {
          await db.execute("ALTER TABLE products ADD COLUMN gender TEXT DEFAULT 'Unisex'");
        }
        if (!cols.contains('morphologies')) {
          await db.execute("ALTER TABLE products ADD COLUMN morphologies TEXT DEFAULT ''");
        }
      },
    );
  }

  Future _createDB(Database db, int version) async {
    const productTable = '''
    CREATE TABLE products(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      imageUrl TEXT,
      price REAL NOT NULL,
      description TEXT,
      category TEXT,
      isFavorite INTEGER NOT NULL DEFAULT 0,
      isSold INTEGER NOT NULL DEFAULT 0,
      discount REAL DEFAULT 0,
      gender TEXT DEFAULT 'Unisex',
      morphologies TEXT DEFAULT ''
    );
    ''';

    await db.execute(productTable);
  }

  // Insert product
  Future<int> insertProduct(Product product) async {
    final db = await instance.database;
    return await db.insert('products', product.toMap());
  }

  // Get all products
  Future<List<Product>> getProducts() async {
    final db = await instance.database;
    final result = await db.query('products');
    return result.map((json) => Product.fromMap(json)).toList();
  }

  // Update product
  Future<int> updateProduct(Product product) async {
    final db = await database;
    return await db.update(
      'products',
      product.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  // Delete product
  Future<int> deleteProduct(int id) async {
    final db = await instance.database;
    return await db.delete(
      'products',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future close() async {
    final db = await _database;
    db?.close();
  }
}
