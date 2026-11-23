class_name AuthorPublishState
extends RefCounted

# Cầu nối giữa engine thuần và ví/tác phẩm thật.
# Mọi thay đổi INK đều đi qua WalletState và ghi sổ cái.

var wallet: WalletState
var store: Variant
var report_center: Variant


func _init(p_wallet: WalletState, p_store: Variant, p_report_center: Variant = null) -> void:
	wallet = p_wallet
	store = p_store
	report_center = p_report_center


func _now() -> int:
	return int(Time.get_unix_time_from_system())


func _save() -> void:
	if wallet != null:
		wallet.save_now()


## Ký quỹ thuộc đúng tài khoản đang đăng nhập. Ví mô phỏng dùng chung, nên
# nếu không lọc theo chủ sở hữu thì Studio của độc giả sẽ thấy cọc của Hạ Vũ.
func _escrow_owned(escrow: Dictionary) -> bool:
	if store == null:
		return true
	var author := str(escrow.get("author", "")).strip_edges()
	var account_name := str(store.current_author_name())
	if not author.is_empty() and not account_name.is_empty():
		return author == account_name
	var account_id := str(escrow.get("author_user_id", ""))
	if account_id.is_empty():
		return false
	return account_id == str(store.current_author_account_id())


func escrows() -> Array:
	var out: Array = []
	for escrow in wallet.story_escrows:
		if _escrow_owned(escrow):
			out.append(escrow)
	return out


func escrow_for(story_id: String) -> Dictionary:
	for escrow in wallet.story_escrows:
		if str(escrow.get("story_id", "")) == story_id:
			return escrow
	return {}


func active_escrows() -> Array:
	var out: Array = []
	for escrow in escrows():
		if AuthorPublishTypes.is_active(str(escrow.get("status", ""))):
			out.append(escrow)
	return out


func active_escrow() -> Dictionary:
	for escrow in active_escrows():
		if str(escrow.get("status", "")) == AuthorPublishTypes.STATUS_SAFE:
			return escrow
	var active := active_escrows()
	return active[0] if not active.is_empty() else {}


func total_locked_ink() -> float:
	var total := 0.0
	for escrow in active_escrows():
		total += float(escrow.get("deposit_ink", AuthorPublishTypes.STORY_DEPOSIT_INK))
	return snappedf(total, 0.01)


func ensure_demo(at: int = 0) -> void:
	var now := _now() if at <= 0 else at
	if store == null:
		return
	var account_name := str(store.current_author_name())
	if not store.is_seeded_author(account_name):
		return
	var seed_story: Dictionary = store.story_by_id(AuthorPublishData.SEED_STORY_ID)
	if seed_story.is_empty() or str(seed_story.get("author", "")) != account_name:
		return
	if bool(wallet.story_escrow_seeded):
		_sync_moderator_lock()
		return
	wallet.story_escrow_seeded = true
	if not escrow_for(AuthorPublishData.SEED_STORY_ID).is_empty():
		_sync_moderator_lock()
		_save()
		return
	if wallet.available_leaf + 0.000001 < AuthorPublishTypes.STORY_DEPOSIT_INK:
		_save()
		return
	var lock := wallet.lock_story_escrow(
		AuthorPublishTypes.STORY_DEPOSIT_INK,
		AuthorPublishData.SEED_STORY_ID,
		"Ký quỹ tác phẩm · %s" % AuthorPublishData.SEED_STORY_TITLE,
		"Khóa 1.000 INK trong 90 ngày cho tác phẩm đã xuất bản."
	)
	if bool(lock.get("ok", false)):
		wallet.story_escrows.append(AuthorPublishData.seed_escrow(now))
	_sync_moderator_lock()
	_save()


func _sync_moderator_lock() -> void:
	if store == null:
		return
	if not bool(store.author_badge_active()):
		return
	lock_moderator_role("author")


