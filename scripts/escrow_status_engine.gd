class_name EscrowStatusEngine
extends RefCounted

## Trạng thái ký quỹ tác phẩm: mỗi bộ truyện chỉ ký quỹ 1.000 INK đúng một lần.
## Hàm thuần, chỉ đọc bản ghi ký quỹ; không trừ, in hay hoàn INK.

const TYPES := preload("res://scripts/author_publish_types.gd")
const ENGINE := preload("res://scripts/author_publish_engine.gd")

const STATE_NONE := "none"
const STATE_LOCKED := "locked"
const STATE_REFUNDED := "refunded"
const STATE_REPORTED := "reported"
const STATE_APPEAL := "appeal"
const STATE_FORFEITED := "forfeited"


static func has_record(escrow: Dictionary) -> bool:
	return not escrow.is_empty()


static func state_of(escrow: Dictionary, at: int = 0) -> String:
	if escrow.is_empty():
		return STATE_NONE
	var now := at if at > 0 else int(Time.get_unix_time_from_system())
	var status := str(escrow.get("status", ""))
	if status == TYPES.STATUS_FORFEITED:
		return STATE_FORFEITED
	if status == TYPES.STATUS_NOTICE:
		return STATE_REPORTED
	if status == TYPES.STATUS_APPEAL:
		return STATE_APPEAL
	if status == TYPES.STATUS_REFUNDED:
		return STATE_REFUNDED
	if status == TYPES.STATUS_SAFE:
		return STATE_REFUNDED if ENGINE.remaining_days(escrow, now) <= 0 else STATE_LOCKED
	return STATE_LOCKED


static func is_locked(escrow: Dictionary, at: int = 0) -> bool:
	return state_of(escrow, at) == STATE_LOCKED or state_of(escrow, at) == STATE_REPORTED or state_of(escrow, at) == STATE_APPEAL


## True khi bộ truyện chưa từng có bản ghi ký quỹ.
## Truyện đã xuất bản trước đây luôn được coi là đã ký quỹ một lần, kể cả
## khi bản lưu cũ chưa có bản ghi.
static func needs_deposit(escrow: Dictionary, story: Dictionary = {}) -> bool:
	if has_record(escrow):
		return false
	if story.is_empty():
		return true
	return str(story.get("status", "")) == "Bản nháp"


static func editing_blocked(escrow: Dictionary, at: int = 0) -> bool:
	var state := state_of(escrow, at)
	return state == STATE_REPORTED or state == STATE_APPEAL or state == STATE_FORFEITED


static func headline(escrow: Dictionary, at: int = 0) -> String:
	match state_of(escrow, at):
		STATE_LOCKED:
			return "Đã ký quỹ 1.000 INK cho tác phẩm này"
		STATE_REFUNDED:
			return "Đã hoàn cọc 1.000 INK · không cần đặt cọc lại"
		STATE_REPORTED:
			return "Tạm khóa chỉnh sửa · tác phẩm đang bị tố cáo"
		STATE_APPEAL:
			return "Tạm khóa chỉnh sửa · đang xét khiếu nại"
		STATE_FORFEITED:
			return "Ký quỹ đã bị thu hồi"
		_:
			return "Ký quỹ bắt buộc 1.000 INK · giữ 90 ngày"


static func note(escrow: Dictionary, at: int = 0) -> String:
	match state_of(escrow, at):
		STATE_LOCKED:
			return "Ký quỹ chỉ thu một lần cho mỗi bộ truyện; sửa truyện không trừ thêm INK."
		STATE_REFUNDED:
			return "Chu kỳ 90 ngày đã kết thúc. Sửa truyện mở trực tiếp, định dạng vẫn khóa sau xuất bản."
		STATE_REPORTED:
			return "Gửi khiếu nại ngay trên Tổng quan · cọc 100 INK để mở xét lại."
		STATE_APPEAL:
			return "Chờ kết luận Cấp 2 & Cấp 3; nội dung tạm khóa chỉnh sửa."
		STATE_FORFEITED:
			return "Truyện bị tố cáo thành công đã bị xóa khỏi ứng dụng."
		_:
			return "Khoản ký quỹ chỉ thu một lần khi xuất bản lần đầu."


## Tiêu đề dùng riêng cho màn Chỉnh sửa truyện: bản lưu cũ có thể chưa có
## bản ghi ký quỹ, nhưng truyện đã xuất bản thì không bao giờ đòi ký quỹ lại.
static func edit_headline(escrow: Dictionary, at: int = 0) -> String:
	if state_of(escrow, at) == STATE_NONE:
		return "Đã ký quỹ 1.000 INK khi xuất bản · không thu lại khi sửa"
	return headline(escrow, at)


static func edit_note(escrow: Dictionary, at: int = 0) -> String:
	if state_of(escrow, at) == STATE_NONE:
		return "Ký quỹ chỉ thu một lần cho mỗi bộ truyện; lưu chỉnh sửa không trừ thêm INK."
	return note(escrow, at)
