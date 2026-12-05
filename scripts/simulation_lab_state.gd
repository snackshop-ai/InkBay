class_name SimulationLabState
extends RefCounted

## Isolated, deterministic-enough INKBAY rehearsal state. It never reads or
## writes production stores, wallets, certificates, reports, or transactions.
signal changed

const SAVE_PATH := "user://inkbay_sandbox/simulation_lab.json"
const SAVE_VERSION := 3
const INK_PER_PI := 100.0
const OPENING_INK := 2000.0
const REPORT_STAKE := 20.0
const REPORT_QUORUM := 5
const REPORT_WINDOW := 30 * 86400
const MODERATION_WINDOW := 48 * 3600
const REVIEW_WINDOW := 10 * 86400
const APPEAL_WINDOW := 72 * 3600
const STORY_STAKE := 1000.0
const STORY_LOCK := 90 * 86400
const APPEAL_STAKE := 100.0
const MODERATOR_STAKE := 5.0
const REVIEWER_STAKE := 2.0
const REWARD_REPORTER_RATIO := 0.20
const REWARD_MODERATOR_RATIO := 0.80
const REPORT_MIN_VOTES := 10
const REQUIRED_LANGUAGES := ["en", "vi", "zh", "ja", "ko", "es", "fr", "de", "pt", "ru", "id", "th"]

var accounts: Dictionary = {}
var account_order: Array = []
var current_account_id := ""
var stories: Array = []
var reports: Array = []
var review_sessions: Array = []
var translation_applications: Array = []
var notifications: Array = []
var journal: Array = []
var pending_reconciliation: Array = []
var system_balances := {"simulation_capital": 0.0, "platform_revenue": 0.0, "penalty_fund": 0.0, "unallocated": 0.0}
var virtual_now := 0
var real_epoch := 0
var sequence := 0
var initialized := false


func initialize() -> void:
	if initialized:
		return
	initialized = true
	if not _load():
		reset_simulation()


func reset_simulation() -> void:
	accounts.clear()
	account_order.clear()
	stories.clear()
	reports.clear()
	review_sessions.clear()
	translation_applications.clear()
	notifications.clear()
	journal.clear()
	pending_reconciliation.clear()
	sequence = 0
	initialized = true
	real_epoch = int(Time.get_unix_time_from_system())
	virtual_now = real_epoch
	system_balances = {"simulation_capital": 0.0, "platform_revenue": 0.0, "penalty_fund": 0.0, "unallocated": 0.0}
	_add_account("reader_tuan", "Tuấn", "reader")
	_add_account("reader_cuong", "Cường", "reader")
	for index in 5:
		_add_account("reader_%02d" % (index + 1), "Độc giả %02d" % (index + 1), "reader")
	_add_account("author_anh", "Anh", "author")
	_add_account("author_quoc", "Quốc", "author")
	_add_account("translator_thinh", "Thịnh", "translator", ["en"], ["vi->en"])
	_add_account("translator_toan", "Toàn", "translator", ["vi"], ["en->vi"])
	_add_account("moderator_dung", "Dũng", "moderator", ["vi"], [], ["vi"])
	for index in 10:
		_add_account("moderator_vi_%02d" % (index + 1), "Moderator VI %02d" % (index + 1), "moderator", ["vi"], [], ["vi"])
	_add_account("moderator_hoang", "Hoàng", "moderator", ["en"], [], ["en"])
	# 10 kiểm duyệt viên tiếng Việt bổ sung: 7 người Cấp 2, 3 người Cấp 3.
	# moderator_tier là bậc đích; hồ sơ "Cấp bậc" thật được leo qua đúng
	# cơ chế thăng cấp của ModeratorRankEngine khi app kích hoạt tài khoản.
	for index in 10:
		var mod_id := "moderator_vi_%02d" % (index + 11)
		_add_account(mod_id, "Moderator VI %02d" % (index + 11), "moderator", ["vi"], [], ["vi"])
		accounts[mod_id]["moderator_tier"] = 3 if index >= 7 else 2
	for index in 3:
		_add_account("moderator_en_%02d" % (index + 1), "Moderator EN %02d" % (index + 1), "moderator", ["en"], [], ["en"])
	_add_account("reviewer_thanh", "Thành", "reviewer", ["vi"], [], [], ["vi"])
	for index in 10:
		_add_account("reviewer_vi_%02d" % (index + 1), "Reviewer VI %02d" % (index + 1), "reviewer", ["vi"], [], [], ["vi"])
	_add_account("reviewer_binh", "Bình", "reviewer", ["en"], [], [], ["en"])
	for index in 10:
		_add_account("reviewer_vi_%02d" % (index + 11), "Reviewer VI %02d" % (index + 11), "reviewer", ["vi"], [], [], ["vi"])
	for index in 3:
		_add_account("reviewer_en_%02d" % (index + 1), "Reviewer EN %02d" % (index + 1), "reviewer", ["en"], [], [], ["en"])
	current_account_id = "reader_tuan"
	system_balances["simulation_capital"] = -OPENING_INK * float(accounts.size())
	_save()
	changed.emit()


func _add_account(id: String, display_name: String, role: String, native: Array = [], pairs: Array = [], moderator: Array = [], reviewer: Array = []) -> void:
	var inviter_code := _new_invite_code()
	accounts[id] = {
		"id": id, "name": display_name, "primary_role": role,
		"roles": ["reader", role] if role != "reader" else ["reader"],
		"native_languages": native.duplicate(), "native_status": _active_map(native),
		"translator_pairs": pairs.duplicate(), "moderator_languages": moderator.duplicate(),
		"reviewer_languages": reviewer.duplicate(), "reporter_tier": 1, "moderator_tier": 1, "reviewer_tier": 1,
		"has_author_badge": false, "has_translator_badge": false, "invite_code": inviter_code,
		"invited_by": "", "wallet": {"available": OPENING_INK, "story_escrow": 0.0,
		"translation_stake": 0.0, "report_stake": 0.0, "moderation_stake": 0.0,
		"appeal_stake": 0.0, "review_stake": 0.0, "author_revenue_locked": 0.0,
		"translator_revenue_locked": 0.0, "stake_locked": 0.0}
	}
	account_order.append(id)


func _active_map(codes: Array) -> Dictionary:
	var out := {}
	for code in codes:
		out[str(code).strip_edges().to_lower()] = "ACTIVE"
	return out


func _new_invite_code() -> String:
	var alphabet := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var attempt := ""
	var taken := {}
	for account in accounts.values():
		taken[str(account.get("invite_code", ""))] = true
	while true:
		attempt = ""
		for _char in 6:
			attempt += alphabet.substr(randi_range(0, alphabet.length() - 1), 1)
		if not taken.has(attempt):
			return attempt
	return ""


func account(id: String = "") -> Dictionary:
	var key := current_account_id if id.is_empty() else id
	return (accounts.get(key, {}) as Dictionary).duplicate(true)


func select_account(id: String) -> Dictionary:
	if not accounts.has(id):
		return _fail("Không tìm thấy tài khoản mô phỏng.")
	current_account_id = id
	_save()
	changed.emit()
	return {"ok": true, "account": account(id)}


func set_rank_tier(id: String, group: String, tier: int) -> Dictionary:
	if not accounts.has(id): return _fail("Không tìm thấy tài khoản mô phỏng.")
	if tier < 1 or tier > 3: return _fail("Cấp bậc mô phỏng phải từ 1 đến 3.")
	var key := ""
	match group:
		"reporter": key = "reporter_tier"
		"moderator": key = "moderator_tier"
		"reviewer": key = "reviewer_tier"
		_: return _fail("Nhóm cấp bậc không hợp lệ.")
	var row: Dictionary = accounts[id]
	if group == "moderator" and str(row.get("primary_role", "")) != "moderator": return _fail("Tài khoản không có chứng chỉ kiểm duyệt.")
	if group == "reviewer" and str(row.get("primary_role", "")) != "reviewer": return _fail("Tài khoản không có chứng chỉ đánh giá.")
	row[key] = tier
	accounts[id] = row
	_save_changed()
	return {"ok": true, "message": "Đã đặt cấp bậc mô phỏng cấp %d." % tier}


func role_label(id: String = "") -> String:
	var row := account(id)
	if bool(row.get("has_author_badge", false)) and bool(row.get("has_translator_badge", false)): return "Tác giả · Dịch giả"
	if bool(row.get("has_author_badge", false)): return "Tác giả"
	if bool(row.get("has_translator_badge", false)): return "Dịch giả"
	match str(row.get("primary_role", "reader")):
		"author": return "Tác giả"
		"translator": return "Dịch giả"
		"moderator": return "Kiểm duyệt viên"
		"reviewer": return "Người đánh giá"
		_: return "Độc giả"


func account_count() -> int:
	return accounts.size()


func self_check() -> Dictionary:
	var errors: Array[String] = []
	var counts := {"reader": 0, "author": 0, "translator": 0, "moderator": 0, "reviewer": 0}
	var codes := {}
	var no_audio_fields := true
	for id in account_order:
		if not accounts.has(id):
			errors.append("Tài khoản trong thứ tự không tồn tại: %s" % str(id))
			continue
		var row: Dictionary = accounts[id]
		var role := str(row.get("primary_role", ""))
		if counts.has(role): counts[role] = int(counts[role]) + 1
		var invite_code := str(row.get("invite_code", ""))
		if invite_code.length() != 6 or codes.has(invite_code): errors.append("Mã mời không đúng 6 ký tự hoặc bị trùng.")
		codes[invite_code] = true
		var native_status: Dictionary = row.get("native_status", {})
		for language in native_status.keys():
			if str(language) != str(language).to_lower() or str(language) not in REQUIRED_LANGUAGES:
				errors.append("Mã NATIVE không chuẩn ISO lowercase: %s" % str(id))
		for pair in row.get("translator_pairs", []):
			var direction := str(pair).split("->")
			if direction.size() != 2 or str(native_status.get(str(direction[1]).to_lower(), "")) != "ACTIVE":
				errors.append("Đích dịch thiếu NATIVE ACTIVE: %s" % str(id))
		var wallet: Dictionary = row.get("wallet", {})
		for value in wallet.values():
			if value == null or typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)):
				errors.append("Số dư rỗng/không hữu hạn: %s" % str(id))
			elif float(value) < -0.001:
				errors.append("Ví bị âm: %s" % str(id))
	for role in counts.keys():
		var expected := {"reader": 7, "author": 2, "translator": 2, "moderator": 25, "reviewer": 25}
		if int(counts[role]) != int(expected[role]): errors.append("Sai số lượng nhóm %s." % str(role))
	for entry in journal:
		var entry_total := 0.0
		for delta in entry.get("entries", []): entry_total += float(delta.get("amount", 0.0))
		if not bool(entry.get("balanced", false)) or absf(entry_total) > 0.001: errors.append("Bút toán mất cân bằng: %s" % str(entry.get("id", "")))
	for collection in [stories, reports, review_sessions, translation_applications, notifications, journal, pending_reconciliation]:
		if _contains_audio_field(collection):
			no_audio_fields = false
			errors.append("Phát hiện trường audio trong dữ liệu sandbox.")
			break
	var ledger := reconcile()
	if not bool(ledger.get("balanced", false)): errors.append("Tổng Ví/nguồn hệ thống không cân bằng.")
	return {"ok": errors.is_empty(), "account_count": accounts.size(), "groups": counts,
		"languages": REQUIRED_LANGUAGES.size(), "journal_entries": journal.size(),
		"no_audio_fields": no_audio_fields, "ledger": ledger, "errors": errors}


