import mysql from 'mysql2';
import { env } from './env';

const common = {
  waitForConnections: true,
  connectionLimit: 10,
  decimalNumbers: true,
  enableKeepAlive: true,
  keepAliveInitialDelay: 0,
};

const rawPool = process.env.MYSQL_URL
  ? mysql.createPool({ uri: process.env.MYSQL_URL, ...common })
  : mysql.createPool({
      host: process.env.MYSQLHOST ?? process.env.MYSQL_HOST ?? 'localhost',
      port: Number(process.env.MYSQLPORT ?? process.env.MYSQL_PORT ?? 3306),
      user: process.env.MYSQLUSER ?? process.env.MYSQL_USER ?? 'root',
      password: process.env.MYSQLPASSWORD ?? process.env.MYSQL_PASSWORD ?? '',
      database: process.env.MYSQLDATABASE ?? process.env.MYSQL_DATABASE ?? 'kikos_db',
      ...common,
    });

rawPool.on('connection', (connection) => {
  connection.query('SET time_zone = ?', [env.dbTimezone], (error) => {
    if (error) console.error('No se pudo configurar la zona horaria de MySQL:', error.message);
  });
});

export const db = rawPool.promise();

export async function checkDatabase(): Promise<void> {
  await db.query('SELECT 1');
}
