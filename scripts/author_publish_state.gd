class_name AuthorPublishState
extends RefCounted

# Cầu nối giữa engine thuần và ví/tác phẩm thật.
# Mọi thay đổi INK đều đi qua WalletState và ghi sổ cái.

var wallet: WalletState
var store: Variant
var report_center: Variant
var now_override := 0


func _init(p_wallet: WalletState, p_store: Variant, p_report_center: Variant = null) -> void:
	wallet = p_wallet
	store = p_store
	report_center = p_report_center


func _now() -> int:
	return now_override if now_override > 0 else int(Time.get_unix_time_from_system())


func _save() -> void:
	if wallet != null:
		wallet.save_now()


## Ký quỹ thuộc đúng tài khoản đang đăng nhập. Ví dùng chung cho nhiều tài
# khoản, nên nếu không lọc theo chủ sở hữu thì Studio sẽ thấy cọc của người khác.
func _escrow_owned(escrow: Dictionary) -> bool:
	if store == null:
		return true
	var author := str(escrow.get("author", "")).strip_edges()
	var account_name := ""
	if store.has_method("current_author_name"):
		account_name = str(store.current_author_name())
	if not author.is_empty() and not account_name.is_empty():
		return author == account_name
	var account_id := str(escrow.get("author_user_id", ""))
	if account_id.is_empty():
		return false
	if not store.has_method("current_author_account_id"):
		return true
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
	if not current.is_empty():
		if str(current.get("status", "")) == AuthorPublishTypes.STATUS_FORFEITED:
			return {"ok": false, "message": "Tác phẩm đã bị kết luận vi phạm và thu hồi ký quỹ; không thể đăng lại.", "escrow": current, "already_funded": false}
		var message := "Tác phẩm đã ký quỹ 1.000 INK đúng một lần; không trừ thêm."
		if str(current.get("status", "")) == AuthorPublishTypes.STATUS_REFUNDED:
			message = "Tác phẩm đã hoàn cọc 1.000 INK; chỉnh sửa không cần đặt cọc lại."
		return {"ok": true, "message": message, "escrow": current, "already_funded": true}
	var penalty := ViolationPenaltyEngine.can_publish_new(escrows(), now)
	if not bool(penalty.get("ok", true)):
		return {"ok": false, "message": str(penalty.get("message", "Đang trong thời hạn phạt đăng truyện mới.")), "ban": penalty.get("ban", {})}
	var lock: Dictionary = wallet.lock_story_escrow(
		AuthorPublishTypes.STORY_DEPOSIT_INK,
		story_id,
		"Ký quỹ tác phẩm · %s" % title,
		"Khóa 1.000 INK trong 365 ngày; hoàn đủ nếu không vi phạm."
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
		now,
		AuthorPublishEngine.story_meta(story)
	)
	wallet.story_escrows.append(escrow)
	var badge_activated := false
	if store != null and not bool(store.author_badge_active()):
		store.activate_story_author_badge()
		badge_activated = true
	var moderator := lock_moderator_role("author")
	_save()
	var message := "Đã khóa 1.000 INK ký quỹ 365 ngày."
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
	var account_id := AuthorPublishData.AUTHOR_USER_ID
	if store != null and store.has_method("current_author_account_id"):
		account_id = str(store.current_author_account_id())
	if report_center.has_method("convert_moderator_role_for"):
		return report_center.convert_moderator_role_for(account_id, role)
	return report_center.convert_moderator_role(role)


func moderator_profile() -> Dictionary:
	if report_center == null:
		return {}
	var account_id := AuthorPublishData.AUTHOR_USER_ID
	if store != null and store.has_method("current_author_account_id"):
		account_id = str(store.current_author_account_id())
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


func report_notice(_story_id: String, _consensus_permille: int = 0, _at: int = 0) -> Dictionary:
	return {"ok": false, "message": "Kết luận và thông báo vi phạm chỉ được tạo tại Trung tâm kiểm duyệt."}

func submit_appeal(_story_id: String, _reason: String, _evidence: String, _at: int = 0) -> Dictionary:
	return {"ok": false, "message": "Khiếu nại 72 giờ và cọc 100 INK được xử lý tại Trung tâm kiểm duyệt."}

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
		var started_at := int(escrow.get("started_at", now))
		var canonical_due := AuthorPublishTypes.STORY_DEPOSIT_SECONDS + started_at
		if int(escrow.get("refund_due_at", 0)) < canonical_due:
			escrow["refund_due_at"] = canonical_due
		if now < int(escrow.get("refund_due_at", 0)):
			continue
		var result: Dictionary = wallet.refund_story_escrow(
			str(escrow.get("story_id", "")),
			"Hoàn ký quỹ 365 ngày · %s" % str(escrow.get("title", "Tác phẩm")),
			"Không có vi phạm trong 365 ngày: hoàn đủ 1.000 INK."
		)
		if bool(result.get("ok", false)):
			escrow["status"] = AuthorPublishTypes.STATUS_REFUNDED
			escrow["refunded_at"] = now
			escrow["resolution"] = {
				"verdict": AuthorPublishTypes.VERDICT_CLEAN,
				"at": now,
				"message": "Hết 365 ngày sạch vi phạm: hoàn đủ 1.000 INK về ví khả dụng."
			}
			refunded.append(str(escrow.get("story_id", "")))
	_save()
	return refunded
