extends RefCounted

## Smoke test cho "Lịch sử biến động INK" (màn Ví):
## - đủ 5 nguồn lọc, đủ dữ liệu mẫu tiếng Việt cho mọi nguồn;
## - mọi bản ghi có mã, thời gian, trạng thái, mô tả;
## - khóa/hoàn chuyển INK giữa khả dụng và đang khóa, không sinh thêm INK;
## - mốc 30 ngày / 90 ngày và tỷ giá cố định 100 INK = 1 Pi.

const REQUIRED_IDS := [
	"LED-PI-01", "LED-PI-02", "LED-ESC-01", "LED-TR-APP", "LED-TR-LOCK",
	"LED-REV-STAKE", "LED-MOD-STAKE", "LED-RPT-01", "LED-APL-01", "LED-STK-01",
	"LED-APL-WIN", "LED-APL-LOSE", "LED-TR-CLAW", "LED-STK-02"
]

var checks_run := 0


func run() -> Dictionary:
	var out: Dictionary = {}
	var now := 1764000000
	var entries: Array = InkLedgerData.demo_entries(now)
	_check_filters(out)
	_check_dataset(out, entries)
	_check_status(out, entries, now)
	_check_amount_text(out, entries)
	_check_impact(out, entries)
	_check_deadlines(out, entries, now)
	_check_english(out, entries, now)
	_check_reconciliation_locales(out)
	out["smoke_total"] = _bool_count(out)
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out


func _check_filters(out: Dictionary) -> void:
	_check(out, "rate_is_100", InkLedgerEngine.RATE_NOTE == "100 INK = 1 Pi", InkLedgerEngine.RATE_NOTE)
	_check(out, "filter_count_five", InkLedgerTypes.FILTERS.size() == 5, InkLedgerTypes.FILTERS.size())
	var keys: Array[String] = []
	for row in InkLedgerTypes.FILTERS:
		keys.append(str((row as Array)[0]))
	_check(out, "filter_keys", keys == ["all", "unlock_invite", "tip_transfer", "escrow_review", "stake_lock"], keys)
	_check(out, "filter_labels_unlock", InkLedgerTypes.source_label(InkLedgerTypes.FILTER_UNLOCK_INVITE) == "Mở khóa & Mã mời 1%")
	_check(out, "filter_labels_tip", InkLedgerTypes.source_label(InkLedgerTypes.FILTER_TIP_TRANSFER) == "Tip & Nạp rút")
	_check(out, "filter_labels_escrow", InkLedgerTypes.source_label(InkLedgerTypes.FILTER_ESCROW_REVIEW) == "Cọc, Đánh giá & Tố cáo")
	_check(out, "filter_labels_stake", InkLedgerTypes.source_label(InkLedgerTypes.FILTER_STAKE_LOCK) == "Stake & 90 ngày")
	_check(out, "type_pi_deposit", InkLedgerTypes.source_for_type("pi_deposit") == InkLedgerTypes.FILTER_TIP_TRANSFER)
	_check(out, "type_tip", InkLedgerTypes.source_for_type("tip_direct") == InkLedgerTypes.FILTER_TIP_TRANSFER)
	_check(out, "type_unlock_story", InkLedgerTypes.source_for_type("unlock_earning") == InkLedgerTypes.FILTER_UNLOCK_INVITE)
	_check(out, "type_invite", InkLedgerTypes.source_for_type("invite_commission") == InkLedgerTypes.FILTER_UNLOCK_INVITE)
	_check(out, "type_translation", InkLedgerTypes.source_for_type("translation_revenue_locked") == InkLedgerTypes.FILTER_STAKE_LOCK)
	_check(out, "type_appeal", InkLedgerTypes.source_for_type("appeal_deposit") == InkLedgerTypes.FILTER_ESCROW_REVIEW)
	_check(out, "status_labels_six", InkLedgerTypes.STATUS_FILTERS.size() == 8, InkLedgerTypes.STATUS_FILTERS.size())
	_check(out, "status_label_available", InkLedgerTypes.STATUS_LABELS[InkLedgerTypes.STATUS_AVAILABLE] == "Khả dụng")
	_check(out, "status_label_locked90", InkLedgerTypes.STATUS_LABELS[InkLedgerTypes.STATUS_LOCKED90] == "Đang khóa 90 ngày")
	_check(out, "status_label_pending", InkLedgerTypes.STATUS_LABELS[InkLedgerTypes.STATUS_PENDING] == "Chờ đối soát bổ sung")
	_check(out, "status_label_refund", InkLedgerTypes.STATUS_LABELS[InkLedgerTypes.STATUS_REFUNDED_VIOLATION] == "Đã hoàn trả do vi phạm")
	_check(out, "status_label_clawed", InkLedgerTypes.STATUS_LABELS[InkLedgerTypes.STATUS_CLAWED] == "Đã thu hồi")
	_check(out, "status_label_done", InkLedgerTypes.STATUS_LABELS[InkLedgerTypes.STATUS_COMPLETED] == "Hoàn tất")
	_check(out, "type_label_tip", InkLedgerTypes.type_label("tip_direct") == "Tip trực tiếp")
	_check(out, "type_label_author_revenue", InkLedgerTypes.type_label("author_revenue_locked") == "Doanh thu tác giả khóa 90 ngày")
	_check(out, "type_label_report_deposit", InkLedgerTypes.type_label("report_deposit") == "Cọc tố cáo 20 INK")
	var split := InkLedgerEngine.allocate_unlock_price(120.0)
	_check(out, "split_author_90", is_equal_approx(float(split.get("author", 0.0)), 108.0), split)
	_check(out, "split_inviter_1", is_equal_approx(float(split.get("inviter", 0.0)), 1.2), split)
	_check(out, "split_platform_9", is_equal_approx(float(split.get("platform", 0.0)), 10.8), split)
	_check(out, "split_total_100", is_equal_approx(_split_total(split), 120.0), split)
	var odd_split := InkLedgerEngine.allocate_unlock_price(33.33)
	_check(out, "split_total_odd", is_equal_approx(_split_total(odd_split), 33.33), odd_split)
	_check(out, "split_no_extra_ink", _split_total(odd_split) <= 33.33 + 0.000001, odd_split)


