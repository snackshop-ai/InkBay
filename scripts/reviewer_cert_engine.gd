class_name ReviewerCertEngine
extends RefCounted

# Phép tính thuần của Bài thi Chứng chỉ Đánh giá: bốc 12 item chống trùng,
# xáo phương án, chấm Code + Structured Rubric, điểm liệt và cooldown.
# Không đọc/ghi save, không đụng ví, không phát INK.

const T = preload("res://scripts/reviewer_cert_types.gd")
const Bank = preload("res://scripts/reviewer_cert_bank.gd")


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


static func _seen_set(seen_ids: Array) -> Dictionary:
	var out: Dictionary = {}
	for entry in seen_ids:
		out[str(entry)] = true
	return out


static func _take(pool: Array, need: int, seen: Dictionary, rng: RandomNumberGenerator) -> Array:
	if need <= 0:
		return []
	var fresh: Array = []
	var old: Array = []
	for entry in pool:
		var item: Dictionary = entry
		if seen.has(str(item.get("id", ""))):
			old.append(item)
		else:
			fresh.append(item)
	fresh = _shuffled(fresh, rng)
	old = _shuffled(old, rng)
	var out: Array = []
	for item in fresh + old:
		if out.size() >= need:
			break
		if _contains_id(out, str((item as Dictionary).get("id", ""))):
			continue
		out.append(item)
	return out


static func _contains_id(items: Array, item_id: String) -> bool:
	for entry in items:
		if str((entry as Dictionary).get("id", "")) == item_id:
			return true
	return false


## Bốc tối đa `need` item từ các ngữ liệu gốc khác nhau (mỗi excerpt một item),
## ưu tiên ngữ liệu chưa dùng để 4 tình huống Nhóm C không lặp cùng một đoạn.
static func _take_distinct(pool: Array, need: int, seen: Dictionary, rng: RandomNumberGenerator) -> Array:
	if need <= 0:
		return []
	var groups: Dictionary = {}
	var order: Array = []
	for entry in pool:
		var item: Dictionary = entry
		var id := str(item.get("id", ""))
		var cut := id.rfind("_")
		var base := id if cut < 0 else id.substr(0, cut)
		if not groups.has(base):
			groups[base] = []
			order.append(base)
		(groups[base] as Array).append(item)
	var fresh_bases: Array = []
	var old_bases: Array = []
	for base in order:
		var inside: Array = groups[base]
		var has_fresh := false
		for entry in inside:
			if not seen.has(str((entry as Dictionary).get("id", ""))):
				has_fresh = true
				break
		if has_fresh:
			fresh_bases.append(base)
		else:
			old_bases.append(base)
	fresh_bases = _shuffled(fresh_bases, rng)
	old_bases = _shuffled(old_bases, rng)
	var out: Array = []
	for base in fresh_bases + old_bases:
		if out.size() >= need:
			break
		var fresh_items: Array = []
		var old_items: Array = []
		for entry in groups[base]:
			if seen.has(str((entry as Dictionary).get("id", ""))):
				old_items.append(entry)
			else:
				fresh_items.append(entry)
		fresh_items = _shuffled(fresh_items, rng)
		old_items = _shuffled(old_items, rng)
		if not fresh_items.is_empty():
			out.append(fresh_items[0])
		elif not old_items.is_empty():
			out.append(old_items[0])
	return out


static func _without(items: Array, excluded: Array) -> Array:
	var out: Array = []
	for entry in items:
		if not _contains_id(excluded, str((entry as Dictionary).get("id", ""))):
			out.append(entry)
	return out


static func _split_category(items: Array, category: String) -> Array:
	var out: Array = []
	for entry in items:
		if str((entry as Dictionary).get("category", "")) == category:
			out.append(entry)
	return out


