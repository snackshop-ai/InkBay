class_name AssessmentEngine
extends RefCounted

# Toàn bộ logic của module Đánh giá Ngôn ngữ Bản địa là hàm thuần:
# không đọc file, không ghi trạng thái, không phụ thuộc thời gian hệ thống.
# AssessmentState truyền thời điểm `now`, seed và dữ liệu vào, rồi tự lưu kết quả.

const T = preload("res://scripts/assessment_types.gd")


# ---------------------------------------------------------------- tiện ích chuỗi

static func count_words(text: String) -> int:
	var cleaned := text.strip_edges()
	if cleaned.is_empty():
		return 0
	var total := 0
	for piece in cleaned.replace("\n", " ").replace("\t", " ").split(" ", false):
		if not str(piece).strip_edges().is_empty():
			total += 1
	return total


static func variant_key(question_id: String, variant_id: String) -> String:
	return "%s:%s" % [question_id, variant_id]


static func _rng(seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return rng


static func _code3(value: int) -> String:
	const ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var v: int = absi(value)
	var out := ""
	for _i in 3:
		out = ALPHABET.substr(v % ALPHABET.length(), 1) + out
		v = int(v / ALPHABET.length())
	return out


static func assessor_code(user_id: String) -> String:
	return "%s-%s" % [T.CODE_PREFIX, _code3(user_id.hash() ^ 0x2f61)]


static func exam_code(seed: int) -> String:
	return "%s-%s" % [T.CODE_PREFIX, _code3(seed * 7919 + 13)]


static func round1(value: float) -> float:
	return snappedf(value, 0.1)


static func format_clock(seconds: int) -> String:
	var safe := maxi(0, seconds)
	return "%02d:%02d" % [int(safe / 60), safe % 60]


static func format_span(seconds: int) -> String:
	var safe := maxi(0, seconds)
	var hours := int(safe / 3600)
	var minutes := int((safe % 3600) / 60)
	if hours > 0:
		return "%d giờ %02d phút" % [hours, minutes]
	if minutes > 0:
		return "%d phút" % minutes
	return "%d giây" % (safe % 60)


# ---------------------------------------------------------------- bốc đề động

static func draw_exam(bank: Array, seen: Array, bank_stats: Dictionary, seed: int, advanced: bool = false) -> Dictionary:
	var rng := _rng(seed)
	var used_question_ids := {}
	var collected: Array = []
	var recycled := 0

	var gates: Array = []
	for item in bank:
		if bool(item.get("gate", false)):
			gates.append(item)
	gates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("id", "")) < str(b.get("id", "")))
	for item in gates:
		var picked := _pick_variant(item, seen, rng)
		if picked.is_empty():
			continue
		recycled += int(picked.get("recycled", 0))
		used_question_ids[str(item.get("id", ""))] = true
		collected.append(_build_entry(item, picked["variant"], seed, int(picked.get("recycled", 0))))

	for part in T.PART_ORDER:
		var need := T.part_count(part)
		var have := 0
		for entry in collected:
			if str(entry.get("part", "")) == part:
				have += 1
		var pool: Array = []
		for item in bank:
			if str(item.get("part", "")) != part:
				continue
			if bool(item.get("gate", false)):
				continue
			if advanced != bool(item.get("advanced", false)):
				continue
			if used_question_ids.has(str(item.get("id", ""))):
				continue
			pool.append(item)
		for item in _rank_pool(pool, bank_stats, rng):
			if have >= need:
				break
			var picked := _pick_variant(item, seen, rng)
			if picked.is_empty():
				continue
			recycled += int(picked.get("recycled", 0))
			used_question_ids[str(item.get("id", ""))] = true
			collected.append(_build_entry(item, picked["variant"], seed, int(picked.get("recycled", 0))))
			have += 1

	var ordered: Array = []
	for part in T.PART_ORDER:
		for entry in collected:
			if str(entry.get("part", "")) == part:
				ordered.append(entry)
	for index in ordered.size():
		ordered[index]["index"] = index
	return {
		"questions": ordered,
		"seed": seed,
		"advanced": advanced,
		"recycled": recycled,
		"complete": ordered.size() == T.EXAM_QUESTION_COUNT
	}


