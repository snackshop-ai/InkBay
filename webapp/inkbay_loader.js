(function () {
	const progress = document.getElementById('status-progress');
	const label = document.getElementById('inkbay-progress-label');
	const bytes = document.getElementById('inkbay-progress-bytes');
	const loader = document.getElementById('inkbay-loader');

	if (!progress || !label || !bytes || !loader) {
		throw new Error('InkBay loading screen markup is incomplete.');
	}

	function formatBytes(value) {
		const units = ['B', 'KB', 'MB', 'GB'];
		let amount = value;
		let unit = 0;
		while (amount >= 1024 && unit < units.length - 1) {
			amount /= 1024;
			unit += 1;
		}
		return `${amount.toFixed(unit === 0 ? 0 : 1)} ${units[unit]}`;
	}

	function updateProgress(current, total) {
		if (!Number.isFinite(current) || !Number.isFinite(total) || current < 0 || total <= 0) {
			progress.max = 100;
			progress.value = 0;
			label.textContent = 'Đang chuẩn bị dữ liệu trò chơi...';
			bytes.textContent = '';
			return;
		}

		const loaded = Math.min(current, total);
		const percentage = Math.floor((loaded / total) * 100);
		progress.max = total;
		progress.value = loaded;
		label.textContent = loaded >= total
			? 'Đang khởi chạy InkBay...'
			: `Đang tải dữ liệu trò chơi - ${percentage}%`;
		bytes.textContent = `${formatBytes(loaded)} / ${formatBytes(total)}`;
	}

	function complete() {
		progress.max = 100;
		progress.value = 100;
		label.textContent = 'Đã tải xong InkBay - 100%';
		bytes.textContent = 'Đang mở ứng dụng...';
		loader.classList.add('is-complete');
	}

	window.InkBayLoader = { updateProgress, complete };
}());
