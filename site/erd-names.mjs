// Copies the SQL in schema/ into dist/sql for the schema diagrams, writing every table name as
// "schema.table", such as "reference.location", so Liam shows which schema a table belongs to. Liam drops the
// schema from names it isn't quoted in. The SQL files themselves stay as they are; text in comments is left alone.
import { readdirSync, readFileSync, writeFileSync, mkdirSync } from 'node:fs';

const dirs = ['../schema'];
const files = dirs.flatMap((d) => readdirSync(d).filter((f) => f.endsWith('.sql')).map((f) => `${d}/${f}`));
const schemas = new Set();
for (const f of files) for (const m of readFileSync(f, 'utf8').matchAll(/CREATE SCHEMA IF NOT EXISTS (\w+)/g)) schemas.add(m[1]);

const quoteNames = (code) =>
  code.replace(/\b([a-z_]+)\.([a-z_]+)\b/g, (m, s, t) => (schemas.has(s) ? `"${s}.${t}"` : m));

// Walks the SQL and only rewrites code: not '...' strings and not -- comments
function rewrite(sql) {
  let out = '', code = '', i = 0;
  const flush = () => { out += quoteNames(code); code = ''; };
  while (i < sql.length) {
    if (sql.startsWith('--', i)) {
      flush(); const end = sql.indexOf('\n', i); const j = end === -1 ? sql.length : end;
      out += sql.slice(i, j); i = j;
    } else if (sql[i] === "'") {
      flush(); let j = i + 1;
      while (j < sql.length) { if (sql[j] === "'" && sql[j + 1] === "'") j += 2; else if (sql[j] === "'") break; else j++; }
      out += sql.slice(i, j + 1); i = j + 1;
    } else { code += sql[i++]; }
  }
  flush();
  return out;
}

mkdirSync('dist/sql', { recursive: true });
for (const f of files) writeFileSync(`dist/sql/${f.split('/').pop()}`, rewrite(readFileSync(f, 'utf8')));
console.log(`erd-names: ${files.length} files, schemas ${[...schemas].join(', ')}`);
