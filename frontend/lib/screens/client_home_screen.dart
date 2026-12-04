import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api_client.dart';
import '../core/location_service.dart';
import '../models/address.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/reservation.dart';
import '../models/sede.dart';
import '../models/session.dart';
import '../theme.dart';
import '../widgets/kikos_header.dart';
import 'order_detail_screen.dart';

class ClientHomeScreen extends StatefulWidget {
  const ClientHomeScreen({super.key,required this.api,required this.user});
  final ApiClient api;final SessionUser user;
  @override State<ClientHomeScreen> createState()=>_ClientHomeScreenState();
}
class _ClientHomeScreenState extends State<ClientHomeScreen>{int tab=0;void logout(){widget.api.clearSession();Navigator.of(context).pushNamedAndRemoveUntil('/login',(route)=>false);}@override Widget build(BuildContext context)=>Scaffold(appBar:KikosHeader(title:'Bienvenido, ${widget.user.nombre.split(' ').first}',actions:[IconButton(tooltip:'Cerrar sesión',onPressed:logout,icon:const Icon(Icons.logout))]),body:switch(tab){0=>MenuPage(api:widget.api),1=>MyOrdersPage(api:widget.api),2=>ReservationsPage(api:widget.api),_=>SupportPage(api:widget.api)},bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:const[NavigationDestination(icon:Icon(Icons.restaurant_menu),label:'Carta'),NavigationDestination(icon:Icon(Icons.receipt_long),label:'Pedidos'),NavigationDestination(icon:Icon(Icons.event_seat),label:'Reservas'),NavigationDestination(icon:Icon(Icons.support_agent),label:'Ayuda')]));}

