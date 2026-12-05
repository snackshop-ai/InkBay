class_name AuthorPublishEngine
extends RefCounted

# Toàn bộ hàm trong file này là hàm thuần: không đọc/ghi state, không phát INK.

static func to_cents(ink_amount: float) -> int:
	return int(round(maxf(0.0, ink_amount) * 100.0))

static func to_ink(cents: int) -> float:
	return snappedf(float(cents) / 100.0, 0.01)

static func refund_due_at(started_at: int) -> int:
	return started_at + AuthorPublishTypes.STORY_DEPOSIT_SECONDS

static func progress_ratio(escrow: Dictionary, now: int) -> float:
	var started_at := int(escrow.get("started_at", now))
	var due := int(escrow.get("refund_due_at", refund_due_at(started_at)))
	var span := maxi(1, due - started_at)
	return clampf(float(now - started_at) / float(span), 0.0, 1.0)

static func elapsed_days(escrow: Dictionary, now: int) -> int:
	var started_at := int(escrow.get("started_at", now))
	return clampi(int(floor(float(now - started_at) / 86400.0)), 0, AuthorPublishTypes.STORY_DEPOSIT_DAYS)

static func remaining_days(escrow: Dictionary, now: int) -> int:
	var due := int(escrow.get("refund_due_at", refund_due_at(int(escrow.get("started_at", now)))))
	return maxi(0, int(ceil(float(due - now) / 86400.0)))

static func refund_date_label(escrow: Dictionary, now: int) -> String:
	var due := int(escrow.get("refund_due_at", refund_due_at(int(escrow.get("started_at", now)))))
	return date_label(due)

static func date_label(unix_time: int) -> String:
	var date := Time.get_date_dict_from_unix_time(unix_time)
	return "%02d/%02d/%04d" % [int(date.day), int(date.month), int(date.year)]

static func validate_publish(draft: Dictionary, available_ink: float, already_funded: bool) -> String:
	var title := str(draft.get("title", "")).strip_edges()
	if title.length() < 3 or title.length() > 120:
		return "Tên truyện cần từ 3 đến 120 ký tự."
	var synopsis := str(draft.get("synopsis", "")).strip_edges()
	if synopsis.length() < 50:
		return "Tóm tắt cần ít nhất 50 ký tự để xuất bản."
	if str(draft.get("primary_genre", "")).strip_edges().is_empty():
		return "Hãy chọn thể loại chính."
	if not bool(draft.get("rights_confirmed", false)):
		return "Cần xác nhận quyền tác giả và quy tắc xuất bản."
	var origin := AuthorPublishTypes.normalize_origin(draft.get("origin", AuthorPublishTypes.ORIGINAL_CREATION))
	if origin == AuthorPublishTypes.WEB2_SOURCE:
		var source_error := validate_publish_source(origin, draft.get("web2_source", {}), str(draft.get("web2_code", "")))
		if not source_error.is_empty():
			return source_error
	var chapter_title := str(draft.get("chapter_title", "")).strip_edges()
	var chapter_body := str(draft.get("chapter_body", "")).strip_edges()
	if not chapter_title.is_empty() and chapter_body.length() < AuthorPublishTypes.MIN_CHAPTER_CHARS:
		return "Chương mở đầu cần ít nhất %d ký tự nội dung." % AuthorPublishTypes.MIN_CHAPTER_CHARS
	if not already_funded and available_ink + 0.000001 < AuthorPublishTypes.STORY_DEPOSIT_INK:
		var shortfall := AuthorPublishTypes.STORY_DEPOSIT_INK - available_ink
		return "Cần đủ 1.000 INK ký quỹ. Thiếu %s INK." % UiKit.token(shortfall)
	return ""

