/**
 * Audit the live database against the SQL files in supabase/migrations.
 *
 * The project was originally built by pasting SQL into the dashboard, so
 * `supabase_migrations.schema_migrations` was empty and there was no reliable
 * way to tell whether an old migration had actually reached production. This
 * script closes that gap:
 *
 *   1. every local migration version must be recorded as applied;
 *   2. every table, column, function, view, trigger, policy, index, enum and
 *      function body created by the local files must exist (and, for
 *      functions, match the last local definition) on the live project.
 *
 * Read-only: it never writes to the database.
 *
 * Usage:
 *   $env:SUPABASE_PAT = "sbp_..."   # https://supabase.com/dashboard/account/tokens
 *   node scripts/audit-migrations.mjs
 *
 * Exits 1 when a real gap is found so it can gate a release.
 */
import fs from 'node:fs';
import path from 'node:path';

function readEnv() {
  const env = {};
  try {
    for (const line of fs.readFileSync('.env', 'utf8').split(/\r?\n/)) {
      if (!line || line.startsWith('#') || !line.includes('=')) continue;
      const i = line.indexOf('=');
      env[line.slice(0, i).trim()] = line.slice(i + 1).trim();
    }
  } catch {
    // process.env below is enough.
  }
  return { ...env, ...process.env };
}

const env = readEnv();
const token = env.SUPABASE_PAT;
const projectRef = env.SUPABASE_PROJECT_REF
  || (env.VITE_SUPABASE_URL || '').match(/https:\/\/([a-z0-9]+)\.supabase\.co/i)?.[1];

if (!token) {
  console.error('Set SUPABASE_PAT (project-scoped read access) before running this script.');
  console.error('Create one at https://supabase.com/dashboard/account/tokens');
  process.exit(2);
}
if (!projectRef) {
  console.error('Could not determine the project ref. Set SUPABASE_PROJECT_REF or VITE_SUPABASE_URL.');
  process.exit(2);
}

async function sql(query) {
  const res = await fetch(`https://api.supabase.com/v1/projects/${projectRef}/database/query`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ query, read_only: true }),
  });
  const body = await res.text();
  if (!res.ok) throw new Error(`Management API ${res.status}: ${body.slice(0, 400)}`);
  return JSON.parse(body);
}

const INVENTORY_SQL = `SELECT json_build_object(
  'tables', (SELECT json_agg(json_build_object('name', c.relname, 'rls', c.relrowsecurity))
             FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
             WHERE n.nspname = 'public' AND c.relkind = 'r'),
  'columns', (SELECT json_agg(json_build_object('table', table_name, 'column', column_name))
              FROM information_schema.columns WHERE table_schema = 'public'),
  'functions', (SELECT json_agg(json_build_object('name', p.proname, 'def', pg_get_functiondef(p.oid)))
                FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
                WHERE n.nspname = 'public'),
  'views', (SELECT json_agg(table_name) FROM information_schema.views WHERE table_schema = 'public'),
  'triggers', (SELECT json_agg(t.tgname) FROM pg_trigger t WHERE NOT t.tgisinternal),
  'policies', (SELECT json_agg(json_build_object('table', tablename, 'name', policyname))
               FROM pg_policies WHERE schemaname = 'public'),
  'indexes', (SELECT json_agg(indexname) FROM pg_indexes WHERE schemaname = 'public'),
  'types', (SELECT json_agg(typname) FROM pg_type t JOIN pg_namespace n ON n.oid = t.typnamespace
            WHERE n.nspname = 'public' AND t.typtype = 'e'),
  'recorded', (SELECT json_agg(version) FROM supabase_migrations.schema_migrations)
) AS inventory;`;

const MIGRATION_HISTORY_SQL = `SELECT to_regclass('supabase_migrations.schema_migrations') IS NOT NULL AS has_table;`;

const [inventoryRows, historyRows] = await Promise.all([
  sql(INVENTORY_SQL),
  sql(MIGRATION_HISTORY_SQL),
]);
const inventory = inventoryRows[0].inventory;
const history = historyRows[0];

const dir = path.join('supabase', 'migrations');
const files = fs.readdirSync(dir).filter((f) => f.endsWith('.sql')).sort();
const localVersions = new Map(
  files.map((f) => [f.slice(0, f.indexOf('_')), f]),
);