static func _shuffle_mcq(item: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var options: Array = item.get("options", [])
	var answer := int(item.get("correctAnswer", 0))
	var order := _shuffled(range(options.size()), rng)
	var shuffled_options: Array = []
	var new_answer := 0
	for source_index in order:
		if int(source_index) == answer:
			new_answer = shuffled_options.size()
		shuffled_options.append(str(options[int(source_index)]))
	item["options"] = shuffled_options
	item["answer"] = new_answer
	return item


static func _shuffle_rubric(item: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var criteria: Array = item.get("rubricCriteria", [])
	var answer: Array = item.get("correctAnswer", [0, 0, 0])
	var new_answer: Array = []
	var new_criteria: Array = []
	for row_index in criteria.size():
		var row: Dictionary = criteria[row_index]
		var choices: Array = row.get("choices", [])
		var order := _shuffled(range(choices.size()), rng)
		var shuffled_choices: Array = []
		var mapped := 0
		var target := int(answer[row_index]) if row_index < answer.size() else 0
		for source_index in order:
			if int(source_index) == target:
				mapped = shuffled_choices.size()
			shuffled_choices.append(str(choices[int(source_index)]))
		new_criteria.append({"axis": str(row.get("axis", "")), "choices": shuffled_choices})
		new_answer.append(mapped)
	item["rubricCriteria"] = new_criteria
	item["answer"] = new_answer
	return item


## Bốc đề 3 A + 5 B + 4 C. Nhóm C luôn có đúng 2 NOVEL và 2 COMIC.
# Ưu tiên item chưa xuất hiện trong lịch sử tài khoản; chỉ tái sử dụng khi thiếu.
static func draw_exam(lang: String, seen_ids: Array = [], seed: int = 0) -> Dictionary:
	var code := T.normalize_language(lang)
	if code.is_empty():
		return {"ok": false, "reason": "unknown_language", "items": []}
	var all := Bank.all_items(code)
	if all.is_empty():
		return {"ok": false, "reason": "empty_bank", "items": []}
	var actual_seed := seed if seed != 0 else now_unix()
	var rng := _rng(actual_seed)
	var seen := _seen_set(seen_ids)
	var group_a: Array = []
	for entry in all:
		if str((entry as Dictionary).get("group", "")) == T.GROUP_A:
			group_a.append(entry)
	var critical: Array = []
	var regular_a: Array = []
	for entry in group_a:
		if bool((entry as Dictionary).get("isCriticalRule", false)):
			critical.append(entry)
		else:
			regular_a.append(entry)
	var picked_a: Array = _take(critical, 2, seen, rng)
	picked_a.append_array(_take(_without(regular_a + critical, picked_a), T.group_count(T.GROUP_A) - picked_a.size(), seen, rng))
	var group_b: Array = []
	var group_c: Array = []
	for entry in all:
		var group := str((entry as Dictionary).get("group", ""))
		if group == T.GROUP_B:
			group_b.append(entry)
		elif group == T.GROUP_C:
			group_c.append(entry)
	var b_novel := _take(_split_category(group_b, "NOVEL"), 2, seen, rng)
	var b_comic := _take(_split_category(group_b, "COMIC"), 2, seen, rng)
	var picked_b: Array = []
	picked_b.append_array(b_novel)
	picked_b.append_array(b_comic)
	picked_b.append_array(_take(_without(group_b, picked_b), T.group_count(T.GROUP_B) - picked_b.size(), seen, rng))
	var c_novel := _take_distinct(_split_category(group_c, "NOVEL"), 2, seen, rng)
	var c_comic := _take_distinct(_split_category(group_c, "COMIC"), 2, seen, rng)
	var picked_c: Array = []
	picked_c.append_array(c_novel)
	picked_c.append_array(c_comic)
	if picked_c.size() < T.group_count(T.GROUP_C):
		picked_c.append_array(_take(_without(group_c, picked_c), T.group_count(T.GROUP_C) - picked_c.size(), seen, rng))
	var paper: Array = []
	var recycled := 0
	for source in picked_a + picked_b + picked_c:
		var item: Dictionary = (source as Dictionary).duplicate(true)
		if seen.has(str(item.get("id", ""))):
			recycled += 1
		if str(item.get("type", "")) == "rubric":
			item = _shuffle_rubric(item, rng)
		else:
			item = _shuffle_mcq(item, rng)
		item["key"] = str(item.get("id", ""))
		paper.append(item)
	paper = _shuffled(paper, rng)
	var counts := {T.GROUP_A: 0, T.GROUP_B: 0, T.GROUP_C: 0}
	for entry in paper:
		var group := str((entry as Dictionary).get("group", ""))
		counts[group] = int(counts.get(group, 0)) + 1
	return {
		"ok": paper.size() == T.EXAM_QUESTION_COUNT,
		"language": code,
		"items": paper,
		"counts": counts,
		"recycled": recycled,
		"seed": actual_seed,
		"total_points": total_points(paper)
	}


static func total_points(paper: Array) -> float:
	var total := 0.0
	for entry in paper:
		total += float((entry as Dictionary).get("points", 0.0))
	return snappedf(total, 0.1)


static func _is_correct(entry: Dictionary, chosen: Variant) -> bool:
	if str(entry.get("type", "")) == "rubric":
		var expected: Array = entry.get("answer", [])
		if not (chosen is Array):
			return false
		var values: Array = chosen
		if values.size() != expected.size() or values.size() != 3:
			return false
		for index in 3:
			if int(values[index]) != int(expected[index]):
				return false
		return true
	var answer := int(entry.get("answer", -1))
	if chosen == null:
		return false
	return int(chosen) == answer and answer >= 0


static func all_correct_answers(paper: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for entry in paper.get("items", []):
		var item: Dictionary = entry
		out[str(item.get("key", ""))] = (item.get("answer", []) as Array).duplicate() if str(item.get("type", "")) == "rubric" else int(item.get("answer", 0))
	return out


static func grade(paper: Dictionary, answers: Dictionary, elapsed_seconds: int) -> Dictionary:
	var totals := {T.GROUP_A: 0, T.GROUP_B: 0, T.GROUP_C: 0}
	var corrects := {T.GROUP_A: 0, T.GROUP_B: 0, T.GROUP_C: 0}
	var points := {T.GROUP_A: 0.0, T.GROUP_B: 0.0, T.GROUP_C: 0.0}
	var critical_failed: Array = []
	var critical_total := 0
	for entry in paper.get("items", []):
		var item: Dictionary = entry
		var group := str(item.get("group", ""))
		if not totals.has(group):
			continue
		totals[group] = int(totals[group]) + 1
		if bool(item.get("isCriticalRule", false)):
			critical_total += 1
		var chosen: Variant = answers.get(str(item.get("key", "")), null)
		var ok := _is_correct(item, chosen)
		if ok:
			corrects[group] = int(corrects[group]) + 1
			points[group] = float(points[group]) + float(item.get("points", 0.0))
		elif bool(item.get("isCriticalRule", false)):
			critical_failed.append(str(item.get("id", "")))
	var groups := {}
	var total := 0.0
	for group in T.GROUP_ORDER:
		var group_points := snappedf(float(points.get(group, 0.0)), 0.1)
		total += group_points
		groups[group] = {
			"correct": int(corrects.get(group, 0)),
			"total": int(totals.get(group, 0)),
			"points": group_points,
			"max": T.group_points(group)
		}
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
		"languages": [str(paper.get("language", ""))],
		"score": total,
		"groups": groups,
		"critical_failed": critical_failed,
		"critical_total": critical_total,
		"anomaly": anomaly,
		"decision": decision,
		"elapsed": maxi(0, elapsed_seconds),
		"recycled": int(paper.get("recycled", 0))
	}


static func cert_code(seed: int) -> String:
	var value := absi(seed)
	var tail := ""
	const ALPHABET := "0123456789ABCDEF"
	for i in 4:
		tail += ALPHABET.substr((value >> (i * 3)) % ALPHABET.length(), 1)
	return "RV-" + tail