## Kiểm tra Khối Minh Bạch Nguồn Gốc Web2. Trả về "" khi hợp lệ.
static func validate_publish_source(origin: String, source: Variant, code: String = "") -> String:
	if AuthorPublishTypes.normalize_origin(origin) != AuthorPublishTypes.WEB2_SOURCE:
		return ""
	var source_error := StoryOriginEngine.validate_source(source)
	if not source_error.is_empty():
		return source_error
	var cleaned_code := code.strip_edges().to_upper().replace(" ", "")
	if not cleaned_code.is_empty() and (cleaned_code.length() < 6 or cleaned_code.length() > 24 or not _is_code(cleaned_code)):
		return "Mã xác minh (tùy chọn) gồm 6–24 chữ cái hoặc chữ số, đặt ở phần mô tả tài khoản Web2."
	return ""


static func validate_proof(origin: String, web2_title: String, web2_url: String, code: String) -> Dictionary:
	var normalized := AuthorPublishTypes.normalize_origin(origin)
	if normalized == AuthorPublishTypes.ORIGINAL_CREATION:
		return {
			"ok": true,
			"verified": true,
			"label": "Tự sáng tác",
			"reason": "Tác phẩm do bạn khai báo sáng tác mới; có thể bị tố cáo bản quyền lẫn quy chuẩn nội dung."
		}
	var source := {
		"platform": str(web2_title).strip_edges(),
		"url": str(web2_url).strip_edges(),
		"original_author": str(web2_title).strip_edges(),
		"rights_status": AuthorPublishTypes.WEB2_RIGHTS_STATUSES[1],
		"transparency_note": ""
	}
	var source_error := validate_publish_source(normalized, source, code)
	if not source_error.is_empty():
		return {"ok": false, "verified": false, "label": "Chưa đủ Khối Minh Bạch Nguồn", "reason": source_error}
	return {
		"ok": true,
		"verified": true,
		"label": "Nguồn Web2 minh bạch",
		"reason": "Đã khai báo nền tảng, liên kết, tác giả gốc và tình trạng quyền đăng."
	}


static func validate_origin_declaration(origin: String, source: Dictionary, code: String = "") -> Dictionary:
	var normalized := AuthorPublishTypes.normalize_origin(origin)
	if normalized == AuthorPublishTypes.ORIGINAL_CREATION:
		return {
			"ok": true,
			"verified": true,
			"label": "Tự sáng tác",
			"reason": "Cam kết tác phẩm do bạn sáng tác mới, chưa lấy từ nguồn Web2 khác."
		}
	var source_error := validate_publish_source(normalized, source, code)
	if not source_error.is_empty():
		return {"ok": false, "verified": false, "label": "Chưa đủ Khối Minh Bạch Nguồn", "reason": source_error}
	return {
		"ok": true,
		"verified": true,
		"label": "Nguồn Web2 minh bạch",
		"reason": "Đã khai báo %s · %s · quyền đăng: %s." % [
			str(source.get("platform", "")).strip_edges(),
			str(source.get("original_author", "")).strip_edges(),
			str(source.get("rights_status", "")).strip_edges()
		]
	}

static func _is_code(value: String) -> bool:
	for index in value.length():
		var ch := value.substr(index, 1)
		var upper := ch.to_upper()
		var is_letter := upper >= "A" and upper <= "Z"
		var is_digit := ch >= "0" and ch <= "9"
		if not is_letter and not is_digit:
			return false
	return true

static func proof_payload(origin: String, web2_title: String, web2_url: String, code: String) -> Dictionary:
	var normalized := AuthorPublishTypes.normalize_origin(origin)
	if normalized == AuthorPublishTypes.ORIGINAL_CREATION:
		return proof_payload_from_source(normalized, {}, code)
	var source := {
		"platform": str(web2_title).strip_edges(),
		"url": str(web2_url).strip_edges(),
		"original_author": str(web2_title).strip_edges(),
		"rights_status": AuthorPublishTypes.WEB2_RIGHTS_STATUSES[1],
		"transparency_note": ""
	}
	return proof_payload_from_source(normalized, source, code)


