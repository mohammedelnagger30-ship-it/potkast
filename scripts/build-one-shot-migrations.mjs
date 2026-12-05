#!/usr/bin/env node
/**
 * Builds the "run everything once" SQL bundles from supabase/migrations.
 *
 * Outputs (in supabase/one_shot/):
 *   ALL_MIGRATIONS_ONE_SHOT.sql   - one big file (for psql / CLI, NOT the web editor)
 *   part_01.sql ... part_NN.sql   - size-limited parts for the Supabase SQL Editor
 *   README.md                     - how to run them
 *
 * Usage:
 *   node scripts/build-one-shot-migrations.mjs            # 800 KB parts (default)
 *   node scripts/build-one-shot-migrations.mjs 600000     # smaller parts
 *
 * For a NEW Supabase project, rewrite the hardcoded old project URL/key that
 * the daily-digest cron uses:
 *   node scripts/build-one-shot-migrations.mjs --url=https://NEW.supabase.co --anon-key=NEW_KEY
 *
 * Parts are split ONLY between migration files, so no SQL statement is ever cut.
 */

import {
  existsSync,
  mkdirSync,
  readFileSync,
  readdirSync,
  rmSync,
  writeFileSync,
} from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = dirname(dirname(fileURLToPath(import.meta.url)));
const migrationsDir = join(root, 'supabase', 'migrations');
const outDir = join(root, 'supabase', 'one_shot');
const combinedName = 'ALL_MIGRATIONS_ONE_SHOT.sql';

const args = process.argv.slice(2);
const maxArg = args.find((arg) => !arg.startsWith('--'));
const maxBytes = Number(maxArg ?? 800_000);
if (!Number.isFinite(maxBytes) || maxBytes < 100_000) {
  console.error('maxBytes must be a number >= 100000');
  process.exit(1);
}

const getFlag = (name) => {
  const prefix = `--${name}=`;
  const arg = args.find((item) => item.startsWith(prefix));
  return arg ? arg.slice(prefix.length) : undefined;
};

const newProjectUrl = (getFlag('url') ?? process.env.NEW_SUPABASE_URL ?? '').trim().replace(/\/+$/, '');
const newAnonKey = (getFlag('anon-key') ?? process.env.NEW_SUPABASE_ANON_KEY ?? '').trim();

