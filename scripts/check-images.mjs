/**
 * Verify that every host and every podcast in the live catalog has a usable
 * image: non-empty, https (or a bundled asset), not a placeholder generator,
 * and reachable.
 *
 * Usage:
 *   npm run check:images              # full check, reachability included
 *   npm run check:images -- --offline # URL rules only, no network fan-out
 *   npm run check:images -- --json    # machine-readable report
 */
import fs from 'node:fs';
import { imageUrlProblem, isLocalImage } from './lib/imageChecks.mjs';

const args = new Set(process.argv.slice(2));
const OFFLINE = args.has('--offline');
const JSON_OUT = args.has('--json');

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
const key = env.SUPABASE_SERVICE_ROLE_KEY || env.VITE_SUPABASE_ANON_KEY;
if (!base || !key) {
  console.error('Set VITE_SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY (or the anon key) in .env.');
  process.exit(1);
}

const restHeaders = { apikey: key, Authorization: `Bearer ${key}` };
const UA =
  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36';

async function fetchAll(path) {
  const pageSize = 1000;
  const rows = [];
  for (let offset = 0; ; offset += pageSize) {
    const res = await fetch(`${base}/rest/v1/${path}&limit=${pageSize}&offset=${offset}`, {
      headers: restHeaders,
    });
    if (!res.ok) throw new Error(`${path} -> ${res.status} ${(await res.text()).slice(0, 200)}`);
    const batch = await res.json();
    rows.push(...batch);
    if (batch.length < pageSize) break;
  }
  return rows;
}

async function reachable(url, timeoutMs, attempt = 0) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  const request = async (method) =>
    fetch(url, {
      method,
      redirect: 'follow',
      signal: controller.signal,
      headers: method === 'GET' ? { 'User-Agent': UA, Range: 'bytes=0-0' } : { 'User-Agent': UA },
    });
  try {
    let res = await request('HEAD');
    if ([403, 405, 500, 501].includes(res.status)) {
      res = await request('GET');
      // Cancel the body; we only need the status.
      try {
        await res.body?.cancel();
      } catch {
        // Ignore stream cancellation failures.
      }
    }
    if (res.status >= 200 && res.status < 400) return { state: 'ok', status: res.status };
    if ([401, 403, 405, 429].includes(res.status)) return { state: 'blocked', status: res.status };
    return { state: 'broken', status: res.status };
  } catch (error) {
    // A single DNS/TLS hiccup should not flag a healthy CDN as broken.
    if (attempt < 1) return reachable(url, timeoutMs, attempt + 1);
    const message = String(error?.name === 'AbortError' ? 'timeout' : error?.message || error);
    return { state: 'broken', status: 0, error: message.slice(0, 120) };
  } finally {
    clearTimeout(timer);
  }
}

async function mapPool(items, limit, worker) {
  const results = new Array(items.length);
  let cursor = 0;
  const runners = Array.from({ length: Math.min(limit, items.length) }, async () => {
    while (true) {
      const index = cursor++;
      if (index >= items.length) return;
      results[index] = await worker(items[index], index);
    }
  });
  await Promise.all(runners);
  return results;
}

const [hosts, podcasts] = await Promise.all([
  fetchAll('/hosts?select=id,name_ar,slug,photo_url,cover_url&order=id.asc'),
  fetchAll('/podcasts?select=id,title,cover_url&order=id.asc'),
]);

const failures = [];
const blocked = [];
const duplicates = [];

