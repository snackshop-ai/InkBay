class_name WhitepaperDoc
extends RefCounted

# Đọc và dựng Sách trắng từ docs/whitepaper/<code>.md.
# Bản tiếng Anh (en) là bản gốc; ngôn ngữ chưa có tệp thì rơi về en và
# giao diện nói rõ đang hiển thị bản tiếng Anh. Không audio; chỉ NOVEL/COMIC.

const DIR := "res://docs/whitepaper/"
const CANONICAL := "en"

static var _regex_cache: Dictionary = {}


static func load_for(code: String) -> Dictionary:
	var wanted := code.strip_edges().to_lower()
	if wanted.is_empty():
		wanted = CANONICAL
	var used := wanted
	var path := DIR + wanted + ".md"
	var fallback := false
	if not FileAccess.file_exists(path):
		used = CANONICAL
		path = DIR + CANONICAL + ".md"
		fallback = wanted != CANONICAL
	if not FileAccess.file_exists(path):
		return {"ok": false, "requested": wanted, "code": used, "path": path, "fallback": fallback, "markdown": ""}
	var markdown := FileAccess.get_file_as_string(path)
	return {
		"ok": not markdown.strip_edges().is_empty(),
		"requested": wanted,
		"code": used,
		"path": path,
		"fallback": fallback,
		"markdown": markdown,
	}


## Tách tài liệu thành từng mục cấp 2 (## ...). Phần mở đầu trước mục đầu tiên
## giữ tiêu đề rỗng để giao diện hiển thị thành "Về tài liệu này".
static func sections(markdown: String) -> Array:
	var raw_sections: Array = []
	var title := ""
	var body := PackedStringArray()
	for raw in markdown.split("\n"):
		var line := str(raw)
		if line.begins_with("## "):
			raw_sections.append({"title": title, "body": body})
			title = line.substr(3).strip_edges()
			body = PackedStringArray()
			continue
		if line.begins_with("# "):
			continue
		body.append(line)
	raw_sections.append({"title": title, "body": body})
	var out: Array = []
	for sec in raw_sections:
		if _has_text((sec as Dictionary).get("body", PackedStringArray())):
			out.append(sec)
	return out


static func section_bbcode(section: Dictionary) -> String:
	var lines: PackedStringArray = section.get("body", PackedStringArray())
	var out := PackedStringArray()
	var i := 0
	while i < lines.size():
		var line := str(lines[i]).strip_edges()
		if line.is_empty():
			if not out.is_empty() and out[out.size() - 1] != "":
				out.append("")
			i += 1
			continue
		if line == "---":
			out.append("[color=#d8cdb9]────────────────────────[/color]")
			i += 1
			continue
		if line.begins_with("#### "):
			out.append("[font_size=%d][b]%s[/b][/font_size]" % [UiKit.readable_font_size(13), _inline(line.substr(5))])
			i += 1
			continue
		if line.begins_with("### "):
			out.append("")
			out.append("[font_size=%d][b]%s[/b][/font_size]" % [UiKit.readable_font_size(16), _inline(line.substr(4))])
			i += 1
			continue
		if line.begins_with("- "):
			out.append("• " + _inline(line.substr(2)))
			i += 1
			continue
		var numbered := _regex("^(\\d+)\\.\\s+").search(line)
		if numbered != null:
			out.append("[b]%s.[/b] %s" % [numbered.get_string(1), _inline(line.substr(numbered.get_end()))])
			i += 1
			continue
		if line.begins_with("|"):
			var rows := PackedStringArray()
			while i < lines.size() and str(lines[i]).strip_edges().begins_with("|"):
				rows.append(str(lines[i]).strip_edges())
				i += 1
			out.append_array(_table_lines(rows))
			continue
		out.append(_inline(line))
		i += 1
	return "\n".join(out)


static func _has_text(body) -> bool:
	for raw in body:
		if not str(raw).strip_edges().is_empty():
			return true
	return false


static func _table_lines(rows: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for index in rows.size():
		var row := str(rows[index])
		if _is_rule_row(row):
			continue
		var cells := _cells(row)
		if cells.is_empty():
			continue
		var header := index + 1 < rows.size() and _is_rule_row(str(rows[index + 1]))
		var line := ""
		if cells.size() == 1:
			line = _inline(str(cells[0]))
		else:
			line = "[b]%s[/b]" % _inline(str(cells[0]))
			for c in range(1, cells.size()):
				line += "  ·  " + _inline(str(cells[c]))
		if header:
			line = "[font_size=%d][b]%s[/b][/font_size]" % [UiKit.readable_font_size(10), line]
		out.append(line)
	return out


static func _is_rule_row(row: String) -> bool:
	var trimmed := row.strip_edges()
	if not trimmed.begins_with("|") or not trimmed.ends_with("|"):
		return false
	if not trimmed.contains("-"):
		return false
	for ch in trimmed:
		if not "|-: ".contains(ch):
			return false
	return true


static func _cells(row: String) -> PackedStringArray:
	var inner := row
	if inner.begins_with("|"):
		inner = inner.substr(1)
	if inner.ends_with("|"):
		inner = inner.substr(0, inner.length() - 1)
	var out := PackedStringArray()
	for raw in inner.split("|"):
		var cell := str(raw).strip_edges()
		if not cell.is_empty():
			out.append(cell)
	return out


static func _inline(text: String) -> String:
	var s := text.replace("[", "[lb]")
	s = _regex("\\*\\*(.+?)\\*\\*").sub(s, "[b]$1[/b]", true)
	s = _regex("`([^`]+)`").sub(s, "[code]$1[/code]", true)
	s = _regex("(?<!\\*)\\*([^*]+)\\*(?!\\*)").sub(s, "[i]$1[/i]", true)
	return s


static func _regex(pattern: String) -> RegEx:
	if _regex_cache.has(pattern):
		return _regex_cache[pattern]
	var re := RegEx.new()
	re.compile(pattern)
	_regex_cache[pattern] = re
	return re
