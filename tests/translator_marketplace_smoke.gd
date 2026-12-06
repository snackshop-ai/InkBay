extends RefCounted

## Kiểm thử cơ chế Trung tâm Dịch giả: chặn tuyệt đối tự dịch truyện mình,
# cọc 200 INK, khóa 1 dịch giả / 1 ngôn ngữ và nhãn hàng chờ 30 ngày.
# Chỉ hàm thuần: không đọc/ghi user:// và không phát sinh INK.

const MARKET = preload("res://scripts/translator_marketplace_engine.gd")
const TYPES = preload("res://scripts/recruitment_flow_types.gd")


func run() -> Dictionary:
	var out: Dictionary = {}
	_check_constants(out)
	_check_self_translation(out)
	_check_deposit_gate(out)
	_check_cert_filter(out)
	_check_status_labels(out)
	_check_consequences(out)
	out["smoke_total"] = _bool_count(out)
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out


func _check_constants(out: Dictionary) -> void:
	_check(out, "stake_is_200_ink", is_equal_approx(MARKET.STAKE_INK, 200.0))
	_check(out, "stake_is_2_pi", is_equal_approx(MARKET.STAKE_INK / 100.0, 2.0))
	_check(out, "translator_escrow_is_1000", is_equal_approx(TYPES.TRANSLATOR_ESCROW_INK, 1000.0))
	_check(out, "translator_escrow_is_365_days", TYPES.TRANSLATOR_ESCROW_DAYS == 365 and TYPES.TRANSLATOR_ESCROW_SECONDS == 365 * 86400)
	_check(out, "waitlist_is_30_days", MARKET.WAITLIST_DAYS == 30 and MARKET.WAITLIST_SECONDS == 30 * 86400)
	_check(out, "self_message_exact", MARKET.SELF_TRANSLATION_MESSAGE == "Không thể đăng ký làm dịch giả cho chính bộ truyện của mình.")


func _job(overrides: Dictionary = {}) -> Dictionary:
	var job := {
		"id": "hp5", "story_id": "s2", "story_title": "Mùa Hạ Không Có Mưa",
		"author": "Trần Mộc", "author_id": "author_tranmoc",
		"code": "en", "name": "English", "source_language": "vi", "target_language": "en",
		"status": "Đang mở", "share": 20
	}
	for key in overrides.keys():
		job[key] = overrides[key]
	return job


func _check_self_translation(out: Dictionary) -> void:
	var viewer := {"author": "Hạ Vũ", "author_id": "author_havu"}
	_check(out, "self_by_author_id", MARKET.is_self_translation(_job({"author": "Bút danh khác", "author_id": "author_havu"}), viewer))
	_check(out, "self_by_name", MARKET.is_self_translation(_job({"author": "  hạ   vũ ", "author_id": ""}), viewer))
	_check(out, "self_other_author_allowed", not MARKET.is_self_translation(_job({}), viewer))
	_check(out, "self_without_viewer_not_blocked", not MARKET.is_self_translation(_job({}), {}))
	_check(out, "self_author_account_field", MARKET.is_self_translation(_job({"author_id": "", "author_account_id": "author_havu"}), viewer))
	_check(out, "normalize_name_collapses", MARKET.normalize_name("  Hạ   Vũ ") == "hạ vũ")


func _check_deposit_gate(out: Dictionary) -> void:
	var viewer := {"author": "Hạ Vũ", "author_id": "author_havu"}
	var own_job := _job({"author": "Hạ Vũ", "author_id": "author_havu"})
	var self_rich: Dictionary = MARKET.validate_deposit(own_job, ["en-vi"], 10000.0, false, viewer)
	_check(out, "deposit_self_blocked", not bool(self_rich.get("ok", true)) and str(self_rich.get("code", "")) == "self_translation")
	_check(out, "deposit_self_message", str(self_rich.get("message", "")) == MARKET.SELF_TRANSLATION_MESSAGE)
	var self_poor: Dictionary = MARKET.validate_deposit(own_job, ["en-vi"], 0.0, true, viewer)
	_check(out, "deposit_self_before_balance_and_duplicate", str(self_poor.get("code", "")) == "self_translation")
	var closed: Dictionary = MARKET.validate_deposit(_job({"status": "Đã đóng"}), ["en-vi"], 1000.0, false, viewer)
	_check(out, "deposit_closed_job", str(closed.get("code", "")) == "job_closed")
	var mismatch: Dictionary = MARKET.validate_deposit(_job({"code": "zh", "target_language": "zh"}), ["en-vi"], 1000.0, false, viewer)
	_check(out, "deposit_cert_mismatch", str(mismatch.get("code", "")) == "cert_mismatch")
	var duplicate: Dictionary = MARKET.validate_deposit(_job({}), ["en-vi"], 1000.0, true, viewer)
	_check(out, "deposit_already_applied", str(duplicate.get("code", "")) == "already_applied")
	var poor: Dictionary = MARKET.validate_deposit(_job({}), ["en-vi"], 199.99, false, viewer)
	_check(out, "deposit_insufficient", str(poor.get("code", "")) == "insufficient_balance")
	var ok: Dictionary = MARKET.validate_deposit(_job({}), ["en-vi"], 200.0, false, viewer)
	_check(out, "deposit_ok_at_200", bool(ok.get("ok", false)) and str(ok.get("code", "")) == "ok")
	_check(out, "deposit_ok_message_escrow", str(ok.get("message", "")).contains("200") and str(ok.get("message", "")).contains("ESCROW"))
	_check(out, "deposit_accepts_directed_key", bool(MARKET.validate_deposit(_job({}), ["vi->en"], 200.0, false, viewer).get("ok", false)))