func _check_status(out: Dictionary, entries: Array, now: int) -> void:
	var pi := _find(entries, "LED-PI-01")
	var escrow := _find(entries, "LED-ESC-01")
	var review := _find(entries, "LED-REV-STAKE")
	var reader := _find(entries, "LED-TR-READER")
	var clawed := _find(entries, "LED-APL-LOSE")
	var withdraw := _find(entries, "LED-PI-02")
	var stake := _find(entries, "LED-STK-01")
	_check(out, "status_pi_available", InkLedgerEngine.status_key(pi) == InkLedgerTypes.STATUS_AVAILABLE, InkLedgerEngine.status_key(pi))
	_check(out, "status_escrow_locked90", InkLedgerEngine.status_key(escrow) == InkLedgerTypes.STATUS_LOCKED90, InkLedgerEngine.status_key(escrow))
	_check(out, "status_review_pending", InkLedgerEngine.status_key(review) == InkLedgerTypes.STATUS_PENDING, InkLedgerEngine.status_key(review))
	_check(out, "status_reader_refunded", InkLedgerEngine.status_key(reader) == InkLedgerTypes.STATUS_REFUNDED_VIOLATION, InkLedgerEngine.status_key(reader))
	_check(out, "status_appeal_clawed", InkLedgerEngine.status_key(clawed) == InkLedgerTypes.STATUS_CLAWED, InkLedgerEngine.status_key(clawed))
	_check(out, "status_withdraw_done", InkLedgerEngine.status_key(withdraw) == InkLedgerTypes.STATUS_COMPLETED, InkLedgerEngine.status_key(withdraw))
	_check(out, "status_stake_active", InkLedgerEngine.status_key(stake) == InkLedgerTypes.STATUS_STAKE, InkLedgerEngine.status_key(stake))
	for row in InkLedgerTypes.STATUS_FILTERS:
		var key := str((row as Array)[0])
		var filtered := InkLedgerEngine.filter_by_status(entries, key, now)
		if key == InkLedgerTypes.STATUS_ALL:
			_check(out, "status_filter_all", filtered.size() == entries.size(), filtered.size())
		else:
			_check(out, "status_filter_has_" + key, not filtered.is_empty(), filtered.size())
	_check(out, "area_escrow_transfer", InkLedgerEngine.balance_area_text(escrow) == AppLanguage.t("Số dư khả dụng → Số dư bị khóa"), InkLedgerEngine.balance_area_text(escrow))
	_check(out, "area_refund_transfer", InkLedgerEngine.balance_area_text(_find(entries, "LED-ESC-02")) == AppLanguage.t("Số dư bị khóa → Số dư khả dụng"), InkLedgerEngine.balance_area_text(_find(entries, "LED-ESC-02")))
	var invite := _find(entries, "LED-IVC-01")
	_check(out, "pi_small_precision", InkLedgerEngine.pi_label(invite) == "0,012 Pi", InkLedgerEngine.pi_label(invite))
	_check(out, "invite_breakdown", _has_line(InkLedgerEngine.breakdown_lines(invite), "Cách tính 1%"), InkLedgerEngine.breakdown_lines(invite))
	_check(out, "unlock_breakdown", _has_line(InkLedgerEngine.breakdown_lines(_find(entries, "LED-STORY-REV")), "Phân bổ 100%"), "")
	_check(out, "clawback_four_sources", _has_line(InkLedgerEngine.breakdown_lines(_find(entries, "LED-TR-CLAW")), "Thứ tự 4 nguồn"), "")
	var funnel := InkLedgerEngine.deadline_info(_find(entries, "LED-RPT-FUNNEL"), now)
	_check(out, "deadline_funnel_48h", bool(funnel.get("has", false)) and int(funnel.get("hours", 0)) == 48, funnel)
	var appeal := InkLedgerEngine.deadline_info(_find(entries, "LED-APL-01"), now)
	_check(out, "deadline_appeal_48h", bool(appeal.get("has", false)) and int(appeal.get("hours", 0)) == 48, appeal)
	var session := InkLedgerEngine.deadline_info(review, now)
	_check(out, "deadline_review_3d", bool(session.get("has", false)) and int(session.get("days", 0)) == 3, session)


