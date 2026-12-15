import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import { loadEnv } from 'vite';

const dist = 'dist';
const env = loadEnv(process.env.NODE_ENV || 'production', process.cwd(), '');
const siteUrl = env.VITE_SITE_URL?.trim().replace(/\/+$/, '');

async function existingRobots() {
  try {
    return await readFile(join(dist, 'robots.txt'), 'utf8');
  } catch {
    return 'User-agent: *\nAllow: /\n';
  }
}

await mkdir(dist, { recursive: true });

if (!siteUrl) {
  // Absolute sitemap URLs require a known production origin. Without one,
  // keep the static robots file and let runtime metadata use the live origin.
  await writeFile(join(dist, 'robots.txt'), await existingRobots(), 'utf8');
  console.log('Web SEO: VITE_SITE_URL not set; skipped sitemap generation.');
  process.exit(0);
}

const today = new Date().toISOString().slice(0, 10);
const routes = ['/', '/podcasts', '/reels', '/hosts', '/auth', '/faq', '/privacy', '/terms'];
const urls = routes.map((path) => `  <url><loc>${siteUrl}${path}</loc><lastmod>${today}</lastmod></url>`).join('\n');
const sitemap = `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${urls}\n</urlset>\n`;
const robots = `${(await existingRobots()).trim()}\nSitemap: ${siteUrl}/sitemap.xml\n`;

await writeFile(join(dist, 'sitemap.xml'), sitemap, 'utf8');
await writeFile(join(dist, 'robots.txt'), robots, 'utf8');
console.log(`Web SEO: generated sitemap for ${siteUrl} — ${routes.length} public route(s).`);