static func _rank_pool(pool: Array, bank_stats: Dictionary, rng: RandomNumberGenerator) -> Array:
	var rows: Array = []
	for item in pool:
		var stat: Dictionary = bank_stats.get(str(item.get("id", "")), {})
		var exposure := int(stat.get("exposure", int(item.get("exposure_count", 0))))
		rows.append({"item": item, "key": exposure * 1000 + rng.randi_range(0, 999)})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["key"]) < int(b["key"]))
	var out: Array = []
	for row in rows:
		out.append(row["item"])
	return out


static func _pick_variant(item: Dictionary, seen: Array, rng: RandomNumberGenerator) -> Dictionary:
	var variants: Array = item.get("variants", [])
	if variants.is_empty():
		return {}
	var question_id := str(item.get("id", ""))
	var unseen: Array = []
	for variant in variants:
		if not seen.has(variant_key(question_id, str(variant.get("id", "")))):
			unseen.append(variant)
	var pool: Array = unseen if not unseen.is_empty() else variants
	var variant: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	return {"variant": variant, "recycled": 1 if unseen.is_empty() else 0}


static func _build_entry(item: Dictionary, variant: Dictionary, seed: int, recycled: int) -> Dictionary:
	var options: Array = variant.get("options", [])
	var correct := int(variant.get("answer", 0))
	var order: Array = []
	for index in options.size():
		order.append(index)
	var local := _rng(seed + str(item.get("id", "")).hash() + str(variant.get("id", "")).hash())
	for i in range(order.size() - 1, 0, -1):
		var j := local.randi_range(0, i)
		var tmp: int = order[i]
		order[i] = order[j]
		order[j] = tmp
	var shuffled: Array = []
	for index in order:
		shuffled.append(str(options[int(index)]))
	var mapped_correct := order.find(correct)
	return {
		"index": 0,
		"question_id": str(item.get("id", "")),
		"variant_id": str(variant.get("id", "")),
		"key": variant_key(str(item.get("id", "")), str(variant.get("id", ""))),
		"part": str(item.get("part", "")),
		"kind": str(item.get("kind", T.KIND_MCQ)),
		"topic": str(item.get("topic", "")),
		"prompt": str(item.get("prompt", "")),
		"context": str(variant.get("context", "")),
		"instruction": str(variant.get("instruction", "")),
		"options": shuffled,
		"correct_index": mapped_correct,
		"gate": bool(item.get("gate", false)),
		"gate_key": str(item.get("gate_key", "")),
		"explain": str(variant.get("explain", "")),
		"min_words": int(variant.get("min_words", T.MIN_ESSAY_WORDS)),
		"keywords": variant.get("keywords", []),
		"register_words": variant.get("register_words", []),
		"register_target": int(variant.get("register_target", 1)),
		"model_answer": str(variant.get("model_answer", "")),
		"partial_answer": str(variant.get("partial_answer", "")),
		"recycled": recycled
	}


# ---------------------------------------------------------------- chấm bài

static func _machine_hits(text: String) -> Array:
	var lowered := text.to_lower()
	var hits: Array = []
	for pattern in T.MACHINE_PATTERNS:
		if lowered.find(str(pattern)) >= 0:
			hits.append(str(pattern))
	return hits


static func _latin_word_ratio(text: String) -> float:
	var words := count_words(text)
	if words == 0:
		return 0.0
	var latin := 0
	for piece in text.replace("\n", " ").split(" ", false):
		var token := str(piece).strip_edges().strip_edges(false, true)
		if token.length() < 3:
			continue
		var pure_ascii := true
		for i in token.length():
			var code := token.unicode_at(i)
			if code > 127:
				pure_ascii = false
				break
		if pure_ascii:
			latin += 1
	return float(latin) / float(words)