func _contains_audio_field(value: Variant) -> bool:
	if value is Dictionary:
		for key in value.keys():
			var normalized := str(key).strip_edges().to_lower()
			if normalized in ["audio", "audio_url", "audio_asset", "audio_file", "audio_path", "sound", "sound_url"]:
				return true
			if _contains_audio_field(value[key]):
				return true
	elif value is Array:
		for item in value:
			if _contains_audio_field(item):
				return true
	return false


func notifications_visible() -> Array:
	var out: Array = []
	for notice in notifications:
		if str(notice.get("user_id", "")) == current_account_id:
			out.append((notice as Dictionary).duplicate(true))
	return out


func opening_capital() -> float:
	return float(accounts.size()) * OPENING_INK


func wallet_summary(id: String = "") -> Dictionary:
	var row := account(id)
	var wallet: Dictionary = row.get("wallet", {})
	var locked := 0.0
	var user_id := current_account_id if id.is_empty() else id
	var pending := 0.0
	for key in wallet.keys():
		if str(key) != "available":
			locked += float(wallet[key])
	for item in pending_reconciliation:
		if str(item.get("account_id", "")) == user_id and str(item.get("status", "")) == "chờ đối soát bổ sung":
			pending += float(item.get("amount", 0.0))
	var available := float(wallet.get("available", 0.0))
	return {"available": available, "locked": locked, "pending": pending, "total": available + locked, "pi_floor": floori((available + locked) / INK_PER_PI)}


func system_summary() -> Dictionary:
	var available := 0.0
	var locked := 0.0
	for id in account_order:
		var summary := wallet_summary(str(id))
		available += float(summary.available)
		locked += float(summary.locked)
	var fund := float(system_balances.get("penalty_fund", 0.0))
	var platform := float(system_balances.get("platform_revenue", 0.0))
	return {"accounts": accounts.size(), "opening_capital": opening_capital(), "available": available,
		"locked": locked, "users_total": available + locked, "platform_revenue": platform,
		"penalty_fund": fund, "simulation_capital": float(system_balances.get("simulation_capital", 0.0)),
		"unallocated": float(system_balances.get("unallocated", 0.0)),
		"pi_floor": floori((available + locked) / INK_PER_PI),
		"pending_reconciliation": pending_reconciliation.size(), "events": journal.size()}


func reconcile() -> Dictionary:
	var total := float(system_balances.get("simulation_capital", 0.0))
	for key in system_balances.keys():
		if str(key) != "simulation_capital":
			total += float(system_balances[key])
	for id in account_order:
		for value in (accounts[id].get("wallet", {}) as Dictionary).values():
			total += float(value)
	return {"balanced": absf(total) < 0.001, "difference": snappedf(total, 0.01), "total_supply": opening_capital()}


func advance_hours(hours: float) -> Dictionary:
	if hours <= 0.0:
		return _fail("Nhập số giờ lớn hơn 0.")
	return _advance_seconds(int(round(hours * 3600.0)))


func advance_days(days: float) -> Dictionary:
	if days <= 0.0:
		return _fail("Nhập số ngày lớn hơn 0.")
	return _advance_seconds(int(round(days * 86400.0)))


func _advance_seconds(seconds: int) -> Dictionary:
	var before := virtual_now
	var target := virtual_now + maxi(1, seconds)
	var events: Array = []
	var immediate := _process_due_events()
	events.append_array(immediate)
	var steps := 0
	while steps < 512:
		var due_at := _next_due_time(target)
		if due_at < 0: break
		virtual_now = maxi(virtual_now, due_at)
		var due_events := _process_due_events()
		events.append_array(due_events)
		steps += 1
		if due_events.is_empty(): break
	virtual_now = target
	events.append_array(_process_due_events())
	_save()
	changed.emit()
	return {"ok": true, "elapsed_seconds": virtual_now - before, "virtual_now": virtual_now, "processed": events, "event_steps": steps}


func advance_clock_only(seconds: int) -> void:
	virtual_now += maxi(0, seconds)
	_save()
	changed.emit()


func reset_clock_to_now() -> void:
	virtual_now = int(Time.get_unix_time_from_system())
	_save()
	changed.emit()


func _next_due_time(target: int) -> int:
	var next_due := -1
	for story in stories:
		if str(story.get("escrow_status", "")) == "locked":
			next_due = _minimum_due(next_due, int(story.get("escrow_due", 0)), target)
		for revenue in story.get("revenue_locks", []):
			if str(revenue.get("status", "")) == "locked":
				next_due = _minimum_due(next_due, int(revenue.get("due_at", 0)), target)
	for application in translation_applications:
		if str(application.get("status", "")) == "accepted":
			next_due = _minimum_due(next_due, int(application.get("contract_until", 0)), target)
	for session in review_sessions:
		if str(session.get("status", "")) == "open":
			next_due = _minimum_due(next_due, int(session.get("deadline", 0)), target)
	for report in reports:
		if bool(report.get("deleted", false)): continue
		match str(report.get("stage", "")):
			"collect": next_due = _minimum_due(next_due, int(report.get("collect_deadline", 0)), target)
			"moderation": next_due = _minimum_due(next_due, int(report.get("deadline", 0)), target)
			"appeal": next_due = _minimum_due(next_due, int(report.get("appeal_deadline", 0)), target)
			"appeal_review":
				var review_due := int(report.get("review_deadline", 0))
				if review_due > 0: next_due = _minimum_due(next_due, review_due, target)
	for item in pending_reconciliation:
		if str(item.get("status", "")) == "chờ đối soát bổ sung" and str(item.get("type", "")) != "author_recovery":
			next_due = _minimum_due(next_due, int(item.get("due_at", 0)), target)
	return next_due


func _minimum_due(current_due: int, candidate: int, target: int) -> int:
	if candidate <= virtual_now or candidate > target: return current_due
	if current_due < 0 or candidate < current_due: return candidate
	return current_due


func _process_due_events() -> Array:
	var processed: Array = []
	for story in stories:
		if str(story.get("escrow_status", "")) == "locked" and int(story.get("escrow_due", 0)) <= virtual_now:
			var owner := str(story.get("author_id", ""))
			var amount := float(story.get("escrow_ink", STORY_STAKE))
			var result := _move(owner, "story_escrow", owner, "available", amount, "story_escrow_refund", "Hoàn cọc tác phẩm 90 ngày · %s" % str(story.get("title", "")), str(story.get("id", "")))
			if bool(result.get("ok", false)):
				story["escrow_status"] = "refunded"
				story["escrow_refunded_at"] = virtual_now
				processed.append("Hoàn %s INK cọc tác phẩm cho %s" % [_ink(amount), str(accounts.get(owner, {}).get("name", owner))])
		for revenue in story.get("revenue_locks", []):
			if str(revenue.get("status", "")) != "locked" or int(revenue.get("due_at", 0)) > virtual_now:
				continue
			var revenue_amount := float(revenue.get("amount", 0.0))
			var revenue_owner := str(revenue.get("account_id", ""))
			var bucket := str(revenue.get("bucket", "author_revenue_locked"))
			if bool(_move(revenue_owner, bucket, revenue_owner, "available", revenue_amount, "revenue_released", "Mở khóa doanh thu sau 90 ngày", str(story.get("id", ""))).get("ok", false)):
				revenue["status"] = "released"
				revenue["released_at"] = virtual_now
				processed.append("Mở khóa %s INK doanh thu" % _ink(revenue_amount))
	for application in translation_applications:
		if str(application.get("status", "")) != "accepted" or int(application.get("contract_until", 0)) > virtual_now:
			continue
		var translator_id := str(application.get("translator_id", ""))
		var deposit := float(application.get("deposit", 200.0))
		if bool(_move(translator_id, "translation_stake", translator_id, "available", deposit,
			"translator_deposit_refund", "Hoàn cọc hợp đồng dịch đủ 90 ngày", str(application.get("id", ""))).get("ok", false)):
			application["status"] = "completed"
			application["settled_at"] = virtual_now
			for story in stories:
				for translation in story.get("translations", []):
					if str(translation.get("application_id", "")) == str(application.get("id", "")):
						translation["status"] = "completed"
			processed.append("Hoàn 200 INK cọc hợp đồng dịch đủ 90 ngày")
	for session in review_sessions:
		if str(session.get("status", "")) != "open" or int(session.get("deadline", 0)) > virtual_now:
			continue
		var settled := _settle_review(session)
		if bool(settled.get("ok", false)):
			processed.append("Đóng phiên đánh giá 10 ngày")
	for report in reports:
		if bool(report.get("deleted", false)) or str(report.get("stage", "")) in ["closed_clean", "closed_violation", "dismissed"]:
			continue
		var stage := str(report.get("stage", ""))
		if stage == "collect" and int(report.get("collect_deadline", 0)) <= virtual_now:
			_refund_report_stakes(report, "Hết cửa sổ gom tố cáo 30 ngày")
			report["stage"] = "dismissed"
			report["closed_at"] = virtual_now
			processed.append("Đóng tố cáo hết hạn và hoàn cọc")
		elif stage == "moderation" and int(report.get("deadline", 0)) <= virtual_now:
			if int(report.get("extension_count", 0)) < 1:
				report["extension_count"] = 1
				report["deadline"] = virtual_now + MODERATION_WINDOW
				report["stage_note"] = "Gia hạn phiên kiểm duyệt tối đa một lần"
				processed.append("Gia hạn phiên kiểm duyệt 48 giờ một lần")
			elif (report.get("votes", []) as Array).size() < REPORT_MIN_VOTES:
				_refund_report_stakes(report, "Không đạt tối thiểu 10 phiếu sau gia hạn")
				report["stage"] = "dismissed"
				report["closed_at"] = virtual_now
				processed.append("Đóng phiên thiếu 10 phiếu; hoàn các khoản cọc")
			else:
				_close_initial_moderation(report)
				processed.append("Chốt vòng kiểm duyệt ban đầu")
		elif stage == "appeal" and int(report.get("appeal_deadline", 0)) <= virtual_now:
			_settle_violation(report, false)
			processed.append("Hết hạn khiếu nại; chốt và đối soát vi phạm")
		elif stage == "appeal_review" and int(report.get("review_deadline", 0)) > 0 and int(report.get("review_deadline", 0)) <= virtual_now:
			_close_appeal_review(report)
			processed.append("Chốt đánh giá lại khiếu nại")
	if not pending_reconciliation.is_empty():
		_process_pending_reconciliation(processed)
	return processed


