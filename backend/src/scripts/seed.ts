import bcrypt from "bcryptjs";
import { db } from "../config/database";

async function main() {
  const roles = ["CLIENTE", "MOTORIZADO", "SUPERVISOR", "CEO"] as const;
  for (const role of roles) {
    await db.execute("INSERT IGNORE INTO rol(nombre) VALUES (?)", [role]);
  }

  const sedes = [
    ["Kiko's Comas", "Av. Túpac Amaru, Comas", -11.9360, -77.0550, "015550001"],
    ["Kiko's Pro", "Av. Próceres, Los Olivos", -11.9740, -77.0730, "015550002"],
    ["Kiko's Los Olivos", "Av. Carlos Izaguirre, Los Olivos", -11.9900, -77.0710, "015550003"],
  ];
  for (const sede of sedes) {
    await db.execute(`
      INSERT INTO sede(nombre,direccion,latitud,longitud,telefono,hora_apertura,hora_cierre,radio_cobertura_km,limite_reservas_por_turno,estado)
      SELECT ?,?,?,?,?, '11:00:00','23:00:00',8,5,'ACTIVA'
      WHERE NOT EXISTS (SELECT 1 FROM sede WHERE nombre=?)
    `, [...sede, sede[0]]);
  }

  const [roleRows] = await db.query<any[]>("SELECT id_rol,nombre FROM rol");
  const roleId = Object.fromEntries(roleRows.map((r) => [r.nombre, r.id_rol]));
  const [sedeRows] = await db.query<any[]>("SELECT id_sede,nombre FROM sede ORDER BY id_sede");
  const sedeId = sedeRows[0]?.id_sede;

  const users = [
    { rol: "CLIENTE", telefono: "999111222", nombres: "Roberto", apellidos: "Cliente", password: "123456", dni: null },
    { rol: "SUPERVISOR", telefono: null, nombres: "Admin", apellidos: "Kikos", password: "admin123", dni: "70000001" },
    { rol: "MOTORIZADO", telefono: null, nombres: "Rider", apellidos: "Kikos", password: "delivery123", dni: "70000003" },
    { rol: "CEO", telefono: null, nombres: "CEO", apellidos: "Kikos", password: "ceo123", dni: "70000004" },
  ];

  for (const user of users) {
    const identifier = user.telefono ?? user.dni;
    const [existing] = await db.query<any[]>(`
      SELECT u.id_usuario FROM usuario u LEFT JOIN empleado e ON e.id_usuario=u.id_usuario
      WHERE u.telefono=? OR e.dni=? LIMIT 1
    `, [identifier, identifier]);
    let userId = existing[0]?.id_usuario;
    if (!userId) {
      const hash = await bcrypt.hash(user.password, 10);
      const [insert] = await db.execute<any>(`
        INSERT INTO usuario(id_rol,telefono,nombres,apellidos,password_hash,estado)
        VALUES (?,?,?,?,?,'ACTIVO')
      `, [roleId[user.rol], user.telefono, user.nombres, user.apellidos, hash]);
      userId = insert.insertId;
      if (user.dni) {
        await db.execute(`
          INSERT INTO empleado(id_usuario,id_sede,dni,estado_laboral)
          VALUES (?,?,?,'ACTIVO')
        `, [userId, user.rol === "CEO" ? null : sedeId, user.dni]);
      }
    }
  }

  const [clientRows] = await db.query<any[]>("SELECT id_usuario FROM usuario WHERE telefono='999111222' LIMIT 1");
  if (clientRows[0]) {
    await db.execute(`
      INSERT INTO direccion_cliente(id_usuario,alias,direccion,referencia,latitud,longitud,es_predeterminada,estado)
      SELECT ?, 'Casa', 'Av. Túpac Amaru 1200', 'Frente al parque', -11.94, -77.05, TRUE, 'ACTIVA'
      WHERE NOT EXISTS (SELECT 1 FROM direccion_cliente WHERE id_usuario=? AND alias='Casa')
    `, [clientRows[0].id_usuario, clientRows[0].id_usuario]);
  }

  const categories = ["Entradas", "Pollos", "Comida Criolla", "Parrillas", "Bebidas"];
  for (const category of categories) await db.execute("INSERT IGNORE INTO categoria(nombre,estado) VALUES (?,'ACTIVA')", [category]);
  const [cats] = await db.query<any[]>("SELECT id_categoria,nombre FROM categoria");
  const catId = Object.fromEntries(cats.map((c) => [c.nombre, c.id_categoria]));
  const products = [
    ["Pollo + Papas", "Pollo a la brasa con papas", 25.90, "Pollos"],
    ["1 Pollo Familiar", "Pollo entero con papas y ensalada", 69.90, "Pollos"],
    ["Lomo Saltado", "Lomo, arroz, papas y verduras", 32.50, "Comida Criolla"],
    ["Bisteck a la Parrilla", "Bisteck con guarnición", 38.00, "Parrillas"],
    ["Ensalada César", "Ensalada fresca", 19.00, "Entradas"],
    ["Inka Kola 1.5L", "Bebida familiar", 10.00, "Bebidas"],
  ];
  for (const p of products) {
    await db.execute(`
      INSERT INTO producto(id_categoria,nombre,descripcion,precio,estado)
      SELECT ?,?,?,?,'ACTIVO' WHERE NOT EXISTS (SELECT 1 FROM producto WHERE nombre=?)
    `, [catId[p[3] as string], p[0], p[1], p[2], p[0]]);
  }

  console.log("Datos demo cargados.");
  console.log("Cliente: 999111222 / 123456");
  console.log("Supervisor: 70000001 / admin123");
  console.log("Motorizado: 70000003 / delivery123");
  console.log("CEO: 70000004 / ceo123");
  await db.end();
}

main().catch(async (error) => { console.error(error); await db.end(); process.exit(1); });
