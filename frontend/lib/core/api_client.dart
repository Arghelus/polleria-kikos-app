import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/address.dart';
import '../models/delivery.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/reservation.dart';
import '../models/sede.dart';
import '../models/session.dart';

class ApiException implements Exception { const ApiException(this.message); final String message; @override String toString()=>message; }
class RiderOption { const RiderOption({required this.id,required this.nombre});final int id;final String nombre;factory RiderOption.fromJson(Map<String,dynamic> j)=>RiderOption(id:(j['id'] as num).toInt(),nombre:j['nombre']); }

class ApiClient {
  ApiClient({String? baseUrl}):baseUrl=baseUrl??const String.fromEnvironment('API_BASE_URL',defaultValue:'http://10.0.2.2:3000/api');
  final String baseUrl; String? token;
  void clearSession()=>token=null;
  Map<String,String> get _headers=>{'Content-Type':'application/json',if(token!=null)'Authorization':'Bearer $token'};
  Future<Map<String,dynamic>> _decode(http.Response r) async { if(r.body.isEmpty){if(r.statusCode>=400)throw const ApiException('Solicitud fallida');return{};} final b=jsonDecode(r.body) as Map<String,dynamic>;if(r.statusCode>=400){final message=b['mensaje'] as String? ?? 'Solicitud fallida';final detail=b['detalle'] as String?;throw ApiException(detail==null||detail.isEmpty?message:'$message\n$detail');}return b; }
  Future<Map<String,dynamic>> _get(String path) async=>_decode(await http.get(Uri.parse('$baseUrl$path'),headers:_headers));
  Future<Map<String,dynamic>> _post(String path,Object? body) async=>_decode(await http.post(Uri.parse('$baseUrl$path'),headers:_headers,body:jsonEncode(body)));
  Future<Map<String,dynamic>> _patch(String path,Object? body) async=>_decode(await http.patch(Uri.parse('$baseUrl$path'),headers:_headers,body:jsonEncode(body)));
  Future<Map<String,dynamic>> _delete(String path) async=>_decode(await http.delete(Uri.parse('$baseUrl$path'),headers:_headers));

  Future<Session> login(String id,String password) async { final b=await _post('/auth/login',{'identificador':id,'password':password});token=b['token'];return Session(token:token!,user:SessionUser.fromJson(b['usuario'])); }
  Future<Map<String,dynamic>> requestRegisterCode(String phone,String channel)=>_post('/auth/registro/codigo',{'telefono':phone,'canal':channel});
  Future<String> verifyRegisterCode(String phone,String code) async=>(await _post('/auth/registro/verificar',{'telefono':phone,'codigo':code}))['verificationToken'];
  Future<Session> completeRegister({required String verificationToken,required String nombres,required String apellidos,required String password,required String direccion,required String referencia,required double latitud,required double longitud}) async { final b=await _post('/auth/registro/completar',{'verificationToken':verificationToken,'nombres':nombres,'apellidos':apellidos,'password':password,'direccion':direccion,'referencia':referencia,'latitud':latitud,'longitud':longitud});token=b['token'];return Session(token:token!,user:SessionUser.fromJson(b['usuario'])); }
  Future<Map<String,dynamic>> requestRecoveryCode(String phone,String channel)=>_post('/auth/recuperacion/codigo',{'telefono':phone,'canal':channel});
  Future<String> verifyRecoveryCode(String phone,String code) async=>(await _post('/auth/recuperacion/verificar',{'telefono':phone,'codigo':code}))['verificationToken'];
  Future<void> resetPassword(String verificationToken,String password) async{await _post('/auth/recuperacion/restablecer',{'verificationToken':verificationToken,'password':password});}

  Future<List<SedeModel>> getSedes() async=>((await _get('/sedes'))['sedes'] as List).map((e)=>SedeModel.fromJson(e)).toList();
  Future<List<SedeModel>> getNearestSedes(double lat,double lng) async=>((await _get('/sedes/cercanas?latitud=$lat&longitud=$lng'))['sedes'] as List).map((e)=>SedeModel.fromJson(e)).toList();
  Future<List<ClientAddress>> getAddresses() async=>((await _get('/direcciones'))['direcciones'] as List).map((e)=>ClientAddress.fromJson(e)).toList();
  Future<ClientAddress> createAddress({required String alias,required String direccion,required String referencia,required double latitud,required double longitud,bool predeterminada=false}) async=>ClientAddress.fromJson((await _post('/direcciones',{'alias':alias,'direccion':direccion,'referencia':referencia,'latitud':latitud,'longitud':longitud,'predeterminada':predeterminada}))['direccion']);
  Future<void> setDefaultAddress(int id) async{await _patch('/direcciones/$id/predeterminada',{});}

  Future<List<Product>> getProducts() async=>((await _get('/productos'))['productos'] as List).map((e)=>Product.fromJson(e,baseUrl:baseUrl)).toList();
  Future<List<Product>> getAdminProducts() async=>((await _get('/productos/admin/listado'))['productos'] as List).map((e)=>Product.fromJson(e,baseUrl:baseUrl)).toList();
  Future<List<Map<String,dynamic>>> getProductCategories() async=>List<Map<String,dynamic>>.from((await _get('/productos/admin/categorias'))['categorias'] as List);
  Future<Product> createProduct({required int categoriaId,required String nombre,required String descripcion,required double precio}) async=>Product.fromJson((await _post('/productos',{'categoriaId':categoriaId,'nombre':nombre,'descripcion':descripcion,'precio':precio}))['producto'],baseUrl:baseUrl);
  Future<Product> updateProduct({required int id,required int categoriaId,required String nombre,required String descripcion,required double precio,required String estado}) async=>Product.fromJson((await _patch('/productos/$id',{'categoriaId':categoriaId,'nombre':nombre,'descripcion':descripcion,'precio':precio,'estado':estado}))['producto'],baseUrl:baseUrl);
  Future<void> uploadProductImage(int id,Uint8List bytes,String mime) async{
    final headers=<String,String>{'Content-Type':mime,if(token!=null)'Authorization':'Bearer $token'};
    await _decode(await http.post(Uri.parse('$baseUrl/productos/$id/imagen'),headers:headers,body:bytes));
  }
  Future<void> deleteProductImage(int id) async{await _delete('/productos/$id/imagen');}

