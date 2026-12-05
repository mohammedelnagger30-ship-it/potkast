/**
 * Release guard: versions must agree everywhere, and the web bundle copied
 * into the Android assets must be exactly the bundle Vite produced.
 * Run before and after `npm run build && npx cap copy android`.
 */
import { createHash } from 'node:crypto';
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const errors = [];

function fail(message) {
  errors.push(message);
  console.error(`✗ ${message}`);
}

function pass(message) {
  console.log(`✓ ${message}`);
}

function read(relativePath) {
  const path = join(root, relativePath);
  if (!existsSync(path)) {
    fail(`Missing ${relativePath}`);
    return null;
  }
  return readFileSync(path, 'utf8');
}

function matchOne(text, pattern, label) {
  const match = pattern.exec(text || '');
  if (!match) {
    fail(`Could not read ${label}`);
    return null;
  }
  return match[1];
}

function compareVersions(a, b) {
  const parts = (value) => value.replace(/^v/i, '').split('.').map((part) => Number.parseInt(part, 10) || 0);
  const left = parts(a);
  const right = parts(b);
  for (let i = 0; i < Math.max(left.length, right.length); i += 1) {
    const diff = (left[i] || 0) - (right[i] || 0);
    if (diff !== 0) return diff > 0 ? 1 : -1;
  }
  return 0;
}

// Android versionCode is a monotonic release counter for this project, not a
// numeric rewrite of versionName. Keep the baseline when bumping versions.
const VERSION_CODE_BASELINE = { version: '1.10.2', code: 23 };

function checkVersionCode(version, code) {
  const relative = compareVersions(version, VERSION_CODE_BASELINE.version);
  if (relative === 0 && code === VERSION_CODE_BASELINE.code) return true;
  if (relative > 0 && code > VERSION_CODE_BASELINE.code) return true;
  return false;
}

function sha256File(path) {
  if (!existsSync(path)) {
    fail(`Referenced asset is missing: ${path.slice(root.length + 1)}`);
    return null;
  }
  return createHash('sha256').update(readFileSync(path)).digest('hex');
}

function assetRefs(html) {
  const refs = [];
  for (const match of html.matchAll(/(?:src|href)\s*=\s*(["'])([^"']*\/assets\/[^"']+)\1/g)) {
    refs.push(match[2].replace(/^\.?\//, '').split('?')[0]);
  }
  return refs;
}

function verifySupabaseHost(assetDirectory, label, expectedHost) {
  const directory = join(root, assetDirectory);
  if (!existsSync(directory)) {
    fail(`Missing ${assetDirectory}`);
    return;
  }

  const hosts = new Set();
  for (const file of readdirSync(directory).filter((name) => /\.m?js$/i.test(name))) {
    const text = readFileSync(join(directory, file), 'utf8');
    for (const match of text.matchAll(/https:\/\/([a-z0-9-]+\.supabase\.co)/gi)) {
      hosts.add(match[1].toLowerCase());
    }
  }

  if (expectedHost && hosts.size === 1 && hosts.has(expectedHost.toLowerCase())) {
    pass(`${label} uses the configured Supabase project: ${expectedHost}`);
  } else {
    fail(`${label} Supabase host mismatch: expected ${expectedHost || 'a configured host'}, found ${[...hosts].join(', ') || 'none'}`);
  }
}

const pkgText = read('package.json');
const appUpdateText = read('src/lib/appUpdate.ts');
const gradleText = read('android/app/build.gradle');
const supabaseText = read('src/lib/supabase.ts');
const distHtml = read('dist/index.html');
const nativeHtml = read('android/app/src/main/assets/public/index.html');

const packageVersion = pkgText ? matchOne(pkgText, /"version"\s*:\s*"([^"]+)"/, 'package.json version') : null;
const bundledVersion = appUpdateText
  ? matchOne(appUpdateText, /export\s+const\s+BUNDLED_VERSION\s*=\s*['"]([^'"]+)['"]/, 'BUNDLED_VERSION')
  : null;
const gradleVersion = gradleText
  ? matchOne(gradleText, /versionName\s+["']([^"']+)["']/, 'build.gradle versionName')
  : null;
const versionCodeRaw = gradleText ? matchOne(gradleText, /versionCode\s+(\d+)/, 'build.gradle versionCode') : null;
const versionCode = versionCodeRaw ? Number.parseInt(versionCodeRaw, 10) : NaN;
const supabaseHost = supabaseText
  ? matchOne(supabaseText, /const supabaseUrl[\s\S]*?\|\|\s*['"]https:\/\/([^/'"]+)['"]/, 'Supabase URL fallback')
  : null;

if (supabaseHost) {
  verifySupabaseHost('dist/assets', 'Web bundle', supabaseHost);
  verifySupabaseHost('android/app/src/main/assets/public/assets', 'Android bundle', supabaseHost);
}

if (packageVersion && bundledVersion && gradleVersion) {
  if (packageVersion === bundledVersion && bundledVersion === gradleVersion) {
    pass(`Versions agree: ${packageVersion}`);
  } else {
    fail(`Version mismatch: package.json=${packageVersion}, BUNDLED_VERSION=${bundledVersion}, versionName=${gradleVersion}`);
  }
}

if (!Number.isFinite(versionCode) || versionCode < 1) {
  fail(`Invalid versionCode: ${versionCodeRaw}`);
} else if (checkVersionCode(gradleVersion || packageVersion || '', versionCode)) {
  pass(`versionCode ${versionCode} is consistent with ${gradleVersion}`);
} else {
  fail(`versionCode ${versionCode} disagrees with version ${gradleVersion} (baseline: v${VERSION_CODE_BASELINE.version} = ${VERSION_CODE_BASELINE.code}; bump it for a new release)`);
}

const gitRef = process.env.GITHUB_REF || '';
if (gitRef.startsWith('refs/tags/')) {
  const tag = gitRef.slice('refs/tags/'.length);
  if (packageVersion && tag === `v${packageVersion}`) {
    pass(`Git tag matches release version: ${tag}`);
  } else {
    fail(`Git tag ${tag} does not match v${packageVersion}`);
  }
}

if (distHtml && nativeHtml) {
  const distRefs = assetRefs(distHtml);
  const nativeRefs = assetRefs(nativeHtml);
  if (distRefs.length === 0) {
    fail('dist/index.html has no hashed asset references — run npm run build');
  } else if (distRefs.join('\n') !== nativeRefs.join('\n')) {
    fail(
      'Android assets are out of sync with dist:\n'
      + `  dist:    ${distRefs.join(', ')}\n`
      + `  android: ${nativeRefs.join(', ')}\n`
      + '  Run: npm run build && npx cap copy android'
    );
  } else {
    let hashesMatch = true;
    for (const ref of distRefs) {
      const distHash = sha256File(join(root, 'dist', ref));
      const nativeHash = sha256File(join(root, 'android/app/src/main/assets/public', ref));
      if (distHash && nativeHash && distHash !== nativeHash) {
        fail(`Asset content differs between dist and Android assets: ${ref} (${distHash} vs ${nativeHash})`);
        hashesMatch = false;
      }
    }
    if (hashesMatch) pass(`Android assets match dist (${distRefs.length} hashed files)`);
  }
}

if (errors.length) {
  console.error(`\nRelease check failed with ${errors.length} problem(s).`);
  process.exitCode = 1;
} else {
  console.log('\nRelease check passed.');
}