func publish_story(story: Dictionary, proof: Dictionary, at: int = 0) -> Dictionary:
	var now := _now() if at <= 0 else at
	var story_id := str(story.get("id", ""))
	var title := str(story.get("title", "Tác phẩm"))
	if story_id.is_empty():
		return {"ok": false, "message": "Tác phẩm chưa có mã định danh."}
	var current := escrow_for(story_id)
	if not current.is_empty() and AuthorPublishTypes.is_active(str(current.get("status", ""))):
		return {"ok": true, "message": "Tác phẩm đã có ký quỹ 1.000 INK; không trừ thêm.", "escrow": current, "already_funded": true}
	var lock: Dictionary = wallet.lock_story_escrow(
		AuthorPublishTypes.STORY_DEPOSIT_INK,
		story_id,
		"Ký quỹ tác phẩm · %s" % title,
		"Khóa 1.000 INK trong 90 ngày; hoàn đủ nếu không vi phạm."
	)
	if not bool(lock.get("ok", false)):
		return lock
	var story_author := str(story.get("author", "Tác giả"))
	if store != null:
		var fallback_author := str(store.get("creator_author")) if "creator_author" in store else str(story_author)
		if store.has_method("current_author_name"):
			fallback_author = str(store.current_author_name())
		story_author = str(story.get("author", fallback_author))
	var story_author_id := str(story.get("author_id", story.get("author_account_id", "")))
	if story_author_id.is_empty() and store != null and store.has_method("author_account_id"):
		story_author_id = str(store.author_account_id(story_author))
	var escrow := AuthorPublishEngine.new_escrow(
		story_id,
		title,
		story_author,
		story_author_id,
		proof,
		now
	)
	wallet.story_escrows.append(escrow)
	var badge_activated := false
	if store != null and not bool(store.author_badge_active()):
		store.activate_story_author_badge()
		badge_activated = true
	var moderator := lock_moderator_role("author")
	_save()
	var message := "Đã khóa 1.000 INK ký quỹ 90 ngày."
	if badge_activated:
		message += " Huy hiệu Tác giả đã kích hoạt."
	if bool(moderator.get("ok", false)):
		message += " Quyền nhận ca kiểm duyệt mới đã đóng."
	return {
		"ok": true,
		"message": message,
		"escrow": escrow,
		"badge_activated": badge_activated,
		"moderator": moderator,
		"already_funded": false
	}


func update_proof(story_id: String, proof: Dictionary) -> void:
	var escrow := escrow_for(story_id)
	if escrow.is_empty():
		return
	escrow["proof"] = proof.duplicate(true)
	_save()


func lock_moderator_role(role: String) -> Dictionary:
	if report_center == null:
		return {"ok": false, "message": "Chưa có hồ sơ kiểm duyệt trong phiên này."}
	var account_id := str(store.current_author_account_id()) if store != null else AuthorPublishData.AUTHOR_USER_ID
	if report_center.has_method("convert_moderator_role_for"):
		return report_center.convert_moderator_role_for(account_id, role)
	return report_center.convert_moderator_role(role)


func moderator_profile() -> Dictionary:
	if report_center == null:
		return {}
	var account_id := str(store.current_author_account_id()) if store != null else AuthorPublishData.AUTHOR_USER_ID
	if report_center.has_method("moderator_profile_for"):
		return report_center.moderator_profile_for(account_id)
	return {}


func moderator_blocked() -> bool:
	var profile := moderator_profile()
	var status := str(profile.get("status", ""))
	return status == "LOCKED_CONFLICT_OF_INTEREST" or status == "INELIGIBLE_ROLE"


func moderator_status_label() -> String:
	var profile := moderator_profile()
	var status := str(profile.get("status", ""))
	if status == "LOCKED_CONFLICT_OF_INTEREST":
		return "Đã khóa kiểm duyệt · xung đột lợi ích"
	if status == "INELIGIBLE_ROLE":
		return "Không đủ điều kiện kiểm duyệt"
	if status == "":
		return "Chưa có hồ sơ kiểm duyệt"
	return "Đang hoạt động · sẽ khóa khi đăng tác phẩm"


func report_notice(story_id: String, consensus_permille: int = 920, at: int = 0) -> Dictionary:
	var now := _now() if at <= 0 else at
	var escrow := escrow_for(story_id)
	if escrow.is_empty():
		return {"ok": false, "message": "Không tìm thấy tác phẩm đang ký quỹ."}
	if str(escrow.get("status", "")) != AuthorPublishTypes.STATUS_SAFE:
		return {"ok": false, "message": "Tác phẩm không ở trạng thái an toàn để nhận thông báo mới."}
	if consensus_permille < AuthorPublishTypes.CONSENSUS_MIN_PERMILLE:
		return {"ok": false, "message": "Tỷ lệ đồng thuận phải đạt tối thiểu 90%."}
	escrow["status"] = AuthorPublishTypes.STATUS_NOTICE
	escrow["notice"] = {
		"case_id": "demo_%s" % story_id,
		"reason": "Đạo nhái",
		"consensus_permille": consensus_permille,
		"reporter_count": AuthorPublishData.REPORTER_NAMES.size(),
		"at": now,
		"summary": "10/10 phiếu hợp lệ, đồng thuận %d%% rằng tác phẩm vi phạm." % AuthorPublishEngine.consensus_percent(consensus_permille)
	}
	_save()
	return {"ok": true, "message": "Đã ghi thông báo tố cáo đạt %d%% đồng thuận." % AuthorPublishEngine.consensus_percent(consensus_permille), "escrow": escrow}