  Future<List<OrderModel>> getOrders() async=>((await _get('/pedidos'))['pedidos'] as List).map((e)=>OrderModel.fromJson(e)).toList();
  Future<OrderModel> createOrder({int? direccionId,String? direccion,String referencia='',String alias='Casa',double? latitud,double? longitud,required Map<int,int> cart,String? observaciones}) async { final payload=<String,dynamic>{if(direccionId!=null)'direccionId':direccionId,if(direccion!=null)'direccion':direccion,'referencia':referencia,'alias':alias,if(latitud!=null)'latitud':latitud,if(longitud!=null)'longitud':longitud,if(observaciones!=null)'observaciones':observaciones,'items':cart.entries.map((e)=>{'productId':e.key,'cantidad':e.value}).toList()};final b=await _post('/pedidos',payload);return OrderModel.fromJson(b['pedido']); }
  Future<OrderModel> updateOrderStatus(int id,String estado,{String? observacion}) async{
    final payload=<String,dynamic>{'estado':estado};
    if(observacion!=null&&observacion.trim().isNotEmpty)payload['observacion']=observacion.trim();
    return OrderModel.fromJson((await _patch('/pedidos/$id/estado',payload))['pedido']);
  }
  Future<String> getDeliveryCode(int id) async=>(await _get('/pedidos/$id/codigo-entrega'))['codigo'];
  Future<List<Map<String,dynamic>>> getOrderRelocations(int id) async=>List<Map<String,dynamic>>.from((await _get('/pedidos/$id/reubicaciones'))['reubicaciones'] as List);
  Future<void> respondOrderRelocation(int id,int relocationId,bool accept) async{await _patch('/pedidos/$id/reubicaciones/$relocationId',{'aceptar':accept});}
  Future<Map<String,dynamic>> createPayment(int id,String method)=>_post('/pagos/$id',{'metodo':method});

  Future<List<ReservationModel>> getReservations() async=>((await _get('/reservas'))['reservas'] as List).map((e)=>ReservationModel.fromJson(e)).toList();
  Future<List<ReservationSlot>> getAvailability(int sedeId,String date) async=>((await _get('/reservas/disponibilidad?sedeId=$sedeId&fecha=$date'))['slots'] as List).map((e)=>ReservationSlot.fromJson(e)).toList();
  Future<ReservationModel> createReservation({required int sedeId,required String date,required String time,required int people}) async=>ReservationModel.fromJson((await _post('/reservas',{'sedeId':sedeId,'fecha':date,'hora':time,'personas':people}))['reserva']);
  Future<void> updateReservation(int id,String status) async{await _patch('/reservas/$id/estado',{'estado':status});}
  Future<List<Map<String,dynamic>>> getReservationRelocations(int id) async=>List<Map<String,dynamic>>.from((await _get('/reservas/$id/reubicaciones'))['reubicaciones'] as List);
  Future<void> proposeReservationRelocation(int id,int sedeId,String motive) async{await _post('/reservas/$id/reubicaciones',{'sedeId':sedeId,'motivo':motive});}
  Future<void> respondReservationRelocation(int id,int relocationId,bool accept) async{await _patch('/reservas/$id/reubicaciones/$relocationId',{'aceptar':accept});}

  Future<List<RiderOption>> getRiders() async=>((await _get('/usuarios/motorizados'))['motorizados'] as List).map((e)=>RiderOption.fromJson(e)).toList();
  Future<List<DeliveryLot>> getLots() async=>((await _get('/delivery/lotes'))['lotes'] as List).map((e)=>DeliveryLot.fromJson(e)).toList();
  Future<DeliveryLot> createLot(int riderId,List<int> orderIds) async=>DeliveryLot.fromJson((await _post('/delivery/lotes',{'riderId':riderId,'orderIds':orderIds}))['lote']);
  Future<DeliveryLot> startLot(int id) async=>DeliveryLot.fromJson((await _post('/delivery/lotes/$id/iniciar',{}))['lote']);
  Future<void> postLocation(int lotId,double lat,double lng) async{await _post('/delivery/lotes/$lotId/ubicaciones',{'latitud':lat,'longitud':lng});}
  Future<RiderLocation?> latestLocation(int lotId) async{final b=await _get('/delivery/lotes/$lotId/ubicacion');return b['ubicacion']==null?null:RiderLocation.fromJson(b['ubicacion']);}
  Future<void> confirmDelivery(int orderId,String code) async{await _post('/delivery/pedidos/$orderId/confirmar',{'codigo':code});}

  Future<void> rateOrder(int id,int score,String comment) async{await _post('/feedback/pedidos/$id/calificacion',{'puntuacion':score,'comentario':comment});}
  Future<void> createIncident({int? orderId,required String type,required String description}) async{await _post('/feedback/incidencias',{'pedidoId':orderId,'tipo':type,'descripcion':description});}
  Future<List<Map<String,dynamic>>> getIncidents() async=>List<Map<String,dynamic>>.from((await _get('/feedback/incidencias'))['incidencias'] as List);
  Future<void> updateIncident(int id,String status) async{await _patch('/feedback/incidencias/$id',{'estado':status});}
  Future<Map<String,dynamic>> getDashboard() async=>await _get('/dashboard');
}