func _has_line(lines: Array, title: String) -> bool:
	for row in lines:
		if str((row as Dictionary).get("title", "")) == title:
			return true
	return false


func _split_total(split: Dictionary) -> float:
	return float(split.get("author", 0.0)) + float(split.get("inviter", 0.0)) + float(split.get("platform", 0.0))

func _check_dataset(out: Dictionary, entries: Array) -> void:
	_check(out, "dataset_not_empty", entries.size() >= 20, entries.size())
	var ids: Dictionary = {}
	var missing_labels := 0
	for row in entries:
		var entry: Dictionary = row
		var id := str(entry.get("id", ""))
		_check_once(out, "dataset_unique_ids", not id.is_empty() and not ids.has(id), id)
		ids[id] = true
		if str(entry.get("label", "")).is_empty() or str(entry.get("at", "")).is_empty() or str(entry.get("status", "")).is_empty() or str(entry.get("detail", "")).is_empty():
			missing_labels += 1
	_check(out, "dataset_fields_filled", missing_labels == 0, missing_labels)
	for required in REQUIRED_IDS:
		_check(out, "dataset_has_" + str(required), ids.has(str(required)), required)
	for row in InkLedgerTypes.FILTERS:
		var key := str((row as Array)[0])
		var filtered := InkLedgerEngine.filter_entries(entries, key)
		_check(out, "filter_has_rows_" + key, not filtered.is_empty(), filtered.size())
		var wrong := 0
		for item in filtered:
			if key != InkLedgerTypes.FILTER_ALL and InkLedgerEngine.source_key(item) != key:
				wrong += 1
		_check(out, "filter_rows_match_" + key, wrong == 0, wrong)