func submit_appeal(story_id: String, reason: String, evidence: String, at: int = 0) -> Dictionary:
	var now := _now() if at <= 0 else at
	var escrow := escrow_for(story_id)
	if escrow.is_empty():
		return {"ok": false, "message": "Không tìm thấy tác phẩm."}
	if str(escrow.get("status", "")) != AuthorPublishTypes.STATUS_NOTICE:
		return {"ok": false, "message": "Chỉ khiếu nại được khi có thông báo tố cáo ≥ 90% đồng thuận."}
	var clean_reason := reason.strip_edges()
	var clean_evidence := evidence.strip_edges()
	if clean_reason.length() < 8:
		return {"ok": false, "message": "Nêu lý do phản biện ít nhất 8 ký tự."}
	if clean_evidence.length() < 12:
		return {"ok": false, "message": "Bổ sung bằng chứng phản biện ít nhất 12 ký tự."}
	var lock: Dictionary = wallet.lock_appeal_deposit(
		AuthorPublishTypes.APPEAL_DEPOSIT_INK,
		"Cọc khiếu nại · %s" % str(escrow.get("title", "Tác phẩm")),
		"Khóa 100 INK để xét duyệt lại kết luận Cấp 1.",
		str(escrow.get("story_id", ""))
	)
	if not bool(lock.get("ok", false)):
		return lock
	escrow["status"] = AuthorPublishTypes.STATUS_APPEAL
	escrow["appeal"] = {
		"state": "submitted",
		"reason": clean_reason,
		"evidence": clean_evidence,
		"deposit_ink": AuthorPublishTypes.APPEAL_DEPOSIT_INK,
		"requested_at": now,
		"route": "Cấp 2 & Cấp 3 xét duyệt lại"
	}
	_save()
	return {"ok": true, "message": "Đã nhận khiếu nại · cọc 100 INK · chuyển Cấp 2 & Cấp 3.", "escrow": escrow}


func resolve_appeal(story_id: String, violation: bool, at: int = 0) -> Dictionary:
	var now := _now() if at <= 0 else at
	var escrow := escrow_for(story_id)
	if escrow.is_empty():
		return {"ok": false, "message": "Không tìm thấy tác phẩm."}
	if str(escrow.get("status", "")) != AuthorPublishTypes.STATUS_APPEAL:
		return {"ok": false, "message": "Tác phẩm không có khiếu nại đang chờ xét duyệt."}
	if not violation:
		wallet.release_appeal_deposit(
			AuthorPublishTypes.APPEAL_DEPOSIT_INK,
			"Hoàn cọc khiếu nại · %s" % str(escrow.get("title", "Tác phẩm")),
			"Khiếu nại được chấp nhận: giữ nguyên chu kỳ 90 ngày và hoàn 100 INK.",
			story_id
		)
		escrow["status"] = AuthorPublishTypes.STATUS_SAFE
		escrow["appeal"]["state"] = "overturned"
		escrow["resolution"] = {
			"verdict": AuthorPublishTypes.VERDICT_CLEAN,
			"at": now,
			"message": "Kết luận cuối cùng: KHÔNG VI PHẠM. Cọc 1.000 INK tiếp tục chu kỳ 90 ngày; hoàn 100 INK khiếu nại."
		}
		_save()
		return {"ok": true, "message": "Khiếu nại thành công · hoàn 100 INK · giữ ký quỹ 90 ngày.", "escrow": escrow}
	wallet.forfeit_appeal_deposit(
		AuthorPublishTypes.APPEAL_DEPOSIT_INK,
		"Tịch thu cọc khiếu nại · %s" % str(escrow.get("title", "Tác phẩm")),
		"Khiếu nại thất bại: tịch thu 100 INK cùng 1.000 INK cọc tác phẩm.",
		story_id
	)
	wallet.forfeit_story_escrow(
		story_id,
		"Tịch thu ký quỹ · %s" % str(escrow.get("title", "Tác phẩm")),
		"Kết luận VI PHẠM: tịch thu 1.000 INK, chia 20% / 80%."
	)
	var plan := AuthorPublishEngine.distribution(
		AuthorPublishTypes.VERDICT_VIOLATION,
		true,
		AuthorPublishData.reporters(),
		AuthorPublishData.moderators()
	)
	escrow["status"] = AuthorPublishTypes.STATUS_FORFEITED
	escrow["appeal"]["state"] = "upheld"
	escrow["settlement"] = plan
	escrow["resolution"] = {
		"verdict": AuthorPublishTypes.VERDICT_VIOLATION,
		"at": now,
		"message": "Kết luận cuối cùng: VI PHẠM. Tịch thu 1.100 INK (1.000 cọc tác phẩm + 100 cọc khiếu nại)."
	}
	escrow["resolved_at"] = now
	_save()
	return {"ok": true, "message": "Khiếu nại thất bại · tịch thu 1.100 INK · chia 220 / 880.", "escrow": escrow, "settlement": plan}


