import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';
import vm from 'node:vm';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const loaderSource = fs.readFileSync(path.join(root, 'webapp', 'inkbay_loader.js'), 'utf8');

function createLoader() {
	const elements = new Map();
	for (const id of ['status-progress', 'inkbay-progress-label', 'inkbay-progress-bytes', 'inkbay-loader']) {
		elements.set(id, {
			value: 0,
			max: 100,
			textContent: '',
			removedAttributes: new Set(),
			classes: new Set(),
			removeAttribute(name) {
				this.removedAttributes.add(name);
			},
			classList: {
				add(name) {
					elements.get(id).classes.add(name);
				}
			}
		});
	}

	const window = {};
	const document = {
		getElementById(id) {
			return elements.get(id) || null;
		}
	};
	vm.runInNewContext(loaderSource, { window, document, Math, Number });

	return { loader: window.InkBayLoader, elements };
}

test('loading progress uses the real current and total values', () => {
	const { loader, elements } = createLoader();
	const progress = elements.get('status-progress');

	loader.updateProgress(4096, 8192);

	assert.equal(progress.value, 4096);
	assert.equal(progress.max, 8192);
	assert.equal(elements.get('inkbay-progress-label').textContent, 'Đang tải dữ liệu trò chơi - 50%');
	assert.equal(elements.get('inkbay-progress-bytes').textContent, '4.0 KB / 8.0 KB');
});

test('unknown totals keep the bar empty without inventing a percentage', () => {
	const { loader, elements } = createLoader();
	const progress = elements.get('status-progress');

	loader.updateProgress(0, 0);

	assert.equal(progress.value, 0);
	assert.equal(progress.max, 100);
	assert.equal(elements.get('inkbay-progress-label').textContent, 'Đang chuẩn bị dữ liệu trò chơi...');
	assert.equal(elements.get('inkbay-progress-bytes').textContent, '');
});

test('the loader reaches 100 percent only when startup completes', () => {
	const { loader, elements } = createLoader();
	const progress = elements.get('status-progress');

	assert.equal(progress.value, 0);
	loader.complete();

	assert.equal(progress.value, 100);
	assert.equal(progress.max, 100);
	assert.equal(elements.get('inkbay-progress-label').textContent, 'Đã tải xong InkBay - 100%');
	assert.equal(elements.get('inkbay-loader').classes.has('is-complete'), true);
});

test('the web patcher injects the loading screen once and copies the original image', () => {
	const outputDirectory = fs.mkdtempSync(path.join(os.tmpdir(), 'inkbay-loader-'));
	const imagePath = path.join(root, 'webapp', 'inkbay_loading.png');
	const imageHash = crypto.createHash('sha256').update(fs.readFileSync(imagePath)).digest('hex');
	const fixture = `<!DOCTYPE html>
<html><head></head><body>
<div id="status">
	<img id="status-splash" class="show-image--true fullsize--true use-filter--true" src="index.png" alt="">
	<progress id="status-progress"></progress>
	<div id="status-notice"></div>
</div>
<script src="index2.js"></script>
<script>
engine.startGame({
	'onProgress': function (current, total) {
		setStatusMode('progress');
		if (current > 0 && total > 0) {
			statusProgress.value = current;
			statusProgress.max = total;
			//SUMMER END
		} else {
			statusProgress.removeAttribute('value');
			statusProgress.removeAttribute('max');
		}
	},
}).then(() => {
	setStatusMode('hidden');
}, displayFailureNotice);
</script>
</body></html>`;

	try {
		fs.writeFileSync(path.join(outputDirectory, 'index.html'), fixture);
		const patcherPath = path.join(root, 'tools', 'pi_web_patch.mjs');
		execFileSync(process.execPath, [patcherPath, outputDirectory], { cwd: root });
		const patchedPath = path.join(outputDirectory, 'index.html');
		const patchedHtml = fs.readFileSync(patchedPath, 'utf8');

		assert.equal((patchedHtml.match(/id="inkbay-loader"/g) || []).length, 1);
		assert.equal((patchedHtml.match(/src="inkbay_loader\.js"/g) || []).length, 1);
		assert.match(patchedHtml, /window\.InkBayLoader\.updateProgress\(current, total\);/);
		assert.match(patchedHtml, /window\.InkBayLoader\.complete\(\);/);
		assert.equal(
			crypto.createHash('sha256').update(fs.readFileSync(path.join(outputDirectory, 'inkbay_loading.png'))).digest('hex'),
			imageHash
		);

		execFileSync(process.execPath, [patcherPath, outputDirectory], { cwd: root });
		const patchedAgain = fs.readFileSync(patchedPath, 'utf8');
		assert.equal((patchedAgain.match(/id="inkbay-loader"/g) || []).length, 1);
		assert.equal((patchedAgain.match(/window\.InkBayLoader\.updateProgress\(current, total\);/g) || []).length, 1);
	} finally {
		fs.rmSync(outputDirectory, { recursive: true, force: true });
	}
});
