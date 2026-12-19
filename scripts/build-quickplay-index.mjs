/**
 * Build the instant-play index used by podcast cards.
 *
 * The index contains the newest playable episode of every podcast, so tapping
 * play never has to wait for a Supabase round trip. It is generated from the
 * real catalog, not from samples or invented data.
 *
 * Usage: node scripts/build-quickplay-index.mjs
 */
import fs from 'node:fs';
import path from 'node:path';

const ROOT = process.cwd();
const env = Object.fromEntries(
  fs.readFileSync(path.join(ROOT, '.env'), 'utf8')
    .split(/\r?\n/)
    .filter(Boolean)
    .map((line) => {
      const i = line.indexOf('=');
      return [line.slice(0, i).trim(), line.slice(i + 1).trim()];
    })
);

const rest = `${env.VITE_SUPABASE_URL}/rest/v1`;
const key = env.VITE_SUPABASE_ANON_KEY;
const headers = {
  apikey: key,
  Authorization: `Bearer ${key}`,
  Accept: 'application/json',
};
const PAGE = 500;
const fields = 'id,podcast_id,title,audio_url,duration_seconds';
const firstByPodcast = new Map();
let offset = 0;
let pages = 0;

while (true) {
  const url = `${rest}/episodes?select=${fields}&audio_url=not.is.null&order=published_at.desc&limit=${PAGE}&offset=${offset}`;
  const res = await fetch(url, { headers });
  if (!res.ok) throw new Error(`episodes ${offset}: HTTP ${res.status} ${await res.text()}`);
  const rows = await res.json();
  pages += 1;
  for (const row of rows) {
      if (!row.audio_url || !row.podcast_id) continue;
      const audioUrl = String(row.audio_url)
        .replace(/&amp;amp;/gi, '&')
        .replace(/&amp;/gi, '&')
        .replace(/&#38;/gi, '&')
        .replace(/&#x26;/gi, '&')
        .trim();
      if (!/^https?:\/\//i.test(audioUrl)) continue;
      // Same rule as src/lib/audioUrl.ts: mixed content is blocked on https,
      // so the shipped index must never keep a plain-http source.
      const secureAudioUrl = audioUrl.replace(/^http:\/\//i, 'https://');
    if (!firstByPodcast.has(row.podcast_id)) {
      firstByPodcast.set(row.podcast_id, {
        id: row.id,
        podcast_id: row.podcast_id,
        title: row.title,
          audio_url: secureAudioUrl,
        duration_seconds: row.duration_seconds,
      });
    }
  }
  if (rows.length < PAGE) break;
  offset += PAGE;
  if (pages > 200) throw new Error('Too many pages — aborting');
}

const publicDir = path.join(ROOT, 'public');
const outPath = path.join(publicDir, 'first-episodes.json');
fs.writeFileSync(outPath, JSON.stringify(Object.fromEntries(firstByPodcast)));

// Sharded index: the browser can fetch one small bucket (~1/16 of the full
// file) only when a podcast has no cached/warmed episode yet. The full file
// stays available for cache warmers and offline/legacy paths.
const buckets = new Map();
for (const [podcastId, row] of firstByPodcast) {
  const key = podcastId.replace(/[^0-9a-f]/gi, '').slice(0, 1).toLowerCase() || 'x';
  if (!buckets.has(key)) buckets.set(key, {});
  buckets.get(key)[podcastId] = row;
}
const shardsDir = path.join(publicDir, 'quickplay');
fs.mkdirSync(shardsDir, { recursive: true });
for (const [key, rows] of buckets) {
  fs.writeFileSync(path.join(shardsDir, `${key}.json`), JSON.stringify(rows));
}
console.log(`Wrote ${firstByPodcast.size} podcasts from ${pages} pages to public/first-episodes.json + ${buckets.size} shards`);