class MenuPage extends StatefulWidget{const MenuPage({super.key,required this.api});final ApiClient api;@override State<MenuPage> createState()=>_MenuPageState();}
class _MenuPageState extends State<MenuPage>{late Future<List<Product>> future=widget.api.getProducts();final cart=<int,int>{};String category='Todos';
 void add(Product p)=>setState(()=>cart[p.id]=(cart[p.id]??0)+1);
 @override Widget build(BuildContext context)=>FutureBuilder<List<Product>>(future:future,builder:(ctx,s){if(!s.hasData)return const Center(child:CircularProgressIndicator());final all=s.data!,cats=['Todos',...{for(final p in all)p.categoria}];final shown=category=='Todos'?all:all.where((p)=>p.categoria==category).toList();return Stack(children:[ListView(padding:const EdgeInsets.fromLTRB(14,14,14,100),children:[Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(borderRadius:BorderRadius.circular(18),gradient:const LinearGradient(colors:[Color(0xFF3B1C0F),Color(0xFF8B4A22)])),child:const Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('SÚPER COMBO\nFAMILIAR',style:TextStyle(color:Colors.white,fontSize:24,fontWeight:FontWeight.w900)),Text('Promociones y platos favoritos de Kiko\'s',style:TextStyle(color:Colors.white70))])),Text('🍗',style:TextStyle(fontSize:66))])),const SizedBox(height:12),SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:cats.map((c)=>Padding(padding:const EdgeInsets.only(right:8),child:ChoiceChip(label:Text(c),selected:c==category,onSelected:(_)=>setState(()=>category=c)))).toList())),const SizedBox(height:14),const Text('Platos de la carta',style:TextStyle(fontSize:18,fontWeight:FontWeight.w900)),const SizedBox(height:8),GridView.builder(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,childAspectRatio:.82,crossAxisSpacing:10,mainAxisSpacing:10),itemCount:shown.length,itemBuilder:(_,i)=>ProductCard(product:shown[i],onAdd:()=>add(shown[i])))]),if(cart.isNotEmpty)Positioned(left:16,right:16,bottom:18,child:FilledButton.icon(onPressed:()=>checkout(all),icon:const Icon(Icons.shopping_cart),label:Text('Ver carrito · ${cart.values.fold(0,(a,b)=>a+b)} productos')))]);});
 Future<void> checkout(List<Product> products) async {
  List<ClientAddress> addresses=[];
  try{addresses=await widget.api.getAddresses();}catch(_){}
  ClientAddress? selected=addresses.where((a)=>a.predeterminada).firstOrNull??addresses.firstOrNull;
  bool newAddress=selected==null;
  final alias=TextEditingController(text:'Casa');
  final address=TextEditingController();
  final reference=TextEditingController();
  String method='YAPE';
  bool busy=false;
  if(!mounted)return;
  final ok=await showModalBottomSheet<bool>(
    context:context,
    isScrollControlled:true,
    useSafeArea:true,
    builder:(context)=>StatefulBuilder(builder:(context,setS){
      final subtotal=cart.entries.fold<double>(0,(sum,e)=>sum+products.firstWhere((p)=>p.id==e.key).precio*e.value);
      return Padding(
        padding:EdgeInsets.fromLTRB(18,18,18,MediaQuery.viewInsetsOf(context).bottom+22),
        child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          const Text('Confirmar pedido',style:TextStyle(fontSize:22,fontWeight:FontWeight.w900)),
          const SizedBox(height:8),
          ...cart.entries.map((e){final p=products.firstWhere((x)=>x.id==e.key);return ListTile(contentPadding:EdgeInsets.zero,title:Text('${e.value} × ${p.nombre}'),trailing:Text('S/ ${(p.precio*e.value).toStringAsFixed(2)}'));}),
          Text('Productos: S/ ${subtotal.toStringAsFixed(2)}',style:const TextStyle(fontWeight:FontWeight.w800)),
          const Text('Delivery: se aplicará la tarifa vigente al confirmar.'),
          const SizedBox(height:12),
          DropdownButtonFormField<int>(
            key: ValueKey(newAddress ? -1 : selected?.id),
            initialValue:newAddress?-1:selected?.id,
            decoration:const InputDecoration(labelText:'Dirección de entrega'),
            items:[...addresses.map((a)=>DropdownMenuItem(value:a.id,child:Text('${a.alias} · ${a.direccion}',overflow:TextOverflow.ellipsis))),const DropdownMenuItem(value:-1,child:Text('Agregar nueva dirección'))],
            onChanged:(id)=>setS((){newAddress=id==-1;selected=newAddress?null:addresses.firstWhere((a)=>a.id==id);}),
          ),
          if(newAddress)...[
            const SizedBox(height:8),
            TextField(controller:alias,decoration:const InputDecoration(labelText:'Alias (Casa, Trabajo...)')),
            const SizedBox(height:8),
            TextField(controller:address,decoration:const InputDecoration(labelText:'Dirección')),
            const SizedBox(height:8),
            TextField(controller:reference,decoration:const InputDecoration(labelText:'Referencia')),
            const SizedBox(height:6),
            const Text('La ubicación actual se asociará a esta dirección para seleccionar la sede más cercana.',style:TextStyle(fontSize:12)),
          ] else if(selected!=null)...[
            const SizedBox(height:8),
            Text('📍 ${selected!.direccion}${selected!.referencia.isEmpty?'':' · ${selected!.referencia}'}',style:const TextStyle(fontSize:12)),
          ],
          const SizedBox(height:10),
          DropdownButtonFormField<String>(key: ValueKey(method),initialValue:method,decoration:const InputDecoration(labelText:'Método de pago'),items:const ['YAPE','PLIN','TARJETA','OTRO'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(),onChanged:(v)=>setS(()=>method=v!)),
          const SizedBox(height:14),
          FilledButton(
            onPressed:busy?null:()async{
              setS(()=>busy=true);
              try{
                int? addressId=selected?.id;
                if(newAddress){
                  if(address.text.trim().length<5)throw const ApiException('Ingresa una dirección válida');
                  final pos=await LocationService.current();
                  final created=await widget.api.createAddress(alias:alias.text.trim().isEmpty?'Casa':alias.text.trim(),direccion:address.text.trim(),referencia:reference.text.trim(),latitud:pos.latitude,longitud:pos.longitude,predeterminada:addresses.isEmpty);
                  addressId=created.id;
                }
                final order=await widget.api.createOrder(direccionId:addressId,cart:cart);
                final payment=await widget.api.createPayment(order.id,method);
                final redirect=payment['redirectUrl'] as String?;
                if(redirect!=null&&redirect.isNotEmpty)await launchUrl(Uri.parse(redirect),mode:LaunchMode.externalApplication);
                if(context.mounted){Navigator.pop(context,true);ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(payment['status']=='APROBADO'?'Pedido registrado y pago aprobado':'Pedido registrado. Completa el pago para continuar.')));}
              }on ApiException catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.message)));}
              catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));}
              finally{if(context.mounted)setS(()=>busy=false);}
            },
            child:busy?const CircularProgressIndicator(color:Colors.white):const Text('Pagar y confirmar pedido'),
          ),
        ])),
      );
    }),
  );
  if(ok==true)setState(()=>cart.clear());
 }

}

class ProductCard extends StatelessWidget{const ProductCard({super.key,required this.product,required this.onAdd});final Product product;final VoidCallback onAdd;@override Widget build(BuildContext context)=>Card(clipBehavior:Clip.antiAlias,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[Expanded(child:product.imageUrl!=null?Image.network(product.imageUrl!,fit:BoxFit.cover,errorBuilder:(_,__,___)=>const Center(child:Text('🍽️',style:TextStyle(fontSize:55)))):const Center(child:Text('🍽️',style:TextStyle(fontSize:55)))),Padding(padding:const EdgeInsets.all(10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(product.nombre,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w900)),Text('S/ ${product.precio.toStringAsFixed(2)}',style:const TextStyle(color:KikosColors.red,fontWeight:FontWeight.w900)),const SizedBox(height:5),SizedBox(width:double.infinity,child:FilledButton(onPressed:onAdd,child:const Text('Agregar')))]))]));}

