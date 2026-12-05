class_name Waitlist30DaysLogic
extends RefCounted

## Logic thuan cho danh sach cho 30 ngay cua man Dich thuat vai tro Tac gia:
## gom ban dich da nhan va ung vien dang cho, tinh so ngay con lai, khoa nut
## duyet khi ngon ngu da co dich gia chinh thuc va giu nguyen danh sach cho con
## han. Khong doc/ghi ban luu, khong phat sinh INK va khong co audio.

const ENGINE := preload("res://scripts/creator_translation_engine.gd")
const TYPES := preload("res://scripts/creator_translation_types.gd")

const PICKABLE_STATUSES := [ENGINE.STATUS_WAITING_AUTHOR, ENGINE.STATUS_WAITLISTED]


static func is_waitlist_status(status: String) -> bool:
	return str(status) in PICKABLE_STATUSES


static func days_left(candidate: Dictionary, now: int = 0) -> int:
	var until := int(candidate.get("waitlist_until", 0))
	if until <= 0:
		return maxi(0, int(candidate.get("days_left", 0)))
	var stamp := now if now > 0 else int(Time.get_unix_time_from_system())
	return int(ceil(maxf(0.0, float(until - stamp)) / 86400.0))


## Duyet duoc chi khi: dung trang thai cho, con han 30 ngay, hoi dong da chot
# (engine tra can_select) va ngon ngu chua co dich gia chinh thuc.
static func can_select(candidate: Dictionary, has_official: bool, now: int = 0) -> bool:
	if bool(has_official):
		return false
	if not is_waitlist_status(str(candidate.get("status", ""))):
		return false
	if not bool(candidate.get("can_select", false)):
		return false
	return days_left(candidate, now) > 0


static func block_reason(candidate: Dictionary, has_official: bool, language_name: String, ui: String = "en", now: int = 0) -> String:
	var status := str(candidate.get("status", ""))
	if bool(has_official):
		return TYPES.t(ui, "Ngôn ngữ %s đã có 1 dịch giả chính thức. Mỗi ngôn ngữ chỉ nhận 1 dịch giả; hàng chờ giữ đến hết 30 ngày.") % language_name
	if status == ENGINE.STATUS_EXPIRED:
		return TYPES.t(ui, "Hồ sơ đã hết hạn 30 ngày và rời hàng chờ; 200 INK cọc đã hoàn về ví ứng viên.")
	if status == ENGINE.STATUS_REVIEWING:
		return TYPES.t(ui, "Hội đồng bản ngữ đang chấm mù 10 ngày; chưa thể chọn.")
	if is_waitlist_status(status) and days_left(candidate, now) <= 0:
		return TYPES.t(ui, "Hồ sơ đã hết hạn 30 ngày và rời hàng chờ; 200 INK cọc đã hoàn về ví ứng viên.")
	return str(candidate.get("block_reason", ""))


static func evaluation_lines(evaluation: Dictionary, ui: String = "en") -> Array:
	var out: Array = []
	if not bool(evaluation.get("has_scores", false)):
		return out
	var decision := str(evaluation.get("decision", ""))
	if decision.is_empty():
		decision = TYPES.t(ui, "chưa chốt")
	else:
		decision = TYPES.t(ui, decision)
	out.append(TYPES.t(ui, "Trung vị %.2f/5 · %d người chấm · %d nhận xét") % [
		float(evaluation.get("median", 0.0)), int(evaluation.get("review_count", 0)), int(evaluation.get("comments", 0))
	])
	out.append(TYPES.t(ui, "Sát nghĩa %.1f · Tự nhiên %.1f · Xưng hô %.1f · Không dịch máy %.1f") % [
		float(evaluation.get("fidelity", 0.0)), float(evaluation.get("naturalness", 0.0)),
		float(evaluation.get("voice", 0.0)), float(evaluation.get("no_machine", 0.0))
	])
	out.append(TYPES.t(ui, "Kết luận hội đồng: %s") % decision)
	return out


