import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const projectRoot = path.resolve(__dirname, '..');
const webBuildDir = path.join(projectRoot, 'build', 'web');
const swPath = path.join(webBuildDir, 'sw.js');

if (!fs.existsSync(swPath)) {
  console.error(`[BookSphere PWA] Error: ${swPath} not found. Run "flutter build web" first.`);
  process.exit(1);
}

let versionLabel = '1.0.1';
const versionJsonPath = path.join(webBuildDir, 'version.json');
if (fs.existsSync(versionJsonPath)) {
  try {
    const vJson = JSON.parse(fs.readFileSync(versionJsonPath, 'utf8'));
    versionLabel = `${vJson.version || '1.0.1'}+${vJson.build_number || '1'}`;
  } catch (_) {}
}

// Compute deterministic build hash across core shell files
const hash = crypto.createHash('sha256');
for (const rel of ['main.dart.js', 'flutter_bootstrap.js', 'flutter.js', 'index.html', 'manifest.json', 'version.json']) {
  const full = path.join(webBuildDir, rel);
  if (fs.existsSync(full)) {
    hash.update(fs.readFileSync(full));
  }
}
const shortHash = hash.digest('hex').slice(0, 10);
const swVersion = `${versionLabel}-${shortHash}`;

// Collect essential app-shell and static assets for precaching (skip heavy videos / debug symbols)
const precacheSet = new Set([
  './',
  './index.html',
  './manifest.json',
  './favicon.png',
  './flutter.js',
  './flutter_bootstrap.js',
  './main.dart.js',
  './version.json',
]);

function walk(dir) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const fullPath = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      walk(fullPath);
    } else {
      const rel = './' + path.relative(webBuildDir, fullPath).replace(/\\/g, '/');
      if (rel === './sw.js' || rel === './flutter_service_worker.js' || rel.endsWith('.symbols') || rel.endsWith('.map')) {
        continue;
      }
      if (rel.startsWith('./icons/')) {
        precacheSet.add(rel);
      } else if (
        rel === './canvaskit/canvaskit.js' ||
        rel === './canvaskit/canvaskit.wasm' ||
        rel === './canvaskit/chromium/canvaskit.js' ||
        rel === './canvaskit/chromium/canvaskit.wasm'
      ) {
        precacheSet.add(rel);
      } else if (rel.startsWith('./assets/')) {
        // Precache asset manifests, fonts, and essential lightweight brand images; defer large videos to runtime cache
        if (rel.endsWith('.mp4') || rel.includes('User(Login).png') || rel.includes('Collage(BTC).png')) {
          continue;
        }
        precacheSet.add(rel);
      }
    }
  }
}

walk(webBuildDir);

let swContent = fs.readFileSync(swPath, 'utf8');
swContent = swContent.replace('__BOOKSPHERE_SW_VERSION__', swVersion);
swContent = swContent.replace('__BOOKSPHERE_PRECACHE_URLS__', JSON.stringify(Array.from(precacheSet).sort(), null, 2));
fs.writeFileSync(swPath, swContent, 'utf8');

// Remove deprecated Flutter self-unregistering worker if generated
const legacySw = path.join(webBuildDir, 'flutter_service_worker.js');
if (fs.existsSync(legacySw)) {
  fs.unlinkSync(legacySw);
}

console.log(`[BookSphere PWA] Generated sw.js version ${swVersion} with ${precacheSet.size} precached assets.`);