func create_work(format: String, title: String, original_language: String, chapter_title: String, body: String, unlock_price: int = 8) -> Dictionary:
	var actor := _current()
	var kind := format.strip_edges().to_upper()
	var lang := original_language.strip_edges().to_lower()
	if kind not in ["NOVEL", "COMIC"]:
		return _fail("Chỉ tạo NOVEL hoặc COMIC dạng văn bản/tranh.")
	if lang not in REQUIRED_LANGUAGES:
		return _fail("Ngôn ngữ gốc phải là mã ISO lowercase được hỗ trợ.")
	if title.strip_edges().length() < 2 or chapter_title.strip_edges().is_empty() or body.strip_edges().length() < 20:
		return _fail("Cần tên tác phẩm, tên chương và nội dung tối thiểu 20 ký tự.")
	if unlock_price < 0:
		return _fail("Giá mở khóa không hợp lệ.")
	if float(actor.wallet.available) < STORY_STAKE:
		return _fail("Cần đủ 1,000 INK khả dụng để khóa cọc tác phẩm.")
	var id := _next_id("work")
	var lock_result := _move(current_account_id, "available", current_account_id, "story_escrow", STORY_STAKE,
		"story_escrow_lock", "Khóa cọc tác phẩm 90 ngày · %s" % title.strip_edges(), id)
	if not bool(lock_result.get("ok", false)):
		return lock_result
	var story := {"id": id, "title": title.strip_edges(), "format": kind, "original_language": lang,
		"author_id": current_account_id, "author_name": str(actor.get("name", "")), "status": "published",
		"escrow_ink": STORY_STAKE, "escrow_status": "locked", "escrow_due": virtual_now + STORY_LOCK,
		"created_at": virtual_now, "unlock_price": unlock_price, "chapters": [{"id": id + "_ch_1",
		"index": 1, "title": chapter_title.strip_edges(), "body": body.strip_edges(), "price": 0,
		"published_at": virtual_now, "free": true}], "translations": [], "revenue_locks": [], "purchases": []}
	stories.push_front(story)
	var row: Dictionary = accounts[current_account_id]
	row["has_author_badge"] = true
	var roles: Array = row.get("roles", [])
	if "author" not in roles: roles.append("author")
	row["roles"] = roles
	accounts[current_account_id] = row
	_add_notice(current_account_id, "Đã tạo tác phẩm và khóa 1,000 INK đến ngày đáo hạn 90 ngày.")
	_save()
	changed.emit()
	return {"ok": true, "message": "Đã tạo %s và khóa đúng 1,000 INK trong 90 ngày." % kind, "story": story.duplicate(true)}


func publish_chapter(story_id: String, title: String, body: String, price: int) -> Dictionary:
	var story := _story(story_id)
	if story.is_empty() or str(story.get("author_id", "")) != current_account_id:
		return _fail("Chỉ chủ tác phẩm được đăng chương.")
	if title.strip_edges().is_empty() or body.strip_edges().length() < 20 or price < 0:
		return _fail("Tên chương/nội dung hoặc giá mở khóa chưa hợp lệ.")
	var chapters: Array = story.get("chapters", [])
	var index := chapters.size() + 1
	chapters.append({"id": story_id + "_ch_%d" % index, "index": index, "title": title.strip_edges(),
		"body": body.strip_edges(), "price": price, "published_at": virtual_now, "free": price == 0})
	story["chapters"] = chapters
	_save_changed()
	return {"ok": true, "message": "Đã đăng chương %d." % index}


func unlock_chapter(story_id: String, chapter_index: int, translation_id: String = "") -> Dictionary:
	var story := _story(story_id)
	if story.is_empty():
		return _fail("Không tìm thấy tác phẩm.")
	if str(story.get("author_id", "")) == current_account_id:
		return _fail("Tác giả không cần tự mở khóa chương của mình.")
	var chapter := _chapter(story, chapter_index)
	if chapter.is_empty():
		return _fail("Không tìm thấy chương.")
	var translation: Dictionary = {}
	if not translation_id.is_empty():
		for item in story.get("translations", []):
			if str(item.get("id", "")) == translation_id and str(item.get("status", "")) in ["active", "warned", "completed"]:
				translation = item
				break
		if translation.is_empty(): return _fail("Bản dịch này hiện không thể mở khóa.")
	if bool(chapter.get("free", false)) or int(chapter.get("price", 0)) == 0:
		return {"ok": true, "message": "Chương miễn phí; không ghi giao dịch."}
	for purchase in story.get("purchases", []):
		if str(purchase.get("reader_id", "")) == current_account_id and str(purchase.get("chapter_id", "")) == str(chapter.get("id", "")) and str(purchase.get("translation_id", "")) == translation_id:
			return _fail("Tài khoản đã mở khóa chương này.")
	var price := int(chapter.get("price", 0))
	if float(_current().wallet.available) < float(price):
		return _fail("Số dư khả dụng không đủ.")
	var author_share := floorf(float(price) * 0.90)
	var invite_share := floorf(float(price) * 0.01) if not str(_current().get("invited_by", "")).is_empty() else 0.0
	var platform_share := float(price) - author_share - invite_share
	var revenue_owner := str(translation.get("translator_id", "")) if not translation.is_empty() else str(story.get("author_id", ""))
	var revenue_bucket := "translator_revenue_locked" if not translation.is_empty() else "author_revenue_locked"
	var entries: Array = [{"account_id": current_account_id, "bucket": "available", "amount": -float(price)},
		{"account_id": revenue_owner, "bucket": revenue_bucket, "amount": author_share},
		{"account_id": "SYS", "bucket": "platform_revenue", "amount": platform_share}]
	if invite_share > 0.0:
		entries.append({"account_id": str(_current().get("invited_by", "")), "bucket": "available", "amount": invite_share})
	var post := _post(entries, "chapter_unlock", "Mở khóa chương · %s" % str(chapter.get("title", "")), story_id)
	if not bool(post.get("ok", false)):
		return post
	var locks: Array = story.get("revenue_locks", [])
	locks.append({"account_id": revenue_owner, "bucket": revenue_bucket, "amount": author_share,
		"due_at": virtual_now + STORY_LOCK, "status": "locked"})
	story["revenue_locks"] = locks
	var purchases: Array = story.get("purchases", [])
	purchases.append({"reader_id": current_account_id, "chapter_id": str(chapter.get("id", "")),
		"chapter_index": chapter_index, "translation_id": translation_id, "target_language": str(translation.get("target_language", "")),
		"recipient_id": revenue_owner, "amount": price, "at": virtual_now, "refunded": false})
	story["purchases"] = purchases
	_save_changed()
	return {"ok": true, "message": "Đã mở khóa; 90% về tác giả/dịch giả, 1% người mời (nếu có), phần còn lại về nền tảng."}


func apply_translation(story_id: String, target_language: String, sample_translation: String) -> Dictionary:
	var story := _story(story_id)
	var target := target_language.strip_edges().to_lower()
	var actor := _current()
	var pair := "%s->%s" % [str(story.get("original_language", "")), target]
	if story.is_empty() or target not in REQUIRED_LANGUAGES:
		return _fail("Tác phẩm hoặc targetLanguage không hợp lệ.")
	if pair not in actor.get("translator_pairs", []):
		return _fail("Chứng chỉ dịch giả ACTIVE không khớp chiều %s." % pair)
	if str(actor.get("native_status", {}).get(target, "")) != "ACTIVE":
		return _fail("Ngôn ngữ đích phải thuộc danh sách NATIVE ACTIVE của user_id này.")
	if str(actor.get("primary_role", "")) != "translator" or sample_translation.strip_edges().length() < 40:
		return _fail("Cần tài khoản dịch giả đủ điều kiện và bản dịch thử tối thiểu 40 ký tự.")
	for app in translation_applications:
		if str(app.get("story_id", "")) == story_id and str(app.get("target_language", "")) == target and str(app.get("status", "")) in ["pending", "accepted", "completed", "violation_confirmed", "terminated"]:
			return _fail("Tác phẩm đã có một dịch giả cho ngôn ngữ này.")
	if float(actor.wallet.available) < 200.0:
		return _fail("Cần 200 INK khả dụng để đặt cọc dịch giả.")
	var id := _next_id("translation")
	var result := _move(current_account_id, "available", current_account_id, "translation_stake", 200.0,
		"translator_deposit_lock", "Cọc dịch giả 200 INK · %s" % str(story.title), id)
	if not bool(result.get("ok", false)):
		return result
	translation_applications.push_front({"id": id, "story_id": story_id, "translator_id": current_account_id,
		"target_language": target, "pair": pair, "sample": sample_translation.strip_edges(), "deposit": 200.0,
		"status": "pending", "created_at": virtual_now, "contract_until": 0})
	_save_changed()
	return {"ok": true, "message": "Đã nộp ứng tuyển dịch %s và khóa 200 INK." % pair}


