/**
 * Replaces the placeholder-only podcasts (zero episodes) with verified real
 * Arabic shows, then deletes the placeholder rows.
 *
 * Background: migration 20261120115000 padded every host to three shows with
 * generated titles, stock covers (picsum.photos) and a single reused Buzzsprout
 * mp3. Migration 20261129050000 removed those fake episodes, leaving 38 empty
 * shells. Five more empty rows are duplicate copies of shows that already have
 * episodes. This script adds real, RSS-backed shows in the same categories and
 * removes the shells.
 *
 * Usage:
 *   node scripts/replace-empty-podcasts.mjs --dry
 *   node scripts/replace-empty-podcasts.mjs
 *
 * Database writes use SUPABASE_SERVICE_ROLE_KEY from .env. Never expose it.
 */

import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';

const ROOT = process.cwd();
const ENV = Object.fromEntries(
  fs.readFileSync(path.join(ROOT, '.env'), 'utf8')
    .replace(/^\uFEFF/, '')
    .split(/\r?\n/)
    .filter((line) => line && !line.trim().startsWith('#'))
    .map((line) => {
      const i = line.indexOf('=');
      return [line.slice(0, i).trim(), line.slice(i + 1).trim()];
    })
);

const SUPABASE_URL = ENV.VITE_SUPABASE_URL;
const SERVICE_ROLE_KEY = ENV.SUPABASE_SERVICE_ROLE_KEY;
if (!SUPABASE_URL || !SERVICE_ROLE_KEY) {
  throw new Error('VITE_SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are required in .env');
}

const REST = `${SUPABASE_URL}/rest/v1`;
const DRY = process.argv.includes('--dry');
const UA = 'PotkastCatalog/1.0';
const MAX_EPISODES = 300;

const HEADERS = {
  apikey: SERVICE_ROLE_KEY,
  Authorization: `Bearer ${SERVICE_ROLE_KEY}`,
  'Content-Type': 'application/json',
};

/* ------------------------------------------------------------------ */
/* Curated replacements (every feed is re-verified before insertion)   */
/* ------------------------------------------------------------------ */