func _check_cert_filter(out: Dictionary) -> void:
	var en_job := _job({})
	var zh_job := _job({"code": "zh", "target_language": "zh"})
	_check(out, "cert_filter_en_match", MARKET.job_matches_cert(en_job, ["en-vi"]))
	_check(out, "cert_same_target_other_source_locked", not MARKET.job_matches_oriented(_job({"source_language": "ja", "target_language": "en"}), ["en-vi"]))
	_check(out, "cert_other_target_locked", not MARKET.job_matches_oriented(_job({"source_language": "vi", "target_language": "zh"}), ["en-vi"]))
	_check(out, "cert_exact_direction_unlocks", MARKET.job_matches_oriented(_job({"source_language": "ja", "target_language": "zh"}), ["ja->zh"]))
	_check(out, "cert_reverse_direction_locked", not MARKET.job_matches_oriented(_job({"source_language": "ja", "target_language": "zh"}), ["zh->ja"]))
	_check(out, "cert_same_language_job_has_no_key", MARKET.job_matches_oriented(_job({"source_language": "en", "target_language": "en"}), ["en-vi"]) == false)
	_check(out, "cert_uppercase_codes_canonical", MARKET.job_matches_oriented(_job({"source_language": "KO", "target_language": "JA"}), ["ko->ja"]))
	_check(out, "oriented_label_arrow", MARKET.oriented_pair_key_from_label("ja->en") == "ja|en")
	_check(out, "oriented_label_legacy", MARKET.oriented_pair_key_from_label("en-vi") == "vi|en")
	_check(out, "oriented_label_blank", MARKET.oriented_pair_key_from_label("") == "")
	_check(out, "cert_direction_label", MARKET.cert_direction_label("ja->en") == "JA→EN")
	_check(out, "cert_filter_zh_locked", not MARKET.job_matches_cert(zh_job, ["en-vi"]))
	_check(out, "cert_filter_no_cert_locked", not MARKET.job_matches_cert(en_job, []))
	var en_vi := _job({"source_language": "en", "target_language": "vi"})
	var vi_en := _job({"source_language": "vi", "target_language": "en"})
	_check(out, "cert_en_vi_accepts_en_vi", MARKET.job_matches_cert(en_vi, ["en->vi"]))
	_check(out, "cert_en_vi_rejects_vi_en_cert", not MARKET.job_matches_cert(en_vi, ["vi->en"]))
	_check(out, "cert_vi_en_rejects_en_vi_cert", not MARKET.job_matches_cert(vi_en, ["en->vi"]))
	_check(out, "cert_vi_en_accepts_vi_en", MARKET.job_matches_cert(vi_en, ["vi->en"]))
	_check(out, "cert_direction_display_both_names", MARKET.job_direction_display(en_vi).contains("Anh") and MARKET.job_direction_display(en_vi).contains("Việt") and MARKET.job_direction_display(en_vi).contains("→"), MARKET.job_direction_display(en_vi))
	var reverse_deposit: Dictionary = MARKET.validate_deposit(en_vi, ["vi->en"], 500.0, false, {"author": "Người khác"})
	_check(out, "deposit_reverse_cert_mismatch", str(reverse_deposit.get("code", "")) == "cert_mismatch", reverse_deposit)
	var exact_deposit: Dictionary = MARKET.validate_deposit(en_vi, ["en->vi"], 500.0, false, {"author": "Người khác"})
	_check(out, "deposit_exact_cert_ok", bool(exact_deposit.get("ok", false)), exact_deposit)
	_check(out, "pair_key_symmetric", MARKET.pair_key("en", "vi") == MARKET.pair_key("vi", "en"))
	_check(out, "pair_key_label", MARKET.pair_key_from_label("EN-VI") == MARKET.pair_key("vi", "en"))
	_check(out, "job_pair_key_from_code", MARKET.job_pair_key(_job({"source_language": "", "target_language": "", "code": "ja"})) == MARKET.pair_key("vi", "ja"))
	_check(out, "pair_display_vietnamese", MARKET.job_pair_display(en_job) == "Việt – Anh")
	_check(out, "locked_reason_mentions_cert", MARKET.locked_reason(zh_job, ["en-vi"]).contains("ACTIVE"))
	_check(out, "locked_reason_empty_when_matched", MARKET.locked_reason(en_job, ["en-vi"]).is_empty())
	_check(out, "locked_reason_mentions_direction", MARKET.locked_reason(zh_job, ["en-vi"]).contains("→"))
	var keys := {"s2|en": true}
	_check(out, "language_taken_exact", MARKET.language_taken(keys, "s2", "EN"))
	_check(out, "language_free_other_story", not MARKET.language_taken(keys, "s1", "en"))


