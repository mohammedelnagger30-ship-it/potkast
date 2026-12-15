/**
 * Give every host a real image.
 *
 * Policy:
 *   1. A licensed portrait (Wikimedia Commons) wins when we have one.
 *   2. Otherwise a host's own podcast cover is used — it is their show art,
 *      never a stranger's stock photo.
 *   3. Hosts with no podcast at all get a deterministic initials avatar shipped
 *      with the app (public/images/hosts/<id>.svg).
 *
 * Targets are hosts with an empty/placeholder photo, any host still pointing at
 * a stock portrait, and visible hosts whose photo is shared with a different
 * person.
 *
 * Usage: node scripts/fix-host-images.mjs [--dry]
 */
import fs from 'node:fs';
import path from 'node:path';
import { imageUrlProblem, isLocalImage, decodeImageEntities } from './lib/imageChecks.mjs';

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

const restHeaders = { apikey: key, Authorization: `Bearer ${key}`, 'Content-Type': 'application/json' };

/** Licensed portraits verified against their Wikipedia article. */
const LICENSED_PORTRAITS = {
  'ahmad-al-shugairi':
    'https://upload.wikimedia.org/wikipedia/commons/thumb/1/15/Ahmad_Al-Shukairy_2010.jpg/500px-Ahmad_Al-Shukairy_2010.jpg',
  'ibrahim-alfaqi': 'https://upload.wikimedia.org/wikipedia/ar/a/a0/Ibrahim_el_Fikiy.jpg',
  'mostafa-mahmoud':
    'https://thumb.wikimedia.org/wikipedia/commons/thumb/3/3b/%D9%85%D8%B5%D8%B7%D9%81%D9%8A_%D9%85%D8%AD%D9%85%D9%88%D8%AF.jpg/960px-%D9%85%D8%B5%D8%B7%D9%81%D9%8A_%D9%85%D8%AD%D9%85%D9%88%D8%AF.jpg',
  'mustafa-mahmoud':
    'https://thumb.wikimedia.org/wikipedia/commons/thumb/3/3b/%D9%85%D8%B5%D8%B7%D9%81%D9%8A_%D9%85%D8%AD%D9%85%D9%88%D8%AF.jpg/960px-%D9%85%D8%B5%D8%B7%D9%81%D9%8A_%D9%85%D8%AD%D9%85%D9%88%D8%AF.jpg',
  'tareq-al-suwaidan':
    'https://upload.wikimedia.org/wikipedia/commons/thumb/6/68/Tareq_Al_Suwaidan_2019.jpg/960px-Tareq_Al_Suwaidan_2019.jpg',
  'faisal-alqassem': 'https://upload.wikimedia.org/wikipedia/commons/7/7a/Faisal_al-Qasim.jpg',
  'محمد-حسين-يعقوب-rehlat-kholod': 'https://upload.wikimedia.org/wikipedia/commons/e/e1/Yaqob_Personal_Photo.jpg',
};

const HONORIFICS = ['د.', 'د', 'أ.', 'أ', 'م.', 'م', 'الدكتور', 'الدكتورة', 'الأستاذ', 'الأستاذة', 'الشيخ', 'المهندس'];

function initials(name) {
  const words = String(name || '')
    .split(/\s+/)
    .map((word) => word.replace(/[^\p{L}\p{N}]/gu, ''))
    .filter(Boolean)
    .filter((word) => !HONORIFICS.includes(word));
  if (!words.length) return '؟';
  if (words.length === 1) return [...words[0]].slice(0, 2).join('');
  return [...words[0]][0] + [...words[1]][0];
}

function hue(seed) {
  let hash = 0;
  for (const char of String(seed)) hash = (hash * 31 + char.codePointAt(0)) % 360;
  return hash;
}

