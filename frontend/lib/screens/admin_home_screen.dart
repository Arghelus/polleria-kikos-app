import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/api_client.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/reservation.dart';
import '../models/session.dart';
import '../theme.dart';
import '../widgets/kikos_header.dart';
import '../widgets/order_card.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key, required this.api, required this.user});
  final ApiClient api;
  final SessionUser user;
  @override State<AdminHomeScreen> createState()=>_AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen>{
  int tab=0;
  void logout(){widget.api.clearSession();Navigator.of(context).pushNamedAndRemoveUntil('/login',(route)=>false);}
  @override Widget build(BuildContext context){
    final ceo=widget.user.rol=='CEO';
    final pages=ceo
      ? [AdminReports(api:widget.api,isCeo:true),IncidentsAdmin(api:widget.api)]
      : [AdminDispatch(api:widget.api),KitchenModule(api:widget.api),AdminReservations(api:widget.api),AdminReports(api:widget.api,isCeo:false),IncidentsAdmin(api:widget.api)];
    final nav=ceo
      ? const [NavigationDestination(icon:Icon(Icons.analytics),label:'Reportes'),NavigationDestination(icon:Icon(Icons.support_agent),label:'Incidencias')]
      : const [NavigationDestination(icon:Icon(Icons.local_shipping),label:'Despacho'),NavigationDestination(icon:Icon(Icons.soup_kitchen),label:'Cocina'),NavigationDestination(icon:Icon(Icons.event_seat),label:'Reservas'),NavigationDestination(icon:Icon(Icons.analytics),label:'Reportes'),NavigationDestination(icon:Icon(Icons.support_agent),label:'Soporte')];
    return Scaffold(appBar:KikosHeader(title:'Bienvenido, ${widget.user.nombre.split(' ').first}',actions:[IconButton(tooltip:'Cerrar sesión',onPressed:logout,icon:const Icon(Icons.logout))]),body:pages[tab],bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:nav));
  }
}

