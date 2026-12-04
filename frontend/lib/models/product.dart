class Product {
  const Product({
    required this.id,
    required this.categoriaId,
    required this.nombre,
    required this.descripcion,
    required this.precio,
    required this.categoria,
    this.imageUrl,
    this.disponible = true,
    this.estado = 'ACTIVO',
  });

  final int id;
  final int categoriaId;
  final String nombre;
  final String descripcion;
  final double precio;
  final String categoria;
  final String? imageUrl;
  final bool disponible;
  final String estado;

  factory Product.fromJson(Map<String, dynamic> j, {String? baseUrl}) {
    final rawImage = j['imagenUrl'] as String?;
    final resolvedImage = rawImage == null
        ? null
        : rawImage.startsWith('/') && baseUrl != null
            ? '$baseUrl$rawImage'
            : rawImage;
    return Product(
      id: (j['id'] as num).toInt(),
      categoriaId: (j['categoriaId'] as num?)?.toInt() ?? 0,
      nombre: j['nombre'] as String,
      descripcion: j['descripcion'] as String? ?? '',
      precio: (j['precio'] as num).toDouble(),
      categoria: j['categoria'] as String,
      imageUrl: resolvedImage,
      disponible: j['disponible'] as bool? ?? true,
      estado: j['estado'] as String? ?? ((j['disponible'] as bool? ?? true) ? 'ACTIVO' : 'INACTIVO'),
    );
  }
}