func _check_amount_text(out: Dictionary, entries: Array) -> void:
	_check(out, "text_deposit", _amount(entries, "LED-PI-01") == "+1.000 INK", _amount(entries, "LED-PI-01"))
	_check(out, "text_withdraw", _amount(entries, "LED-PI-02") == "-500 INK", _amount(entries, "LED-PI-02"))
	_check(out, "text_escrow_lock", _amount(entries, "LED-ESC-01") == AppLanguage.tf("Khóa %s INK", ["1.000"]), _amount(entries, "LED-ESC-01"))
	_check(out, "text_appeal_lock", _amount(entries, "LED-APL-01") == AppLanguage.tf("Khóa %s INK", ["100"]), _amount(entries, "LED-APL-01"))
	_check(out, "text_appeal_win", _amount(entries, "LED-APL-WIN") == "+100 INK", _amount(entries, "LED-APL-WIN"))
	_check(out, "text_appeal_forfeit", _amount(entries, "LED-APL-LOSE") == "-100 INK", _amount(entries, "LED-APL-LOSE"))
	_check(out, "text_clawback", _amount(entries, "LED-TR-CLAW") == "-240 INK", _amount(entries, "LED-TR-CLAW"))
	_check(out, "tone_lock", InkLedgerEngine.amount_tone(_find(entries, "LED-ESC-01")) == "locked")
	_check(out, "tone_out", InkLedgerEngine.amount_tone(_find(entries, "LED-PI-02")) == "out")
	_check(out, "tone_in", InkLedgerEngine.amount_tone(_find(entries, "LED-PI-01")) == "in")
	var withdraw := _find(entries, "LED-PI-02")
	_check(out, "pi_conversion_withdraw", is_equal_approx(InkLedgerEngine.pi_value(withdraw), 5.0), InkLedgerEngine.pi_value(withdraw))
	_check(out, "pi_label_withdraw", InkLedgerEngine.pi_label(withdraw) == "5 Pi", InkLedgerEngine.pi_label(withdraw))