class AdminDispatch extends StatefulWidget {
  const AdminDispatch({super.key,required this.api});
  final ApiClient api;
  @override State<AdminDispatch> createState()=>_AdminDispatchState();
}
class _AdminDispatchState extends State<AdminDispatch>{
  String filter='PENDIENTE';
  late Future<List<OrderModel>> orders=widget.api.getOrders();
  final selected=<int>{};
  void reload()=>setState((){orders=widget.api.getOrders();selected.clear();});
  Future<void> action(Future<void> operation)async{try{await operation;reload();}on ApiException catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.message)));}}
  Future<void> reject(OrderModel order)async{
    final c=TextEditingController();
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Rechazar pedido'),content:TextField(controller:c,maxLines:3,decoration:const InputDecoration(labelText:'Motivo')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Volver')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Rechazar'))]));
    if(ok==true)await action(widget.api.updateOrderStatus(order.id,'RECHAZADO',observacion:c.text.trim()).then((_){}));
  }
  Future<void> createLot()async{
    if(selected.isEmpty)return;
    final riders=await widget.api.getRiders();
    if(!mounted)return;
    if(riders.isEmpty){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('No hay motorizados activos')));return;}
    final rider=await showModalBottomSheet<RiderOption>(context:context,builder:(ctx)=>SafeArea(child:ListView(shrinkWrap:true,padding:const EdgeInsets.all(12),children:[const ListTile(title:Text('Asignar motorizado',style:TextStyle(fontWeight:FontWeight.w900))),...riders.map((r)=>ListTile(leading:const Icon(Icons.delivery_dining),title:Text(r.nombre),onTap:()=>Navigator.pop(ctx,r)))])));
    if(rider!=null)await action(widget.api.createLot(rider.id,selected.toList()).then((_){}));
  }
  @override Widget build(BuildContext context)=>FutureBuilder<List<OrderModel>>(
    future:orders,
    builder:(_,snapshot){
      if(snapshot.hasError)return _AdminLoadError(message:snapshot.error.toString(),onRetry:reload);
      if(!snapshot.hasData)return const Center(child:CircularProgressIndicator());
      final all=snapshot.data!;
      final items=switch(filter){
        'LISTOS'=>all.where((o)=>o.estado=='LISTO_PARA_ENTREGA').toList(),
        'ASIGNADOS'=>all.where((o)=>o.estado=='ASIGNADO').toList(),
        'EN_RUTA'=>all.where((o)=>o.estado=='EN_RUTA').toList(),
        _=>all.where((o)=>o.estado=='PENDIENTE').toList(),
      };
      return Column(children:[
        const SizedBox(height:10),
        SingleChildScrollView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:10),child:Row(children:[
          TabChip(label:'Pendientes',active:filter=='PENDIENTE',count:all.where((o)=>o.estado=='PENDIENTE').length,onTap:()=>setState(()=>filter='PENDIENTE')),
          TabChip(label:'Listos',active:filter=='LISTOS',count:all.where((o)=>o.estado=='LISTO_PARA_ENTREGA').length,onTap:()=>setState(()=>filter='LISTOS')),
          TabChip(label:'Asignados',active:filter=='ASIGNADOS',count:all.where((o)=>o.estado=='ASIGNADO').length,onTap:()=>setState(()=>filter='ASIGNADOS')),
          TabChip(label:'En ruta',active:filter=='EN_RUTA',count:all.where((o)=>o.estado=='EN_RUTA').length,onTap:()=>setState(()=>filter='EN_RUTA')),
        ])),
        if(filter=='LISTOS'&&selected.isNotEmpty)Padding(padding:const EdgeInsets.all(8),child:SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:createLot,icon:const Icon(Icons.route),label:Text('Crear lote (${selected.length})')))),
        Expanded(child:RefreshIndicator(onRefresh:()async=>reload(),child:ListView(children:items.map((o){
          if(filter=='LISTOS')return CheckboxListTile(value:selected.contains(o.id),onChanged:(v)=>setState(()=>v==true?selected.add(o.id):selected.remove(o.id)),title:OrderCard(order:o));
          if(o.estado=='PENDIENTE')return OrderCard(order:o,primaryLabel:'Aprobar pedido',onPrimary:()=>action(widget.api.updateOrderStatus(o.id,'APROBADO').then((_){})),secondaryLabel:'Rechazar',onSecondary:()=>reject(o));
          return OrderCard(order:o);
        }).toList()))),
      ]);
    },
  );
}

class KitchenModule extends StatefulWidget {
  const KitchenModule({super.key,required this.api}); final ApiClient api;
  @override State<KitchenModule> createState()=>_KitchenModuleState();
}
class _KitchenModuleState extends State<KitchenModule>{
  late Future<List<OrderModel>> future=widget.api.getOrders(); String filter='APROBADO';
  void reload()=>setState(()=>future=widget.api.getOrders());
  Future<void> setStatus(int id,String status)async{try{await widget.api.updateOrderStatus(id,status);reload();}on ApiException catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.message)));}}
  @override Widget build(BuildContext context)=>FutureBuilder<List<OrderModel>>(future:future,builder:(_,s){
    if(s.hasError)return _AdminLoadError(message:s.error.toString(),onRetry:reload);
    if(!s.hasData)return const Center(child:CircularProgressIndicator());
    final all=s.data!;final items=all.where((o)=>o.estado==filter).toList();
    return Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(12,10,12,4),child:SizedBox(width:double.infinity,child:OutlinedButton.icon(
        onPressed:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>ProductAdminPage(api:widget.api))),
        icon:const Icon(Icons.restaurant_menu),label:const Text('Gestionar carta y productos')))),
      Wrap(spacing:8,children:[
      TabChip(label:'Pendientes',count:all.where((o)=>o.estado=='APROBADO').length,active:filter=='APROBADO',onTap:()=>setState(()=>filter='APROBADO')),
      TabChip(label:'En preparación',count:all.where((o)=>o.estado=='EN_PREPARACION').length,active:filter=='EN_PREPARACION',onTap:()=>setState(()=>filter='EN_PREPARACION')),
      TabChip(label:'Finalizados',count:all.where((o)=>o.estado=='LISTO_PARA_ENTREGA').length,active:filter=='LISTO_PARA_ENTREGA',onTap:()=>setState(()=>filter='LISTO_PARA_ENTREGA')),
    ]),Expanded(child:ListView(children:items.map((o)=>OrderCard(order:o,primaryLabel:filter=='APROBADO'?'Iniciar preparación':filter=='EN_PREPARACION'?'Listo para entrega':null,onPrimary:filter=='APROBADO'?()=>setStatus(o.id,'EN_PREPARACION'):filter=='EN_PREPARACION'?()=>setStatus(o.id,'LISTO_PARA_ENTREGA'):null)).toList()))]);
  });
}


