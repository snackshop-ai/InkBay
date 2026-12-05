class_name TranslatorCertEngine
extends RefCounted

# Toàn bộ phép tính thuần của bài thi Chứng chỉ Dịch giả theo TỪNG CHIỀU
# (sourceLang -> targetLang): bốc 13 mục chống trùng, chấm 35/35/30, câu điểm
# liệt, cooldown 72 giờ và mã chứng chỉ. Không đọc/ghi bản lưu, không phát INK.

const T = preload("res://scripts/translator_cert_types.gd")
const Bank = preload("res://scripts/cert_question_bank.gd")

const DIRECTION_CRITICAL := "direction"


static func now_unix() -> int:
	return int(Time.get_unix_time_from_system())


static func format_clock(seconds: int) -> String:
	var safe := maxi(0, seconds)
	return "%02d:%02d" % [int(safe / 60), safe % 60]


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


static func _seen_set(seen: Array) -> Dictionary:
	var out: Dictionary = {}
	for key in seen:
		out[str(key)] = true
	return out


## Chỉ đạt Chứng chỉ ngôn ngữ bản địa ACTIVE của targetLang mới mở bài thi.
static func native_gate(target: String, native_status: String) -> Dictionary:
	var code := T.normalize_language(target)
	if code.is_empty():
		return {"ok": false, "reason": "Thiếu ngôn ngữ đích của chiều dịch."}
	var status := str(native_status).strip_edges().to_upper()
	if status == "PENDING_REVIEW":
		return {"ok": false, "reason": "Bài đánh giá ngôn ngữ %s đang chờ duyệt: tạm khóa mở bài thi." % code.to_upper()}
	if status != "ACTIVE":
		return {"ok": false, "reason": "Cần Chứng chỉ ngôn ngữ bản địa ACTIVE của %s trước khi thi dịch vào ngôn ngữ này." % T.language_label(code)}
	return {"ok": true, "reason": ""}


static func _order_by_history(pool: Array, seen_set: Dictionary, rng: RandomNumberGenerator) -> Array:
	var fresh: Array = []
	var old: Array = []
	for item in pool:
		var item_id := str((item as Dictionary).get("id", ""))
		if seen_set.has(item_id):
			old.append(item)
		else:
			fresh.append(item)
	return _shuffled(fresh, rng) + _shuffled(old, rng)


static func _take(pool: Array, need: int, seen_set: Dictionary, rng: RandomNumberGenerator) -> Array:
	var ordered := _order_by_history(pool, seen_set, rng)
	var picked: Array = []
	var ids: Dictionary = {}
	for item in ordered:
		if picked.size() >= need:
			break
		var item_id := str((item as Dictionary).get("id", ""))
		if ids.has(item_id):
			continue
		picked.append(item)
		ids[item_id] = true
	return picked


## Nhóm C: luôn có ít nhất một câu điểm liệt để quy chế không bị bỏ qua.
static func _take_policy(pool: Array, need: int, seen_set: Dictionary, rng: RandomNumberGenerator) -> Array:
	var ordered := _order_by_history(pool, seen_set, rng)
	var picked: Array = []
	var ids: Dictionary = {}
	var criticals: Array = []
	for item in ordered:
		if str((item as Dictionary).get("critical_kind", "")).is_empty():
			continue
		if picked.size() >= 1:
			break
		picked.append(item)
		ids[str((item as Dictionary).get("id", ""))] = true
	for item in ordered:
		if picked.size() >= need:
			break
		var item_id := str((item as Dictionary).get("id", ""))
		if ids.has(item_id):
			continue
		picked.append(item)
		ids[item_id] = true
	return picked


