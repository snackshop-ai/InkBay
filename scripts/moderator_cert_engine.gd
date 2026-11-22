class_name ModeratorCertEngine
extends RefCounted

# Toàn bộ phép tính thuần của Bài thi cấp Chứng chỉ Người kiểm duyệt:
# điều kiện dự thi, bốc đề chống trùng, chấm điểm 45/30/25, câu bắt buộc,
# cooldown 72 giờ và mã chứng chỉ. Không đọc/ghi save.

const T = preload("res://scripts/moderator_cert_types.gd")
const Bank = preload("res://scripts/mod_cert_question_bank.gd")


static func now_unix() -> int:
	return int(Time.get_unix_time_from_system())


static func format_clock(seconds: int) -> String:
	var safe := maxi(0, seconds)
	var mins := int(safe / 60)
	var secs := safe % 60
	return "%02d:%02d" % [mins, secs]


static func format_remaining(seconds: int) -> String:
	var safe := maxi(0, seconds)
	var hours := int(safe / 3600)
	var mins := int((safe % 3600) / 60)
	if hours >= 24:
		return "%d ngày %02d giờ" % [int(hours / 24), hours % 24]
	if hours > 0:
		return "%d giờ %02d phút" % [hours, mins]
	return "%d phút" % maxi(1, mins)


