/**
 * Repair image URLs that kept XML escaping from the feed (&amp; instead of &).
 * Such URLs 404 on most CDNs, so the card falls back to a blank avatar.
 *
 * Usage: node scripts/fix-image-entities.mjs [--dry]
 */
import fs from 'node:fs';
import { decodeImageEntities } from './lib/imageChecks.mjs';

const DRY = process.argv.includes('--dry');

function readEnv() {
  const env = {};
  try {
    for (const line of fs.readFileSync('.env', 'utf8').split(/\r?\n/)) {
      if (!line || line.startsWith('#') || !line.includes('=')) continue;
      const i = line.indexOf('=');
      env[line.slice(0, i).trim()] = line.slice(i + 1).trim();
    }
  } catch {
    // Fall through to process.env.
  }
  return { ...env, ...process.env };
}

const env = readEnv();
const base = env.VITE_SUPABASE_URL;
const key = env.SUPABASE_SERVICE_ROLE_KEY;
if (!base || !key) {
  console.error('Set VITE_SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY in .env.');
  process.exit(1);
}

const headers = { apikey: key, Authorization: `Bearer ${key}`, 'Content-Type': 'application/json' };
const ENTITY = /&(?:amp|quot|#39|lt|gt);/i;

async function fetchAll(table, select, extra = '') {
  const pageSize = 1000;
  const rows = [];
  for (let offset = 0; ; offset += pageSize) {
    const res = await fetch(
      `${base}/rest/v1/${table}?select=${select}${extra}&limit=${pageSize}&offset=${offset}`,
      { headers }
    );
    if (!res.ok) throw new Error(`${table} -> ${res.status} ${(await res.text()).slice(0, 160)}`);
    const batch = await res.json();
    rows.push(...batch);
    if (batch.length < pageSize) break;
  }
  return rows;
}

const targets = [
  { table: 'hosts', column: 'photo_url', label: 'name_ar', select: 'id,name_ar,photo_url' },
  { table: 'podcasts', column: 'cover_url', label: 'title', select: 'id,title,cover_url' },
  {
    table: 'episodes',
    column: 'image_url',
    label: 'title',
    select: 'id,title,image_url',
    extra: '&image_url=not.is.null',
  },
];

let fixed = 0;

for (const target of targets) {
  const rows = await fetchAll(target.table, target.select, target.extra || '');
  const broken = rows.filter((row) => ENTITY.test(row[target.column] || ''));
  console.log(`${target.table}: ${rows.length} row(s) checked, ${broken.length} with escaped entities`);

  for (const row of broken) {
    const current = row[target.column];
    const next = decodeImageEntities(current);
    if (next === current) continue;
    if (DRY) {
      console.log(`  [dry] ${row[target.label]} -> ${next}`);
      fixed++;
      continue;
    }
    const patch = await fetch(`${base}/rest/v1/${target.table}?id=eq.${row.id}`, {
      method: 'PATCH',
      headers: { ...headers, Prefer: 'return=minimal' },
      body: JSON.stringify({ [target.column]: next }),
    });
    if (!patch.ok) throw new Error(`patch ${target.table}/${row.id} -> ${patch.status}`);
    fixed++;
  }
}

console.log(`${DRY ? 'Would repair' : 'Repaired'} ${fixed} image URL(s).`);
