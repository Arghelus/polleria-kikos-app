import fs from "fs";import path from "path";import { db } from "../config/database";
async function main(){const sql=fs.readFileSync(path.resolve(process.cwd(),'database/schema.sql'),'utf8');const statements=sql.split(';').map(s=>s.trim()).filter(Boolean);for(const stmt of statements){try{await db.query(stmt)}catch(e:any){if(e?.code==='ER_DUP_KEYNAME'||e?.code==='ER_TABLE_EXISTS_ERROR')continue;throw e}}console.log(`Esquema aplicado: ${statements.length} sentencias`);await db.end()}
main().catch(async e=>{console.error(e);await db.end();process.exit(1)});
