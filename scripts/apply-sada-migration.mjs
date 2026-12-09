/**
 * Apply a SQL file to the live Supabase project through the Management API.
 *
 * Usage:
 *   $env:SUPABASE_PAT = "sbp_..."          # https://supabase.com/dashboard/account/tokens
 *   node scripts/apply-sada-migration.mjs RUN_THIS_IN_SUPABASE__CRITICAL_FIXES.sql
 *
 * The project ref is derived from VITE_SUPABASE_URL in .env so it can never
 * point at the old project by accident. SUPABASE_PROJECT_REF overrides it.
 */
import fs from 'node:fs';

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
const file = process.argv[2];
if (!file) {
  console.error('Usage: node scripts/apply-sada-migration.mjs <migration.sql>');
  process.exit(1);
}

const token = env.SUPABASE_PAT;
if (!token) {
  console.error('Set SUPABASE_PAT before running this script.');
  console.error('Create a token at https://supabase.com/dashboard/account/tokens');
  process.exit(1);
}

const projectRef = env.SUPABASE_PROJECT_REF
  || (env.VITE_SUPABASE_URL || '').match(/https:\/\/([a-z0-9]+)\.supabase\.co/i)?.[1];
if (!projectRef) {
  console.error('Could not determine the project ref. Set SUPABASE_PROJECT_REF or VITE_SUPABASE_URL.');
  process.exit(1);
}

const query = fs.readFileSync(file, 'utf8');
console.log(`Applying ${file} to project ${projectRef} …`);

const r = await fetch(`https://api.supabase.com/v1/projects/${projectRef}/database/query`, {
  method: 'POST',
  headers: {
    Authorization: `Bearer ${token}`,
    'Content-Type': 'application/json',
  },
  body: JSON.stringify({ query, read_only: false }),
});

const body = await r.text();
console.log(`HTTP ${r.status}`);
console.log(body.slice(0, 4000));
// Let the fetch sockets close naturally; calling process.exit() here trips a
// libuv assertion on Windows.
process.exitCode = r.ok ? 0 : 1;