static func _rng(seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return rng


static func _shuffled(values: Array, rng: RandomNumberGenerator) -> Array:
	var out := values.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = out[i]
		out[i] = out[j]
		out[j] = tmp
	return out


static func sanitize_languages(langs: Array) -> Array:
	var out: Array = []
	for entry in langs:
		var code := str(entry)
		if T.is_known_language(code) and not out.has(code) and out.size() < T.MAX_LANGUAGES:
			out.append(code)
	if out.is_empty():
		out.append("vi")
	return out


static func eligible(has_author: bool, has_translator: bool) -> Dictionary:
	if has_author:
		return {"ok": false, "reason": "Huy hiệu Tác giả đang khóa quyền dự thi kiểm duyệt: tác giả không được kiểm duyệt để tránh xung đột lợi ích."}
	if has_translator:
		return {"ok": false, "reason": "Huy hiệu Dịch giả đang khóa quyền dự thi kiểm duyệt: dịch giả không được kiểm duyệt để tránh xung đột lợi ích."}
	return {"ok": true, "reason": "Độc giả thuần túy: đủ tư cách dự thi."}


static func _take(pool: Array, need: int, seen_set: Dictionary, rng: RandomNumberGenerator) -> Array:
	var fresh: Array = []
	var old: Array = []
	for item in pool:
		var item_id := str(item.get("id", ""))
		if seen_set.has(item_id + "#0") and seen_set.has(item_id + "#1"):
			old.append(item)
		else:
			fresh.append(item)
	fresh = _shuffled(fresh, rng)
	old = _shuffled(old, rng)
	var ordered: Array = fresh + old
	var out: Array = []
	for item in ordered:
		if out.size() >= need:
			break
		out.append(item)
	return out


static func draw_exam(languages: Array, seen: Array, seed: int) -> Dictionary:
	var langs := sanitize_languages(languages)
	var rng := _rng(seed)
	var seen_set := {}
	for key in seen:
		seen_set[str(key)] = true
	var paper: Array = []
	var picked: Array = []
	picked.append_array(_take(Bank.general_rules_items(), T.RULES_GENERAL_COUNT, seen_set, rng))
	for code in langs:
		picked.append_array(_take(Bank.language_items(str(code)), 1, seen_set, rng))
	picked.append_array(_take(Bank.funnel_items(), T.FUNNEL_COUNT, seen_set, rng))
	picked.append_array(_take(Bank.ethics_items(), T.ETHICS_COUNT, seen_set, rng))
	var recycled := 0
	for item in picked:
		var item_id := str(item.get("id", ""))
		var variants: Array = Bank.variants_for(item)
		var variant_index := 0
		if seen_set.has(item_id + "#0") and not seen_set.has(item_id + "#1"):
			variant_index = 1
		elif not seen_set.has(item_id + "#0") and seen_set.has(item_id + "#1"):
			variant_index = 0
		else:
			variant_index = rng.randi_range(0, 1)
			if seen_set.has(item_id + "#0"):
				recycled += 1
		var variant: Dictionary = variants[variant_index]
		var option_source: Array = item.get("options", [])
		var correct_text := str(option_source[int(variant.get("answer", 0))])
		var order := _shuffled(range(option_source.size()), rng)
		var options: Array = []
		var answer_index := 0
		for idx in order:
			options.append(option_source[int(idx)])
			if str(option_source[int(idx)]) == correct_text:
				answer_index = options.size() - 1
		paper.append({
			"key": "%s#%d" % [item_id, variant_index],
			"item_id": item_id,
			"group": str(item.get("group", "")),
			"tag": str(item.get("tag", "")),
			"lang": str(item.get("lang", "")),
			"context": str(item.get("context", "")),
			"note": str(item.get("note", "")),
			"prompt": str(variant.get("prompt", item.get("prompt", ""))),
			"options": options,
			"answer": answer_index,
			"explain": str(item.get("explain", "")),
			"mandatory": bool(item.get("mandatory", false)),
			"seen_key": "%s#%d" % [item_id, variant_index]
		})
	return {
		"ok": true,
		"languages": langs,
		"items": paper,
		"recycled": recycled,
		"seed": seed
	}


static func mandatory_total(paper: Dictionary) -> int:
	var total := 0
	for entry in paper.get("items", []):
		if bool(entry.get("mandatory", false)):
			total += 1
	return total


static func grade(paper: Dictionary, answers: Dictionary, elapsed_seconds: int) -> Dictionary:
	var totals := {T.GROUP_RULES: 0, T.GROUP_FUNNEL: 0, T.GROUP_ETHICS: 0}
	var corrects := {T.GROUP_RULES: 0, T.GROUP_FUNNEL: 0, T.GROUP_ETHICS: 0}
	var mandatory_failed: Array = []
	for entry in paper.get("items", []):
		var group := str(entry.get("group", ""))
		if not totals.has(group):
			continue
		totals[group] = int(totals[group]) + 1
		var chosen := int(answers.get(str(entry.get("key", "")), -1))
		var ok := chosen == int(entry.get("answer", -1))
		if ok:
			corrects[group] = int(corrects[group]) + 1
		elif bool(entry.get("mandatory", false)):
			mandatory_failed.append(str(entry.get("item_id", "")))
	var groups := {}
	var total := 0.0
	for group in T.GROUP_ORDER:
		var count := maxi(1, int(totals.get(group, 0)))
		var points := snappedf(float(T.GROUP_WEIGHTS.get(group, 0.0)) * float(corrects.get(group, 0)) / float(count), 0.1)
		total += points
		groups[group] = {
			"correct": int(corrects.get(group, 0)),
			"total": int(totals.get(group, 0)),
			"points": points,
			"max": float(T.GROUP_WEIGHTS.get(group, 0.0))
		}
	total = snappedf(total, 0.1)
	var anomaly := maxi(1, elapsed_seconds) < T.MIN_EXAM_SECONDS
	var decision := T.DECISION_FAIL
	if anomaly:
		decision = T.DECISION_ANOMALY
	elif not mandatory_failed.is_empty():
		decision = T.DECISION_CRITICAL
	elif total >= T.PASS_SCORE:
		decision = T.DECISION_PASS
	return {
		"languages": paper.get("languages", []),
		"score": total,
		"groups": groups,
		"mandatory_failed": mandatory_failed,
		"mandatory_total": mandatory_total(paper),
		"anomaly": anomaly,
		"decision": decision,
		"elapsed": elapsed_seconds
	}


static func cert_code(seed: int) -> String:
	var value := absi(seed)
	var tail := ""
	const ALPHABET := "0123456789ABCDEF"
	for i in 4:
		tail += ALPHABET.substr((value >> (i * 3)) % ALPHABET.length(), 1)
	return "MC-" + tail


static func weight_x(tier: int) -> String:
	match tier:
		2:
			return "1.25x"
		3:
			return "1.50x"
		_:
			return "1.00x"
