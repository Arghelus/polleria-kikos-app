import fs from 'node:fs/promises';
import path from 'node:path';
import { RowDataPacket } from 'mysql2';
import { db } from '../config/database';

const migrationsDir = path.resolve(process.cwd(), 'database/migrations');

function splitSql(sql: string): string[] {
  return sql
    .split(/;\s*(?:\r?\n|$)/g)
    .map((statement) => statement.trim())
    .filter(Boolean);
}

function ignorableMigrationError(error: unknown): boolean {
  const e = error as { code?: string };
  return ['ER_DUP_KEYNAME', 'ER_FK_DUP_NAME', 'ER_TABLE_EXISTS_ERROR'].includes(e.code ?? '');
}

async function main() {
  await db.execute(`
    CREATE TABLE IF NOT EXISTS schema_migrations (
      version VARCHAR(100) PRIMARY KEY,
      applied_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
    )
  `);

  const files = (await fs.readdir(migrationsDir))
    .filter((file) => /^\d+_.+\.sql$/.test(file))
    .sort();

  const [rows] = await db.query<Array<RowDataPacket & { version: string }>>('SELECT version FROM schema_migrations');
  const applied = new Set(rows.map((row) => row.version));

  for (const file of files) {
    if (applied.has(file)) continue;
    const sql = await fs.readFile(path.join(migrationsDir, file), 'utf8');
    for (const statement of splitSql(sql)) {
      try {
        await db.query(statement);
      } catch (error) {
        if (!ignorableMigrationError(error)) throw error;
      }
    }
    await db.execute('INSERT IGNORE INTO schema_migrations(version) VALUES (?)', [file]);
    console.log(`Migración aplicada: ${file}`);
  }

  console.log('Base de datos actualizada.');
  await db.end();
}

main().catch(async (error) => {
  console.error(error);
  await db.end();
  process.exit(1);
});