class ProductAdminPage extends StatefulWidget {
  const ProductAdminPage({super.key, required this.api});
  final ApiClient api;
  @override State<ProductAdminPage> createState()=>_ProductAdminPageState();
}

class _ProductAdminPageState extends State<ProductAdminPage>{
  late Future<List<Product>> future=widget.api.getAdminProducts();
  void reload()=>setState(()=>future=widget.api.getAdminProducts());

  Future<void> openEditor([Product? product]) async {
    try{
      final categories=await widget.api.getProductCategories();
      if(!mounted)return;
      final result=await showDialog<_ProductEditResult>(context:context,builder:(ctx)=>_ProductEditorDialog(product:product,categories:categories));
      if(result==null)return;
      Product saved;
      if(product==null){
        saved=await widget.api.createProduct(categoriaId:result.categoriaId,nombre:result.nombre,descripcion:result.descripcion,precio:result.precio);
      }else{
        saved=await widget.api.updateProduct(id:product.id,categoriaId:result.categoriaId,nombre:result.nombre,descripcion:result.descripcion,precio:result.precio,estado:result.estado);
      }
      if(result.removeImage && product!=null) await widget.api.deleteProductImage(product.id);
      if(result.image!=null){
        final bytes=await result.image!.readAsBytes();
        if(bytes.length>2*1024*1024)throw const ApiException('La imagen supera 2 MB. Elige otra más liviana.');
        final mime=_imageMime(result.image!);
        await widget.api.uploadProductImage(saved.id,bytes,mime);
      }
      if(mounted){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(product==null?'Producto creado':'Producto actualizado')));reload();}
    }on ApiException catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.message)));}
    catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('No se pudo guardar: $e')));}
  }

  String _imageMime(XFile file){
    final provided=file.mimeType;
    if(provided!=null&&provided.startsWith('image/'))return provided;
    final path=file.path.toLowerCase();
    if(path.endsWith('.png'))return 'image/png';
    if(path.endsWith('.webp'))return 'image/webp';
    return 'image/jpeg';
  }

  Future<void> toggle(Product p)async{
    try{
      await widget.api.updateProduct(id:p.id,categoriaId:p.categoriaId,nombre:p.nombre,descripcion:p.descripcion,precio:p.precio,estado:p.estado=='ACTIVO'?'INACTIVO':'ACTIVO');
      reload();
    }on ApiException catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.message)));}
  }

  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Gestionar carta'),actions:[IconButton(onPressed:reload,icon:const Icon(Icons.refresh))]),
    floatingActionButton:FloatingActionButton.extended(onPressed:()=>openEditor(),icon:const Icon(Icons.add),label:const Text('Nuevo plato')),
    body:FutureBuilder<List<Product>>(future:future,builder:(_,s){
      if(s.hasError)return _AdminLoadError(message:s.error.toString(),onRetry:reload);
      if(!s.hasData)return const Center(child:CircularProgressIndicator());
      final products=s.data!;
      return RefreshIndicator(onRefresh:()async=>reload(),child:ListView(padding:const EdgeInsets.fromLTRB(12,12,12,90),children:[
        const Text('Carta de productos',style:TextStyle(fontSize:22,fontWeight:FontWeight.w900)),
        const SizedBox(height:4),const Text('Crea, edita, activa o desactiva platos. Los cambios se reflejan en la carta del cliente.'),const SizedBox(height:12),
        ...products.map((p)=>Card(child:Padding(padding:const EdgeInsets.all(10),child:Row(children:[
          ClipRRect(borderRadius:BorderRadius.circular(12),child:SizedBox(width:82,height:82,child:p.imageUrl!=null?Image.network(p.imageUrl!,fit:BoxFit.cover,errorBuilder:(_,__,___)=>_productPlaceholder()):_productPlaceholder())),
          const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(p.nombre,style:const TextStyle(fontWeight:FontWeight.w900,fontSize:16)),Text(p.categoria),Text('S/ ${p.precio.toStringAsFixed(2)}',style:const TextStyle(color:KikosColors.red,fontWeight:FontWeight.w900)),Text(p.estado=='ACTIVO'?'Visible en la carta':'Oculto de la carta',style:TextStyle(color:p.estado=='ACTIVO'?KikosColors.green:Colors.grey,fontSize:12))])),
          Column(children:[IconButton(tooltip:'Editar',onPressed:()=>openEditor(p),icon:const Icon(Icons.edit)),Switch(value:p.estado=='ACTIVO',onChanged:(_)=>toggle(p))])
        ]))))
      ]));
    }),
  );

  Widget _productPlaceholder()=>Container(color:Colors.grey.shade100,alignment:Alignment.center,child:const Icon(Icons.fastfood,size:38,color:KikosColors.green));
}

