import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';

const root = path.resolve(process.argv[2] || 'build/web');

function findFile(name) {
  const matches = [];
  function walk(directory) {
    for (const entry of fs.readdirSync(directory, { withFileTypes: true })) {
      const fullPath = path.join(directory, entry.name);
      if (entry.isDirectory()) walk(fullPath);
      else if (entry.name === name) matches.push(fullPath);
    }
  }
  walk(root);
  return matches[0];
}

const htmlPath = findFile('index.html');
const pckPath = findFile('index.pck');
const manifestPath = findFile('index.wasm.parts.json');
if (!htmlPath || !pckPath || !manifestPath) {
  throw new Error(`Web export is incomplete: index.html=${Boolean(htmlPath)} index.pck=${Boolean(pckPath)} manifest=${Boolean(manifestPath)} root=${root}`);
}

const manifest = JSON.parse(fs.readFileSync(manifestPath, 'utf8'));
const partCount = Number(manifest.parts);
if (!Number.isInteger(partCount) || partCount < 1) {
  throw new Error('WASM part manifest is invalid');
}
for (let part = 1; part <= partCount; part += 1) {
  if (!findFile(`index.wasm.part${part}`)) {
    throw new Error(`Missing WASM part ${part}`);
  }
}

const pck = fs.readFileSync(pckPath);

const sourceMarkers = [
  ['scripts/presentation/device_profile.gd', 'profile_changed'],
  ['scripts/presentation/presentation_router.gd', 'presentation_profile'],
  ['scripts/presentation/mobile_shell.gd', 'const HEIGHT'],
  ['scripts/app.gd', 'presentation_profile'],
  ['webapp/pi/pi_shell.js', 'ui-device-profile']
];
const missing = sourceMarkers
  .filter(([file, marker]) => {
    const fullPath = path.resolve(file);
    return !fs.existsSync(fullPath) || !fs.readFileSync(fullPath, 'utf8').includes(marker);
  })
  .map(([file]) => file);
if (missing.length > 0) {
  throw new Error(`Presentation source markers are missing: ${missing.join(', ')}`);
}

const html = fs.readFileSync(htmlPath, 'utf8');
for (const requiredFile of ['inkbay_loader.css', 'inkbay_loader.js', 'inkbay_loading.png']) {
  if (!findFile(requiredFile)) {
    throw new Error(`Web export is missing ${requiredFile}`);
  }
}

for (const requiredHtml of [
  'pi_config.js',
  'pi_shell.js',
  'inkbay_loader.css',
  'inkbay_loader.js',
  'inkbay_loading.png',
  'id="inkbay-loader"',
  'window.InkBayLoader.updateProgress(current, total);',
  'window.InkBayLoader.complete();'
]) {
  if (!html.includes(requiredHtml)) {
    throw new Error(`Patched HTML is missing ${requiredHtml}`);
  }
}

console.log(`WEB_EXPORT_VERIFY ok html=${htmlPath} pck=${pckPath}`);
console.log(`PCK_SHA256=${crypto.createHash('sha256').update(pck).digest('hex')}`);
