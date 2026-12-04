const base = (process.env.API_BASE_URL ?? 'http://localhost:3000/api').replace(/\/$/, '');

type Json = Record<string, any>;

async function request(path: string, options: RequestInit = {}, token?: string): Promise<Json> {
  const response = await fetch(`${base}${path}`, {
    ...options,
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
      ...(options.headers ?? {}),
    },
  });
  const body = await response.json().catch(() => ({})) as Json;
  if (!response.ok) throw new Error(`${options.method ?? 'GET'} ${path} -> ${response.status}: ${body.mensaje ?? JSON.stringify(body)}`);
  return body;
}

async function login(id: string, password: string) {
  const body = await request('/auth/login', { method: 'POST', body: JSON.stringify({ identificador: id, password }) });
  return body.token as string;
}

function tomorrow(): string {
  const now = new Date();
  now.setDate(now.getDate() + 1);
  return `${now.getFullYear()}-${String(now.getMonth()+1).padStart(2,'0')}-${String(now.getDate()).padStart(2,'0')}`;
}

async function main() {
  console.log(`Smoke test contra ${base}`);
  await request('/health');

  const [clientToken, supervisorToken, riderToken, ceoToken] = await Promise.all([
    login('999111222', '123456'),
    login('70000001', 'admin123'),
    login('70000003', 'delivery123'),
    login('70000004', 'ceo123'),
  ]);

  const products = (await request('/productos')).productos as Json[];
  if (!products.length) throw new Error('No hay productos cargados');

  const orderBody = await request('/pedidos', {
    method: 'POST',
    body: JSON.stringify({
      direccion: 'Av. Túpac Amaru 1200',
      referencia: 'Smoke test',
      alias: 'Prueba',
      latitud: -11.94,
      longitud: -77.05,
      items: [{ productId: products[0].id, cantidad: 1 }],
    }),
  }, clientToken);
  const orderId = Number(orderBody.pedido.id);

  await request(`/pagos/${orderId}`, { method: 'POST', body: JSON.stringify({ metodo: 'YAPE' }) }, clientToken);
  await request(`/pedidos/${orderId}/estado`, { method: 'PATCH', body: JSON.stringify({ estado: 'APROBADO' }) }, supervisorToken);
  await request(`/pedidos/${orderId}/estado`, { method: 'PATCH', body: JSON.stringify({ estado: 'EN_PREPARACION' }) }, supervisorToken);
  await request(`/pedidos/${orderId}/estado`, { method: 'PATCH', body: JSON.stringify({ estado: 'LISTO_PARA_ENTREGA' }) }, supervisorToken);

  const riders = (await request('/usuarios/motorizados', {}, supervisorToken)).motorizados as Json[];
  if (!riders.length) throw new Error('No hay motorizados activos');
  const lotBody = await request('/delivery/lotes', { method: 'POST', body: JSON.stringify({ riderId: riders[0].id, orderIds: [orderId] }) }, supervisorToken);
  const lotId = Number(lotBody.lote.id);
  await request(`/delivery/lotes/${lotId}/iniciar`, { method: 'POST', body: '{}' }, riderToken);
  await request(`/delivery/lotes/${lotId}/ubicaciones`, { method: 'POST', body: JSON.stringify({ latitud: -11.941, longitud: -77.051 }) }, riderToken);
  const code = (await request(`/pedidos/${orderId}/codigo-entrega`, {}, clientToken)).codigo as string;
  await request(`/delivery/pedidos/${orderId}/confirmar`, { method: 'POST', body: JSON.stringify({ codigo: code }) }, riderToken);
  await request(`/feedback/pedidos/${orderId}/calificacion`, { method: 'POST', body: JSON.stringify({ puntuacion: 5, comentario: 'Smoke test automático' }) }, clientToken);

  const sedes = (await request('/sedes')).sedes as Json[];
  const date = tomorrow();
  const availability = await request(`/reservas/disponibilidad?sedeId=${sedes[0].id}&fecha=${date}`, {}, clientToken);
  const slot = (availability.slots as Json[]).find((x) => x.habilitado);
  if (!slot) throw new Error('No hay horario de reserva disponible para la prueba');
  await request('/reservas', { method: 'POST', body: JSON.stringify({ sedeId: sedes[0].id, fecha: date, hora: slot.hora, personas: 2 }) }, clientToken);

  await request('/dashboard', {}, supervisorToken);
  await request('/dashboard', {}, ceoToken);

  console.log('✓ Health');
  console.log('✓ Login por roles');
  console.log('✓ Catálogo');
  console.log('✓ Pedido + pago + cocina + lote + ruta + GPS + código + entrega');
  console.log('✓ Calificación');
  console.log('✓ Reserva');
  console.log('✓ Dashboards supervisor/CEO');
  console.log('SMOKE TEST COMPLETADO');
}

main().catch((error) => {
  console.error('SMOKE TEST FALLÓ:', error);
  process.exit(1);
});
