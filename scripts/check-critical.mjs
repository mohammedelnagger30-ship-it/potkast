/**
 * Production health check for the critical fixes. Exits non-zero when a
 * requirement is not met so it can gate a deploy or run as a smoke test.
 *
 * Usage: node scripts/check-critical.mjs
 * Requires .env (VITE_SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, VITE_SITE_URL).
 */
import fs from 'node:fs';
import { imageUrlProblem } from './lib/imageChecks.mjs';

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
const url = env.VITE_SUPABASE_URL;
const serviceKey = env.SUPABASE_SERVICE_ROLE_KEY;
const anonKey = env.VITE_SUPABASE_ANON_KEY || env.VITE_SUPABASE_PUBLISHABLE_KEY;
const siteUrl = (env.VITE_SITE_URL || 'https://potkast-iota.vercel.app').replace(/\/+$/, '');

const results = [];
function record(name, ok, detail) {
  results.push({ name, ok, detail });
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}${detail ? ` — ${detail}` : ''}`);
}

if (!url || !serviceKey) {
  console.error('Missing VITE_SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY in .env');
  process.exit(2);
}

const svc = { apikey: serviceKey, Authorization: `Bearer ${serviceKey}` };

async function headCount(table, key = svc) {
  const res = await fetch(`${url}/rest/v1/${table}?select=*&limit=1`, {
    method: 'HEAD',
    headers: { ...key, Prefer: 'count=exact' },
  });
  return { status: res.status, count: res.headers.get('content-range') };
}

// 1) No stored http:// audio URLs remain.
try {
  const res = await fetch(`${url}/rest/v1/episodes?select=id&audio_url=like.http%3A%2F%2F*&limit=1`, {
    headers: { ...svc, Prefer: 'count=exact' },
  });
  const total = res.headers.get('content-range')?.split('/')[1];
  record('audio URLs upgraded to https', res.ok && total === '0', `remaining=${total}`);
} catch (error) {
  record('audio URLs upgraded to https', false, String(error.message || error));
}

// 2) service_role can reach the tables the digests and admin jobs need.
const requiredTables = [
  'profiles', 'user_stats', 'user_missions', 'tips', 'missions',
  'learning_paths', 'learning_path_steps', 'favorites', 'listening_history',
  'user_achievements', 'journal_entries', 'wheel_spins',
];
const tableStatus = {};
let tablesOk = true;
for (const table of requiredTables) {
  const { status } = await headCount(table);
  tableStatus[table] = status;
  // PostgREST answers HEAD with 206 when it applies the default row range.
  if (status !== 200 && status !== 206) tablesOk = false;
}
record('service_role table privileges', tablesOk,
  tablesOk ? 'all reachable' : JSON.stringify(tableStatus));

// 3) Cron secret is stored so trigger_daily_digest can authenticate.
try {
  const res = await fetch(`${url}/rest/v1/app_secrets?select=name&name=eq.cron_secret`, { headers: svc });
  const rows = await res.json();
  record('app_secrets.cron_secret present', res.ok && rows.length === 1, `rows=${rows.length}`);
} catch (error) {
  record('app_secrets.cron_secret present', false, String(error.message || error));
}

// 4) daily-digest Edge Function is deployed (404 means it is missing).
try {
  const res = await fetch(`${url}/functions/v1/daily-digest`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      apikey: anonKey,
      Authorization: `Bearer ${anonKey}`,
    },
    body: '{}',
  });
  const body = await res.text();
  const deployed = res.status !== 404;
  record('daily-digest function deployed', deployed, `${res.status} ${body.slice(0, 80)}`);
} catch (error) {
  record('daily-digest function deployed', false, String(error.message || error));
}

// 5) Push delivery has actually been attempted at least once.
try {
  const res = await fetch(`${url}/rest/v1/notifications?select=push_attempts&order=created_at.desc&limit=50`, {
    headers: svc,
  });
  const rows = await res.json();
  const attempted = Array.isArray(rows) && rows.some((row) => Number(row.push_attempts) > 0);
  record('push attempts recorded', attempted, `recent=${Array.isArray(rows) ? rows.length : 0}`);
} catch (error) {
  record('push attempts recorded', false, String(error.message || error));
}

// 6) The deployed web build ships the sitemap and robots directive.
try {
  const [sitemap, robots] = await Promise.all([
    fetch(`${siteUrl}/sitemap.xml`),
    fetch(`${siteUrl}/robots.txt`),
  ]);
  const robotsText = robots.ok ? await robots.text() : '';
  record('production sitemap.xml', sitemap.ok, `${sitemap.status} ${sitemap.headers.get('content-type')}`);
  record('production robots.txt has Sitemap:', robots.ok && robotsText.includes('Sitemap:'),
    robots.ok ? `${robots.status}` : 'unreachable');
} catch (error) {
  record('production sitemap.xml', false, String(error.message || error));
}

// 7) The catalog no longer contains episode-less placeholder rows.
try {
  const res = await fetch(`${url}/rest/v1/podcasts?select=id&episodes_count=eq.0`, {
    method: 'HEAD',
    headers: { ...svc, Prefer: 'count=exact' },
  });
  const total = res.headers.get('content-range')?.split('/')[1];
  record('catalog: no episode-less podcasts', res.ok && total === '0', `remaining=${total}`);
} catch (error) {
  record('catalog: no episode-less podcasts', false, String(error.message || error));
}

// 8) Every podcast is attached to a host and a category.
try {
  const res = await fetch(
    `${url}/rest/v1/podcasts?select=id&or=(category_id.is.null,host_id.is.null)`,
    { method: 'HEAD', headers: { ...svc, Prefer: 'count=exact' } },
  );
  const total = res.headers.get('content-range')?.split('/')[1];
  record('catalog: podcasts have host and category', res.ok && total === '0', `orphans=${total}`);
} catch (error) {
  record('catalog: podcasts have host and category', false, String(error.message || error));
}

// 9) Every host and podcast carries a usable image (https, not a placeholder).
try {
  const [hosts, podcasts] = await Promise.all([
    fetch(`${url}/rest/v1/hosts?select=id,name_ar,photo_url,cover_url&limit=1000`, { headers: svc }).then((res) => res.json()),
    fetch(`${url}/rest/v1/podcasts?select=id,title,cover_url&limit=1000`, { headers: svc }).then((res) => res.json()),
  ]);
  const broken = [];
  for (const host of hosts) {
    const photo = imageUrlProblem(host.photo_url);
    if (photo) broken.push(`host:${host.name_ar}:${photo}`);
    const cover = imageUrlProblem(host.cover_url);
    if (cover) broken.push(`host-cover:${host.name_ar}:${cover}`);
  }
  for (const podcast of podcasts) {
    const problem = imageUrlProblem(podcast.cover_url);
    if (problem) broken.push(`podcast:${podcast.title}:${problem}`);
  }
  record(
    'catalog: hosts and podcasts have images',
    Array.isArray(hosts) && Array.isArray(podcasts) && broken.length === 0,
    `hosts=${hosts.length} podcasts=${podcasts.length} broken=${broken.length}`,
  );
  if (broken.length) console.log(`      ${broken.slice(0, 5).join(', ')}`);
} catch (error) {
  record('catalog: hosts and podcasts have images', false, String(error.message || error));
}

const failed = results.filter((r) => !r.ok);
console.log(`\n${results.length - failed.length}/${results.length} checks passed`);
process.exit(failed.length === 0 ? 0 : 1);
