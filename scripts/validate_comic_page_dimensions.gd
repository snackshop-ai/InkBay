class_name ValidateComicPageDimensions
extends RefCounted

## Kiểm tra chuẩn ảnh trang COMIC (rộng/cao/tỷ lệ/định dạng/dung lượng) với thông điệp en + vi.
## Không đọc/ghi trạng thái, không phát sinh INK.

const COMIC_ENGINE = preload("res://scripts/comic_engine.gd")
const COMIC_TYPES = preload("res://scripts/comic_types.gd")


static func validate_page(image: Dictionary, code: String = "en") -> Dictionary:
	var row: Dictionary = COMIC_ENGINE.validate_image(image)
	var width := int(row.get("width", 0))
	var height := int(row.get("height", 0))
	var size_kb := float(row.get("size_kb", 0.0))
	var format := str(row.get("format", ""))
	var ratio := float(row.get("ratio", 0.0))
	var spec: Dictionary = COMIC_TYPES.SPEC
	var problems: Array = []
	if not bool(row.get("ok_width", true)):
		problems.append(WriteChapterStrings.t(code, "rộng %dpx dưới mức tối thiểu %dpx (khuyến nghị %dpx)") % [width, int(spec.get("min_width", 800)), int(spec.get("target_width", 1080))])
	if not bool(row.get("ok_height", true)):
		problems.append(WriteChapterStrings.t(code, "cao %dpx dưới mức tối thiểu %dpx") % [height, int(spec.get("min_height", 1000))])
	if not bool(row.get("ok_ratio", true)):
		problems.append(WriteChapterStrings.t(code, "tỷ lệ rộng/cao %.2f ngoài khoảng %.2f–%.2f") % [ratio, float(spec.get("ratio_min", 0.4)), float(spec.get("ratio_max", 1.6))])
	if not bool(row.get("ok_format", true)):
		var formats: Array = spec.get("formats", COMIC_TYPES.SPEC_FORMATS)
		problems.append(WriteChapterStrings.t(code, "định dạng %s không nằm trong %s") % [format if not format.is_empty() else WriteChapterStrings.t(code, "trống"), " / ".join(PackedStringArray(formats))])
	if not bool(row.get("ok_size", true)):
		if size_kb <= 0.0:
			problems.append(WriteChapterStrings.t(code, "chưa có dung lượng ảnh"))
		else:
			problems.append(WriteChapterStrings.t(code, "dung lượng %s vượt tối đa %s") % [size_text(size_kb, code), size_text(float(spec.get("max_kb", 4096.0)), code)])
	var ok := problems.is_empty()
	var label := str(row.get("label", image.get("label", image.get("id", ""))))
	var summary := "%d×%d · %s · %s" % [width, height, size_text(size_kb, code), format if not format.is_empty() else "—"]
	return {
		"ok": ok,
		"id": str(row.get("id", image.get("id", ""))),
		"label": label,
		"width": width,
		"height": height,
		"size_kb": size_kb,
		"format": format,
		"ratio": ratio,
		"problems": problems,
		"summary": summary,
		"message": "" if ok else "%s (%s): %s." % [label, summary, "; ".join(PackedStringArray(problems))]
	}


static func validate_pages(images: Array, code: String = "en") -> Dictionary:
	var rows: Array = []
	var failed: Array = []
	for raw in images:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row := validate_page(raw, code)
		rows.append(row)
		if not bool(row.get("ok", false)):
			failed.append(row)
	var ok := not rows.is_empty() and failed.is_empty()
	var message := ""
	if rows.is_empty():
		message = WriteChapterStrings.t(code, "Chưa có trang nào. Thêm ảnh đạt chuẩn trước khi xuất bản.")
	elif not ok:
		message = str((failed[0] as Dictionary).get("message", ""))
		if failed.size() > 1:
			message += " " + WriteChapterStrings.t(code, "Còn %d trang khác chưa đạt.") % (failed.size() - 1)
	return {
		"ok": ok,
		"rows": rows,
		"failed": failed,
		"passed_count": rows.size() - failed.size(),
		"failed_count": failed.size(),
		"message": message
	}


static func spec_lines(code: String) -> Array:
	var spec: Dictionary = COMIC_TYPES.SPEC
	return [
		WriteChapterStrings.t(code, "Rộng tối thiểu %dpx · khuyến nghị %dpx") % [int(spec.get("min_width", 800)), int(spec.get("target_width", 1080))],
		WriteChapterStrings.t(code, "Cao tối thiểu %dpx · tỷ lệ %.2f–%.2f") % [int(spec.get("min_height", 1000)), float(spec.get("ratio_min", 0.4)), float(spec.get("ratio_max", 1.6))],
		WriteChapterStrings.t(code, "Định dạng %s · tối đa %s mỗi ảnh") % [" / ".join(PackedStringArray(spec.get("formats", COMIC_TYPES.SPEC_FORMATS))), size_text(float(spec.get("max_kb", 4096.0)), code)]
	]


static func size_text(kb: float, code: String = "en") -> String:
	if kb <= 0.0:
		return "—"
	if kb >= 1024.0:
		var text := "%.1f" % (kb / 1024.0)
		if text.ends_with(".0"):
			text = text.substr(0, text.length() - 2)
		if code == "vi":
			text = text.replace(".", ",")
		return "%s MB" % text
	return "%d KB" % int(round(kb))