class MyOrdersPage extends StatefulWidget{const MyOrdersPage({super.key,required this.api});final ApiClient api;@override State<MyOrdersPage> createState()=>_MyOrdersPageState();}
class _MyOrdersPageState extends State<MyOrdersPage>{late Future<List<OrderModel>> future=widget.api.getOrders();void reload()=>setState(()=>future=widget.api.getOrders());@override Widget build(BuildContext context)=>FutureBuilder<List<OrderModel>>(future:future,builder:(_,s){if(!s.hasData)return const Center(child:CircularProgressIndicator());final items=s.data!;return RefreshIndicator(onRefresh:()async=>reload(),child:ListView(padding:const EdgeInsets.all(14),children:[const Text('Mis pedidos',style:TextStyle(fontSize:22,fontWeight:FontWeight.w900)),const SizedBox(height:8),if(items.isEmpty)const Padding(padding:EdgeInsets.all(30),child:Center(child:Text('Aún no tienes pedidos'))),...items.map((o)=>Card(child:ListTile(onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>OrderDetailScreen(api:widget.api,order:o))).then((_)=>reload()),leading:CircleAvatar(backgroundColor:KikosColors.paleGreen,child:Icon(o.estado=='ENTREGADO'?Icons.check:Icons.receipt_long,color:KikosColors.green)),title:Text('Pedido ${o.codigo}',style:const TextStyle(fontWeight:FontWeight.w900)),subtitle:Text('${o.sede}\n${o.estado.replaceAll('_',' ')}'),isThreeLine:true,trailing:Text('S/ ${o.total.toStringAsFixed(2)}',style:const TextStyle(fontWeight:FontWeight.w900)))))]));});}

class ReservationsPage extends StatefulWidget{const ReservationsPage({super.key,required this.api});final ApiClient api;@override State<ReservationsPage> createState()=>_ReservationsPageState();}
class _ReservationsPageState extends State<ReservationsPage>{late Future<List<SedeModel>> sedes;late Future<List<ReservationModel>> reservations=widget.api.getReservations();SedeModel? sede;DateTime date=DateTime.now().add(const Duration(days:1));int people=2;List<ReservationSlot> slots=[];String? time;bool loadingSlots=false;
 @override void initState(){super.initState();sedes=_loadNearest();}
 Future<List<SedeModel>> _loadNearest() async{try{final p=await LocationService.current();final list=await widget.api.getNearestSedes(p.latitude,p.longitude);if(list.isNotEmpty){sede=list.first;Future.microtask(loadSlots);}return list;}catch(_){return widget.api.getSedes();}}
 String dateKey()=> '${date.year}-${date.month.toString().padLeft(2,'0')}-${date.day.toString().padLeft(2,'0')}';
 Future<void> loadSlots()async{if(sede==null)return;setState(()=>loadingSlots=true);try{final s=await widget.api.getAvailability(sede!.id,dateKey());if(mounted)setState((){slots=s;time=s.where((x)=>x.habilitado).firstOrNull?.hora;});}on ApiException catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.message)));}finally{if(mounted)setState(()=>loadingSlots=false);}}
 void reload()=>setState(()=>reservations=widget.api.getReservations());
 Future<void> create()async{if(sede==null||time==null)return;try{await widget.api.createReservation(sedeId:sede!.id,date:dateKey(),time:time!,people:people);reload();await loadSlots();if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Reserva registrada')));}on ApiException catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.message)));}}
 @override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(16),children:[const Text('Reserva',style:TextStyle(fontSize:22,fontWeight:FontWeight.w900)),const Text('Cada reserva dura 1 hora, tiene 10 minutos de tolerancia y 30 minutos de margen antes del siguiente turno.'),const SizedBox(height:12),FutureBuilder<List<SedeModel>>(future:sedes,builder:(_,s){if(!s.hasData)return const LinearProgressIndicator();return DropdownButtonFormField<SedeModel>(key: ValueKey(sede?.id),initialValue:sede,decoration:const InputDecoration(labelText:'Sede'),items:s.data!.map((x)=>DropdownMenuItem(value:x,child:Text(x.nombre))).toList(),onChanged:(v){setState(()=>sede=v);loadSlots();});}),const SizedBox(height:10),Row(children:[Expanded(child:OutlinedButton.icon(onPressed:()async{final p=await showDatePicker(context:context,initialDate:date,firstDate:DateTime.now(),lastDate:DateTime.now().add(const Duration(days:60)));if(p!=null){setState(()=>date=p);loadSlots();}},icon:const Icon(Icons.calendar_month),label:Text('${date.day}/${date.month}/${date.year}'))),const SizedBox(width:8),Expanded(child:DropdownButtonFormField<int>(key: ValueKey(people),initialValue:people,decoration:const InputDecoration(labelText:'Personas'),items:List.generate(12,(i)=>i+1).map((x)=>DropdownMenuItem(value:x,child:Text('$x'))).toList(),onChanged:(v)=>setState(()=>people=v!)))]),const SizedBox(height:10),if(loadingSlots)const LinearProgressIndicator(),if(slots.isNotEmpty)...[const Text('Horarios disponibles',style:TextStyle(fontWeight:FontWeight.w900)),Wrap(spacing:8,runSpacing:6,children:slots.map((s)=>ChoiceChip(label:Text('${s.hora}-${s.horaFin}\n${s.disponibles} cupos'),selected:time==s.hora,onSelected:s.habilitado?(_)=>setState(()=>time=s.hora):null)).toList()),const SizedBox(height:12),SizedBox(width:double.infinity,child:FilledButton(onPressed:time==null?null:create,child:const Text('Confirmar reserva')))],const SizedBox(height:20),const Text('Mis reservas',style:TextStyle(fontSize:18,fontWeight:FontWeight.w900)),FutureBuilder<List<ReservationModel>>(future:reservations,builder:(_,s){if(!s.hasData)return const LinearProgressIndicator();return Column(children:s.data!.map((r)=>ReservationClientCard(api:widget.api,reservation:r,onChanged:reload)).toList());})]);}

