class_name CreatorWorksState
extends RefCounted

## Điều phối thao tác xóa tác phẩm cho tab Tác phẩm (Sáng tác).
## Quy tắc dòng tiền:
## - Vụ chưa chốt vi phạm: hoàn trả 100% cọc của từng người tố cáo (chỉ
##   chuyển tiền đã khóa thật, không in INK mới).
## - Vụ đã chốt VI PHẠM (kể cả đang khiếu nại): ReportCenterState chốt phạt
##   ngay khi xóa — tịch thu ký quỹ 1.000 INK + cọc khiếu nại 100 INK, chia
##   quỹ 20% người tố cáo / 80% kiểm duyệt, cấm đăng mới 10 ngày.
## - Ký quỹ 1.000 INK của tác giả KHÔNG được mở khóa sớm ở vụ sạch: bản ghi
##   ký quỹ vẫn giữ nguyên mốc 90 ngày và được AuthorPublishState hoàn đúng hạn.

const ENGINE := preload("res://scripts/creator_works_engine.gd")
const PUBLISH_TYPES := preload("res://scripts/author_publish_types.gd")
const PUBLISH_ENGINE := preload("res://scripts/author_publish_engine.gd")


static func delete_story(app: Variant, story_id: String, at: int = 0) -> Dictionary:
	if app == null or app.store == null:
		return {"ok": false, "message": "Không tìm thấy dữ liệu ứng dụng."}
	var now := at if at > 0 else int(Time.get_unix_time_from_system())
	var store: NetStore = app.store
	var story: Dictionary = store.story_by_id(story_id)
	if story.is_empty():
		return {"ok": false, "message": "Không tìm thấy tác phẩm cần xóa."}
	var author := str(store.current_author_name())
	if not author.is_empty() and str(story.get("author", "")) != author:
		return {"ok": false, "message": "Chỉ tác giả sở hữu mới được xóa tác phẩm này."}
	var title := str(story.get("title", "Tác phẩm"))
	var report_center: Variant = app.report_center
	var publish: Variant = app.author_publish
	var escrow: Dictionary = publish.escrow_for(story_id) if publish != null else {}
	var preview: Dictionary = ENGINE.delete_preview(store, report_center, story, escrow, now)
	if not escrow.is_empty():
		var meta: Variant = escrow.get("story_meta", {})
		if typeof(meta) != TYPE_DICTIONARY or (meta as Dictionary).is_empty():
			escrow["story_meta"] = PUBLISH_ENGINE.story_meta(story)

	var refund: Dictionary = {}
	if report_center != null and report_center.has_method("refund_reporters_for_deleted_story"):
		refund = report_center.refund_reporters_for_deleted_story(story_id, title, now)
	var violation_settled := bool(refund.get("violation_settled", false))

	# Vụ sạch: giữ nguyên bản ghi ký quỹ để chu kỳ 90 ngày vẫn chạy tiếp.
	# Vụ VI PHẠM: _finalize đã tịch thu và chuyển ký quỹ sang trạng thái FORFEITED.
	var escrow_status := str(escrow.get("status", ""))
	var escrow_active := PUBLISH_TYPES.is_active(escrow_status) and not violation_settled
	if not escrow.is_empty() and escrow_active:
		escrow["story_deleted"] = true
		escrow["story_deleted_at"] = now
		if not escrow.has("title") or str(escrow.get("title", "")).is_empty():
			escrow["title"] = title
		app.wallet_state.save_now()

	# Đường vi phạm đã xóa tác phẩm ngay trong _settle_story_violation.
	var removal: Dictionary = {"ok": true, "chapters_removed": int(refund.get("chapters_removed", 0))}
	if not store.story_by_id(story_id).is_empty():
		removal = store.delete_author_story(story_id, author)
	if not bool(removal.get("ok", false)):
		return {"ok": false, "message": str(removal.get("message", "Không thể xóa tác phẩm."))}

	# Dịch thuật: đóng mọi tin tuyển và hợp đồng còn gắn với tác phẩm đã xóa.
	_close_translation_work(store, author, story_id)
	if app.comic_state != null and app.comic_state.has_method("forget_story"):
		app.comic_state.forget_story(story_id)

	var result := {
		"ok": true,
		"title": title,
		"story_id": story_id,
		"chapters_removed": int(removal.get("chapters_removed", 0)),
		"case_count": int(preview.get("case_count", 0)),
		"reporter_count": int(refund.get("reporter_count", 0)),
		"refund_ink": float(refund.get("refund_ink", 0.0)),
		"credited_ink": float(refund.get("credited_ink", 0.0)),
		"appeal_refund_ink": float(refund.get("appeal_refund_ink", 0.0)),
		"violation_settled": violation_settled,
		"violation_case_count": int(refund.get("violation_case_count", 0)),
		"forfeit_fund_ink": float(refund.get("forfeit_fund_ink", 0.0)),
		"escrow_active": escrow_active,
		"escrow_ink": float(preview.get("escrow_ink", 0.0)) if escrow_active else 0.0,
		"escrow_days_left": int(preview.get("escrow_days_left", 0)) if escrow_active else 0,
		"escrow_refund_date": str(preview.get("escrow_refund_date", "")) if escrow_active else "",
		"available_ink": float(app.wallet_state.available_leaf) if app.wallet_state != null else 0.0
	}
	result["message"] = ENGINE.delete_result_text(result)
	return result


static func _close_translation_work(store: NetStore, author: String, story_id: String) -> void:
	if store == null or story_id.is_empty():
		return
	var hub: Dictionary = AuthorTranslationState.ensure(store, author)
	var touched := false
	var jobs: Array = hub.get("jobs", [])
	var kept_jobs: Array = []
	for raw in jobs:
		if typeof(raw) == TYPE_DICTIONARY and str((raw as Dictionary).get("story_id", "")) == story_id:
			touched = true
			continue
		kept_jobs.append(raw)
	if touched:
		hub["jobs"] = kept_jobs
		AuthorTranslationState._save_hub(store, author, hub)
	var contracts: Array = store.translator.get("translator_contracts", [])
	var closed := false
	for raw in contracts:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var contract: Dictionary = raw
		if str(contract.get("story_id", "")) != story_id:
			continue
		if str(contract.get("status", "")) in ["ACCEPTED_ACTIVE_CONTRACT", "QUALITY_REVIEW_HOLD"]:
			contract["status"] = "ENDED_STORY_DELETED"
			contract["ended_at"] = int(Time.get_unix_time_from_system())
			contract["end_reason"] = "Tác phẩm bị tác giả xóa khỏi InkBay."
			closed = true
	if closed:
		store.translator["translator_contracts"] = contracts
		store._save()


## Dọn công việc dịch còn gắn với truyện bị hệ thống xóa sau kết luận vi phạm.
static func close_removed_story_work(store: NetStore, author: String, story_id: String) -> void:
	_close_translation_work(store, author, story_id)