static func score_essay(text: String, variant: Dictionary) -> Dictionary:
	var cleaned := text.strip_edges()
	var words := count_words(cleaned)
	var lowered := cleaned.to_lower()
	var keywords: Array = variant.get("keywords", [])
	var hits: Array = []
	for keyword in keywords:
		if lowered.find(str(keyword).to_lower()) >= 0:
			hits.append(str(keyword))
	var coverage := 1.0 if keywords.is_empty() else float(hits.size()) / float(keywords.size())
	var min_words := maxi(1, int(variant.get("min_words", T.MIN_ESSAY_WORDS)))
	var length_ratio := clampf(float(words) / float(min_words), 0.0, 1.0)
	var machine := _machine_hits(cleaned)
	var english_ratio := _latin_word_ratio(cleaned)
	var sentences := maxi(1, cleaned.count(".") + cleaned.count("!") + cleaned.count("?") + cleaned.count(";"))
	var punctuation := 0
	for mark in [",", ".", "!", "?", ";", ":"]:
		punctuation += cleaned.count(mark)

	var meaning := 0.0
	var natural := 0.0
	var register := 0.0
	var no_machine := 0.0
	if words > 0:
		meaning = 100.0 * (0.65 * coverage + 0.35 * length_ratio)
		natural = 100.0
		natural -= float(machine.size()) * 16.0
		natural -= maxf(0.0, 55.0 - float(words)) * 0.9
		natural -= maxf(0.0, 1.4 - float(punctuation) / float(sentences)) * 18.0
		natural = clampf(natural, 0.0, 100.0)
		var register_hits := 0
		for word in variant.get("register_words", []):
			if lowered.find(str(word).to_lower()) >= 0:
				register_hits += 1
		var target := maxi(1, int(variant.get("register_target", 1)))
		var honorific := clampf(float(register_hits) / float(target), 0.0, 1.0)
		register = 100.0 * (0.6 * honorific + 0.4 * length_ratio)
		no_machine = clampf(100.0 - float(machine.size()) * 22.0 - english_ratio * 45.0, 0.0, 100.0)

	var score := 0.0
	if words > 0:
		score = meaning * float(T.RUBRIC_WEIGHTS["meaning"])
		score += natural * float(T.RUBRIC_WEIGHTS["natural"])
		score += register * float(T.RUBRIC_WEIGHTS["register"])
		score += no_machine * float(T.RUBRIC_WEIGHTS["no_machine"])

	var notes: Array = []
	if words == 0:
		notes.append("Chưa nhập bài dịch.")
	else:
		if words < min_words:
			notes.append("Chỉ đạt %d/%d từ tối thiểu." % [words, min_words])
		if not hits.is_empty():
			notes.append("Giữ được ý: %s." % ", ".join(PackedStringArray(hits)))
		if not machine.is_empty():
			notes.append("Còn cụm dịch máy: %s." % ", ".join(PackedStringArray(machine)))
		if english_ratio > 0.15:
			notes.append("Lạm dụng từ tiếng Anh trong câu tiếng Việt.")
		if words >= min_words and machine.is_empty():
			notes.append("Độ dài và nhịp câu đạt yêu cầu.")

	return {
		"score": round1(clampf(score, 0.0, 100.0)),
		"words": words,
		"min_words": min_words,
		"meaning": round1(meaning),
		"natural": round1(natural),
		"register": round1(register),
		"no_machine": round1(no_machine),
		"keyword_hits": hits,
		"machine_hits": machine,
		"english_ratio": round1(english_ratio * 100.0),
		"notes": notes
	}


