import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../domain/models/product.dart';

class ProductDatabaseService {
  ProductDatabaseService._();
  static final ProductDatabaseService instance = ProductDatabaseService._();

  static const _databaseName = 'rupa_rempah.db';
  static const _tableName = 'products';

  Database? _database;

  Future<Database> get _db async {
    return _database ??= await _openDatabase();
  }

  Future<Database> _openDatabase() async {
    final dbPath = kIsWeb ? _databaseName : join(await getDatabasesPath(), _databaseName);
    return openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id         INTEGER PRIMARY KEY AUTOINCREMENT,
            name       TEXT    NOT NULL,
            category   TEXT    NOT NULL,
            description TEXT   NOT NULL,
            price      INTEGER NOT NULL,
            image_path TEXT    NOT NULL,
            accent     INTEGER NOT NULL
          )
        ''');
        await _seed(db);
      },
    );
  }

  // ── Seed ─────────────────────────────────────────────────────────────────

  Future<void> _seed(Database db) async {
    final seedData = [
      {
        'name': 'Sabun Cair Herbal Az-Zahra',
        'category': 'Perawatan tubuh',
        'description': 'Sabun cair herbal untuk membersihkan dan menyegarkan kulit dengan lembut setiap hari.',
        'price': 20000,
        'image_path': 'assets/products/Sabun-Cair-Herbal-Az-Zahra.png',
        'accent': 0xFFE9B949,
      },
      {
        'name': 'Lulur Kuning Sekar Sari Original',
        'category': 'Perawatan tubuh',
        'description': 'Lulur rempah untuk membantu menghaluskan, membersihkan, dan merawat kulit agar tampak lebih cerah.',
        'price': 64999,
        'image_path': 'assets/products/lulur-kuning.png',
        'accent': 0xFFD7B58D,
      },
      {
        'name': 'Lulur Rempah Hitam',
        'category': 'Perawatan tubuh',
        'description': 'Lulur rempah untuk membantu mengangkat sel kulit mati dan membuat kulit terasa lebih bersih serta lembut.',
        'price': 14999,
        'image_path': 'assets/products/lulur-rempah-hitam.png',
        'accent': 0xFF6D5546,
      },
      {
        'name': 'Facial Peeling Scrub Rempah',
        'category': 'Perawatan wajah',
        'description': 'Scrub wajah berbahan rempah untuk membantu membersihkan kulit dan mengangkat sel kulit mati dengan lembut.',
        'price': 13999,
        'image_path': 'assets/products/facial-peeling-scrub-rempah.png',
        'accent': 0xFFB9764A,
      },
      {
        'name': 'Deodorant Spray Yasmin Refill',
        'category': 'Perawatan tubuh',
        'description': 'Deodoran untuk membantu menjaga kesegaran tubuh dan memberikan rasa percaya diri sepanjang hari.',
        'price': 69999,
        'image_path': 'assets/products/deodorant-teen.png',
        'accent': 0xFF8DB58A,
      },
      {
        'name': 'Herbal Body and Facial Ball Compress Manisha',
        'category': 'Perawatan tubuh',
        'description': 'Kompres herbal untuk membantu memberikan sensasi rileks pada perawatan tubuh dan wajah.',
        'price': 19999,
        'image_path': 'assets/products/Herbal-Body-and-Facial-Ball-Compress-Manisha.png',
        'accent': 0xFFA3C66C,
      },
    ];

    for (final row in seedData) {
      await db.insert(_tableName, row);
    }
  }

  // ── CRUD ─────────────────────────────────────────────────────────────────

  Future<List<Product>> getAll() async {
    final db = await _db;
    final rows = await db.query(_tableName, orderBy: 'id ASC');
    return rows.map(_fromMap).toList();
  }

  Future<Product> insert(Product product) async {
    final db = await _db;
    final id = await db.insert(_tableName, product.toMap());
    return product.copyWith(id: id);
  }

  Future<void> update(Product product) async {
    final db = await _db;
    await db.update(
      _tableName,
      product.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  Future<void> delete(int id) async {
    final db = await _db;
    await db.delete(_tableName, where: 'id = ?', whereArgs: [id]);
  }

  // ── Konversi ─────────────────────────────────────────────────────────────

  Product _fromMap(Map<String, dynamic> map) => Product(
        id: map['id'] as int?,
        name: map['name'] as String,
        category: map['category'] as String,
        description: map['description'] as String,
        price: map['price'] as int,
        imagePath: map['image_path'] as String,
        accent: ((map['accent'] as int) & 0xFFFFFFFF),
      );
}
