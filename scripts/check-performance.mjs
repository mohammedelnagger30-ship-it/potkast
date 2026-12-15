import { existsSync, readdirSync, readFileSync, statSync } from 'node:fs';
import { join, resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { gzipSync } from 'node:zlib';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const dist = join(root, 'dist');

if (!existsSync(dist)) {
  console.error('FAIL: dist is missing. Run npm run build first.');
  process.exit(1);
}

const assetsDir = join(dist, 'assets');
const files = readdirSync(assetsDir).map((name) => {
  const path = join(assetsDir, name);
  const raw = readFileSync(path);
  return {
    name,
    rawBytes: statSync(path).size,
    gzipBytes: gzipSync(raw).length,
  };
});

const largestJs = files
  .filter((file) => file.name.endsWith('.js'))
  .sort((a, b) => b.gzipBytes - a.gzipBytes)[0];
const largestCss = files
  .filter((file) => file.name.endsWith('.css'))
  .sort((a, b) => b.gzipBytes - a.gzipBytes)[0];

const failures = [];
if (!largestJs) {
  failures.push('No JavaScript bundle found.');
} else if (largestJs.gzipBytes > 220 * 1024) {
  failures.push(`Largest JS bundle is ${largestJs.name} at ${largestJs.gzipBytes} bytes gzipped (limit: 220KB).`);
}
if (!largestCss) {
  failures.push('No CSS bundle found.');
} else if (largestCss.gzipBytes > 40 * 1024) {
  failures.push(`Largest CSS bundle is ${largestCss.name} at ${largestCss.gzipBytes} bytes gzipped (limit: 40KB).`);
}

const chartsBundle = files.find((file) => file.name.startsWith('charts-'));
if (chartsBundle) {
  failures.push(`Legacy charts bundle still ships: ${chartsBundle.name}.`);
}

for (const file of files.filter((candidate) => candidate.name.endsWith('.js'))) {
  const source = readFileSync(join(assetsDir, file.name), 'utf8');
  if (source.includes('recharts') || source.includes('Recharts')) {
    failures.push(`Recharts implementation remains in ${file.name}.`);
  }
}

console.log(`Largest JS: ${largestJs?.name || 'none'} — ${(largestJs?.gzipBytes / 1024).toFixed(1)}KB gzip`);
console.log(`Largest CSS: ${largestCss?.name || 'none'} — ${(largestCss?.gzipBytes / 1024).toFixed(1)}KB gzip`);

if (failures.length) {
  failures.forEach((failure) => console.error(`FAIL: ${failure}`));
  process.exit(1);
}

console.log('Performance bundle budgets passed.');
