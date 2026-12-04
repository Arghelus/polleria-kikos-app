import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../models/product.dart';
import '../theme.dart';
import '../widgets/kikos_header.dart';

class GuestCatalogScreen extends StatelessWidget {
  const GuestCatalogScreen({super.key,required this.api});
  final ApiClient api;
  @override Widget build(BuildContext context)=>Scaffold(appBar:const KikosHeader(title:'Catálogo Kiko\'s'),body:FutureBuilder<List<Product>>(future:api.getProducts(),builder:(_,s){if(!s.hasData)return const Center(child:CircularProgressIndicator());return ListView(padding:const EdgeInsets.all(14),children:[const Text('Modo invitado',style:TextStyle(fontSize:22,fontWeight:FontWeight.w900)),const Text('Puedes explorar la carta. Para realizar pedidos o reservas debes crear una cuenta.'),const SizedBox(height:12),...s.data!.map((p)=>Card(child:ListTile(leading:const CircleAvatar(backgroundColor:KikosColors.yellow,child:Text('🍽️')),title:Text(p.nombre,style:const TextStyle(fontWeight:FontWeight.w900)),subtitle:Text(p.descripcion),trailing:Text('S/ ${p.precio.toStringAsFixed(2)}',style:const TextStyle(fontWeight:FontWeight.w900,color:KikosColors.red)))))]);}));
}
