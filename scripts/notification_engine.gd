class_name NotificationEngine
extends RefCounted

const CATEGORIES := ["notify_chapters", "notify_deadlines", "notify_reports", "notify_ink_balance"]
const ROUTE_TAB := "tab"
const ROUTE_REPORT_CENTER := "report_center"
const ROUTE_STORY := "story"


static func entry_id(entry: Dictionary) -> String:
	return ("%s|%s|%s|%d" % [
		str(entry.get("category", "")),
		str(entry.get("title", "")),
		str(entry.get("detail", "")),
		int(entry.get("at", 0)),
	]).md5_text()


# Cài đặt chỉ còn một công tắc notify_all cho toàn bộ thông báo;
# các khóa phân loại cũ (notify_chapters…) không còn chặn từng loại.
static func filter_entries(entries: Array, settings: Dictionary) -> Array:
	var result: Array = []
	if settings.get("notify_all", true) == false:
		return result
	for raw in entries:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = raw
		var category := str(entry.get("category", ""))
		if category in CATEGORIES:
			if not entry.has("id"):
				entry["id"] = entry_id(entry)
			result.append(entry)
	result.sort_custom(func(first: Dictionary, second: Dictionary) -> bool:
		return int(first.get("at", 0)) > int(second.get("at", 0))
	)
	return result