const SHOWS = [
  { category: 'التقنية', type: 'technology', title: 'بودكاست71', artist: 'بودكاست٧١', feed: 'https://anchor.fm/s/f037c65c/podcast/rss' },
  { category: 'التقنية', type: 'technology', title: 'ونسة برمجة', artist: 'أحمد السر', feed: 'https://anchor.fm/s/41cf371c/podcast/rss' },
  { category: 'التقنية', type: 'technology', title: 'ذكاء مش اصطناعي', artist: 'Amr Zaki', feed: 'https://media.podeo.co/rss/MTA3Mzk' },
  { category: 'التقنية', type: 'technology', title: 'M365.FM', artist: 'Mirko Peters', feed: 'https://www.spreaker.com/show/7393221/episodes/feed' },

  { category: 'الصحة النفسية', type: 'psychology', title: 'مساحة وعي', artist: 'Maha Habash', feed: 'https://www.spreaker.com/show/7351989/episodes/feed' },
  { category: 'الصحة النفسية', type: 'psychology', title: 'سعادة بودكاست', artist: 'عنب بودكاست', feed: 'https://www.spreaker.com/show/5441561/episodes/feed' },
  { category: 'الصحة النفسية', type: 'psychology', title: 'Awareness Moment - لحظة وعي', artist: 'Moo. Gad', feed: 'https://anchor.fm/s/1055d5704/podcast/rss' },

  { category: 'الصحة واللياقة', type: 'health', title: 'على البنش', artist: 'OTB على البنش', feed: 'https://anchor.fm/s/6604246c/podcast/rss' },
  { category: 'الصحة واللياقة', type: 'health', title: 'قهوة بدون سكر', artist: 'إسلام رجب', feed: 'https://anchor.fm/s/ab899eb8/podcast/rss' },
  { category: 'الصحة واللياقة', type: 'health', title: 'Iron and Carrots - حديد و جزر', artist: 'Ahmed Bayoumi', feed: 'https://rss.buzzsprout.com/1422961.rss' },
  { category: 'الصحة واللياقة', type: 'health', title: 'تغذية بالعربي', artist: 'د. عبدالمنان فاضل', feed: 'https://feeds.redcircle.com/0ea8d460-3337-4a45-a3ac-fef8d445d6ed' },

  { category: 'العلوم', type: 'scientific', title: 'Mstdfr | مستدفر', artist: 'Mstdfr Network', feed: 'https://media.podeo.co/rss/ODI5Mw' },
  { category: 'العلوم', type: 'scientific', title: 'معلومة عالسريع', artist: 'معلومة عالسريع', feed: 'https://www.spreaker.com/show/6736092/episodes/feed' },
  { category: 'العلوم', type: 'scientific', title: 'بين العلم والخرافة', artist: 'Bilal', feed: 'https://www.bilalphotos.com/Podcasts/feed.xml' },
  { category: 'العلوم', type: 'scientific', title: 'TEDTalks علوم و طب', artist: 'TED', feed: 'https://feeds.feedburner.com/ArabicPodcastScienceAndMedicine' },

  { category: 'القيادة', type: 'professional', title: 'نجاح', artist: 'مايك راسل', feed: 'https://anchor.fm/s/e72fa6d8/podcast/rss' },
  { category: 'القيادة', type: 'professional', title: 'في إدارة الذات والأسرة والأعمال', artist: 'عبد الخالق نتيج', feed: 'https://anchor.fm/s/2988788/podcast/rss' },
  { category: 'القيادة', type: 'professional', title: 'عالم وفن إدارة الأعمال', artist: 'عالم وفن إدارة الأعمال', feed: 'https://anchor.fm/s/380f8c7c/podcast/rss' },
  { category: 'القيادة', type: 'professional', title: 'إدارة بوست Edarapost', artist: 'Abdulaziz Ghaleb Abdan Al-Qadasi', feed: 'https://anchor.fm/s/806e7398/podcast/rss' },

  { category: 'المال والاستثمار', type: 'professional', title: 'النشرة المالية', artist: "Digital Ma'arefa", feed: 'https://rss.buzzsprout.com/1996788.rss' },
  { category: 'المال والاستثمار', type: 'professional', title: 'زاوية بودكاست', artist: 'Zawya Arabic', feed: 'https://anchor.fm/s/56a2a020/podcast/rss' },
  { category: 'المال والاستثمار', type: 'professional', title: 'CEO LEVEL', artist: 'Almal Newspaper', feed: 'https://rss.buzzsprout.com/2371263.rss' },
  { category: 'المال والاستثمار', type: 'professional', title: 'يوميات رائد أعمال', artist: 'Eslam Salah', feed: 'https://anchor.fm/s/4d070b64/podcast/rss' },

  { category: 'المسيرة المهنية', type: 'professional', title: 'النصيحة الإدارية', artist: 'هارفارد بزنس ريفيو العربية', feed: 'https://rss.buzzsprout.com/1929884.rss' },
  { category: 'المسيرة المهنية', type: 'professional', title: 'عيادة الشركات', artist: 'د. إيهاب مسلم', feed: 'https://pinecast.com/feed/ehabmes' },
  { category: 'المسيرة المهنية', type: 'professional', title: 'Coaching is Business', artist: 'Lubna Ahmed', feed: 'https://rss.buzzsprout.com/2063563.rss' },
  { category: 'المسيرة المهنية', type: 'professional', title: 'Arab Point Podcast', artist: 'Arab Point Podcast', feed: 'https://cloud.mave.digital/37350' },
  { category: 'المسيرة المهنية', type: 'professional', title: 'Reflections with Jad Ghosn', artist: 'Jad Ghosn', feed: 'https://anchor.fm/s/3f87ee68/podcast/rss' },
  { category: 'المسيرة المهنية', type: 'professional', title: 'ملوك الشغلانة', artist: 'TechKnowledge News', feed: 'https://anchor.fm/s/6c356f94/podcast/rss' },

  { category: 'ثقافة وأدب', type: 'cultural', title: 'Hiwar London | حوار لندن', artist: 'Al Hiwar Podcast', feed: 'https://www.omnycontent.com/d/playlist/97d02138-9489-40b0-a4fc-adf401691d22/0a50e622-a48e-4db1-a510-af6b0090b166/dfe9496f-cf95-467f-974f-af6b0090b179/podcast.rss' },
  { category: 'ثقافة وأدب', type: 'cultural', title: 'Fikr - فكر', artist: 'مركز رواسخ', feed: 'https://anchor.fm/s/dd159284/podcast/rss' },
  { category: 'ثقافة وأدب', type: 'cultural', title: 'صوتيات الحب ثقافة', artist: 'الحب ثقافة', feed: 'https://www.omnycontent.com/d/playlist/4854f6df-e2ed-4279-89ea-ab8d017263e0/57645a18-116e-4fb6-be35-ac1300f89645/e8264598-297f-432d-b453-ac1300fa4784/podcast.rss' },
  { category: 'ثقافة وأدب', type: 'cultural', title: 'كتب غيّرتنا', artist: 'Asharq Podcasts', feed: 'https://media.podeo.co/rss/MzA5ODg' },

  { category: 'روحاني / ديني', type: 'religious', title: 'تفسير الشيخ محمد متولي الشعراوي', artist: 'إسلام أون لاين islamonline', feed: 'https://www.spreaker.com/show/5811880/episodes/feed' },
  { category: 'روحاني / ديني', type: 'religious', title: 'دروس و خطب اهل السنه و الجماعه Sunnah', artist: 'عبد الله', feed: 'https://www.spreaker.com/show/3680696/episodes/feed' },
];

