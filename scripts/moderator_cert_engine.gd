class_name ModeratorCertEngine
extends RefCounted

# Toàn bộ phép tính thuần của Bài thi cấp Chứng chỉ Người kiểm duyệt:
# điều kiện dự thi, bốc đề 12 mục chống trùng, chấm 35/35/30, câu điểm liệt,
# cooldown 72 giờ và mã chứng chỉ. Không đọc/ghi save và không phát INK.

const T = preload("res://scripts/moderator_cert_types.gd")
const Bank = preload("res://scripts/mod_cert_question_bank.gd")

const CRITICAL_KINDS := ["anonymity", "conflict", "mint"]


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


## Chấp nhận cả mã đơn và mảng một phần tử (tương thích lời gọi cũ).
static func sanitize_languages(langs: Variant) -> Array:
	var raw: Array = []
	if typeof(langs) == TYPE_STRING:
		raw = [str(langs)]
	elif typeof(langs) == TYPE_ARRAY:
		raw = langs
	var out: Array = []
	for entry in raw:
		var code := str(entry).strip_edges().to_lower()
		if T.is_known_language(code) and not out.has(code) and out.size() < T.MAX_LANGUAGES:
			out.append(code)
	if out.is_empty():
		out.append("vi")
	return out


## Chỉ độc giả thuần túy được dự thi. Huy hiệu Tác giả/Dịch giả khóa quyền.
static func eligible(has_author: bool, has_translator: bool) -> Dictionary:
	if has_author:
		return {"ok": false, "reason": "Huy hiệu Tác giả đang khóa quyền dự thi kiểm duyệt: tác giả không được kiểm duyệt để tránh xung đột lợi ích."}
	if has_translator:
		return {"ok": false, "reason": "Huy hiệu Dịch giả đang khóa quyền dự thi kiểm duyệt: dịch giả không được kiểm duyệt để tránh xung đột lợi ích."}
	return {"ok": true, "reason": "Độc giả thuần túy: đủ tư cách dự thi."}


static func _seen_set(seen: Array) -> Dictionary:
	var out: Dictionary = {}
	for key in seen:
		out[str(key)] = true
	return out


## Unseen First: câu chưa từng làm đứng trước, câu cũ chỉ dùng khi đã cạn.
static func _ordered_by_history(pool: Array, seen_set: Dictionary, rng: RandomNumberGenerator) -> Array:
	var fresh: Array = []
	var old: Array = []
	for item in pool:
		var item_id := str((item as Dictionary).get("id", ""))
		if seen_set.has(item_id):
			old.append(item)
		else:
			fresh.append(item)
	return _shuffled(fresh, rng) + _shuffled(old, rng)


## Bốc `need` câu, luôn ưu tiên phủ đủ các câu điểm liệt trước rồi mới lấp chỗ.
static func _take(pool: Array, need: int, seen_set: Dictionary, rng: RandomNumberGenerator, critical_kinds: Array = []) -> Array:
	var ordered := _ordered_by_history(pool, seen_set, rng)
	var picked: Array = []
	var picked_ids: Dictionary = {}
	for kind in critical_kinds:
		for item in ordered:
			var item_id := str((item as Dictionary).get("id", ""))
			if picked_ids.has(item_id):
				continue
			if str((item as Dictionary).get("critical_kind", "")) == str(kind):
				picked.append(item)
				picked_ids[item_id] = true
				break
	for item in ordered:
		if picked.size() >= need:
			break
		var item_id := str((item as Dictionary).get("id", ""))
		if picked_ids.has(item_id):
			continue
		picked.append(item)
		picked_ids[item_id] = true
	return picked


## Nhóm C: một hồ sơ NOVEL và một hồ sơ COMIC, ưu tiên hồ sơ chưa gặp.
static func _take_cases(pool: Array, need: int, seen_set: Dictionary, rng: RandomNumberGenerator) -> Array:
	var ordered := _ordered_by_history(pool, seen_set, rng)
	var picked: Array = []
	var picked_ids: Dictionary = {}
	for kind in [T.CASE_KIND_NOVEL, T.CASE_KIND_COMIC]:
		for item in ordered:
			var item_id := str((item as Dictionary).get("id", ""))
			if picked_ids.has(item_id):
				continue
			if str((item as Dictionary).get("kind", "")) == str(kind):
				picked.append(item)
				picked_ids[item_id] = true
				break
	for item in ordered:
		if picked.size() >= need:
			break
		var item_id := str((item as Dictionary).get("id", ""))
		if picked_ids.has(item_id):
			continue
		picked.append(item)
		picked_ids[item_id] = true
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


static func _mcq_entry(item: Dictionary, group: String, rng: RandomNumberGenerator) -> Dictionary:
	var shuffled := _shuffle_options(item, rng)
	return {
		"key": "%s#%d" % [str(item.get("id", "")), rng.randi()],
		"item_id": str(item.get("id", "")),
		"group": group,
		"kind": str(item.get("kind", "")),
		"tag": str(item.get("tag", "")),
		"lang": str(item.get("lang", "")),
		"title": str(item.get("title", "")),
		"context": str(item.get("context", "")),
		"note": str(item.get("note", "")),
		"prompt": str(item.get("prompt", "")),
		"options": shuffled["options"],
		"answer": int(shuffled["answer"]),
		"criteria": [],
		"points": float(T.group_points(group)),
		"critical": bool(item.get("critical", false)),
		"critical_kind": str(item.get("critical_kind", "")),
		"explain": str(item.get("explain", ""))
	}