## Mot ung vien da duoc dich dia hoa: trang thai, so ngay con lai, coc 100 INK,
# ket qua danh gia giu nguyen va ly do khoa nut duyet.
static func candidate_row(candidate: Dictionary, has_official: bool, ui: String = "en", now: int = 0) -> Dictionary:
	var status := str(candidate.get("status", ""))
	var left := days_left(candidate, now)
	var selectable := can_select(candidate, has_official, now)
	var days_text := ""
	if is_waitlist_status(status):
		days_text = TYPES.t(ui, "Còn %d/%d ngày") % [left, int(TYPES.WAITLIST_DAYS)]
	var evaluation: Dictionary = candidate.get("evaluation", {})
	return {
		"id": str(candidate.get("id", "")),
		"pen_name": str(candidate.get("pen_name", "")),
		"status": status,
		"status_text": TYPES.status_label(str(candidate.get("status_text", "")), ui),
		"language": str(candidate.get("language", "")),
		"language_name": str(candidate.get("language_name", "")),
		"days_left": left,
		"days_text": days_text,
		"deposit_text": TYPES.t(ui, "Cọc %s đang giữ trong ESCROW") % TYPES.ink_text(ENGINE.CANDIDATE_STAKE_INK, ui),
		"author_pct": int(candidate.get("author_pct", 60)),
		"translator_pct": int(candidate.get("translator_pct", 30)),
		"platform_pct": int(candidate.get("platform_pct", 10)),
		"split_text": TYPES.t(ui, "Chia dự kiến: Tác giả %d%% · Dịch giả %d%% · Nền tảng %d%%") % [
			int(candidate.get("author_pct", 60)), int(candidate.get("translator_pct", 30)), int(candidate.get("platform_pct", 10))
		],
		"has_scores": bool(evaluation.get("has_scores", false)),
		"evaluation_lines": evaluation_lines(evaluation, ui),
		"review_waiting_text": TYPES.t(ui, "Chưa có kết quả đánh giá đã chốt; hồ sơ đang chờ hội đồng bản ngữ."),
		"keep_review_text": TYPES.t(ui, "Kết quả đánh giá trước đó được giữ nguyên; ứng viên không phải làm lại bài test."),
		"can_select": selectable,
		"block_reason": "" if selectable else block_reason(candidate, has_official, str(candidate.get("language_name", "")), ui, now),
		"select_label": TYPES.t(ui, str(candidate.get("select_label", "Chọn dịch giả này")))
	}


static func group_note(group: Dictionary, ui: String = "en") -> String:
	if bool(group.get("has_official", false)):
		return TYPES.t(ui, "Ngôn ngữ %s đã có 1 dịch giả chính thức (%s). Mỗi ngôn ngữ chỉ nhận 1 dịch giả; hàng chờ chỉ dùng khi hợp đồng chấm dứt.") % [
			str(group.get("language_name", "")), str(group.get("official_translator", ""))
		]
	if int(group.get("expired_count", 0)) > 0:
		return TYPES.t(ui, "%d ứng viên đã hết hạn 30 ngày, được xóa khỏi hàng chờ và hoàn đủ %s về ví ứng viên.") % [
			int(group.get("expired_count", 0)), TYPES.ink_text(ENGINE.CANDIDATE_STAKE_INK, ui)
		]
	if bool(group.get("is_empty", true)):
		if bool(group.get("recruiting", false)):
			return TYPES.t(ui, "Tin tuyển cho ngôn ngữ này đang mở và chờ ứng viên nộp bài test.")
		return ""
	return TYPES.t(ui, "Kết quả đánh giá trước đó của từng ứng viên được giữ nguyên, không phải làm lại bài test.")


