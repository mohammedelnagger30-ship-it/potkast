import fs from 'node:fs';
import path from 'node:path';

const ROOT = process.cwd();
const env = Object.fromEntries(
  fs.readFileSync(path.join(ROOT, '.env'), 'utf8')
    .split(/\r?\n/)
    .filter(Boolean)
    .map((line) => {
      const index = line.indexOf('=');
      return index > 0 ? [line.slice(0, index).trim(), line.slice(index + 1).trim()] : null;
    })
    .filter(Boolean)
);

const headers = {
  apikey: env.VITE_SUPABASE_ANON_KEY,
  Authorization: `Bearer ${env.VITE_SUPABASE_ANON_KEY}`,
};

function escapeXml(value) {
  return value.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
}

function splitTitle(value) {
  const words = value.trim().split(/\s+/);
  if (words.length <= 4) return [value];
  const middle = Math.ceil(words.length / 2);
  return [words.slice(0, middle).join(' '), words.slice(middle).join(' ')];
}

const response = await fetch(`${env.VITE_SUPABASE_URL}/rest/v1/podcasts?select=id,title,cover_url&limit=1000`, { headers });
if (!response.ok) throw new Error(`podcasts HTTP ${response.status}`);
const podcasts = await response.json();
const outDir = path.join(ROOT, 'public', 'podcast-artwork');
fs.mkdirSync(outDir, { recursive: true });

let generated = 0;
for (const podcast of podcasts) {
  if (!/(unsplash|picsum)/i.test(podcast.cover_url || '')) continue;
  const lines = splitTitle(podcast.title || 'بودكاست')
    .map((line) => escapeXml(line).slice(0, 28));
  const hash = [...podcast.id].reduce((sum, char) => sum + char.charCodeAt(0), 0);
  const palettes = [
    ['#0F766E', '#064E3B', '#CCFBF1'],
    ['#1D4ED8', '#172554', '#DBEAFE'],
    ['#7C3AED', '#4C1D95', '#EDE9FE'],
    ['#C2410C', '#7C2D12', '#FFEDD5'],
    ['#BE123C', '#881337', '#FFE4E6'],
  ];
  const [start, end, accent] = palettes[hash % palettes.length];
  const y = lines.length === 1 ? 162 : 140;
  const text = lines.map((line, index) =>
    `<text x="200" y="${y + index * 42}" text-anchor="middle" font-family="Arial,Tahoma" font-size="${lines.length === 1 ? 28 : 24}" font-weight="700" fill="#FFFFFF">${line}</text>`
  ).join('');
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="400" height="400" viewBox="0 0 400 400">
  <defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop stop-color="${start}"/><stop offset="1" stop-color="${end}"/></linearGradient></defs>
  <rect width="400" height="400" rx="48" fill="url(#g)"/>
  <circle cx="325" cy="74" r="58" fill="${accent}" opacity=".18"/>
  <circle cx="72" cy="338" r="86" fill="${accent}" opacity=".12"/>
  <rect x="42" y="52" width="316" height="296" rx="28" fill="none" stroke="${accent}" stroke-width="3" opacity=".35"/>
  ${text}
  <rect x="154" y="302" width="92" height="8" rx="4" fill="${accent}" opacity=".9"/>
</svg>`;
  fs.writeFileSync(path.join(outDir, `${podcast.id}.svg`), svg, 'utf8');
  generated += 1;
}

console.log(`Generated ${generated} unique podcast artworks.`);