static func _case_entry(item: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var criteria: Array = []
	for row in item.get("criteria", []):
		var criterion: Dictionary = row
		var shuffled := _shuffle_options(criterion, rng)
		criteria.append({
			"key": str(criterion.get("key", "")),
			"label": str(criterion.get("label", "")),
			"prompt": str(criterion.get("prompt", "")),
			"options": shuffled["options"],
			"answer": int(shuffled["answer"]),
			"explain": str(criterion.get("explain", ""))
		})
	return {
		"key": "%s#%d" % [str(item.get("id", "")), rng.randi()],
		"item_id": str(item.get("id", "")),
		"group": T.GROUP_C,
		"kind": str(item.get("kind", "")),
		"tag": str(item.get("tag", "")),
		"lang": str(item.get("lang", "")),
		"title": str(item.get("title", "")),
		"context": str(item.get("excerpt", "")),
		"note": str(item.get("note", "")),
		"prompt": str(item.get("prompt", "")),
		"options": [],
		"answer": -1,
		"criteria": criteria,
		"points": float(T.group_points(T.GROUP_C)),
		"critical": false,
		"critical_kind": "",
		"explain": str(item.get("explain", ""))
	}


## Bốc một đề 12 mục cho ĐÚNG một ngôn ngữ: 5 A + 5 B + 2 C = 100 điểm.
# `seen` là danh sách questionId đã làm của chính ngôn ngữ đó.
static func draw_exam(languages: Variant, seen: Array, seed: int) -> Dictionary:
	var langs := sanitize_languages(languages)
	var code := str(langs[0])
	var rng := _rng(seed)
	var seen_set := _seen_set(seen)
	var rules_pool: Array = Bank.rules_items(code)
	var economy_pool: Array = Bank.economy_items(code)
	var case_pool: Array = Bank.case_items(code)
	if rules_pool.is_empty() or economy_pool.is_empty() or case_pool.is_empty():
		return {"ok": false, "languages": [code], "items": [], "recycled": 0, "seed": seed, "error": "missing_bank"}
	var rules := _take(rules_pool, T.group_count(T.GROUP_A), seen_set, rng, ["anonymity", "conflict"])
	var economy := _take(economy_pool, T.group_count(T.GROUP_B), seen_set, rng, ["mint"])
	var cases := _take_cases(case_pool, T.group_count(T.GROUP_C), seen_set, rng)
	var paper: Array = []
	for item in _shuffled(rules, rng):
		paper.append(_mcq_entry(item, T.GROUP_A, rng))
	for item in _shuffled(economy, rng):
		paper.append(_mcq_entry(item, T.GROUP_B, rng))
	for item in _shuffled(cases, rng):
		paper.append(_case_entry(item, rng))
	var recycled := 0
	for entry in paper:
		if seen_set.has(str(entry.get("item_id", ""))):
			recycled += 1
	return {
		"ok": true,
		"languages": [code],
		"items": paper,
		"recycled": recycled,
		"seed": seed
	}


static func _criterion_ok(chosen: Variant, criterion: Dictionary, index: int) -> bool:
	if typeof(chosen) != TYPE_ARRAY:
		return false
	var arr: Array = chosen
	if index >= arr.size():
		return false
	var pick: Variant = arr[index]
	if typeof(pick) == TYPE_NIL:
		return false
	return int(pick) == int(criterion.get("answer", -1))


static func _chosen_array(value: Variant) -> Array:
	if typeof(value) == TYPE_ARRAY:
		return value
	return []


## Chấm đề: A/B mỗi câu 7 điểm, C mỗi tiêu chí rubric 5 điểm.
# Đạt khi >= 80/100 và không sai câu điểm liệt; dưới 90 giây bị gắn cờ.
static func grade(paper: Dictionary, answers: Dictionary, elapsed_seconds: int) -> Dictionary:
	var groups: Dictionary = {}
	for group in T.GROUP_ORDER:
		groups[group] = {
			"correct": 0,
			"total": 0,
			"points": 0.0,
			"criteria_correct": 0,
			"criteria_total": 0,
			"max": float(T.group_weight(group))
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
		var got := 0.0
		var full := float(entry.get("points", T.group_points(group)))
		var key := str(entry.get("key", ""))
		if group == T.GROUP_C:
			var criteria: Array = entry.get("criteria", [])
			var chosen := _chosen_array(answers.get(key, []))
			var ok_count := 0
			for index in criteria.size():
				if _criterion_ok(chosen, criteria[index] as Dictionary, index):
					ok_count += 1
					row["criteria_correct"] = int(row["criteria_correct"]) + 1
				row["criteria_total"] = int(row["criteria_total"]) + 1
			got = float(ok_count) * T.RUBRIC_CRITERION_POINTS
			if ok_count == criteria.size():
				row["correct"] = int(row["correct"]) + 1
		else:
			var chosen_index := int(answers.get(key, -1))
			var ok := chosen_index == int(entry.get("answer", -1))
			row["criteria_total"] = int(row["criteria_total"]) + 1
			if ok:
				got = full
				row["correct"] = int(row["correct"]) + 1
				row["criteria_correct"] = int(row["criteria_correct"]) + 1
		row["points"] = snappedf(float(row["points"]) + got, 0.1)
		total += got
		if bool(entry.get("critical", false)):
			critical_total += 1
			if got < full:
				critical_failed.append(str(entry.get("item_id", "")))
		per_item.append({
			"key": key,
			"item_id": str(entry.get("item_id", "")),
			"group": group,
			"points": got,
			"max": full,
			"correct": got >= full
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
		"languages": paper.get("languages", []),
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
		var key := str(entry.get("key", ""))
		if str(entry.get("group", "")) == T.GROUP_C:
			var picks: Array = []
			for criterion in entry.get("criteria", []):
				picks.append(int((criterion as Dictionary).get("answer", 0)))
			out[key] = picks
		else:
			out[key] = int(entry.get("answer", 0))
	return out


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