func _check_status_labels(out: Dictionary) -> void:
	_check(out, "status_reviewing", MARKET.status_headline(TYPES.SESSION_REVIEWING) == "Đang đánh giá")
	_check(out, "status_waiting_author", MARKET.status_headline(TYPES.SESSION_WAITING_AUTHOR) == "Chờ tác giả duyệt")
	_check(out, "status_accepted", MARKET.status_headline(TYPES.SESSION_ACCEPTED) == "Được nhận · Đã dùng 200 INK")
	_check(out, "status_waitlisted_30", MARKET.status_headline(TYPES.SESSION_WAITLISTED, 30) == "Trong hàng chờ · còn 30 ngày")
	_check(out, "status_waitlisted_zero", MARKET.status_headline(TYPES.SESSION_WAITLISTED, 0) == "Trong hàng chờ · còn 0 ngày")
	_check(out, "status_expired_refunded", MARKET.status_headline(TYPES.SESSION_EXPIRED, 0, true) == "Hết 30 ngày · đã hoàn 200 INK")
	_check(out, "status_expired_not_refunded", MARKET.status_headline(TYPES.SESSION_EXPIRED, 0, false) == "Hết 30 ngày · không giữ cọc")
	_check(out, "status_rejected_refunded", MARKET.status_headline(TYPES.SESSION_REJECTED, 0, true) == "Bị từ chối · đã hoàn 200 INK")
	_check(out, "status_unknown", MARKET.status_headline("KHAC") == "Đang xử lý")


func _check_consequences(out: Dictionary) -> void:
	var candidate := {"pen_name": "Lam Vũ", "target_language": "en", "story_title": "Người Giữ Đèn Biển"}
	var consequences: Dictionary = MARKET.accept_consequences(candidate, 3)
	var lines: Array = consequences.get("lines", [])
	var text := " ".join(PackedStringArray(lines))
	_check(out, "consequences_five_lines", lines.size() >= 5)
	_check(out, "consequences_title_names_candidate", str(consequences.get("title", "")).contains("Lam Vũ"))
	_check(out, "consequences_mentions_200", text.contains("200 INK"))
	_check(out, "consequences_mentions_30_days", text.contains("30 ngày"))
	_check(out, "consequences_mentions_90_days", text.contains("90 ngày"))
	_check(out, "consequences_mentions_translator_365_escrow", text.contains("1.000 INK") and text.contains("365 ngày"))
	_check(out, "consequences_mentions_waitlist_count", text.contains("3 hồ sơ"))
	_check(out, "consequences_mentions_badge", text.contains("huy hiệu Dịch giả"))
	_check(out, "consequences_mentions_no_self_stake", text.contains("tự stake"))


func _check(out: Dictionary, key: String, value: bool, detail: Variant = null) -> void:
	out[key] = bool(value)
	if not bool(value):
		out["failed_" + key] = str(detail) if detail != null else "false"


func _bool_count(out: Dictionary) -> int:
	var total := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("smoke_"):
			total += 1
	return total


func _failed_count(out: Dictionary) -> int:
	var failed := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("smoke_") and not bool(out[key]):
			failed += 1
	return failed