if (Boolean(newProjectUrl) !== Boolean(newAnonKey)) {
  console.error('Pass both --url=... and --anon-key=... (or neither).');
  process.exit(1);
}
if (newProjectUrl && !/^https:\/\/[^\s'"]+$/.test(newProjectUrl)) {
  console.error('--url must be an https URL without quotes or spaces.');
  process.exit(1);
}
if (newAnonKey && /[\s'"]/.test(newAnonKey)) {
  console.error('--anon-key must not contain spaces or quotes.');
  process.exit(1);
}

const files = readdirSync(migrationsDir)
  .filter((name) => name.endsWith('.sql') && name !== combinedName)
  .sort((a, b) => (a < b ? -1 : a > b ? 1 : 0));

if (files.length === 0) {
  console.error(`No migration files found in ${migrationsDir}`);
  process.exit(1);
}

const versions = new Map();
const invalidNames = [];
for (const name of files) {
  const match = name.match(/^(\d{14})_(.+)\.sql$/);
  if (!match) {
    invalidNames.push(name);
    continue;
  }
  const versionFiles = versions.get(match[1]) ?? [];
  versionFiles.push(name);
  versions.set(match[1], versionFiles);
}

if (invalidNames.length > 0) {
  console.error('Migration filenames must start with a 14-digit version and an underscore:');
  for (const name of invalidNames) console.error(`  - ${name}`);
  process.exit(1);
}

const duplicateVersions = [...versions.entries()].filter(([, names]) => names.length > 1);
if (duplicateVersions.length > 0) {
  console.error('Migration version numbers must be unique:');
  for (const [version, names] of duplicateVersions) {
    console.error(`  - ${version}: ${names.join(', ')}`);
  }
  process.exit(1);
}

// The daily-digest cron is created by SQL that hardcodes this project's
// configured URL and publishable key. Rewrite them when targeting another project.
const OLD_PROJECT_URL = 'https://exoopcahdfyawdeawpbq.supabase.co';
const OLD_PUBLISHABLE_KEY = 'sb_publishable_0EzcXk4tawQ55P2ICNcq_w_A9bhHLfl';
let oldUrlOccurrences = 0;
let oldKeyOccurrences = 0;

const migrations = files.map((name) => {
  let text = readFileSync(join(migrationsDir, name))
    .toString('utf8')
    // Strip a UTF-8 BOM: once concatenated, a BOM in the middle of the SQL is a
    // syntax error in PostgreSQL (42601, near "\uFEFF").
    .replace(/^\uFEFF/, '');

  oldUrlOccurrences += text.split(OLD_PROJECT_URL).length - 1;
  oldKeyOccurrences += text.split(OLD_PUBLISHABLE_KEY).length - 1;

  if (newProjectUrl) text = text.split(OLD_PROJECT_URL).join(newProjectUrl);
  if (newAnonKey) text = text.split(OLD_PUBLISHABLE_KEY).join(newAnonKey);

  return { name, bytes: Buffer.from(text, 'utf8'), text };
});

// Reserve room for the per-part banner.
const HEADER_RESERVE = 2_000;

const oversized = migrations.filter((m) => m.bytes.length + HEADER_RESERVE > maxBytes);
if (oversized.length > 0) {
  console.error(
    `These single migration files are larger than the requested part size (${maxBytes} bytes):`,
  );
  for (const m of oversized) console.error(`  - ${m.name} (${m.bytes.length} bytes)`);
  console.error('Re-run with a larger size, e.g. node scripts/build-one-shot-migrations.mjs 900000');
  process.exit(1);
}

const generatedAt = new Date().toISOString();
const fileBanner = (name) =>
  `\n\n-- ============================================================\n` +
  `-- FILE: ${name}\n` +
  `-- ============================================================\n\n`;

const bodyFor = (list) => list.map((m) => fileBanner(m.name) + m.text.trimEnd()).join('');

// ---- one big file -------------------------------------------------------
const combinedHeader =
  `-- Combined migrations generated on ${generatedAt}\n` +
  `-- ${files.length} migration files, concatenated in filename order.\n` +
  `-- Use this with psql / Supabase CLI, NOT the web SQL Editor (it is too large).\n` +
  `-- For the SQL Editor use part_01.sql ... part_NN.sql instead.\n`;

const combined = combinedHeader + bodyFor(migrations) + '\n';

// ---- ordered, size-limited parts ---------------------------------------
const groups = [];
let current = [];
let currentBytes = 0;

for (const migration of migrations) {
  const size = migration.bytes.length + fileBanner(migration.name).length;
  if (current.length > 0 && currentBytes + size > maxBytes - HEADER_RESERVE) {
    groups.push(current);
    current = [];
    currentBytes = 0;
  }
  current.push(migration);
  currentBytes += size;
}
if (current.length > 0) groups.push(current);

if (existsSync(outDir)) rmSync(outDir, { recursive: true, force: true });
mkdirSync(outDir, { recursive: true });

const pad = (n) => String(n).padStart(2, '0');

const partNames = groups.map((_, i) => `part_${pad(i + 1)}.sql`);

const partFiles = groups.map((group, index) => {
  const partName = partNames[index];
  const firstName = group[0].name;
  const lastName = group[group.length - 1].name;
  const header =
    `-- ============================================================\n` +
    `-- ONE-SHOT MIGRATIONS - PART ${index + 1} OF ${groups.length}\n` +
    `-- Generated: ${generatedAt}\n` +
    `-- Files: ${group.length} (${firstName} ... ${lastName})\n` +
    `--\n` +
    `-- Run this part in the Supabase SQL Editor, then run ` +
    `${index + 1 < groups.length ? partNames[index + 1] : 'nothing else - you are done'}.\n` +
    `-- Do not skip parts and do not reorder them.\n` +
    `-- ============================================================\n` +
    `-- Files in this part, in order:\n` +
    group.map((m) => `--   ${m.name}`).join('\n') +
    `\n-- ============================================================\n\n`;

  return {
    name: partName,
    content: header + bodyFor(group) + '\n',
    group,
    bytes: Buffer.byteLength(header) + group.reduce((n, m) => n + m.bytes.length + Buffer.byteLength(fileBanner(m.name)), 0) + 1,
  };
});

writeFileSync(join(outDir, combinedName), combined, 'utf8');
for (const part of partFiles) writeFileSync(join(outDir, part.name), part.content, 'utf8');

const writeResumeBundle = (name, startVersion, endVersion, description) => {
  const start = migrations.findIndex((migration) => migration.name.startsWith(`${startVersion}_`));
  const end = migrations.findIndex((migration) => migration.name.startsWith(`${endVersion}_`));
  if (start < 0 || end < start) {
    console.error(`Cannot build ${name}: migration range ${startVersion}..${endVersion} is missing.`);
    process.exit(1);
  }
  const selected = migrations.slice(start, end + 1);
  const header =
    `-- ${description}\n` +
    `-- Run only when resuming from the first migration listed below.\n` +
    `-- Files in order:\n` +
    selected.map((migration) => `--   ${migration.name}`).join('\n') +
    '\n\n';
  writeFileSync(join(outDir, name), header + bodyFor(selected) + '\n', 'utf8');
};

writeResumeBundle(
  'part_01_resume.sql',
  '20261123140000',
  '20261124180000',
  'Resume after the part 01 UUID-cast failure.',
);
writeResumeBundle(
  'part_04_resume.sql',
  '20261125180100',
  '20261127140100',
  'Resume after the part 04 episodes.image_url failure.',
);
writeResumeBundle(
  'part_05_resume.sql',
  '20261129050000',
  '20261130110000',
  'Resume after the part 05 canonical-episode failure.',
);
writeResumeBundle(
  'part_05_catalog_integrity_resume.sql',
  '20261129000100',
  '20261203000000',
  'Resume after the catalog-integrity migration failed on a pooled SQL Editor connection.',
);
writeResumeBundle(
  'part_05_catalog_integrity_resume.sql',
  '20261129000100',
  '20261203000000',
  'Resume after the catalog-integrity migration failed on a pooled SQL Editor connection.',
);
writeResumeBundle(
  'supplemental_resume.sql',
  '20261201000000',
  '20261205010000',
  'Apply only the nine supplemental migrations to an already-migrated database.',
);

// ---- viewer: all parts in one page, in order ---------------------------
const viewerData = partFiles.map((part, index) => ({
  index: index + 1,
  total: partFiles.length,
  name: part.name,
  bytes: part.bytes,
  files: part.group.map((m) => m.name),
  content: part.content,
}));

const viewerJson = JSON.stringify(viewerData).replace(/</g, '\\u003c');

const escHtml = (value) =>
  value.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');

const projectBanner = newProjectUrl
  ? `<div class="banner ok">الملفات مهيّأة للمشروع الجديد: <span dir="ltr">${escHtml(newProjectUrl)}</span> — والمفتاح اتبدّل معاها.</div>`
  : `<div class="banner warn">تنبيه: الملفات دي لسه فيها رابط المشروع القديم ومفتاحه داخل دالة daily-digest. لو هتشغّلها على مشروع جديد، أعد التوليد بـ <code>--url=...</code> و<code>--anon-key=...</code> الأول.</div>`;

const viewer = `<!doctype html>
<html lang="ar" dir="rtl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>One-shot migrations - بالترتيب</title>
<style>
:root { color-scheme: dark; }
* { box-sizing: border-box; }
body { margin: 0; font-family: system-ui, "Segoe UI", Tahoma, sans-serif; background: #0b1020; color: #e8ecf8; }
header { max-width: 1180px; margin: 0 auto; padding: 28px 20px 12px; }
h1 { margin: 0 0 8px; font-size: 26px; }
.banner { padding: 10px 14px; border-radius: 10px; margin: 10px 0; font-size: 14px; line-height: 1.8; }
.banner.warn { background: #3a1d1d; border: 1px solid #7f2e2e; color: #ffd7d7; }
.banner.ok { background: #122e1d; border: 1px solid #2f6b45; color: #d6ffe4; }
.lead { margin: 0; color: #9fb0d0; line-height: 1.8; }
nav { display: flex; flex-wrap: wrap; gap: 8px; margin: 18px 0 0; }
nav a { color: #cfe0ff; text-decoration: none; border: 1px solid #2b3a5e; background: #151d33; padding: 7px 12px; border-radius: 999px; }
nav a:hover { border-color: #4b6aa8; }
main { max-width: 1180px; margin: 0 auto; padding: 0 20px 60px; }
.card { background: #111827; border: 1px solid #24304d; border-radius: 14px; padding: 18px; margin: 18px 0; }
.card h2 { margin: 0 0 6px; font-size: 20px; }
.meta { margin: 0 0 12px; color: #93a4c3; font-size: 14px; }
.row { display: flex; gap: 12px; align-items: center; flex-wrap: wrap; margin-bottom: 12px; }
button { cursor: pointer; border: 0; border-radius: 10px; padding: 10px 16px; font: inherit; font-weight: 600; background: #3b82f6; color: #fff; }
button:hover { background: #2f6fd6; }
button.copied { background: #16a34a; }
.hint { color: #93a4c3; font-size: 13px; }
details { color: #a9b8d6; font-size: 14px; margin-bottom: 12px; }
details ul { margin: 8px 0 0; padding-inline-start: 22px; line-height: 1.7; }
pre { direction: ltr; text-align: left; background: #070b16; border: 1px solid #1d2740; border-radius: 10px; padding: 14px; max-height: 420px; overflow: auto; font: 12.5px/1.55 Consolas, "Cascadia Code", monospace; color: #cfd8ea; white-space: pre; }
</style>
</head>
<body>
<header>
  <h1>ميجريشنز المشروع - ${partFiles.length} أجزاء بالترتيب</h1>
  ${projectBanner}
  <p class="lead">شغّل الأجزاء من 1 إلى ${partFiles.length} بالترتيب. لكل جزء: اضغط «نسخ»، الصقه في Supabase SQL Editor، واضغط Run. خلّص الجزء ده قبل ما تبدأ اللي بعده.</p>
  <nav id="toc"></nav>
</header>
<main id="parts"></main>
<script>
var PARTS = ${viewerJson};

function kb(n) { return Math.round(n / 1024) + ' KB'; }

function fallbackCopy(text) {
  var ta = document.createElement('textarea');
  ta.value = text;
  ta.style.position = 'fixed';
  ta.style.top = '-9999px';
  document.body.appendChild(ta);
  ta.focus();
  ta.select();
  try { document.execCommand('copy'); } catch (e) {}
  document.body.removeChild(ta);
}

function copyPart(text, btn, label) {
  function done() {
    btn.textContent = 'تم النسخ ✓';
    btn.classList.add('copied');
    setTimeout(function () {
      btn.textContent = label;
      btn.classList.remove('copied');
    }, 2500);
  }
  if (navigator.clipboard && navigator.clipboard.writeText) {
    navigator.clipboard.writeText(text).then(done, function () { fallbackCopy(text); done(); });
  } else {
    fallbackCopy(text);
    done();
  }
}

var toc = document.getElementById('toc');
var main = document.getElementById('parts');

PARTS.forEach(function (part) {
  var a = document.createElement('a');
  a.href = '#p' + part.index;
  a.textContent = 'الجزء ' + part.index;
  toc.appendChild(a);

  var card = document.createElement('section');
  card.className = 'card';
  card.id = 'p' + part.index;

  var h = document.createElement('h2');
  h.textContent = 'الجزء ' + part.index + ' من ' + part.total;

  var meta = document.createElement('p');
  meta.className = 'meta';
  meta.textContent = part.files.length + ' ميجريشن • ' + kb(part.bytes) + ' • ' + part.name;

  var row = document.createElement('div');
  row.className = 'row';
  var btn = document.createElement('button');
  btn.type = 'button';
  var label = 'نسخ الجزء ' + part.index;
  btn.textContent = label;
  btn.addEventListener('click', function () { copyPart(part.content, btn, label); });
  var hint = document.createElement('span');
  hint.className = 'hint';
  hint.textContent = 'الصقه في SQL Editor ثم اضغط Run';
  row.appendChild(btn);
  row.appendChild(hint);

  var details = document.createElement('details');
  var summary = document.createElement('summary');
  summary.textContent = 'أسماء الملفات داخل الجزء (' + part.files.length + ')';
  var ul = document.createElement('ul');
  part.files.forEach(function (f) {
    var li = document.createElement('li');
    li.textContent = f;
    ul.appendChild(li);
  });
  details.appendChild(summary);
  details.appendChild(ul);

  var pre = document.createElement('pre');
  pre.textContent = part.content;

  card.appendChild(h);
  card.appendChild(meta);
  card.appendChild(row);
  card.appendChild(details);
  card.appendChild(pre);
  main.appendChild(card);
});
</script>
</body>
</html>
`;

writeFileSync(join(outDir, 'viewer.html'), viewer, 'utf8');

const readme = `# One-shot migrations

Generated from \`supabase/migrations/*.sql\` in filename order on ${generatedAt}.

## Why parts?

The Supabase SQL Editor rejects large queries with:

> Query is too large to be run via the SQL Editor

The full bundle is ${(Buffer.byteLength(combined) / 1024 / 1024).toFixed(2)} MB, which is far above the editor limit.
So it is split into ${groups.length} parts at migration boundaries. No statement is cut in half.

## Run in the Supabase SQL Editor (manual)

Use this path **or** the Supabase CLI path below, not both. The SQL Editor does
not record applied migrations in \`supabase_migrations.schema_migrations\`.

1. Open \`${partNames[0]}\` in this folder, copy **all** of it.
2. Paste it into the Supabase SQL Editor and click **Run**.
3. Then do the same for ${partNames
  .slice(1)
  .map((n) => `\`${n}\``)
  .join(', ')}, **in this order**.