func decide_translation(application_id: String, accept: bool) -> Dictionary:
	var application := _translation_application(application_id)
	if application.is_empty():
		return _fail("Không tìm thấy hồ sơ dịch.")
	var story := _story(str(application.get("story_id", "")))
	if str(story.get("author_id", "")) != current_account_id or str(application.get("status", "")) != "pending":
		return _fail("Chỉ tác giả được quyết định hồ sơ đang chờ.")
	var translator_id := str(application.get("translator_id", ""))
	if accept:
		application["status"] = "accepted"
		application["contract_until"] = virtual_now + 90 * 86400
		var translations: Array = story.get("translations", [])
		translations.append({"translator_id": translator_id, "target_language": str(application.get("target_language", "")),
			"status": "active", "application_id": application_id, "id": application_id,
			"body": str(application.get("sample", ""))})
		story["translations"] = translations
		_set_badge(translator_id, "has_translator_badge", true)
		_add_notice(translator_id, "Tác giả đã chấp nhận hợp đồng dịch.")
	else:
		application["status"] = "rejected"
		application["settled_at"] = virtual_now
		_move(translator_id, "translation_stake", translator_id, "available", float(application.get("deposit", 200.0)),
			"translator_deposit_refund", "Hoàn cọc hồ sơ dịch bị từ chối", application_id)
	_save_changed()
	return {"ok": true, "message": "Đã %s hồ sơ dịch." % ("chấp nhận" if accept else "từ chối và hoàn cọc")}


func start_review_session(story_id: String, reviewer_count: int = 1) -> Dictionary:
	var story := _story(story_id)
	if story.is_empty() or str(story.get("author_id", "")) != current_account_id:
		return _fail("Chỉ tác giả sở hữu tác phẩm được mở phiên đánh giá.")
	var count := clampi(reviewer_count, 1, 12)
	if float(_current().wallet.available) < 200.0:
		return _fail("Cần cọc nền 200 INK để tạo quỹ (200 + 2N) INK.")
	var id := _next_id("rating")
	var locked := _move(current_account_id, "available", current_account_id, "review_stake", 200.0,
		"review_pool_base_lock", "Cọc nền phiên đánh giá · quỹ (200 + 2N) INK", id)
	if not bool(locked.get("ok", false)):
		return locked
	var selected := _eligible_reviewers(str(story.get("original_language", "")), count, current_account_id)
	if selected.is_empty():
		_move(current_account_id, "review_stake", current_account_id, "available", 200.0, "review_pool_base_refund", "Hoàn cọc phiên không có người đánh giá", id)
		return _fail("Không có người đánh giá NATIVE ACTIVE phù hợp ngôn ngữ.")
	var session := {"id": id, "story_id": story_id, "owner_id": current_account_id,
		"reviewer_ids": selected, "votes": [], "base_pool": 200.0, "deadline": virtual_now + REVIEW_WINDOW,
		"status": "open", "created_at": virtual_now, "results": {}}
	for reviewer_id in selected:
		var stake := _move(reviewer_id, "available", reviewer_id, "review_stake", REVIEWER_STAKE,
			"reviewer_stake_lock", "Cọc đánh giá 2 INK · %s" % str(story.get("title", "")), id)
		if not bool(stake.get("ok", false)):
			for rollback_id in selected:
				if rollback_id == reviewer_id: break
				_move(rollback_id, "review_stake", rollback_id, "available", REVIEWER_STAKE, "reviewer_stake_refund", "Hoàn cọc phiên bị hủy", id)
			_move(current_account_id, "review_stake", current_account_id, "available", 200.0, "review_pool_base_refund", "Hoàn cọc phiên bị hủy", id)
			return stake
		_add_notice(reviewer_id, "Bạn được mời đánh giá một tác phẩm; phiên kéo dài 10 ngày.")
	review_sessions.push_front(session)
	_save_changed()
	return {"ok": true, "message": "Đã mở phiên 10 ngày với quỹ 200 + 2×%d INK." % selected.size(), "session": session.duplicate(true)}


func submit_review(session_id: String, score: int, comment: String) -> Dictionary:
	var session := _review_session(session_id)
	if session.is_empty() or str(session.get("status", "")) != "open" or current_account_id not in session.get("reviewer_ids", []):
		return _fail("Phiên đánh giá không mở cho tài khoản này.")
	var review_account := _current()
	var story := _story(str(session.get("story_id", "")))
	var language := str(story.get("original_language", "")).to_lower()
	if current_account_id == str(session.get("owner_id", "")) or str(review_account.get("primary_role", "")) != "reviewer" or language not in review_account.get("reviewer_languages", []) or str(review_account.get("native_status", {}).get(language, "")) != "ACTIVE":
		return _fail("Cần chứng chỉ đánh giá NATIVE ACTIVE đúng ngôn ngữ.")
	if virtual_now >= int(session.get("deadline", 0)) or score < 1 or score > 5 or comment.strip_edges().length() < 20:
		return _fail("Phiên đã hết hạn hoặc điểm/nhận xét không hợp lệ (nhận xét tối thiểu 20 ký tự).")
	for vote in session.get("votes", []):
		if str(vote.get("user_id", "")) == current_account_id:
			return _fail("Mỗi người chỉ gửi một phiếu đánh giá.")
	(session["votes"] as Array).append({"user_id": current_account_id, "score": score, "comment": comment.strip_edges(), "at": virtual_now})
	_save_changed()
	return {"ok": true, "message": "Đã ghi nhận phiếu đánh giá."}


func report_content(story_id: String, reason: String, evidence: String, content_language: String = "", translation_id: String = "") -> Dictionary:
	var story := _story(story_id)
	var actor := _current()
	if story.is_empty(): return _fail("Không tìm thấy tác phẩm.")
	var reported_translation: Dictionary = {}
	if not translation_id.is_empty():
		for translation in story.get("translations", []):
			if str(translation.get("id", "")) == translation_id and str(translation.get("status", "")) == "active":
				reported_translation = translation
				break
		if reported_translation.is_empty(): return _fail("Không tìm thấy bản dịch đang hoạt động để tố cáo.")
	if bool(actor.get("has_author_badge", false)) or bool(actor.get("has_translator_badge", false)):
		return _fail("Tài khoản có huy hiệu Tác giả/Dịch giả không đủ điều kiện tố cáo/kiểm duyệt.")
	if evidence.strip_edges().length() < 12 or reason.strip_edges().is_empty(): return _fail("Cần nhóm lý do và bằng chứng tối thiểu 12 ký tự.")
	var language := str(reported_translation.get("target_language", "")) if not reported_translation.is_empty() else str(story.get("original_language", ""))
	language = language.strip_edges().to_lower()
	if not content_language.is_empty() and content_language.strip_edges().to_lower() != language:
		return _fail("Ngôn ngữ tố cáo phải khớp bản gốc/bản dịch đang bị báo cáo.")
	if language not in REQUIRED_LANGUAGES: return _fail("Ngôn ngữ nội dung không hợp lệ.")
	var report := _active_report_for_content(story_id, translation_id)
	if not report.is_empty():
		if str(report.get("stage", "")) != "collect" or virtual_now >= int(report.get("collect_deadline", 0)):
			return _fail("Cửa sổ gom tố cáo đã đóng.")
		if str(report.get("reason", "")) != reason.strip_edges():
			return _fail("Đã có vụ tố cáo đang gom cho chính nội dung này.")
		for reporter in report.get("reporters", []):
			if str(reporter.get("user_id", "")) == current_account_id: return _fail("Tài khoản đã tố cáo vụ việc này.")
	else:
		report = {"id": _next_id("report"), "story_id": story_id, "story_title": str(story.get("title", "")),
			"author_id": str(story.get("author_id", "")), "content_language": language, "reason": reason.strip_edges(),
			"content_type": "translation" if not reported_translation.is_empty() else str(story.get("format", "NOVEL")),
			"translation_id": translation_id,
			"stage": "collect", "created_at": virtual_now, "collect_deadline": virtual_now + REPORT_WINDOW,
			"reporters": [], "votes": [], "review_votes": [], "extension_count": 0, "appeal_deadline": 0,
			"appeal": {}, "final_verdict": "", "deleted": false, "timeline": []}
		reports.push_front(report)
	var locked := _move(current_account_id, "available", current_account_id, "report_stake", REPORT_STAKE,
		"report_stake_lock", "Cọc tố cáo 20 INK · %s" % str(story.get("title", "")), str(report.get("id", "")))
	if not bool(locked.get("ok", false)):
		if (report.get("reporters", []) as Array).is_empty(): reports.erase(report)
		return locked
	(report["reporters"] as Array).append({"user_id": current_account_id, "anonymous": true, "at": virtual_now,
		"evidence": evidence.strip_edges(), "tier": int(actor.get("reporter_tier", 1)),
		"deposit": REPORT_STAKE, "settled": false, "correct": false})
	(report["timeline"] as Array).append({"at": virtual_now, "event": "report_submitted", "text": "Một độc giả gửi tố cáo ẩn danh."})
	if (report["reporters"] as Array).size() >= REPORT_QUORUM:
		report["stage"] = "moderation"
		report["deadline"] = virtual_now + MODERATION_WINDOW
		for id in account_order:
			if language in accounts[id].get("moderator_languages", []): _add_notice(str(id), "Một vụ tố cáo đã mở phiên kiểm duyệt 48 giờ.")
	_save_changed()
	return {"ok": true, "message": "Đã gửi tố cáo ẩn danh (%d/%d)." % [(report["reporters"] as Array).size(), REPORT_QUORUM], "report": report.duplicate(true)}


func cast_moderation_vote(report_id: String, verdict: String, note: String) -> Dictionary:
	return _cast_vote(report_id, verdict, note, false)


func cast_appeal_vote(report_id: String, verdict: String, note: String) -> Dictionary:
	return _cast_vote(report_id, verdict, note, true)


