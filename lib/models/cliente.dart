class Cliente {
  final int? id;
  final String nombre;
  final String? telefono;

  // Constructor
  Cliente({this.id, required this.nombre, this.telefono});

  // Convertir el objeto Cliente a Map (para guardar en la base de datos)
  Map<String, dynamic> toMap() {
    return {'id': id, 'nombre': nombre, 'telefono': telefono};
  }

  // Crear un objeto Cliente desde un Map (al leer de la base de datos)
  factory Cliente.fromMap(Map<String, dynamic> map) {
    return Cliente(
      id: map['id'] as int?,
      nombre: map['nombre'] as String,
      telefono: map['telefono'] as String?,
    );
  }

  // Crear una copia del objeto con algunos campos modificados
  Cliente copyWith({int? id, String? nombre, String? telefono}) {
    return Cliente(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      telefono: telefono ?? this.telefono,
    );
  }

  // Método toString para facilitar el debug
  @override
  String toString() {
    return 'Cliente(id: $id, nombre: $nombre, telefono: $telefono)';
  }

  // Comparación de objetos
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Cliente &&
        other.id == id &&
        other.nombre == nombre &&
        other.telefono == telefono;
  }

  @override
  int get hashCode => id.hashCode ^ nombre.hashCode ^ telefono.hashCode;
}