static func grade(session: Dictionary, answers: Array, essay: String, duration_seconds: int, prior_fails: int = 0) -> Dictionary:
	var questions: Array = session.get("questions", [])
	var part_earned := {T.PART_STYLE: [], T.PART_COMPARE: [], T.PART_VIOLATION: []}
	var gate_rows: Array = []
	var mcq_total := 0
	var mcq_correct := 0
	var essay_result: Dictionary = {}
	var incomplete := false

	for index in questions.size():
		var question: Dictionary = questions[index]
		var part := str(question.get("part", ""))
		if str(question.get("kind", T.KIND_MCQ)) == T.KIND_ESSAY:
			essay_result = score_essay(essay, question)
			part_earned[part].append(float(essay_result.get("score", 0.0)))
			if int(essay_result.get("words", 0)) == 0:
				incomplete = true
			continue
		mcq_total += 1
		var chosen := int(answers[index]) if index < answers.size() else -1
		var correct := chosen == int(question.get("correct_index", -1))
		if chosen < 0:
			incomplete = true
		if correct:
			mcq_correct += 1
		part_earned[part].append(100.0 if correct else 0.0)
		if bool(question.get("gate", false)):
			gate_rows.append({
				"key": str(question.get("gate_key", "")),
				"label": str(T.GATE_LABELS.get(str(question.get("gate_key", "")), str(question.get("topic", "Câu bắt buộc")))),
				"correct": correct,
				"chosen": chosen,
				"expected": int(question.get("correct_index", -1)),
				"explain": str(question.get("explain", ""))
			})

	var part_scores := {}
	for part in T.PART_ORDER:
		var scores: Array = part_earned.get(part, [])
		var total := 0.0
		for value in scores:
			total += float(value)
		part_scores[part] = round1(total / float(maxi(1, scores.size())))

	var score := 0.0
	for part in T.PART_ORDER:
		score += float(part_scores.get(part, 0.0)) * T.part_weight(part)
	score = round1(score)

	var gate_failed: Array = []
	for row in gate_rows:
		if not bool(row.get("correct", false)):
			gate_failed.append(row)

	var flags: Array = []
	if duration_seconds < T.MIN_DURATION_SECONDS:
		flags.append(T.FLAG_TOO_FAST)
	var essay_words := int(essay_result.get("words", 0))
	if essay_words > 0 and essay_words < T.ESSAY_MIN_WORDS_SPAN and mcq_total > 0 and mcq_correct >= mcq_total - 1:
		flags.append(T.FLAG_INCONSISTENT)
	if incomplete:
		flags.append(T.FLAG_INCOMPLETE)

	var verdict := T.VERDICT_FAIL
	var reason := ""
	var cooldown_hours := 0
	if flags.has(T.FLAG_TOO_FAST):
		reason = "Bài nộp chỉ mất %d giây cho 10 câu, dưới mức tối thiểu 90 giây. Hệ thống coi đây là dấu hiệu chấm ẩu và không công nhận kết quả." % duration_seconds
		cooldown_hours = T.COOLDOWN_FIRST_HOURS if prior_fails <= 0 else T.COOLDOWN_REPEAT_HOURS
	elif flags.has(T.FLAG_INCONSISTENT):
		reason = "Trắc nghiệm gần như tuyệt đối nhưng bài dịch tự luận chỉ %d từ: mâu thuẫn giữa hai phần, cần làm lại nghiêm túc." % essay_words
		cooldown_hours = T.COOLDOWN_FIRST_HOURS if prior_fails <= 0 else T.COOLDOWN_REPEAT_HOURS
	elif incomplete:
		reason = "Bài làm chưa hoàn thành đủ 10 câu hoặc chưa có đoạn dịch. Không tính là một lần trượt chính thức nên chưa áp dụng thời gian chờ."
	elif not gate_failed.is_empty():
		var labels: Array = []
		for row in gate_failed:
			labels.append(str(row.get("label", "")))
		reason = "Trượt cổng bắt buộc: %s. Sai một câu bắt buộc là chưa đạt, dù tổng điểm %.1f%%." % [", ".join(PackedStringArray(labels)), score]
		cooldown_hours = T.COOLDOWN_FIRST_HOURS if prior_fails <= 0 else T.COOLDOWN_REPEAT_HOURS
	elif score >= T.PASS_SCORE:
		verdict = T.VERDICT_PASS
		reason = "Tổng điểm %.1f%% >= 80%% và đúng 100%% câu bắt buộc. Đạt chuẩn toàn diện." % score
	elif score >= T.FAIL_SCORE:
		verdict = T.VERDICT_BORDERLINE
		reason = "Tổng điểm %.1f%% nằm trong vùng biên 75%%–79%% và đã qua đủ cổng bắt buộc. Bài được ẩn danh chuyển Nhóm Thẩm định Bậc 2 / Bậc 3 chấm chéo." % score
	else:
		reason = "Tổng điểm %.1f%% dưới 75%%. Cần ôn lại sắc thái, đối chiếu bản dịch và quy trình vi phạm trước khi thi lại." % score
		cooldown_hours = T.COOLDOWN_FIRST_HOURS if prior_fails <= 0 else T.COOLDOWN_REPEAT_HOURS

	return {
		"verdict": verdict,
		"verdict_label": str(T.VERDICT_LABELS.get(verdict, verdict)),
		"reason": reason,
		"score": score,
		"part_scores": part_scores,
		"gate_passed": gate_failed.is_empty(),
		"gate_rows": gate_rows,
		"gate_failed": gate_failed,
		"rubric": essay_result,
		"prefix": "",
		"flags": flags,
		"duration_seconds": duration_seconds,
		"mcq_total": mcq_total,
		"mcq_correct": mcq_correct,
		"cooldown_hours": cooldown_hours,
		"review": {},
		"final_verdict": verdict
	}


# ---------------------------------------------------------------- thăng / hạ bậc

