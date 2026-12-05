class_name StoryEditGateEngine
extends RefCounted

## Cổng "Sửa truyện": quyết định có mở form sửa hay không.
## Không yêu cầu đặt cọc lại cho bất kỳ bộ truyện nào đã xuất bản.

const ESCROW := preload("res://scripts/escrow_status_engine.gd")
const REPORT_TYPES := preload("res://scripts/report_center_types.gd")

const MODE_EDIT := "edit"
const MODE_BLOCKED := "blocked"
const MODE_APPEAL := "appeal_required"


static func evaluate(story: Dictionary, escrow: Dictionary, at: int = 0, report_case: Dictionary = {}) -> Dictionary:
	var now := at if at > 0 else int(Time.get_unix_time_from_system())
	var state := ESCROW.state_of(escrow, now)
	var confirmed_violation := REPORT_TYPES.is_confirmed_violation(report_case)
	var exists := not story.is_empty()
	var draft := exists and str(story.get("status", "")) == "Bản nháp"
	var result := {
		"allowed": false,
		"reason": "",
		"mode": MODE_BLOCKED,
		"needs_deposit": false,
		"escrow_state": state,
		"format_locked": exists and not draft,
		"requires_publish_test": false,
		"ban_active": false,
		"ban_days_left": 0
	}
	if not exists:
		result["reason"] = "Không tìm thấy tác phẩm cần sửa."
		return result
	if state == ESCROW.STATE_FORFEITED or state == ESCROW.STATE_APPEAL or state == ESCROW.STATE_REPORTED or confirmed_violation:
		result["reason"] = "Trung tâm Tố cáo đã xác nhận vi phạm cho tác phẩm hoặc bản dịch này; tạm khóa Viết chương và Quản lý tác phẩm."
		if confirmed_violation and not REPORT_TYPES.is_translation(report_case) and REPORT_TYPES.stage_of(report_case) == REPORT_TYPES.STAGE_APPEAL:
			var appeal: Dictionary = report_case.get("appeal", {})
			if str(appeal.get("state", "")) == REPORT_TYPES.APPEAL_OPEN:
				result["mode"] = MODE_APPEAL
				result["reason"] = "Kiểm duyệt đã xác nhận vi phạm. Tác phẩm tạm khóa trong khi chờ khiếu nại hoặc kết luận cuối cùng."
		return result
	result["allowed"] = true
	result["mode"] = MODE_EDIT
	result["needs_deposit"] = ESCROW.needs_deposit(escrow, story)
	return result
