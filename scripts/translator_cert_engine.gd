class_name TranslatorCertEngine
extends RefCounted

# Toàn bộ phép tính thuần của module Chứng chỉ Dịch giả: bốc đề, chấm điểm,
# rubric 4 tiêu chí, vùng biên, cooldown và mã chứng chỉ. Không đọc/ghi save.

const T = preload("res://scripts/translator_cert_types.gd")
const Bank = preload("res://scripts/cert_question_bank.gd")

const VN_BASE := {
	"à": "a", "á": "a", "ạ": "a", "ả": "a", "ã": "a",
	"â": "a", "ầ": "a", "ấ": "a", "ậ": "a", "ẩ": "a", "ẫ": "a",
	"ă": "a", "ằ": "a", "ắ": "a", "ặ": "a", "ẳ": "a", "ẵ": "a",
	"è": "e", "é": "e", "ẹ": "e", "ẻ": "e", "ẽ": "e",
	"ê": "e", "ề": "e", "ế": "e", "ệ": "e", "ể": "e", "ễ": "e",
	"ì": "i", "í": "i", "ị": "i", "ỉ": "i", "ĩ": "i",
	"ò": "o", "ó": "o", "ọ": "o", "ỏ": "o", "õ": "o",
	"ô": "o", "ồ": "o", "ố": "o", "ộ": "o", "ổ": "o", "ỗ": "o",
	"ơ": "o", "ờ": "o", "ớ": "o", "ợ": "o", "ở": "o", "ỡ": "o",
	"ù": "u", "ú": "u", "ụ": "u", "ủ": "u", "ũ": "u",
	"ư": "u", "ừ": "u", "ứ": "u", "ự": "u", "ử": "u", "ữ": "u",
	"ỳ": "y", "ý": "y", "ỵ": "y", "ỷ": "y", "ỹ": "y",
	"đ": "d"
}

const EN_STOPWORDS := ["the", "and", "was", "were", "that", "with", "his", "her", "had", "have", "from", "they", "this", "there", "then", "she", "him", "its"]
const MACHINE_PATTERNS := ["của của", "và và", "đã đã", "là là", "một một", "được được", "cho cho", "trong trong"]


static func now_unix() -> int:
	return int(Time.get_unix_time_from_system())


static func count_words(text: String) -> int:
	var cleaned := text.strip_edges()
	if cleaned.is_empty():
		return 0
	var total := 0
	var in_word := false
	for ch in cleaned:
		var is_space := ch == " " or ch == "\n" or ch == "\t" or ch == "\r"
		if is_space:
			in_word = false
		elif not in_word:
			in_word = true
			total += 1
	return total


static func strip_diacritics(text: String) -> String:
	var out := ""
	var lower := text.to_lower()
	for i in lower.length():
		var ch := lower.substr(i, 1)
		out += str(VN_BASE.get(ch, ch))
	return out


static func normalize(text: String) -> String:
	var base := strip_diacritics(text)
	var kept := ""
	for i in base.length():
		var ch := base.substr(i, 1)
		if ch >= "a" and ch <= "z":
			kept += ch
		elif ch >= "0" and ch <= "9":
			kept += ch
		else:
			kept += " "
	while kept.contains("  "):
		kept = kept.replace("  ", " ")
	return kept.strip_edges()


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


static func draw_exam(pair: String, seen: Array, seed: int) -> Dictionary:
	var items := Bank.items_for(pair)
	if items.is_empty():
		return {"ok": false, "message": "Cặp ngôn ngữ này chưa mở đề."}
	var rng := _rng(seed)
	var paper: Array = []
	var recycled := 0
	var seen_set := {}
	for key in seen:
		seen_set[str(key)] = true
	for part in T.PART_ORDER:
		var need := int(T.PART_COUNTS.get(part, 0))
		var pool: Array = []
		for item in items:
			if str(item.get("part", "")) == part:
				pool.append(item)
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
		var taken := 0
		for item in ordered:
			if taken >= need:
				break
			var item_id := str(item.get("id", ""))
			if part == T.PART_PRACTICE:
				paper.append({
					"key": "%s#0" % item_id,
					"item_id": item_id,
					"part": part,
					"variant": "source",
					"prompt": "Dịch đoạn văn sang tiếng Việt.",
					"tag": "Thực hành dịch",
					"source": str(item.get("source", "")),
					"note": "",
					"machine": "",
					"genre": str(item.get("genre", "")),
					"options": [],
					"answer": -1,
					"explain": "",
					"seen_key": "%s#0" % item_id
				})
				taken += 1
				continue
			var variants := Bank.variants_for(item)
			var variant_index := 0
			if seen_set.has(item_id + "#0") and not seen_set.has(item_id + "#1"):
				variant_index = 1
			elif not seen_set.has(item_id + "#0") and seen_set.has(item_id + "#1"):
				variant_index = 0
			elif seen_set.has(item_id + "#0") and seen_set.has(item_id + "#1"):
				variant_index = rng.randi_range(0, 1)
				recycled += 1
			else:
				variant_index = rng.randi_range(0, 1)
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
				"part": part,
				"variant": str(variant.get("id", "best")),
				"prompt": str(variant.get("prompt", "")),
				"tag": str(variant.get("tag", "")),
				"source": str(item.get("source", "")),
				"note": str(item.get("note", "")),
				"machine": str(item.get("machine", "")),
				"genre": str(item.get("genre", "")),
				"options": options,
				"answer": answer_index,
				"explain": str(item.get("explain", "")),
				"seen_key": "%s#%d" % [item_id, variant_index]
			})
			taken += 1
	return {"ok": true, "pair": pair, "items": paper, "recycled": recycled, "seed": seed}


