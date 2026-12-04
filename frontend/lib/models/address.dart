class ClientAddress {
  const ClientAddress({required this.id,required this.alias,required this.direccion,required this.referencia,required this.latitud,required this.longitud,required this.predeterminada});
  final int id; final String alias,direccion,referencia; final double latitud,longitud; final bool predeterminada;
  factory ClientAddress.fromJson(Map<String,dynamic> j)=>ClientAddress(id:(j['id'] as num).toInt(),alias:j['alias']??'Dirección',direccion:j['direccion'],referencia:j['referencia']??'',latitud:(j['latitud'] as num).toDouble(),longitud:(j['longitud'] as num).toDouble(),predeterminada:j['predeterminada']==true);
}
