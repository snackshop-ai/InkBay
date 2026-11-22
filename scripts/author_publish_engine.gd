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
	var chapter_title := str(draft.get("chapter_title", "")).strip_edges()
	var chapter_body := str(draft.get("chapter_body", "")).strip_edges()
	if not chapter_title.is_empty() and chapter_body.length() < AuthorPublishTypes.MIN_CHAPTER_CHARS:
		return "Chương mở đầu cần ít nhất %d ký tự nội dung." % AuthorPublishTypes.MIN_CHAPTER_CHARS
	if not already_funded and available_ink + 0.000001 < AuthorPublishTypes.STORY_DEPOSIT_INK:
		var shortfall := AuthorPublishTypes.STORY_DEPOSIT_INK - available_ink
		return "Cần đủ 1.000 INK (10 Pi) ký quỹ. Thiếu %s INK." % UiKit.token(shortfall)
	return ""

static func validate_proof(origin: String, web2_title: String, web2_url: String, code: String) -> Dictionary:
	if origin == AuthorPublishTypes.ORIGIN_FIRST:
		return {
			"ok": true,
			"verified": true,
			"label": "Đã xác thực tác giả gốc",
			"reason": "Tác phẩm được khai báo viết lần đầu trên InkDAO; không có bản Web2 trùng nội dung."
		}
	var title := web2_title.strip_edges()
	var url := web2_url.strip_edges()
	var cleaned_code := code.strip_edges().to_upper().replace(" ", "")
	if title.length() < 3:
		return {"ok": false, "verified": false, "label": "Chưa xác thực chính chủ", "reason": "Nhập tên tác phẩm trên Web2 (ít nhất 3 ký tự)."}
	if not (url.begins_with("https://") and url.contains(".")) or url.length() < 12:
		return {"ok": false, "verified": false, "label": "Chưa xác thực chính chủ", "reason": "Liên kết Web2 phải là URL HTTPS hợp lệ."}
	if cleaned_code.length() < 6 or cleaned_code.length() > 24 or not _is_code(cleaned_code):
		return {"ok": false, "verified": false, "label": "Chưa xác thực chính chủ", "reason": "Mã xác minh gồm 6–24 chữ cái hoặc chữ số, đặt ở phần mô tả tài khoản Web2."}
	return {
		"ok": true,
		"verified": true,
		"label": "Đã xác thực tác giả gốc",
		"reason": "Mã %s sẽ được đối chiếu ở phần mô tả tài khoản Web2 trước khi gắn nhãn." % cleaned_code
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
	var check := validate_proof(origin, web2_title, web2_url, code)
	return {
		"origin": origin,
		"verified": bool(check.get("verified", false)),
		"label": str(check.get("label", "Chưa xác thực chính chủ")),
		"reason": str(check.get("reason", "")),
		"web2_title": web2_title.strip_edges(),
		"web2_url": web2_url.strip_edges(),
		"code": code.strip_edges().to_upper()
	}

static func new_escrow(story_id: String, title: String, author: String, author_user_id: String, proof: Dictionary, now: int) -> Dictionary:
	return {
		"id": "esc_%s_%d" % [story_id, now],
		"story_id": story_id,
		"title": title,
		"author": author,
		"author_user_id": author_user_id,
		"deposit_ink": AuthorPublishTypes.STORY_DEPOSIT_INK,
		"started_at": now,
		"refund_due_at": refund_due_at(now),
		"status": AuthorPublishTypes.STATUS_SAFE,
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