/* ------------------------------------------------------------------ */
/* Helpers                                                             */
/* ------------------------------------------------------------------ */

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

function sanitizeText(value = '') {
  // Feed descriptions regularly carry control bytes and broken emoji halves
  // (a lone UTF-16 surrogate). PostgREST rejects such a payload with
  // "Empty or invalid json", so strip them before any insert.
  return String(value)
    .replace(/[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]/g, '')
    .replace(/[\uD800-\uDBFF](?![\uDC00-\uDFFF])/g, '\uFFFD')
    .replace(/(?<![\uD800-\uDBFF])[\uDC00-\uDFFF]/g, '');
}

function decodeEntities(str = '') {
  return sanitizeText(
    str
      .replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, '$1')
      .replace(/&amp;/g, '&')
      .replace(/&lt;/g, '<')
      .replace(/&gt;/g, '>')
      .replace(/&quot;/g, '"')
      .replace(/&#39;|&apos;/g, "'")
      .replace(/&#(\d+);/g, (_, n) => String.fromCodePoint(Number(n)))
      .replace(/&#x([0-9a-f]+);/gi, (_, n) => String.fromCodePoint(parseInt(n, 16)))
  );
}

function stripHtml(html = '') {
  return decodeEntities(
    html.replace(/<br\s*\/?>/gi, '\n').replace(/<\/p>/gi, '\n').replace(/<[^>]+>/g, ' ')
  )
    .replace(/[ \t]+/g, ' ')
    .replace(/\n{2,}/g, '\n')
    .trim();
}

function tag(block = '', name) {
  const match = block.match(new RegExp(`<${name}(?:\\s[^>]*)?>([\\s\\S]*?)<\\/${name}>`, 'i'));
  return match ? stripHtml(match[1]) : '';
}

function attr(block = '', name, attribute) {
  const match = block.match(
    new RegExp(`<${name}\\b[^>]*\\b${attribute}\\s*=\\s*["']([^"']*)["']`, 'i')
  );
  return match ? decodeEntities(match[1]) : '';
}

function toSeconds(value = '') {
  const text = String(value).trim();
  if (!text) return 0;
  if (/^\d+$/.test(text)) return Number(text);
  const parts = text.split(':').map((part) => Number(part) || 0);
  if (parts.length === 3) return parts[0] * 3600 + parts[1] * 60 + parts[2];
  if (parts.length === 2) return parts[0] * 60 + parts[1];
  return 0;
}

function toIsoDate(value = '') {
  const time = Date.parse(value);
  return Number.isNaN(time) ? '' : new Date(time).toISOString();
}

function normalizeArabic(value = '') {
  return String(value)
    .toLowerCase()
    .replace(/[\u064B-\u0652\u0670\u0640]/g, '')
    .replace(/[أإآٱ]/g, 'ا')
    .replace(/ى/g, 'ي')
    .replace(/ة/g, 'ه')
    .replace(/ؤ/g, 'و')
    .replace(/ئ/g, 'ي')
    .replace(/[^\p{L}\p{N}]+/gu, ' ')
    .trim();
}

function tokens(value) {
  return new Set(normalizeArabic(value).split(' ').filter((token) => token.length > 1));
}

function jaccard(a, b) {
  const first = tokens(a);
  const second = tokens(b);
  if (!first.size || !second.size) return 0;
  let intersection = 0;
  for (const token of first) if (second.has(token)) intersection++;
  return intersection / (first.size + second.size - intersection);
}

function audioUrlFromItem(item) {
  const enclosures = [...item.matchAll(/<enclosure\b[^>]*>/gi)].map((match) => match[0]);
  const audio = enclosures.find((enclosure) => {
    const type = /\btype\s*=\s*["']([^"']*)["']/i.exec(enclosure)?.[1] || '';
    const url = /\burl\s*=\s*["']([^"']*)["']/i.exec(enclosure)?.[1] || '';
    return /^audio\//i.test(type) || /\.(mp3|m4a|aac|ogg|wav)(\?|$)/i.test(url);
  });
  let url = audio ? /\burl\s*=\s*["']([^"']*)["']/i.exec(audio)[1] : '';
  if (!url) url = attr(item, 'enclosure', 'url');
  return decodeEntities(url).replace(/&amp;/g, '&').trim();
}

function parseFeed(xml, fallbackTitle) {
  const channelMatch = xml.match(/<channel[^>]*>([\s\S]*?)<\/channel>/i);
  const channel = channelMatch ? channelMatch[1] : xml;
  const items = [...channel.matchAll(/<item(?:\s[^>]*)?>([\s\S]*?)<\/item>/gi)].map(
    (match) => match[1]
  );

  const episodes = [];
  const seen = new Set();
  for (const item of items) {
    const raw = audioUrlFromItem(item);
    if (!raw || !/^https?:\/\//i.test(raw)) continue;
    if (seen.has(raw)) continue;
    seen.add(raw);
    episodes.push({
      title: tag(item, 'title').slice(0, 300) || 'حلقة',
      description: (
        tag(item, 'content:encoded') ||
        tag(item, 'description') ||
        tag(item, 'itunes:summary')
      ).slice(0, 900),
      original_audio_url: raw,
      audio_url: raw.replace(/^http:\/\//i, 'https://'),
      duration_seconds: toSeconds(tag(item, 'itunes:duration')),
      published_at:
        toIsoDate(tag(item, 'pubDate')) || toIsoDate(tag(item, 'published')) || '',
    });
  }

  const imageBlock = channel.match(/<image[^>]*>([\s\S]*?)<\/image>/i);
  const image =
    attr(channel, 'itunes:image', 'href') || (imageBlock ? tag(imageBlock[1], 'url') : '');

  return {
    title: tag(channel, 'title') || fallbackTitle,
    description: (tag(channel, 'description') || tag(channel, 'itunes:summary')).slice(0, 900),
    image: image.replace(/^http:\/\//i, 'https://'),
    episodes: episodes
      .sort((a, b) => new Date(b.published_at || 0) - new Date(a.published_at || 0))
      .slice(0, MAX_EPISODES),
    totalItems: episodes.length,
  };
}

async function fetchText(url, timeout = 45000) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeout);
  try {
    const response = await fetch(url, {
      headers: {
        'User-Agent': UA,
        Accept: 'application/rss+xml,application/xml,text/xml,*/*',
      },
      signal: controller.signal,
      redirect: 'follow',
    });
    if (!response.ok) throw new Error(`HTTP ${response.status}`);
    return await response.text();
  } finally {
    clearTimeout(timer);
  }
}

async function checkAudio(url) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 25000);
  try {
    const response = await fetch(url, {
      headers: { 'User-Agent': UA, Range: 'bytes=0-2047' },
      signal: controller.signal,
      redirect: 'follow',
    });
    const ok = response.ok || response.status === 206;
    const type = response.headers.get('content-type') || '';
    try {
      await response.body?.cancel();
    } catch {
      /* ignore */
    }
    return { ok, status: response.status, type };
  } catch (error) {
    return { ok: false, status: 0, type: '', error: error.message };
  } finally {
    clearTimeout(timer);
  }
}

/* ------------------------------------------------------------------ */
/* REST helpers                                                        */
/* ------------------------------------------------------------------ */

async function rest(pathname, init = {}) {
  const response = await fetch(`${REST}${pathname}`, {
    ...init,
    headers: { ...HEADERS, ...(init.headers || {}) },
  });
  const body = await response.text();
  if (!response.ok) {
    throw new Error(`${init.method || 'GET'} ${pathname} → ${response.status}: ${body.slice(0, 400)}`);
  }
  return body ? JSON.parse(body) : null;
}

async function restAll(pathname) {
  const rows = [];
  for (let offset = 0; ; offset += 1000) {
    const separator = pathname.includes('?') ? '&' : '?';
    const page = await rest(`${pathname}${separator}offset=${offset}&limit=1000`);
    rows.push(...page);
    if (page.length < 1000) break;
  }
  return rows;
}

async function insertBatch(table, rows) {
  if (!rows.length) return [];
  return rest(`/${table}?select=id`, {
    method: 'POST',
    headers: { Prefer: 'return=representation' },
    body: JSON.stringify(rows),
  });
}

async function existingAudioUrls(urls) {
  const found = new Set();
  for (const url of urls) {
    const rows = await rest(`/episodes?select=audio_url&audio_url=eq.${encodeURIComponent(url)}`);
    for (const row of rows) found.add(row.audio_url);
  }
  return found;
}

async function deleteByIds(table, ids) {
  if (!ids.length) return;
  for (let offset = 0; offset < ids.length; offset += 50) {
    const batch = ids.slice(offset, offset + 50).join(',');
    await rest(`/${table}?id=in.(${batch})`, {
      method: 'DELETE',
      headers: { Prefer: 'return=minimal' },
    });
  }
}

/* ------------------------------------------------------------------ */
/* Placeholder detection                                               */
/* ------------------------------------------------------------------ */

async function findPlaceholderPodcasts() {
  const podcasts = await restAll('/podcasts?select=id,title,host_name,host_id,episodes_count&order=id.asc');
  const withEpisodes = podcasts.filter((podcast) => podcast.episodes_count > 0);
  const empty = podcasts.filter((podcast) => podcast.episodes_count === 0);

  const shells = [];
  for (const podcast of empty) {
    const title = (podcast.title || '').trim();
    const hostName = (podcast.host_name || '').trim();

    const synthetic = Boolean(hostName) && title.startsWith(`${hostName} | `);
    const duplicate = withEpisodes.some(
      (other) =>
        other.id !== podcast.id &&
        normalizeArabic(other.title) === normalizeArabic(title) &&
        normalizeArabic(title) !== ''
    );

    if (synthetic || duplicate) {
      shells.push({
        ...podcast,
        reason: duplicate ? 'duplicate' : 'synthetic',
      });
    }
  }
  return shells;
}

async function assertSafeToDelete(shells) {
  const ids = shells.map((shell) => shell.id);

  const favorites = await rest(
    `/favorites?select=podcast_id&podcast_id=in.(${ids.join(',')})`
  );
  if (favorites.length) {
    throw new Error(`${favorites.length} favorites reference the placeholder rows; aborting.`);
  }

  const episodes = await rest(
    `/episodes?select=id&podcast_id=in.(${ids.join(',')})`
  );
  if (episodes.length) {
    throw new Error(`${episodes.length} episodes still reference the placeholder rows; aborting.`);
  }
}

/* ------------------------------------------------------------------ */
/* Main                                                                */
/* ------------------------------------------------------------------ */

const categories = await rest('/categories?select=id,name_ar');
const categoryId = new Map();
for (const category of categories) {
  if (!categoryId.has(category.name_ar)) categoryId.set(category.name_ar, category.id);
}
const missingCategories = [...new Set(SHOWS.map((show) => show.category))].filter(
  (name) => !categoryId.has(name)
);
if (missingCategories.length) {
  throw new Error(`Unknown categories: ${missingCategories.join(', ')}`);
}

const hosts = await restAll('/hosts?select=id,slug,name_ar&order=id.asc');
const hostBySlug = new Map(hosts.map((host) => [host.slug, host]));
const hostByName = new Map();
for (const host of hosts) {
  const key = normalizeArabic(host.name_ar);
  if (key && !hostByName.has(key)) hostByName.set(key, host);
}

const existingPodcasts = await restAll(
  '/podcasts?select=id,title,host_id,host_name,category_id&order=id.asc'
);
const existingTitles = existingPodcasts.map((podcast) => podcast.title);

const shells = await findPlaceholderPodcasts();
await assertSafeToDelete(shells);
const shellByCategory = new Map();
for (const shell of shells) {
  shellByCategory.set(shell.reason, (shellByCategory.get(shell.reason) || 0) + 1);
}
console.log(
  `Placeholder rows detected: ${shells.length} ` +
    `(${shellByCategory.get('synthetic') || 0} synthetic, ${shellByCategory.get('duplicate') || 0} duplicate)`
);
if (shells.length !== 43) {
  throw new Error(
    `Expected 43 placeholder rows, found ${shells.length}. Refusing to continue until reviewed.`
  );
}

const report = [];
let addedHosts = 0;
let addedPodcasts = 0;
let addedEpisodes = 0;

for (const show of SHOWS) {
  process.stdout.write(`\n→ ${show.category} | ${show.title} … `);
  const result = { ...show, status: 'skipped' };

  try {
    const xml = await fetchText(show.feed);
    const parsed = parseFeed(xml, show.title);
    result.feed_title = parsed.title;
    result.feed_description = parsed.description;
    result.image = parsed.image;
    result.episodes = parsed.episodes.length;

    if (parsed.episodes.length < 8) {
      throw new Error(`only ${parsed.episodes.length} episodes`);
    }

    const titleClash = existingTitles.find((title) => jaccard(title, parsed.title) >= 0.8);
    if (titleClash) throw new Error(`duplicate title in DB: ${titleClash}`);

    const samples = [
      parsed.episodes[0],
      parsed.episodes[Math.floor(parsed.episodes.length / 2)],
      parsed.episodes[parsed.episodes.length - 1],
    ];
    let httpsFailures = 0;
    let audioOk = 0;
    for (const episode of samples) {
      const check = await checkAudio(episode.audio_url);
      if (check.ok) {
        audioOk++;
        continue;
      }
      if (/^http:\/\//i.test(episode.original_audio_url)) {
        const fallback = await checkAudio(episode.original_audio_url);
        if (fallback.ok) httpsFailures++;
      }
    }
    if (audioOk < 2) throw new Error('audio sample checks failed');
    if (httpsFailures > 0) throw new Error('audio is not playable over https');

    const displayTitle =
      jaccard(parsed.title, show.title) >= 0.3 ? parsed.title : show.title;
    const description = (parsed.description || '').slice(0, 900);
    const image = parsed.image || '';

    const knownAudio = await existingAudioUrls(samples.map((episode) => episode.audio_url));

    // A different spelling of a show that is already in the catalog would
    // otherwise leave a brand-new podcast with zero episodes behind.
    if (knownAudio.size > 0) {
      throw new Error('episodes already exist in the catalog under another show');
    }

    if (DRY) {
      result.status = 'ready';
      result.display_title = displayTitle;
      console.log(`ready — ${parsed.episodes.length} episodes`);
      report.push(result);
      await sleep(250);
      continue;
    }

    // Reuse an existing host when the presenter already exists.
    let host = hostByName.get(normalizeArabic(show.artist));
    if (!host) {
      const base = normalizeArabic(show.artist).replace(/\s+/g, '-').slice(0, 60) || 'show';
      let slug = base;
      if (hostBySlug.has(slug)) {
        const suffix = crypto.createHash('sha1').update(show.feed).digest('hex').slice(0, 6);
        slug = `${base}-${suffix}`;
      }
      const [inserted] = await insertBatch('hosts', [
        {
          name_ar: show.artist,
          slug,
          photo_url: image,
          cover_url: image,
          title_ar: '',
          specialty_ar: show.category,
          bio_ar: description.slice(0, 400),
          country: '',
          category_id: categoryId.get(show.category),
          is_verified: false,
          followers_count: 0,
          social_links: {},
        },
      ]);
      host = { id: inserted.id, slug, name_ar: show.artist };
      hostBySlug.set(slug, host);
      hostByName.set(normalizeArabic(show.artist), host);
      addedHosts++;
    }

    const [podcast] = await insertBatch('podcasts', [
      {
        title: displayTitle,
        description,
        host_name: host.name_ar,
        host_bio: description.slice(0, 300),
        host_id: host.id,
        category_id: categoryId.get(show.category),
        type: show.type,
        cover_url: image,
        audience_level: 'beginner',
        plays_count: 0,
        rating_avg: 0,
      },
    ]);
    addedPodcasts++;
    existingTitles.push(displayTitle);

    const rows = parsed.episodes.map((episode) => ({
      podcast_id: podcast.id,
      title: episode.title,
      description: episode.description,
      audio_url: episode.audio_url,
      duration_seconds: episode.duration_seconds,
      published_at: episode.published_at || new Date().toISOString(),
      image_url: image || null,
    }));

    // Small batches plus a per-row retry: one malformed feed item must not
    // cost the whole show.
    let insertedForPodcast = 0;
    for (let offset = 0; offset < rows.length; offset += 25) {
      const batch = rows.slice(offset, offset + 25);
      try {
        const inserted = await insertBatch('episodes', batch);
        insertedForPodcast += inserted.length;
      } catch (batchError) {
        for (const row of batch) {
          try {
            const inserted = await insertBatch('episodes', [row]);
            insertedForPodcast += inserted.length;
          } catch (rowError) {
            result.skipped_episodes = (result.skipped_episodes || 0) + 1;
            console.warn(`\n   episode skipped: ${rowError.message.slice(0, 140)}`);
          }
        }
      }
    }

    if (insertedForPodcast === 0) {
      await deleteByIds('podcasts', [podcast.id]);
      addedPodcasts--;
      existingTitles.pop();
      throw new Error('no episodes could be inserted');
    }

    addedEpisodes += insertedForPodcast;
    result.status = 'added';
    result.display_title = displayTitle;
    result.added_episodes = insertedForPodcast;
    console.log(`added — ${insertedForPodcast} episodes`);
  } catch (error) {
    result.error = error.message;
    console.log(`skipped — ${error.message}`);
  }

  report.push(result);
  await sleep(250);
}

if (!DRY) {
  if (addedPodcasts === 0) {
    throw new Error('No shows were imported; leaving placeholder rows untouched.');
  }
  console.log(`\nDeleting ${shells.length} placeholder rows …`);
  await deleteByIds('podcasts', shells.map((shell) => shell.id));
}

console.log('\n================ SUMMARY ================');
console.log(`hosts added:    ${addedHosts}`);
console.log(`podcasts added: ${addedPodcasts}`);
console.log(`episodes added: ${addedEpisodes}`);
console.log(`placeholders:   ${shells.length}${DRY ? ' (dry run — not deleted)' : ' deleted'}`);
for (const entry of report) {
  const mark = entry.status === 'added' ? '✓' : entry.status === 'ready' ? '·' : '✗';
  console.log(
    `  ${mark} ${entry.category} | ${entry.display_title || entry.title}` +
      (entry.added_episodes ? ` — ${entry.added_episodes} eps` : '') +
      (entry.skipped_episodes ? ` (${entry.skipped_episodes} skipped)` : '') +
      (entry.error ? ` — ${entry.error}` : '')
  );
}

const remaining = await rest('/podcasts?select=id&episodes_count=eq.0&limit=1000');
console.log(`podcasts still empty: ${remaining.length}`);