func _check_impact(out: Dictionary, entries: Array) -> void:
	var lock := InkLedgerEngine.impact(_find(entries, "LED-ESC-01"))
	_check(out, "impact_lock_available", is_equal_approx(float(lock.get("available", 0.0)), -1000.0), lock)
	_check(out, "impact_lock_locked", is_equal_approx(float(lock.get("locked", 0.0)), 1000.0), lock)
	_check(out, "impact_lock_no_creation", _sum(lock) == 0.0, lock)
	var refund := InkLedgerEngine.impact(_find(entries, "LED-ESC-02"))
	_check(out, "impact_refund_available", is_equal_approx(float(refund.get("available", 0.0)), 1000.0), refund)
	_check(out, "impact_refund_locked", is_equal_approx(float(refund.get("locked", 0.0)), -1000.0), refund)
	_check(out, "impact_refund_no_creation", _sum(refund) == 0.0, refund)
	var deposit := InkLedgerEngine.impact(_find(entries, "LED-PI-01"))
	_check(out, "impact_deposit_available", is_equal_approx(float(deposit.get("available", 0.0)), 1000.0), deposit)
	_check(out, "impact_deposit_no_locked", is_equal_approx(float(deposit.get("locked", 0.0)), 0.0), deposit)
	var forfeit := InkLedgerEngine.impact(_find(entries, "LED-APL-LOSE"))
	_check(out, "impact_forfeit_locked", is_equal_approx(float(forfeit.get("locked", 0.0)), -100.0), forfeit)
	_check(out, "impact_forfeit_available", is_equal_approx(float(forfeit.get("available", 0.0)), 0.0), forfeit)
	var claw := InkLedgerEngine.impact(_find(entries, "LED-TR-CLAW"))
	_check(out, "impact_clawback_locked", is_equal_approx(float(claw.get("locked", 0.0)), -240.0), claw)
	# Doanh thu khóa 90 ngày được GHI CÓ vào ngăn khóa, không trừ ngăn khả dụng.
	var author_rev := InkLedgerEngine.impact(_find(entries, "LED-STORY-REV"))
	_check(out, "impact_author_revenue_no_debit", is_equal_approx(float(author_rev.get("available", 0.0)), 0.0), author_rev)
	_check(out, "impact_author_revenue_locked", is_equal_approx(float(author_rev.get("locked", 0.0)), 36.0), author_rev)
	var translation_rev := InkLedgerEngine.impact(_find(entries, "LED-TR-LOCK"))
	_check(out, "impact_translation_revenue_no_debit", is_equal_approx(float(translation_rev.get("available", 0.0)), 0.0), translation_rev)
	_check(out, "impact_translation_revenue_locked", is_equal_approx(float(translation_rev.get("locked", 0.0)), 86.5), translation_rev)
	# Tiền chia bể đánh giá là INK mới từ quỹ phiên: chỉ cộng ngăn khả dụng, không đảo ngăn khóa.
	var review_pool := InkLedgerEngine.impact(_find(entries, "LED-REV-POOL"))
	_check(out, "impact_review_pool_available", is_equal_approx(float(review_pool.get("available", 0.0)), 7.5), review_pool)
	_check(out, "impact_review_pool_no_locked", is_equal_approx(float(review_pool.get("locked", 0.0)), 0.0), review_pool)
	var translator_pool_refund := InkLedgerEngine.impact(_find(entries, "LED-TR-APP-REFUND"))
	_check(out, "impact_translator_pool_refund_moves", is_equal_approx(float(translator_pool_refund.get("available", 0.0)), 100.0) and is_equal_approx(float(translator_pool_refund.get("locked", 0.0)), -100.0), translator_pool_refund)
	# Dòng chỉ ghi nhận sự kiện hoặc khoản ngoài ví không được đụng số dư người dùng.
	var reader_refund := InkLedgerEngine.impact(_find(entries, "LED-TR-READER"))
	_check(out, "impact_event_only_zero", _sum(reader_refund) == 0.0, reader_refund)
	var tip := InkLedgerEngine.impact(_find(entries, "LED-TIP-01"))
	_check(out, "impact_tip_available", is_equal_approx(float(tip.get("available", 0.0)), 45.0), tip)
	_check(out, "impact_tip_not_locked", is_equal_approx(float(tip.get("locked", 0.0)), 0.0), tip)
	for id in ["LED-TR-APP", "LED-REV-STAKE", "LED-MOD-STAKE", "LED-RPT-01", "LED-STK-01"]:
		var impact := InkLedgerEngine.impact(_find(entries, id))
		_check(out, "impact_balance_" + str(id), _sum(impact) == 0.0, impact)


func _check_deadlines(out: Dictionary, entries: Array, now: int) -> void:
	var escrow := InkLedgerEngine.deadline_info(_find(entries, "LED-ESC-01"), now)
	_check(out, "deadline_escrow_90", bool(escrow.get("has", false)) and int(escrow.get("days", 0)) == 90, escrow)
	var queue := InkLedgerEngine.deadline_info(_find(entries, "LED-TR-APP"), now)
	_check(out, "deadline_queue_30", bool(queue.get("has", false)) and int(queue.get("days", 0)) == 30, queue)
	var translation := InkLedgerEngine.deadline_info(_find(entries, "LED-TR-LOCK"), now)
	_check(out, "deadline_translation_90", bool(translation.get("has", false)) and int(translation.get("days", 0)) == 90, translation)
	var author_revenue := InkLedgerEngine.deadline_info(_find(entries, "LED-STORY-REV"), now)
	_check(out, "deadline_author_revenue_90", bool(author_revenue.get("has", false)) and int(author_revenue.get("days", 0)) == 90, author_revenue)
	var appeal_win := InkLedgerEngine.deadline_info(_find(entries, "LED-APL-WIN"), now)
	_check(out, "deadline_none_on_refund", not bool(appeal_win.get("has", true)), appeal_win)