// Bundled avatars are referenced as `/images/...`; a typo here ships a blank
// profile, so confirm the file really exists in `public/`.
function localFileExists(url) {
  const relative = String(url).replace(/^\/+/, '').split(/[?#]/)[0];
  return fs.existsSync(new URL(`../public/${relative}`, import.meta.url));
}

function collect(kind, rows, field, labelOf, { trackDuplicates = true } = {}) {
  const seen = new Map();
  for (const row of rows) {
    const url = row[field];
    const problem = imageUrlProblem(url);
    if (problem) {
      failures.push({ kind, id: row.id, label: labelOf(row), url: url ?? null, problem });
      continue;
    }
    if (isLocalImage(url) && !localFileExists(url)) {
      failures.push({ kind, id: row.id, label: labelOf(row), url, problem: 'missing-local-file' });
      continue;
    }
    const key = String(url).trim();
    seen.set(key, [...(seen.get(key) || []), labelOf(row)]);
  }
  if (!trackDuplicates) return;
  for (const [url, labels] of seen) {
    if (labels.length > 1) duplicates.push({ kind, url, count: labels.length, labels: labels.slice(0, 6) });
  }
}

collect('host', hosts, 'photo_url', (row) => row.name_ar || row.slug || row.id);
collect('host-cover', hosts, 'cover_url', (row) => row.name_ar || row.slug || row.id, {
  trackDuplicates: false,
});
collect('podcast', podcasts, 'cover_url', (row) => row.title || row.id);

let reachability = [];
if (!OFFLINE) {
  const targets = [];
  for (const row of hosts) if (!imageUrlProblem(row.photo_url) && !isLocalImage(row.photo_url)) targets.push({ kind: 'host', row, field: 'photo_url' });
  for (const row of hosts) if (!imageUrlProblem(row.cover_url) && !isLocalImage(row.cover_url)) targets.push({ kind: 'host-cover', row, field: 'cover_url' });
  for (const row of podcasts) if (!imageUrlProblem(row.cover_url) && !isLocalImage(row.cover_url)) targets.push({ kind: 'podcast', row, field: 'cover_url' });

  reachability = await mapPool(targets, 8, async (target) => {
    const result = await reachable(target.row[target.field], 15000);
    return { ...target, result };
  });

  for (const entry of reachability) {
    const label = entry.kind === 'podcast' ? entry.row.title : entry.row.name_ar || entry.row.slug;
    if (entry.result.state === 'broken') {
      failures.push({ kind: entry.kind, id: entry.row.id, label, url: entry.row[entry.field], problem: `unreachable:${entry.result.status}${entry.result.error ? `:${entry.result.error}` : ''}` });
    } else if (entry.result.state === 'blocked') {
      blocked.push({ kind: entry.kind, label, url: entry.row[entry.field], status: entry.result.status });
    }
  }
}

const report = {
  hosts: hosts.length,
  podcasts: podcasts.length,
  checked: OFFLINE ? 'url-rules' : 'url-rules+reachability',
  failures,
  blocked,
  duplicates,
};

if (JSON_OUT) {
  console.log(JSON.stringify(report, null, 2));
} else {
  console.log(`hosts: ${hosts.length}  podcasts: ${podcasts.length}  mode: ${report.checked}`);
  if (failures.length) {
    console.log(`\nFAIL ${failures.length} unusable image reference(s):`);
    for (const failure of failures.slice(0, 60)) {
      console.log(`  ${failure.kind.padEnd(7)} ${failure.problem.padEnd(22)} ${failure.label} -> ${failure.url ?? '(null)'}`);
    }
    if (failures.length > 60) console.log(`  ... and ${failures.length - 60} more`);
  }
  if (blocked.length) {
    console.log(`\nWARN ${blocked.length} image(s) block automated checks (401/403/429); they stay in the catalog:`);
    for (const entry of blocked.slice(0, 20)) console.log(`  ${entry.kind.padEnd(7)} HTTP ${entry.status}  ${entry.label}`);
    if (blocked.length > 20) console.log(`  ... and ${blocked.length - 20} more`);
  }
  if (duplicates.length) {
    console.log(`\nWARN ${duplicates.length} image URL(s) shared by more than one row:`);
    for (const entry of duplicates.slice(0, 15)) {
      console.log(`  ${entry.kind.padEnd(7)} x${entry.count}  ${entry.labels.join(' / ')}`);
    }
    if (duplicates.length > 15) console.log(`  ... and ${duplicates.length - 15} more`);
  }
  if (!failures.length) console.log('\nAll hosts and podcasts have a usable image reference.');
}

process.exitCode = failures.length ? 1 : 0;
