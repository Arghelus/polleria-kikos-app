class LotOrder {
  const LotOrder({required this.id,required this.codigo,required this.orden,required this.estado,required this.direccion,required this.latitud,required this.longitud,required this.cliente,this.referencia,this.telefono,this.fechaEntrega});
  final int id,orden; final String codigo,estado,direccion,cliente; final double latitud,longitud; final String? referencia,telefono,fechaEntrega;
  factory LotOrder.fromJson(Map<String,dynamic> j)=>LotOrder(id:(j['id'] as num).toInt(),codigo:j['codigo'],orden:(j['orden'] as num).toInt(),estado:j['estado'],direccion:j['direccion'],referencia:j['referencia'] as String?,latitud:(j['latitud'] as num).toDouble(),longitud:(j['longitud'] as num).toDouble(),telefono:j['telefono'] as String?,cliente:j['cliente'],fechaEntrega:j['fechaEntrega'] as String?);
}
class DeliveryLot {
  const DeliveryLot({required this.id,required this.sedeId,required this.sede,required this.motorizadoId,required this.motorizado,required this.estado,required this.fechaAsignacion,required this.pedidos,this.fechaInicio,this.fechaFin});
  final int id,sedeId,motorizadoId; final String sede,motorizado,estado,fechaAsignacion; final String? fechaInicio,fechaFin; final List<LotOrder> pedidos;
  factory DeliveryLot.fromJson(Map<String,dynamic> j)=>DeliveryLot(id:(j['id'] as num).toInt(),sedeId:(j['sedeId'] as num).toInt(),sede:j['sede'],motorizadoId:(j['motorizadoId'] as num).toInt(),motorizado:j['motorizado'],estado:j['estado'],fechaAsignacion:j['fechaAsignacion'],fechaInicio:j['fechaInicio'] as String?,fechaFin:j['fechaFin'] as String?,pedidos:(j['pedidos'] as List).map((x)=>LotOrder.fromJson(x)).toList());
}
class RiderLocation { const RiderLocation({required this.latitud,required this.longitud,required this.fechaHora}); final double latitud,longitud;final String fechaHora;factory RiderLocation.fromJson(Map<String,dynamic> j)=>RiderLocation(latitud:(j['latitud'] as num).toDouble(),longitud:(j['longitud'] as num).toDouble(),fechaHora:j['fechaHora']);}