func _cast_vote(report_id: String, verdict: String, note: String, appeal_round: bool) -> Dictionary:
	var report := _report(report_id)
	var actor := _current()
	var stage := str(report.get("stage", ""))
	if report.is_empty() or verdict not in ["VIOLATION", "CLEAN"]: return _fail("Vụ việc hoặc kết luận không hợp lệ.")
	if (appeal_round and stage not in ["appeal_review", "appeal_review_pending"]) or (not appeal_round and stage != "moderation"):
		return _fail("Vụ việc không ở vòng bỏ phiếu này.")
	var vote_deadline := int(report.get("review_deadline", 0)) if appeal_round else int(report.get("deadline", 0))
	if vote_deadline > 0 and vote_deadline <= virtual_now: return _fail("Đã hết hạn bỏ phiếu cho vòng này.")
	if bool(actor.get("has_author_badge", false)) or bool(actor.get("has_translator_badge", false)):
		return _fail("Xung đột vai trò: !hasAuthorBadge && !hasTranslatorBadge là cổng bắt buộc.")
	if appeal_round and current_account_id not in report.get("reviewer_ids", []):
		return _fail("Tài khoản không nằm trong danh sách đánh giá lại của vụ việc.")
	var language := str(report.get("content_language", "")).strip_edges().to_lower()
	var native_status: Dictionary = actor.get("native_status", {})
	if str(actor.get("primary_role", "")) != "moderator" or language not in actor.get("moderator_languages", []) or str(native_status.get(language, "")) != "ACTIVE":
		return _fail("Cần chứng chỉ kiểm duyệt ACTIVE đúng ngôn ngữ nội dung.")
	if current_account_id == str(report.get("author_id", "")): return _fail("Tác giả không thể kiểm duyệt tác phẩm của mình.")
	for reporter in report.get("reporters", []):
		if str(reporter.get("user_id", "")) == current_account_id: return _fail("Người tố cáo không được bỏ phiếu kiểm duyệt.")
	if note.strip_edges().length() < 4: return _fail("Ghi căn cứ kiểm duyệt tối thiểu 4 ký tự.")
	var votes: Array = report.get("review_votes", []) if appeal_round else report.get("votes", [])
	for old in votes:
		if str(old.get("user_id", "")) == current_account_id: return _fail("Mỗi tài khoản chỉ bỏ một phiếu mỗi vòng.")
	var lock := _move(current_account_id, "available", current_account_id, "moderation_stake", MODERATOR_STAKE,
		"moderation_stake_lock", "Cọc kiểm duyệt 5 INK", report_id)
	if not bool(lock.get("ok", false)): return lock
	votes.append({"user_id": current_account_id, "verdict": verdict, "note": note.strip_edges(),
		"tier": int(actor.get("moderator_tier", 1)), "weight": _rank_weight(int(actor.get("moderator_tier", 1))),
		"at": virtual_now, "stake": MODERATOR_STAKE, "settled": false})
	(report["timeline"] as Array).append({"at": virtual_now, "event": "moderator_vote", "text": "Phiếu %s · %s" % [verdict, note.strip_edges()]})
	if appeal_round: report["review_votes"] = votes
	else: report["votes"] = votes
	if appeal_round and votes.size() >= REPORT_MIN_VOTES:
		if _consensus_clean(votes):
			_refund_reporter_and_initial_votes(report)
			_refund_appeal(report)
			_finish_successful_appeal(report)
		else:
			_settle_violation(report, true)
	if not appeal_round and votes.size() >= REPORT_MIN_VOTES and _consensus_violation(votes):
		_open_appeal_window(report)
	_save_changed()
	return {"ok": true, "message": "Đã ghi nhận phiếu %s." % ("xét lại" if appeal_round else "kiểm duyệt")}


func file_appeal(report_id: String, reason: String, evidence: String) -> Dictionary:
	var report := _report(report_id)
	if report.is_empty() or str(report.get("stage", "")) != "appeal" or current_account_id != str(report.get("author_id", "")):
		return _fail("Chỉ tác giả được khiếu nại trong cửa sổ 72 giờ.")
	if virtual_now >= int(report.get("appeal_deadline", 0)) or reason.strip_edges().length() < 8 or evidence.strip_edges().length() < 12:
		return _fail("Khiếu nại đã hết hạn hoặc cần lý do/bằng chứng đầy đủ hơn.")
	var lock := _move(current_account_id, "available", current_account_id, "appeal_stake", APPEAL_STAKE,
		"appeal_stake_lock", "Cọc khiếu nại 100 INK", report_id)
	if not bool(lock.get("ok", false)): return lock
	report["appeal"] = {"reason": reason.strip_edges(), "evidence": evidence.strip_edges(), "deposit": APPEAL_STAKE, "filed_at": virtual_now}
	report["stage"] = "appeal_review"
	report["review_deadline"] = virtual_now + MODERATION_WINDOW
	(report["timeline"] as Array).append({"at": virtual_now, "event": "appeal_filed", "text": "Tác giả gửi khiếu nại và cọc 100 INK."})
	var eligible := _eligible_moderators(str(report.get("content_language", "")), report)
	# Reviewers are real simulation accounts; do not pre-cast or fabricate votes.
	report["reviewer_ids"] = eligible
	_add_notice(current_account_id, "Khiếu nại được chuyển Trung tâm kiểm duyệt đánh giá lại.")
	_save_changed()
	return {"ok": true, "message": "Đã nhận khiếu nại và giữ cọc 100 INK để đánh giá lại."}


func decide_translation_violation(report_id: String, action: String) -> Dictionary:
	var report := _report(report_id)
	if report.is_empty() or str(report.get("stage", "")) != "closed_violation" or str(report.get("content_type", "")) != "translation":
		return _fail("Chỉ có thể xử lý bản dịch sau kết luận vi phạm cuối cùng.")
	if current_account_id != str(report.get("author_id", "")):
		return _fail("Chỉ tác giả sở hữu tác phẩm được xử lý bản dịch.")
	var outcome := action.strip_edges().to_upper()
	if outcome not in ["WARN", "TERMINATE"]: return _fail("Chọn Nhắc nhở hoặc Chấm dứt hợp đồng.")
	var story := _story(str(report.get("story_id", "")))
	if story.is_empty(): return _fail("Không tìm thấy tác phẩm trong sandbox.")
	var translation: Dictionary = {}
	for item in story.get("translations", []):
		if str(item.get("id", "")) == str(report.get("translation_id", "")):
			translation = item
			break
	if translation.is_empty(): return _fail("Không tìm thấy bản dịch trong hợp đồng.")
	var translator_id := str(translation.get("translator_id", ""))
	var application := _translation_application(str(translation.get("application_id", "")))
	if outcome == "WARN":
		translation["status"] = "warned"
		translation["warning_count"] = int(translation.get("warning_count", 0)) + 1
		if not application.is_empty() and str(application.get("status", "")) == "violation_confirmed":
			if int(application.get("contract_until", 0)) <= virtual_now:
				application["status"] = "completed"
				var mature_deposit := float(application.get("deposit", 200.0))
				if float(_balance(translator_id, "translation_stake")) >= mature_deposit:
					_move(translator_id, "translation_stake", translator_id, "available", mature_deposit,
						"translator_deposit_refund", "Hoàn cọc dịch giả sau khi xử lý vi phạm", str(application.get("id", "")))
			else:
				application["status"] = "accepted"
		_add_notice(translator_id, "Tác giả đã gửi nhắc nhở về bản dịch; hợp đồng tiếp tục đến ngày đáo hạn.")
	else:
		translation["status"] = "terminated"
		translation["terminated_at"] = virtual_now
		if not application.is_empty():
			application["status"] = "terminated"
			application["settled_at"] = virtual_now
			var deposit := float(application.get("deposit", 200.0))
			if float(_balance(translator_id, "translation_stake")) >= deposit:
				_move(translator_id, "translation_stake", translator_id, "available", deposit,
					"translator_deposit_refund", "Hoàn cọc khi chấm dứt hợp đồng dịch", str(application.get("id", "")))
		_add_notice(translator_id, "Tác giả đã chấm dứt hợp đồng dịch sau kết luận kiểm duyệt.")
	report["translator_action"] = outcome
	report["translator_action_at"] = virtual_now
	_add_notice(current_account_id, "Đã cập nhật quyết định xử lý bản dịch tại mục Dịch thuật / Sáng tác.")
	_save_changed()
	return {"ok": true, "message": "Đã %s bản dịch theo quyết định của tác giả." % ("nhắc nhở dịch giả" if outcome == "WARN" else "chấm dứt hợp đồng")}


func invite_link(code: String) -> Dictionary:
	var actor := _current()
	if not str(actor.get("invited_by", "")).is_empty(): return _fail("Mỗi tài khoản chỉ liên kết mã mời một lần.")
	for id in account_order:
		if id != current_account_id and str(accounts[id].get("invite_code", "")) == code.strip_edges().to_upper():
			var row: Dictionary = accounts[current_account_id]
			row["invited_by"] = id
			accounts[current_account_id] = row
			_save_changed()
			return {"ok": true, "message": "Đã liên kết mã mời."}
	return _fail("Mã mời không tồn tại hoặc không thể tự mời.")


func start_review_rating(session_id: String, score: int, comment: String) -> Dictionary:
	var session := _review_session(session_id)
	if session.is_empty() or str(session.get("status", "")) != "open" or current_account_id not in session.get("reviewer_ids", []):
		return _fail("Phiên đánh giá không dành cho tài khoản này.")
	if score < 1 or score > 5 or comment.strip_edges().length() < 20: return _fail("Điểm phải từ 1–5 và nhận xét tối thiểu 20 ký tự.")
	for vote in session.get("votes", []):
		if str(vote.get("user_id", "")) == current_account_id: return _fail("Bạn đã đánh giá phiên này.")
	(session["votes"] as Array).append({"user_id": current_account_id, "score": score, "comment": comment.strip_edges(), "at": virtual_now})
	_save_changed()
	return {"ok": true, "message": "Đã lưu đánh giá."}


func time_label(at: int = 0) -> String:
	var stamp := virtual_now if at <= 0 else at
	return Time.get_datetime_string_from_unix_time(stamp, true)


func visible_journal(filter: String = "ALL") -> Array:
	var out: Array = []
	for row in journal:
		var direction := str(row.get("direction", "TRANSFER"))
		if filter == "ALL" or filter == direction:
			out.append((row as Dictionary).duplicate(true))
	return out


func stories_visible() -> Array:
	return stories.duplicate(true)


func reports_visible() -> Array:
	var out: Array = []
	for report in reports:
		if not bool(report.get("deleted", false)):
			var visible := (report as Dictionary).duplicate(true)
			var anonymous_reporters: Array = []
			for reporter in visible.get("reporters", []):
				var anonymous := (reporter as Dictionary).duplicate(true)
				anonymous.erase("user_id")
				anonymous.erase("name")
				anonymous_reporters.append(anonymous)
			visible["reporters"] = anonymous_reporters
			for vote in visible.get("votes", []): (vote as Dictionary).erase("user_id")
			for vote in visible.get("review_votes", []): (vote as Dictionary).erase("user_id")
			out.append(visible)
	return out


