import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api_client.dart';
import '../core/location_service.dart';
import '../models/delivery.dart';
import '../models/session.dart';
import '../theme.dart';
import '../widgets/kikos_header.dart';

class DeliveryScreen extends StatefulWidget {
  const DeliveryScreen({super.key, required this.api, required this.user});
  final ApiClient api;
  final SessionUser user;

  @override
  State<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends State<DeliveryScreen> {
  late Future<List<DeliveryLot>> future = widget.api.getLots();
  String filter = 'ASIGNADO';
  StreamSubscription? gps;

  void reload() => setState(() => future = widget.api.getLots());
  void logout(){widget.api.clearSession();Navigator.of(context).pushNamedAndRemoveUntil('/login',(route)=>false);}

  Future<void> start(DeliveryLot lot) async {
    try {
      await widget.api.startLot(lot.id);
      await gps?.cancel();
      final ok = await LocationService.ensurePermission();
      if (!ok) throw const ApiException('Activa la ubicación para iniciar la ruta');
      gps = LocationService.stream().listen((p) {
        widget.api.postLocation(lot.id, p.latitude, p.longitude).catchError((_) {});
      });
      reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> confirm(LotOrder order) async {
    final controller = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Entregar ${order.codigo}'),
        content: TextField(
          controller: controller,
          maxLength: 6,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(labelText: 'Código del cliente'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirmar')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await widget.api.confirmDelivery(order.id, controller.text.trim());
      reload();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pedido entregado')));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> callClient(LotOrder order) async {
    if (order.telefono == null || order.telefono!.isEmpty) return;
    final uri = Uri.parse('tel:${order.telefono}');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> openMap(LotOrder order) async {
    final uri = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${order.latitud},${order.longitud}&travelmode=driving');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  void dispose() {
    gps?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: KikosHeader(title: 'Bienvenido, ${widget.user.nombre.split(' ').first}', actions:[IconButton(tooltip:'Cerrar sesión',onPressed:logout,icon:const Icon(Icons.logout))]),
      body: FutureBuilder<List<DeliveryLot>>(
        future: future,
        builder: (_, snapshot) {
          if (snapshot.hasError) return _LoadError(message:snapshot.error.toString(),onRetry:reload);
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final all = snapshot.data!;
          final items = all.where((lot) => lot.estado == filter).toList();
          return Column(
            children: [
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  _Chip(label: 'Asignados', count: all.where((l) => l.estado == 'ASIGNADO').length, active: filter == 'ASIGNADO', onTap: () => setState(() => filter = 'ASIGNADO')),
                  _Chip(label: 'En ruta', count: all.where((l) => l.estado == 'EN_RUTA').length, active: filter == 'EN_RUTA', onTap: () => setState(() => filter = 'EN_RUTA')),
                  _Chip(label: 'Entregados', count: all.where((l) => l.estado == 'FINALIZADO').length, active: filter == 'FINALIZADO', onTap: () => setState(() => filter = 'FINALIZADO')),
                ],
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async => reload(),
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      if (items.isEmpty) const Padding(padding: EdgeInsets.all(40), child: Center(child: Text('No hay lotes en esta sección'))),
                      ...items.map((lot) => _lotCard(lot)),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _lotCard(DeliveryLot lot) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Lote #L-${lot.id}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900))),
                Text(lot.estado, style: const TextStyle(color: KikosColors.green, fontWeight: FontWeight.w900)),
              ],
            ),
            Text('${lot.sede} · ${lot.pedidos.length} pedidos'),
            const Divider(),
            ...lot.pedidos.map((order) => _orderCard(lot, order)),
            if (lot.estado == 'ASIGNADO')
              SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: () => start(lot), icon: const Icon(Icons.route), label: const Text('Iniciar ruta'))),
            if (lot.estado == 'EN_RUTA')
              const Padding(padding: EdgeInsets.only(top: 8), child: Text('GPS activo durante el recorrido.', style: TextStyle(fontSize: 12, color: KikosColors.green))),
          ],
        ),
      ),
    );
  }

  Widget _orderCard(DeliveryLot lot, LotOrder order) {
    final reference = order.referencia == null || order.referencia!.isEmpty ? '' : '\nRef: ${order.referencia}';
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(child: Text('${order.orden}')),
              title: Text('${order.codigo} · ${order.cliente}', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('${order.direccion}$reference'),
              trailing: Icon(order.estado == 'ENTREGADO' ? Icons.check_circle : Icons.inventory_2, color: order.estado == 'ENTREGADO' ? KikosColors.green : KikosColors.orange),
            ),
            if (lot.estado == 'EN_RUTA' && order.estado != 'ENTREGADO')
              Row(
                children: [
                  Expanded(child: OutlinedButton.icon(onPressed: order.telefono == null ? null : () => callClient(order), icon: const Icon(Icons.call), label: const Text('Llamar'))),
                  const SizedBox(width: 8),
                  Expanded(child: OutlinedButton.icon(onPressed: () => openMap(order), icon: const Icon(Icons.map), label: const Text('Ver mapa'))),
                  const SizedBox(width: 8),
                  Expanded(child: FilledButton(onPressed: () => confirm(order), child: const Text('Entregar'))),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.count, required this.active, required this.onTap});
  final String label;
  final int count;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(color: active ? KikosColors.green : KikosColors.gray, borderRadius: BorderRadius.circular(30)),
          child: Text('$label ($count)', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11)),
        ),
      );
}

class _LoadError extends StatelessWidget{const _LoadError({required this.message,required this.onRetry});final String message;final VoidCallback onRetry;@override Widget build(BuildContext context)=>Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.error_outline,size:48,color:Colors.red),const SizedBox(height:10),const Text('No se pudo cargar la información',style:TextStyle(fontWeight:FontWeight.w900)),const SizedBox(height:6),Text(message,textAlign:TextAlign.center),const SizedBox(height:14),FilledButton.icon(onPressed:onRetry,icon:const Icon(Icons.refresh),label:const Text('Reintentar'))])));}