static func practice_item(paper: Dictionary, item_id: String) -> Dictionary:
	for entry in paper.get("items", []):
		if str(entry.get("item_id", "")) == item_id and str(entry.get("part", "")) == T.PART_PRACTICE:
			return Bank.item_by_id(str(paper.get("pair", "")), item_id)
	return {}


static func _match_terms(text_norm: String, terms: Array) -> int:
	var hits := 0
	for term in terms:
		var needle := normalize(str(term))
		if needle.is_empty():
			continue
		if text_norm.contains(needle):
			hits += 1
	return hits


static func _count_sentences(text: String) -> int:
	var total := 0
	for ch in text:
		if ch == "." or ch == "!" or ch == "?" or ch == "…":
			total += 1
	return maxi(1, total)


static func _count_spans(text: String) -> int:
	var total := 0
	var chinese := false
	for ch in text:
		var is_cjk := false
		var code := ch.unicode_at(0)
		if (code >= 0x3040 and code <= 0x30FF) or (code >= 0x4E00 and code <= 0x9FFF) or (code >= 0xAC00 and code <= 0xD7AF):
			is_cjk = true
		if is_cjk:
			total += 1
	return total


static func rubric_score(text: String, item: Dictionary) -> Dictionary:
	var result := {"scores": {}, "total": 0, "flags": [], "words": count_words(text)}
	var scores := {}
	var flags: Array = []
	var cleaned := text.strip_edges()
	var words := int(result["words"])
	var min_words := int(item.get("min_words", T.MIN_PRACTICE_WORDS))
	if cleaned.is_empty():
		for key in T.RUBRIC_ORDER:
			scores[key] = 0
		result["scores"] = scores
		result["flags"] = ["Chưa nhập bản dịch."]
		return result
	var text_norm := normalize(cleaned)
	var key_terms: Array = item.get("key_terms", [])
	var coverage := 0.0
	if not key_terms.is_empty():
		coverage = float(_match_terms(text_norm, key_terms)) / float(key_terms.size())

	# 1. Sát nghĩa & đầy đủ ý
	var length_ratio := clampf(float(words) / float(maxi(1, min_words)), 0.0, 1.0)
	var fidelity := int(round(25.0 * coverage * (0.62 + 0.38 * length_ratio)))
	if words < int(min_words * 0.5):
		fidelity = mini(fidelity, 7)
		flags.append("Bản dịch quá ngắn so với đoạn gốc")
	elif length_ratio < 1.0:
		flags.append("Có thể còn thiếu ý so với độ dài đoạn gốc")
	fidelity = clampi(fidelity, 0, 25)
	scores[T.RUBRIC_FIDELITY] = fidelity

	# 2. Tự nhiên & nhịp điệu
	var sentences := _count_sentences(cleaned)
	var avg_len := float(words) / float(sentences)
	var natural := 25
	if avg_len > 45.0:
		natural -= 7
		flags.append("Câu quá dài, nhịp đọc nặng")
	elif avg_len > 34.0:
		natural -= 4
	if avg_len < 7.0 and words >= 30:
		natural -= 5
		flags.append("Câu rời rạc, thiếu liên kết")
	if sentences <= 1 and words >= 60:
		natural -= 5
	var top_count := 0
	for word in text_norm.split(" ", false):
		var count := int(text_norm.count(" " + str(word) + " "))
		top_count = maxi(top_count, count)
	if words >= 40 and float(top_count) > float(words) * 0.11:
		natural -= 3
		flags.append("Lặp từ quá nhiều")
	natural = clampi(natural, 0, 25)
	scores[T.RUBRIC_NATURAL] = natural

	# 3. Xưng hô, ngôi kể & sắc thái thể loại
	var voice := 17
	var tone_terms: Array = item.get("tone_terms", [])
	var tone_hits := _match_terms(text_norm, tone_terms)
	voice += mini(6, tone_hits * 3)
	var formal := 0
	for marker in ["nguoi", "ta", "han", "lao phu"]:
		if text_norm.contains(marker):
			formal += 1
	var modern := 0
	for marker in ["toi", "ban", "anh", "em"]:
		if text_norm.contains(marker):
			modern += 1
	if formal >= 2 and modern >= 2:
		voice -= 4
		flags.append("Xưng hô lẫn giữa cổ trang và hiện đại")
	voice += 2
	voice = clampi(voice, 0, 25)
	scores[T.RUBRIC_VOICE] = voice

	# 4. Không dịch máy thô cứng
	var machine := 25
	var leftover := 0
	for token in text_norm.split(" ", false):
		if EN_STOPWORDS.has(str(token)):
			leftover += 1
	if leftover > 0:
		machine -= mini(18, leftover * 6)
		flags.append("Còn %d từ nguồn chưa chuyển ngữ" % leftover)
	var cjk := _count_spans(cleaned)
	if cjk > 0:
		machine -= mini(15, 5 + cjk)
		flags.append("Còn ký tự gốc chưa dịch")
	for pattern in MACHINE_PATTERNS:
		if cleaned.to_lower().contains(pattern):
			machine -= 4
			flags.append("Lặp từ kiểu dịch máy: “%s”" % pattern)
	var longest := 0
	for chunk in cleaned.split("."):
		longest = maxi(longest, count_words(str(chunk)))
	if longest > 60:
		machine -= 5
		flags.append("Một câu dài bất thường, dấu hiệu ghép máy")
	machine = clampi(machine, 0, 25)
	scores[T.RUBRIC_NO_MACHINE] = machine

	var total := 0
	for key in T.RUBRIC_ORDER:
		total += int(scores.get(key, 0))
	result["scores"] = scores
	result["total"] = total
	result["flags"] = flags
	result["coverage"] = snappedf(coverage, 0.01)
	return result


