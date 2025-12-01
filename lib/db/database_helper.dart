import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  // Singleton pattern
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  // Constantes para las tablas
  static const String tableClientes = 'clientes';
  static const String tableProductosFiados = 'productos_fiados';

  // Versión de la base de datos
  static const int _databaseVersion = 2;

  // Nombre de la base de datos
  static const String _databaseName = 'negocio_fiados.db';

  // Getter para la base de datos
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  // Inicializar la base de datos
  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), _databaseName);
    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  // Crear las tablas
  Future<void> _onCreate(Database db, int version) async {
    // Tabla Clientes
    await db.execute('''
      CREATE TABLE $tableClientes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL,
        telefono TEXT
      )
    ''');

    // Tabla Productos Fiados
    await db.execute('''
      CREATE TABLE $tableProductosFiados (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        cliente_id INTEGER NOT NULL,
        producto TEXT NOT NULL,
        cantidad INTEGER NOT NULL,
        precio_unitario REAL NOT NULL,
        fecha TEXT NOT NULL,
        pagado INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (cliente_id) REFERENCES $tableClientes (id) ON DELETE CASCADE
      )
    ''');
  }

  // Manejar actualizaciones de la base de datos
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Migraciones por versiones
    if (oldVersion < 2) {
      // Añadir columna 'pagado' a productos_fiados (0 = no, 1 = sí)
      await db.execute(
        'ALTER TABLE $tableProductosFiados ADD COLUMN pagado INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  // ==================== OPERACIONES CRUD PARA CLIENTES ====================

  // Crear cliente
  Future<int> insertCliente(Map<String, dynamic> cliente) async {
    Database db = await database;
    return await db.insert(tableClientes, cliente);
  }

  // Listar todos los clientes
  Future<List<Map<String, dynamic>>> getClientes() async {
    Database db = await database;
    return await db.query(tableClientes, orderBy: 'nombre ASC');
  }

  // Obtener un cliente por ID
  Future<Map<String, dynamic>?> getClienteById(int id) async {
    Database db = await database;
    List<Map<String, dynamic>> results = await db.query(
      tableClientes,
      where: 'id = ?',
      whereArgs: [id],
    );
    return results.isNotEmpty ? results.first : null;
  }

  // Actualizar cliente
  Future<int> updateCliente(int id, Map<String, dynamic> cliente) async {
    Database db = await database;
    return await db.update(
      tableClientes,
      cliente,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Eliminar cliente (también eliminará sus productos fiados por CASCADE)
  Future<int> deleteCliente(int id) async {
    Database db = await database;
    return await db.delete(tableClientes, where: 'id = ?', whereArgs: [id]);
  }

  // Obtener cliente con información agregada (total productos fiados y deuda)
  Future<Map<String, dynamic>?> getClienteConDeuda(int id) async {
    Database db = await database;

    List<Map<String, dynamic>> result = await db.rawQuery(
      '''
      SELECT 
        c.id,
        c.nombre,
        c.telefono,
        COUNT(pf.id) as total_productos_fiados,
        COALESCE(SUM(CASE WHEN pf.pagado = 0 THEN pf.cantidad * pf.precio_unitario ELSE 0 END), 0) as deuda_total
      FROM $tableClientes c
      LEFT JOIN $tableProductosFiados pf ON c.id = pf.cliente_id
      WHERE c.id = ?
      GROUP BY c.id
    ''',
      [id],
    );

    return result.isNotEmpty ? result.first : null;
  }

  // Obtener todos los clientes con su deuda
  Future<List<Map<String, dynamic>>> getClientesConDeuda() async {
    Database db = await database;

    return await db.rawQuery('''
      SELECT 
        c.id,
        c.nombre,
        c.telefono,
        COUNT(pf.id) as total_productos_fiados,
        COALESCE(SUM(CASE WHEN pf.pagado = 0 THEN pf.cantidad * pf.precio_unitario ELSE 0 END), 0) as deuda_total
      FROM $tableClientes c
      LEFT JOIN $tableProductosFiados pf ON c.id = pf.cliente_id
      GROUP BY c.id
      ORDER BY c.nombre ASC
    ''');
  }

  // ==================== OPERACIONES CRUD PARA PRODUCTOS FIADOS ====================

  // Crear producto fiado
  Future<int> insertProductoFiado(Map<String, dynamic> productoFiado) async {
    Database db = await database;
    return await db.insert(tableProductosFiados, productoFiado);
  }

  // Listar todos los productos fiados de un cliente
  Future<List<Map<String, dynamic>>> getProductosFiadosByCliente(
    int clienteId,
  ) async {
    Database db = await database;
    return await db.query(
      tableProductosFiados,
      where: 'cliente_id = ?',
      whereArgs: [clienteId],
      orderBy: 'fecha DESC',
    );
  }

  // Obtener un producto fiado por ID
  Future<Map<String, dynamic>?> getProductoFiadoById(int id) async {
    Database db = await database;
    List<Map<String, dynamic>> results = await db.query(
      tableProductosFiados,
      where: 'id = ?',
      whereArgs: [id],
    );
    return results.isNotEmpty ? results.first : null;
  }

  // Actualizar producto fiado
  Future<int> updateProductoFiado(
    int id,
    Map<String, dynamic> productoFiado,
  ) async {
    Database db = await database;
    return await db.update(
      tableProductosFiados,
      productoFiado,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Marcar producto como pagado/no pagado
  Future<int> setProductoPagado(int id, bool pagado) async {
    Database db = await database;
    return await db.update(
      tableProductosFiados,
      {'pagado': pagado ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Eliminar producto fiado
  Future<int> deleteProductoFiado(int id) async {
    Database db = await database;
    return await db.delete(
      tableProductosFiados,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Calcular deuda total de un cliente
  Future<double> calcularDeudaCliente(int clienteId) async {
    Database db = await database;

    List<Map<String, dynamic>> result = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(cantidad * precio_unitario), 0) as deuda_total
      FROM $tableProductosFiados
      WHERE cliente_id = ? AND pagado = 0
    ''',
      [clienteId],
    );

    final deuda = result.first['deuda_total'];
    if (deuda == null) return 0.0;
    if (deuda is num) return deuda.toDouble();
    // Fallback: try parsing
    return double.tryParse(deuda.toString()) ?? 0.0;
  }

  // Contar productos fiados de un cliente
  Future<int> contarProductosFiados(int clienteId) async {
    Database db = await database;

    List<Map<String, dynamic>> result = await db.rawQuery(
      '''
      SELECT COUNT(*) as total
      FROM $tableProductosFiados
      WHERE cliente_id = ?
    ''',
      [clienteId],
    );

    final total = result.first['total'];
    if (total == null) return 0;
    if (total is int) return total;
    if (total is num) return total.toInt();
    return int.tryParse(total.toString()) ?? 0;
  }

  // ==================== UTILIDADES ====================

  // Cerrar la base de datos
  Future<void> close() async {
    Database db = await database;
    await db.close();
  }

  // Eliminar toda la base de datos (útil para desarrollo/testing)
  Future<void> deleteDatabase() async {
    String path = join(await getDatabasesPath(), _databaseName);
    await databaseFactory.deleteDatabase(path);
    _database = null;
  }

  // Obtener estadísticas generales
  Future<Map<String, dynamic>> getEstadisticas() async {
    Database db = await database;

    List<Map<String, dynamic>> totalClientes = await db.rawQuery(
      'SELECT COUNT(*) as total FROM $tableClientes',
    );

    List<Map<String, dynamic>> totalProductos = await db.rawQuery(
      'SELECT COUNT(*) as total FROM $tableProductosFiados',
    );

    List<Map<String, dynamic>> deudaTotal = await db.rawQuery(
      'SELECT COALESCE(SUM(CASE WHEN pagado = 0 THEN cantidad * precio_unitario ELSE 0 END), 0) as total FROM $tableProductosFiados',
    );

    // Normalizar tipos: devolver ints y double
    final tc = totalClientes.first['total'];
    final tp = totalProductos.first['total'];
    final dt = deudaTotal.first['total'];

    int parseInt(dynamic v) {
      if (v == null) return 0;
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse(v.toString()) ?? 0;
    }

    double parseDouble(dynamic v) {
      if (v == null) return 0.0;
      if (v is double) return v;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? 0.0;
    }

    return {
      'total_clientes': parseInt(tc),
      'total_productos_fiados': parseInt(tp),
      'deuda_total': parseDouble(dt),
    };
  }
}
