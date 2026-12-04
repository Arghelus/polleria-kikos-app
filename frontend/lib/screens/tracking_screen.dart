import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/api_client.dart';
import '../models/order.dart';
import '../models/delivery.dart';
import '../theme.dart';

class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key,required this.api,required this.order});
  final ApiClient api; final OrderModel order;
  @override State<TrackingScreen> createState()=>_TrackingScreenState();
}
class _TrackingScreenState extends State<TrackingScreen>{
  RiderLocation? loc;Timer? timer;bool loading=true;String? error;
  @override void initState(){super.initState();load();timer=Timer.periodic(const Duration(seconds:10),(_)=>load(silent:true));}
  Future<void> load({bool silent=false}) async{if(widget.order.loteId==null){setState(()=>loading=false);return;}try{final l=await widget.api.latestLocation(widget.order.loteId!);if(mounted)setState((){loc=l;loading=false;error=null;});}catch(e){if(mounted&&!silent)setState((){loading=false;error='$e';});}}
  @override void dispose(){timer?.cancel();super.dispose();}
  @override Widget build(BuildContext context){final rider=loc==null?null:LatLng(loc!.latitud,loc!.longitud);final client=LatLng(widget.order.latitud,widget.order.longitud);return Scaffold(appBar:AppBar(title:Text('Seguimiento ${widget.order.codigo}')),body:loading?const Center(child:CircularProgressIndicator()):error!=null?Center(child:Text(error!)):Column(children:[Expanded(child:FlutterMap(options:MapOptions(initialCenter:rider??client,initialZoom:15),children:[TileLayer(urlTemplate:'https://tile.openstreetmap.org/{z}/{x}/{y}.png',userAgentPackageName:'com.kikos.app'),MarkerLayer(markers:[Marker(point:client,width:46,height:46,child:const Icon(Icons.home,color:KikosColors.red,size:42)),if(rider!=null)Marker(point:rider,width:46,height:46,child:const Icon(Icons.delivery_dining,color:KikosColors.green,size:42))])])),Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(widget.order.direccion,style:const TextStyle(fontWeight:FontWeight.w900)),if(widget.order.rider!=null)Text('Motorizado: ${widget.order.rider}'),Text(loc==null?'Esperando primera ubicación del motorizado':'Última ubicación: ${loc!.fechaHora}',style:const TextStyle(fontSize:12)),const SizedBox(height:8),SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:()=>load(),icon:const Icon(Icons.refresh),label:const Text('Actualizar ubicación')))]))]));}
}