func _settle_review(session: Dictionary) -> Dictionary:
	var votes: Array = session.get("votes", [])
	var owner_id := str(session.get("owner_id", ""))
	var session_id := str(session.get("id", ""))
	var reviewer_ids: Array = session.get("reviewer_ids", [])
	var submitted := {}
	for vote in votes: submitted[str(vote.get("user_id", ""))] = true
	if votes.is_empty():
		_move(owner_id, "review_stake", owner_id, "available", float(session.get("base_pool", 200.0)), "review_pool_refund", "Hoàn quỹ phiên không có phiếu", session_id)
		for id in reviewer_ids:
			_move(str(id), "review_stake", str(id), "available", REVIEWER_STAKE, "reviewer_stake_refund", "Hoàn cọc phiên không có phiếu", session_id)
		session["status"] = "settled_empty"
		session["settled_at"] = virtual_now
		session["results"] = {"average": 0.0, "valid": 0, "pool": 0.0, "paid": 0.0, "remainder": 0.0}
		return {"ok": true}
	var average := 0.0
	for vote in votes: average += float(vote.get("score", 0.0))
	average /= float(votes.size())
	var winners: Array = []
	for vote in votes:
		if absf(float(vote.get("score", 0.0)) - average) <= 1.0:
			winners.append(str(vote.get("user_id", "")))
		else:
			_move(str(vote.get("user_id", "")), "review_stake", "SYS", "penalty_fund", REVIEWER_STAKE,
				"review_stake_forfeit", "Cọc đánh giá sai lệch vào quỹ", session_id)
	for id in reviewer_ids:
		if not submitted.has(str(id)):
			_move(str(id), "review_stake", str(id), "available", REVIEWER_STAKE,
				"reviewer_stake_refund", "Hoàn cọc người không gửi phiếu", session_id)
	if winners.is_empty():
		_move(owner_id, "review_stake", owner_id, "available", float(session.get("base_pool", 200.0)),
			"review_pool_refund", "Hoàn quỹ phiên không đạt đồng thuận", session_id)
		session["status"] = "settled_no_consensus"
		session["settled_at"] = virtual_now
		session["results"] = {"average": average, "valid": votes.size(), "pool": float(session.get("base_pool", 200.0)), "paid": 0.0, "remainder": 0.0}
		return {"ok": true}
	# Pool source is exactly 100 author INK plus one INK from each submitted review.
	var base := float(session.get("base_pool", 200.0))
	if not bool(_move(owner_id, "review_stake", "SYS", "penalty_fund", base,
		"review_pool_fund", "Nạp cọc nền vào quỹ đánh giá", session_id).get("ok", false)):
		return _fail("Không thể đối soát cọc nền của phiên đánh giá.")
	for vote in votes:
		var voter_id := str(vote.get("user_id", ""))
		if not bool(_move(voter_id, "review_stake", "SYS", "penalty_fund", REVIEWER_STAKE,
			"reviewer_pool_fund", "Nạp cọc người đánh giá vào quỹ", session_id).get("ok", false)):
			return _fail("Không thể đối soát cọc người đánh giá.")
	var pool := base + float(votes.size()) * REVIEWER_STAKE
	var per_winner := floorf(pool / float(winners.size()))
	var entries: Array = []
	var paid := 0.0
	for id in winners:
		if per_winner <= 0.0: continue
		entries.append({"account_id": "SYS", "bucket": "penalty_fund", "amount": -per_winner})
		entries.append({"account_id": str(id), "bucket": "available", "amount": per_winner})
		paid += per_winner
	if not entries.is_empty() and not bool(_post(entries, "review_pool_payout", "Chi quỹ đánh giá (200 + 2N) INK", session_id).get("ok", false)):
		return _fail("Không thể chi trả từ quỹ đánh giá; quỹ được giữ nguyên để đối soát.")
	session["status"] = "settled"
	session["settled_at"] = virtual_now
	session["results"] = {"average": average, "valid": winners.size(), "pool": pool, "paid": paid, "remainder": maxf(0.0, pool - paid)}
	return {"ok": true}


func _close_initial_moderation(report: Dictionary) -> void:
	var votes: Array = report.get("votes", [])
	var violation := _consensus_violation(votes)
	if violation:
		_open_appeal_window(report)
	else:
		_settle_clean(report)


func _open_appeal_window(report: Dictionary) -> void:
	if str(report.get("stage", "")) == "appeal": return
	report["stage"] = "appeal"
	report["initial_verdict"] = "VIOLATION"
	report["initial_at"] = virtual_now
	report["appeal_deadline"] = virtual_now + APPEAL_WINDOW
	_add_notice(str(report.get("author_id", "")), "Kết luận ban đầu là vi phạm; tác giả có 72 giờ để khiếu nại.")
	(report["timeline"] as Array).append({"at": virtual_now, "event": "initial_violation", "text": "Kết luận sơ bộ vi phạm; thưởng đang chờ khiếu nại."})


func _close_appeal_review(report: Dictionary) -> void:
	var votes: Array = report.get("review_votes", [])
	if votes.size() < REPORT_MIN_VOTES:
		report["stage"] = "appeal_review_pending"
		report["review_deadline"] = 0
		report["stage_note"] = "Thiếu 10 phiếu đánh giá lại; chờ bổ sung, không tự chia thưởng."
		return
	if _consensus_clean(votes):
		_refund_reporter_and_initial_votes(report)
		_refund_appeal(report)
		_finish_successful_appeal(report)
	else:
		self._settle_violation(report, true)


func _refund_reporter_and_initial_votes(report: Dictionary) -> void:
	var reporter_fund := 0.0
	var case_id := str(report.get("id", ""))
	for reporter in report.get("reporters", []):
		if bool(reporter.get("settled", false)): continue
		var reporter_id := str(reporter.get("user_id", ""))
		var amount := float(reporter.get("deposit", REPORT_STAKE))
		if bool(_move(reporter_id, "report_stake", "SYS", "penalty_fund", amount,
			"false_report_forfeit", "Tố cáo sai sau khi khiếu nại thành công", case_id).get("ok", false)):
			reporter["settled"] = true
			reporter["correct"] = false
			reporter_fund += amount
	for vote in report.get("votes", []):
		if bool(vote.get("settled", false)): continue
		var voter_id := str(vote.get("user_id", ""))
		if str(vote.get("verdict", "")) == "CLEAN":
			_move(voter_id, "moderation_stake", voter_id, "available", MODERATOR_STAKE,
				"moderation_stake_refund", "Hoàn cọc phiếu đúng sau khiếu nại", case_id)
		else:
			_move(voter_id, "moderation_stake", "SYS", "penalty_fund", MODERATOR_STAKE,
				"moderation_stake_forfeit", "Cọc phiếu ban đầu sai vào quỹ", case_id)
		vote["settled"] = true
	var correct_reviewers: Array = []
	for vote in report.get("review_votes", []):
		if bool(vote.get("settled", false)): continue
		var voter_id := str(vote.get("user_id", ""))
		if str(vote.get("verdict", "")) == "CLEAN":
			correct_reviewers.append(vote)
			_move(voter_id, "moderation_stake", voter_id, "available", MODERATOR_STAKE,
				"moderation_stake_refund", "Hoàn cọc phiếu xét lại đúng", case_id)
		else:
			_move(voter_id, "moderation_stake", "SYS", "penalty_fund", MODERATOR_STAKE,
				"moderation_stake_forfeit", "Cọc phiếu xét lại sai vào quỹ", case_id)
		vote["settled"] = true
	_payout_weighted(correct_reviewers, reporter_fund, 1.0, "appeal_success_review_reward", case_id)


func _finish_successful_appeal(report: Dictionary) -> void:
	# Keep the author's original 1,000 INK escrow and its original 90-day due date.
	var story := _story(str(report.get("story_id", "")))
	if str(report.get("content_type", "")) == "translation" and not story.is_empty():
		for translation in story.get("translations", []):
			if str(translation.get("id", "")) == str(report.get("translation_id", "")):
				translation["status"] = "active"
	(report.get("timeline", []) as Array).append({"at": virtual_now, "event": "appeal_success", "text": "Khiếu nại thành công; tố cáo bị xóa, cọc tác phẩm giữ nguyên."})
	report["deleted"] = true
	report["stage"] = "closed_clean"
	report["final_verdict"] = "CLEAN"
	report["closed_at"] = virtual_now
	(report.get("timeline", []) as Array).append({"at": virtual_now, "event": "final_clean", "text": "Kết luận cuối cùng: không vi phạm; không chia thưởng vi phạm."})
	_add_notice(str(report.get("author_id", "")), "Khiếu nại thành công; cọc tác phẩm tiếp tục đáo hạn đúng ngày ban đầu.")


func _settle_clean(report: Dictionary) -> void:
	for reporter in report.get("reporters", []):
		if not bool(reporter.get("settled", false)):
			var user_id := str(reporter.get("user_id", ""))
			_move(user_id, "report_stake", user_id, "available", float(reporter.get("deposit", REPORT_STAKE)), "report_stake_refund", "Hoàn cọc · kết luận không vi phạm", str(report.get("id", "")))
			reporter["settled"] = true
			reporter["correct"] = false
	for vote in report.get("votes", []):
		if not bool(vote.get("settled", false)):
			var user_id := str(vote.get("user_id", ""))
			if str(vote.get("verdict", "")) == "CLEAN":
				_move(user_id, "moderation_stake", user_id, "available", MODERATOR_STAKE, "moderation_stake_refund", "Hoàn cọc phiếu đúng", str(report.get("id", "")))
			else:
				_move(user_id, "moderation_stake", "SYS", "penalty_fund", MODERATOR_STAKE, "moderation_stake_forfeit", "Cọc phiếu sai vào quỹ", str(report.get("id", "")))
			vote["settled"] = true
	report["stage"] = "closed_clean"
	report["final_verdict"] = "CLEAN"
	report["closed_at"] = virtual_now
	(report.get("timeline", []) as Array).append({"at": virtual_now, "event": "final_clean", "text": "Kết luận cuối cùng: không vi phạm; không chia thưởng vi phạm."})
	_add_notice(str(report.get("author_id", "")), "Kết luận cuối cùng: không vi phạm; các khoản tố cáo được hoàn theo quy chế.")