function escapeXml(value) {
  return String(value).replace(/[&<>"']/g, (char) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&apos;' })[char]);
}

function avatarSvg(host) {
  const h = hue(host.slug || host.name_ar || host.id);
  const h2 = (h + 42) % 360;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512" role="img" aria-label="${escapeXml(host.name_ar)}">
  <defs>
    <linearGradient id="g" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="hsl(${h}, 58%, 42%)"/>
      <stop offset="1" stop-color="hsl(${h2}, 62%, 28%)"/>
    </linearGradient>
  </defs>
  <rect width="512" height="512" fill="url(#g)"/>
  <circle cx="256" cy="256" r="214" fill="rgba(255,255,255,0.08)"/>
  <text x="256" y="256" fill="#ffffff" font-family="Tajawal, Cairo, system-ui, sans-serif" font-size="196" font-weight="700" text-anchor="middle" dominant-baseline="central">${escapeXml(initials(host.name_ar))}</text>
</svg>
`;
}

const UA = 'Mozilla/5.0 (compatible; SadaImageFix/1.0)';

/** ok = serves the image, blocked = hotlink-protected (leave alone), broken = dead. */
async function imageState(url) {
  if (isLocalImage(url)) return 'ok';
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

const stateCache = new Map();

async function verify(url) {
  if (!stateCache.has(url)) stateCache.set(url, await imageState(url));
  return stateCache.get(url) === 'ok';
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

const [hosts, podcasts] = await Promise.all([
  fetch(`${base}/rest/v1/hosts?select=id,name_ar,slug,photo_url,cover_url&limit=1000`, { headers: restHeaders }).then((res) => {
    if (!res.ok) throw new Error(`hosts -> ${res.status}`);
    return res.json();
  }),
  fetch(
    `${base}/rest/v1/podcasts?select=id,title,host_id,cover_url,episodes_count,created_at&limit=1000`,
    { headers: restHeaders }
  ).then((res) => {
    if (!res.ok) throw new Error(`podcasts -> ${res.status}`);
    return res.json();
  }),
]);

const photoCounts = new Map();
for (const host of hosts) {
  const key = (host.photo_url || '').trim();
  if (key) photoCounts.set(key, (photoCounts.get(key) || 0) + 1);
}

const coversByHost = new Map();
for (const podcast of podcasts) {
  if (!podcast.host_id) continue;
  const list = coversByHost.get(podcast.host_id) || [];
  list.push(podcast);
  coversByHost.set(podcast.host_id, list);
}
for (const list of coversByHost.values()) {
  list.sort((a, b) => (b.episodes_count || 0) - (a.episodes_count || 0));
}

const visible = new Set(podcasts.filter((podcast) => (podcast.episodes_count || 0) > 0).map((podcast) => podcast.host_id));

const candidates = hosts.map((host) => {
  const photo = (host.photo_url || '').trim();
  if (imageUrlProblem(photo)) return { host, reason: 'invalid' };
  // Stock portraits show a stranger, so they never belong on a host profile.
  if (/unsplash\.com/i.test(photo)) return { host, reason: 'stock' };
  if (visible.has(host.id) && photoCounts.get(photo) > 1) return { host, reason: 'shared' };
  return { host, reason: 'check' };
});

const toCheck = candidates.filter((entry) => entry.reason === 'check');
const states = await mapPool(toCheck, 8, (entry) => imageState((entry.host.photo_url || '').trim()));
const targets = candidates.filter((entry) => entry.reason !== 'check').map((entry) => entry.host);
for (let index = 0; index < toCheck.length; index++) {
  if (states[index] === 'broken') targets.push(toCheck[index].host);
}

const avatarDir = path.resolve('public/images/hosts');
const changed = [];
const skipped = [];
const finalPhoto = new Map();

for (const host of targets) {
  const current = (host.photo_url || '').trim();
  let next = '';
  let source = '';

  const portrait = LICENSED_PORTRAITS[host.slug];
  if (portrait && !imageUrlProblem(portrait) && (await verify(portrait))) {
    next = portrait;
    source = 'licensed-portrait';
  }

  if (!next) {
    for (const podcast of coversByHost.get(host.id) || []) {
      const cover = decodeImageEntities(podcast.cover_url);
      if (imageUrlProblem(cover)) continue;
      if (await verify(cover)) {
        next = cover;
        source = 'podcast-cover';
        break;
      }
    }
  }

  if (!next) {
    const file = path.join(avatarDir, `${host.id}.svg`);
    const localPath = `/images/hosts/${host.id}.svg`;
    if (!DRY) {
      fs.mkdirSync(avatarDir, { recursive: true });
      fs.writeFileSync(file, avatarSvg(host), 'utf8');
    }
    next = localPath;
    source = 'initials-avatar';
  }

  finalPhoto.set(host.id, next);
  if (next === current) {
    skipped.push(host);
    continue;
  }
  if (!DRY) {
    const res = await fetch(`${base}/rest/v1/hosts?id=eq.${host.id}`, {
      method: 'PATCH',
      headers: { ...restHeaders, Prefer: 'return=minimal' },
      body: JSON.stringify({ photo_url: next }),
    });
    if (!res.ok) throw new Error(`patch ${host.name_ar} -> ${res.status} ${(await res.text()).slice(0, 160)}`);
  }
  changed.push({ name: host.name_ar, source, previous: current || '(empty)', next });
  console.log(`${DRY ? '[dry] ' : ''}${host.name_ar.padEnd(28)} ${source.padEnd(17)} -> ${next}`);
}

// Hero covers rot as well (Telegram CDN tokens, empty seed rows, picsum). Give
// each one real artwork: the show's cover, then the host portrait, then avatar.
const coverCandidates = hosts.map((host) => {
  const cover = (host.cover_url || '').trim();
  if (imageUrlProblem(cover) || /unsplash\.com/i.test(cover)) return { host, reason: 'invalid' };
  return { host, reason: 'check' };
});
const coversToCheck = coverCandidates.filter((entry) => entry.reason === 'check');
const coverStates = await mapPool(coversToCheck, 8, (entry) => imageState((entry.host.cover_url || '').trim()));
const coverTargets = coverCandidates.filter((entry) => entry.reason !== 'check').map((entry) => entry.host);
for (let index = 0; index < coversToCheck.length; index++) {
  if (coverStates[index] === 'broken') coverTargets.push(coversToCheck[index].host);
}

const coverChanged = [];
for (const host of coverTargets) {
  const current = (host.cover_url || '').trim();
  let next = '';
  let source = '';

  for (const podcast of coversByHost.get(host.id) || []) {
    const cover = decodeImageEntities(podcast.cover_url);
    if (imageUrlProblem(cover)) continue;
    if (await verify(cover)) {
      next = cover;
      source = 'podcast-cover';
      break;
    }
  }

  if (!next) {
    const photo = finalPhoto.get(host.id) || (host.photo_url || '').trim();
    if (!imageUrlProblem(photo) && (await verify(photo))) {
      next = photo;
      source = 'host-portrait';
    }
  }

  if (!next) {
    const file = path.join(avatarDir, `${host.id}.svg`);
    const localPath = `/images/hosts/${host.id}.svg`;
    if (!DRY) {
      fs.mkdirSync(avatarDir, { recursive: true });
      fs.writeFileSync(file, avatarSvg(host), 'utf8');
    }
    next = localPath;
    source = 'initials-avatar';
  }

  if (next === current) continue;
  if (!DRY) {
    const res = await fetch(`${base}/rest/v1/hosts?id=eq.${host.id}`, {
      method: 'PATCH',
      headers: { ...restHeaders, Prefer: 'return=minimal' },
      body: JSON.stringify({ cover_url: next }),
    });
    if (!res.ok) throw new Error(`cover patch ${host.name_ar} -> ${res.status} ${(await res.text()).slice(0, 160)}`);
  }
  coverChanged.push({ name: host.name_ar, source, previous: current || '(empty)', next });
  console.log(`${DRY ? '[dry] ' : ''}${host.name_ar.padEnd(28)} cover:${source.padEnd(13)} -> ${next}`);
}

console.log(
  `\n${DRY ? 'Would update' : 'Updated'} ${changed.length} photo(s) and ${coverChanged.length} cover(s); ${skipped.length} photos already correct; ${targets.length} photos / ${coverTargets.length} covers targeted.`
);