const VI_CHARS := "ăâđêôơưàáảãạằắẳẵặầấẩẫậèéẻẽẹềếểễệìíỉĩịòóỏõọồốổỗộờớởỡợùúủũụừứửữựỳýỷỹỵ"


func _vi_text(text: String) -> bool:
	var lowered := text.to_lower()
	for index in VI_CHARS.length():
		if lowered.contains(VI_CHARS[index]):
			return true
	return false


## Bản ghi phải đọc được bằng tiếng Anh: không còn chuỗi tiếng Việt nào lọt ra
## ở nhãn loại, số tiền, vùng số dư, trạng thái, hạn chót và phần giải thích.
func _check_english(out: Dictionary, entries: Array, now: int) -> void:
	var previous := AppLanguage.code()
	AppLanguage.set_code("en")
	var leaks: Array = []
	for row in InkLedgerTypes.FILTERS:
		var filter_label := AppLanguage.t(str((row as Array)[1]))
		if _vi_text(filter_label):
			leaks.append(filter_label)
	for row in InkLedgerTypes.STATUS_FILTERS:
		var status_option := AppLanguage.t(str((row as Array)[1]))
		if _vi_text(status_option):
			leaks.append(status_option)
	for row in entries:
		var entry: Dictionary = row
		var texts: Array = [
			InkLedgerEngine.type_label(entry),
			AppLanguage.t(InkLedgerEngine.amount_text(entry)),
			AppLanguage.t(InkLedgerEngine.balance_area_text(entry)),
			AppLanguage.t(InkLedgerEngine.balance_impact_text(entry)),
			AppLanguage.t(InkLedgerDetail.status_explanation(entry)),
			AppLanguage.t(InkLedgerEngine.summary_text([entry])),
			AppLanguage.t(InkLedgerEngine.pi_label(entry)),
			AppLanguage.t(InkLedgerEngine.status_label(entry, now)),
			AppLanguage.t(str(entry.get("detail", ""))),
			AppLanguage.t(str(entry.get("chapter_label", "")))
		]
		var deadline := InkLedgerEngine.deadline_info(entry, now)
		if bool(deadline.get("has", false)):
			texts.append(AppLanguage.t(str(deadline.get("label", ""))))
		for line in InkLedgerEngine.breakdown_lines(entry):
			var detail: Dictionary = line
			texts.append(AppLanguage.t(str(detail.get("title", ""))))
			texts.append(AppLanguage.t(str(detail.get("value", ""))))
		for text in texts:
			if _vi_text(str(text)):
				leaks.append(str(text))
	# Dòng mốc xử lý phải dùng nhãn riêng, không mượn nhãn khoản cọc 20 INK.
	var funnel := _find(entries, "LED-RPT-FUNNEL")
	var funnel_en := InkLedgerEngine.type_label(funnel)
	_check(out, "type_label_funnel_en", funnel_en == "Report funnel milestone · 48 h · no wallet deduction", funnel_en)
	_check(out, "funnel_event_no_pi", InkLedgerEngine.pi_label(funnel) == "0 Pi", InkLedgerEngine.pi_label(funnel))
	AppLanguage.set_code("vi")
	var funnel_vi := InkLedgerEngine.type_label(funnel)
	_check(out, "type_label_funnel_vi", funnel_vi == "Mốc phễu tố cáo 48 giờ · không trừ ví", funnel_vi)
	AppLanguage.set_code(previous)
	_check(out, "english_has_no_vietnamese", leaks.is_empty(), leaks.slice(0, 6))