class _ProductEditResult{
  const _ProductEditResult({required this.categoriaId,required this.nombre,required this.descripcion,required this.precio,required this.estado,this.image,this.removeImage=false});
  final int categoriaId;final String nombre,descripcion,estado;final double precio;final XFile? image;final bool removeImage;
}

class _ProductEditorDialog extends StatefulWidget{
  const _ProductEditorDialog({this.product,required this.categories});
  final Product? product;final List<Map<String,dynamic>> categories;
  @override State<_ProductEditorDialog> createState()=>_ProductEditorDialogState();
}
class _ProductEditorDialogState extends State<_ProductEditorDialog>{
  late final TextEditingController name=TextEditingController(text:widget.product?.nombre??'');
  late final TextEditingController description=TextEditingController(text:widget.product?.descripcion??'');
  late final TextEditingController price=TextEditingController(text:widget.product==null?'':widget.product!.precio.toStringAsFixed(2));
  late int categoryId=widget.product?.categoriaId??(widget.categories.isEmpty?0:(widget.categories.first['id'] as num).toInt());
  late String status=widget.product?.estado??'ACTIVO';
  XFile? image;bool removeImage=false;
  final picker=ImagePicker();
  @override void dispose(){name.dispose();description.dispose();price.dispose();super.dispose();}
  Future<void> pick()async{final selected=await picker.pickImage(source:ImageSource.gallery,imageQuality:78,maxWidth:1200);if(selected!=null)setState((){image=selected;removeImage=false;});}
  void submit(){
    final value=double.tryParse(price.text.replaceAll(',','.'));
    if(name.text.trim().length<2||value==null||value<0||categoryId==0){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Completa nombre, categoría y precio correctamente')));return;}
    Navigator.pop(context,_ProductEditResult(categoriaId:categoryId,nombre:name.text.trim(),descripcion:description.text.trim(),precio:value,estado:status,image:image,removeImage:removeImage));
  }
  @override Widget build(BuildContext context)=>AlertDialog(
    title:Text(widget.product==null?'Nuevo plato':'Editar plato'),
    content:SizedBox(width:420,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(controller:name,decoration:const InputDecoration(labelText:'Nombre')),const SizedBox(height:10),
      DropdownButtonFormField<int>(initialValue:categoryId==0?null:categoryId,decoration:const InputDecoration(labelText:'Categoría'),items:widget.categories.map((c)=>DropdownMenuItem(value:(c['id'] as num).toInt(),child:Text('${c['nombre']}'))).toList(),onChanged:(v)=>setState(()=>categoryId=v??categoryId)),const SizedBox(height:10),
      TextField(controller:description,maxLines:2,decoration:const InputDecoration(labelText:'Descripción')),const SizedBox(height:10),
      TextField(controller:price,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Precio',prefixText:'S/ ')),const SizedBox(height:12),
      DropdownButtonFormField<String>(initialValue:status,decoration:const InputDecoration(labelText:'Estado'),items:const[DropdownMenuItem(value:'ACTIVO',child:Text('Activo / visible')),DropdownMenuItem(value:'INACTIVO',child:Text('Inactivo / oculto'))],onChanged:(v)=>setState(()=>status=v??status)),const SizedBox(height:14),
      if(widget.product?.imageUrl!=null&&!removeImage&&image==null)ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.network(widget.product!.imageUrl!,height:120,width:double.infinity,fit:BoxFit.cover,errorBuilder:(_,__,___)=>const SizedBox.shrink())),
      if(image!=null)Padding(padding:const EdgeInsets.only(bottom:8),child:Text('Nueva imagen: ${image!.name}',style:const TextStyle(fontWeight:FontWeight.w700))),
      SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:pick,icon:const Icon(Icons.photo_library),label:Text(widget.product?.imageUrl==null?'Elegir imagen':'Cambiar imagen'))),
      if(widget.product?.imageUrl!=null&&!removeImage)TextButton.icon(onPressed:()=>setState((){removeImage=true;image=null;}),icon:const Icon(Icons.delete_outline),label:const Text('Quitar imagen')),
    ]))),
    actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Cancelar')),FilledButton(onPressed:submit,child:const Text('Guardar'))],
  );
}