static func proof_payload_from_source(origin: String, source: Dictionary, code: String = "") -> Dictionary:
	var normalized := AuthorPublishTypes.normalize_origin(origin)
	var clean_source := StoryOriginEngine.source_payload(source, code)
	var check := validate_origin_declaration(normalized, clean_source, code)
	return {
		"origin": normalized,
		"verified": bool(check.get("verified", false)),
		"label": str(check.get("label", "Chưa đủ Khối Minh Bạch Nguồn")),
		"reason": str(check.get("reason", "")),
		"web2_title": str(clean_source.get("platform", "")),
		"web2_url": str(clean_source.get("url", "")),
		"web2_source": clean_source,
		"code": code.strip_edges().to_upper()
	}

static func story_meta(story: Dictionary) -> Dictionary:
	var secondary: Variant = story.get("secondary_genres", [])
	var tags: Variant = story.get("tags", [])
	var free_count := maxi(0, int(story.get("free_chapters_count", story.get("free_count", 0))))
	var chapter_price := maxf(0.0, float(story.get("default_chapter_price_leaf", story.get("price", 0.0))))
	return {
		"title": str(story.get("title", "")),
		"format": str(story.get("format", "NOVEL")),
		"genre": str(story.get("genre", story.get("primary_genre", ""))),
		"primary_genre": str(story.get("primary_genre", "")),
		"secondary_genres": secondary.duplicate() if typeof(secondary) == TYPE_ARRAY else [],
		"tags": tags.duplicate() if typeof(tags) == TYPE_ARRAY else [],
		"origin": str(story.get("origin", AuthorPublishTypes.ORIGINAL_CREATION)),
		"source_language": str(story.get("source_language", "vi")),
		"is_comic": bool(story.get("is_comic", str(story.get("format", "")) == "COMIC")),
		# Keep the pricing choices with the 365-day escrow snapshot so Studio can
		# show the exact terms even if the story is later removed from the catalog.
		"free_chapters_count": free_count,
		"free_count": free_count,
		"chapter_price_ink": chapter_price,
		"default_chapter_price_leaf": chapter_price,
		"price": int(roundf(chapter_price))
	}


static func new_escrow(story_id: String, title: String, author: String, author_user_id: String, proof: Dictionary, now: int, story_data: Dictionary = {}) -> Dictionary:
	return {
		"id": "esc_%s_%d" % [story_id, now],
		"story_id": story_id,
		"title": title,
		"story_meta": story_data.duplicate(true),
		"author": author,
		"author_user_id": author_user_id,
		"deposit_ink": AuthorPublishTypes.STORY_DEPOSIT_INK,
		"started_at": now,
		"refund_due_at": refund_due_at(now),
		"status": AuthorPublishTypes.STATUS_SAFE,
		"origin": str(proof.get("origin", AuthorPublishTypes.ORIGINAL_CREATION)),
		"web2_source": proof.get("web2_source", {}).duplicate(true) if typeof(proof.get("web2_source", {})) == TYPE_DICTIONARY else {},
		"proof": proof.duplicate(true),
		"notice": {},
		"appeal": {},
		"settlement": {},
		"refunded_at": 0,
		"resolved_at": 0
	}

static func split_even_cents(total_cents: int, count: int) -> Array:
	if count <= 0:
		return []
	var base := total_cents / count
	var remainder := total_cents - base * count
	var shares: Array = []
	for index in count:
		shares.append(base + (1 if index < remainder else 0))
	return shares

static func split_weighted_cents(total_cents: int, entries: Array) -> Array:
	if entries.is_empty():
		return []
	var total_weight := 0
	for entry in entries:
		total_weight += maxi(0, int(entry.get("weight_permille", 1000)))
	if total_weight <= 0:
		return split_even_cents(total_cents, entries.size())
	var shares: Array = []
	var remainders: Array = []
	var given := 0
	for index in entries.size():
		var weight := maxi(0, int(entries[index].get("weight_permille", 1000)))
		var numerator := total_cents * weight
		var share := numerator / total_weight
		shares.append(share)
		remainders.append([numerator - share * total_weight, index])
		given += share
	var leftover := total_cents - given
	remainders.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[0]) == int(b[0]):
			return int(a[1]) < int(b[1])
		return int(a[0]) > int(b[0])
	)
	for index in leftover:
		shares[int(remainders[index][1])] += 1
	return shares