4. If any part fails, stop and inspect which statements were applied before
   retrying. Do not blindly re-run a part or continue with the next one.

Each part is < ${(maxBytes / 1024).toFixed(0)} KB.

## Existing or partially migrated database

Do not replay all five parts on a database where the earlier migrations have
already been applied. The generated \`supplemental_resume.sql\` contains only
the seven supplemental migrations for an already-migrated database.
If an earlier part stopped on an error, use the matching \`part_*_resume.sql\`
instead and confirm which statements were committed before retrying.
If Part 5 stopped with \`relation "sada_episode_dupe_map" does not exist\`, run
\`part_05_catalog_integrity_resume.sql\` to retry the fixed migration and
continue with the remaining migrations.

## Large catalog import

This bundle contains the SQL migrations and the 48-entry Positive Addiction
RSS supplement, but not the full dynamic catalog. The larger host/podcast/
episode catalog is loaded separately by \`scripts/import-real-catalog.mjs\`.
The importer has 96 configured host profiles and discovers current shows and
episodes from public Apple Podcasts/RSS sources; the actual totals vary by
source availability. Run \`--dry\` first and review missing-source warnings.
Use \`--append\` to idempotently add missing hosts, shows, and episodes without
deleting existing data. \`--replace\` is destructive and refuses to run if any
source warnings remain unless \`--allow-partial\` is also specified.

The local catalog importer uses \`SUPABASE_SERVICE_ROLE_KEY\` from \`.env\` for
database writes. Never put this service key in a \`VITE_*\` variable or expose
it to the browser. If legacy public-write policies were enabled before, run
\`supabase/disable_seed_writes.sql\` to revoke them.
Before the first append import, run
\`supabase/grant_catalog_import_service_role.sql\` once in the Supabase SQL Editor.

Do not run the older root-level \`RUN_THIS_IN_SUPABASE__*.sql\` files after
these migrations; their unique supported changes are included in the bundle,
and several older copies are superseded.

## Viewer (all parts in one page, in order)

Open \`viewer.html\` in the browser. It shows every part in order with a copy
button, so you can copy each part and paste it into the SQL Editor without
opening the .sql files one by one.

## Even less typing (Windows helper)

\`\`\`powershell
powershell -ExecutionPolicy Bypass -File scripts\\copy-migration-parts.ps1
\`\`\`

It copies each part to the clipboard in order and waits for you to press Enter
after you run it in the SQL Editor.

## Run the whole thing with one command (truly one run)

\`\`\`bash
# Supabase CLI (records migration history too)
supabase link --project-ref <your-project-ref>
supabase db push

# or with psql
psql "$DATABASE_URL" -f supabase/one_shot/${combinedName}
\`\`\`

Use this path for a fresh database. It records migration history. The web
editor path above is for when you cannot get a direct database connection
string; it does not record migration history. Do not switch between the two
paths unless you have reconciled the database migration history.

## Supabase project configuration

The app and source migrations use the project URL and publishable key configured
for this repository. When targeting another project, rebuild the generated
bundle with its URL and publishable key:

\`\`\`bash
node scripts/build-one-shot-migrations.mjs --url=https://NEW.supabase.co --anon-key=NEW_KEY
\`\`\`

The replacement flags affect only the generated bundle; they do not rewrite
the source migrations used by \`supabase db push\`. Update those source values
separately if using the CLI path. For a fresh project, use \`viewer.html\` after
rebuilding and run its parts in order.

## Regenerate

\`\`\`bash
node scripts/build-one-shot-migrations.mjs          # 800 KB parts
node scripts/build-one-shot-migrations.mjs 600000   # smaller parts
\`\`\`
`;

writeFileSync(join(outDir, 'README.md'), readme, 'utf8');

console.log(`Wrote ${join(outDir, combinedName)} (${(Buffer.byteLength(combined) / 1024 / 1024).toFixed(2)} MB)`);
console.log(`Split into ${groups.length} parts in ${outDir}:`);
for (const part of partFiles) {
  const first = part.group[0].name.slice(0, 14);
  const last = part.group[part.group.length - 1].name.slice(0, 14);
  console.log(
    `  ${part.name}  ${(part.bytes / 1024).toFixed(0).padStart(4)} KB  ${String(part.group.length).padStart(2)} files  (${first} ... ${last})`,
  );
}
console.log(`Total migrations: ${files.length}`);
if (newProjectUrl) {
  console.log(`Project URL: ${newProjectUrl} (${oldUrlOccurrences} hardcoded old URL(s) rewritten)`);
  console.log('Publishable/anon key: replaced in the same SQL.');
} else {
  console.log(`Project URL: using configured default ${OLD_PROJECT_URL} (daily-digest cron).`);
}