static func critical_fail(scores: Dictionary) -> bool:
	for key in T.CRITICAL_CRITERIA:
		if int(scores.get(key, 0)) <= T.CRITICAL_LIMIT:
			return true
	return false


static func grade(paper: Dictionary, answers: Dictionary, practice_text: String, elapsed_seconds: int) -> Dictionary:
	var counts := {T.PART_CONTEXT: [0, 0], T.PART_MACHINE: [0, 0]}
	for entry in paper.get("items", []):
		var part := str(entry.get("part", ""))
		if part == T.PART_PRACTICE:
			continue
		if not counts.has(part):
			continue
		counts[part][1] = int(counts[part][1]) + 1
		var chosen := int(answers.get(str(entry.get("key", "")), -1))
		if chosen == int(entry.get("answer", -1)):
			counts[part][0] = int(counts[part][0]) + 1
	var context_correct := int(counts[T.PART_CONTEXT][0])
	var context_total := maxi(1, int(counts[T.PART_CONTEXT][1]))
	var machine_correct := int(counts[T.PART_MACHINE][0])
	var machine_total := maxi(1, int(counts[T.PART_MACHINE][1]))
	var practice := {}
	for entry in paper.get("items", []):
		if str(entry.get("part", "")) == T.PART_PRACTICE:
			practice = Bank.item_by_id(str(paper.get("pair", "")), str(entry.get("item_id", "")))
			break
	var rubric := rubric_score(practice_text, practice)
	var p1_points := snappedf(35.0 * float(context_correct) / float(context_total), 0.1)
	var p2_points := snappedf(25.0 * float(machine_correct) / float(machine_total), 0.1)
	var p3_points := snappedf(40.0 * float(rubric.get("total", 0)) / 100.0, 0.1)
	var total := snappedf(p1_points + p2_points + p3_points, 0.1)
	var flags: Array = []
	var anomaly := false
	var safe_elapsed := maxi(1, elapsed_seconds)
	if safe_elapsed < T.MIN_EXAM_SECONDS:
		anomaly = true
		flags.append("Thời gian làm bài dưới %d giây" % T.MIN_EXAM_SECONDS)
	var words := int(rubric.get("words", 0))
	if words > 0 and float(words) / float(safe_elapsed) > T.MAX_WORDS_PER_SECOND:
		anomaly = true
		flags.append("Tốc độ nhập văn bản bất thường")
	var critical := critical_fail(rubric.get("scores", {}))
	var decision := T.DECISION_FAIL
	if anomaly:
		decision = T.DECISION_ANOMALY
	elif critical:
		decision = T.DECISION_CRITICAL
	elif total >= T.PASS_SCORE:
		decision = T.DECISION_PASS
	elif total < T.FAIL_BELOW:
		decision = T.DECISION_FAIL
	else:
		decision = T.DECISION_BORDERLINE
	return {
		"pair": str(paper.get("pair", "")),
		"score": total,
		"parts": {
			T.PART_CONTEXT: {"correct": context_correct, "total": context_total, "points": p1_points, "max": 35.0},
			T.PART_MACHINE: {"correct": machine_correct, "total": machine_total, "points": p2_points, "max": 25.0},
			T.PART_PRACTICE: {"points": p3_points, "max": 40.0, "rubric_total": int(rubric.get("total", 0))}
		},
		"rubric": rubric,
		"critical": critical,
		"anomaly": anomaly,
		"flags": flags,
		"decision": decision,
		"elapsed": elapsed_seconds,
		"reviewers": []
	}