static func distribution(verdict: String, with_appeal: bool, reporters: Array, moderators: Array) -> Dictionary:
	if verdict != AuthorPublishTypes.VERDICT_VIOLATION:
		return {
			"verdict": verdict,
			"with_appeal": with_appeal,
			"total_ink": 0.0,
			"story_deposit_refund_ink": AuthorPublishTypes.STORY_DEPOSIT_INK,
			"appeal_refund_ink": AuthorPublishTypes.APPEAL_DEPOSIT_INK if with_appeal else 0.0,
			"reporter_pool_ink": 0.0,
			"moderator_pool_ink": 0.0,
			"reporter_rows": [],
			"moderator_rows": []
		}
	var reporter_count := maxi(1, reporters.size())
	var total_cents := to_cents(AuthorPublishTypes.STORY_DEPOSIT_INK + (AuthorPublishTypes.APPEAL_DEPOSIT_INK if with_appeal else 0.0))
	var reporter_pool := int(round(float(total_cents) * AuthorPublishTypes.REPORTER_POOL_RATIO))
	var moderator_pool := total_cents - reporter_pool
	var reporter_shares := split_even_cents(reporter_pool, reporter_count)
	var moderator_shares := split_weighted_cents(moderator_pool, moderators)
	var reporter_rows: Array = []
	for index in reporter_shares.size():
		var reporter_name := "Người tố cáo %d" % (index + 1)
		if index < reporters.size():
			reporter_name = str(reporters[index].get("name", reporter_name))
		var share_ink := to_ink(int(reporter_shares[index]))
		reporter_rows.append({
			"name": reporter_name,
			"share_ink": share_ink,
			"refund_ink": AuthorPublishTypes.REPORT_DEPOSIT_INK,
			"total_ink": snappedf(share_ink + AuthorPublishTypes.REPORT_DEPOSIT_INK, 0.01)
		})
	var moderator_rows: Array = []
	for index in moderator_shares.size():
		var entry: Dictionary = moderators[index]
		var tier := int(entry.get("tier", 1))
		var share_ink := to_ink(int(moderator_shares[index]))
		moderator_rows.append({
			"anon_code": str(entry.get("anon_code", "C1-XXX")),
			"tier": tier,
			"weight": float(entry.get("weight_permille", 1000)) / 1000.0,
			"share_ink": share_ink,
			"stake_refund_ink": float(entry.get("stake_ink", AuthorPublishTypes.MODERATION_STAKE_INK)),
			"total_ink": snappedf(share_ink + float(entry.get("stake_ink", AuthorPublishTypes.MODERATION_STAKE_INK)), 0.01)
		})
	return {
		"verdict": verdict,
		"with_appeal": with_appeal,
		"total_ink": to_ink(total_cents),
		"story_deposit_refund_ink": 0.0,
		"appeal_refund_ink": 0.0,
		"reporter_pool_ink": to_ink(reporter_pool),
		"moderator_pool_ink": to_ink(moderator_pool),
		"reporter_rows": reporter_rows,
		"moderator_rows": moderator_rows,
		"reporter_total_ink": _sum_rows(reporter_rows, "share_ink"),
		"moderator_total_ink": _sum_rows(moderator_rows, "share_ink")
	}

static func _sum_rows(rows: Array, key: String) -> float:
	var total := 0
	for row in rows:
		total += to_cents(float(row.get(key, 0.0)))
	return to_ink(total)

static func consensus_percent(permille: int) -> int:
	return int(round(float(permille) / 10.0))