class ReservationClientCard extends StatefulWidget {
  const ReservationClientCard({super.key,required this.api,required this.reservation,required this.onChanged});
  final ApiClient api; final ReservationModel reservation; final VoidCallback onChanged;
  @override State<ReservationClientCard> createState()=>_ReservationClientCardState();
}
class _ReservationClientCardState extends State<ReservationClientCard>{
  late Future<List<Map<String,dynamic>>> relocations=widget.api.getReservationRelocations(widget.reservation.id);
  Future<void> respond(int id,bool accept)async{try{await widget.api.respondReservationRelocation(widget.reservation.id,id,accept);widget.onChanged();if(mounted)setState(()=>relocations=widget.api.getReservationRelocations(widget.reservation.id));}on ApiException catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.message)));}}
  @override Widget build(BuildContext context)=>Card(child:Padding(padding:const EdgeInsets.all(8),child:Column(children:[ListTile(leading:const CircleAvatar(child:Icon(Icons.event_seat)),title:Text('${widget.reservation.sede} · ${widget.reservation.personas} personas'),subtitle:Text('${widget.reservation.fecha} ${widget.reservation.hora} · ${widget.reservation.estado.replaceAll('_',' ')}'),trailing:widget.reservation.estado=='RESERVADA'?IconButton(icon:const Icon(Icons.cancel_outlined,color:KikosColors.red),onPressed:()async{await widget.api.updateReservation(widget.reservation.id,'CANCELADA');widget.onChanged();}):null),FutureBuilder<List<Map<String,dynamic>>>(future:relocations,builder:(_,s){if(!s.hasData)return const SizedBox.shrink();final pending=s.data!.where((x)=>x['estado']=='PROPUESTA').toList();if(pending.isEmpty)return const SizedBox.shrink();final p=pending.first;return Container(margin:const EdgeInsets.all(8),padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:KikosColors.paleGreen,borderRadius:BorderRadius.circular(12)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Propuesta de reubicación a ${p['destino']}',style:const TextStyle(fontWeight:FontWeight.w900)),Text('${p['motivo']}'),const SizedBox(height:8),Row(children:[Expanded(child:FilledButton(onPressed:()=>respond((p['id_reubicacion_reserva'] as num).toInt(),true),child:const Text('Aceptar'))),const SizedBox(width:8),Expanded(child:OutlinedButton(onPressed:()=>respond((p['id_reubicacion_reserva'] as num).toInt(),false),child:const Text('Rechazar')))])]));})])));
}

class SupportPage extends StatelessWidget{const SupportPage({super.key,required this.api});final ApiClient api;@override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(16),children:[const Text('Ayuda y soporte',style:TextStyle(fontSize:22,fontWeight:FontWeight.w900)),const SizedBox(height:8),const Card(child:ListTile(leading:Icon(Icons.info_outline),title:Text('¿Tienes un problema?'),subtitle:Text('Puedes registrar incidencias directamente desde el detalle de cada pedido.'))),const Card(child:ListTile(leading:Icon(Icons.phone),title:Text('Atención de Kiko\'s'),subtitle:Text('Consulta el teléfono de tu sede desde la información del pedido.')))]);}

extension FirstOrNull<T> on Iterable<T>{T? get firstOrNull=>isEmpty?null:first;}