class AdminReservations extends StatefulWidget {
  const AdminReservations({super.key,required this.api});final ApiClient api;
  @override State<AdminReservations> createState()=>_AdminReservationsState();
}
class _AdminReservationsState extends State<AdminReservations>{
  late Future<List<ReservationModel>> future=widget.api.getReservations();String filter='RESERVADA';
  void reload()=>setState(()=>future=widget.api.getReservations());
  Future<void> update(int id,String status)async{try{await widget.api.updateReservation(id,status);reload();}on ApiException catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.message)));}}
  Future<void> relocate(ReservationModel reservation)async{
    try{
      final sedes=(await widget.api.getSedes()).where((s)=>s.id!=reservation.sedeId).toList();
      if(!mounted||sedes.isEmpty)return;
      final selected=await showModalBottomSheet<int>(context:context,builder:(ctx)=>SafeArea(child:ListView(shrinkWrap:true,padding:const EdgeInsets.all(12),children:[const ListTile(title:Text('Reubicar reserva',style:TextStyle(fontWeight:FontWeight.w900))),...sedes.map((s)=>ListTile(title:Text(s.nombre),subtitle:Text(s.direccion),onTap:()=>Navigator.pop(ctx,s.id)))])));
      if(selected!=null){await widget.api.proposeReservationRelocation(reservation.id,selected,'Aforo no disponible en la sede actual');if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Propuesta enviada al cliente')));}
    }on ApiException catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.message)));}
  }
  @override Widget build(BuildContext context)=>FutureBuilder<List<ReservationModel>>(future:future,builder:(_,snapshot){
    if(snapshot.hasError)return _AdminLoadError(message:snapshot.error.toString(),onRetry:reload);
    if(!snapshot.hasData)return const Center(child:CircularProgressIndicator());
    final all=snapshot.data!;
    final items=filter=='CERRADAS'?all.where((r)=>['FINALIZADA','CANCELADA','NO_ASISTIO'].contains(r.estado)).toList():all.where((r)=>r.estado==filter).toList();
    return Column(children:[const SizedBox(height:10),Wrap(spacing:8,children:[
      TabChip(label:'En espera',count:all.where((r)=>r.estado=='RESERVADA').length,active:filter=='RESERVADA',onTap:()=>setState(()=>filter='RESERVADA')),
      TabChip(label:'En mesa',count:all.where((r)=>r.estado=='EN_MESA').length,active:filter=='EN_MESA',onTap:()=>setState(()=>filter='EN_MESA')),
      TabChip(label:'Liberadas',count:all.where((r)=>['FINALIZADA','CANCELADA','NO_ASISTIO'].contains(r.estado)).length,active:filter=='CERRADAS',onTap:()=>setState(()=>filter='CERRADAS')),
    ]),Expanded(child:ListView(children:items.map((r)=>Card(margin:const EdgeInsets.all(10),child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('${r.codigo} · ${r.cliente}',style:const TextStyle(fontWeight:FontWeight.w900)),Text('${r.sede} · ${r.fecha} ${r.hora}'),Text('${r.personas} personas · ${r.estado.replaceAll('_',' ')}'),
      if(r.estado=='RESERVADA')...[const SizedBox(height:8),Row(children:[Expanded(child:FilledButton(onPressed:()=>update(r.id,'EN_MESA'),child:const Text('Validar llegada'))),const SizedBox(width:8),Expanded(child:OutlinedButton(onPressed:()=>update(r.id,'NO_ASISTIO'),child:const Text('No asistió')))]),const SizedBox(height:8),SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:()=>relocate(r),icon:const Icon(Icons.swap_horiz),label:const Text('Proponer otra sede')))],
      if(r.estado=='EN_MESA')...[const SizedBox(height:8),SizedBox(width:double.infinity,child:FilledButton(style:FilledButton.styleFrom(backgroundColor:KikosColors.red),onPressed:()=>update(r.id,'FINALIZADA'),child:const Text('Finalizar')))],
    ])))).toList()))]);
  });
}

