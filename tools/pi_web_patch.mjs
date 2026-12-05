// Injects the Pi SDK page-level integration into an exported web build.
// Usage: node tools/pi_web_patch.mjs [build/web]
import fs from 'node:fs';
import path from 'node:path';

const outDir = path.resolve(process.argv[2] || 'build/web');
const shellSrc = path.resolve('webapp/pi/pi_shell.js');
const htmlPath = path.join(outDir, 'index.html');
const jsDest = path.join(outDir, 'pi_shell.js');
const configDest = path.join(outDir, 'pi_config.js');

let html = fs.readFileSync(htmlPath, 'utf8');
fs.copyFileSync(shellSrc, jsDest);

const apiBaseUrl = (process.env.INKBAY_PI_API_BASE_URL || '/api/pi').trim();
if (apiBaseUrl.startsWith('//') || (!apiBaseUrl.startsWith('/') && !/^https:\/\//i.test(apiBaseUrl))) {
  throw new Error('INKBAY_PI_API_BASE_URL must be a relative path or an HTTPS URL.');
}
fs.writeFileSync(
  configDest,
  `window.INKBAY_PI_CONFIG = ${JSON.stringify({ apiBaseUrl, sandbox: true })};\n`,
  'utf8'
);

const configTag = '<script defer src="pi_config.js"></script>\n';
const shellTag = '<script defer src="pi_shell.js"></script>\n';
if (!html.includes('src="pi_config.js"')) {
  html = html.includes('</head>')
    ? html.replace('</head>', configTag + '</head>')
    : html + '\n' + configTag;
}
if (!html.includes('src="pi_shell.js"')) {
  html = html.includes('</head>')
    ? html.replace('</head>', shellTag + '</head>')
    : html + '\n' + shellTag;
}
fs.writeFileSync(htmlPath, html);
console.log('pi_web_patch: configured Pi Testnet client at', outDir);
