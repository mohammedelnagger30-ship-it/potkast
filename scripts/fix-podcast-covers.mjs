/**
 * Replace dead podcast cover URLs with fresh artwork from Apple Podcasts.
 *
 * Feed CDNs expire artwork (Podeo returns 404 for old `ivc=` tokens, RSS.com
 * rotates filenames), so covers can rot even when the show is alive. iTunes
 * mirrors the current artwork for the same show, on a stable mzstatic host.
 *
 * Only covers whose URL is invalid or no longer reachable are touched, and a
 * replacement is accepted only for an exact normalized title match that itself
 * loads. Anything left unresolved is reported and fails the run.
 *
 * Usage: node scripts/fix-podcast-covers.mjs [--dry]
 */
import fs from 'node:fs';
import { imageUrlProblem } from './lib/imageChecks.mjs';

const DRY = process.argv.includes('--dry');
const UA =
  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36';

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

const restHeaders = { apikey: key, Authorization: `Bearer ${key}`, 'Content-Type': 'application/json' };

async function imageState(url) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 15000);
  const request = (method) =>
    fetch(url, {
      method,
      redirect: 'follow',
      signal: controller.signal,
      headers: method === 'GET' ? { 'User-Agent': UA, Range: 'bytes=0-0' } : { 'User-Agent': UA },
    });
  try {
    let res = await request('HEAD');
    if ([403, 405, 501].includes(res.status)) {
      try {
        await res.body?.cancel();
      } catch {
        // Ignore.
      }
      res = await request('GET');
    }
    try {
      await res.body?.cancel();
    } catch {
      // Ignore.
    }
    if (res.status >= 200 && res.status < 400) return 'ok';
    if ([401, 403, 405, 429].includes(res.status)) return 'blocked';
    return 'broken';
  } catch {
    return 'broken';
  } finally {
    clearTimeout(timer);
  }
}

async function mapPool(items, limit, worker) {
  const results = new Array(items.length);
  let cursor = 0;
  await Promise.all(
    Array.from({ length: Math.min(limit, items.length) }, async () => {
      while (true) {
        const index = cursor++;
        if (index >= items.length) return;
        results[index] = await worker(items[index], index);
      }
    })
  );
  return results;
}

function normalizeTitle(value) {
  return String(value || '')
    .toLowerCase()
    .replace(/[\u064B-\u0652\u0670\u0640]/g, '')
    .replace(/[|—–\-_:،,!.؟?()"'«»]+/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
}

async function itunesArtwork(title) {
  const params = new URLSearchParams({ term: title, media: 'podcast', entity: 'podcast', limit: '8', country: 'sa' });
  let data = null;
  for (let attempt = 0; attempt < 3 && !data; attempt++) {
    try {
      const res = await fetch(`https://itunes.apple.com/search?${params}`, {
        headers: { 'User-Agent': UA },
        signal: AbortSignal.timeout(20000),
      });
      if (!res.ok) throw new Error(`itunes ${res.status}`);
      data = await res.json();
    } catch {
      await new Promise((resolve) => setTimeout(resolve, 1500 * (attempt + 1)));
    }
  }
  const wanted = normalizeTitle(title);
  for (const row of data?.results || []) {
    if (normalizeTitle(row.collectionName) !== wanted) continue;
    const art = String(row.artworkUrl600 || '').replace(/\/600x600bb\.(?:jpg|png)$/i, '/1400x1400bb.jpg');
    if (!art || imageUrlProblem(art)) continue;
    if ((await imageState(art)) === 'ok') return art;
  }
  return null;
}

const res = await fetch(`${base}/rest/v1/podcasts?select=id,title,cover_url&limit=1000`, { headers: restHeaders });
if (!res.ok) throw new Error(`podcasts -> ${res.status} ${(await res.text()).slice(0, 160)}`);
const podcasts = await res.json();

const stateByUrl = new Map();
const dead = [];
for (const podcast of podcasts) {
  const url = (podcast.cover_url || '').trim();
  if (imageUrlProblem(url)) {
    dead.push(podcast);
    continue;
  }
  if (!stateByUrl.has(url)) stateByUrl.set(url, await imageState(url));
  if (stateByUrl.get(url) === 'broken') dead.push(podcast);
}

console.log(`${podcasts.length} podcast(s) checked, ${dead.length} with a dead cover URL.`);

let fixed = 0;
const unresolved = [];

for (const podcast of dead) {
  const next = await itunesArtwork(podcast.title);
  if (!next) {
    unresolved.push(podcast);
    console.log(`  unresolved: ${podcast.title} (${podcast.cover_url || 'empty'})`);
    continue;
  }
  if (!DRY) {
    const patch = await fetch(`${base}/rest/v1/podcasts?id=eq.${podcast.id}`, {
      method: 'PATCH',
      headers: { ...restHeaders, Prefer: 'return=minimal' },
      body: JSON.stringify({ cover_url: next }),
    });
    if (!patch.ok) throw new Error(`patch ${podcast.title} -> ${patch.status} ${(await patch.text()).slice(0, 160)}`);
  }
  fixed++;
  console.log(`  ${DRY ? '[dry] ' : ''}${podcast.title} -> ${next}`);
  await new Promise((resolve) => setTimeout(resolve, 800));
}

console.log(
  `\n${DRY ? 'Would replace' : 'Replaced'} ${fixed} cover URL(s); ${unresolved.length} still need a manual image.`
);
process.exitCode = unresolved.length ? 1 : 0;