func _settle_violation(report: Dictionary, appealed: bool) -> void:
	var story := _story(str(report.get("story_id", "")))
	var case_id := str(report.get("id", ""))
	var award_total := 1000.0 + (APPEAL_STAKE if appealed else 0.0)
	var author_id := str(report.get("author_id", ""))
	var translation_case := str(report.get("content_type", "")) == "translation"
	if story.is_empty():
		report["stage"] = "pending_reconciliation"
		report["stage_note"] = "Tác phẩm không còn trong sandbox; chưa thể xác minh nguồn cọc cho hồ sơ này."
		(report.get("timeline", []) as Array).append({"at": virtual_now, "event": "settlement_pending", "text": str(report["stage_note"])})
		return
	if str(story.get("escrow_status", "")) == "locked":
		if bool(_move(author_id, "story_escrow", "SYS", "penalty_fund", STORY_STAKE, "story_escrow_forfeit", "Thu cọc tác phẩm khi chốt vi phạm", case_id).get("ok", false)):
			story["escrow_status"] = "forfeited"
			story["escrow_forfeited_at"] = virtual_now
	elif str(story.get("escrow_status", "")) == "refunded":
		var refunded_at := int(story.get("escrow_refunded_at", 0))
		var recovery_until := refunded_at + STORY_LOCK
		if virtual_now <= recovery_until:
			var recovered := minf(STORY_STAKE, floorf(float(accounts.get(author_id, {}).get("wallet", {}).get("available", 0.0))))
			if recovered > 0.0:
				_move(author_id, "available", "SYS", "penalty_fund", recovered, "story_stake_recovery", "Thu hồi cọc tác phẩm trong cửa sổ 90 ngày", case_id)
			if recovered < STORY_STAKE:
				pending_reconciliation.append({"id": _next_id("recovery"), "type": "author_recovery", "account_id": author_id,
					"amount": STORY_STAKE - recovered, "case_id": case_id, "created_at": virtual_now,
					"due_at": virtual_now, "recovery_until": recovery_until, "status": "chờ đối soát bổ sung"})
	if appealed:
		_move(author_id, "appeal_stake", "SYS", "penalty_fund", APPEAL_STAKE, "appeal_stake_forfeit", "Cọc khiếu nại bị tịch thu sau đánh giá lại", case_id)
	# Return correct reporter stakes; incorrect reports enter the same real penalty fund.
	var correct_reporters: Array = []
	for reporter in report.get("reporters", []):
		if bool(reporter.get("settled", false)): continue
		var reporter_id := str(reporter.get("user_id", ""))
		_move(reporter_id, "report_stake", reporter_id, "available", float(reporter.get("deposit", REPORT_STAKE)), "report_stake_refund", "Hoàn cọc tố cáo đúng", case_id)
		reporter["settled"] = true
		reporter["correct"] = true
		correct_reporters.append({"user_id": reporter_id, "tier": int(reporter.get("tier", 1))})
	var correct_votes: Array = []
	for vote in report.get("votes", []):
		if not bool(vote.get("settled", false)):
			var voter := str(vote.get("user_id", ""))
			if str(vote.get("verdict", "")) == "VIOLATION":
				correct_votes.append(vote)
				_move(voter, "moderation_stake", voter, "available", MODERATOR_STAKE, "moderation_stake_refund", "Hoàn cọc phiếu kiểm duyệt đúng", case_id)
			else:
				_move(voter, "moderation_stake", "SYS", "penalty_fund", MODERATOR_STAKE, "moderation_stake_forfeit", "Cọc phiếu kiểm duyệt sai vào quỹ", case_id)
			vote["settled"] = true
	for vote in report.get("review_votes", []):
		if not bool(vote.get("settled", false)):
			var voter := str(vote.get("user_id", ""))
			if str(vote.get("verdict", "")) == "VIOLATION":
				correct_votes.append(vote)
				_move(voter, "moderation_stake", voter, "available", MODERATOR_STAKE, "moderation_stake_refund", "Hoàn cọc phiếu xét lại đúng", case_id)
			else:
				_move(voter, "moderation_stake", "SYS", "penalty_fund", MODERATOR_STAKE, "moderation_stake_forfeit", "Cọc phiếu xét lại sai vào quỹ", case_id)
			vote["settled"] = true
	var reporters_budget := floorf(award_total * REWARD_REPORTER_RATIO)
	var moderators_budget := award_total - reporters_budget
	_payout_weighted(correct_reporters, reporters_budget, REWARD_REPORTER_RATIO, "violation_reporter_reward", case_id)
	_payout_weighted(correct_votes, moderators_budget, REWARD_MODERATOR_RATIO, "violation_moderator_reward", case_id)
	if translation_case:
		for translation in story.get("translations", []):
			if str(translation.get("id", "")) == str(report.get("translation_id", "")):
				translation["status"] = "violation_pending_author_action"
				translation["violation_report_id"] = case_id
				var application := _translation_application(str(translation.get("application_id", "")))
				if not application.is_empty(): application["status"] = "violation_confirmed"
		_add_notice(author_id, "Bản dịch đã có kết luận vi phạm. Mục Dịch thuật / Sáng tác: chọn Nhắc nhở dịch giả hoặc Chấm dứt hợp đồng.")
	else:
		# Chapter unlock refunds are separate obligations and spend only actual fund balance.
		for purchase in story.get("purchases", []):
			if bool(purchase.get("refunded", false)): continue
			var reader_id := str(purchase.get("reader_id", ""))
			var amount := float(purchase.get("amount", 0.0))
			var funded := minf(amount, floorf(float(system_balances.get("penalty_fund", 0.0))))
			if funded > 0.0:
				_move("SYS", "penalty_fund", reader_id, "available", funded, "chapter_unlock_refund", "Hoàn mở khóa chương · tách khỏi thưởng vi phạm", case_id)
			purchase["refunded"] = funded >= amount
			purchase["refund_paid"] = funded
			if funded < amount:
				pending_reconciliation.append({"id": _next_id("recon"), "type": "chapter_refund", "account_id": reader_id,
					"amount": amount - funded, "source": "penalty_fund", "case_id": case_id,
					"due_at": virtual_now + STORY_LOCK, "status": "chờ đối soát bổ sung", "created_at": virtual_now})
		story["status"] = "removed_violation"
		story["deleted_at"] = virtual_now
	report["stage"] = "closed_violation"
	report["final_verdict"] = "VIOLATION"
	report["award_total"] = award_total
	report["closed_at"] = virtual_now
	(report.get("timeline", []) as Array).append({"at": virtual_now, "event": "final_violation", "text": "Kết luận cuối cùng: vi phạm · tổng thưởng %s INK · hoàn chương tách riêng." % _ink(award_total)})
	if not translation_case:
		_add_notice(author_id, "Kết luận cuối cùng: vi phạm. Thưởng đã đối soát theo nguồn thực có; hoàn chương tách riêng.")
	_save_changed()


func _refund_appeal(report: Dictionary) -> void:
	var author_id := str(report.get("author_id", ""))
	_move(author_id, "appeal_stake", author_id, "available", APPEAL_STAKE, "appeal_stake_refund", "Hoàn cọc khiếu nại thành công", str(report.get("id", "")))


func _refund_report_stakes(report: Dictionary, detail: String) -> void:
	for reporter in report.get("reporters", []):
		if bool(reporter.get("settled", false)): continue
		var id := str(reporter.get("user_id", ""))
		_move(id, "report_stake", id, "available", float(reporter.get("deposit", REPORT_STAKE)), "report_stake_refund", detail, str(report.get("id", "")))
		reporter["settled"] = true
	for vote in report.get("votes", []):
		if bool(vote.get("settled", false)): continue
		var id := str(vote.get("user_id", ""))
		_move(id, "moderation_stake", id, "available", MODERATOR_STAKE, "moderation_stake_refund", detail, str(report.get("id", "")))
		vote["settled"] = true


func _payout_weighted(winners: Array, target: float, ratio: float, kind: String, ref: String) -> void:
	if winners.is_empty() or target <= 0.0: return
	var weights: Array[float] = []
	var sum_weight := 0.0
	for winner in winners:
		var tier := int(winner.get("tier", 1))
		var weight := _rank_weight(tier)
		weights.append(weight)
		sum_weight += weight
	if sum_weight <= 0.0: return
	var target_whole := floorf(target)
	for index in winners.size():
		var winner: Dictionary = winners[index]
		var share := floorf(target_whole * weights[index] / sum_weight)
		if share <= 0.0: continue
		var user_id := str(winner.get("user_id", ""))
		var funded := minf(share, floorf(float(system_balances.get("penalty_fund", 0.0))))
		if funded > 0.0:
			_move("SYS", "penalty_fund", user_id, "available", funded, kind,
				"Chia thưởng theo trọng số cấp bậc", ref)
		if share > funded:
			pending_reconciliation.append({"id": _next_id("recon"), "type": "reward_payout", "kind": kind,
				"account_id": user_id, "amount": share - funded, "status": "chờ đối soát bổ sung",
				"case_id": ref, "created_at": virtual_now, "due_at": virtual_now + STORY_LOCK, "ratio": ratio})


func _consensus_violation(votes: Array) -> bool:
	if votes.size() < REPORT_MIN_VOTES: return false
	var all_weight := 0.0
	var violation_weight := 0.0
	for vote in votes:
		var weight := _rank_weight(int(vote.get("tier", 1)))
		all_weight += weight
		if str(vote.get("verdict", "")) == "VIOLATION": violation_weight += weight
	return all_weight > 0.0 and violation_weight / all_weight >= 0.90


func _consensus_clean(votes: Array) -> bool:
	if votes.size() < REPORT_MIN_VOTES: return false
	var all_weight := 0.0
	var clean_weight := 0.0
	for vote in votes:
		var weight := _rank_weight(int(vote.get("tier", 1)))
		all_weight += weight
		if str(vote.get("verdict", "")) == "CLEAN": clean_weight += weight
	return all_weight > 0.0 and clean_weight / all_weight >= 0.90


func _rank_weight(tier: int) -> float:
	match tier:
		2: return 1.25
		3: return 1.5
		_: return 1.0


func _eligible_reviewers(language: String, limit: int, excluded_user_id: String = "") -> Array:
	var out: Array = []
	for id in account_order:
		if str(id) == excluded_user_id: continue
		if str(accounts[id].get("primary_role", "")) != "reviewer": continue
		if language not in accounts[id].get("reviewer_languages", []): continue
		if str(accounts[id].get("native_status", {}).get(language, "")) != "ACTIVE": continue
		out.append(id)
		if out.size() >= limit: break
	return out


