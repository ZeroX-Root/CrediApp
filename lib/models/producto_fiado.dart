class ProductoFiado {
  final int? id;
  final int clienteId;
  final String producto;
  final int cantidad;
  final double precioUnitario;
  final DateTime fecha;
  final bool pagado;

  // Constructor
  ProductoFiado({
    this.id,
    required this.clienteId,
    required this.producto,
    required this.cantidad,
    required this.precioUnitario,
    required this.fecha,
    this.pagado = false,
  });

  // Calcular el total del producto fiado
  double get total => cantidad * precioUnitario;

  // Convertir el objeto ProductoFiado a Map (para guardar en la base de datos)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'cliente_id': clienteId,
      'producto': producto,
      'cantidad': cantidad,
      'precio_unitario': precioUnitario,
      'fecha': fecha.toIso8601String(), // Convertir DateTime a String
      'pagado': pagado ? 1 : 0,
    };
  }

  // Crear un objeto ProductoFiado desde un Map (al leer de la base de datos)
  factory ProductoFiado.fromMap(Map<String, dynamic> map) {
    return ProductoFiado(
      id: map['id'] as int?,
      clienteId: map['cliente_id'] as int,
      producto: map['producto'] as String,
      cantidad: map['cantidad'] as int,
      precioUnitario: (map['precio_unitario'] as num).toDouble(),
      fecha: DateTime.parse(
        map['fecha'] as String,
      ), // Convertir String a DateTime
      pagado: (map['pagado'] == null)
          ? false
          : ((map['pagado'] as num).toInt() == 1),
    );
  }

  // Crear una copia del objeto con algunos campos modificados
  ProductoFiado copyWith({
    int? id,
    int? clienteId,
    String? producto,
    int? cantidad,
    double? precioUnitario,
    DateTime? fecha,
    bool? pagado,
  }) {
    return ProductoFiado(
      id: id ?? this.id,
      clienteId: clienteId ?? this.clienteId,
      producto: producto ?? this.producto,
      cantidad: cantidad ?? this.cantidad,
      precioUnitario: precioUnitario ?? this.precioUnitario,
      fecha: fecha ?? this.fecha,
      pagado: pagado ?? this.pagado,
    );
  }

  // Método toString para facilitar el debug
  @override
  String toString() {
    return 'ProductoFiado(id: $id, clienteId: $clienteId, producto: $producto, cantidad: $cantidad, precioUnitario: $precioUnitario, fecha: $fecha, pagado: $pagado, total: $total)';
  }

  // Comparación de objetos
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ProductoFiado &&
        other.id == id &&
        other.clienteId == clienteId &&
        other.producto == producto &&
        other.cantidad == cantidad &&
        other.precioUnitario == precioUnitario &&
        other.fecha == fecha &&
        other.pagado == pagado;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        clienteId.hashCode ^
        producto.hashCode ^
        cantidad.hashCode ^
        precioUnitario.hashCode ^
        fecha.hashCode ^
        pagado.hashCode;
  }
}