static func _reviewer_code(index: int, seed: int) -> String:
	const ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var value := absi(seed + index * 271)
	var out := ""
	for i in 3:
		out += ALPHABET.substr((value >> (i * 4)) % ALPHABET.length(), 1)
	return "LA-" + out


static func panel_review(result: Dictionary, seed: int) -> Dictionary:
	var base_scores: Dictionary = result.get("rubric", {}).get("scores", {})
	var rng := _rng(seed)
	var reviewers: Array = []
	var avg_scores := {}
	for key in T.RUBRIC_ORDER:
		avg_scores[key] = 0.0
	var tiers := [2, 3, 3]
	for i in 3:
		var scores := {}
		var total := 0
		for key in T.RUBRIC_ORDER:
			var drift := rng.randi_range(-2, 2)
			var value := clampi(int(base_scores.get(key, 0)) + drift, 0, 25)
			scores[key] = value
			total += value
			avg_scores[key] = float(avg_scores[key]) + float(value)
		reviewers.append({"code": _reviewer_code(i, seed), "tier": int(tiers[i]), "scores": scores, "total": total})
	var avg_rubric := {}
	var avg_total := 0.0
	for key in T.RUBRIC_ORDER:
		var value := snappedf(float(avg_scores[key]) / float(reviewers.size()), 0.1)
		avg_rubric[key] = value
		avg_total += value
	var parts: Dictionary = result.get("parts", {})
	var p1 := float(parts.get(T.PART_CONTEXT, {}).get("points", 0.0))
	var p2 := float(parts.get(T.PART_MACHINE, {}).get("points", 0.0))
	var final_total := snappedf(p1 + p2 + 40.0 * avg_total / 100.0, 0.1)
	var critical := critical_fail(avg_rubric.duplicate())
	var decision := T.DECISION_PANEL_PASS
	if critical or final_total < T.PASS_SCORE:
		decision = T.DECISION_PANEL_FAIL
	return {
		"reviewers": reviewers,
		"avg_rubric": avg_rubric,
		"avg_rubric_total": snappedf(avg_total, 0.1),
		"score": final_total,
		"decision": decision,
		"critical": critical,
		"anonymous": true
	}


static func resolve(result: Dictionary, seed: int) -> Dictionary:
	if str(result.get("decision", "")) != T.DECISION_BORDERLINE:
		return result
	var panel := panel_review(result, seed)
	var merged := result.duplicate(true)
	merged["score"] = panel.get("score", result.get("score", 0.0))
	merged["decision"] = panel.get("decision", T.DECISION_PANEL_FAIL)
	merged["reviewers"] = panel.get("reviewers", [])
	merged["panel"] = panel
	merged["critical"] = bool(panel.get("critical", false)) or bool(result.get("critical", false))
	return merged


static func cert_code(pair: String, seed: int) -> String:
	var prefix := T.pair_source(pair).to_upper()
	var value := absi(seed)
	var tail := ""
	const ALPHABET := "0123456789ABCDEF"
	for i in 4:
		tail += ALPHABET.substr((value >> (i * 3)) % ALPHABET.length(), 1)
	return "TC-%s-%s" % [prefix, tail]
