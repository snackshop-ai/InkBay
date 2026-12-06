// Injects the Pi SDK page-level integration into an exported web build.
// Usage: node tools/pi_web_patch.mjs [build/web]
import fs from 'node:fs';
import path from 'node:path';

const outDir = path.resolve(process.argv[2] || 'build/web');
const shellSrc = path.resolve('webapp/pi/pi_shell.js');
const loaderCssSrc = path.resolve('webapp/inkbay_loader.css');
const loaderJsSrc = path.resolve('webapp/inkbay_loader.js');
const loaderImageSrc = path.resolve('webapp/inkbay_loading.png');
const htmlPath = path.join(outDir, 'index.html');
const jsDest = path.join(outDir, 'pi_shell.js');
const configDest = path.join(outDir, 'pi_config.js');

let html = fs.readFileSync(htmlPath, 'utf8');
fs.copyFileSync(shellSrc, jsDest);
fs.copyFileSync(loaderCssSrc, path.join(outDir, 'inkbay_loader.css'));
fs.copyFileSync(loaderJsSrc, path.join(outDir, 'inkbay_loader.js'));
fs.copyFileSync(loaderImageSrc, path.join(outDir, 'inkbay_loading.png'));

const apiBaseUrl = (process.env.INKBAY_PI_API_BASE_URL || '/api/pi').trim();
if (apiBaseUrl.startsWith('//') || (!apiBaseUrl.startsWith('/') && !/^https:\/\//i.test(apiBaseUrl))) {
  throw new Error('INKBAY_PI_API_BASE_URL must be a relative path or an HTTPS URL.');
}
fs.writeFileSync(
  configDest,
  `window.INKBAY_PI_CONFIG = ${JSON.stringify({ apiBaseUrl, sandbox: true })};\n`,
  'utf8'
);

function injectHeadTag(tag, marker) {
  if (html.includes(marker)) {
    return;
  }
  if (!html.includes('</head>')) {
    throw new Error(`Could not inject ${marker}: exported HTML has no </head> tag.`);
  }
  html = html.replace('</head>', `${tag}</head>`);
}

const loaderMarkup = `<div id="inkbay-loader" role="status" aria-live="polite" aria-label="InkBay is loading">
				<img id="inkbay-loader-backdrop" src="inkbay_loading.png" alt="" aria-hidden="true">
				<div id="inkbay-loader-poster">
					<img id="inkbay-loader-art" src="inkbay_loading.png" alt="" aria-hidden="true">
					<div id="inkbay-loader-shade" aria-hidden="true"></div>
					<div class="inkbay-loader-meter">
						<div class="inkbay-meter-row">
							<div class="inkbay-meter-seal" aria-hidden="true">
								<svg viewBox="0 0 48 48" focusable="false">
									<circle cx="24" cy="24" r="21" />
									<path d="M24 10v22m-8-13h16m-16 0c0 11 3 16 8 16s8-5 8-16M13 30l-5 5 7 1m20-6 5 5-7 1" />
									<path d="m27 9 5-5 5 5-8 9-5 2 2-5z" />
								</svg>
							</div>
							<div class="inkbay-meter-shell">
								<progress id="status-progress" max="100" value="0" aria-label="InkBay loading progress"></progress>
							</div>
							<div class="inkbay-meter-spark" aria-hidden="true">
								<svg viewBox="0 0 32 32" focusable="false">
									<path d="M16 1c2 9 5 12 15 15-10 2-13 5-15 15C14 21 11 18 1 16 11 14 14 11 16 1Z" />
								</svg>
							</div>
						</div>
						<div class="inkbay-loader-copy">
							<span id="inkbay-progress-label">Đang chuẩn bị dữ liệu trò chơi...</span>
							<span id="inkbay-progress-bytes"></span>
						</div>
					</div>
				</div>
			</div>`;

const statusElementsPattern = /<img id="status-splash"[^>]*>\s*<progress id="status-progress"><\/progress>/;
if (!html.includes('id="inkbay-loader"')) {
  if (!statusElementsPattern.test(html)) {
    throw new Error('Could not replace the default Godot splash and progress elements.');
  }
  html = html.replace(statusElementsPattern, loaderMarkup);
}

injectHeadTag(
  '<link rel="preload" as="image" href="inkbay_loading.png">\n\t\t',
  'rel="preload" as="image" href="inkbay_loading.png"'
);
injectHeadTag(
  '<link rel="stylesheet" href="inkbay_loader.css">\n\t\t',
  'href="inkbay_loader.css"'
);

const configTag = '<script defer src="pi_config.js"></script>\n';
const shellTag = '<script defer src="pi_shell.js"></script>\n';
injectHeadTag(configTag, 'src="pi_config.js"');
injectHeadTag(shellTag, 'src="pi_shell.js"');

if (!html.includes('src="inkbay_loader.js"')) {
  const engineScriptPattern = /<script src="index(?:2)?\.js[^"]*"><\/script>/;
  if (!engineScriptPattern.test(html)) {
    throw new Error('Could not locate the Godot engine script to load the InkBay progress helper.');
  }
  html = html.replace(
    engineScriptPattern,
    (engineScript) => `${engineScript}\n\t\t<script src="inkbay_loader.js"></script>`
  );
}

if (!html.includes('window.InkBayLoader.updateProgress(current, total);')) {
  const progressCallbackPattern = /'onProgress': function \(current, total\) \{\s*(?:setStatusMode\('progress'\);\s*)?if \(current > 0 && total > 0\) \{\s*statusProgress\.value = current;\s*statusProgress\.max = total;\s*(?:\/\/SUMMER END\s*)?\} else \{\s*statusProgress\.removeAttribute\('value'\);\s*statusProgress\.removeAttribute\('max'\);\s*\}\s*\},/;
  if (!progressCallbackPattern.test(html)) {
    throw new Error('Could not locate the Godot onProgress callback for the InkBay loader.');
  }
  html = html.replace(
    progressCallbackPattern,
    `'onProgress': function (current, total) {
\t\t\t\tsetStatusMode('progress');
\t\t\t\twindow.InkBayLoader.updateProgress(current, total);
\t\t\t},`
  );
}

if (!html.includes('window.InkBayLoader.complete();')) {
  const startCompletePattern = /\}\)\.then\(\(\) => \{\s*setStatusMode\('hidden'\);\s*\}, displayFailureNotice\);/;
  if (!startCompletePattern.test(html)) {
    throw new Error('Could not locate the Godot startup completion handler for the InkBay loader.');
  }
  html = html.replace(
    startCompletePattern,
    `}).then(() => {
\t\t\twindow.InkBayLoader.complete();
\t\t\tsetTimeout(() => setStatusMode('hidden'), 420);
\t\t}, displayFailureNotice);`
  );
}

fs.writeFileSync(htmlPath, html);
console.log('pi_web_patch: configured Pi Testnet client and InkBay loading screen at', outDir);
