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
if (!htmlPath || !pckPath) {
  throw new Error(`Web export is incomplete: index.html=${Boolean(htmlPath)} index.pck=${Boolean(pckPath)} root=${root}`);
}

const pck = fs.readFileSync(pckPath);
const text = pck.toString('latin1');
const requiredMarkers = [
  'presentation_profile',
  'presentation_route',
  'ui-device-profile',
  'DeviceProfile',
  'MobileShell'
];
const missing = requiredMarkers.filter((marker) => !text.includes(marker));
if (missing.length > 0) {
  throw new Error(`PCK is stale or incomplete; missing markers: ${missing.join(', ')}`);
}

const html = fs.readFileSync(htmlPath, 'utf8');
for (const requiredHtml of ['pi_config.js', 'pi_shell.js']) {
  if (!html.includes(requiredHtml)) {
    throw new Error(`Patched HTML is missing ${requiredHtml}`);
  }
}

console.log(`WEB_EXPORT_VERIFY ok html=${htmlPath} pck=${pckPath}`);
console.log(`PCK_SHA256=${crypto.createHash('sha256').update(pck).digest('hex')}`);