class AdminReports extends StatefulWidget {
  const AdminReports({super.key, required this.api, required this.isCeo});
  final ApiClient api;
  final bool isCeo;
  @override
  State<AdminReports> createState() => _AdminReportsState();
}

class _AdminReportsState extends State<AdminReports> {
  late Future<Map<String, dynamic>> future = widget.api.getDashboard();

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
        future: future,
        builder: (_, snapshot) {
          if (snapshot.hasError) return _AdminLoadError(message:snapshot.error.toString(),onRetry:()=>setState(()=>future=widget.api.getDashboard()));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final body = snapshot.data!;
          final r = body['resumen'] as Map<String, dynamic>;
          final cards = [
            ('Ventas', 'S/ ${((r['ventas'] as num?) ?? 0).toStringAsFixed(2)}', Icons.payments),
            ('Ticket promedio', 'S/ ${((r['ticketPromedio'] as num?) ?? 0).toStringAsFixed(2)}', Icons.point_of_sale),
            ('Pedidos', '${r['pedidos'] ?? 0}', Icons.receipt_long),
            ('Entregados', '${r['entregados'] ?? 0}', Icons.delivery_dining),
            ('CSAT', '${((r['csat'] as num?) ?? 0).toStringAsFixed(1)}/5', Icons.star),
            ('Prep. promedio', '${((r['tiempoPreparacionMin'] as num?) ?? 0).toStringAsFixed(0)} min', Icons.soup_kitchen),
            ('Delivery promedio', '${((r['tiempoDeliveryMin'] as num?) ?? 0).toStringAsFixed(0)} min', Icons.timer),
            ('Reservas', '${r['reservas'] ?? 0}', Icons.event_seat),
            ('Inasistencias', '${r['noShow'] ?? 0}', Icons.person_off),
          ];
          final orderStates = List<Map<String, dynamic>>.from((r['pedidosPorEstado'] as List?) ?? const []);
          final reservationStates = List<Map<String, dynamic>>.from((r['reservasPorEstado'] as List?) ?? const []);
          final trend = List<Map<String, dynamic>>.from((r['tendenciaVentas'] as List?) ?? const []);
          final riders = List<Map<String, dynamic>>.from((body['motorizados'] as List?) ?? const []);
          final branches = List<Map<String, dynamic>>.from((body['sedes'] as List?) ?? const []);

          return RefreshIndicator(
            onRefresh: () async => setState(() => future = widget.api.getDashboard()),
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Text(widget.isCeo ? 'Dashboard general' : 'Dashboard de sede', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 1.6,
                  children: cards.map((c) => Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(c.$3, color: KikosColors.green), Text(c.$1, style: const TextStyle(fontSize: 12)), Text(c.$2, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900))])))).toList(),
                ),
                const SizedBox(height: 16),
                _SectionTitle('Ventas por día'),
                _SalesBars(data: trend),
                const SizedBox(height: 16),
                _SectionTitle('Pedidos por estado'),
                _StatusBars(data: orderStates),
                const SizedBox(height: 16),
                _SectionTitle('Reservas por estado'),
                _StatusBars(data: reservationStates),
                const SizedBox(height: 16),
                _SectionTitle('Desempeño de motorizados'),
                if (riders.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Todavía no hay entregas en el periodo.'))),
                ...riders.map((x) => ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.delivery_dining)),
                      title: Text('${x['motorizado']}'),
                      subtitle: Text('${x['entregas']} entregas'),
                      trailing: Text('${((x['promedio_min'] as num?) ?? 0).toStringAsFixed(0)} min'),
                    )),
                if (widget.isCeo) ...[
                  const Divider(height: 28),
                  _SectionTitle('Comparativo por sede'),
                  _BranchBars(data: branches),
                  ...branches.map((x) => ListTile(
                        title: Text('${x['sede']}'),
                        subtitle: Text('${x['pedidos']} pedidos · ${x['reservas']} reservas'),
                        trailing: Text('S/ ${((x['ventas'] as num?) ?? 0).toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w900)),
                      )),
                ],
              ],
            ),
          );
        },
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
      );
}