func _eligible_moderators(language: String, report: Dictionary) -> Array:
	var out: Array = []
	for id in account_order:
		if str(accounts[id].get("primary_role", "")) != "moderator": continue
		if language not in accounts[id].get("moderator_languages", []): continue
		if str(accounts[id].get("native_status", {}).get(language, "")) != "ACTIVE": continue
		var conflict := false
		for reporter in report.get("reporters", []):
			if str(reporter.get("user_id", "")) == str(id): conflict = true
		if str(id) == str(report.get("author_id", "")): conflict = true
		if not conflict: out.append(id)
	return out


func _move(from_id: String, from_bucket: String, to_id: String, to_bucket: String, amount: float, kind: String, label: String, ref: String = "") -> Dictionary:
	if amount <= 0.0: return {"ok": true, "amount": 0.0}
	return _post([
		{"account_id": from_id, "bucket": from_bucket, "amount": -amount},
		{"account_id": to_id, "bucket": to_bucket, "amount": amount}
	], kind, label, ref)


func _post(entries: Array, kind: String, label: String, reference: String = "") -> Dictionary:
	var total := 0.0
	var aggregate := {}
	var endpoints := {}
	for entry in entries:
		var amount := float(entry.get("amount", 0.0))
		if absf(amount - roundf(amount)) > 0.001: return _fail("INK sandbox chỉ ghi nhận số nguyên; bút toán bị từ chối.")
		total += amount
		var key := "%s\t%s" % [str(entry.get("account_id", "")), str(entry.get("bucket", ""))]
		aggregate[key] = float(aggregate.get(key, 0.0)) + amount
		endpoints[key] = {"account_id": str(entry.get("account_id", "")), "bucket": str(entry.get("bucket", ""))}
	if absf(total) > 0.001: return _fail("Từ chối bút toán lệch sổ cái %s INK." % _ink(total))
	for key in aggregate.keys():
		var endpoint: Dictionary = endpoints[key]
		var id := str(endpoint.get("account_id", ""))
		var bucket := str(endpoint.get("bucket", ""))
		var change := float(aggregate[key])
		if id == "SYS":
			if not system_balances.has(bucket): return _fail("Tài khoản hệ thống không hợp lệ.")
		elif not accounts.has(id) or not (accounts[id].get("wallet", {}) as Dictionary).has(bucket):
			return _fail("Tài khoản hoặc ngăn ví không tồn tại.")
		if change < 0.0 and _balance(id, bucket) + change < -0.001:
			return _fail("Nguồn INK thực có không đủ ở %s/%s." % [id, bucket])
	sequence += 1
	for entry in entries:
		var id := str(entry.get("account_id", ""))
		var bucket := str(entry.get("bucket", ""))
		var change := float(entry.get("amount", 0.0))
		if id == "SYS":
			system_balances[bucket] = snappedf(float(system_balances.get(bucket, 0.0)) + change, 0.01)
		else:
			var row: Dictionary = accounts[id]
			var wallet: Dictionary = row.get("wallet", {})
			wallet[bucket] = snappedf(float(wallet.get(bucket, 0.0)) + change, 0.01)
			row["wallet"] = wallet
			accounts[id] = row
	var deltas: Array = []
	for entry in entries:
		deltas.append({"account_id": str(entry.get("account_id", "")), "bucket": str(entry.get("bucket", "")),
			"amount": snappedf(float(entry.get("amount", 0.0)), 0.01)})
	var actor_in := 0.0
	var actor_out := 0.0
	for entry in entries:
		if str(entry.get("account_id", "")) != current_account_id: continue
		var change := float(entry.get("amount", 0.0))
		if change > 0.0: actor_in += change
		elif change < 0.0: actor_out += -change
	var direction := "TRANSFER" if actor_in > 0.001 and actor_out > 0.001 else ("IN" if actor_in > 0.001 else ("OUT" if actor_out > 0.001 else "SYSTEM"))
	var actor_amount := maxf(actor_in, actor_out)
	journal.push_front({"id": "SIMTX-%06d" % sequence, "real_at": int(Time.get_unix_time_from_system()),
		"simulation_at": virtual_now, "kind": kind, "label": label, "reference": reference,
		"actor_id": current_account_id, "direction": direction, "amount": snappedf(actor_amount, 0.01),
		"in_amount": snappedf(actor_in, 0.01), "out_amount": snappedf(actor_out, 0.01),
		"entries": deltas, "balanced": absf(total) <= 0.001})
	return {"ok": true, "transaction_id": "SIMTX-%06d" % sequence}


func _balance(id: String, bucket: String) -> float:
	if id == "SYS": return float(system_balances.get(bucket, 0.0))
	return float((accounts.get(id, {}).get("wallet", {}) as Dictionary).get(bucket, 0.0))


func _process_pending_reconciliation(processed: Array) -> void:
	for item in pending_reconciliation:
		if str(item.get("status", "")) != "chờ đối soát bổ sung": continue
		var kind := str(item.get("type", ""))
		if kind == "author_recovery":
			if virtual_now > int(item.get("recovery_until", 0)): continue
			var author_id := str(item.get("account_id", ""))
			var recoverable := minf(float(item.get("amount", 0.0)), floorf(_balance(author_id, "available")))
			if recoverable <= 0.0: continue
			if bool(_move(author_id, "available", "SYS", "penalty_fund", recoverable, "story_stake_recovery",
				"Thu hồi cọc vi phạm trong cửa sổ 90 ngày", str(item.get("case_id", ""))).get("ok", false)):
				item["amount"] = float(item.get("amount", 0.0)) - recoverable
				item["status"] = "đã đối soát" if float(item.get("amount", 0.0)) <= 0.001 else "chờ đối soát bổ sung"
				item["last_reconciled_at"] = virtual_now
				processed.append("Thu hồi bổ sung cọc tác phẩm: %s INK" % _ink(recoverable))
			continue
		if int(item.get("due_at", 0)) > virtual_now: continue
		var amount := minf(float(item.get("amount", 0.0)), floorf(float(system_balances.get("penalty_fund", 0.0))))
		if amount <= 0.0: continue
		var account_id := str(item.get("account_id", ""))
		var transaction_kind := "chapter_refund_reconciled" if kind == "chapter_refund" else str(item.get("kind", "reward_reconciled"))
		var label := "Hoàn mở khóa chương sau đối soát" if kind == "chapter_refund" else "Chi thưởng sau đối soát bổ sung"
		if bool(_move("SYS", "penalty_fund", account_id, "available", amount, transaction_kind, label, str(item.get("case_id", ""))).get("ok", false)):
			item["amount"] = float(item.get("amount", 0.0)) - amount
			item["status"] = "đã đối soát" if float(item.get("amount", 0.0)) <= 0.001 else "chờ đối soát bổ sung"
			item["last_reconciled_at"] = virtual_now
			processed.append("Đối soát bổ sung %s INK" % _ink(amount))


func _set_badge(id: String, key: String, value: bool) -> void:
	if not accounts.has(id): return
	var row: Dictionary = accounts[id]
	row[key] = value
	accounts[id] = row


func _add_notice(id: String, text: String) -> void:
	if not accounts.has(id): return
	notifications.push_front({"user_id": id, "text": text, "simulation_at": virtual_now, "real_at": int(Time.get_unix_time_from_system()), "read": false})


func _current() -> Dictionary:
	return accounts.get(current_account_id, {})


func _story(id: String) -> Dictionary:
	for story in stories:
		if str(story.get("id", "")) == id and str(story.get("status", "")) != "removed_violation": return story
	return {}


func _chapter(story: Dictionary, index: int) -> Dictionary:
	for chapter in story.get("chapters", []):
		if int(chapter.get("index", 0)) == index: return chapter
	return {}


func _report(id: String) -> Dictionary:
	for row in reports:
		if str(row.get("id", "")) == id: return row
	return {}


func _active_report_for_content(story_id: String, translation_id: String = "") -> Dictionary:
	for row in reports:
		if str(row.get("story_id", "")) != story_id or str(row.get("translation_id", "")) != translation_id or bool(row.get("deleted", false)):
			continue
		if str(row.get("stage", "")) not in ["closed_clean", "closed_violation", "dismissed", "pending_reconciliation"]:
			return row
	return {}


func _review_session(id: String) -> Dictionary:
	for session in review_sessions:
		if str(session.get("id", "")) == id: return session
	return {}


func _translation_application(id: String) -> Dictionary:
	for application in translation_applications:
		if str(application.get("id", "")) == id: return application
	return {}


func _next_id(prefix: String) -> String:
	sequence += 1
	return "%s-%d-%04d" % [prefix.to_upper(), virtual_now, sequence]


func _ink(value: float) -> String:
	return str(int(roundf(value))) if absf(value - roundf(value)) < 0.001 else ("%.2f" % value)


func _fail(message: String) -> Dictionary:
	return {"ok": false, "message": message}


func _save_changed() -> void:
	_save()
	changed.emit()


func _save() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null: return
	file.store_string(JSON.stringify({"version": SAVE_VERSION, "accounts": accounts, "account_order": account_order,
		"current_account_id": current_account_id, "stories": stories, "reports": reports,
		"review_sessions": review_sessions, "translation_applications": translation_applications,
		"notifications": notifications, "journal": journal, "pending_reconciliation": pending_reconciliation,
		"system_balances": system_balances, "virtual_now": virtual_now, "real_epoch": real_epoch,
		"sequence": sequence}, "\t"))
	file.close()


func _load() -> bool:
	if not FileAccess.file_exists(SAVE_PATH): return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(parsed) != TYPE_DICTIONARY or int(parsed.get("version", 0)) != SAVE_VERSION: return false
	var saved_accounts: Variant = parsed.get("accounts", {})
	if typeof(saved_accounts) != TYPE_DICTIONARY or saved_accounts.size() != 61: return false
	accounts = saved_accounts
	account_order = parsed.get("account_order", [])
	if account_order.size() != 61: return false
	current_account_id = str(parsed.get("current_account_id", "reader_tuan"))
	if not accounts.has(current_account_id): current_account_id = "reader_tuan"
	for key in ["stories", "reports", "review_sessions", "translation_applications", "notifications", "journal", "pending_reconciliation"]:
		set(key, parsed.get(key, []))
	system_balances = parsed.get("system_balances", {})
	virtual_now = int(parsed.get("virtual_now", 0))
	real_epoch = int(parsed.get("real_epoch", virtual_now))
	sequence = int(parsed.get("sequence", 0))
	if virtual_now <= 0 or not bool(reconcile().balanced): return false
	for id in account_order:
		if not accounts.has(str(id)): return false
	return bool(self_check().get("ok", false))