func _check_reconciliation_locales(out: Dictionary) -> void:
	var previous := AppLanguage.code()
	var locale_prefixes := {
		"en": "Additional reconciliation pending",
		"vi": "Chờ đối soát bổ sung",
		"es": "Pendiente de conciliación adicional",
		"fr": "Rapprochement supplémentaire en attente",
		"de": "Zusätzlicher Abgleich ausstehend",
		"ru": "Ожидает дополнительной сверки",
		"pt": "Aguardando conciliação adicional",
		"id": "Menunggu rekonsiliasi tambahan",
		"th": "รอการกระทบยอดเพิ่มเติม",
		"ja": "追加照合待ち",
		"ko": "추가 정산 대기",
		"zh": "等待补充对账"
	}
	var locales: Array = locale_prefixes.keys()
	var amount_labels := {
		"en": "15 INK pending reconciliation",
		"vi": "Chờ đối soát · 15 INK",
		"es": "Pendiente de conciliación · 15 INK",
		"fr": "Rapprochement en attente · 15 INK",
		"de": "Abgleich ausstehend · 15 INK",
		"ru": "Ожидает сверки · 15 INK",
		"pt": "Aguardando conciliação · 15 INK",
		"id": "Menunggu rekonsiliasi · 15 INK",
		"th": "รอการกระทบยอด · 15 INK",
		"ja": "照合待ち · 15 INK",
		"ko": "정산 대기 · 15 INK",
		"zh": "待对账 · 15 INK"
	}
	locales.sort()
	var translated_count := 0
	for raw_code in locales:
		var code := str(raw_code)
		AppLanguage.set_code(code)
		var label := InkLedgerEngine.label_text({
			"type": "recovery_debt",
			"label": "Chờ đối soát bổ sung · INKBAY"
		})
		var amount := InkLedgerEngine.amount_text({
			"type": "recovery_debt",
			"display_ink": 15.0,
			"event_only": true
		})
		var detail := InkLedgerEngine.detail_text({
			"type": "recovery_debt",
			"detail": "Thiếu cọc chất lượng bản dịch 100 INK."
		})
		var expected := str(locale_prefixes.get(code, ""))
		var amount_ok := amount == str(amount_labels.get(code, ""))
		var detail_ok := code == "vi" or detail != "Thiếu cọc chất lượng bản dịch 100 INK."
		var ok := label.begins_with(expected) and amount_ok and detail_ok
		_check(out, "reconciliation_locale_%s" % code, ok, {
			"label": label,
			"amount": amount,
			"detail": detail
		})
		if ok:
			translated_count += 1
	AppLanguage.set_code(previous)
	_check(out, "reconciliation_locales_12", translated_count == 12, translated_count)


func _find(entries: Array, id: String) -> Dictionary:
	for row in entries:
		var entry: Dictionary = row
		if str(entry.get("id", "")) == id:
			return entry
	return {}


func _amount(entries: Array, id: String) -> String:
	return InkLedgerEngine.amount_text(_find(entries, id))


func _sum(impact: Dictionary) -> float:
	return snappedf(float(impact.get("available", 0.0)) + float(impact.get("locked", 0.0)), 0.01)


func _check(out: Dictionary, key: String, condition: bool, detail: Variant = "") -> void:
	checks_run += 1
	if not condition:
		out["failed_" + key] = detail


func _check_once(out: Dictionary, key: String, condition: bool, detail: Variant = "") -> void:
	if not condition and not out.has("failed_" + key):
		out["failed_" + key] = detail


func _bool_count(out: Dictionary) -> int:
	return checks_run


func _failed_count(out: Dictionary) -> int:
	var count := 0
	for key in out.keys():
		if str(key).begins_with("failed_"):
			count += 1
	return count