class _StatusBars extends StatelessWidget {
  const _StatusBars({required this.data});
  final List<Map<String, dynamic>> data;
  @override
  Widget build(BuildContext context) {
    final maxValue = data.fold<double>(0, (m, e) => ((e['total'] as num?)?.toDouble() ?? 0) > m ? (e['total'] as num).toDouble() : m);
    if (data.isEmpty) return const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Sin datos en el periodo.')));
    return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(children: data.map((e) {
      final value = ((e['total'] as num?) ?? 0).toDouble();
      return Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [SizedBox(width: 125, child: Text('${e['estado']}'.replaceAll('_', ' '), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700))), Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(10), child: LinearProgressIndicator(value: maxValue == 0 ? 0 : value / maxValue, minHeight: 14, backgroundColor: Colors.grey.shade200, color: KikosColors.green))), const SizedBox(width: 8), SizedBox(width: 28, child: Text('${value.toInt()}', textAlign: TextAlign.right))]));
    }).toList())));
  }
}

class _SalesBars extends StatelessWidget {
  const _SalesBars({required this.data});
  final List<Map<String, dynamic>> data;
  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Sin ventas entregadas en el periodo.')));
    final maxValue = data.fold<double>(0, (m, e) => ((e['ventas'] as num?)?.toDouble() ?? 0) > m ? (e['ventas'] as num).toDouble() : m);
    return Card(
      child: SizedBox(
        height: 180,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: data.map((e) {
            final value = ((e['ventas'] as num?) ?? 0).toDouble();
            final height = maxValue == 0 ? 4.0 : 110 * value / maxValue;
            final date = '${e['fecha']}';
            return SizedBox(width: 56, child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [Text('S/${value.toStringAsFixed(0)}', style: const TextStyle(fontSize: 9)), const SizedBox(height: 4), Container(width: 28, height: height.clamp(4, 110), decoration: BoxDecoration(color: KikosColors.green, borderRadius: const BorderRadius.vertical(top: Radius.circular(7)))), const SizedBox(height: 5), Text(date.length >= 10 ? date.substring(5) : date, style: const TextStyle(fontSize: 9))]));
          }).toList()),
        ),
      ),
    );
  }
}