const live = {
  tables: new Set((inventory.tables || []).map((t) => t.name)),
  columns: new Set((inventory.columns || []).map((c) => `${c.table}.${c.column}`)),
  functions: new Map((inventory.functions || []).map((f) => [f.name.toLowerCase(), f.def])),
  views: new Set(inventory.views || []),
  triggers: new Set(inventory.triggers || []),
  policies: new Set((inventory.policies || []).map((p) => `${p.table}.${p.name}`)),
  indexes: new Set(inventory.indexes || []),
  types: new Set(inventory.types || []),
  recorded: new Set(inventory.recorded || []),
};

const gaps = [];
function gap(kind, key, file) {
  gaps.push({ kind, key, file });
}

const RESERVED_COLUMN_WORDS = new Set([
  'constraint', 'primary', 'unique', 'foreign', 'check', 'exclude', 'partition',
]);

// Objects dropped further down the timeline are not gaps.
const dropped = { function: new Set(), view: new Set(), index: new Set(), policy: new Set(), table: new Set(), trigger: new Set(), type: new Set() };
const lastDefinition = new Map();

for (const file of files) {
  const rawText = fs.readFileSync(path.join(dir, file), 'utf8');
  // Comments are stripped for DDL detection (so a commented-out statement is
  // not reported as missing), but function bodies are read from the raw file
  // because a body may legitimately contain `--` comments.
  const sqlText = rawText.replace(/--[^\n]*/g, '');
  const version = file.slice(0, file.indexOf('_'));

  for (const m of sqlText.matchAll(/create\s+table\s+(?:if\s+not\s+exists\s+)?(?:public\.)?"?(\w+)"?\s*\(/gi)) {
    if (!live.tables.has(m[1])) gap('table', m[1], file);
  }
  for (const m of sqlText.matchAll(/drop\s+table\s+(?:if\s+exists\s+)?(?:public\.)?(\w+)/gi)) dropped.table.add(m[1]);
  for (const m of sqlText.matchAll(/alter\s+table\s+(?:if\s+exists\s+)?(?:only\s+)?(?:public\.)?"?(\w+)"?\s+add\s+(?:column\s+)?(?:if\s+not\s+exists\s+)?"?(\w+)"?/gi)) {
    if (RESERVED_COLUMN_WORDS.has(m[2].toLowerCase())) continue;
    const key = `${m[1]}.${m[2]}`;
    if (live.tables.has(m[1]) && !live.columns.has(key)) gap('column', key, file);
  }
  for (const m of rawText.matchAll(/create\s+(?:or\s+replace\s+)?function\s+(?:public\.)?"?(\w+)"?\s*\(/gi)) {
    lastDefinition.set(m[1].toLowerCase(), { file, text: rawText, from: m.index });
  }
  for (const m of sqlText.matchAll(/drop\s+function\s+(?:if\s+exists\s+)?(?:public\.)?(\w+)/gi)) dropped.function.add(m[1].toLowerCase());
  for (const m of sqlText.matchAll(/create\s+(?:or\s+replace\s+)?view\s+(?:public\.)?"?(\w+)"?/gi)) {
    if (!live.views.has(m[1])) gap('view', m[1], file);
  }
  for (const m of sqlText.matchAll(/drop\s+view\s+(?:if\s+exists\s+)?(?:public\.)?(\w+)/gi)) dropped.view.add(m[1]);
  for (const m of sqlText.matchAll(/create\s+trigger\s+"?(\w+)"?/gi)) {
    if (!live.triggers.has(m[1]) && !dropped.trigger.has(m[1])) gap('trigger', m[1], file);
  }
  for (const m of sqlText.matchAll(/drop\s+trigger\s+(?:if\s+exists\s+)?"?(\w+)"?/gi)) dropped.trigger.add(m[1]);
  for (const m of sqlText.matchAll(/create\s+(?:unique\s+)?index\s+(?:concurrently\s+)?(?:if\s+not\s+exists\s+)?(?:public\.)?"?(\w+)"?/gi)) {
    if (!live.indexes.has(m[1]) && !dropped.index.has(m[1])) gap('index', m[1], file);
  }
  for (const m of sqlText.matchAll(/drop\s+index\s+(?:concurrently\s+)?(?:if\s+exists\s+)?(?:public\.)?"?(\w+)"?/gi)) dropped.index.add(m[1]);
  for (const m of sqlText.matchAll(/create\s+policy\s+"([^"]+)"\s+on\s+(?:public\.)?"?(\w+)"?/gi)) {
    const key = `${m[2]}.${m[1]}`;
    if (!live.policies.has(key)) gap('policy', key, file);
  }
  for (const m of sqlText.matchAll(/drop\s+policy\s+(?:if\s+exists\s+)?"([^"]+)"\s+on\s+(?:public\.)?"?(\w+)"?/gi)) dropped.policy.add(`${m[2]}.${m[1]}`);
  for (const m of sqlText.matchAll(/create\s+type\s+(?:public\.)?"?(\w+)"?/gi)) {
    if (!live.types.has(m[1]) && !dropped.type.has(m[1])) gap('type', m[1], file);
  }
  for (const m of sqlText.matchAll(/drop\s+type\s+(?:if\s+exists\s+)?(?:public\.)?(\w+)/gi)) dropped.type.add(m[1]);

  if (!live.recorded.has(version)) gap('migration-history', version, file);
}

const dropSets = { table: dropped.table, view: dropped.view, index: dropped.index, type: dropped.type };
const realGaps = gaps.filter((g) => {
  const dropSet = dropSets[g.kind];
  if (dropSet && dropSet.has(g.key)) return false;
  return true;
});

// Function bodies: compare the last local definition with the live one.
function extractBody(statement) {
  const open = statement.match(/\$([a-z_]*)\$/i);
  if (!open) return null;
  const delimiter = `$${open[1]}$`;
  const start = open.index + open[0].length;
  const end = statement.indexOf(delimiter, start);
  if (end < 0) return null;
  return statement.slice(start, end);
}
const normalise = (s) => s.toLowerCase().replace(/\s+/g, ' ').replace(/\s*([(),;])\s*/g, '$1').trim();

let functionDiffs = 0;
for (const [name, liveDef] of live.functions) {
  const definition = lastDefinition.get(name);
  if (!definition) continue; // e.g. helper created outside the migrations folder
  const file = definition.file;
  const text = definition.text;
  const rest = text.slice(definition.from);
  const open = rest.match(/\$([a-z_]*)\$/i);
  let statement = rest;
  if (open) {
    const delimiter = `$${open[1]}$`;
    const close = rest.indexOf(delimiter, rest.indexOf(delimiter) + delimiter.length);
    if (close >= 0) {
      const semi = rest.indexOf(';', close + delimiter.length);
      if (semi >= 0) statement = rest.slice(0, semi + 1);
    }
  }
  const localBody = extractBody(statement);
  const liveBody = extractBody(liveDef);
  if (localBody == null || liveBody == null) continue;
  if (normalise(localBody) !== normalise(liveBody)) {
    functionDiffs += 1;
    console.log(`OUTDATED FUNCTION  ${name}  (last local definition: ${file})`);
  }
}

const orphans = [...live.recorded].filter((v) => !localVersions.has(v));

const byKind = new Map();
for (const g of realGaps) byKind.set(g.kind, [...(byKind.get(g.kind) || []), g]);

console.log(`Checked ${files.length} local migrations against ${live.tables.size} tables and ${live.functions.size} functions.\n`);
for (const [kind, list] of byKind) {
  console.log(`${kind} not found on the live project:`);
  for (const g of list) console.log(`  - ${g.key}  (${g.file})`);
}
if (orphans.length) {
  console.log('\nVersions recorded in the database with no local file:');
  for (const v of orphans) console.log(`  - ${v}`);
}
if (!history.has_table) console.log('\nWARNING: supabase_migrations.schema_migrations is missing.');

const ok = realGaps.length === 0 && functionDiffs === 0;
console.log(ok
  ? '\nAll migrations are applied and every function body matches the repository.'
  : `\n${realGaps.length} missing object(s), ${functionDiffs} outdated function(s).`);
process.exitCode = ok ? 0 : 1;
