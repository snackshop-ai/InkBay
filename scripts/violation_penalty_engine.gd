class_name ViolationPenaltyEngine
extends RefCounted

## Hình phạt sau khi tác phẩm bị tố cáo thành công: khóa đăng truyện mới 10 ngày.
## Mốc phạt lấy từ bản ghi ký quỹ FORFEITED của chính tác giả; không tạo INK.

const TYPES := preload("res://scripts/author_publish_types.gd")
const ENGINE := preload("res://scripts/author_publish_engine.gd")

const BAN_DAYS := 10
const BAN_SECONDS := BAN_DAYS * 86400


static func forfeited_at(escrow: Dictionary) -> int:
	var resolution: Variant = escrow.get("resolution", {})
	var stamp := 0
	if typeof(resolution) == TYPE_DICTIONARY:
		stamp = int((resolution as Dictionary).get("at", 0))
	if stamp <= 0:
		stamp = int(escrow.get("resolved_at", 0))
	if stamp <= 0:
		stamp = int(escrow.get("forfeited_at", 0))
	return maxi(0, stamp)


static func ban_status(escrows: Array, at: int = 0) -> Dictionary:
	var now := at if at > 0 else int(Time.get_unix_time_from_system())
	var latest_stamp := 0
	var latest_title := ""
	for raw in escrows:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var escrow: Dictionary = raw
		if str(escrow.get("status", "")) != TYPES.STATUS_FORFEITED:
			continue
		var stamp := forfeited_at(escrow)
		if stamp <= 0:
			continue
		if stamp > latest_stamp:
			latest_stamp = stamp
			latest_title = str(escrow.get("title", "Tác phẩm"))
	var until := latest_stamp + BAN_SECONDS if latest_stamp > 0 else 0
	var active := latest_stamp > 0 and now < until
	var days_left := 0
	if active:
		days_left = maxi(1, int(ceil(float(until - now) / 86400.0)))
	return {
		"active": active,
		"days_left": days_left,
		"since": latest_stamp,
		"until": until,
		"story_title": latest_title
	}


static func can_publish_new(escrows: Array, at: int = 0) -> Dictionary:
	var status := ban_status(escrows, at)
	if not bool(status.get("active", false)):
		return {"ok": true, "message": "", "ban": status}
	return {
		"ok": false,
		"message": "Tài khoản đang trong thời hạn phạt 10 ngày: còn %d ngày (đến %s) không thể đăng truyện mới vì truyện “%s” bị tố cáo thành công. Sửa truyện hiện có vẫn được phép." % [
			int(status.get("days_left", 0)),
			ENGINE.date_label(int(status.get("until", 0))),
			str(status.get("story_title", "Tác phẩm"))
		],
		"ban": status
	}