static func accuracy(profile: Dictionary) -> float:
	var total := int(profile.get("cases_total", 0))
	if total <= 0:
		return 0.0
	return round1(float(profile.get("cases_correct", 0)) / float(total) * 100.0)


static func _row(label: String, current: String, target: String, ratio: float, met: bool) -> Dictionary:
	return {"label": label, "current": current, "target": target, "ratio": clampf(ratio, 0.0, 1.0), "met": met}


static func promotion_status(profile: Dictionary, pure_reader: bool, detailed: bool = false) -> Dictionary:
	var tier := int(profile.get("tier", T.TIER_NONE))
	var total := int(profile.get("cases_total", 0))
	var acc := accuracy(profile)
	var missed := int(profile.get("cases_missed", 0))
	var at_tier := int(profile.get("cases_in_tier", 0))
	var rows: Array = []
	var next_tier := tier
	var summary := ""
	if tier < T.TIER_1:
		next_tier = T.TIER_1
		var passed := bool(profile.get("exam_passed", false))
		rows.append(_row("Bài đánh giá ngôn ngữ >= 80% và đủ cổng", "Đã đạt" if passed else "Chưa đạt", "Bắt buộc", 1.0 if passed else 0.0, passed))
		summary = "Vượt bài đánh giá để mở Bậc 1."
	elif tier == T.TIER_1:
		next_tier = T.TIER_2
		rows.append(_row("Số ca thẩm định", "%d ca" % total, "%d ca" % T.B2_MIN_CASES, float(total) / float(T.B2_MIN_CASES), total >= T.B2_MIN_CASES))
		rows.append(_row("Độ chính xác / đồng thuận", "%.1f%%" % acc, "%.0f%%" % T.B2_MIN_ACCURACY, acc / T.B2_MIN_ACCURACY, acc >= T.B2_MIN_ACCURACY))
		rows.append(_row("Ca bỏ quá hạn", "%d ca" % missed, "0 ca", 1.0 if missed == 0 else 0.0, missed == 0))
		rows.append(_row("Độc giả thuần túy", "Đạt" if pure_reader else "Bị khóa", "Bắt buộc", 1.0 if pure_reader else 0.0, pure_reader))
		summary = "Đạt Bậc 1, 25 ca và 88% đồng thuận để lên Bậc 2."
	elif tier == T.TIER_2:
		next_tier = T.TIER_3
		rows.append(_row("Tổng số ca thẩm định", "%d ca" % total, "%d ca" % T.B3_MIN_CASES, float(total) / float(T.B3_MIN_CASES), total >= T.B3_MIN_CASES))
		rows.append(_row("Ca hoàn thành ở Bậc 2", "%d ca" % at_tier, "%d ca" % T.B3_MIN_CASES_AT_TIER, float(at_tier) / float(T.B3_MIN_CASES_AT_TIER), at_tier >= T.B3_MIN_CASES_AT_TIER))
		rows.append(_row("Độ chính xác", "%.1f%%" % acc, "%.0f%%" % T.B3_MIN_ACCURACY, acc / T.B3_MIN_ACCURACY, acc >= T.B3_MIN_ACCURACY))
		rows.append(_row("Bài kiểm tra nâng cao", "Đã qua" if bool(profile.get("advanced_passed", false)) else "Chưa làm", "Bắt buộc", 1.0 if bool(profile.get("advanced_passed", false)) else 0.0, bool(profile.get("advanced_passed", false))))
		rows.append(_row("Độc giả thuần túy", "Đạt" if pure_reader else "Bị khóa", "Bắt buộc", 1.0 if pure_reader else 0.0, pure_reader))
		summary = "Đạt Bậc 2, 50 ca, 93% và bài nâng cao để thành Thẩm định Cấp cao."
	else:
		next_tier = T.TIER_3
		summary = "Đang ở Bậc 3 Cấp cao: được chấm chéo vùng biên, phúc khảo và tranh chấp ngôn ngữ."

	var eligible := tier < T.TIER_3
	for row in rows:
		if not bool(row.get("met", false)):
			eligible = false
	var blocked := ""
	if not pure_reader and tier >= T.TIER_1:
		blocked = "Tài khoản mang huy hiệu Tác giả hoặc Dịch giả: chỉ giữ bậc hiện tại, không xét lên Bậc 2 / Bậc 3 và không nhận ca thẩm định chéo."
	elif tier == T.TIER_2 and not bool(profile.get("advanced_passed", false)):
		blocked = "Cần vượt bài kiểm tra nâng cao về sắc thái và thành ngữ trước khi xét Bậc 3."
	var result := {
		"tier": tier,
		"next_tier": next_tier,
		"rows": rows,
		"eligible": eligible,
		"blocked_reason": blocked,
		"summary": summary
	}
	if detailed:
		result["accuracy"] = acc
		result["cases_total"] = total
		result["cases_in_tier"] = at_tier
	return result