class _BranchBars extends StatelessWidget {
  const _BranchBars({required this.data});
  final List<Map<String, dynamic>> data;
  @override
  Widget build(BuildContext context) {
    final maxValue = data.fold<double>(0, (m, e) => ((e['ventas'] as num?)?.toDouble() ?? 0) > m ? (e['ventas'] as num).toDouble() : m);
    if (data.isEmpty) return const SizedBox.shrink();
    return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(children: data.map((e) {
      final value = ((e['ventas'] as num?) ?? 0).toDouble();
      return Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text('${e['sede']}', style: const TextStyle(fontWeight: FontWeight.w800))), Text('S/ ${value.toStringAsFixed(2)}')]), const SizedBox(height: 5), ClipRRect(borderRadius: BorderRadius.circular(10), child: LinearProgressIndicator(value: maxValue == 0 ? 0 : value / maxValue, minHeight: 12, backgroundColor: Colors.grey.shade200, color: KikosColors.yellow))]));
    }).toList())));
  }
}

class IncidentsAdmin extends StatefulWidget{const IncidentsAdmin({super.key,required this.api});final ApiClient api;@override State<IncidentsAdmin> createState()=>_IncidentsAdminState();}
class _IncidentsAdminState extends State<IncidentsAdmin>{
  late Future<List<Map<String,dynamic>>> future=widget.api.getIncidents();
  void reload()=>setState(()=>future=widget.api.getIncidents());
  Future<void> change(int id,String status)async{try{await widget.api.updateIncident(id,status);reload();}on ApiException catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.message)));}}
  @override Widget build(BuildContext context)=>FutureBuilder<List<Map<String,dynamic>>>(future:future,builder:(_,s){
    if(s.hasError)return _AdminLoadError(message:s.error.toString(),onRetry:reload);
    if(!s.hasData)return const Center(child:CircularProgressIndicator());
    final items=s.data!;
    return RefreshIndicator(onRefresh:()async=>reload(),child:ListView(padding:const EdgeInsets.all(14),children:[
      const Text('Incidencias',style:TextStyle(fontSize:22,fontWeight:FontWeight.w900)),
      const SizedBox(height:10),
      if(items.isEmpty)const Card(child:Padding(padding:EdgeInsets.all(24),child:Column(children:[Icon(Icons.support_agent,size:46,color:KikosColors.green),SizedBox(height:10),Text('No hay incidencias registradas',style:TextStyle(fontWeight:FontWeight.w900)),SizedBox(height:4),Text('Cuando un cliente reporte un problema aparecerá aquí.',textAlign:TextAlign.center)]))),
      ...items.map((i)=>Card(child:ListTile(title:Text('${i['tipo']} · ${i['usuario']}',style:const TextStyle(fontWeight:FontWeight.w900)),subtitle:Text('${i['descripcion']}\nEstado: ${i['estado']}'),isThreeLine:true,trailing:PopupMenuButton<String>(onSelected:(st)=>change((i['id_incidencia'] as num).toInt(),st),itemBuilder:(_)=>const[PopupMenuItem(value:'EN_REVISION',child:Text('En revisión')),PopupMenuItem(value:'RESUELTA',child:Text('Resuelta')),PopupMenuItem(value:'CERRADA',child:Text('Cerrada'))]))))
    ]));
  });
}

class _AdminLoadError extends StatelessWidget{
  const _AdminLoadError({required this.message,required this.onRetry});
  final String message;final VoidCallback onRetry;
  @override Widget build(BuildContext context)=>Center(child:SingleChildScrollView(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.error_outline,size:52,color:KikosColors.red),const SizedBox(height:10),const Text('No se pudo cargar la información',style:TextStyle(fontSize:17,fontWeight:FontWeight.w900)),const SizedBox(height:6),Text(message,textAlign:TextAlign.center),const SizedBox(height:14),FilledButton.icon(onPressed:onRetry,icon:const Icon(Icons.refresh),label:const Text('Reintentar'))])));
}

class TabChip extends StatelessWidget{const TabChip({super.key,required this.label,required this.count,required this.active,required this.onTap});final String label;final int count;final bool active;final VoidCallback onTap;@override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:InkWell(onTap:onTap,borderRadius:BorderRadius.circular(30),child:Container(padding:const EdgeInsets.symmetric(horizontal:13,vertical:8),decoration:BoxDecoration(color:active?KikosColors.green:KikosColors.gray,borderRadius:BorderRadius.circular(30)),child:Text('$label ($count)',style:const TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.w800)))));}