## Mot nhom ngon ngu: giu nguyen danh sach cho 30 ngay ke ca khi da co dich gia
# chinh thuc, chi khoa nut duyet.
static func group_row(group: Dictionary, ui: String = "en", now: int = 0) -> Dictionary:
	var has_official := bool(group.get("has_official", false))
	var rows: Array = []
	for raw in group.get("candidates", []):
		rows.append(candidate_row(raw, has_official, ui, now))
	var selectable := 0
	for row in rows:
		if bool((row as Dictionary).get("can_select", false)):
			selectable += 1
	return {
		"language": str(group.get("language", "")),
		"language_name": str(group.get("language_name", "")),
		"media": str(group.get("media", ENGINE.MEDIA_NOVEL)),
		"has_official": has_official,
		"official_translator": str(group.get("official_translator", "")),
		"candidates": rows,
		"waitlist_count": int(group.get("waitlist_count", rows.size())),
		"selectable_count": selectable,
		"reviewing_count": int(group.get("reviewing_count", 0)),
		"expired_count": int(group.get("expired_count", 0)),
		"is_empty": bool(group.get("is_empty", rows.is_empty())),
		"requires_new_job": bool(group.get("requires_new_job", false)),
		"recruiting": bool(group.get("recruiting", false)),
		"message": str(group.get("message", "")),
		"note": group_note(group, ui),
		"counts_text": TYPES.t(ui, "Hàng chờ %d ứng viên") % [
			int(group.get("waitlist_count", rows.size()))
		]
	}


static func group_rows(groups: Array, ui: String = "en", now: int = 0) -> Array:
	var out: Array = []
	for raw in groups:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		out.append(group_row(raw, ui, now))
	return out


## Ban dich chinh thuc da nhan: tien do chuong, luot mo khoa va doanh thu thuc
# nhan cua tac gia (INK/Pi), khong cong them bat ky khoan ao nao.
static func accepted_row(official: Dictionary, ui: String = "en") -> Dictionary:
	var published := int(official.get("published_chapters", 0))
	var total := int(official.get("total_chapters", 0))
	var pct := float(official.get("progress_pct", 0.0))
	var progress := "%d/%d %s · %.0f%%" % [published, total, AppLanguage.label(ui, "chương", "chapters"), pct]
	var author_ink := float(official.get("author_ink", 0.0))
	return {
		"language": str(official.get("language", "")),
		"language_name": str(official.get("language_name", "")),
		"translator": str(official.get("translator", "")),
		"terminated": bool(official.get("terminated", false)),
		"status_text": TYPES.status_label(str(official.get("status", "")), ui),
		"progress_text": progress,
		"progress_pct": pct,
		"unlock_count": int(official.get("unlock_count", 0)),
		"unlock_text": TYPES.t(ui, "%d lượt mở khóa") % int(official.get("unlock_count", 0)),
		"author_ink": author_ink,
		"revenue_text": TYPES.ink_pi_text(author_ink, ui),
		"split_text": split_text(official, ui),
		"lock_text": TYPES.t(ui, "Doanh thu mở khóa bản dịch khóa %d ngày · chưa vào INK khả dụng.") % int(TYPES.REVENUE_LOCK_DAYS),
		"can_terminate": bool(official.get("can_terminate", false)),
		"case_id": str((official.get("quality_case", {}) as Dictionary).get("id", "")),
		"has_warning": bool(official.get("has_warning", false))
	}


static func accepted_rows(official_rows: Array, ui: String = "en") -> Array:
	var out: Array = []
	for raw in official_rows:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		out.append(accepted_row(raw, ui))
	return out


static func split_text(official: Dictionary, ui: String = "en") -> String:
	if str(official.get("media", ENGINE.MEDIA_NOVEL)) == ENGINE.MEDIA_COMIC:
		return TYPES.t(ui, "Chia Tác giả / Dịch giả / Nền tảng theo hợp đồng đã khóa khi chọn dịch giả")
	return TYPES.t(ui, "Chia Tác giả / Dịch giả / Nền tảng: %d / %d / %d%%") % [
		int(official.get("author_pct", 60)), int(official.get("translator_pct", 30)), int(official.get("platform_pct", 10))
	]


static func official_for_language(official_rows: Array, language: String) -> Dictionary:
	for raw in official_rows:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		if str((raw as Dictionary).get("language", "")).to_lower() == str(language).to_lower():
			return raw
	return {}


static func group_for_language(groups: Array, language: String) -> Dictionary:
	for raw in groups:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		if str((raw as Dictionary).get("language", "")).to_lower() == str(language).to_lower():
			return raw
	return {}
