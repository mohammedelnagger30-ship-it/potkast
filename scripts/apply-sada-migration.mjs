import fs from 'node:fs';

const file = process.argv[2];
if (!file) {
  console.error('Usage: node scripts/apply-sada-migration.mjs <migration.sql>');
  process.exit(1);
}

const token = process.env.SUPABASE_PAT;
if (!token) {
  console.error('Set SUPABASE_PAT before running this script.');
  process.exit(1);
}

const query = fs.readFileSync(file, 'utf8');
const r = await fetch(
  `https://api.supabase.com/v1/projects/${process.env.SUPABASE_PROJECT_REF || 'qmbblyzathrfvyqtisur'}/database/query`,
  {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${token}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ query, read_only: false }),
  },
);
console.log(r.status);
console.log(JSON.stringify(await r.json(), null, 2));