static func collect(store: Variant, vault: Variant, reports: Variant, author_publish: Variant) -> Array:
	var entries: Array = []
	var now := int(Time.get_unix_time_from_system())
	for raw in store.extra_chapters:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var chapter: Dictionary = raw
		var published_at := int(chapter.get("published_at", 0))
		var story: Dictionary = store.story_by_id(str(chapter.get("story_id", "")))
		if published_at <= 0 or story.is_empty():
			continue
		var author := str(story.get("author", ""))
		if store.author_account_id(author) == store.current_author_account_id():
			continue
		if not store.is_following(author) and not store.is_saved(str(story.get("id", ""))):
			continue
		entries.append({"category": "notify_chapters", "title": "Chương mới · %s" % str(story.get("title", "Truyện")), "detail": "%s · Chương %d: %s" % [author, int(chapter.get("index", 0)), str(chapter.get("title", ""))], "at": published_at, "time": "Đăng ngày %s" % WalletVaultEngine.date_label(published_at), "route": {"kind": ROUTE_STORY, "slug": str(story.get("slug", ""))}})

	for raw in vault.ledger_entries():
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var ledger: Dictionary = raw
		if bool(ledger.get("external", false)) or str(ledger.get("unit", "INK")) != "INK":
			continue
		var impact := InkLedgerEngine.impact(ledger)
		if absf(float(impact.get("available", 0))) < 0.000001 and absf(float(impact.get("locked", 0))) < 0.000001:
			continue
		var detail := "%s · %s" % [InkLedgerEngine.amount_text(ledger), str(ledger.get("detail", ""))]
		entries.append({"category": "notify_ink_balance", "title": str(ledger.get("label", "Biến động INK")), "detail": detail, "at": int(ledger.get("at_unix", 0)), "time": str(ledger.get("at", "")), "route": {"kind": ROUTE_TAB, "key": "wallet"}})

	for raw in reports.cases:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var case_data: Dictionary = raw
		var case_id := str(case_data.get("id", ""))
		var translator_case: bool = reports.has_method("is_translator_of") and bool(reports.is_translator_of(case_data))
		if not reports.is_author_of(case_data) and not reports.has_reported(case_id) and not reports.has_voted(case_id) and not translator_case:
			continue
		var title := str(case_data.get("story_title", "Tác phẩm"))
		var detail := "%s · %s · %s" % [str(case_data.get("reason", "Tố cáo")), reports.status_label(case_data), reports.countdown_text(case_data)]
		var stage: String = str(reports.case_stage(case_data))
		var at := int(case_data.get("window_started_at", 0))
		if translator_case:
			at = int(case_data.get("translator_choice", {}).get("opened_at", at))
		var notice_title := "Thông báo tố cáo bản dịch · %s" % title if translator_case else "Tình trạng tố cáo · %s" % title
		entries.append({"category": "notify_reports", "title": notice_title, "detail": detail, "at": at, "route": {"kind": ROUTE_REPORT_CENTER}})
		if stage == ReportCenterTypes.STAGE_COLLECT:
			_add_deadline(entries, "Cửa sổ tố cáo 30 ngày · %s" % title, int(case_data.get("window_deadline", 0)), now, {"kind": ROUTE_REPORT_CENTER})
		elif stage == ReportCenterTypes.STAGE_APPEAL and reports.is_author_of(case_data):
			_add_deadline(entries, "Hạn khiếu nại 72h · %s" % title, reports.stage_deadline(case_data), now, {"kind": ROUTE_REPORT_CENTER})
		elif translator_case and stage == ReportCenterTypes.STAGE_TRANSLATOR_CHOICE:
			_add_deadline(entries, "Hạn 72h Chấp nhận / Khiếu nại · %s" % title, reports.stage_deadline(case_data), now, {"kind": ROUTE_REPORT_CENTER})
		elif stage == ReportCenterTypes.STAGE_AUTHOR_REVIEW and reports.is_author_of(case_data):
			entries.append({"category": "notify_reports", "title": "Tác giả xử lý tố cáo bản dịch · %s" % title, "detail": "Chọn Nhắc nhở hoặc Chấm dứt hợp đồng tại mục Dịch thuật / Sáng tác. Cọc 100 INK đang được giữ và tách khỏi phí mở chương của độc giả.", "at": int(case_data.get("author_routed_at", at)), "route": {"kind": ROUTE_TAB, "key": "studio"}})
	# Thông báo gắn đúng tài khoản (dịch giả nhận kết luận vi phạm, lời nhắc ẩn
	# danh, quyết định chấm dứt). Bỏ qua nếu màn hình kiểm duyệt không cung cấp.
	if reports.has_method("user_notices"):
		for raw_notice in reports.user_notices(20):
			if typeof(raw_notice) != TYPE_DICTIONARY:
				continue
			var notice: Dictionary = raw_notice
			var kind := str(notice.get("kind", ""))
			var notice_title := "Thông báo tố cáo bản dịch · %s" % str(notice.get("story_title", "Tác phẩm"))
			if kind == "remind":
				notice_title = "Lời nhắc ẩn danh về bản dịch · %s" % str(notice.get("story_title", "Tác phẩm"))
			elif kind == "terminated":
				notice_title = "Chấm dứt hợp đồng bản dịch · %s" % str(notice.get("story_title", "Tác phẩm"))
			elif kind == "appeal_won":
				notice_title = "Khiếu nại bản dịch được chấp nhận · %s" % str(notice.get("story_title", "Tác phẩm"))
			elif kind == "appeal_open":
				notice_title = "Hạn khiếu nại 72h · %s" % str(notice.get("story_title", "Tác phẩm"))
			entries.append({"category": "notify_reports", "title": notice_title, "detail": str(notice.get("text", "")), "at": int(notice.get("at", 0)), "route": {"kind": ROUTE_REPORT_CENTER}})

	for raw in vault.translation:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var translation: Dictionary = raw
		var earned := int(translation.get("earned_at", 0))
		if str(translation.get("status", "")) == WalletVaultTypes.TX_LOCKED and earned > 0:
			_add_deadline(entries, "Doanh thu bản dịch 90 ngày · %s · %s" % [str(translation.get("story_title", "")), str(translation.get("chapter_label", ""))], earned + 90 * 86400, now, {"kind": ROUTE_TAB, "key": "studio"})
	for raw in author_publish.active_escrows():
		var escrow: Dictionary = raw
		if str(escrow.get("status", "")) == AuthorPublishTypes.STATUS_SAFE:
			_add_deadline(entries, "Ký quỹ tác phẩm 365 ngày · %s" % str(escrow.get("title", "")), int(escrow.get("refund_due_at", 0)), now, {"kind": ROUTE_TAB, "key": "wallet"})
	for raw in store.translator_hiring_applications():
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var application: Dictionary = raw
		if str(application.get("applicant_account_id", "")) != store.current_author_account_id() or not Waitlist30DaysLogic.is_waitlist_status(str(application.get("status", ""))):
			continue
		_add_deadline(entries, "Hàng chờ dịch giả 30 ngày · %s" % str(application.get("story_title", "")), int(application.get("waitlist_until", 0)), now, {"kind": ROUTE_TAB, "key": "studio"})
	var penalty: Dictionary = ViolationPenaltyEngine.can_publish_new(author_publish.escrows(), now)
	if not bool(penalty.get("ok", true)):
		var ban: Dictionary = penalty.get("ban", {})
		entries.append({"category": "notify_deadlines", "title": "Thời hạn phạt 10 ngày", "detail": str(penalty.get("message", "")), "at": int(ban.get("since", 0)), "route": {"kind": ROUTE_TAB, "key": "studio"}})
	return filter_entries(entries, store.settings)


static func _add_deadline(entries: Array, title: String, due: int, now: int, route: Dictionary = {}) -> void:
	if due <= 0:
		return
	var remaining := WalletVaultEngine.days_left(due, now)
	var state := "còn %d ngày" % remaining if remaining > 0 else "đã tới hạn"
	entries.append({"category": "notify_deadlines", "title": title, "detail": "Hạn %s · %s" % [WalletVaultEngine.date_label(due), state], "at": due, "route": route})