func forfeit_without_appeal(story_id: String, at: int = 0) -> Dictionary:
	var now := _now() if at <= 0 else at
	var escrow := escrow_for(story_id)
	if escrow.is_empty():
		return {"ok": false, "message": "Không tìm thấy tác phẩm."}
	if str(escrow.get("status", "")) != AuthorPublishTypes.STATUS_NOTICE:
		return {"ok": false, "message": "Tác phẩm không có thông báo tố cáo đang chờ kết luận."}
	wallet.forfeit_story_escrow(
		story_id,
		"Tịch thu ký quỹ · %s" % str(escrow.get("title", "Tác phẩm")),
		"Tác giả không khiếu nại: tịch thu 1.000 INK, chia 20% / 80%."
	)
	var plan := AuthorPublishEngine.distribution(
		AuthorPublishTypes.VERDICT_VIOLATION,
		false,
		AuthorPublishData.reporters(),
		AuthorPublishData.moderators()
	)
	escrow["status"] = AuthorPublishTypes.STATUS_FORFEITED
	escrow["settlement"] = plan
	escrow["resolution"] = {
		"verdict": AuthorPublishTypes.VERDICT_VIOLATION,
		"at": now,
		"message": "Kết luận cuối cùng: VI PHẠM (không khiếu nại). Tịch thu 1.000 INK."
	}
	escrow["resolved_at"] = now
	_save()
	return {"ok": true, "message": "Đã chốt VI PHẠM · tịch thu 1.000 INK · chia 200 / 800.", "escrow": escrow, "settlement": plan}


func advance_days(days: int, at: int = 0) -> Dictionary:
	var now := _now() if at <= 0 else at
	var shift := maxi(0, days) * 86400
	for escrow in escrows():
		if not AuthorPublishTypes.is_active(str(escrow.get("status", ""))):
			continue
		escrow["started_at"] = int(escrow.get("started_at", now)) - shift
		escrow["refund_due_at"] = int(escrow.get("refund_due_at", now)) - shift
	_save()
	var refunded := process_refunds(now)
	return {"ok": true, "refunded": refunded, "message": "Đã tua %d ngày · hoàn %d ký quỹ." % [days, refunded.size()]}


func process_refunds(at: int = 0) -> Array:
	var now := _now() if at <= 0 else at
	var refunded: Array = []
	for escrow in wallet.story_escrows:
		if str(escrow.get("status", "")) != AuthorPublishTypes.STATUS_SAFE:
			continue
		if now < int(escrow.get("refund_due_at", 0)):
			continue
		var result: Dictionary = wallet.refund_story_escrow(
			str(escrow.get("story_id", "")),
			"Hoàn ký quỹ 90 ngày · %s" % str(escrow.get("title", "Tác phẩm")),
			"Không có vi phạm trong 90 ngày: hoàn đủ 1.000 INK."
		)
		if bool(result.get("ok", false)):
			escrow["status"] = AuthorPublishTypes.STATUS_REFUNDED
			escrow["refunded_at"] = now
			escrow["resolution"] = {
				"verdict": AuthorPublishTypes.VERDICT_CLEAN,
				"at": now,
				"message": "Hết 90 ngày sạch vi phạm: hoàn đủ 1.000 INK về ví khả dụng."
			}
			refunded.append(str(escrow.get("story_id", "")))
	_save()
	return refunded
