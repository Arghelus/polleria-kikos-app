class SessionUser {
  const SessionUser({required this.id, required this.nombre, required this.rol, this.empleadoId, this.sedeId});
  final int id; final String nombre; final String rol; final int? empleadoId; final int? sedeId;
  factory SessionUser.fromJson(Map<String,dynamic> j)=>SessionUser(id:(j['id'] as num).toInt(),nombre:j['nombre'] as String,rol:j['rol'] as String,empleadoId:(j['empleadoId'] as num?)?.toInt(),sedeId:(j['sedeId'] as num?)?.toInt());
}
class Session { const Session({required this.token,required this.user}); final String token; final SessionUser user; }