static func _shuffle_options(item: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var source: Array = (item.get("options", []) as Array).duplicate()
	var answer := int(item.get("answer", 0))
	var order := _shuffled(range(source.size()), rng)
	var options: Array = []
	var mapped := 0
	for index in order:
		if int(index) == answer:
			mapped = options.size()
		options.append(source[int(index)])
	return {"options": options, "answer": mapped}


static func _entry(item: Dictionary, group: String, rng: RandomNumberGenerator) -> Dictionary:
	var shuffled := _shuffle_options(item, rng)
	var axis := str(item.get("axis", ""))
	return {
		"key": "%s#%d" % [str(item.get("id", "")), rng.randi()],
		"item_id": str(item.get("id", "")),
		"group": group,
		"kind": str(item.get("kind", "")),
		"axis": axis,
		"axis_label": T.axis_label(group, axis),
		"tag": str(item.get("tag", "")),
		"source_lang": str(item.get("source_lang", "")),
		"target_lang": str(item.get("target_lang", "")),
		"context": str(item.get("context", "")),
		"note": str(item.get("note", "")),
		"prompt": str(item.get("prompt", "")),
		"options": shuffled["options"],
		"answer": int(shuffled["answer"]),
		"points": float(T.group_points(group)),
		"critical": bool(item.get("critical", false)),
		"critical_kind": str(item.get("critical_kind", "")),
		"explain": str(item.get("explain", ""))
	}


## Bốc một đề 13 mục cho ĐÚNG một chiều: 5 A + 5 B + 3 C = 100 điểm.
static func draw_exam(direction_key: Variant, seen: Array, seed: int) -> Dictionary:
	var key := T.normalize_direction(direction_key)
	if key.is_empty():
		return {"ok": false, "items": [], "direction": str(direction_key), "recycled": 0, "seed": seed, "error": "bad_direction"}
	var rng := _rng(seed)
	var seen_set := _seen_set(seen)
	var novel_pool: Array = Bank.group_items(key, T.GROUP_A)
	var comic_pool: Array = Bank.group_items(key, T.GROUP_B)
	var policy_pool: Array = Bank.group_items(key, T.GROUP_C)
	if novel_pool.is_empty() or comic_pool.is_empty() or policy_pool.is_empty():
		return {"ok": false, "items": [], "direction": key, "recycled": 0, "seed": seed, "error": "missing_bank"}
	var novel := _take(novel_pool, T.group_count(T.GROUP_A), seen_set, rng)
	var comic := _take(comic_pool, T.group_count(T.GROUP_B), seen_set, rng)
	var policy := _take_policy(policy_pool, T.group_count(T.GROUP_C), seen_set, rng)
	var paper: Array = []
	for item in _shuffled(novel, rng):
		paper.append(_entry(item, T.GROUP_A, rng))
	for item in _shuffled(comic, rng):
		paper.append(_entry(item, T.GROUP_B, rng))
	for item in _shuffled(policy, rng):
		paper.append(_entry(item, T.GROUP_C, rng))
	var recycled := 0
	for entry in paper:
		if seen_set.has(str((entry as Dictionary).get("item_id", ""))):
			recycled += 1
	return {
		"ok": true,
		"direction": key,
		"source": T.direction_source(key),
		"target": T.direction_target(key),
		"items": paper,
		"recycled": recycled,
		"seed": seed
	}


## Chấm đề: mỗi mục đúng trọn điểm (A/B 7, C 10). Sai câu điểm liệt là trượt.
static func grade(paper: Dictionary, answers: Dictionary, elapsed_seconds: int) -> Dictionary:
	var groups: Dictionary = {}
	for group in T.GROUP_ORDER:
		groups[group] = {
			"correct": 0,
			"total": 0,
			"points": 0.0,
			"max": float(T.group_weight(group)),
			"wrong": []
		}
	var critical_failed: Array = []
	var critical_total := 0
	var per_item: Array = []
	var total := 0.0
	for raw in paper.get("items", []):
		var entry: Dictionary = raw
		var group := str(entry.get("group", ""))
		if not groups.has(group):
			continue
		var row: Dictionary = groups[group]
		row["total"] = int(row["total"]) + 1
		var key := str(entry.get("key", ""))
		var full := float(entry.get("points", T.group_points(group)))
		var chosen := int(answers.get(key, -1))
		var answer := int(entry.get("answer", -1))
		var ok := chosen == answer
		var got := full if ok else 0.0
		if ok:
			row["correct"] = int(row["correct"]) + 1
		else:
			var wrong: Array = row["wrong"]
			wrong.append(str(entry.get("item_id", "")))
			row["wrong"] = wrong
		row["points"] = snappedf(float(row["points"]) + got, 0.1)
		total += got
		if bool(entry.get("critical", false)):
			critical_total += 1
			if not ok:
				critical_failed.append(str(entry.get("item_id", "")))
		per_item.append({
			"key": key,
			"item_id": str(entry.get("item_id", "")),
			"group": group,
			"chosen": chosen,
			"answer": answer,
			"points": got,
			"max": full,
			"correct": ok
		})
	total = snappedf(total, 0.1)
	var anomaly := maxi(1, elapsed_seconds) < T.MIN_EXAM_SECONDS
	var decision := T.DECISION_FAIL
	if anomaly:
		decision = T.DECISION_ANOMALY
	elif not critical_failed.is_empty():
		decision = T.DECISION_CRITICAL
	elif total >= T.PASS_SCORE:
		decision = T.DECISION_PASS
	return {
		"direction": str(paper.get("direction", "")),
		"source": str(paper.get("source", "")),
		"target": str(paper.get("target", "")),
		"score": total,
		"groups": groups,
		"per_item": per_item,
		"critical_failed": critical_failed,
		"critical_total": critical_total,
		"anomaly": anomaly,
		"decision": decision,
		"elapsed": elapsed_seconds,
		"pass_mark": T.PASS_SCORE
	}


static func all_correct_answers(paper: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for raw in paper.get("items", []):
		var entry: Dictionary = raw
		out[str(entry.get("key", ""))] = int(entry.get("answer", 0))
	return out


static func cert_code(direction_key: Variant, seed: int) -> String:
	var key := T.normalize_direction(direction_key)
	var value := absi(seed + key.hash())
	var tail := ""
	const ALPHABET := "0123456789ABCDEF"
	for i in 4:
		tail += ALPHABET.substr((value >> (i * 3)) % ALPHABET.length(), 1)
	return "TR-%s-%s" % [T.direction_short(key).replace(" → ", ""), tail]


static func score_text(value: float) -> String:
	if absf(value - round(value)) < 0.05:
		return str(int(round(value)))
	return "%.1f" % value