static func evaluate_tier(profile: Dictionary, pure_reader: bool, now: int, advanced_just_passed: bool = false) -> Dictionary:
	var tier := int(profile.get("tier", T.TIER_NONE))
	var acc := accuracy(profile)
	var total := int(profile.get("cases_total", 0))
	if tier >= T.TIER_3 and total >= 10 and acc < T.DEMOTE_B3_ACCURACY:
		return {"action": "demote", "from": tier, "to": T.TIER_2, "reason": "Độ chính xác %.1f%% dưới ngưỡng Bậc 3 (90%%)." % acc}
	if tier == T.TIER_2 and total >= 10 and acc < T.DEMOTE_B2_ACCURACY:
		return {"action": "demote", "from": tier, "to": T.TIER_1, "reason": "Độ chính xác %.1f%% dưới ngưỡng Bậc 2 (84%%)." % acc}
	var promo := promotion_status(profile, pure_reader)
	if promo.eligible and int(promo.next_tier) > tier:
		return {"action": "promote", "from": tier, "to": int(promo.next_tier), "reason": str(promo.summary), "advanced_just_passed": advanced_just_passed}
	return {"action": "none", "from": tier, "to": tier, "reason": ""}


static func suspension_for(profile: Dictionary, now: int) -> int:
	if int(profile.get("consecutive_timeouts", 0)) >= T.MAX_CONSECUTIVE_TIMEOUTS:
		var until := int(profile.get("timeout_lock_until", 0))
		if until <= now:
			return now + T.TIMEOUT_LOCK_HOURS * 3600
	return 0


# ---------------------------------------------------------------- thẩm định chéo

static func cross_review_plan(session: Dictionary, seed: int, bias: int = 0) -> Array:
	var base := float(session.get("score", 0.0))
	var offsets := [-2.4, 1.6, 3.2]
	var tiers := [T.TIER_2, T.TIER_3, T.TIER_2]
	var reviews: Array = []
	for index in T.REVIEW_MIN_REVIEWERS:
		var score := clampf(base + float(offsets[index]) + float(bias) * 1.6, 0.0, 100.0)
		reviews.append({
			"code": "%s-%s" % [T.CODE_PREFIX, _code3((seed + index * 131) ^ 0x51ab)],
			"tier": int(tiers[index]),
			"score": round1(score),
			"vote": "pass" if score >= T.REVIEW_PASS_SCORE else "reject"
		})
	return reviews


static func resolve_cross_review(reviews: Array) -> Dictionary:
	var passed := 0
	for review in reviews:
		if str(review.get("vote", "")) == "pass":
			passed += 1
	var ratio := float(passed) / float(maxi(1, reviews.size()))
	var ok := ratio >= T.REVIEW_AGREE_RATIO
	return {
		"passed": ok,
		"ratio": ratio,
		"reviews": reviews,
		"final_verdict": T.VERDICT_PASS if ok else T.VERDICT_FAIL,
		"note": "Hội đồng ẩn danh đồng thuận %d/%d phiếu ĐẠT (%.0f%%)." % [passed, reviews.size(), ratio * 100.0]
	}


# ---------------------------------------------------------------- vòng xoay ngân hàng đề

static func bank_anomalies(bank: Array, stats: Dictionary) -> Array:
	var rows: Array = []
	for item in bank:
		var question_id := str(item.get("id", ""))
		var stat: Dictionary = stats.get(question_id, {})
		var exposure := int(stat.get("exposure", 0))
		if exposure < 5:
			continue
		var correct := int(stat.get("correct", 0))
		var rate := float(correct) / float(exposure) * 100.0
		if rate < 40.0:
			rows.append({
				"id": question_id,
				"topic": str(item.get("topic", question_id)),
				"exposure": exposure,
				"accuracy": round1(rate),
				"flag": "Tỷ lệ trả lời đúng bất thường · rà lại đáp án"
			})
	return rows
