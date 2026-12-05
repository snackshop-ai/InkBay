class_name ReportCenterState
extends RefCounted

signal changed

const SAVE_PATH := "user://report_center.json"
const MARKET = preload("res://scripts/translator_marketplace_engine.gd")
const C = preload("res://scripts/certified_languages.gd")
const REC_TYPES = preload("res://scripts/recruitment_flow_types.gd")
## Nhóm Cấp 1 còn lại từng này người trở xuống thì giao TOÀN BỘ, không bốc 50%,
# để phiên xét lại có đủ người thay vì chỉ một phiếu lẻ.
const REVIEW_TIER1_FULL_POOL_MAX := 4

var store: Variant
var wallet: Variant
var rank: ModeratorRankState
var moderator_cert: ModeratorCertState
var current_user_id := ""
var cases: Array = []
var last_result: Dictionary = {}
var seed_version := 0
var accepting_shifts := true
var ledger: Array = []
var persist_enabled := true
var save_path := SAVE_PATH
var simulation_identities: Dictionary = {}
var simulation_wallet_resolver: Callable
var local_mutations_enabled := false
var now_override := 0
var story_removed: Callable
var comic_state: Variant = null
const LOCAL_MUTATION_DISABLED_MESSAGE := "Thao tác này đang tạm khóa cho tới khi Trung tâm tố cáo có backend máy chủ có thẩm quyền."


func initialize(p_store: Variant, p_wallet: Variant, p_user_id: String = "") -> void:
	store = p_store
	wallet = p_wallet
	current_user_id = p_user_id
	cases = []
	last_result = {}
	ledger = []
	_load()
	_migrate_store_reports()
	_save()


func new_for_test(p_store: Variant, p_wallet: Variant, p_user_id: String = "reader_demo") -> void:
	store = p_store
	wallet = p_wallet
	current_user_id = p_user_id
	cases = []
	last_result = {}
	ledger = []
	accepting_shifts = true
	seed_version = -1
	persist_enabled = false
	local_mutations_enabled = not OS.has_feature("web")


func _local_mutation_gate() -> Dictionary:
	if local_mutations_enabled:
		return {}
	return {"ok": false, "message": LOCAL_MUTATION_DISABLED_MESSAGE}


func set_current_user(user_id: String) -> void:
	current_user_id = user_id
	if rank != null:
		rank.set_user(user_id)
	if moderator_cert != null:
		moderator_cert.set_user(user_id)


func wallet_for_user(user_id: String) -> Variant:
	if user_id.is_empty():
		return null
	if user_id == current_user_id:
		return wallet
	if simulation_wallet_resolver.is_valid():
		return simulation_wallet_resolver.call(user_id)
	return null


func _pay_simulation_reward(sources: Array, user_id: String, amount_ink: float, label: String, detail: String, kind: String, case_id: String) -> Dictionary:
	var target: Variant = wallet_for_user(user_id)
	var remaining := snappedf(maxf(0.0, amount_ink), 0.01)
	var funded := 0.0
	if target == null or remaining <= 0.0:
		return {"amount_ink": 0.0, "shortfall_ink": remaining}
	for source in sources:
		if source == null or not source.has_method("pay_report_center_reward"):
			continue
		var take := snappedf(minf(remaining, float(source.penalty_fund_leaf)), 0.01)
		if take <= 0.0:
			continue
		var paid: Dictionary = source.pay_report_center_reward(take, label, detail, kind, case_id, false)
		var actual := snappedf(float(paid.get("amount_ink", 0.0)), 0.01)
		if actual <= 0.0:
			continue
		target.credit_available_ink(actual, label, detail, kind)
		funded = snappedf(funded + actual, 0.01)
		remaining = snappedf(maxf(0.0, remaining - actual), 0.01)
		if remaining <= 0.0:
			break
	return {"amount_ink": funded, "shortfall_ink": remaining}


func set_rank_state(p_rank: ModeratorRankState) -> void:
	rank = p_rank
	if rank != null:
		rank.set_user(current_user_id)


func set_moderator_cert(state: ModeratorCertState) -> void:
	if moderator_cert != null and moderator_cert.changed.is_connected(_on_census_changed):
		moderator_cert.changed.disconnect(_on_census_changed)
	moderator_cert = state
	if moderator_cert != null and not moderator_cert.changed.is_connected(_on_census_changed):
		moderator_cert.changed.connect(_on_census_changed)


## Chứng chỉ kiểm duyệt vừa đổi (đậu kỳ thi, bị treo…): kiểm tra ngay hàng chờ
# "chờ mở Trung tâm tố cáo" có đủ 20 người để kích hoạt hay chưa.
func _on_census_changed() -> void:
	if cases.is_empty():
		return
	sweep_pending_centers(_now(), false)


## Nối trạng thái truyện tranh để chấm dứt hợp đồng dịch tranh giải phóng đúng
# suất (work_id, targetLanguage) trong ComicState, không chỉ trong store.translator.
func set_comic_state(state: Variant) -> void:
	comic_state = state


func cert_lock_reason() -> String:
	if moderator_cert == null:
		return ""
	if moderator_cert.status() == ModeratorCertTypes.STATUS_NONE:
		return "Chưa có Chứng chỉ Kiểm duyệt viên. Thi bài cấp chứng chỉ (12 mục / 100 điểm) để mở quyền nhận ca kiểm duyệt."
	if moderator_cert.status() == ModeratorCertTypes.STATUS_SUSPENDED:
		return "Chứng chỉ kiểm duyệt đang SUSPENDED. Không nhận ca mới cho đến khi được phục hồi."
	return ""


func has_moderator_cert() -> bool:
	return moderator_cert != null and moderator_cert.has_active_cert()


func certified_languages() -> Array:
	if moderator_cert == null:
		return []
	return moderator_cert.languages()


## Ngôn ngữ của CHÍNH nội dung bị tố cáo (chương hoặc bản dịch): trường
# content_language ghi trên vụ việc được ưu tiên; chỉ khi thiếu mới suy từ ngôn
# ngữ gốc của tác phẩm. Luôn chuẩn hoá về ISO lowercase trước khi so sánh với
# chứng chỉ Kiểm duyệt — đây không phải ngôn ngữ giao diện.
func case_language(case_data: Dictionary) -> String:
	var explicit := MARKET.normalize_code(str(case_data.get("content_language", "")))
	if not explicit.is_empty():
		return explicit
	var story_id := str(case_data.get("story_id", ""))
	if story_id.is_empty() or store == null or not store.has_method("story_by_id"):
		return ""
	var story: Dictionary = store.story_by_id(story_id)
	if story.is_empty():
		return ""
	return _content_language_for(story, "")


## Chỉ chứng chỉ Kiểm duyệt ACTIVE của ĐÚNG ngôn ngữ nội dung bị tố cáo mới mở
# quyền bỏ phiếu. Không đọc appLanguage; nativeLanguage đơn trị không thay thế.
func language_allowed(case_data: Dictionary) -> bool:
	var code := case_language(case_data)
	if code.is_empty() or current_user_id.strip_edges().is_empty() or moderator_cert == null:
		return false
	# Chứng chỉ và cổng NATIVE phải thuộc đúng tài khoản đăng nhập và đúng ngôn ngữ.
	# Thiếu một kho hoặc không xác minh được danh tính thì từ chối mặc định.
	if str(moderator_cert.get("user_id")) != current_user_id:
		return false
	if not moderator_cert.has_method("native_gate_for") or not moderator_cert.has_method("has_active_for"):
		return false
	var native_gate: Dictionary = moderator_cert.native_gate_for(code)
	return bool(native_gate.get("ok", false)) and bool(moderator_cert.has_active_for(code))


# ---------------------------------------------------------------- census & cổng trung tâm

## Kiểm kê ĐÚNG theo chứng chỉ kiểm duyệt ĐƠN NGỮ: mỗi kiểm duyệt viên chỉ được
# đếm một lần cho từng ngôn ngữ mà họ có chứng chỉ ACTIVE đúng mã đó. Chứng chỉ
# cặp ngôn ngữ (en-vi, zh-ja...) thuộc Trung tâm dịch giả và KHÔNG được đếm ở
# đây. Trả về {"language", "tier1": [], "tier2": [], "tier3": [], "total": n}.
func moderator_census(language: String) -> Dictionary:
	var code := MARKET.normalize_code(language)
	var census := {"language": code, "tier1": [], "tier2": [], "tier3": [], "total": 0}
	# Mã cặp ngôn ngữ (en-vi, zh-ja...) thuộc Trung tâm dịch giả: không kiểm kê cho kiểm duyệt.
	# normalize_code gộp "en-vi" -> "en" nen phai kiem truoc tren chuoi tho.
	if code.is_empty() or _is_pair_language_request(language):
		return census
	var seen := {}
	# Tài khoản đang đăng nhập: chứng chỉ đơn ngữ ACTIVE quyết định tư cách được
	# đếm cho ngôn ngữ này; CẤP lấy theo bậc kiểm duyệt thật (cơ chế lên/hạ cấp
	# của tab "Cấp bậc": số ca · độ chính xác · đúng hạn), không lấy cấp bài thi.
	if moderator_cert != null and not current_user_id.strip_edges().is_empty() \
			and str(moderator_cert.get("user_id")) == current_user_id \
			and moderator_cert.has_method("has_active_for") \
			and bool(moderator_cert.has_active_for(code)) \
			and badge_lock_reason().is_empty():
		var self_tier := int(moderator_cert.tier_for(code))
		if rank != null:
			self_tier = int(rank.profile_for(current_user_id).get("tier", self_tier))
		_append_census_user(census, seen, current_user_id, self_tier)
	# Cộng đồng mô phỏng: moderator_languages là registry chứng chỉ ACTIVE của
	# tài khoản; cấp lấy theo hồ sơ bậc kiểm duyệt (C1/C2/C3).
	for raw_user_id in simulation_identities.keys():
		var user_id := str(raw_user_id)
		if seen.has(user_id):
			continue
		var identity: Dictionary = simulation_identities[user_id]
		if str(identity.get("primary_role", "")) != "moderator":
			continue
		if bool(identity.get("author", false)) or bool(identity.get("translator", false)):
			continue
		if not _identity_holds_cert(identity, code):
			continue
		if rank != null and rank.status_for(user_id) != ModeratorRankTypes.STATUS_ACTIVE:
			continue
		var tier := 1
		if rank != null:
			tier = clampi(int(rank.profile_for(user_id).get("tier", 1)), 1, 3)
		_append_census_user(census, seen, user_id, tier)
	census["total"] = seen.size()
	return census


## "en-vi", "zh-ja"… là mã cặp của Trung tâm dịch giả: hai nửa đều là ngôn ngữ
# hợp lệ. Biến thể vùng ("en-us") chỉ có nửa đầu hợp lệ nên không bị loại.
func _is_pair_language_request(language: String) -> bool:
	var parts := language.strip_edges().to_lower().replace("_", "-").split("-", false)
	if parts.size() < 2:
		return false
	return MARKET.normalize_code(str(parts[0])) == str(parts[0]) and MARKET.normalize_code(str(parts[1])) == str(parts[1])


func _append_census_user(census: Dictionary, seen: Dictionary, user_id: String, tier_value: int) -> void:
	if user_id.is_empty() or seen.has(user_id):
		return
	seen[user_id] = true
	var tier := clampi(tier_value, 1, 3)
	(census["tier%d" % tier] as Array).append(user_id)


## Số kiểm duyệt viên đạt chứng chỉ ĐƠN NGỮ ACTIVE cho đúng ngôn ngữ này.
func active_moderator_count(language: String) -> int:
	return int(moderator_census(language).get("total", 0))


func active_moderators_by_tier(language: String) -> Dictionary:
	var census := moderator_census(language)
	return {"tier1": (census.get("tier1", []) as Array).duplicate(), "tier2": (census.get("tier2", []) as Array).duplicate(), "tier3": (census.get("tier3", []) as Array).duplicate()}


## Trung tâm tố cáo của một ngôn ngữ chỉ hoạt động khi có ≥ 20 kiểm duyệt viên
# đạt chứng chỉ kiểm duyệt đơn ngữ ACTIVE cho ngôn ngữ đó.
func is_report_center_open(language: String) -> bool:
	return active_moderator_count(language) >= ReportCenterTypes.REPORT_CENTER_MIN_MODERATORS


func report_center_gate_notice(language: String) -> String:
	return "Trung tâm tố cáo của ngôn ngữ này chưa đạt đủ số lượng kiểm duyệt viên (%d/%d), vui lòng chờ thêm." % [
		active_moderator_count(language),
		ReportCenterTypes.REPORT_CENTER_MIN_MODERATORS
	]


## Ngôn ngữ nội dung của một truyện (original hoặc đích của bản dịch) để UI
# hiển thị cổng Trung tâm tố cáo trước khi mở đơn.
func content_language_for_story(story: Dictionary, content_language: String = "") -> String:
	return _content_language_for(story, content_language)


## Identity có chứng chỉ kiểm duyệt đơn ngữ ACTIVE cho đúng mã ngôn ngữ không:
# bắt buộc có trong moderator_languages; native_languages khai báo thì phải khớp.
func _identity_holds_cert(identity: Dictionary, code: String) -> bool:
	var wanted := MARKET.normalize_code(code)
	if wanted.is_empty():
		return false
	var certs: Array = identity.get("moderator_languages", [])
	var holds := false
	for raw_code in certs:
		if MARKET.normalize_code(str(raw_code)) == wanted:
			holds = true
			break
	if not holds:
		return false
	var natives: Array = identity.get("native_languages", [])
	if natives.is_empty():
		return true
	for raw_code in natives:
		if MARKET.normalize_code(str(raw_code)) == wanted:
			return true
	return false


func sync_from_store() -> void:
	_migrate_store_reports()
	_save()


# ---------------------------------------------------------------- hồ sơ & quyền

func profile(user_id: String = "") -> Dictionary:
	var target := current_user_id if user_id.is_empty() else user_id
	var row := ReportCenterData.profile(target)
	if simulation_identities.has(target):
		var identity: Dictionary = simulation_identities[target]
		row["name"] = str(identity.get("name", row.get("name", "Độc giả")))
		row["author"] = bool(identity.get("author", false))
		row["translator"] = bool(identity.get("translator", false))
	return row


func set_simulation_identity(user_id: String, display_name: String, primary_role: String) -> void:
	if not local_mutations_enabled:
		return
	var existing: Dictionary = simulation_identities.get(user_id, {})
	existing.merge({
		"name": display_name,
		"author": primary_role == "author",
		"translator": primary_role == "translator",
		"primary_role": primary_role
	}, true)
	simulation_identities[user_id] = existing
	if rank != null and rank.user_id == user_id:
		rank.current()["name"] = display_name
		rank._save()


func set_simulation_account_roster(rows: Array) -> void:
	if not local_mutations_enabled:
		return
	for row_value in rows:
		if not (row_value is Dictionary):
			continue
		var row: Dictionary = row_value
		var user_id := "sim_" + str(row.get("id", ""))
		if user_id == "sim_":
			continue
		var identity: Dictionary = simulation_identities.get(user_id, {})
		identity["name"] = str(row.get("name", "Độc giả"))
		identity["primary_role"] = str(row.get("primary_role", "reader"))
		identity["moderator_languages"] = (row.get("moderator_languages", []) as Array).duplicate()
		identity["reviewer_languages"] = (row.get("reviewer_languages", []) as Array).duplicate()
		identity["native_languages"] = (row.get("native_languages", []) as Array).duplicate()
		identity["author"] = identity["primary_role"] == "author"
		identity["translator"] = identity["primary_role"] == "translator"
		simulation_identities[user_id] = identity
	sweep_pending_centers(_now(), false)


func _simulation_moderators_for_tier(tier_value: int, language: String = "") -> Array:
	var out: Array = []
	var wanted := MARKET.normalize_code(language)
	for raw_user_id in simulation_identities.keys():
		var user_id := str(raw_user_id)
		var identity: Dictionary = simulation_identities[user_id]
		if str(identity.get("primary_role", "")) != "moderator":
			continue
		if not wanted.is_empty() and not _identity_speaks_language(identity, wanted):
			continue
		var profile: Dictionary = rank.profile_for(user_id) if rank != null else {}
		if int(profile.get("tier", 1)) == tier_value:
			out.append(user_id)
	out.sort()
	return out


## Kiểm duyệt viên chỉ nhận vụ thuộc ngôn ngữ họ có chứng chỉ/bản ngữ. Danh sách
# khai báo rỗng được coi là chưa cấu hình nên không loại (giữ tương thích cũ).
func _identity_speaks_language(identity: Dictionary, code: String) -> bool:
	var wanted := MARKET.normalize_code(code)
	if wanted.is_empty():
		return true
	for key in ["moderator_languages", "native_languages"]:
		var values: Array = identity.get(key, [])
		if values.is_empty():
			continue
		var found := false
		for raw_value in values:
			if MARKET.normalize_code(str(raw_value)) == wanted:
				found = true
				break
		if not found:
			return false
	return true


func current_name() -> String:
	return str(profile().get("name", "Độc giả"))


func current_tier() -> int:
	if rank != null:
		return rank.tier()
	return int(profile().get("tier", 1))


func accuracy_percent() -> int:
	if rank != null:
		return rank.accuracy_percent()
	return int(round(float(profile().get("accuracy", 0.0)) * 100.0))


func completed_votes() -> int:
	if rank != null:
		return rank.total_resolved()
	return int(profile().get("votes", 0))


func has_author_badge() -> bool:
	if store != null and store.has_method("has_author_badge_flag"):
		return bool(store.has_author_badge_flag())
	return bool(profile().get("author", false))


func has_translator_badge() -> bool:
	if store != null and store.has_method("has_translator_badge_flag"):
		return bool(store.has_translator_badge_flag())
	return bool(profile().get("translator", false))


func badge_lock_reason() -> String:
	if has_author_badge():
		return "Huy hiệu Tác giả Xác thực: tác giả không thể tham gia kiểm duyệt để tránh xung đột lợi ích."
	if has_translator_badge():
		return "Huy hiệu Dịch giả: dịch giả không thể tham gia kiểm duyệt để tránh xung đột lợi ích."
	return ""


func can_moderate() -> bool:
	if not badge_lock_reason().is_empty():
		return false
	if not cert_lock_reason().is_empty():
		return false
	if rank != null and not rank.can_moderate():
		return false
	return true


func moderation_lock_reason() -> String:
	var role_reason := badge_lock_reason()
	if not role_reason.is_empty():
		return role_reason
	var cert_reason := cert_lock_reason()
	if not cert_reason.is_empty():
		return cert_reason
	if rank != null:
		var rank_status := rank.status()
		if rank_status == ModeratorRankTypes.STATUS_LOCKED_CONFLICT or rank_status == ModeratorRankTypes.STATUS_INELIGIBLE_ROLE:
			return rank.lock_reason()
	return ""


func moderation_notice() -> String:
	var lock_reason := moderation_lock_reason()
	if not lock_reason.is_empty():
		return lock_reason
	if rank != null and rank.is_paused():
		return rank.lock_reason()
	return ""


func moderation_status() -> String:
	if rank != null:
		return rank.status()
	if not badge_lock_reason().is_empty():
		return ModeratorRankTypes.STATUS_INELIGIBLE_ROLE
	return ModeratorRankTypes.STATUS_ACTIVE


func rank_public_code(case_id: String) -> String:
	if rank != null:
		return rank.public_code(case_id)
	return ModeratorRankEngine.session_code(case_id, current_user_id, current_tier())


func accepting() -> bool:
	if not can_moderate():
		return false
	if rank != null:
		return rank.accepting()
	return accepting_shifts


func set_accepting_shifts(value: bool) -> Dictionary:
	var mutation_gate := _local_mutation_gate()
	if not mutation_gate.is_empty():
		return mutation_gate
	if rank != null:
		var result := rank.set_accepting(value)
		accepting_shifts = rank.accepting()
		changed.emit()
		return result
	accepting_shifts = value
	_save()
	changed.emit()
	return {"ok": true, "message": "Đã %s nhận ca kiểm duyệt mới." % ("bật" if value else "tắt")}


func convert_moderator_role(role: String) -> Dictionary:
	var mutation_gate := _local_mutation_gate()
	if not mutation_gate.is_empty():
		return mutation_gate
	if rank == null:
		return {"ok": false, "message": "Chưa khởi tạo hồ sơ kiểm duyệt."}
	var result := rank.convert_role(role)
	_save()
	changed.emit()
	return result


func convert_moderator_role_for(user_id: String, role: String) -> Dictionary:
	var mutation_gate := _local_mutation_gate()
	if not mutation_gate.is_empty():
		return mutation_gate
	if rank == null:
		return {"ok": false, "message": "Chưa khởi tạo hồ sơ kiểm duyệt."}
	var result := rank.convert_role_for(user_id, role)
	_save()
	changed.emit()
	return result


func moderator_profile_for(user_id: String) -> Dictionary:
	if rank == null:
		return {}
	var profile := rank.profile_for(user_id)
	var status_value := rank.status_for(user_id)
	return {
		"user_id": user_id,
		"status": status_value,
		"tier": int(profile.get("tier", 1)),
		"conflict_role": str(profile.get("conflict_role", "")),
		"open_assignments": (profile.get("assignments", {}) as Dictionary).size(),
		"label": rank.lock_reason_for(user_id) if status_value == ModeratorRankTypes.STATUS_LOCKED_CONFLICT else ModeratorRankTypes.status_label(status_value),
	}


# ---------------------------------------------------------------- ví

func wallet_available() -> float:
	if wallet == null:
		return 0.0
	return float(wallet.available_leaf)


func wallet_locked() -> float:
	if wallet == null:
		return 0.0
	return float(wallet.report_deposit_locked_leaf) + float(wallet.moderation_stake_locked_leaf) + float(wallet.appeal_deposit_locked_leaf)


# ---------------------------------------------------------------- truy vấn vụ việc

func get_case(case_id: String) -> Dictionary:
	for case_data in cases:
		if typeof(case_data) == TYPE_DICTIONARY and str(case_data.get("id", "")) == case_id:
			return case_data
	return {}


func case_for(story_id: String, reason: String) -> Dictionary:
	var active_case := _find_active_work_case(story_id)
	if not active_case.is_empty():
		return active_case
	return _find_case(story_id, reason)


func open_count() -> int:
	var count := 0
	for case_data in cases:
		if not ReportCenterTypes.is_resolved(case_data):
			count += 1
	return count


func collecting_count() -> int:
	var count := 0
	for case_data in cases:
		if case_stage(case_data) == ReportCenterTypes.STAGE_COLLECT:
			count += 1
	return count


func l1_count() -> int:
	var count := 0
	for case_data in cases:
		if case_stage(case_data) == ReportCenterTypes.STAGE_L1:
			count += 1
	return count


func appeal_count() -> int:
	var count := 0
	for case_data in cases:
		var stage := case_stage(case_data)
		if stage == ReportCenterTypes.STAGE_APPEAL or stage == ReportCenterTypes.STAGE_REVIEW:
			count += 1
	return count


func case_stage(case_data: Dictionary) -> String:
	return ReportCenterTypes.stage_of(case_data)


func stage_tier(stage: String) -> int:
	if stage == ReportCenterTypes.STAGE_L1:
		return 1
	if stage == ReportCenterTypes.STAGE_REVIEW:
		return 2
	return 0


func l1_of(case_data: Dictionary) -> Dictionary:
	var raw: Variant = case_data.get("l1", {})
	if typeof(raw) == TYPE_DICTIONARY:
		return raw
	return {"opened_at": 0, "deadline": 0, "votes": [], "result": "", "consensus_permille": 0, "extension_count": 0}


func appeal_of(case_data: Dictionary) -> Dictionary:
	var raw: Variant = case_data.get("appeal", {})
	if typeof(raw) == TYPE_DICTIONARY:
		return raw
	return ReportCenterData._empty_appeal()


func l1_votes(case_data: Dictionary) -> Array:
	var out: Array = []
	for vote in l1_of(case_data).get("votes", []):
		if typeof(vote) == TYPE_DICTIONARY and not vote.is_empty():
			out.append(vote)
	return out


func valid_l1_votes(case_data: Dictionary) -> Array:
	return ReportCenterEngine.valid_votes(l1_votes(case_data))


func review_votes(case_data: Dictionary) -> Array:
	var out: Array = []
	for vote in appeal_of(case_data).get("votes", []):
		if typeof(vote) == TYPE_DICTIONARY and not vote.is_empty():
			out.append(vote)
	return out


func valid_review_votes(case_data: Dictionary) -> Array:
	var allowed: Dictionary = {}
	for raw_user_id in appeal_of(case_data).get("reviewer_ids", []):
		var user_id := str(raw_user_id)
		if not user_id.is_empty():
			allowed[user_id] = true
	var seen: Dictionary = {}
	var out: Array = []
	for vote in review_votes(case_data):
		var user_id := str(vote.get("user_id", ""))
		var verdict := str(vote.get("verdict", ""))
		if user_id.is_empty() or not allowed.has(user_id) or seen.has(user_id):
			continue
		if bool(vote.get("invalid", false)) or not bool(vote.get("valid", true)) or (verdict != ReportCenterTypes.VERDICT_VIOLATION and verdict != ReportCenterTypes.VERDICT_CLEAN):
			continue
		seen[user_id] = true
		out.append(vote)
	return out


func all_votes(case_data: Dictionary) -> Array:
	var out: Array = l1_votes(case_data)
	out.append_array(review_votes(case_data))
	var independent_review: Dictionary = case_data.get("independent_review", {})
	for vote in independent_review.get("votes", []):
		if typeof(vote) == TYPE_DICTIONARY and not vote.is_empty():
			out.append(vote)
	return out


func reporter_count(case_data: Dictionary, valid_only: bool = true) -> int:
	return ReportCenterEngine.distinct_reader_count(case_data.get("reporters", []), valid_only)


func collection_progress(case_data: Dictionary) -> Dictionary:
	return ReportCenterEngine.window_progress(reporter_count(case_data, true), int(case_data.get("window_started_at", 0)), _now())


func consensus(case_data: Dictionary) -> Dictionary:
	return ReportCenterEngine.consensus(valid_l1_votes(case_data))


func consensus_percent(case_data: Dictionary) -> int:
	return int(round(float(consensus(case_data).get("ratio_permille", 0)) / 10.0))


func approval(case_data: Dictionary) -> Dictionary:
	return ReportCenterEngine.approval(valid_l1_votes(case_data))


func approval_percent(case_data: Dictionary) -> int:
	return int(round(float(approval(case_data).get("ratio_permille", 0)) / 10.0))


func clean_approval_percent(case_data: Dictionary) -> int:
	var counts := ReportCenterEngine.tally(valid_l1_votes(case_data))
	var total := int(counts.get("total_weight", 0))
	if total <= 0:
		return 0
	return int(round(float(counts.get("clean_weight", 0)) * 100.0 / float(total)))


func funnel_state(case_data: Dictionary) -> Dictionary:
	var l1 := l1_of(case_data)
	var valid_votes := valid_l1_votes(case_data)
	return ReportCenterEngine.funnel_tick(
		valid_votes.size(),
		ReportCenterEngine.funnel_extension_count(l1),
		int(l1.get("deadline", 0)),
		_now(),
		l1_decision(case_data) != ReportCenterTypes.VERDICT_INCONCLUSIVE
	)


func l1_decision(case_data: Dictionary) -> String:
	return ReportCenterEngine.threshold_verdict(valid_l1_votes(case_data))


func review_outcome(case_data: Dictionary) -> Dictionary:
	var votes := valid_review_votes(case_data)
	if str(appeal_of(case_data).get("review_mode", "")) == ReportCenterTypes.REVIEW_MODE_INDEPENDENT:
		return ReportCenterEngine.threshold_review_outcome(votes)
	var fallback := str(l1_of(case_data).get("result", ""))
	if fallback != ReportCenterTypes.VERDICT_VIOLATION and fallback != ReportCenterTypes.VERDICT_CLEAN:
		fallback = ReportCenterTypes.VERDICT_VIOLATION
	return ReportCenterEngine.review_outcome(votes, fallback)


func status_label(case_data: Dictionary) -> String:
	if case_stage(case_data) == ReportCenterTypes.STAGE_REVIEW and str(appeal_of(case_data).get("review_mode", "")) == ReportCenterTypes.REVIEW_MODE_INDEPENDENT:
		return AppLanguage.t("Đang xét độc lập")
	var status := AppLanguage.t(str(case_data.get("status", ReportCenterTypes.STATUS_COLLECTING)))
	if str(case_data.get("status", "")) == ReportCenterTypes.STATUS_EXPIRED:
		var totals := case_refund_totals(case_data)
		if float(totals.get("pending_ink", 0.0)) > 0.005:
			return AppLanguage.t("Quá hạn 30 ngày · chờ hoàn cọc")
	if case_stage(case_data) == ReportCenterTypes.STAGE_PENDING:
		return AppLanguage.tf("Treo đơn · chờ mở Trung tâm (%d/%d Kiểm duyệt viên)", [active_moderator_count(case_language(case_data)), ReportCenterTypes.REPORT_CENTER_MIN_MODERATORS])
	if case_stage(case_data) == ReportCenterTypes.STAGE_COLLECT:
		return AppLanguage.tf("%s · %d/%d độc giả", [status, reporter_count(case_data, true), ReportCenterTypes.REPORT_THRESHOLD])
	return status


func status_tone_key(case_data: Dictionary) -> String:
	var status := str(case_data.get("status", ""))
	if status == ReportCenterTypes.STATUS_VIOLATION:
		return "violation"
	if status == ReportCenterTypes.STATUS_CLEAN:
		return "clean"
	if status == ReportCenterTypes.STATUS_INCONCLUSIVE:
		return "neutral"
	if status == ReportCenterTypes.STATUS_TRANSLATION_CLEARED:
		return "clean"
	if status == ReportCenterTypes.STATUS_TRANSLATION_ROUTED or status == ReportCenterTypes.STATUS_TRANSLATION_TERMINATED:
		return "violation"
	if status == ReportCenterTypes.STATUS_TRANSLATOR_CHOICE or status == ReportCenterTypes.STATUS_TRANSLATION_APPEAL:
		return "appeal"
	if status == ReportCenterTypes.STATUS_EXPIRED or status == ReportCenterTypes.STATUS_DISMISSED:
		return "expired"
	if status == ReportCenterTypes.STATUS_QUORUM_SUSPENDED:
		return "expired"
	if status == ReportCenterTypes.STATUS_PENDING_CENTER:
		return "pending"
	if status == ReportCenterTypes.STATUS_APPEAL_REVIEW or status == ReportCenterTypes.STATUS_L1_APPROVED:
		return "appeal"
	return "review"


func has_reported(case_id: String, user_id: String = "") -> bool:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return false
	var target := current_user_id if user_id.is_empty() else user_id
	return _has_reporter(case_data, target)


func has_voted(case_id: String, user_id: String = "") -> bool:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return false
	var target := current_user_id if user_id.is_empty() else user_id
	for vote in all_votes(case_data):
		if str(vote.get("user_id", "")) == target:
			return true
	return false


func my_vote(case_id: String) -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {}
	return my_vote_in(case_data)


func my_vote_in(case_data: Dictionary) -> Dictionary:
	for vote in all_votes(case_data):
		if str(vote.get("user_id", "")) == current_user_id:
			return vote
	return {}


func _user_has_case_vote(case_data: Dictionary, user_id: String) -> bool:
	if user_id.is_empty():
		return false
	for vote in all_votes(case_data):
		if str(vote.get("user_id", "")) == user_id:
			return true
	return false


func is_author_of(case_data: Dictionary) -> bool:
	var author_id := str(case_data.get("author_user_id", ""))
	if not author_id.is_empty():
		return author_id == current_user_id
	return false


func can_view_private_details(case_data: Dictionary) -> bool:
	if case_data.is_empty() or current_user_id.is_empty():
		return false
	if is_author_of(case_data):
		var stage := case_stage(case_data)
		return stage == ReportCenterTypes.STAGE_APPEAL or stage == ReportCenterTypes.STAGE_REVIEW or stage == ReportCenterTypes.STAGE_DONE or (ReportCenterTypes.is_translation(case_data) and stage == ReportCenterTypes.STAGE_AUTHOR_REVIEW)
	if is_translator_of(case_data):
		return true
	if _user_has_case_vote(case_data, current_user_id):
		return true
	if _reviewer_assigned(case_data, current_user_id):
		return true
	if case_stage(case_data) == ReportCenterTypes.STAGE_L1 and not has_panel(case_data) and can_vote_case(str(case_data.get("id", ""))):
		return true
	for slot_value in panel_slots(case_data):
		if typeof(slot_value) != TYPE_DICTIONARY:
			continue
		var slot: Dictionary = slot_value
		if str(slot.get("user_id", "")) != current_user_id:
			continue
		if str(slot.get("state", "")) == "open" or _user_has_case_vote(case_data, current_user_id):
			return true
	return false


func can_view_reporter_details(case_data: Dictionary) -> bool:
	if is_author_of(case_data) and can_view_private_details(case_data):
		return true
	if _user_has_case_vote(case_data, current_user_id) or _reviewer_assigned(case_data, current_user_id):
		return true
	if case_stage(case_data) == ReportCenterTypes.STAGE_L1 and not has_panel(case_data) and can_vote_case(str(case_data.get("id", ""))):
		return true
	for slot_value in panel_slots(case_data):
		if typeof(slot_value) != TYPE_DICTIONARY:
			continue
		var slot: Dictionary = slot_value
		if str(slot.get("user_id", "")) == current_user_id and str(slot.get("state", "")) == "open":
			return true
	return false


## Dịch giả của chính bản dịch bị tố cáo (xác định theo user_id, không theo tên).
func is_translator_of(case_data: Dictionary) -> bool:
	if not ReportCenterTypes.is_translation(case_data):
		return false
	var translator_id := str(case_data.get("translator_user_id", "")).strip_edges()
	return not translator_id.is_empty() and translator_id == current_user_id


## Hạn của bước đang mở (cửa sổ gom, phễu 48h, 72h dịch giả); 0 khi không có hạn.
func stage_deadline(case_data: Dictionary) -> int:
	return _stage_deadline(case_data)


func ledger_rows() -> Array:
	var out: Array = ledger.duplicate(true)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("at", 0)) > int(b.get("at", 0))
	)
	return out


func filter_cases(status_filter: String, reason_filter: String) -> Array:
	var rows: Array = []
	for case_data in cases:
		if bool(case_data.get("archived_after_clean", false)):
			continue
		if status_filter != "Tất cả" and str(case_data.get("status", "")) != status_filter:
			continue
		if reason_filter != "Tất cả" and not case_has_reason(case_data, reason_filter):
			continue
		rows.append(case_data)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _sort_deadline(a) < _sort_deadline(b)
	)
	return rows


func case_has_reason(case_data: Dictionary, reason_filter: String) -> bool:
	if str(case_data.get("reason", "")) == reason_filter:
		return true
	var wanted := StoryOriginEngine.normalize_reason(reason_filter)
	if wanted.is_empty():
		return false
	for reporter_value in case_data.get("reporters", []):
		if typeof(reporter_value) != TYPE_DICTIONARY:
			continue
		var reporter: Dictionary = reporter_value
		var reporter_reason := StoryOriginEngine.normalize_reason(reporter.get("reason_code", ""))
		if reporter_reason == wanted:
			return true
	return false


func countdown_text(case_data: Dictionary) -> String:
	var now := _now()
	var stage := case_stage(case_data)
	if stage == ReportCenterTypes.STAGE_DONE:
		if str(case_data.get("status", "")) == ReportCenterTypes.STATUS_EXPIRED:
			var totals := case_refund_totals(case_data)
			if float(totals.get("pending_ink", 0.0)) <= 0.005:
				return AppLanguage.tf("Đã hoàn %s INK cho %d người gửi", [UiKit.token(float(totals.get("refunded_ink", 0.0))), int(totals.get("reporter_count", 0))])
			return AppLanguage.tf("Chờ hoàn %s INK · %d/%d người đã nhận", [UiKit.token(float(totals.get("pending_ink", 0.0))), int(totals.get("paid_count", 0)), int(totals.get("reporter_count", 0))])
		if str(case_data.get("status", "")) == ReportCenterTypes.STATUS_DISMISSED:
			return AppLanguage.t("Đã gỡ vụ · hoàn cọc tố cáo và cọc kiểm duyệt")
		var final: Dictionary = case_data.get("final", {})
		return AppLanguage.tf("Đã chốt %s", [_date_text(int(final.get("at", 0)))])
	if stage == ReportCenterTypes.STAGE_PENDING:
		return AppLanguage.tf("Chưa đủ %d kiểm duyệt viên ACTIVE · hiện %d/%d · đơn tự kích hoạt khi đạt ngưỡng", [
			ReportCenterTypes.REPORT_CENTER_MIN_MODERATORS,
			active_moderator_count(case_language(case_data)),
			ReportCenterTypes.REPORT_CENTER_MIN_MODERATORS
		])
	if stage == ReportCenterTypes.STAGE_COLLECT:
		var progress := collection_progress(case_data)
		return AppLanguage.tf("Còn %s · %d/%d độc giả trong 30 ngày", [_duration(int(progress.get("remaining_seconds", 0))), int(progress.get("count", 0)), ReportCenterTypes.REPORT_THRESHOLD])
	if stage == ReportCenterTypes.STAGE_L1:
		var l1 := l1_of(case_data)
		if has_panel(case_data):
			return AppLanguage.tf("Còn %s · hội đồng mù %d/%d suất đã bỏ phiếu", [
				_duration(maxi(0, int(l1.get("deadline", 0)) - now)),
				l1_votes(case_data).size(),
				_panel_size(case_data)
			])
		var funnel := funnel_state(case_data)
		var extension_count := int(funnel.get("extension_count", 0))
		var round_text := AppLanguage.t("vòng chính") if extension_count == 0 else AppLanguage.tf("gia hạn %d/%d", [extension_count, ReportCenterTypes.FUNNEL_MAX_EXTENSIONS])
		return AppLanguage.tf("Còn %s · %s · %d/%d phiếu · đồng thuận %d%% (cần ≥90%%)", [
			_duration(maxi(0, int(l1.get("deadline", 0)) - now)),
			round_text,
			l1_votes(case_data).size(),
			ReportCenterTypes.FUNNEL_MIN_VOTES,
			approval_percent(case_data)
		])
	if stage == ReportCenterTypes.STAGE_APPEAL:
		var appeal := appeal_of(case_data)
		return AppLanguage.tf("Tác giả còn %s để khiếu nại · cọc 100 INK", [_duration(maxi(0, int(appeal.get("deadline", 0)) - now))])
	if stage == ReportCenterTypes.STAGE_TRANSLATOR_CHOICE:
		var choice: Dictionary = case_data.get("translator_choice", {})
		return AppLanguage.tf("Dịch giả còn %s để Chấp nhận hoặc Khiếu nại · cọc 100 INK", [_duration(maxi(0, int(choice.get("deadline", 0)) - now))])
	if stage == ReportCenterTypes.STAGE_AUTHOR_REVIEW:
		return AppLanguage.t("Chờ tác giả chọn Nhắc nhở hoặc Chấm dứt hợp đồng")
	var appeal2 := appeal_of(case_data)
	var assigned: Array = appeal2.get("reviewer_ids", [])
	var original_seats := int(appeal2.get("reviewer_seat_count", assigned.size()))
	var valid_count := valid_review_votes(case_data).size()
	var minimum_votes := int(ceil(float(original_seats) * float(ReportCenterTypes.PANEL_FALLBACK_PARTICIPATION_NUMERATOR) / float(ReportCenterTypes.PANEL_FALLBACK_PARTICIPATION_DENOMINATOR)))
	return AppLanguage.tf("Hạn xét lại: %s · %d/%d phiếu hợp lệ (cần ≥%d)", [_duration(maxi(0, int(appeal2.get("deadline", 0)) - now)), valid_count, original_seats, minimum_votes])


func deposit_days_left(case_data: Dictionary) -> int:
	var due_at := int(case_data.get("deposit_due_at", 0))
	if due_at <= 0:
		return 0
	return maxi(0, int(float(due_at - _now()) / 86400.0))


# ---------------------------------------------------------------- ca kiểm duyệt

func _reviewer_assigned(case_data: Dictionary, user_id: String) -> bool:
	var appeal := appeal_of(case_data)
	for reviewer_id in appeal.get("reviewer_ids", []):
		if str(reviewer_id) == user_id:
			return true
	return false


func can_vote_case(case_id: String) -> bool:
	var case_data := get_case(case_id)
	if case_data.is_empty() or ReportCenterTypes.is_resolved(case_data):
		return false
	var eligibility := ReportCenterEngine.can_vote(_engine_user(case_data), case_data, all_votes(case_data))
	if not bool(eligibility.get("ok", false)):
		return false
	var finalizing := rank != null and rank.has_open_assignment(case_id)
	# Chứng chỉ Kiểm duyệt của ĐÚNG ngôn ngữ nội dung là điều kiện bắt buộc, kể cả
	# khi đang chốt ca: ca đang mở không miễn trừ ngôn ngữ.
	if not language_allowed(case_data):
		return false
	if not finalizing and not can_moderate():
		return false
	if ReportCenterTypes.is_translation(case_data):
		if has_author_badge() or has_translator_badge():
			return false
		if is_author_of(case_data) or _is_translation_translator(case_data):
			return false
	var stage := case_stage(case_data)
	if stage == ReportCenterTypes.STAGE_L1:
		if has_panel(case_data):
			# Hội đồng mù: chỉ người có suất đang mở mới được bỏ phiếu.
			return not panel_open_slot_for(case_data, current_user_id).is_empty()
		if _l1_ready_to_close(case_data):
			return false
		return finalizing or current_tier() == 1
	if stage == ReportCenterTypes.STAGE_REVIEW:
		return _reviewer_assigned(case_data, current_user_id)
	return false


func _engine_user(case_data: Dictionary = {}) -> Dictionary:
	return {
		"id": current_user_id,
		"hasAuthorBadge": has_author_badge(),
		"hasTranslatorBadge": has_translator_badge(),
		"isReporter": _has_reporter(case_data, current_user_id),
		"isStoryAuthor": is_author_of(case_data),
		"isTranslator": _is_translator_of(case_data)
	}


## Dịch giả của chính tác phẩm/bản dịch bị tố cáo không được kiểm duyệt vụ đó.
func _is_translator_of(case_data: Dictionary) -> bool:
	var translator_id := str(case_data.get("translator_user_id", "")).strip_edges()
	return not translator_id.is_empty() and translator_id == current_user_id


func _l1_ready_to_close(case_data: Dictionary) -> bool:
	if has_panel(case_data):
		return _panel_open_count(case_data) == 0
	if valid_l1_votes(case_data).size() < ReportCenterTypes.FUNNEL_MIN_VOTES:
		return false
	return l1_decision(case_data) != ReportCenterTypes.VERDICT_INCONCLUSIVE


## Kết luận L1 chỉ được đưa ra khi một phía đạt ít nhất 90% trọng số hợp lệ.
func l1_close_verdict(case_data: Dictionary) -> String:
	return l1_decision(case_data)


func can_finish_assignment(case_id: String) -> bool:
	return rank != null and rank.has_open_assignment(case_id)


func open_assignment_cases() -> Array:
	var out: Array = []
	if rank == null:
		return out
	for case_id_value in rank.open_assignment_ids():
		var case_data := get_case(str(case_id_value))
		if case_data.is_empty() or ReportCenterTypes.is_resolved(case_data):
			continue
		if not my_vote_in(case_data).is_empty():
			continue
		out.append(case_data)
	return out


func my_shift_cases() -> Array:
	var out: Array = []
	if not can_moderate():
		return out
	var seen := {}
	for case_data in open_assignment_cases():
		seen[str(case_data.get("id", ""))] = true
		out.append(case_data)
	for case_data in cases:
		if typeof(case_data) != TYPE_DICTIONARY:
			continue
		if str(case_data.get("target", "")).is_empty():
			case_data["target"] = ReportCenterTypes.TARGET_TRANSLATION if str(case_data.get("scope", "")).strip_edges().to_lower() == "translation" or str(case_data.get("origin", "")).strip_edges().to_lower() == "translation" else ReportCenterTypes.TARGET_STORY
		var case_id := str(case_data.get("id", ""))
		if seen.has(case_id) or ReportCenterTypes.is_resolved(case_data):
			continue
		if _has_reporter(case_data, current_user_id) or not my_vote_in(case_data).is_empty():
			continue
		if not language_allowed(case_data):
			continue
		var stage := case_stage(case_data)
		var eligible := false
		if stage == ReportCenterTypes.STAGE_L1:
			if has_panel(case_data):
				eligible = not panel_open_slot_for(case_data, current_user_id).is_empty()
			else:
				eligible = current_tier() == 1 and not _l1_ready_to_close(case_data)
		elif stage == ReportCenterTypes.STAGE_REVIEW:
			eligible = _reviewer_assigned(case_data, current_user_id)
		if eligible:
			out.append(case_data)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _stage_deadline(a) < _stage_deadline(b)
	)
	_register_shift_assignments(out)
	return out


func _register_shift_assignments(rows: Array) -> void:
	if rank == null:
		return
	for case_data in rows:
		if typeof(case_data) != TYPE_DICTIONARY:
			continue
		var stage := case_stage(case_data)
		var tier := current_tier()
		var deadline := _stage_deadline(case_data)
		if stage == ReportCenterTypes.STAGE_L1:
			if has_panel(case_data):
				var slot := panel_open_slot_for(case_data, current_user_id)
				tier = clampi(int(slot.get("tier", 1)), 1, 3)
				deadline = int(slot.get("due_at", 0)) if not slot.is_empty() else deadline
			else:
				tier = 1
		if deadline <= 0:
			deadline = _now() + 86400
		rank.register_assignment(str(case_data.get("id", "")), tier, deadline)


func my_active_votes() -> Array:
	var out: Array = []
	for case_data in cases:
		if ReportCenterTypes.is_resolved(case_data):
			continue
		if not my_vote_in(case_data).is_empty():
			out.append(case_data)
	return out


func my_completed_cases() -> Array:
	var out: Array = []
	for case_data in cases:
		if typeof(case_data) != TYPE_DICTIONARY:
			continue
		if not ReportCenterTypes.is_resolved(case_data):
			continue
		if my_vote_in(case_data).is_empty():
			continue
		out.append(case_data)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int((a.get("final", {}) as Dictionary).get("at", 0)) > int((b.get("final", {}) as Dictionary).get("at", 0))
	)
	return out


func my_report_cases() -> Array:
	var out: Array = []
	for case_data in cases:
		if not bool(case_data.get("archived_after_clean", false)) and _has_reporter(case_data, current_user_id):
			out.append(case_data)
	return out


# ---------------------------------------------------------------- tố cáo bản dịch

## Bản dịch chỉ áp dụng cho tác phẩm 100% chữ (NOVEL) hoặc 100% tranh (COMIC).
# Bất kỳ dấu hiệu âm thanh nào (audio, voice, lồng tiếng, nhạc nền) đều bị chặn
# trước khi mở vụ việc, vì luồng này tuyệt đối không có thành phần audio.
const AUDIO_KEY_HINTS := ["audio", "voice", "voiced", "sfx", "sound", "narration", "dub", "lồng tiếng", "âm thanh", "nhạc nền"]


func _work_payload(story_id: String) -> Dictionary:
	if store == null or story_id.is_empty():
		return {}
	if store.has_method("story_by_id"):
		var story: Dictionary = store.story_by_id(story_id)
		if not story.is_empty():
			return story
	if store.has_method("comic_by_id"):
		var comic: Dictionary = store.comic_by_id(story_id)
		if not comic.is_empty():
			return comic
	return {}


## Định dạng tác phẩm theo dữ liệu thật: COMIC khi có bản tranh, còn lại NOVEL.
func _work_format(story_id: String) -> String:
	if store == null:
		return ""
	var work := _work_payload(story_id)
	if work.is_empty():
		return ""
	if store.has_method("comic_by_id"):
		var comic: Dictionary = store.comic_by_id(story_id)
		if not comic.is_empty():
			var comic_format := str(comic.get("format", comic.get("media_format", ""))).to_upper()
			return "COMIC" if comic_format.is_empty() or comic_format == "COMIC" else comic_format
	var fmt := str(work.get("format", work.get("media_format", work.get("type", "")))).strip_edges().to_upper()
	if bool(work.get("is_comic", false)):
		return "COMIC"
	# Bản ghi truyện cũ chưa có trường format là NOVEL; mọi định dạng khai báo
	# khác NOVEL/COMIC đều bị chặn thay vì bị ngầm coi là truyện chữ.
	return "NOVEL" if fmt.is_empty() else fmt


func _audio_value_present(value: Variant) -> bool:
	match typeof(value):
		TYPE_NIL:
			return false
		TYPE_BOOL:
			return bool(value)
		TYPE_INT, TYPE_FLOAT:
			return float(value) > 0.0
		TYPE_STRING, TYPE_STRING_NAME:
			var text := str(value).strip_edges().to_lower()
			return not text.is_empty() and text != "none" and text != "0" and text != "false"
		TYPE_DICTIONARY:
			return not (value as Dictionary).is_empty()
		TYPE_ARRAY:
			return not (value as Array).is_empty()
	return true


func _has_audio_marker(value: Variant, depth: int = 0) -> bool:
	if depth > 3:
		return false
	match typeof(value):
		TYPE_DICTIONARY:
			for key in (value as Dictionary).keys():
				var lower_key := str(key).to_lower()
				var audio_key := false
				for hint in AUDIO_KEY_HINTS:
					if lower_key.find(hint) >= 0:
						audio_key = true
						break
				var item: Variant = (value as Dictionary)[key]
				if audio_key and _audio_value_present(item):
					return true
				if _has_audio_marker(item, depth + 1):
					return true
		TYPE_ARRAY:
			for row in (value as Array):
				if _has_audio_marker(row, depth + 1):
					return true
	return false


## Tác phẩm có audio thì không thuộc luồng bản dịch văn bản/truyện tranh.
func work_has_audio(story_id: String) -> bool:
	var work := _work_payload(story_id)
	if work.is_empty():
		return false
	return _has_audio_marker(work)


## Mã tài khoản của dịch giả, fail-closed theo user_id: ưu tiên trường tài khoản
## trên hợp đồng, rồi hồ sơ ứng tuyển, cuối cùng quy đổi tên hiển thị ổn định.
func _translator_account_id(contract: Dictionary) -> String:
	for key in ["applicant_account_id", "translator_user_id", "account_id"]:
		var direct := str(contract.get(key, "")).strip_edges()
		if not direct.is_empty():
			return direct
	var application_id := str(contract.get("application_id", "")).strip_edges()
	if store != null and not application_id.is_empty():
		var applications: Variant = store.translator.get("hiring_applications", [])
		if typeof(applications) == TYPE_ARRAY:
			for raw in (applications as Array):
				if typeof(raw) != TYPE_DICTIONARY or str(raw.get("id", "")) != application_id:
					continue
				for key in ["applicant_account_id", "account_id", "user_id"]:
					var from_app := str(raw.get(key, "")).strip_edges()
					if not from_app.is_empty():
						return from_app
				break
	var pen_name := str(contract.get("translator", "")).strip_edges()
	if pen_name.is_empty() or store == null or not store.has_method("author_account_id"):
		return ""
	return str(store.author_account_id(pen_name))


## Danh sách ngôn ngữ đang có đúng 1 dịch giả giữ hợp đồng hiệu lực cho tác phẩm.
## Đây là nguồn duy nhất để mở tố cáo: không có hợp đồng thì không có bản dịch.
func translation_targets(story_id: String) -> Array:
	var out: Array = []
	if store == null or story_id.is_empty():
		return out
	var contracts: Variant = store.translator.get("translator_contracts", [])
	if typeof(contracts) != TYPE_ARRAY:
		return out
	var seen := {}
	for raw in (contracts as Array):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var contract: Dictionary = raw
		if str(contract.get("story_id", "")) != story_id:
			continue
		if str(contract.get("status", "")) != "ACCEPTED_ACTIVE_CONTRACT":
			continue
		var language := MARKET.normalize_code(str(contract.get("language", "")))
		if language.is_empty() or seen.has(language):
			continue
		seen[language] = true
		out.append({
			"language": language,
			"language_name": str(contract.get("language_name", MARKET.language_short(language))),
			"translator": str(contract.get("translator", "")),
			"translator_user_id": _translator_account_id(contract),
			"contract_id": str(contract.get("id", "")),
			"application_id": str(contract.get("application_id", "")),
			"work_format": _work_format(story_id),
			"story_title": str(contract.get("story_title", "")),
			"author": str(contract.get("author", ""))
		})
	return out


func _find_translation_case(story_id: String, language: String) -> Dictionary:
	for case_data in cases:
		if typeof(case_data) != TYPE_DICTIONARY or not ReportCenterTypes.is_translation(case_data):
			continue
		if ReportCenterTypes.is_resolved(case_data):
			continue
		if str(case_data.get("story_id", "")) != story_id:
			continue
		if MARKET.normalize_code(str(case_data.get("content_language", case_data.get("language", "")))) == language:
			return case_data
	return {}


## Độc giả gửi tố cáo chất lượng bản dịch. Cọc 20 INK, cửa sổ 30 ngày, ngưỡng 5
# độc giả; đủ ngưỡng mới mở phễu kiểm duyệt 48h. Tác giả chỉ nhận vụ việc sau
# khi hội đồng kết luận ĐÚNG VI PHẠM và dịch giả không khiếu nại thắng.
func submit_translation_report(story_id: String, language: String, chapter_index: int, note: String, user_name: String = "Độc giả", source: String = "", custom_reason: String = "") -> Dictionary:
	var mutation_gate := _local_mutation_gate()
	if not mutation_gate.is_empty():
		return mutation_gate
	if store == null or wallet == null:
		return {"ok": false, "message": "Hệ thống chưa sẵn sàng để nhận tố cáo bản dịch."}
	var work := _work_payload(story_id)
	if work.is_empty():
		return {"ok": false, "message": "Không tìm thấy tác phẩm để gửi tố cáo bản dịch."}
	var work_format := _work_format(story_id)
	if work_format != "NOVEL" and work_format != "COMIC":
		return {"ok": false, "message": "Chỉ tố cáo bản dịch của tác phẩm NOVEL hoặc COMIC."}
	if work_has_audio(story_id):
		return {"ok": false, "message": "Tác phẩm có thành phần âm thanh nên không thuộc luồng bản dịch 100% chữ/tranh."}
	var code := MARKET.normalize_code(language)
	if code.is_empty():
		return {"ok": false, "message": "Chọn ngôn ngữ bản dịch bị tố cáo."}
	var target: Dictionary = {}
	for row in translation_targets(story_id):
		if str(row.get("language", "")) == code:
			target = row
			break
	if target.is_empty():
		return {"ok": false, "message": "Ngôn ngữ này chưa có dịch giả đang giữ hợp đồng hiệu lực."}
	var translator_id := str(target.get("translator_user_id", ""))
	var author_id := ""
	if store.has_method("author_account_id"):
		author_id = str(store.author_account_id(str(work.get("author", target.get("author", "")))))
	if not translator_id.is_empty() and translator_id == current_user_id:
		return {"ok": false, "message": "Dịch giả không thể tố cáo chính bản dịch của mình."}
	if not author_id.is_empty() and author_id == current_user_id:
		return {"ok": false, "message": "Tác giả không thể tố cáo bản dịch trên tác phẩm của mình."}
	var clean_note := note.strip_edges()
	if clean_note.length() < 12:
		return {"ok": false, "message": "Mô tả lỗi chất lượng cần tối thiểu 12 ký tự để hội đồng đối chiếu."}
	var neutral_block := _neutral_reopen_block_reason(story_id, code, clean_note, true)
	if not neutral_block.is_empty():
		return {"ok": false, "message": neutral_block}
	var clean_custom := custom_reason.strip_edges()
	var translation_reason_code := "translation_quality" if clean_custom.is_empty() else "translation_other"
	var case_data := _find_translation_case(story_id, code)
	if not case_data.is_empty() and ReportCenterTypes.is_resolved(case_data):
		return {"ok": false, "message": "Vụ việc bản dịch này đã có kết luận cuối cùng."}
	if not case_data.is_empty() and _has_reporter(case_data, current_user_id):
		return {"ok": false, "message": "Bạn đã có một suất tố cáo cho bản dịch này. Mỗi tài khoản một lượt."}
	# Số người tố cáo bản dịch cũng không giới hạn: vụ gom trọn 30 ngày, hết hạn
	# mới thống kê; người tố cáo trong cửa sổ vẫn được ghép vào chính vụ đang xét.
	if not case_data.is_empty() and case_stage(case_data) == ReportCenterTypes.STAGE_COLLECT and _now() >= case_window_deadline(case_data):
		var settled := _settle_collection_window(case_data, _now())
		_save()
		changed.emit()
		if settled == "opened":
			return {"ok": false, "message": "Cửa sổ 30 ngày đã đóng và vụ việc đã đủ 5 độc giả nên đã chuyển sang kiểm duyệt; không nhận thêm tố cáo."}
		return {"ok": false, "message": "Cửa sổ 30 ngày của vụ này đã đóng và cọc trước đó đã được hoàn."}
	# Cổng ngôn ngữ của Trung tâm tố cáo áp dụng cả bản dịch: ngôn ngữ đích chưa đủ
	# 20 kiểm duyệt viên đạt chứng chỉ đơn ngữ thì đơn treo, chưa thu cọc 20 INK.
	sweep_pending_centers(_now(), false)
	case_data = _find_translation_case(story_id, code)
	if (case_data.is_empty() or case_stage(case_data) == ReportCenterTypes.STAGE_PENDING) and not is_report_center_open(code):
		return _submit_pending_translation_report(case_data, work, target, code, clean_note, chapter_index, source, clean_custom)
	var deposit := ReportCenterTypes.REPORT_DEPOSIT_INK
	if wallet_available() < deposit - 0.000001:
		return {"ok": false, "message": "Cần %s INK để đặt cọc tố cáo; số dư khả dụng không đủ." % UiKit.token(deposit)}
	if case_data.is_empty():
		case_data = _new_translation_case(work, target, clean_note, chapter_index, source, user_name, clean_custom)
		cases.push_front(case_data)
	var case_id := str(case_data.get("id", ""))
	var lock: Dictionary = wallet.lock_report_deposit(deposit, "Cọc tố cáo bản dịch · %s" % str(case_data.get("story_title", "Tác phẩm")), "Cọc 20 INK · cửa sổ 30 ngày, ngưỡng 5 độc giả cho bản dịch %s." % str(target.get("language_name", code)), case_id)
	if not bool(lock.get("ok", false)):
		return lock
	if typeof(case_data.get("reporters", null)) != TYPE_ARRAY:
		case_data["reporters"] = []
	case_data["reporters"].append({
		"user_id": current_user_id,
		"name": "Độc giả ẩn danh",
		"reason_code": translation_reason_code,
		"reason_text": clean_custom,
		"evidence": clean_note,
		"chapters": "Chương %d" % maxi(1, chapter_index),
		"scope": "translation",
		"valid": true,
		"deposit_ink": deposit,
		"locked": true,
		"settled": false,
		"refunded": false,
		"at": _now()
	})
	_timeline(case_data, "report_added", "Độc giả ẩn danh gửi tố cáo chất lượng bản dịch (cọc 20 INK).", _now())
	_append_ledger("report_deposit", "Khóa cọc tố cáo bản dịch · %s" % str(case_data.get("story_title", "")), 0.0, case_id, "Đã khóa %s INK cho bản dịch %s." % [UiKit.token(deposit), str(target.get("language_name", code))])
	_settle_collection_window(case_data, _now())
	_save()
	changed.emit()
	var count := reporter_count(case_data, true)
	if case_stage(case_data) != ReportCenterTypes.STAGE_COLLECT:
		return {"ok": true, "message": "Đã gửi tố cáo bản dịch · vụ việc đang được kiểm duyệt (%s) · hiện %d người tố cáo · cọc %s INK đang giữ." % [ReportCenterTypes.stage_label(case_stage(case_data)), count, UiKit.token(deposit)], "case": case_data}
	if count >= ReportCenterTypes.REPORT_THRESHOLD:
		return {"ok": true, "message": "Đã đạt ngưỡng %d/%d độc giả · vụ bản dịch vẫn nhận tố cáo đến hết cửa sổ 30 ngày rồi mới chuyển kiểm duyệt. Cọc %s INK đang giữ." % [count, ReportCenterTypes.REPORT_THRESHOLD, UiKit.token(deposit)], "case": case_data}
	return {"ok": true, "message": "Đã gửi tố cáo bản dịch · %d/%d độc giả · cọc %s INK đang giữ trong hạn 30 ngày." % [count, ReportCenterTypes.REPORT_THRESHOLD, UiKit.token(deposit)], "case": case_data}


func _new_translation_case(work: Dictionary, target: Dictionary, note: String, chapter_index: int, source: String, reporter_name: String, custom_reason: String = "") -> Dictionary:
	var now := _now()
	var story_id := str(work.get("id", ""))
	var code := str(target.get("language", ""))
	var case_id := "tcase_%s_%s_%d" % [story_id.replace("story_", "").replace("comic_", ""), code, now]
	var seq := 1
	while not get_case(case_id).is_empty():
		seq += 1
		case_id = "tcase_%s_%s_%d_%d" % [story_id.replace("story_", "").replace("comic_", ""), code, now, seq]
	var author_name := str(work.get("author", target.get("author", "Tác giả")))
	var author_user_id := ""
	if store != null and store.has_method("author_account_id"):
		author_user_id = str(store.author_account_id(author_name))
	var case_data := {
		"id": case_id,
		"target": ReportCenterTypes.TARGET_TRANSLATION,
		"story_id": story_id,
		"story_slug": str(work.get("slug", "")),
		"story_title": str(work.get("title", target.get("story_title", "Tác phẩm"))),
		"work_format": str(target.get("work_format", _work_format(story_id))),
		"author": author_name,
		"author_user_id": author_user_id,
		"translator": str(target.get("translator", "Dịch giả")),
		"translator_user_id": str(target.get("translator_user_id", "")),
		"contract_id": str(target.get("contract_id", "")),
		"application_id": str(target.get("application_id", "")),
		"content_language": code,
		"language": code,
		"language_name": str(target.get("language_name", code)),
		"reason": "Lý do khác" if not custom_reason.is_empty() else "Chất lượng bản dịch",
		"reason_code": "translation_other" if not custom_reason.is_empty() else "translation_quality",
		"reason_label": custom_reason if not custom_reason.is_empty() else "Bản dịch sai nghĩa / dịch máy / sơ sài",
		"reason_text": custom_reason,
		"origin": "translation",
		"scope": "translation",
		"chapters": "Chương %d" % maxi(1, chapter_index),
		"chapter_index": maxi(1, chapter_index),
		"evidence": note,
		"note": note,
		"source": source,
		"reporter": "Độc giả ẩn danh",
		"window_started_at": now,
		"window_deadline": ReportCenterEngine.window_deadline(now),
		"reporters": [],
		"stage": ReportCenterTypes.STAGE_COLLECT,
		"status": ReportCenterTypes.STATUS_COLLECTING,
		"l1": ReportCenterData._empty_l1(),
		"appeal": ReportCenterData._empty_appeal(),
		"translator_choice": {},
		"author_review": {},
		"author_buttons": ["remind", "terminate"],
		"author_decision": "",
		"translator_decision": "",
		"timeline": [],
		"quality_deposit_required_ink": ReportCenterTypes.APPEAL_DEPOSIT_INK,
		"quality_deposit_held_ink": 0.0,
		"quality_deposit_settled": false,
		"deposit_split": {},
		"warning_count": 0,
		"quality_breach_status": "REPORTED",
		"chapter_refund_ink": 0.0,
		"reader_refunded": false,
		"final": {},
		"resolution": {},
		"seeded": false
	}
	_timeline(case_data, "opened", "Mở hồ sơ tố cáo chất lượng bản dịch %s · cửa sổ 30 ngày, ngưỡng 5 độc giả." % str(target.get("language_name", code)), now)
	return case_data


func _timeline(case_data: Dictionary, kind: String, text: String, at: int = 0) -> void:
	if typeof(case_data.get("timeline", null)) != TYPE_ARRAY:
		case_data["timeline"] = []
	case_data["timeline"].append({"at": at if at > 0 else _now(), "kind": kind, "text": text})


## Thông báo gắn đúng tài khoản nhận (dịch giả/tác giả). Hộp thông báo và không
# gian Phụ trách cùng đọc một nguồn nên không lệch nội dung. Nhắc nhở được đánh
# dấu anonymous để giao diện không lộ danh tính tác giả.
func _push_translation_notice(case_data: Dictionary, user_id: String, kind: String, text: String, anonymous: bool = false) -> void:
	var target := user_id.strip_edges()
	if target.is_empty():
		return
	if typeof(case_data.get("notices", null)) != TYPE_ARRAY:
		case_data["notices"] = []
	case_data["notices"].append({
		"user_id": target,
		"kind": kind,
		"text": text,
		"anonymous": anonymous,
		"case_id": str(case_data.get("id", "")),
		"at": _now()
	})


## Thông báo của CHÍNH tài khoản đang đăng nhập, mới nhất trước. Dùng cho hộp
# thông báo và không gian bản dịch (Phụ trách) của dịch giả.
func user_notices(limit: int = 20) -> Array:
	var out: Array = []
	for case_data in cases:
		if typeof(case_data) != TYPE_DICTIONARY:
			continue
		for raw in case_data.get("notices", []):
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var row: Dictionary = raw
			if str(row.get("user_id", "")) != current_user_id:
				continue
			var entry: Dictionary = row.duplicate(true)
			entry["story_title"] = str(case_data.get("story_title", ""))
			entry["language_name"] = str(case_data.get("language_name", ""))
			entry["translator_user_id"] = str(case_data.get("translator_user_id", ""))
			entry["author_user_id"] = str(case_data.get("author_user_id", ""))
			out.append(entry)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("at", 0)) > int(b.get("at", 0))
	)
	if limit > 0 and out.size() > limit:
		return out.slice(0, limit)
	return out


## Toàn bộ vụ việc bản dịch thuộc chính dịch giả đang đăng nhập, xác định theo
# translator_user_id (không theo tên hiển thị để tránh nhầm tài khoản).
func translator_translation_cases() -> Array:
	var out: Array = []
	for case_data in cases:
		if typeof(case_data) != TYPE_DICTIONARY or not ReportCenterTypes.is_translation(case_data):
			continue
		if str(case_data.get("translator_user_id", "")) != current_user_id:
			continue
		out.append(case_data)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("window_started_at", 0)) > int(b.get("window_started_at", 0))
	)
	return out


## Vụ việc đang chờ dịch giả Chấp nhận tố cáo / Khiếu nại trong hạn 72 giờ.
func translator_choice_cases() -> Array:
	var out: Array = []
	for case_data in translator_translation_cases():
		if case_stage(case_data) != ReportCenterTypes.STAGE_TRANSLATOR_CHOICE:
			continue
		var choice: Dictionary = case_data.get("translator_choice", {})
		if str(choice.get("state", "")) != "open":
			continue
		out.append(case_data)
	return out


func translator_case_for(story_id: String, language: String) -> Dictionary:
	var code := MARKET.normalize_code(language)
	for case_data in translator_translation_cases():
		if ReportCenterTypes.is_resolved(case_data):
			continue
		if str(case_data.get("story_id", "")) != story_id:
			continue
		if MARKET.normalize_code(str(case_data.get("content_language", ""))) == code:
			return case_data
	return {}


func _is_translation_translator(case_data: Dictionary) -> bool:
	var translator_id := str(case_data.get("translator_user_id", "")).strip_edges()
	return not translator_id.is_empty() and translator_id == current_user_id


func _translation_deposit_required(case_data: Dictionary) -> float:
	return snappedf(float(case_data.get("quality_deposit_required_ink", ReportCenterTypes.APPEAL_DEPOSIT_INK)), 0.01)


## Giữ cọc chất lượng bản dịch 100 INK đúng một lần. Dịch giả đang đăng nhập thì
# khóa thật trong ví; tài khoản khác chỉ ghi sổ để không cộng/trừ ví hiện tại.
# strict = true dùng cho khiếu nại: thiếu 100 INK thì từ chối mở khiếu nại.
func _hold_translation_deposit(case_data: Dictionary, label: String, strict: bool) -> Dictionary:
	if bool(case_data.get("quality_deposit_locked", false)):
		return {"ok": true, "amount_ink": float(case_data.get("quality_deposit_held_ink", 0.0))}
	var case_id := str(case_data.get("id", ""))
	var required := _translation_deposit_required(case_data)
	var held := 0.0
	if _is_translation_translator(case_data):
		if strict:
			var strict_lock: Dictionary = wallet.lock_appeal_deposit(required, label, "Cọc chất lượng bản dịch: thắng khiếu nại hoàn 100 INK, thua thì chia 20%%/80%% theo trọng số cấp bậc.", case_id)
			if not bool(strict_lock.get("ok", false)):
				return strict_lock
			held = required
		else:
			held = snappedf(minf(required, wallet_available()), 0.01)
			if held > 0.0:
				var soft_lock: Dictionary = wallet.lock_appeal_deposit(held, label, "Giữ tối đa 100 INK cọc chất lượng bản dịch.", case_id)
				if not bool(soft_lock.get("ok", false)):
					held = 0.0
			var shortfall := snappedf(required - held, 0.01)
			if shortfall > 0.0 and wallet.has_method("add_recovery_debt"):
				wallet.add_recovery_debt(shortfall, case_id, str(case_data.get("story_title", "Bản dịch")), str(case_data.get("translator_user_id", "")), str(case_data.get("translator", "Dịch giả")), "Thiếu cọc chất lượng bản dịch 100 INK.")
		case_data["quality_deposit_external"] = false
	else:
		held = required
		case_data["quality_deposit_external"] = true
		# Tài khoản bên ngoài: cọc giữ ở quỹ ký gửi ngoài hệ thống, chỉ ghi sổ. Tuyệt đối
		# không gọi _fund_penalty vì như vậy là in thêm INK vào quỹ phạt của ví hiện tại.
		_append_ledger("translation_deposit_external", label, 0.0, case_id, "Giữ %s INK từ tài khoản bên ngoài (ghi sổ, không đụng ví hiện tại)." % UiKit.token(held))
	case_data["quality_deposit_held_ink"] = held
	case_data["quality_deposit_locked"] = held > 0.0
	if held > 0.0 and not bool(case_data.get("quality_deposit_external", false)) and not bool(case_data.get("quality_deposit_ledger_written", false)):
		case_data["quality_deposit_ledger_written"] = true
		_append_ledger("translation_deposit_hold", label, held, case_id, "Giữ cọc chất lượng %s INK: Nhắc nhở hoàn 100%%, Chấm dứt hoặc khiếu nại thua thì tịch thu và chia 20%%/80%%." % UiKit.token(held))
	return {"ok": true, "amount_ink": held}


func _release_translation_deposit(case_data: Dictionary, label: String, detail: String) -> float:
	if bool(case_data.get("quality_deposit_settled", false)):
		return 0.0
	var held := snappedf(float(case_data.get("quality_deposit_held_ink", 0.0)), 0.01)
	case_data["quality_deposit_settled"] = true
	if held <= 0.0:
		return 0.0
	var case_id := str(case_data.get("id", ""))
	# Chỉ cọc thật trong ví hiện tại mới hoàn qua ví. Cọc của tài khoản bên ngoài nằm ở quỹ
	# ký gửi ngoài hệ thống nên chỉ ghi sổ, không rút quỹ phạt của ví hiện tại.
	if not bool(case_data.get("quality_deposit_external", false)):
		wallet.release_appeal_deposit(held, label, detail, case_id)
	else:
		detail = "%s (quỹ ký gửi bên ngoài, ghi sổ)" % detail
	_append_ledger("translation_deposit_refund", label, held, case_id, detail)
	return held


## Phác thảo lịch sử xử lý để tác giả đọc trong tab Dịch thuật / Sáng tác.
func translation_timeline_text(case_data: Dictionary, limit: int = 8) -> Array:
	var out: Array = []
	var rows: Array = case_data.get("timeline", [])
	var start := maxi(0, rows.size() - limit)
	for index in range(start, rows.size()):
		var row: Variant = rows[index]
		if typeof(row) != TYPE_DICTIONARY:
			continue
		out.append("%s · %s" % [_date_text(int(row.get("at", 0))), AppLanguage.t(str(row.get("text", "")))])
	return out


func _confirm_translation_violation(case_data: Dictionary, now: int) -> void:
	var choice: Dictionary = {}
	if typeof(case_data.get("translator_choice", null)) == TYPE_DICTIONARY:
		choice = case_data.get("translator_choice", {})
	choice["state"] = "open"
	choice["opened_at"] = now
	choice["deadline"] = now + ReportCenterTypes.TRANSLATION_APPEAL_HOURS * 3600
	choice["deposit_required_ink"] = ReportCenterTypes.APPEAL_DEPOSIT_INK
	case_data["translator_choice"] = choice
	case_data["stage"] = ReportCenterTypes.STAGE_TRANSLATOR_CHOICE
	case_data["status"] = ReportCenterTypes.STATUS_TRANSLATOR_CHOICE
	case_data["quality_breach_status"] = "PENDING_TRANSLATOR"
	case_data["translator_decision"] = ""
	case_data["author_buttons"] = ["remind", "terminate"]
	_timeline(case_data, "violation_confirmed", "Hội đồng kiểm duyệt kết luận ĐÚNG VI PHẠM bản dịch; chỉ gửi thông báo cho dịch giả, chưa chuyển tác giả.", now)
	_push_translation_notice(case_data, str(case_data.get("translator_user_id", "")), "violation", "Hội đồng kiểm duyệt kết luận bản dịch ĐÚNG VI PHẠM. Bạn có 72 giờ để Chấp nhận tố cáo hoặc Khiếu nại (cọc 100 INK). Quá hạn, hệ thống tự xác nhận vi phạm và chuyển vụ việc cho tác giả.")
	_append_ledger("translation_violation", "Kiểm duyệt kết luận vi phạm bản dịch · %s" % str(case_data.get("story_title", "")), 0.0, str(case_data.get("id", "")), "Dịch giả có 72 giờ để Chấp nhận tố cáo hoặc Khiếu nại (cọc 100 INK).")


func _close_translation_clean(case_data: Dictionary, now: int) -> void:
	_settle_translation_reporters(case_data, now, false)
	_settle_translation_votes(case_data, now, ReportCenterTypes.VERDICT_CLEAN)
	case_data["stage"] = ReportCenterTypes.STAGE_DONE
	case_data["status"] = ReportCenterTypes.STATUS_CLEAN
	case_data["quality_breach_status"] = "CLEAN"
	case_data["settled_at"] = now
	case_data["final"] = {"verdict": ReportCenterTypes.VERDICT_CLEAN, "at": now, "dismissed": false}
	_timeline(case_data, "clean", "Hội đồng kết luận KHÔNG VI PHẠM; không chuyển vụ việc về tác giả.", now)
	_append_ledger("translation_clean", "Bản dịch không vi phạm · %s" % str(case_data.get("story_title", "")), 0.0, str(case_data.get("id", "")), "Hoàn cọc tố cáo/kiểm duyệt theo kết luận; không mở vụ việc cho tác giả.")


func _route_translation_to_author(case_data: Dictionary, now: int, reason_text: String) -> void:
	var review: Dictionary = {}
	if typeof(case_data.get("author_review", null)) == TYPE_DICTIONARY:
		review = case_data.get("author_review", {})
	review["routed_at"] = now
	review["reason"] = reason_text
	review["buttons"] = ["remind", "terminate"]
	review["decision"] = str(review.get("decision", ""))
	case_data["author_review"] = review
	case_data["author_routed_at"] = now
	case_data["author_buttons"] = ["remind", "terminate"]
	case_data["stage"] = ReportCenterTypes.STAGE_AUTHOR_REVIEW
	case_data["status"] = ReportCenterTypes.STATUS_TRANSLATION_ROUTED
	case_data["quality_breach_status"] = "CONFIRMED"
	_timeline(case_data, "routed_to_author", "Chuyển vụ việc về mục Dịch thuật / Sáng tác của tác giả: %s. Tác giả có đủ 2 lựa chọn Nhắc nhở hoặc Chấm dứt hợp đồng." % reason_text, now)
	_append_ledger("translation_routed", "Chuyển vụ bản dịch về tác giả · %s" % str(case_data.get("story_title", "")), 0.0, str(case_data.get("id", "")), reason_text)


## Dịch giả chấp nhận kết luận vi phạm: không khiếu nại, giữ cọc 100 INK tới khi
# tác giả chọn Nhắc nhở (hoàn 100) hoặc Chấm dứt (tịch thu và chia 20%/80%).
func translator_accept_case(case_id: String) -> Dictionary:
	var mutation_gate := _local_mutation_gate()
	if not mutation_gate.is_empty():
		return mutation_gate
	var case_data := get_case(case_id)
	if case_data.is_empty() or not ReportCenterTypes.is_translation(case_data):
		return {"ok": false, "message": "Không tìm thấy vụ việc bản dịch này."}
	if not _is_translation_translator(case_data):
		return {"ok": false, "message": "Chỉ dịch giả của bản dịch này được phản hồi tố cáo."}
	if case_stage(case_data) != ReportCenterTypes.STAGE_TRANSLATOR_CHOICE:
		return {"ok": false, "message": "Vụ việc không ở bước chờ dịch giả phản hồi."}
	var choice: Dictionary = case_data.get("translator_choice", {})
	if str(choice.get("state", "")) != "open":
		return {"ok": false, "message": "Bạn đã phản hồi vụ việc này."}
	var now := _now()
	if now >= int(choice.get("deadline", 0)):
		return {"ok": false, "message": "Đã hết 72 giờ phản hồi; hệ thống đã tự xác nhận vi phạm."}
	var hold := _hold_translation_deposit(case_data, "Cọc chất lượng bản dịch · %s" % str(case_data.get("story_title", "")), false)
	if not bool(hold.get("ok", false)):
		return hold
	choice["state"] = "accepted"
	choice["decided_at"] = now
	case_data["translator_choice"] = choice
	case_data["translator_decision"] = "accepted"
	_timeline(case_data, "translator_accepted", "Dịch giả chấp nhận tố cáo; giữ cọc chất lượng 100 INK chờ tác giả quyết định.", now)
	_route_translation_to_author(case_data, now, "Dịch giả chấp nhận tố cáo")
	_save()
	changed.emit()
	var held := snappedf(float(hold.get("amount_ink", 0.0)), 0.01)
	var hold_text := "cọc %s INK đang giữ." % UiKit.token(held) if held > 0.0 else "chưa giữ được cọc chất lượng; phần thiếu ghi thành nghĩa vụ thu hồi."
	return {"ok": true, "message": "Đã chấp nhận tố cáo. Vụ việc được chuyển tới tác giả; %s" % hold_text, "case": case_data}


## Dịch giả khiếu nại: cọc đúng 100 INK, hội đồng bản ngữ không huy hiệu xét lại.
func file_translation_appeal(case_id: String, note: String) -> Dictionary:
	var mutation_gate := _local_mutation_gate()
	if not mutation_gate.is_empty():
		return mutation_gate
	var case_data := get_case(case_id)
	if case_data.is_empty() or not ReportCenterTypes.is_translation(case_data):
		return {"ok": false, "message": "Không tìm thấy vụ việc bản dịch này."}
	if not _is_translation_translator(case_data):
		return {"ok": false, "message": "Chỉ dịch giả của bản dịch này được đứng tên khiếu nại."}
	if case_stage(case_data) != ReportCenterTypes.STAGE_TRANSLATOR_CHOICE:
		return {"ok": false, "message": "Chỉ khiếu nại được ở bước chờ dịch giả phản hồi."}
	var choice: Dictionary = case_data.get("translator_choice", {})
	if str(choice.get("state", "")) != "open":
		return {"ok": false, "message": "Bạn đã dùng lượt phản hồi cho vụ việc này."}
	var now := _now()
	if now >= int(choice.get("deadline", 0)):
		return {"ok": false, "message": "Đã hết 72 giờ khiếu nại; kết luận vi phạm được giữ nguyên."}
	var clean_note := note.strip_edges()
	if clean_note.length() < 12:
		return {"ok": false, "message": "Ghi chú khiếu nại cần tối thiểu 12 ký tự để hội đồng đối chiếu."}
	var review_plan := _review_plan(case_data, false)
	if not bool(review_plan.get("ok", false)):
		return {"ok": false, "message": str(review_plan.get("message", "Chưa có kiểm duyệt viên đủ điều kiện; không khóa cọc 100 INK."))}
	var required := _translation_deposit_required(case_data)
	if wallet_available() < required - 0.000001:
		return {"ok": false, "message": "Cần %s INK để đặt cọc khiếu nại; số dư khả dụng không đủ." % UiKit.token(required)}
	var hold := _hold_translation_deposit(case_data, "Cọc khiếu nại chất lượng bản dịch · %s" % str(case_data.get("story_title", "")), true)
	if not bool(hold.get("ok", false)):
		return hold
	var appeal := appeal_of(case_data)
	appeal["state"] = ReportCenterTypes.APPEAL_REVIEWING
	appeal["deposit_ink"] = required
	appeal["deposit_paid"] = true
	appeal["payer_user_id"] = current_user_id
	appeal["wallet_locked"] = true
	appeal["reason"] = clean_note
	appeal["evidence"] = clean_note
	appeal["requested_at"] = now
	appeal["votes"] = []
	case_data["appeal"] = appeal
	choice["state"] = "appealed"
	choice["decided_at"] = now
	choice["appeal_note"] = clean_note
	case_data["translator_choice"] = choice
	case_data["translator_decision"] = "appealed"
	if not _start_review(case_data, now, false, review_plan):
		_release_translation_deposit(case_data, "Hoàn cọc khiếu nại bản dịch · %s" % str(case_data.get("story_title", "")), "Không còn kiểm duyệt viên đủ điều kiện; hoàn cọc.")
		appeal["state"] = ReportCenterTypes.APPEAL_NONE
		appeal["deposit_paid"] = false
		appeal["wallet_locked"] = false
		appeal["votes"] = []
		case_data["appeal"] = appeal
		choice["state"] = "open"
		case_data["translator_choice"] = choice
		case_data["translator_decision"] = ""
		_save()
		changed.emit()
		return {"ok": false, "message": "Không còn kiểm duyệt viên đủ điều kiện; đã hoàn cọc 100 INK và không tạo phiên xét lại."}
	case_data["status"] = ReportCenterTypes.STATUS_TRANSLATION_APPEAL
	_timeline(case_data, "translator_appealed", "Dịch giả khiếu nại kết luận vi phạm và cọc 100 INK; hội đồng bản ngữ xét lại.", now)
	_save()
	changed.emit()
	var assigned: Array = appeal_of(case_data).get("reviewer_ids", [])
	return {"ok": true, "message": "Đã gửi khiếu nại · cọc 100 INK · %d kiểm duyệt viên bản ngữ xét lại." % assigned.size(), "case": case_data}


func _expire_translation_choice(case_data: Dictionary, now: int) -> void:
	var choice: Dictionary = case_data.get("translator_choice", {})
	if str(choice.get("state", "")) != "open":
		return
	choice["state"] = "timeout"
	choice["decided_at"] = now
	case_data["translator_choice"] = choice
	case_data["translator_decision"] = "timeout"
	_hold_translation_deposit(case_data, "Cọc chất lượng bản dịch (quá hạn phản hồi) · %s" % str(case_data.get("story_title", "")), false)
	_timeline(case_data, "translator_timeout", "Quá 72 giờ không phản hồi: hệ thống tự động xác nhận trạng thái vi phạm cho bản dịch.", now)
	_push_translation_notice(case_data, str(case_data.get("translator_user_id", "")), "timeout", "Quá 72 giờ không phản hồi nên hệ thống tự xác nhận trạng thái vi phạm cho bản dịch. Vụ việc đã chuyển cho tác giả xử lý.")
	_route_translation_to_author(case_data, now, "Dịch giả không phản hồi trong 72 giờ")


## Hoàn/tịch thu cọc 20 INK của từng người tố cáo. Bản dịch đúng vi phạm thì
# hoàn cọc; kết luận sạch hoặc khiếu nại thắng thì chính người tố cáo mất cọc.
func _settle_translation_reporters(case_data: Dictionary, now: int, reports_correct: bool) -> void:
	var case_id := str(case_data.get("id", ""))
	var case_title := str(case_data.get("story_title", "Bản dịch"))
	for reporter in case_data.get("reporters", []):
		if typeof(reporter) != TYPE_DICTIONARY or bool(reporter.get("settled", false)):
			continue
		var reporter_user := str(reporter.get("user_id", ""))
		var reporter_wallet: Variant = wallet_for_user(reporter_user)
		reporter["name"] = "Độc giả ẩn danh"
		var deposit := snappedf(float(reporter.get("deposit_ink", ReportCenterTypes.REPORT_DEPOSIT_INK)), 0.01)
		if reports_correct:
			var wallet_refunded := false
			if reporter_wallet != null and reporter_wallet.has_method("release_report_deposit"):
				var refund: Dictionary = reporter_wallet.release_report_deposit(deposit, "Hoàn cọc tố cáo bản dịch · %s" % case_title, "Tố cáo đúng chất lượng bản dịch.", case_id)
				wallet_refunded = bool(refund.get("ok", false)) or _wallet_has_report_settlement(reporter_wallet, case_id)
			_append_ledger("report_refund", "Hoàn cọc tố cáo bản dịch · %s" % case_title, deposit, case_id, "Độc giả ẩn danh · tố cáo đúng.")
			reporter["refunded"] = true
			reporter["wallet_refunded"] = wallet_refunded
		else:
			if reporter_wallet != null and reporter_wallet.has_method("forfeit_report_deposit"):
				reporter_wallet.forfeit_report_deposit(deposit, "Tịch thu cọc tố cáo bản dịch · %s" % case_title, "Tố cáo không đủ căn cứ sau kiểm duyệt.", case_id)
			_append_ledger("report_forfeit", "Tịch thu cọc tố cáo bản dịch · %s" % case_title, 0.0, case_id, "Độc giả ẩn danh · mất %s INK đã khóa." % UiKit.token(deposit))
			reporter["refunded"] = false
			reporter["wallet_refunded"] = false
		reporter["settled"] = true
		reporter["settled_at"] = now


## Hoàn cọc kiểm duyệt cho phiếu đúng kết luận và tịch thu phiếu sai. Trọng số
# cấp bậc chỉ dùng để chia 80% quỹ 100 INK, không dùng để hoàn cọc.
func _settle_translation_votes(case_data: Dictionary, now: int, final_verdict: String) -> void:
	var case_id := str(case_data.get("id", ""))
	var case_title := str(case_data.get("story_title", "Bản dịch"))
	for vote in all_votes(case_data):
		if typeof(vote) != TYPE_DICTIONARY or bool(vote.get("settled", false)):
			continue
		var voter_user := str(vote.get("user_id", ""))
		var voter_wallet: Variant = wallet_for_user(voter_user)
		var voter_tier := int(vote.get("tier", 1))
		var stake := snappedf(float(vote.get("stake_ink", ReportCenterTypes.MODERATION_STAKE_INK)), 0.01)
		var correct := str(vote.get("verdict", "")) == final_verdict
		var is_local := voter_user == current_user_id
		if correct:
			if voter_wallet != null and voter_wallet.has_method("release_moderation_stake"):
				voter_wallet.release_moderation_stake(stake, "Hoàn cọc kiểm duyệt bản dịch · %s" % case_title, "Phiếu Cấp %d đúng kết luận." % voter_tier, case_id)
			_append_ledger("moderation_refund", "Hoàn cọc kiểm duyệt bản dịch · %s" % case_title, stake, case_id, "%s · Cấp %d đúng kết luận." % [str(vote.get("anon_code", "ẩn danh")), voter_tier])
		else:
			if voter_wallet != null and voter_wallet.has_method("forfeit_moderation_stake"):
				voter_wallet.forfeit_moderation_stake(stake, "Tịch thu cọc kiểm duyệt bản dịch · %s" % case_title, "Phiếu Cấp %d sai kết luận." % voter_tier, case_id)
			_append_ledger("moderation_forfeit", "Tịch thu cọc kiểm duyệt bản dịch · %s" % case_title, 0.0, case_id, "%s · mất %s INK đã khóa." % [str(vote.get("anon_code", "ẩn danh")), UiKit.token(stake)])
		vote["settled"] = true
		vote["correct"] = correct
		if rank != null and is_local and not bool(vote.get("rank_recorded", false)):
			var vote_deadline := int(vote.get("deadline", 0))
			var on_time := vote_deadline <= 0 or int(vote.get("at", 0)) <= vote_deadline
			var recorded := rank.record_resolution(case_id, voter_tier, str(vote.get("verdict", "")), final_verdict, on_time, now)
			if bool(recorded.get("ok", false)):
				vote["rank_recorded"] = true


## Chia đúng 100 INK cọc chất lượng: 20% cho người tố cáo đúng, 80% cho kiểm
# duyệt viên đúng theo trọng số cấp bậc. Mọi khoản chi ra từ quỹ phạt; phần dư
# làm tròn xuống được giữ lại và ghi mã đối soát TRCN-<case_id>.
func _split_translation_penalty(case_data: Dictionary, now: int, reason_text: String) -> Dictionary:
	# Chỉ chia phần cọc THẬT SỰ đã giữ/đã vào quỹ phạt. Nếu dịch giả không đủ
	# 100 INK, phần thiếu chỉ nằm ở nghĩa vụ thu hồi: tuyệt đối không in INK để
	# chia đủ danh nghĩa 100.
	var required := _translation_deposit_required(case_data)
	var total := snappedf(minf(float(case_data.get("quality_deposit_held_ink", 0.0)), required), 0.01)
	var total_cents := int(round(total * 100.0))
	var reporter_pool := int(round(float(total_cents) * ReportCenterTypes.REPORTER_POOL_RATIO))
	var moderator_pool := total_cents - reporter_pool
	var case_id := str(case_data.get("id", ""))
	var case_title := str(case_data.get("story_title", "Bản dịch"))
	# Cọc của tài khoản bên ngoài không nằm trong quỹ phạt của ví hiện tại, nên phần chia
	# cho họ chỉ ghi sổ; gọi pay_report_center_reward sẽ rút/khấu trừ quỹ phạt sai nguồn.
	var external := bool(case_data.get("quality_deposit_external", false))
	var reporter_ids: Array = []
	for reporter in case_data.get("reporters", []):
		if typeof(reporter) != TYPE_DICTIONARY or not bool(reporter.get("valid", true)):
			continue
		var user_id := str(reporter.get("user_id", ""))
		if user_id.is_empty() or reporter_ids.has(user_id):
			continue
		reporter_ids.append(user_id)
		reporter["name"] = "Độc giả ẩn danh"
	var reporter_split := ReportCenterEngine.split_even(reporter_pool, reporter_ids.size())
	for user_id in reporter_ids:
		var share := float(reporter_split.get("share_ink", 0.0))
		if share <= 0.0:
			continue
		var is_local := str(user_id) == current_user_id
		if not external:
			wallet.pay_report_center_reward(share, "Chia 20%% cọc chất lượng · %s" % case_title, "Người tố cáo đúng trong %d người." % reporter_ids.size(), "translation_report_reward", case_id, is_local)
		_append_ledger("translation_report_reward", "Chia 20%% cọc chất lượng · %s" % case_title, share, case_id, "Độc giả ẩn danh · phần chia trong nhóm %d người tố cáo đúng." % reporter_ids.size())
	var entries: Array = []
	for vote in all_votes(case_data):
		if typeof(vote) != TYPE_DICTIONARY:
			continue
		if str(vote.get("verdict", "")) != ReportCenterTypes.VERDICT_VIOLATION:
			continue
		entries.append({
			"id": str(vote.get("user_id", "")),
			"anon_code": str(vote.get("anon_code", "")),
			"tier": int(vote.get("tier", 1)),
			"weight_permille": ReportCenterTypes.weight_permille(int(vote.get("tier", 1))),
			"stake_ink": float(vote.get("stake_ink", 0.0))
		})
	var mod_split := ReportCenterEngine.split_weighted(moderator_pool, entries)
	for share_row in mod_split.get("shares", []):
		if typeof(share_row) != TYPE_DICTIONARY:
			continue
		var share_ink := float(share_row.get("share_ink", 0.0))
		if share_ink <= 0.0:
			continue
		var voter_user := str(share_row.get("id", ""))
		var is_local_voter := voter_user == current_user_id
		var tier := int(share_row.get("tier", 1))
		if not external:
			wallet.pay_report_center_reward(share_ink, "Chia 80%% cọc chất lượng · %s" % case_title, "Phiếu Cấp %d đúng, trọng số %s." % [tier, ReportCenterTypes.weight_x(tier)], "translation_moderator_reward", case_id, is_local_voter)
		_append_ledger("translation_moderator_reward", "Chia 80%% cọc chất lượng · %s" % case_title, share_ink, case_id, "%s · Cấp %d · trọng số %s." % [str(share_row.get("anon_code", "ẩn danh")), tier, ReportCenterTypes.weight_x(tier)])
	var remainder := snappedf(float(reporter_split.get("remainder_ink", 0.0)) + float(mod_split.get("remainder_ink", 0.0)), 0.01)
	var recon_id := "TRCN-%s" % case_id
	if remainder > 0.0:
		_append_ledger("reconciliation_remainder", "Quỹ dư đối soát bản dịch · %s" % case_title, 0.0, case_id, "Phần dư %s INK của phép chia 20%%/80%% (làm tròn xuống) được giữ trong quỹ phạt. Mã %s." % [UiKit.token(remainder), recon_id])
	case_data["reconciliation_id"] = recon_id
	case_data["reconciliation_remainder_ink"] = remainder
	var summary := {
		"reason": reason_text,
		"total_ink": total,
		"required_ink": required,
		"unfunded_ink": snappedf(required - total, 0.01),
		"reporter_pool_ink": float(reporter_pool) / 100.0,
		"moderator_pool_ink": float(moderator_pool) / 100.0,
		"reporter_count": reporter_ids.size(),
		"moderator_count": entries.size(),
		"reporter_share_ink": float(reporter_split.get("share_ink", 0.0)),
		"remainder_ink": remainder,
		"reconciliation_id": recon_id,
		"at": now
	}
	case_data["deposit_split"] = summary
	case_data["quality_deposit_settled"] = true
	_timeline(case_data, "deposit_split", "Tịch thu %s INK cọc chất lượng và chia 20%% / 80%% theo trọng số cấp bậc (mã %s)." % [UiKit.token(total), recon_id], now)
	return summary


func _forfeit_translation_penalty(case_data: Dictionary, now: int, reason_text: String) -> Dictionary:
	if bool(case_data.get("quality_deposit_settled", false)):
		return case_data.get("deposit_split", {})
	var held := snappedf(float(case_data.get("quality_deposit_held_ink", 0.0)), 0.01)
	var case_id := str(case_data.get("id", ""))
	var case_title := str(case_data.get("story_title", "Bản dịch"))
	var story_id := str(case_data.get("story_id", ""))
	var translator_id := str(case_data.get("translator_user_id", ""))
	var translator_wallet: Variant = wallet_for_user(translator_id) if not translator_id.is_empty() else wallet
	if translator_wallet != null and not story_id.is_empty():
		translator_wallet.forfeit_translator_escrow(story_id, case_id, reason_text)
	if held > 0.0 and not bool(case_data.get("quality_deposit_external", false)):
		var result: Dictionary = wallet.forfeit_translation_deposit(held, "Tịch thu cọc chất lượng bản dịch · %s" % case_title, reason_text, case_id)
		var moved := float(result.get("amount_ink", 0.0))
		if moved > 0.0:
			_append_ledger("translation_deposit_forfeit", "Tịch thu cọc chất lượng bản dịch · %s" % case_title, 0.0, case_id, "%s · %s INK vào quỹ phạt để chia 20%%/80%%. " % [reason_text, UiKit.token(moved)])
	elif held > 0.0:
		_append_ledger("translation_deposit_forfeit", "Tịch thu cọc chất lượng bản dịch · %s" % case_title, 0.0, case_id, "%s · %s INK từ tài khoản bên ngoài (ghi sổ)." % [reason_text, UiKit.token(held)])
	return _split_translation_penalty(case_data, now, reason_text)


func _finish_translation_appeal(case_data: Dictionary, now: int) -> void:
	var outcome := review_outcome(case_data)
	var verdict := str(outcome.get("verdict", ReportCenterTypes.VERDICT_VIOLATION))
	var appeal := appeal_of(case_data)
	appeal["decided_at"] = now
	if verdict == ReportCenterTypes.VERDICT_CLEAN:
		appeal["state"] = ReportCenterTypes.APPEAL_ACCEPTED
		appeal["refunded"] = true
		appeal["settled"] = true
		case_data["appeal"] = appeal
		var refunded := _release_translation_deposit(case_data, "Hoàn cọc khiếu nại bản dịch · %s" % str(case_data.get("story_title", "")), "Khiếu nại thắng: hoàn đủ 100 INK cho dịch giả.")
		_clear_translation_breach(case_data, now)
		_settle_translation_reporters(case_data, now, false)
		_settle_translation_votes(case_data, now, ReportCenterTypes.VERDICT_CLEAN)
		case_data["stage"] = ReportCenterTypes.STAGE_DONE
		case_data["status"] = ReportCenterTypes.STATUS_TRANSLATION_CLEARED
		case_data["quality_breach_status"] = "CLEARED"
		case_data["warning_cleared"] = true
		case_data["settled_at"] = now
		case_data["final"] = {"verdict": ReportCenterTypes.VERDICT_CLEAN, "at": now, "appeal": true, "plan": outcome}
		_timeline(case_data, "appeal_won", "Khiếu nại thành công: hoàn %s INK, xóa trạng thái vi phạm, không chuyển tác giả." % UiKit.token(refunded), now)
		_push_translation_notice(case_data, str(case_data.get("translator_user_id", "")), "appeal_won", "Khiếu nại được chấp nhận: hoàn %s INK và xóa trạng thái vi phạm cho bản dịch." % UiKit.token(refunded))
		return
	appeal["state"] = ReportCenterTypes.APPEAL_REJECTED
	appeal["refunded"] = false
	appeal["settled"] = true
	case_data["appeal"] = appeal
	_forfeit_translation_penalty(case_data, now, "Khiếu nại thất bại")
	_settle_translation_reporters(case_data, now, true)
	_settle_translation_votes(case_data, now, ReportCenterTypes.VERDICT_VIOLATION)
	_timeline(case_data, "appeal_lost", "Khiếu nại thất bại: tịch thu 100 INK, chia 20%%/80%%, chuyển vụ việc về tác giả.", now)
	_push_translation_notice(case_data, str(case_data.get("translator_user_id", "")), "appeal_lost", "Khiếu nại thất bại: cọc 100 INK bị tịch thu theo kết luận và vụ việc đã chuyển cho tác giả xử lý.")
	_route_translation_to_author(case_data, now, "Khiếu nại của dịch giả thất bại")


func _clear_translation_breach(case_data: Dictionary, now: int) -> void:
	var contract := _contract_by_id(str(case_data.get("contract_id", "")))
	if contract.is_empty():
		return
	contract["quality_breach_status"] = "CLEARED"
	contract["warning_cleared_at"] = now
	contract["warning_count"] = 0
	contract["last_warning_note"] = ""
	_sync_contract_in_hubs(contract, str(case_data.get("author", "")), "Đang dịch", "CLEARED")
	if store != null and store.has_method("_save"):
		store._save()


func _contract_by_id(contract_id: String) -> Dictionary:
	if store == null or contract_id.is_empty():
		return {}
	var contracts: Variant = store.translator.get("translator_contracts", [])
	if typeof(contracts) != TYPE_ARRAY:
		return {}
	for raw in (contracts as Array):
		if typeof(raw) == TYPE_DICTIONARY and str(raw.get("id", "")) == contract_id:
			return raw
	return {}


func _sync_contract_in_hubs(contract: Dictionary, author: String, translation_status: String, breach_status: String) -> void:
	if store == null or contract.is_empty():
		return
	var application_id := str(contract.get("application_id", ""))
	var story_id := str(contract.get("story_id", ""))
	var language := MARKET.normalize_code(str(contract.get("language", "")))
	var applications: Variant = store.translator.get("hiring_applications", [])
	if typeof(applications) == TYPE_ARRAY:
		for raw_app in (applications as Array):
			if typeof(raw_app) != TYPE_DICTIONARY or str(raw_app.get("id", "")) != application_id:
				continue
			raw_app["quality_breach_status"] = breach_status
	var author_translations: Variant = store.translator.get("author_translations", [])
	if typeof(author_translations) == TYPE_ARRAY:
		for raw in (author_translations as Array):
			if typeof(raw) != TYPE_DICTIONARY or str(raw.get("application_id", "")) != application_id:
				continue
			raw["status"] = translation_status
			raw["quality_breach_status"] = breach_status
	var hubs: Variant = store.translator.get("author_translation_hubs", {})
	if typeof(hubs) == TYPE_DICTIONARY and (hubs as Dictionary).has(author):
		var hub: Dictionary = (hubs as Dictionary)[author]
		for raw_translation in hub.get("translations", []):
			if typeof(raw_translation) != TYPE_DICTIONARY:
				continue
			if str(raw_translation.get("story_id", "")) != story_id:
				continue
			if MARKET.normalize_code(str(raw_translation.get("target_language", ""))) != language:
				continue
			raw_translation["status"] = translation_status
			raw_translation["quality_breach_status"] = breach_status
			if translation_status.contains("chấm dứt"):
				raw_translation["terminated_at"] = int(Time.get_unix_time_from_system())
			break


func _terminate_translation_contract(case_data: Dictionary, note: String, now: int) -> void:
	var contract := _contract_by_id(str(case_data.get("contract_id", "")))
	var case_id := str(case_data.get("id", ""))
	var case_title := str(case_data.get("story_title", "Bản dịch"))
	if contract.is_empty():
		_timeline(case_data, "terminate_missing_contract", "Không tìm thấy hợp đồng để chấm dứt; hồ sơ dịch giả vẫn ghi nhận vi phạm.", now)
		return
	contract["status"] = "TERMINATED_QUALITY_BREACH"
	contract["terminated_at"] = now
	contract["termination_reason"] = note
	contract["terminated_by"] = "author"
	contract["terminated_case_id"] = case_id
	contract["quality_breach_status"] = "TERMINATED"
	contract["chapter_refund_policy"] = REC_TYPES.CHAPTER_REFUND_NO
	contract["chapter_refund_on_breach"] = false
	_sync_contract_in_hubs(contract, str(case_data.get("author", "")), "Tạm dừng · chấm dứt hợp đồng", "TERMINATED")
	if comic_state != null and comic_state.has_method("release_quality_contract"):
		comic_state.release_quality_contract(str(case_data.get("story_id", "")), str(case_data.get("content_language", "")), str(case_data.get("application_id", "")), note)
	var active_contracts := 0
	var contracts: Variant = store.translator.get("translator_contracts", [])
	if typeof(contracts) == TYPE_ARRAY:
		for raw in (contracts as Array):
			if typeof(raw) == TYPE_DICTIONARY and str(raw.get("status", "")) == "ACCEPTED_ACTIVE_CONTRACT":
				active_contracts += 1
	var profile: Dictionary = store.translator.get("profile", {})
	profile["has_translator_badge"] = active_contracts > 0
	store.translator["profile"] = profile
	if store.has_method("_save"):
		store._save()
	case_data["contract_status"] = "TERMINATED_QUALITY_BREACH"
	_timeline(case_data, "terminated", "Chấm dứt hợp đồng dịch trên (work_id, targetLanguage); suất dịch giả của ngôn ngữ này mở lại cho người khác. Không hoàn tiền mở chương.", now)
	_append_ledger("translation_terminate", "Chấm dứt hợp đồng bản dịch · %s" % case_title, 0.0, case_id, "Hợp đồng %s → TERMINATED_QUALITY_BREACH; giữ nguyên tiền mở khóa chương của dịch giả." % str(contract.get("id", "")))


func _apply_translation_warning(case_data: Dictionary, note: String, now: int) -> void:
	var contract := _contract_by_id(str(case_data.get("contract_id", "")))
	if contract.is_empty():
		_timeline(case_data, "remind_missing_contract", "Đã nhắc nhở dịch giả; hợp đồng không còn trong hệ thống nên chỉ lưu lịch sử.", now)
		return
	contract["warning_count"] = int(contract.get("warning_count", 0)) + 1
	contract["last_warning_at"] = now
	contract["last_warning_note"] = note
	contract["quality_breach_status"] = "RETAINED"
	_sync_contract_in_hubs(contract, str(case_data.get("author", "")), "Đang theo dõi chất lượng", "RETAINED")
	if store.has_method("_save"):
		store._save()
	case_data["warning_count"] = int(contract.get("warning_count", 1))
	case_data["last_warning_note"] = note


## Hai lựa chọn của tác giả. Nhắc nhở gửi lời nhắc ẩn danh, hoàn 100 INK và giữ
# hợp đồng; Chấm dứt tịch thu/chia 100 INK, chấm dứt quyền dịch và mở lại suất.
func author_translation_decision(case_id: String, decision: String, note: String) -> Dictionary:
	var mutation_gate := _local_mutation_gate()
	if not mutation_gate.is_empty():
		return mutation_gate
	var case_data := get_case(case_id)
	if case_data.is_empty() or not ReportCenterTypes.is_translation(case_data):
		return {"ok": false, "message": "Không tìm thấy vụ việc bản dịch này."}
	if not is_author_of(case_data):
		return {"ok": false, "message": "Chỉ tác giả sở hữu tác phẩm mới quyết định vụ việc này."}
	if case_stage(case_data) != ReportCenterTypes.STAGE_AUTHOR_REVIEW:
		return {"ok": false, "message": "Vụ việc chưa được chuyển về mục Dịch thuật / Sáng tác để xử lý."}
	if decision != "remind" and decision != "terminate":
		return {"ok": false, "message": "Chọn Nhắc nhở hoặc Chấm dứt hợp đồng."}
	var review: Dictionary = case_data.get("author_review", {})
	if not str(review.get("decision", "")).is_empty():
		return {"ok": false, "message": "Vụ việc này đã được tác giả quyết định."}
	var now := _now()
	var clean_note := note.strip_edges()
	if clean_note.length() < 8:
		clean_note = "Lời nhắc ẩn danh về chất lượng bản dịch." if decision == "remind" else "Chấm dứt hợp đồng do vi phạm chất lượng bản dịch."
	review["decision"] = decision
	review["decided_at"] = now
	review["note"] = clean_note
	case_data["author_review"] = review
	case_data["author_decision"] = decision
	case_data["decision_note"] = clean_note
	case_data["decided_at"] = now
	var case_title := str(case_data.get("story_title", "Bản dịch"))
	var translator_name := str(case_data.get("translator", "Dịch giả"))
	var message := ""
	if decision == "remind":
		var refunded := _release_translation_deposit(case_data, "Hoàn cọc chất lượng bản dịch · %s" % case_title, "Tác giả chọn Nhắc nhở: giữ hợp đồng, hoàn phần cọc chất lượng còn giữ cho dịch giả.")
		_settle_translation_reporters(case_data, now, true)
		_settle_translation_votes(case_data, now, ReportCenterTypes.VERDICT_VIOLATION)
		_apply_translation_warning(case_data, clean_note, now)
		case_data["quality_breach_status"] = "WARNED"
		case_data["stage"] = ReportCenterTypes.STAGE_DONE
		case_data["status"] = ReportCenterTypes.STATUS_TRANSLATION_REMINDED
		case_data["contract_status"] = "ACCEPTED_ACTIVE_CONTRACT"
		var reminder := clean_note
		_timeline(case_data, "author_remind", "Tác giả gửi lời nhắc ẩn danh tới dịch giả; hợp đồng được giữ nguyên và hoàn %s INK cọc." % UiKit.token(refunded), now)
		_append_ledger("translation_remind", "Tác giả nhắc nhở dịch giả · %s" % case_title, 0.0, case_id, "Giữ hợp đồng; hoàn %s INK; lưu lịch sử ở mục Dịch thuật / Sáng tác." % UiKit.token(refunded))
		_push_translation_notice(case_data, str(case_data.get("translator_user_id", "")), "remind", "Lời nhắc ẩn danh về chất lượng bản dịch: %s Hợp đồng được giữ nguyên và %s INK cọc đã hoàn." % [reminder, UiKit.token(refunded)], true)
		if refunded > 0.0:
			message = "Đã gửi lời nhắc ẩn danh tới %s, hoàn %s INK và giữ hợp đồng." % [translator_name, UiKit.token(refunded)]
		else:
			message = "Đã gửi lời nhắc ẩn danh tới %s và giữ hợp đồng; cọc chất lượng đã tất toán trước đó." % translator_name
	else:
		var split := _forfeit_translation_penalty(case_data, now, "Tác giả chấm dứt hợp đồng")
		_settle_translation_reporters(case_data, now, true)
		_settle_translation_votes(case_data, now, ReportCenterTypes.VERDICT_VIOLATION)
		_terminate_translation_contract(case_data, clean_note, now)
		case_data["quality_breach_status"] = "TERMINATED"
		case_data["stage"] = ReportCenterTypes.STAGE_DONE
		case_data["status"] = ReportCenterTypes.STATUS_TRANSLATION_TERMINATED
		case_data["settled_at"] = now
		_push_translation_notice(case_data, str(case_data.get("translator_user_id", "")), "terminated", "Hợp đồng dịch đã chấm dứt sau kết luận vi phạm chất lượng. Suất dịch đã mở lại cho dịch giả khác; tiền mở khóa chương trước đó được giữ nguyên, không thu hồi.")
		message = "Đã chấm dứt hợp đồng của %s trên %s · %s. Đã tịch thu và chia %s INK; suất dịch mở lại; không hoàn tiền mở chương." % [translator_name, case_title, str(case_data.get("language_name", "")), UiKit.token(float(split.get("total_ink", 0.0)))]
	case_data["final"] = {
		"verdict": ReportCenterTypes.VERDICT_VIOLATION,
		"at": now,
		"author_decision": decision,
		"note": clean_note,
		"deposit_split": case_data.get("deposit_split", {})
	}
	case_data["resolution"] = case_data["final"]
	_save()
	changed.emit()
	return {"ok": true, "message": message, "case": case_data}


## Vụ việc đang chờ tác giả xử lý, chỉ hiện sau khi hội đồng kết luận vi phạm và
# dịch giả chấp nhận/quá hạn hoặc khiếu nại thất bại.
func author_translation_cases(author_name: String = "") -> Array:
	var out: Array = []
	for case_data in cases:
		if typeof(case_data) != TYPE_DICTIONARY or not ReportCenterTypes.is_translation(case_data):
			continue
		if not author_name.is_empty() and str(case_data.get("author", "")) != author_name:
			if str(case_data.get("author_user_id", "")) != current_user_id:
				continue
		if str(case_data.get("author", "")) == "":
			continue
		if case_stage(case_data) != ReportCenterTypes.STAGE_AUTHOR_REVIEW:
			continue
		out.append(case_data)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("author_routed_at", 0)) > int(b.get("author_routed_at", 0))
	)
	return out


## Lịch sử đầy đủ các vụ bản dịch đã từng về tác giả (kể cả đã quyết định).
func author_translation_history(author_name: String = "") -> Array:
	var out: Array = []
	for case_data in cases:
		if typeof(case_data) != TYPE_DICTIONARY or not ReportCenterTypes.is_translation(case_data):
			continue
		if int(case_data.get("author_routed_at", 0)) <= 0:
			continue
		if not author_name.is_empty() and str(case_data.get("author", "")) != author_name:
			if str(case_data.get("author_user_id", "")) != current_user_id:
				continue
		out.append(case_data)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("author_routed_at", 0)) > int(b.get("author_routed_at", 0))
	)
	return out


func _translation_legacy_status(case_data: Dictionary) -> String:
	if int(case_data.get("author_routed_at", 0)) <= 0:
		return ""
	if case_stage(case_data) == ReportCenterTypes.STAGE_AUTHOR_REVIEW:
		return REC_TYPES.QUALITY_PENDING
	match str(case_data.get("author_decision", "")):
		"remind":
			return REC_TYPES.QUALITY_RETAINED
		"terminate":
			return REC_TYPES.QUALITY_TERMINATED
	return REC_TYPES.QUALITY_PENDING


## Dạng dữ liệu tương thích cho các màn hình Dịch thuật hiện có: cùng khóa mà
# RecruitmentFlow dùng (language/status/chapter_index/note/timeline...), nhưng
# nguồn sự thật vẫn là vụ việc trong Trung tâm tố cáo.
func translation_quality_rows(author_name: String = "") -> Array:
	var out: Array = []
	for case_data in author_translation_history(author_name):
		out.append({
			"id": str(case_data.get("id", "")),
			"case_id": str(case_data.get("id", "")),
			"contract_id": str(case_data.get("contract_id", "")),
			"application_id": str(case_data.get("application_id", "")),
			"story_id": str(case_data.get("story_id", "")),
			"story_title": str(case_data.get("story_title", "")),
			"author": str(case_data.get("author", "")),
			"translator": str(case_data.get("translator", "")),
			"translator_user_id": str(case_data.get("translator_user_id", "")),
			"language": str(case_data.get("content_language", "")),
			"language_name": str(case_data.get("language_name", "")),
			"work_format": str(case_data.get("work_format", "")),
			"chapter_index": int(case_data.get("chapter_index", 0)),
			"note": str(case_data.get("note", "")),
			"reporter": "Độc giả ẩn danh",
			"reported_at": int(case_data.get("window_started_at", 0)),
			"reported_label": _date_text(int(case_data.get("window_started_at", 0))),
			"status": _translation_legacy_status(case_data),
			"decision_note": str(case_data.get("decision_note", "")),
			"decided_at": int(case_data.get("decided_at", 0)),
			"timeline": translation_timeline_text(case_data, 10),
			"stage": case_stage(case_data),
			"stage_label": ReportCenterTypes.stage_label(case_stage(case_data)),
			"reporters_count": reporter_count(case_data, true),
			"vote_count": l1_votes(case_data).size(),
			"deposit_ink": float(case_data.get("quality_deposit_held_ink", 0.0)),
			"deposit_split": case_data.get("deposit_split", {}),
			"author_buttons": ["remind", "terminate"],
			"can_decide": case_stage(case_data) == ReportCenterTypes.STAGE_AUTHOR_REVIEW,
			"chapter_refund_ink": 0.0,
			"reader_refunded": false,
			"no_refund": true,
			"chapter_refund_policy": REC_TYPES.CHAPTER_REFUND_NO
		})
	return out


# ---------------------------------------------------------------- gửi tố cáo

func _normalize_evidence_text(text: String) -> String:
	var normalized := text.strip_edges().to_lower()
	normalized = normalized.replace("\r", " ").replace("\n", " ").replace("\t", " ")
	while normalized.contains("  "):
		normalized = normalized.replace("  ", " ")
	return normalized


func _neutral_reopen_block_reason(story_id: String, language: String, evidence: String, translation: bool) -> String:
	var normalized_evidence := _normalize_evidence_text(evidence)
	for raw_case in cases:
		if typeof(raw_case) != TYPE_DICTIONARY:
			continue
		var case_data: Dictionary = raw_case
		if str(case_data.get("story_id", "")) != story_id:
			continue
		if ReportCenterTypes.is_translation(case_data) != translation:
			continue
		if translation and MARKET.normalize_code(str(case_data.get("content_language", case_data.get("language", "")))) != MARKET.normalize_code(language):
			continue
		if str(case_data.get("status", "")) != ReportCenterTypes.STATUS_INCONCLUSIVE:
			continue
		var reopen_after := int(case_data.get("reopen_after", 0))
		if reopen_after > _now():
			return "Vụ trước kết thúc trung lập; chỉ được gửi lại sau %s với bằng chứng mới." % _date_text(reopen_after)
		for reporter in case_data.get("reporters", []):
			if typeof(reporter) != TYPE_DICTIONARY:
				continue
			var old_evidence := _normalize_evidence_text(str(reporter.get("evidence", "")))
			if not normalized_evidence.is_empty() and normalized_evidence == old_evidence:
				return "Bằng chứng trùng văn bản với vụ trung lập trước. Hãy cung cấp bằng chứng mới; kiểm tra tự động chỉ phát hiện trùng sau chuẩn hóa chữ hoa/thường và khoảng trắng."
	return ""


## Lỗi chặn gửi tố cáo theo từng tài khoản và từng tác phẩm.
## - Đang có một lượt tố cáo còn giữ cọc: chặn.
## - Lượt trước đã được hoàn cọc về ví: cho phép gửi lại (vụ mới, cọc 20 INK mới).
## - Vụ chốt Không vi phạm chỉ cho gửi lại sau khi mọi khoản chia đã quyết toán.
## - Vụ vi phạm bị tịch thu cọc vẫn chặn gửi lại.
## Số người tố cáo một tác phẩm là KHÔNG giới hạn: đủ 5 người thì vụ vào Trung tâm
## tố cáo, người thứ 6 trở đi vẫn gửi được và được ghép vào chính vụ đang xét.
func report_block_reason(story_id: String, _reason: String, user_id: String = "", evidence: String = "") -> String:
	var target := current_user_id if user_id.is_empty() else user_id
	if story_id.is_empty() or target.is_empty():
		return ""
	var neutral_block := _neutral_reopen_block_reason(story_id, "", evidence, false)
	if not neutral_block.is_empty():
		return neutral_block
	var latest_entry: Dictionary = {}
	var latest_case: Dictionary = {}
	var latest_at := -1
	var latest_clean_settled := false
	var open_case: Dictionary = {}
	for raw_case in cases:
		if typeof(raw_case) != TYPE_DICTIONARY:
			continue
		var case_data: Dictionary = raw_case
		if str(case_data.get("story_id", "")) != story_id:
			continue
		if ReportCenterTypes.is_translation(case_data):
			continue
		var resolved := ReportCenterTypes.is_resolved(case_data)
		if not resolved and _user_has_case_vote(case_data, target):
			return "Bạn đã bỏ phiếu trong vụ tố cáo tác phẩm này nên không thể gửi thêm tố cáo."
		if resolved and int(case_data.get("reopen_after", 0)) > _now():
			return "Vụ tố cáo tác phẩm này bị treo vì không đủ hội đồng kết luận; bạn có thể tố cáo lại sau %s." % _date_text(int(case_data.get("reopen_after", 0)))
		if not resolved and open_case.is_empty():
			open_case = case_data
		var entry := _reporter_entry(case_data, target)
		if entry.is_empty():
			continue
		var at := int(entry.get("at", 0))
		if at >= latest_at:
			latest_at = at
			latest_entry = entry
			latest_case = case_data
			latest_clean_settled = (
				resolved
				and str(case_data.get("status", "")) == ReportCenterTypes.STATUS_CLEAN
				and bool(entry.get("settled", false))
				and str(case_data.get("settlement_status", "settled")) == "settled"
				and float(case_data.get("reconciliation_pending_ink", 0.0)) <= 0.005
			)
		if not resolved and not bool(entry.get("settled", false)):
			if not bool(entry.get("locked", true)):
				return "Đơn của bạn đang chờ trong hàng đợi 'chờ mở Trung tâm tố cáo' của tác phẩm này; chưa thu cọc 20 INK. Mỗi tài khoản chỉ có một suất chờ."
			return "Bạn đang có một lượt tố cáo cho tác phẩm này; cọc %s INK vẫn đang được giữ. Chỉ có thể tố cáo lại sau khi vụ việc kết thúc và cọc được hoàn về ví." % UiKit.token(float(entry.get("deposit_ink", ReportCenterTypes.REPORT_DEPOSIT_INK)))
	if not latest_entry.is_empty() and not latest_clean_settled:
		if (
			str(latest_case.get("status", "")) == ReportCenterTypes.STATUS_CLEAN
			and str(latest_case.get("settlement_status", "")) == "pending_reconciliation"
		):
			return "Vụ trước đã chốt không vi phạm nhưng quyết toán chia cọc/đối soát chưa hoàn tất; bạn có thể tố cáo lại sau khi hệ thống xử lý xong."
		var refunded := bool(latest_entry.get("refunded", false)) or bool(latest_entry.get("wallet_refunded", false))
		if not refunded:
			var pending := bool(latest_entry.get("refund_pending", false)) or float(latest_entry.get("refund_pending_ink", 0.0)) > 0.005
			if pending:
				return "Cọc tố cáo trước của bạn chưa được hoàn về ví; vui lòng chờ hệ thống hoàn cọc rồi gửi lại."
			return "Lượt tố cáo trước của bạn cho tác phẩm này đã bị tịch thu cọc nên không thể gửi lại."
	if not open_case.is_empty() and case_stage(open_case) == ReportCenterTypes.STAGE_COLLECT:
		var deadline := case_window_deadline(open_case)
		if deadline > 0 and _now() >= deadline:
			if reporter_count(open_case, true) >= ReportCenterTypes.REPORT_THRESHOLD:
				return "Cửa sổ gom 30 ngày của vụ này đã đóng và vụ việc đã đủ ngưỡng 5 người tố cáo nên chuyển sang kiểm duyệt; không nhận thêm tố cáo cho vụ này."
			return "Cửa sổ gom 30 ngày của vụ này đã đóng; cọc 20 INK của người gửi trước đã được hoàn."
	return ""


func submit_report(story: Dictionary, reason: String, evidence: String, chapters: String, scope: String, user_name: String = "Độc giả", source: String = "", content_language: String = "", custom_reason: String = "") -> Dictionary:
	var mutation_gate := _local_mutation_gate()
	if not mutation_gate.is_empty():
		return mutation_gate
	if store == null or wallet == null or story.is_empty():
		return {"ok": false, "message": "Không tìm thấy truyện để gửi tố cáo."}
	var story_id := str(story.get("id", "")).strip_edges()
	var canonical_work := _work_payload(story_id)
	if canonical_work.is_empty():
		return {"ok": false, "message": "Không tìm thấy tác phẩm trong hệ thống để xác minh định dạng."}
	var work_format := _work_format(story_id)
	if work_format != "NOVEL" and work_format != "COMIC":
		return {"ok": false, "message": "Chỉ tố cáo tác phẩm NOVEL hoặc COMIC 100% chữ/tranh."}
	if work_has_audio(story_id):
		return {"ok": false, "message": "Tác phẩm có thành phần âm thanh nên không thuộc luồng tố cáo 100% chữ/tranh."}
	story = canonical_work
	var reason_code := StoryOriginEngine.normalize_reason(reason)
	if reason_code.is_empty():
		return {"ok": false, "message": "Chọn nhóm lỗi hợp lệ."}
	var story_origin := StoryOriginEngine.origin_of_story(story)
	if not StoryOriginEngine.reason_allowed(story_origin, reason_code):
		return {"ok": false, "message": StoryOriginEngine.blocked_reason_text(story_origin, reason_code)}
	var clean_custom := custom_reason.strip_edges()
	if reason_code == StoryOriginEngine.REASON_OTHER and clean_custom.length() < 8:
		return {"ok": false, "message": "Nhập lý do tố cáo tự chọn ít nhất 8 ký tự để hội đồng đối chiếu."}
	var reason_label := StoryOriginEngine.reason_filter_label(reason_code)
	var clean_evidence := evidence.strip_edges()
	if clean_evidence.length() < 12:
		return {"ok": false, "message": "Bằng chứng cần ít nhất 12 ký tự để hội đồng đối chiếu."}
	if reason_code == StoryOriginEngine.REASON_FAKE_SOURCE and clean_evidence.length() < 30:
		return {"ok": false, "message": "Tố cáo khai man nguồn cần bằng chứng cụ thể (ít nhất 30 ký tự) để đối chiếu chủ sở hữu Web2."}
	var clean_chapters := chapters.strip_edges()
	if scope == "chapter" and clean_chapters.is_empty():
		return {"ok": false, "message": "Chọn chương cụ thể cần tố cáo."}
	var reentry_block := report_block_reason(story_id, reason_code, current_user_id, clean_evidence)
	if not reentry_block.is_empty():
		return {"ok": false, "message": reentry_block}
	sweep_pending_centers(_now())
	var case_data := _find_open_case(story_id, reason_code)
	if not case_data.is_empty() and str(case_data.get("content_language", "")).is_empty():
		case_data["content_language"] = _content_language_for(story, content_language)
	# Cổng ngôn ngữ: Trung tâm tố cáo chưa mở (< 20 kiểm duyệt viên đạt chứng chỉ
	# đơn ngữ ACTIVE) thì đơn vào hàng chờ "treo đơn", KHÔNG thu cọc 20 INK.
	var gate_language := _content_language_for(story, content_language)
	if (case_data.is_empty() or case_stage(case_data) == ReportCenterTypes.STAGE_PENDING) and not is_report_center_open(gate_language):
		return _submit_pending_report(story, case_data, reason_code, clean_evidence, clean_chapters, scope, source, gate_language, clean_custom)
	var deposit := ReportCenterTypes.REPORT_DEPOSIT_INK
	if wallet_available() < deposit - 0.000001:
		return {"ok": false, "message": "Cần %s INK để đặt cọc tố cáo; số dư khả dụng không đủ. Hãy nạp thêm INK vào ví." % UiKit.token(deposit)}
	if case_data.is_empty():
		case_data = _new_case(story, reason_code, clean_evidence, clean_chapters, scope, source, content_language, clean_custom)
		cases.push_front(case_data)
	var case_id := str(case_data.get("id", ""))
	var lock: Dictionary = wallet.lock_report_deposit(deposit, "Cọc tố cáo · %s" % str(story.get("title", "Tác phẩm")), "Cọc 20 INK · cửa sổ gom 30 ngày, ngưỡng 5 độc giả.", case_id)
	if not bool(lock.get("ok", false)):
		return lock
	if typeof(case_data.get("reporters", null)) != TYPE_ARRAY:
		case_data["reporters"] = []
	case_data["reporters"].append({
		"user_id": current_user_id,
		"name": "Độc giả ẩn danh",
		"reason_code": reason_code,
		"reason_text": clean_custom,
		"evidence": clean_evidence,
		"chapters": clean_chapters,
		"scope": scope,
		"content_language": _content_language_for(story, content_language),
		"valid": true,
		"deposit_ink": deposit,
		"locked": true,
		"settled": false,
		"refunded": false,
		"at": _now()
	})
	store.report(story_id, reason_label, {
		"deposit_leaf": deposit,
		"evidence": clean_evidence,
		"chapter_numbers": clean_chapters,
		"scope": scope,
		"report_center_case_id": case_id,
		"reason_code": reason_code,
		"reason_label": StoryOriginEngine.reason_label(reason_code),
		"status": "Đang gom tố cáo 30 ngày",
		"reporter_user_id": current_user_id,
		"anonymous": true
	})
	_append_ledger("report_deposit", "Khóa cọc tố cáo · %s" % str(story.get("title", "")), 0.0, case_id, "Đã khóa %s INK." % UiKit.token(deposit))
	_settle_collection_window(case_data, _now())
	_save()
	changed.emit()
	var count := reporter_count(case_data, true)
	if case_stage(case_data) != ReportCenterTypes.STAGE_COLLECT:
		return {"ok": true, "message": "Đã gửi tố cáo · vụ việc đang được kiểm duyệt (%s) · hiện %d người tố cáo · cọc %s INK đang giữ." % [ReportCenterTypes.stage_label(case_stage(case_data)), count, UiKit.token(deposit)], "case": case_data}
	if count >= ReportCenterTypes.REPORT_THRESHOLD:
		return {"ok": true, "message": "Đã đạt ngưỡng %d/%d độc giả · vụ việc vẫn nhận tố cáo đến hết cửa sổ 30 ngày rồi mới chuyển kiểm duyệt. Cọc %s INK đang giữ." % [count, ReportCenterTypes.REPORT_THRESHOLD, UiKit.token(deposit)], "case": case_data}
	return {"ok": true, "message": "Đã gửi tố cáo · %d/%d độc giả · cọc %s INK đang giữ trong hạn 30 ngày." % [count, ReportCenterTypes.REPORT_THRESHOLD, UiKit.token(deposit)], "case": case_data}


# ---------------------------------------------------------------- hàng chờ treo đơn

## Đơn tố cáo khi Trung tâm ngôn ngữ chưa mở: ghi nhận "chờ mở trung tâm", không
# thu cọc, tác phẩm vẫn hiển thị bình thường. sweep_pending_centers() sẽ mở cọc
# và cửa sổ gom khi ngôn ngữ đạt ngưỡng 20 kiểm duyệt viên.
func _submit_pending_report(story: Dictionary, case_data: Dictionary, reason_code: String, evidence: String, chapters: String, scope: String, source: String, language: String, custom_reason: String = "") -> Dictionary:
	var pending_case := case_data
	if pending_case.is_empty():
		pending_case = _new_case(story, reason_code, evidence, chapters, scope, source, language, custom_reason)
		pending_case["stage"] = ReportCenterTypes.STAGE_PENDING
		pending_case["status"] = ReportCenterTypes.STATUS_PENDING_CENTER
		pending_case["window_started_at"] = 0
		pending_case["window_deadline"] = 0
		cases.push_front(pending_case)
	_append_pending_reporter(pending_case, reason_code, evidence, chapters, scope, language, custom_reason)
	_save()
	changed.emit()
	return {
		"ok": true,
		"pending": true,
		"message": "%s Đơn tố cáo của bạn đã được ghi nhận ở trạng thái 'chờ mở Trung tâm'; cọc %s INK chỉ bị giữ khi Trung tâm mở." % [report_center_gate_notice(language), UiKit.token(ReportCenterTypes.REPORT_DEPOSIT_INK)],
		"case": pending_case
	}


func _append_pending_reporter(case_data: Dictionary, reason_code: String, evidence: String, chapters: String, scope: String, language: String, reason_text: String = "") -> void:
	if typeof(case_data.get("reporters", null)) != TYPE_ARRAY:
		case_data["reporters"] = []
	case_data["reporters"].append({
		"user_id": current_user_id,
		"name": "Độc giả ẩn danh",
		"reason_code": reason_code,
		"reason_text": reason_text,
		"evidence": evidence,
		"chapters": chapters,
		"scope": scope,
		"content_language": language,
		"valid": true,
		"deposit_ink": ReportCenterTypes.REPORT_DEPOSIT_INK,
		"locked": false,
		"deposit_pending": true,
		"settled": false,
		"refunded": false,
		"at": _now()
	})
	_timeline(case_data, "report_queued", "Đơn tố cáo ẩn danh vào hàng chờ 'chờ mở Trung tâm tố cáo' (%s): chưa thu cọc %s INK." % [language.to_upper(), UiKit.token(ReportCenterTypes.REPORT_DEPOSIT_INK)], _now())


## Quét kích hoạt: mọi vụ "chờ mở trung tâm" thuộc ngôn ngữ đã đạt ngưỡng 20 kiểm
# duyệt viên chuyển sang gom tố cáo 30 ngày và bắt đầu thu cọc 20 INK cho từng
# suất trong hàng; ai thiếu dư được hạn nạp thêm PENDING_TOPUP_DAYS.
func sweep_pending_centers(now: int = 0, notify: bool = true) -> int:
	if not local_mutations_enabled:
		return 0
	var current := _now() if now <= 0 else now
	var changes := 0
	for raw_case in cases:
		if typeof(raw_case) != TYPE_DICTIONARY:
			continue
		var case_data: Dictionary = raw_case
		if case_stage(case_data) != ReportCenterTypes.STAGE_PENDING:
			continue
		if not is_report_center_open(case_language(case_data)):
			continue
		_activate_pending_case(case_data, current)
		changes += 1
	if changes > 0:
		_save()
		if notify:
			changed.emit()
	return changes


func _activate_pending_case(case_data: Dictionary, now: int) -> void:
	var language := case_language(case_data)
	var case_id := str(case_data.get("id", ""))
	case_data["stage"] = ReportCenterTypes.STAGE_COLLECT
	case_data["status"] = ReportCenterTypes.STATUS_COLLECTING
	case_data["window_started_at"] = now
	case_data["window_deadline"] = ReportCenterEngine.window_deadline(now)
	case_data["center_opened_at"] = now
	_timeline(case_data, "center_opened", "Trung tâm tố cáo %s đạt ngưỡng %d kiểm duyệt viên ACTIVE: vụ vào cửa sổ gom 30 ngày, bắt đầu thu cọc %s INK." % [language.to_upper(), ReportCenterTypes.REPORT_CENTER_MIN_MODERATORS, UiKit.token(ReportCenterTypes.REPORT_DEPOSIT_INK)], now)
	_append_ledger("center_open", "Mở trung tâm tố cáo · %s" % str(case_data.get("story_title", "")), 0.0, case_id, "Ngôn ngữ %s đạt %d kiểm duyệt viên ACTIVE." % [language.to_upper(), active_moderator_count(language)])
	for raw_reporter in case_data.get("reporters", []):
		if typeof(raw_reporter) != TYPE_DICTIONARY:
			continue
		var reporter: Dictionary = raw_reporter
		if bool(reporter.get("locked", false)) or bool(reporter.get("settled", false)):
			continue
		if not bool(reporter.get("deposit_pending", false)):
			reporter["locked"] = true
			continue
		_hold_pending_reporter_deposit(case_data, reporter, now)
	if store != null and store.has_method("report") and not ReportCenterTypes.is_translation(case_data):
		store.report(str(case_data.get("story_id", "")), str(case_data.get("reason", "")), {
			"deposit_leaf": ReportCenterTypes.REPORT_DEPOSIT_INK,
			"evidence": str(case_data.get("evidence", "")),
			"chapter_numbers": str(case_data.get("chapters", "")),
			"scope": str(case_data.get("scope", "story")),
			"report_center_case_id": case_id,
			"reason_code": str(case_data.get("reason_code", "")),
			"reason_label": StoryOriginEngine.reason_label(str(case_data.get("reason_code", ""))),
			"status": "Đang gom tố cáo 30 ngày",
			"anonymous": true
		})


func _hold_pending_reporter_deposit(case_data: Dictionary, reporter: Dictionary, now: int) -> void:
	var deposit := snappedf(float(reporter.get("deposit_ink", ReportCenterTypes.REPORT_DEPOSIT_INK)), 0.01)
	var user_id := str(reporter.get("user_id", ""))
	var target_wallet: Variant = wallet if user_id == current_user_id else wallet_for_user(user_id)
	var lock_ok := false
	if target_wallet != null and target_wallet.has_method("lock_report_deposit"):
		var lock: Dictionary = target_wallet.lock_report_deposit(deposit, "Cọc tố cáo · %s" % str(case_data.get("story_title", "Tác phẩm")), "Thu cọc khi Trung tâm tố cáo mở cửa.", str(case_data.get("id", "")))
		lock_ok = bool(lock.get("ok", false))
	if lock_ok:
		reporter["locked"] = true
		reporter["deposit_pending"] = false
		reporter.erase("topup_due_at")
		return
	reporter["topup_due_at"] = now + ReportCenterTypes.PENDING_TOPUP_DAYS * 86400
	_timeline(case_data, "deposit_topup", "Người tố cáo còn thiếu %s INK cọc: được nạp thêm đến %s, quá hạn thì suất tố cáo bị loại." % [UiKit.token(deposit), _date_text(int(reporter["topup_due_at"]))], now)


## Tố cáo bản dịch khi Trung tâm của ngôn ngữ đích chưa mở: ghi nhận "chờ mở
# Trung tâm", không thu cọc 20 INK; hồ sơ chất lượng vẫn ẩn danh tuyệt đối.
func _submit_pending_translation_report(case_data: Dictionary, work: Dictionary, target: Dictionary, code: String, note: String, chapter_index: int, source: String, custom_reason: String = "") -> Dictionary:
	var pending_case := case_data
	if pending_case.is_empty():
		pending_case = _new_translation_case(work, target, note, chapter_index, source, "Độc giả", custom_reason)
		pending_case["stage"] = ReportCenterTypes.STAGE_PENDING
		pending_case["status"] = ReportCenterTypes.STATUS_PENDING_CENTER
		pending_case["window_started_at"] = 0
		pending_case["window_deadline"] = 0
		cases.push_front(pending_case)
	var pending_reason_code := "translation_quality" if custom_reason.is_empty() else "translation_other"
	_append_pending_reporter(pending_case, pending_reason_code, note, "Chương %d" % maxi(1, chapter_index), "translation", code, custom_reason)
	_save()
	changed.emit()
	return {
		"ok": true,
		"pending": true,
		"message": "%s Tố cáo bản dịch của bạn đã được ghi nhận ở trạng thái 'chờ mở Trung tâm'; cọc %s INK chỉ bị giữ khi Trung tâm mở." % [report_center_gate_notice(code), UiKit.token(ReportCenterTypes.REPORT_DEPOSIT_INK)],
		"case": pending_case
	}


## Hết hạn nạp thêm 14 ngày mà vẫn chưa khóa được cọc: loại suất tố cáo khỏi ngưỡng.
func _expire_pending_topups(case_data: Dictionary, now: int) -> int:
	var changes := 0
	for raw_reporter in case_data.get("reporters", []):
		if typeof(raw_reporter) != TYPE_DICTIONARY:
			continue
		var reporter: Dictionary = raw_reporter
		if not bool(reporter.get("deposit_pending", false)) or bool(reporter.get("locked", false)):
			continue
		var due := int(reporter.get("topup_due_at", 0))
		if due <= 0 or now < due:
			continue
		var target_wallet: Variant = wallet if str(reporter.get("user_id", "")) == current_user_id else wallet_for_user(str(reporter.get("user_id", "")))
		var deposit := snappedf(float(reporter.get("deposit_ink", ReportCenterTypes.REPORT_DEPOSIT_INK)), 0.01)
		var lock_ok := false
		if target_wallet != null and target_wallet.has_method("lock_report_deposit"):
			var lock: Dictionary = target_wallet.lock_report_deposit(deposit, "Cọc tố cáo · %s" % str(case_data.get("story_title", "Tác phẩm")), "Thu cọc bổ sung sau hạn nạp.", str(case_data.get("id", "")))
			lock_ok = bool(lock.get("ok", false))
		if lock_ok:
			reporter["locked"] = true
			reporter["deposit_pending"] = false
			reporter.erase("topup_due_at")
			changes += 1
			continue
		reporter["valid"] = false
		reporter["deposit_pending"] = false
		reporter["cancelled"] = true
		reporter.erase("topup_due_at")
		_timeline(case_data, "deposit_cancelled", "Quá hạn nạp cọc %s INK (14 ngày): suất tố cáo bị loại, vụ không tính người này vào ngưỡng." % UiKit.token(deposit), now)
		changes += 1
	return changes


# ---------------------------------------------------------------- xóa tác phẩm

## Vụ đã chốt VI PHẠM (hoặc đạt đồng thuận vi phạm) tại thời điểm tác giả xóa
# tác phẩm. Cùng cửa quyết với resolve_case; vụ còn gom tố cáo hoặc chưa đạt
# đồng thuận trả về "" và giữ luồng hoàn 100% cọc.
func violation_verdict_for_deletion(case_data: Dictionary, now: int) -> String:
	if ReportCenterTypes.is_resolved(case_data) or ReportCenterTypes.is_translation(case_data):
		return ""
	var stage := case_stage(case_data)
	if stage == ReportCenterTypes.STAGE_APPEAL:
		# Cửa sổ khiếu nại 72h chỉ mở sau khi phễu Cấp 1 đã chốt VI PHẠM.
		return ReportCenterTypes.VERDICT_VIOLATION
	if stage == ReportCenterTypes.STAGE_L1:
		if has_panel(case_data):
			# Hội đồng mù: chỉ chốt khi đủ phiếu theo ngưỡng kết luận (100% hoặc dự phòng 2/3 + 60%).
			if _panel_open_count(case_data) == 0 and _panel_meets_threshold(case_data):
				return l1_close_verdict(case_data)
			return ""
		var result := consensus(case_data)
		if bool(result.get("met", false)):
			return str(result.get("leading_verdict", ""))
		if l1_votes(case_data).size() >= ReportCenterTypes.FUNNEL_MIN_VOTES and now >= int(l1_of(case_data).get("deadline", 0)):
			return l1_close_verdict(case_data)
		return ""
	if stage == ReportCenterTypes.STAGE_REVIEW:
		if str(appeal_of(case_data).get("state", "")) == ReportCenterTypes.APPEAL_REVIEWING:
			return str(review_outcome(case_data).get("verdict", ""))
	return ""


## Tác giả xóa tác phẩm:
## - Vụ chưa chốt vi phạm: hoàn trả 100% cọc của từng người tố cáo.
## - Vụ đã chốt VI PHẠM (kể cả đang khiếu nại): đi qua _finalize(VERDICT_VIOLATION)
##   để tịch thu ký quỹ 1.000 INK + cọc khiếu nại 100 INK, chia quỹ 20% / 80%
##   và ấn định lệnh cấm đăng 10 ngày — xóa tác phẩm không xóa được án phạt.
# Chỉ chuyển tiền đã khóa thật trong ví của chính tài khoản đang đăng nhập;
# cọc của người khác được ghi hoàn vào hồ sơ vụ việc và sổ cái của họ,
# không cộng vào ví hiện tại và không in thêm INK.
func refund_reporters_for_deleted_story(story_id: String, story_title: String = "", at: int = 0) -> Dictionary:
	var mutation_gate := _local_mutation_gate()
	if not mutation_gate.is_empty():
		return mutation_gate
	var now := at if at > 0 else _now()
	var total := 0.0
	var credited := 0.0
	var reporter_count := 0
	var case_count := 0
	var appeal_refund := 0.0
	var entries: Array = []
	var violation_cases := 0
	var appeal_forfeit := 0.0
	var forfeit_escrow_ink := 0.0
	var settled_chapters := 0
	for case_data in cases:
		if typeof(case_data) != TYPE_DICTIONARY:
			continue
		if str(case_data.get("story_id", "")) != story_id:
			continue
		case_count += 1
		var case_id := str(case_data.get("id", ""))
		var title := story_title if not story_title.is_empty() else str(case_data.get("story_title", "Tác phẩm"))
		if violation_verdict_for_deletion(case_data, now) == ReportCenterTypes.VERDICT_VIOLATION:
			var pending_reporters := 0
			var pending_deposits := 0.0
			for raw_pending in case_data.get("reporters", []):
				if typeof(raw_pending) != TYPE_DICTIONARY:
					continue
				var pending: Dictionary = raw_pending
				if bool(pending.get("settled", false)) or bool(pending.get("refunded", false)):
					continue
				pending_reporters += 1
				pending_deposits = snappedf(pending_deposits + float(pending.get("deposit_ink", 0.0)), 0.01)
			var settle := _finalize(case_data, ReportCenterTypes.VERDICT_VIOLATION, now)
			case_data["story_deleted_at"] = now
			case_data["story_deleted_by_author"] = true
			violation_cases += 1
			reporter_count += pending_reporters
			total = snappedf(total + pending_deposits, 0.01)
			credited = snappedf(credited + float(settle.get("payout_ink", 0.0)), 0.01)
			var story_settlement: Dictionary = settle.get("story_settlement", {})
			forfeit_escrow_ink = snappedf(forfeit_escrow_ink + float(story_settlement.get("story_forfeit_ink", 0.0)), 0.01)
			for raw_line in settle.get("lines", []):
				if typeof(raw_line) == TYPE_DICTIONARY and str((raw_line as Dictionary).get("label", "")).begins_with("Mất cọc khiếu nại"):
					appeal_forfeit = snappedf(appeal_forfeit + absf(float((raw_line as Dictionary).get("amount_ink", 0.0))), 0.01)
			settled_chapters += int(story_settlement.get("chapters_removed", 0))
			_append_ledger("story_deleted", "Tác phẩm bị xóa · %s" % title, 0.0, case_id, "Tác giả xóa sau kết luận VI PHẠM: tịch thu ký quỹ + cọc khiếu nại, chia quỹ 20%% / 80%%, cấm đăng 10 ngày.")
			continue
		for raw in case_data.get("reporters", []):
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var reporter: Dictionary = raw
			if bool(reporter.get("settled", false)) or bool(reporter.get("refunded", false)):
				continue
			var deposit := snappedf(float(reporter.get("deposit_ink", 0.0)), 0.01)
			if deposit <= 0.0:
				continue
			var reporter_user := str(reporter.get("user_id", ""))
			var refund_result := _refund_reporter_deposit(
				reporter,
				case_id,
				"Hoàn cọc tố cáo · %s" % title,
				"Tác phẩm bị tác giả xóa: hoàn 100% cọc tố cáo.",
				now,
				"Tác phẩm bị tác giả xóa"
			)
			total = snappedf(total + deposit, 0.01)
			reporter_count += 1
			if reporter_user == current_user_id and bool(refund_result.get("wallet_refunded", false)):
				credited = snappedf(credited + float(refund_result.get("credited_ink", 0.0)), 0.01)
			entries.append({"name": "Độc giả ẩn danh", "deposit_ink": deposit})
			var paid_here := snappedf(float(refund_result.get("credited_ink", 0.0)), 0.01)
			if paid_here > 0.0:
				_append_ledger("report_refund", "Hoàn cọc tố cáo · %s" % title, paid_here, case_id, "Độc giả ẩn danh · tác phẩm đã xóa, hoàn 100%% cọc, đã cộng về ví.")
			if float(refund_result.get("pending_ink", 0.0)) > 0.0:
				_append_ledger("report_refund_pending", "Chờ hoàn cọc tố cáo · %s" % title, 0.0, case_id, "Tác phẩm đã xóa; còn %s INK chưa cộng được vào ví, sẽ tự đối soát." % UiKit.token(float(refund_result.get("pending_ink", 0.0))))
		var appeal_raw: Variant = case_data.get("appeal", {})
		if typeof(appeal_raw) == TYPE_DICTIONARY:
			var appeal: Dictionary = appeal_raw
			if bool(appeal.get("deposit_paid", false)) and not bool(appeal.get("settled", false)):
				var appeal_ink := snappedf(float(appeal.get("deposit_ink", 0.0)), 0.01)
				appeal["settled"] = true
				appeal["settled_at"] = now
				appeal["state"] = ReportCenterTypes.APPEAL_NOT_FILED
				appeal["note"] = "Tác phẩm đã bị tác giả xóa; hủy xét lại và hoàn cọc khiếu nại."
				var payer := str(appeal.get("payer_user_id", ""))
				var payer_wallet: Variant = wallet_for_user(payer)
				if appeal_ink > 0.0 and payer_wallet != null and payer_wallet.has_method("release_appeal_deposit"):
					var back: Dictionary = payer_wallet.release_appeal_deposit(appeal_ink, "Hoàn cọc khiếu nại · %s" % title, "Tác phẩm đã bị xóa nên vụ xét lại đóng lại.", case_id)
					if bool(back.get("ok", false)):
						appeal_refund = snappedf(appeal_refund + appeal_ink, 0.01)
					_append_ledger("appeal_refund", "Hoàn cọc khiếu nại · %s" % title, appeal_ink, case_id, "Tác phẩm đã xóa; hoàn 100% cọc khiếu nại.")
		var deleted_totals := case_refund_totals(case_data)
		case_data["refund_paid_ink"] = float(deleted_totals.get("refunded_ink", 0.0))
		case_data["refund_pending_ink"] = float(deleted_totals.get("pending_ink", 0.0))
		case_data["story_deleted_at"] = now
		case_data["story_deleted_by_author"] = true
		case_data["stage"] = ReportCenterTypes.STAGE_DONE
		case_data["status"] = "Tác phẩm đã xóa · đã hoàn cọc tố cáo" if float(deleted_totals.get("pending_ink", 0.0)) <= 0.005 else "Tác phẩm đã xóa · chờ hoàn cọc tố cáo"
		case_data["settled_at"] = now
		case_data["final"] = {"verdict": "", "at": now, "deleted": true}
		_append_ledger("story_deleted", "Tác phẩm bị xóa · %s" % title, 0.0, case_id, "Đóng vụ việc và hoàn 100% cọc cho người tố cáo.")
	_save()
	if case_count > 0:
		changed.emit()
	return {
		"ok": true,
		"case_count": case_count,
		"reporter_count": reporter_count,
		"refund_ink": snappedf(total, 0.01),
		"credited_ink": snappedf(credited, 0.01),
		"appeal_refund_ink": snappedf(appeal_refund, 0.01),
		"entries": entries,
		"violation_settled": violation_cases > 0,
		"violation_case_count": violation_cases,
		"forfeit_fund_ink": snappedf(forfeit_escrow_ink + appeal_forfeit, 0.01),
		"forfeit_escrow_ink": snappedf(forfeit_escrow_ink, 0.01),
		"chapters_removed": settled_chapters
	}


# ---------------------------------------------------------------- bỏ phiếu

func place_vote(case_id: String, verdict: String, note: String, stake_ink: float = ReportCenterTypes.MODERATION_STAKE_INK, user_name: String = "Độc giả") -> Dictionary:
	var mutation_gate := _local_mutation_gate()
	if not mutation_gate.is_empty():
		return mutation_gate
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if ReportCenterTypes.is_resolved(case_data):
		return {"ok": false, "message": "Vụ việc đã có kết luận cuối cùng."}
	var stage := case_stage(case_data)
	if stage != ReportCenterTypes.STAGE_L1 and stage != ReportCenterTypes.STAGE_REVIEW:
		return {"ok": false, "message": "Vụ việc chưa mở phiên bỏ phiếu."}
	if verdict != ReportCenterTypes.VERDICT_VIOLATION and verdict != ReportCenterTypes.VERDICT_CLEAN:
		return {"ok": false, "message": "Chọn kết luận: Đúng vi phạm hoặc Không vi phạm."}
	var role_gate := ReportCenterEngine.can_vote(_engine_user(case_data), case_data, all_votes(case_data))
	if not bool(role_gate.get("ok", false)):
		return {"ok": false, "message": str(role_gate.get("reason", "Không đủ điều kiện bỏ phiếu."))}
	# Người tố cáo không bao giờ được bỏ phiếu, kể cả khi thiếu chứng chỉ: báo
	# đúng lý do xung đột lợi ích thay vì lỗi điều kiện khác.
	if _has_reporter(case_data, current_user_id):
		return {"ok": false, "message": "Người tố cáo trong vụ việc không thể tự bỏ phiếu kiểm duyệt."}
	# Vụ bản dịch chặn xung đột vai trò tuyệt đối: tác giả/dịch giả (kể cả huy
	# hiệu) và chính tác giả hoặc dịch giả của bản dịch này không được bỏ phiếu.
	if ReportCenterTypes.is_translation(case_data):
		if has_author_badge() or has_translator_badge():
			return {"ok": false, "message": badge_lock_reason()}
		if is_author_of(case_data):
			return {"ok": false, "message": "Tác giả sở hữu tác phẩm không thể bỏ phiếu cho bản dịch của mình."}
		if _is_translation_translator(case_data):
			return {"ok": false, "message": "Dịch giả bị tố cáo không thể tự bỏ phiếu kiểm duyệt."}
	var finalizing_open_shift := rank != null and rank.has_open_assignment(case_id)
	# Ngôn ngữ nội dung luôn kiểm tra bằng chứng chỉ Kiểm duyệt tương ứng, kể cả khi đang chốt ca.
	if not language_allowed(case_data):
		return {"ok": false, "message": "Vụ việc không thuộc ngôn ngữ nội dung đã đạt chứng chỉ kiểm duyệt của bạn."}
	if not finalizing_open_shift:
		var lock_reason := moderation_lock_reason()
		if not lock_reason.is_empty():
			return {"ok": false, "message": lock_reason}
		if rank != null and rank.is_paused():
			return {"ok": false, "message": rank.lock_reason()}
	var tier := current_tier()
	var panel_slot := {}
	if stage == ReportCenterTypes.STAGE_L1:
		if has_panel(case_data):
			panel_slot = panel_open_slot_for(case_data, current_user_id)
			if panel_slot.is_empty() and not finalizing_open_shift:
				return {"ok": false, "message": "Vụ này do hội đồng mù được phân theo tỷ lệ cấp xử lý; bạn không có suất hội đồng đang mở."}
			if not panel_slot.is_empty():
				tier = int(panel_slot.get("tier", 1))
		elif tier != 1 and not finalizing_open_shift:
			return {"ok": false, "message": "Vòng duyệt sơ bộ chỉ dành cho kiểm duyệt Cấp 1; cấp của bạn là Cấp %d." % tier}
		else:
			tier = 1
		if _l1_ready_to_close(case_data):
			return {"ok": false, "message": "Vòng Cấp 1 đã đủ phiếu và đạt đồng thuận; vòng đóng để chuyển tác giả."}
	else:
		if not _reviewer_assigned(case_data, current_user_id):
			return {"ok": false, "message": "Bạn không nằm trong nhóm được bốc xét lại hồ sơ khiếu nại này."}
		if _has_reporter(case_data, current_user_id):
			return {"ok": false, "message": "Người tố cáo trong vụ việc không thể bỏ phiếu xét lại."}
	if _has_reporter(case_data, current_user_id):
		return {"ok": false, "message": "Người tố cáo trong vụ việc không thể tự bỏ phiếu kiểm duyệt."}
	if not my_vote_in(case_data).is_empty():
		return {"ok": false, "message": "Bạn đã bỏ phiếu cho vụ này. Mỗi tài khoản một phiếu và không thể sửa."}
	if not is_equal_approx(stake_ink, ReportCenterTypes.MODERATION_STAKE_INK):
		return {"ok": false, "message": "Cọc kiểm duyệt phải đúng 5 INK."}
	var stake := ReportCenterTypes.MODERATION_STAKE_INK
	if stake > wallet_available() + 0.000001:
		return {"ok": false, "message": "Số dư INK khả dụng không đủ cho cọc kiểm duyệt %s INK." % UiKit.token(stake)}
	var clean_note := note.strip_edges()
	if clean_note.length() < 4:
		return {"ok": false, "message": "Nhập ghi chú kiểm duyệt ngắn (ít nhất 4 ký tự)."}
	var lock: Dictionary = wallet.lock_moderation_stake(stake, "Cọc kiểm duyệt · %s" % str(case_data.get("story_title", "Tác phẩm")), "Phiếu Cấp %d: %s." % [tier, ReportCenterTypes.verdict_label(verdict)], case_id)
	if not bool(lock.get("ok", false)):
		return lock
	var round_key := "l1" if stage == ReportCenterTypes.STAGE_L1 else "review"
	var deadline := _stage_deadline(case_data)
	var vote := {
		"user_id": current_user_id,
		"name": user_name,
		"tier": tier,
		"weight_permille": ReportCenterTypes.weight_permille(tier),
		"anon_code": ModeratorRankEngine.session_code(case_id, current_user_id, tier),
		"deadline": deadline,
		"verdict": verdict,
		"note": clean_note,
		"stake_ink": stake,
		"locked": true,
		"settled": false,
		"correct": false,
		"rank_recorded": false,
		"round": round_key,
		"at": _now(),
		"simulated": false
	}
	if round_key == "l1":
		var l1 := l1_of(case_data)
		var votes: Array = l1.get("votes", [])
		votes.append(vote)
		l1["votes"] = votes
		if not panel_slot.is_empty():
			_mark_panel_slot_voted(l1, current_user_id, _now())
		case_data["l1"] = l1
	else:
		var appeal := appeal_of(case_data)
		var votes: Array = appeal.get("votes", [])
		votes.append(vote)
		appeal["votes"] = votes
		case_data["appeal"] = appeal
	_append_ledger("moderation_stake", "Khóa cọc kiểm duyệt · %s" % str(case_data.get("story_title", "")), 0.0, case_id, "Cấp %d · đã khóa %s INK." % [tier, UiKit.token(stake)])
	var now := _now()
	var resolved_message := ""
	if round_key == "l1":
		if has_panel(case_data):
			_panel_settle_if_done(case_data, now)
			if ReportCenterTypes.is_resolved(case_data):
				resolved_message = " Hội đồng mù đã đủ phiếu; kết luận đã được ghi."
		elif _l1_ready_to_close(case_data):
			_close_l1(case_data, l1_close_verdict(case_data), now)
			if ReportCenterTypes.is_resolved(case_data):
				resolved_message = " Vòng Cấp 1 đã chốt hoặc mở lượt xét độc lập."
	elif _review_ready(case_data):
		if str(appeal_of(case_data).get("review_mode", "")) == ReportCenterTypes.REVIEW_MODE_INDEPENDENT:
			_finish_independent_review(case_data, now)
			resolved_message = " Hội đồng độc lập đã hoàn tất lượt xét."
		else:
			_finalize(case_data, str(review_outcome(case_data).get("verdict", ReportCenterTypes.VERDICT_VIOLATION)), now)
			resolved_message = " Hội đồng xét lại đã chốt kết luận cuối cùng."
	_save()
	changed.emit()
	if not resolved_message.is_empty():
		return {"ok": true, "message": "Phiếu đã ghi nhận.%s" % resolved_message, "case": case_data, "resolved": true}
	return {"ok": true, "message": "Đã gửi phiếu Cấp %d · cọc %s INK đang giữ." % [tier, UiKit.token(stake)], "case": case_data}


# ---------------------------------------------------------------- khiếu nại của tác giả

func author_appeal(case_id: String, reason: String, evidence: String) -> Dictionary:
	var mutation_gate := _local_mutation_gate()
	if not mutation_gate.is_empty():
		return mutation_gate
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if case_stage(case_data) != ReportCenterTypes.STAGE_APPEAL:
		return {"ok": false, "message": "Vụ việc không ở bước chờ tác giả khiếu nại."}
	var appeal := appeal_of(case_data)
	if str(appeal.get("state", "")) != ReportCenterTypes.APPEAL_OPEN:
		return {"ok": false, "message": "Khiếu nại đã được gửi hoặc hồ sơ đã chuyển bước."}
	if _now() >= int(appeal.get("deadline", 0)):
		return {"ok": false, "message": "Đã hết hạn khiếu nại; hệ thống giữ kết luận Cấp 1."}
	if not is_author_of(case_data):
		return {"ok": false, "message": "Chỉ tác giả của tác phẩm mới có thể khiếu nại quyết định này."}
	var clean_reason := reason.strip_edges()
	var clean_evidence := evidence.strip_edges()
	if clean_reason.length() < 8:
		return {"ok": false, "message": "Nêu lý do phản biện ít nhất 8 ký tự."}
	if clean_evidence.length() < 12:
		return {"ok": false, "message": "Bổ sung bằng chứng phản biện ít nhất 12 ký tự."}
	var plan := _review_plan(case_data, false)
	if not bool(plan.get("ok", false)):
		return {"ok": false, "message": str(plan.get("message", "Chưa có kiểm duyệt viên đủ điều kiện; không khóa cọc 100 INK."))}
	var deposit := ReportCenterTypes.APPEAL_DEPOSIT_INK
	if wallet_available() < deposit - 0.000001:
		return {"ok": false, "message": "Cần %s INK để đặt cọc khiếu nại; số dư khả dụng không đủ." % UiKit.token(deposit)}
	var lock: Dictionary = wallet.lock_appeal_deposit(deposit, "Cọc khiếu nại · %s" % str(case_data.get("story_title", "Tác phẩm")), "Cọc 100 INK để mở xét duyệt lại.", case_id)
	if not bool(lock.get("ok", false)):
		return lock
	appeal["reason"] = clean_reason
	appeal["evidence"] = clean_evidence
	appeal["deposit_ink"] = deposit
	appeal["deposit_paid"] = true
	appeal["payer_user_id"] = current_user_id
	appeal["wallet_locked"] = true
	appeal["requested_at"] = _now()
	case_data["appeal"] = appeal
	_append_ledger("appeal_deposit", "Khóa cọc khiếu nại · %s" % str(case_data.get("story_title", "")), 0.0, case_id, "Đã khóa %s INK." % UiKit.token(deposit))
	if not _start_review(case_data, _now(), false, plan):
		wallet.release_appeal_deposit(deposit, "Hoàn cọc khiếu nại · %s" % str(case_data.get("story_title", "")), "Không còn kiểm duyệt viên đủ điều kiện; hoàn cọc.", case_id)
		appeal["deposit_paid"] = false
		appeal["wallet_locked"] = false
		case_data["appeal"] = appeal
		_save()
		changed.emit()
		return {"ok": false, "message": "Không còn kiểm duyệt viên đủ điều kiện; đã hoàn cọc 100 INK và không tạo phiên xét lại."}
	_save()
	changed.emit()
	var assigned: Array = appeal_of(case_data).get("reviewer_ids", [])
	return {"ok": true, "message": "Đã nhận khiếu nại · cọc 100 INK · %s (%d người xét lại)." % [ReportCenterTypes.route_label(str(appeal_of(case_data).get("route", ""))), assigned.size()], "case": case_data}


# ---------------------------------------------------------------- chốt & phân bổ

func resolve_case(case_id: String, verdict: String = "") -> Dictionary:
	var mutation_gate := _local_mutation_gate()
	if not mutation_gate.is_empty():
		return mutation_gate
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if ReportCenterTypes.is_resolved(case_data):
		return {"ok": false, "message": "Vụ việc đã được chốt trước đó."}
	if ReportCenterTypes.is_translation(case_data):
		return _resolve_translation_case(case_data, verdict)
	var stage := case_stage(case_data)
	var now := _now()
	if stage == ReportCenterTypes.STAGE_REVIEW and str(appeal_of(case_data).get("review_mode", "")) == ReportCenterTypes.REVIEW_MODE_INDEPENDENT:
		if not _review_ready(case_data):
			return {"ok": false, "message": "Lượt xét độc lập chưa đạt quorum; chờ đến hạn để kết thúc trung lập."}
		_finish_independent_review(case_data, now)
		_save()
		changed.emit()
		return {"ok": true, "message": "Đã xử lý kết quả lượt xét độc lập.", "case": case_data}
	if stage == ReportCenterTypes.STAGE_L1:
		if has_panel(case_data) and _panel_open_count(case_data) > 0:
			return {"ok": false, "message": "Hội đồng mù vẫn còn suất đang mở."}
		var enough_votes := _panel_meets_threshold(case_data) if has_panel(case_data) else valid_l1_votes(case_data).size() >= ReportCenterTypes.FUNNEL_MIN_VOTES
		var deadline_reached := now >= int(l1_of(case_data).get("deadline", 0))
		if enough_votes and (has_panel(case_data) or l1_decision(case_data) != ReportCenterTypes.VERDICT_INCONCLUSIVE or deadline_reached):
			_close_l1(case_data, l1_close_verdict(case_data), now)
			_save()
			changed.emit()
			return {"ok": true, "message": "Đã xử lý kết quả Cấp 1 theo ngưỡng 90%.", "case": case_data}
		return {"ok": false, "message": "Chưa đủ phiếu hoặc chưa tới hạn để kết luận Cấp 1."}
	if stage == ReportCenterTypes.STAGE_REVIEW:
		return _finalize(case_data, str(review_outcome(case_data).get("verdict", ReportCenterTypes.VERDICT_VIOLATION)), now)
	if stage == ReportCenterTypes.STAGE_APPEAL:
		return _finalize(case_data, ReportCenterTypes.VERDICT_VIOLATION, now)
	return {"ok": false, "message": "Vụ việc còn trong cửa sổ gom tố cáo; chưa thể chốt."}


## Chốt vụ bản dịch: chỉ có hai cửa hợp lệ là phễu Cấp 1 (kết luận kiểm duyệt)
# và vòng xét khiếu nại của dịch giả. Không nhánh nào gọi _finalize.
func _resolve_translation_case(case_data: Dictionary, _verdict: String) -> Dictionary:
	var stage := case_stage(case_data)
	var now := _now()
	if stage == ReportCenterTypes.STAGE_L1:
		if has_panel(case_data) and _panel_open_count(case_data) > 0:
			return {"ok": false, "message": "Hội đồng mù vẫn còn suất đang mở."}
		var enough_votes := _panel_meets_threshold(case_data) if has_panel(case_data) else valid_l1_votes(case_data).size() >= ReportCenterTypes.FUNNEL_MIN_VOTES
		var deadline_reached := now >= int(l1_of(case_data).get("deadline", 0))
		if not enough_votes or (not has_panel(case_data) and l1_decision(case_data) == ReportCenterTypes.VERDICT_INCONCLUSIVE and not deadline_reached):
			return {"ok": false, "message": "Chưa đủ phiếu hoặc chưa tới hạn để kết luận Cấp 1."}
		var final_verdict := l1_close_verdict(case_data)
		_close_l1(case_data, final_verdict, now)
		_save()
		changed.emit()
		return {"ok": true, "message": "Đã xử lý phễu kiểm duyệt bản dịch: %s." % ReportCenterTypes.verdict_label(final_verdict), "case": case_data}
	if stage == ReportCenterTypes.STAGE_REVIEW:
		if str(appeal_of(case_data).get("review_mode", "")) == ReportCenterTypes.REVIEW_MODE_INDEPENDENT:
			if not _review_ready(case_data):
				return {"ok": false, "message": "Lượt xét độc lập chưa đạt quorum; chờ đến hạn để kết thúc trung lập."}
			_finish_independent_review(case_data, now)
			_save()
			changed.emit()
			return {"ok": true, "message": "Đã xử lý kết quả lượt xét độc lập bản dịch.", "case": case_data}
		_finish_translation_appeal(case_data, now)
		_save()
		changed.emit()
		return {"ok": true, "message": "Đã chốt vòng xét khiếu nại của dịch giả.", "case": case_data}
	if stage == ReportCenterTypes.STAGE_TRANSLATOR_CHOICE:
		return {"ok": false, "message": "Đang chờ dịch giả Chấp nhận hoặc Khiếu nại trong 72 giờ."}
	if stage == ReportCenterTypes.STAGE_AUTHOR_REVIEW:
		return {"ok": false, "message": "Vụ việc đang chờ tác giả chọn Nhắc nhở hoặc Chấm dứt hợp đồng."}
	return {"ok": false, "message": "Vụ việc bản dịch còn trong cửa sổ gom tố cáo; chưa thể chốt."}


## Chủ sở hữu duy nhất của khoản tịch thu: Trung tâm Tố cáo chốt VI PHẠM bản gốc.
# 1) Tịch thu đúng một lần 1.000 INK ký quỹ truyện còn trong ví.
# 2) Áp dụng Phương án A cho doanh thu bản dịch đang khóa 90 ngày của truyện.
# 3) Ghi biên lai ngược vào hồ sơ ký quỹ để Studio không tất toán lần hai.
func _settle_story_violation(case_data: Dictionary, plan: Dictionary, now: int) -> Dictionary:
	var story_id := str(case_data.get("story_id", ""))
	var title := str(case_data.get("story_title", "Tác phẩm"))
	var result := {
		"story_forfeit_ink": 0.0,
		"story_forfeit_ok": false,
		"story_forfeit_skipped": false,
		"story_removed": false,
		"option_a_entries": 0,
		"option_a_refund_ink": 0.0,
		"option_a_plan": {}
	}
	if bool(case_data.get("story_forfeited", false)):
		result["story_forfeit_skipped"] = true
		result["story_forfeit_ok"] = bool(case_data.get("story_forfeit_ok", false))
		result["story_forfeit_ink"] = float(case_data.get("story_forfeit_ink", 0.0))
		result["option_a_entries"] = int(case_data.get("option_a_entries", 0))
		result["option_a_refund_ink"] = float(case_data.get("option_a_refund_ink", 0.0))
		result["reader_refund_ink"] = float(case_data.get("reader_refund_ink", 0.0))
		return result
	var story_snapshot: Dictionary = {}
	if store != null and store.has_method("story_by_id"):
		story_snapshot = store.story_by_id(story_id)
	var story_author := str(story_snapshot.get("author", case_data.get("author", "")))
	var author_user_id := str(case_data.get("author_user_id", "")).strip_edges()
	var author_wallet: Variant = wallet_for_user(author_user_id)
	if author_wallet == null and author_user_id == current_user_id:
		author_wallet = wallet
	var forfeited_ink := 0.0
	var recovered_extra_ink := 0.0
	var forfeit_ok := false
	if author_wallet != null and author_wallet.has_method("forfeit_story_escrow") and not author_user_id.is_empty():
		var forfeit: Dictionary = author_wallet.forfeit_story_escrow(
			story_id,
			"Tịch thu ký quỹ · %s" % title,
			"Trung tâm Tố cáo chốt VI PHẠM bản gốc: tịch thu 1.000 INK và chia 20% / 80%.",
			str(case_data.get("id", "")),
			ReportCenterTypes.STORY_DEPOSIT_INK
		)
		forfeit_ok = bool(forfeit.get("ok", false))
		if forfeit_ok:
			forfeited_ink = float(forfeit.get("forfeited_ink", ReportCenterTypes.STORY_DEPOSIT_INK))
			var extra := float(forfeit.get("recovered_ink", 0.0))
			recovered_extra_ink = extra
			var missing := float(forfeit.get("shortfall_ink", 0.0))
			result["recovered_extra_ink"] = extra
			result["recovery_shortfall_ink"] = missing
			_append_ledger(
				"story_escrow_forfeit",
				"Tịch thu ký quỹ truyện · %s" % title,
				0.0,
				str(case_data.get("id", "")),
				"Tịch thu %s INK cọc 90 ngày; thu thêm %s INK theo 4 nguồn thực có%s. Khoản này tài trợ quỹ 20%% / 80%%." % [
					UiKit.token(forfeited_ink),
					UiKit.token(extra),
					"" if missing <= 0.0 else " (còn %s INK ghi nợ đối soát)" % UiKit.token(missing)
				]
			)
	if not forfeit_ok and author_wallet != null and not author_user_id.is_empty() and author_wallet.has_method("recover_violator_ink") and author_wallet.has_method("escrow_record") and author_wallet.escrow_record(story_id).is_empty():
		# Khi hồ sơ cọc không còn trong ví, thu hồi mục tiêu 1.000 INK từ
		# số dư khả dụng/doanh thu khóa của đúng tác giả; phần thiếu thành nợ.
		var recovery: Dictionary = author_wallet.recover_violator_ink(
			story_id,
			str(case_data.get("id", "")),
			title,
			ReportCenterTypes.STORY_DEPOSIT_INK,
			str(case_data.get("author_user_id", "")),
			str(case_data.get("author", "Tác giả"))
		)
		recovered_extra_ink = float(recovery.get("recovered_ink", 0.0))
		var missing := float(recovery.get("shortfall_ink", 0.0))
		result["recovered_extra_ink"] = recovered_extra_ink
		result["recovery_shortfall_ink"] = missing
		forfeit_ok = recovered_extra_ink > 0.0 or missing <= 0.0
		if forfeited_ink > 0.0 or missing > 0.0:
			_append_ledger("story_escrow_forfeit", "Thu hồi ký quỹ truyện · %s" % title, 0.0, str(case_data.get("id", "")), "Thu %s INK từ nguồn thực có; %s INK còn chờ đối soát bổ sung." % [UiKit.token(recovered_extra_ink), UiKit.token(missing)])
	if not forfeit_ok and author_wallet == null:
		# Không tìm được ví sandbox đúng user_id của tác giả để thu ký quỹ.
		result["recovery_shortfall_ink"] = ReportCenterTypes.STORY_DEPOSIT_INK
		_append_ledger("recovery_debt", "Chờ đối soát ký quỹ · %s" % title, 0.0, str(case_data.get("id", "")), "Chưa truy cập được ví user_id của tác giả để thu 1.000 INK; chưa trừ số dư tài khoản khác.")
	for escrow in (author_wallet.story_escrows if author_wallet != null else []):
		if str(escrow.get("story_id", "")) != story_id:
			continue
		var meta: Variant = escrow.get("story_meta", {})
		if (typeof(meta) != TYPE_DICTIONARY or (meta as Dictionary).is_empty()) and not story_snapshot.is_empty():
			escrow["story_meta"] = AuthorPublishEngine.story_meta(story_snapshot)
		escrow["status"] = AuthorPublishTypes.STATUS_FORFEITED
		escrow["settlement"] = plan.duplicate(true)
		escrow["resolution"] = {
			"verdict": ReportCenterTypes.VERDICT_VIOLATION,
			"at": now,
			"message": "Trung tâm Tố cáo chốt VI PHẠM: tịch thu ký quỹ 365 ngày và chia quỹ 20% / 80%."
		}
		escrow["resolved_at"] = now
		escrow["story_deleted"] = true
		escrow["story_deleted_at"] = now
		escrow["violation_deleted"] = true
	var removed := {}
	if not story_snapshot.is_empty() and store != null and store.has_method("delete_author_story"):
		removed = store.delete_author_story(story_id, story_author)
	if bool(removed.get("ok", false)):
		result["story_removed"] = true
		result["chapters_removed"] = int(removed.get("chapters_removed", 0))
		case_data["story_deleted_at"] = now
		case_data["story_deleted_by_violation"] = true
		if story_removed.is_valid():
			story_removed.call(story_id, story_author)
	var option_a_entries := 0
	var option_a_refund := 0.0
	var vault: Variant = author_wallet.wallet_vault if author_wallet != null else null
	if vault != null and vault.has_method("violate_translation"):
		for entry in vault.translation.duplicate():
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			if str(entry.get("story_id", "")) != story_id:
				continue
			if str(entry.get("status", "")) != WalletVaultTypes.TX_LOCKED:
				continue
			var applied: Dictionary = vault.violate_translation(str(entry.get("id", "")))
			if bool(applied.get("ok", false)):
				option_a_entries += 1
				option_a_refund += float(applied.get("plan", {}).get("refund_total_ink", 0.0))
				result["option_a_plan"] = applied.get("plan", {})
	# Hoàn tiền thật cho độc giả đã trả INK mở khóa chương của truyện vi phạm.
	# Chi từ quỹ phạt (vừa nhận 1.000 INK ký quỹ); thiếu thì ghi nghĩa vụ thu hồi
	# cho tài khoản vi phạm, tuyệt đối không in thêm INK.
	var reader_refunds := {"refund_total_ink": 0.0, "count": 0}
	if simulation_wallet_resolver.is_valid() and author_wallet != null:
		reader_refunds = _settle_simulation_story_unlock_refunds(
			story_id, title, str(case_data.get("id", "")), author_wallet, float(plan.get("total_ink", 0.0))
		)
	elif author_wallet != null and author_wallet.has_method("refund_story_purchases"):
		reader_refunds = author_wallet.call(
			"refund_story_purchases",
			story_id,
			title,
			str(case_data.get("id", "")),
			str(case_data.get("author_user_id", "")),
			str(case_data.get("author", "Tác giả")),
			float(plan.get("total_ink", 0.0))
		)
	var reader_refund_ink := float(reader_refunds.get("refund_total_ink", 0.0))
	result["option_a_reader_count"] = int(reader_refunds.get("count", 0))
	result["reader_refund_ink"] = reader_refund_ink
	result["reader_refund_pending_ink"] = float(reader_refunds.get("pending_total_ink", 0.0))
	result["reader_refund_remainder_ink"] = float(reader_refunds.get("remainder_ink", 0.0))
	result["story_forfeit_ok"] = forfeit_ok
	result["story_forfeit_ink"] = snappedf(forfeited_ink + recovered_extra_ink, 0.01)
	result["option_a_entries"] = option_a_entries
	result["option_a_refund_ink"] = snappedf(option_a_refund, 0.01)
	result["reader_refund_ink"] = reader_refund_ink
	case_data["story_forfeited"] = true
	case_data["story_forfeit_ok"] = forfeit_ok
	case_data["story_forfeit_ink"] = snappedf(forfeited_ink + recovered_extra_ink, 0.01)
	case_data["option_a_entries"] = option_a_entries
	case_data["option_a_refund_ink"] = snappedf(option_a_refund, 0.01)
	if option_a_entries > 0 or reader_refund_ink > 0.0:
		_append_ledger("option_a_refund", "Hoàn INK mở khóa (Phương án A) · %s" % title, 0.0, str(case_data.get("id", "")), "%d khoản doanh thu bản dịch bị hủy; hoàn %s INK cho độc giả đã mở khóa." % [option_a_entries, UiKit.token(option_a_refund)])
		case_data["reader_refund_ink"] = reader_refund_ink
	if float(reader_refunds.get("pending_total_ink", 0.0)) > 0.0:
		_append_ledger(
			"reader_refund_pending",
			"Chờ đối soát bổ sung · %s" % title,
			0.0,
			str(case_data.get("id", "")),
			"Còn %s INK chưa đủ quỹ phạt để hoàn đủ cho độc giả; hệ thống tự trả tiếp khi thu hồi được, không in thêm INK." % UiKit.token(float(reader_refunds.get("pending_total_ink", 0.0)))
		)
		case_data["reader_refund_pending_ink"] = float(reader_refunds.get("pending_total_ink", 0.0))
	case_data["reader_refund_paid_ink"] = reader_refund_ink
	if float(reader_refunds.get("pending_total_ink", 0.0)) > 0.0:
		case_data["reader_refund_pending_ink"] = float(reader_refunds.get("pending_total_ink", 0.0))
		_record_fund_shortfall(case_data, str(case_data.get("id", "")), title, float(reader_refunds.get("pending_total_ink", 0.0)), "Hoàn tiền mở khóa chương còn chờ đối soát.")
	_save()
	return result


func _simulation_wallets() -> Array:
	var out: Array = []
	for raw_user_id in simulation_identities.keys():
		var target: Variant = wallet_for_user(str(raw_user_id))
		if target != null:
			out.append(target)
	return out


func _settle_simulation_story_unlock_refunds(story_id: String, story_title: String, case_id: String, source_wallet: Variant, protected_ink: float) -> Dictionary:
	var claims: Array = []
	for reader_wallet in _simulation_wallets():
		for purchase in reader_wallet.unlock_purchases:
			if str(purchase.get("story_id", "")) != story_id or bool(purchase.get("refunded", false)):
				continue
			var pending_cents := WalletVaultEngine.to_cents(float(purchase.get("refund_pending_ink", purchase.get("price_ink", 0.0))))
			if pending_cents <= 0:
				continue
			purchase["refund_status"] = WalletState.READER_REFUND_PENDING
			purchase["refund_owed_ink"] = float(purchase.get("refund_owed_ink", WalletVaultEngine.from_cents(pending_cents)))
			purchase["refund_pending_ink"] = WalletVaultEngine.from_cents(pending_cents)
			purchase["refund_paid_ink"] = float(purchase.get("refund_paid_ink", 0.0))
			purchase["refund_case_id"] = case_id
			purchase["refund_story_title"] = story_title
			claims.append({"wallet": reader_wallet, "purchase": purchase, "pending_cents": pending_cents})
	var protected_cents := WalletVaultEngine.to_cents(protected_ink)
	var available_cents := maxi(0, WalletVaultEngine.to_cents(float(source_wallet.penalty_fund_leaf)) - protected_cents)
	var paid_total_cents := 0
	var pending_total_cents := 0
	for claim in claims:
		var purchase: Dictionary = claim["purchase"]
		var reader_wallet: Variant = claim["wallet"]
		var owed_cents := int(claim["pending_cents"])
		var paid_cents := mini(owed_cents, available_cents)
		if paid_cents > 0:
			var paid_ink := WalletVaultEngine.from_cents(paid_cents)
			var debit: Dictionary = source_wallet.pay_report_center_reward(
				paid_ink,
				"Hoàn mở khóa chương · %s" % story_title,
				"Hoàn tiền từ nguồn thực có sau khi tách riêng quỹ thưởng vi phạm.",
				"reader_refund",
				case_id,
				false
			)
			paid_cents = WalletVaultEngine.to_cents(float(debit.get("amount_ink", 0.0)))
			if paid_cents > 0:
				reader_wallet.credit_available_ink(
					WalletVaultEngine.from_cents(paid_cents),
					"Hoàn mở khóa chương · %s" % story_title,
					"Đã hoàn từ quỹ đối soát thực có của vụ vi phạm.",
					"reader_refund"
				)
				purchase["refund_paid_ink"] = snappedf(float(purchase.get("refund_paid_ink", 0.0)) + WalletVaultEngine.from_cents(paid_cents), 0.01)
				available_cents -= paid_cents
				paid_total_cents += paid_cents
		var remaining_cents := maxi(0, owed_cents - paid_cents)
		purchase["refund_pending_ink"] = WalletVaultEngine.from_cents(remaining_cents)
		purchase["refunded"] = remaining_cents == 0
		purchase["refund_status"] = WalletState.READER_REFUND_DONE if remaining_cents == 0 else WalletState.READER_REFUND_PENDING
		purchase["refunded_at"] = _now()
		reader_wallet.save_now()
		pending_total_cents += remaining_cents
	return {
		"ok": paid_total_cents > 0 or pending_total_cents > 0,
		"refund_total_ink": WalletVaultEngine.from_cents(paid_total_cents),
		"pending_total_ink": WalletVaultEngine.from_cents(pending_total_cents),
		"count": claims.size(),
		"remainder_ink": 0.0
	}


func _retry_simulation_reader_refunds() -> int:
	if not simulation_wallet_resolver.is_valid():
		return 0
	var changes := 0
	for case_data in cases:
		if typeof(case_data) != TYPE_DICTIONARY or not bool(case_data.get("story_forfeited", false)):
			continue
		if float(case_data.get("reader_refund_pending_ink", 0.0)) <= 0.0 or float(case_data.get("reward_pending_ink", 0.0)) > 0.0:
			continue
		var author_wallet: Variant = wallet_for_user(str(case_data.get("author_user_id", "")))
		if author_wallet == null:
			continue
		var prior_pending := float(case_data.get("reader_refund_pending_ink", 0.0))
		var result := _settle_simulation_story_unlock_refunds(
			str(case_data.get("story_id", "")),
			str(case_data.get("story_title", "Tác phẩm")),
			str(case_data.get("id", "")),
			author_wallet,
			0.0
		)
		var paid := float(result.get("refund_total_ink", 0.0))
		var pending := float(result.get("pending_total_ink", 0.0))
		if absf(prior_pending - pending) < 0.005 and paid <= 0.0:
			continue
		case_data["reader_refund_ink"] = snappedf(float(case_data.get("reader_refund_ink", 0.0)) + paid, 0.01)
		case_data["reader_refund_paid_ink"] = float(case_data["reader_refund_ink"])
		case_data["reader_refund_pending_ink"] = pending
		case_data["reconciliation_pending_ink"] = maxf(float(case_data.get("reward_pending_ink", 0.0)), pending)
		case_data["settlement_status"] = "pending_reconciliation" if float(case_data["reconciliation_pending_ink"]) > 0.0 else "settled"
		changes += 1
	if changes > 0:
		_save()
		changed.emit()
	return changes


## Quỹ phạt không đủ ứng thưởng: phần thiếu trở thành nghĩa vụ thu hồi của tài
# khoản vi phạm và sẽ bị trích lại từ các khoản INK họ nhận về sau.
func _record_fund_shortfall(case_data: Dictionary, case_id: String, case_title: String, shortfall_ink: float, reason: String) -> void:
	# Nợ đối soát luôn thuộc ví của tác giả; tài khoản kiểm duyệt đang thao tác
	# không bao giờ bị ghi nợ thay.
	var author_user_id := str(case_data.get("author_user_id", ""))
	var author_wallet: Variant = wallet_for_user(author_user_id)
	if author_wallet == null:
		return
	# Thu hồi cọc đã ghi phần thiếu vào sổ đối soát. Chỉ thêm phần vượt khoản
	# đang mở để cùng một thiếu hụt không bị ghi nợ hai lần ở bước chia quỹ.
	var already_pending := 0.0
	if author_wallet != null:
		for raw_debt in author_wallet.recovery_debts:
			if typeof(raw_debt) != TYPE_DICTIONARY or str(raw_debt.get("case_id", "")) != case_id:
				continue
			already_pending += maxf(0.0, float(raw_debt.get("amount_ink", 0.0)) - float(raw_debt.get("settled_ink", 0.0)))
	var additional := snappedf(maxf(0.0, shortfall_ink - already_pending), 0.01)
	if additional <= 0.0:
		return
	var user_id := str(case_data.get("author_user_id", ""))
	var user_name := str(case_data.get("author", "Tác giả"))
	if author_wallet.has_method("add_recovery_debt"):
		author_wallet.call("add_recovery_debt", additional, case_id, case_title, user_id, user_name, reason)
	_append_ledger("recovery_debt", "Ghi nghĩa vụ thu hồi · %s" % case_title, 0.0, case_id, "%s %s INK được ghi nợ cho tài khoản vi phạm." % [reason, UiKit.token(additional)])


## Tịch thu cọc khiếu nại của chính tài khoản đang đăng nhập ngay khi chốt VI
# PHẠM, trước khi chia thưởng. Nhờ vậy quỹ phạt có đủ 1.100 INK (ký quỹ 1.000
# + cọc khiếu nại 100) đúng như phương án chi trả, không chi khống.
func _prefund_appeal_forfeiture(case_data: Dictionary, case_id: String, case_title: String, lines: Array) -> void:
	var appeal := appeal_of(case_data)
	if not bool(appeal.get("deposit_paid", false)) or bool(appeal.get("settled", false)):
		return
	if not bool(appeal.get("wallet_locked", false)):
		return
	var payer := str(appeal.get("payer_user_id", ""))
	if payer.is_empty():
		payer = str(case_data.get("author_user_id", ""))
	var payer_wallet: Variant = wallet_for_user(payer)
	if payer_wallet == null:
		return
	var appeal_ink := float(appeal.get("deposit_ink", ReportCenterTypes.APPEAL_DEPOSIT_INK))
	var lost: Dictionary = payer_wallet.forfeit_appeal_deposit(appeal_ink, "Tịch thu cọc khiếu nại · %s" % case_title, "Khiếu nại không được chấp nhận; chuyển vào quỹ phạt.", case_id)
	if not bool(lost.get("ok", false)):
		return
	lines.append({"label": "Mất cọc khiếu nại 100 INK", "amount_ink": -appeal_ink})
	_append_ledger("appeal_forfeit", "Tịch thu cọc khiếu nại · %s" % case_title, 0.0, case_id, "Mất %s INK đã khóa, chuyển vào quỹ phạt." % UiKit.token(appeal_ink))
	appeal["settled"] = true
	appeal["refunded"] = false
	if str(appeal.get("state", "")) == ReportCenterTypes.APPEAL_OPEN:
		appeal["state"] = ReportCenterTypes.APPEAL_NOT_FILED
	if str(appeal.get("state", "")) == ReportCenterTypes.APPEAL_REVIEWING:
		appeal["state"] = ReportCenterTypes.APPEAL_REJECTED
	appeal["decided_at"] = _now()
	case_data["appeal"] = appeal


func _refund_conflicted_reporters(case_data: Dictionary, case_id: String, case_title: String, now: int) -> Array:
	var voters: Dictionary = {}
	for vote in all_votes(case_data):
		var user_id := str(vote.get("user_id", ""))
		if not user_id.is_empty():
			voters[user_id] = true
	var refunds: Array = []
	for raw_reporter in case_data.get("reporters", []):
		if typeof(raw_reporter) != TYPE_DICTIONARY:
			continue
		var reporter: Dictionary = raw_reporter
		var reporter_user := str(reporter.get("user_id", ""))
		if reporter_user.is_empty() or not voters.has(reporter_user):
			continue
		reporter["valid"] = false
		reporter["conflicted"] = true
		if bool(reporter.get("settled", false)):
			continue
		var refund := _refund_reporter_deposit(
			reporter,
			case_id,
			"Hoàn cọc tố cáo · %s" % case_title,
			"Hoàn cọc vì người gửi đã bỏ phiếu trong cùng vụ việc.",
			now,
			"reporter_voted_in_case"
		)
		refunds.append({
			"user_id": reporter_user,
			"credited_ink": float(refund.get("credited_ink", 0.0)),
			"pending_ink": float(refund.get("pending_ink", 0.0))
		})
	return refunds


func _finalize(case_data: Dictionary, verdict: String, now: int) -> Dictionary:
	var case_id := str(case_data.get("id", ""))
	var case_title := str(case_data.get("story_title", "Tác phẩm"))
	var conflicted_refunds := _refund_conflicted_reporters(case_data, case_id, case_title, now)
	var resolution := ReportCenterData.resolution_for(case_data, verdict, now)
	var plan: Dictionary = resolution.get("plan", {})
	var lines: Array = []
	var payout := 0.0
	var reward_shortfall_ink := 0.0
	var reward_sources: Array = []
	var with_appeal := bool(plan.get("with_appeal", false))
	var violation_settlement: Dictionary = {}
	for refund in conflicted_refunds:
		var reporter_user := str(refund.get("user_id", ""))
		var credited := snappedf(float(refund.get("credited_ink", 0.0)), 0.01)
		var pending := snappedf(float(refund.get("pending_ink", 0.0)), 0.01)
		if credited > 0.0:
			if reporter_user == current_user_id:
				payout = snappedf(payout + credited, 0.01)
			lines.append({"label": "Hoàn cọc tố cáo · Độc giả ẩn danh", "amount_ink": credited})
			_append_ledger("report_refund", "Hoàn cọc do xung đột · %s" % case_title, credited, case_id, "Độc giả ẩn danh · đã bỏ phiếu trong cùng vụ việc.")
		if pending > 0.0:
			_append_ledger("report_refund_pending", "Chờ hoàn cọc do xung đột · %s" % case_title, 0.0, case_id, "Chưa cộng được %s INK vào ví người tố cáo; hệ thống sẽ tự đối soát lại." % UiKit.token(pending))
	if verdict == ReportCenterTypes.VERDICT_VIOLATION:
		violation_settlement = _settle_story_violation(case_data, plan, now)
		# Tịch thu cọc khiếu nại TRƯỚC khi chia quỹ để quỹ có đủ
		# 20% / 80% đúng phương án, không phải ghi nợ khống cho tác giả.
		_prefund_appeal_forfeiture(case_data, case_id, case_title, lines)
		var author_wallet: Variant = wallet_for_user(str(case_data.get("author_user_id", "")))
		if author_wallet != null:
			reward_sources.append(author_wallet)
		# Thu TRƯỚC cọc của bên sai (tố cáo không đủ căn cứ + phiếu kiểm duyệt
		# sai) để các khoản này nhập quỹ 20/80 trước thời điểm chi thưởng.
		for reporter in case_data.get("reporters", []):
			if typeof(reporter) != TYPE_DICTIONARY or bool(reporter.get("settled", false)):
				continue
			if bool(reporter.get("valid", true)):
				continue
			var bad_reporter_user := str(reporter.get("user_id", ""))
			var bad_reporter_wallet: Variant = wallet_for_user(bad_reporter_user)
			reporter["name"] = "Độc giả ẩn danh"
			var bad_deposit := float(reporter.get("deposit_ink", ReportCenterTypes.REPORT_DEPOSIT_INK))
			if bad_reporter_wallet != null:
				var bad_forfeit: Dictionary = bad_reporter_wallet.forfeit_report_deposit(bad_deposit, "Tịch thu cọc tố cáo · %s" % case_title, "Tố cáo không đủ căn cứ trong vụ %s; nhập quỹ chia thưởng." % str(case_data.get("reason", "")), case_id)
				if bool(bad_forfeit.get("ok", false)):
					if not reward_sources.has(bad_reporter_wallet):
						reward_sources.append(bad_reporter_wallet)
					lines.append({"label": "Mất cọc tố cáo · Độc giả ẩn danh", "amount_ink": -bad_deposit})
					_append_ledger("report_forfeit", "Tịch thu cọc tố cáo · %s" % case_title, 0.0, case_id, "Độc giả ẩn danh · mất %s INK đã khóa, nhập quỹ 20%% / 80%%." % UiKit.token(bad_deposit))
			reporter["refunded"] = false
			reporter["wallet_refunded"] = false
			reporter["settled"] = true
	# Thu TRƯỚC phiếu kiểm duyệt sai ở cả hai kết luận: phần cọc này nhập quỹ
	# chia thưởng và phải có mặt trước khi bất kỳ suất thưởng nào được chi.
	for vote in all_votes(case_data):
		if typeof(vote) != TYPE_DICTIONARY or bool(vote.get("settled", false)):
			continue
		if str(vote.get("verdict", "")) == verdict:
			continue
		var bad_voter_user := str(vote.get("user_id", ""))
		var bad_voter_wallet: Variant = wallet_for_user(bad_voter_user)
		var bad_stake := float(vote.get("stake_ink", ReportCenterTypes.MODERATION_STAKE_INK))
		if bad_voter_wallet != null:
			var bad_stake_forfeit: Dictionary = bad_voter_wallet.forfeit_moderation_stake(bad_stake, "Tịch thu cọc kiểm duyệt · %s" % case_title, "Phiếu Cấp %d sai kết luận; nhập quỹ chia thưởng." % int(vote.get("tier", 1)), case_id)
			if bool(bad_stake_forfeit.get("ok", false)):
				if not reward_sources.has(bad_voter_wallet):
					reward_sources.append(bad_voter_wallet)
				lines.append({"label": "Mất cọc kiểm duyệt · %s" % str(vote.get("anon_code", "Kiểm duyệt viên ẩn danh")), "amount_ink": -bad_stake})
				_append_ledger("moderation_forfeit", "Tịch thu cọc kiểm duyệt · %s" % case_title, 0.0, case_id, "%s · mất %s INK đã khóa, nhập quỹ chia thưởng." % [str(vote.get("anon_code", "ẩn danh")), UiKit.token(bad_stake)])
		vote["settled"] = true
	for reporter in case_data.get("reporters", []):
		if typeof(reporter) != TYPE_DICTIONARY or bool(reporter.get("settled", false)):
			continue
		var reporter_user := str(reporter.get("user_id", ""))
		var reporter_wallet: Variant = wallet_for_user(reporter_user)
		reporter["name"] = "Độc giả ẩn danh"
		var valid := bool(reporter.get("valid", true))
		var deposit := float(reporter.get("deposit_ink", ReportCenterTypes.REPORT_DEPOSIT_INK))
		if verdict == ReportCenterTypes.VERDICT_VIOLATION and valid:
			var wallet_refunded := false
			if reporter_wallet != null:
				var refund: Dictionary = reporter_wallet.release_report_deposit(deposit, "Hoàn cọc tố cáo · %s" % case_title, "Tố cáo đúng trong vụ %s." % str(case_data.get("reason", "")), case_id)
				if bool(refund.get("ok", false)):
					wallet_refunded = true
					if reporter_user == current_user_id:
						payout += deposit
					lines.append({"label": "Hoàn cọc tố cáo · Độc giả ẩn danh", "amount_ink": deposit})
					_append_ledger("report_refund", "Hoàn cọc tố cáo · %s" % case_title, deposit, case_id, "Độc giả ẩn danh · tố cáo đúng.")
				elif _wallet_has_report_settlement(reporter_wallet, case_id):
					wallet_refunded = true
				var reward := float(plan.get("reporter_share_ink", 0.0))
				if reward > 0.0:
					var paid: Dictionary
					if simulation_wallet_resolver.is_valid():
						paid = _pay_simulation_reward(reward_sources, reporter_user, reward, "Chia 20%% · %s" % case_title, "Phần của %d người tố cáo đúng." % int(plan.get("reporter_count", 0)), "report_reward", case_id)
					elif reporter_user == current_user_id:
						paid = wallet.pay_report_center_reward(reward, "Chia 20%% · %s" % case_title, "Phần của %d người tố cáo đúng." % int(plan.get("reporter_count", 0)), "report_reward", case_id)
					else:
						paid = {"amount_ink": 0.0, "shortfall_ink": reward}
					var credited_reward := float(paid.get("amount_ink", 0.0))
					var missing_reward := float(paid.get("shortfall_ink", reward))
					if reporter_user == current_user_id:
						payout += credited_reward
					if credited_reward > 0.0:
						lines.append({"label": "Chia 20%% quỹ · Độc giả ẩn danh", "amount_ink": credited_reward})
						_append_ledger("report_reward", "Chia 20%% quỹ · %s" % case_title, credited_reward, case_id, "Độc giả ẩn danh · phần chia trong nhóm %d người tố cáo đúng." % int(plan.get("reporter_count", 0)))
					if missing_reward > 0.0:
						reward_shortfall_ink = snappedf(reward_shortfall_ink + missing_reward, 0.01)
			reporter["refunded"] = true
			reporter["wallet_refunded"] = wallet_refunded
		else:
			if reporter_wallet != null:
				var forfeit: Dictionary = reporter_wallet.forfeit_report_deposit(deposit, "Tịch thu cọc tố cáo · %s" % case_title, "Tố cáo không đủ căn cứ trong vụ %s." % str(case_data.get("reason", "")), case_id)
				if bool(forfeit.get("ok", false)):
					if simulation_wallet_resolver.is_valid() and verdict != ReportCenterTypes.VERDICT_VIOLATION:
						reward_sources.append(reporter_wallet)
					lines.append({"label": "Mất cọc tố cáo · Độc giả ẩn danh", "amount_ink": -deposit})
					_append_ledger("report_forfeit", "Tịch thu cọc tố cáo · %s" % case_title, 0.0, case_id, "Độc giả ẩn danh · mất %s INK đã khóa." % UiKit.token(deposit))
			reporter["refunded"] = false
			reporter["wallet_refunded"] = false
		reporter["settled"] = true
	var rank_updates: Array = []
	for vote in all_votes(case_data):
		if typeof(vote) != TYPE_DICTIONARY:
			continue
		var voter_user := str(vote.get("user_id", ""))
		var voter_wallet: Variant = wallet_for_user(voter_user)
		var vote_tier := int(vote.get("tier", 1))
		var correct := str(vote.get("verdict", "")) == verdict
		if not bool(vote.get("settled", false)):
			var voter_name := str(vote.get("anon_code", "Kiểm duyệt viên ẩn danh"))
			var stake := float(vote.get("stake_ink", ReportCenterTypes.MODERATION_STAKE_INK))
			if correct:
				if voter_wallet != null:
					var stake_refund: Dictionary = voter_wallet.release_moderation_stake(stake, "Hoàn cọc kiểm duyệt · %s" % case_title, "Phiếu Cấp %d đúng kết luận." % vote_tier, case_id)
					if bool(stake_refund.get("ok", false)):
						if voter_user == current_user_id:
							payout += stake
						lines.append({"label": "Hoàn cọc kiểm duyệt · %s" % voter_name, "amount_ink": stake})
						_append_ledger("moderation_refund", "Hoàn cọc kiểm duyệt · %s" % case_title, stake, case_id, "%s · Cấp %d đúng kết luận." % [voter_name, vote_tier])
				var share := _share_for(plan, voter_user)
				if share > 0.0:
					var share_title := "Chia 80% quỹ" if verdict == ReportCenterTypes.VERDICT_VIOLATION else "Chia toàn bộ cọc sai"
					var paid_vote: Dictionary
					if simulation_wallet_resolver.is_valid():
						paid_vote = _pay_simulation_reward(reward_sources, voter_user, share, "%s · %s" % [share_title, case_title], "Phiếu Cấp %d đúng kết luận, chia theo trọng số %s." % [vote_tier, ReportCenterTypes.weight_x(vote_tier)], "moderation_reward", case_id)
					elif voter_user == current_user_id:
						paid_vote = wallet.pay_report_center_reward(share, "%s · %s" % [share_title, case_title], "Phiếu Cấp %d đúng kết luận, chia theo trọng số %s." % [vote_tier, ReportCenterTypes.weight_x(vote_tier)], "moderation_reward", case_id)
					else:
						paid_vote = {"amount_ink": 0.0, "shortfall_ink": share}
					var credited_vote := float(paid_vote.get("amount_ink", 0.0))
					var shortfall_vote := float(paid_vote.get("shortfall_ink", 0.0))
					if voter_user == current_user_id:
						payout += credited_vote
					if credited_vote > 0.0:
						lines.append({"label": "%s · %s" % [share_title, voter_name], "amount_ink": credited_vote})
						_append_ledger("moderation_reward", "%s · %s" % [share_title, case_title], credited_vote, case_id, "%s · Cấp %d · trọng số %s." % [voter_name, vote_tier, ReportCenterTypes.weight_x(vote_tier)])
					if shortfall_vote > 0.0:
						reward_shortfall_ink = snappedf(reward_shortfall_ink + shortfall_vote, 0.01)
			else:
				if voter_wallet != null:
					var forfeit_vote: Dictionary = voter_wallet.forfeit_moderation_stake(stake, "Tịch thu cọc kiểm duyệt · %s" % case_title, "Phiếu Cấp %d sai kết luận." % vote_tier, case_id)
					if bool(forfeit_vote.get("ok", false)):
						if simulation_wallet_resolver.is_valid() and verdict != ReportCenterTypes.VERDICT_VIOLATION:
							reward_sources.append(voter_wallet)
						lines.append({"label": "Mất cọc kiểm duyệt · %s" % voter_name, "amount_ink": -stake})
						_append_ledger("moderation_forfeit", "Tịch thu cọc kiểm duyệt · %s" % case_title, 0.0, case_id, "%s · mất %s INK đã khóa." % [voter_name, UiKit.token(stake)])
			vote["settled"] = true
		vote["correct"] = correct
		if rank != null and voter_user == current_user_id and not bool(vote.get("rank_recorded", false)):
			var vote_deadline := int(vote.get("deadline", 0))
			var on_time := vote_deadline <= 0 or int(vote.get("at", 0)) <= vote_deadline
			var recorded := rank.record_resolution(case_id, vote_tier, str(vote.get("verdict", "")), verdict, on_time, now)
			if bool(recorded.get("ok", false)):
				vote["rank_recorded"] = true
				rank_updates.append({
					"tier": vote_tier,
					"correct": bool(recorded.get("correct", false)),
					"events": recorded.get("events", []),
					"message": str(recorded.get("message", ""))
				})
	var appeal := appeal_of(case_data)
	if bool(appeal.get("deposit_paid", false)) and not bool(appeal.get("settled", false)):
		var payer := str(appeal.get("payer_user_id", ""))
		if payer.is_empty():
			payer = str(case_data.get("author_user_id", ""))
		var payer_wallet: Variant = wallet_for_user(payer)
		if payer_wallet != null and bool(appeal.get("wallet_locked", false)):
			var appeal_ink := float(appeal.get("deposit_ink", ReportCenterTypes.APPEAL_DEPOSIT_INK))
			if verdict == ReportCenterTypes.VERDICT_VIOLATION:
				var lost: Dictionary = payer_wallet.forfeit_appeal_deposit(appeal_ink, "Tịch thu cọc khiếu nại · %s" % case_title, "Khiếu nại không được chấp nhận.", case_id)
				if bool(lost.get("ok", false)):
					if simulation_wallet_resolver.is_valid() and not reward_sources.has(payer_wallet):
						reward_sources.append(payer_wallet)
					lines.append({"label": "Mất cọc khiếu nại 100 INK", "amount_ink": -appeal_ink})
					_append_ledger("appeal_forfeit", "Tịch thu cọc khiếu nại · %s" % case_title, 0.0, case_id, "Mất %s INK đã khóa." % UiKit.token(appeal_ink))
			else:
				var back: Dictionary = payer_wallet.release_appeal_deposit(appeal_ink, "Hoàn cọc khiếu nại · %s" % case_title, "Khiếu nại được chấp nhận.", case_id)
				if bool(back.get("ok", false)):
					if payer == current_user_id:
						payout += appeal_ink
					lines.append({"label": "Hoàn cọc khiếu nại", "amount_ink": appeal_ink})
					_append_ledger("appeal_refund", "Hoàn cọc khiếu nại · %s" % case_title, appeal_ink, case_id, "Khiếu nại được chấp nhận.")
		appeal["settled"] = true
		appeal["refunded"] = verdict == ReportCenterTypes.VERDICT_CLEAN
		if str(appeal.get("state", "")) == ReportCenterTypes.APPEAL_OPEN:
			appeal["state"] = ReportCenterTypes.APPEAL_NOT_FILED
		if str(appeal.get("state", "")) == ReportCenterTypes.APPEAL_REVIEWING:
			appeal["state"] = ReportCenterTypes.APPEAL_ACCEPTED if verdict == ReportCenterTypes.VERDICT_CLEAN else ReportCenterTypes.APPEAL_REJECTED
		appeal["decided_at"] = now
		case_data["appeal"] = appeal
	if verdict == ReportCenterTypes.VERDICT_VIOLATION and reward_shortfall_ink > 0.0:
		var recovery_shortfall := float(violation_settlement.get("recovery_shortfall_ink", 0.0))
		if reward_shortfall_ink > recovery_shortfall:
			_record_fund_shortfall(case_data, case_id, case_title, reward_shortfall_ink, "Thưởng vi phạm chưa đủ nguồn thực có.")
	case_data["stage"] = ReportCenterTypes.STAGE_DONE
	case_data["status"] = ReportCenterTypes.status_label_for_verdict(verdict)
	var remainder_ink := snappedf(float(plan.get("system_remainder_ink", 0.0)), 0.01)
	if remainder_ink > 0.0:
		var recon_id := "RCN-%s" % case_id
		_append_ledger(
			"reconciliation_remainder",
			"Quỹ dư đối soát · %s" % case_title,
			0.0,
			case_id,
			"Phần dư %s INK của phép chia 20%%/80%% (làm tròn xuống theo INK) được giữ trong quỹ phạt để đối soát. Mã %s." % [UiKit.token(remainder_ink), recon_id]
		)
		case_data["reconciliation_remainder_ink"] = remainder_ink
		case_data["reconciliation_id"] = recon_id
	if verdict == ReportCenterTypes.VERDICT_VIOLATION:
		case_data["story_deposit_ink"] = 0.0
		case_data["deposit_state"] = "Đã tịch thu · hủy hoàn trả 90 ngày"
	else:
		case_data["story_deposit_ink"] = ReportCenterTypes.STORY_DEPOSIT_INK
		case_data["deposit_state"] = "Đang giữ · chu kỳ 90 ngày"
	var record := {
		"verdict": verdict,
		"at": now,
		"with_appeal": with_appeal,
		"plan": plan,
		"story_settlement": violation_settlement,
		"agreement_permille": int(resolution.get("agreement_permille", 0)),
		"user_payout_ink": snappedf(payout, 0.01),
		"user_lines": lines
	}
	case_data["final"] = record
	case_data["resolution"] = record
	if str(appeal.get("state", "")) == ReportCenterTypes.APPEAL_ACCEPTED:
		# Gỡ bản ghi tố cáo khỏi danh sách của tác phẩm; vẫn giữ hồ sơ ẩn danh
		# tại Trung tâm để người gửi có thể theo dõi toàn bộ lịch sử xử lý.
		case_data["report_removed"] = true
		_remove_store_report(case_id)
	var pending_reconciliation := maxf(_case_pending_reconciliation(case_id), reward_shortfall_ink)
	if verdict == ReportCenterTypes.VERDICT_VIOLATION:
		pending_reconciliation = maxf(pending_reconciliation, float(violation_settlement.get("reader_refund_pending_ink", 0.0)))
	case_data["reconciliation_pending_ink"] = pending_reconciliation
	case_data["settlement_status"] = "pending_reconciliation" if pending_reconciliation > 0.0 else "settled"
	if verdict == ReportCenterTypes.VERDICT_CLEAN and pending_reconciliation <= 0.005:
		case_data["archived_after_clean"] = true
		case_data["report_removed"] = true
		_remove_store_report(case_id)
	case_data["reward_pending_ink"] = reward_shortfall_ink
	var payout_text := "+%s INK" % UiKit.token(payout) if payout > 0.0 else "không có khoản nhận"
	last_result = {
		"case_id": case_id,
		"user_id": current_user_id,
		"story_title": case_title,
		"verdict": verdict,
		"with_appeal": with_appeal,
		"at": now,
		"user_payout_ink": snappedf(payout, 0.01),
		"rank_updates": rank_updates,
		"story_settlement": violation_settlement,
		"message": "Vụ %s · %s · phiên này %s." % [case_title, ReportCenterTypes.verdict_label(verdict), payout_text]
	}
	_save()
	return {
		"ok": true,
		"message": _final_message(case_title, verdict, plan, payout_text, violation_settlement),
		"case": case_data,
		"plan": plan,
		"story_settlement": violation_settlement,
		"payout_ink": snappedf(payout, 0.01),
		"lines": lines
	}


func _case_pending_reconciliation(case_id: String) -> float:
	var total := 0.0
	var case_data := get_case(case_id)
	var author_wallet: Variant = wallet_for_user(str(case_data.get("author_user_id", "")))
	if author_wallet == null:
		return total
	for raw_debt in author_wallet.recovery_debts:
		if typeof(raw_debt) != TYPE_DICTIONARY or str(raw_debt.get("case_id", "")) != case_id:
			continue
		total += maxf(0.0, float(raw_debt.get("amount_ink", 0.0)) - float(raw_debt.get("settled_ink", 0.0)))
	return snappedf(total, 0.01)


func _remove_store_report(case_id: String) -> void:
	if store == null:
		return
	var raw_reports: Variant = store.get("reports")
	if typeof(raw_reports) != TYPE_ARRAY:
		return
	var report_rows: Array = raw_reports
	for index in range(report_rows.size() - 1, -1, -1):
		if typeof(report_rows[index]) == TYPE_DICTIONARY and str(report_rows[index].get("report_center_case_id", "")) == case_id:
			report_rows.remove_at(index)
	if store.has_method("_save"):
		store.call("_save")


func _final_message(case_title: String, verdict: String, plan: Dictionary, payout_text: String, story_settlement: Dictionary) -> String:
	if verdict != ReportCenterTypes.VERDICT_VIOLATION:
		return "Đã chốt vụ %s: %s. Giữ nguyên ký quỹ 365 ngày; phiên này %s." % [case_title, ReportCenterTypes.verdict_label(verdict), payout_text]
	var text := "Đã chốt vụ %s: VI PHẠM. Quỹ %s INK chia 20%% / 80%%. Phiên này %s." % [case_title, UiKit.token(float(plan.get("total_ink", 0.0))), payout_text]
	var recovered := float(story_settlement.get("story_forfeit_ink", 0.0))
	var recovery_pending := float(story_settlement.get("recovery_shortfall_ink", 0.0))
	if recovered >= ReportCenterTypes.STORY_DEPOSIT_INK:
		text += " Đã tịch thu 1.000 INK ký quỹ."
	elif recovered > 0.0 or recovery_pending > 0.0:
		text += " Thu được %s/1.000 INK từ nguồn thực; %s INK chờ đối soát bổ sung." % [UiKit.token(recovered), UiKit.token(recovery_pending)]
	if bool(story_settlement.get("story_removed", false)):
		text += " Tác phẩm đã bị xóa khỏi ứng dụng; tác giả bị phạt 10 ngày không thể đăng truyện mới."
	if int(story_settlement.get("option_a_entries", 0)) > 0:
		text += " Phương án A hoàn %s INK mở khóa cho độc giả." % UiKit.token(float(story_settlement.get("option_a_refund_ink", 0.0)))
	if float(story_settlement.get("reader_refund_ink", 0.0)) > 0.0:
		text += " Đã hoàn %s INK cho %d lượt mở khóa chương." % [UiKit.token(float(story_settlement.get("reader_refund_ink", 0.0))), int(story_settlement.get("option_a_reader_count", 0))]
	return text


func current_last_result() -> Dictionary:
	if last_result.is_empty():
		return {}
	if str(last_result.get("user_id", "")) != current_user_id:
		return {}
	return last_result


func reset_progress() -> Dictionary:
	var mutation_gate := _local_mutation_gate()
	if not mutation_gate.is_empty():
		return mutation_gate
	cases = []
	last_result = {}
	ledger = []
	accepting_shifts = true
	seed_version = int(ReportCenterData.SEED_VERSION)
	_save()
	changed.emit()
	return {"ok": true, "message": "Trung tâm tố cáo đã trở về trạng thái trống."}


func reset_simulation_user(user_id: String) -> void:
	if not local_mutations_enabled or not save_path.begins_with("user://inkbay_sandbox/") or user_id.strip_edges().is_empty():
		return
	for case_index in range(cases.size() - 1, -1, -1):
		if not (cases[case_index] is Dictionary):
			continue
		var case_data: Dictionary = cases[case_index]
		var reporters: Array = []
		for raw_reporter in case_data.get("reporters", []):
			if not (raw_reporter is Dictionary) or str((raw_reporter as Dictionary).get("user_id", "")) != user_id:
				reporters.append(raw_reporter)
		case_data["reporters"] = reporters
		var l1 := l1_of(case_data)
		l1["votes"] = (l1.get("votes", []) as Array).filter(func(raw_vote: Variant) -> bool:
			return not (raw_vote is Dictionary) or str((raw_vote as Dictionary).get("user_id", "")) != user_id
		)
		case_data["l1"] = l1
		var appeal := appeal_of(case_data)
		appeal["votes"] = (appeal.get("votes", []) as Array).filter(func(raw_vote: Variant) -> bool:
			return not (raw_vote is Dictionary) or str((raw_vote as Dictionary).get("user_id", "")) != user_id
		)
		appeal["reviewer_ids"] = (appeal.get("reviewer_ids", []) as Array).filter(func(raw_id: Variant) -> bool: return str(raw_id) != user_id)
		if str(appeal.get("payer_user_id", "")) == user_id:
			appeal = {}
		case_data["appeal"] = appeal
		var remaining_votes := (l1.get("votes", []) as Array).size() + (appeal.get("votes", []) as Array).size()
		var appeal_owner := str(appeal.get("payer_user_id", ""))
		if reporters.is_empty() and remaining_votes == 0 and appeal_owner.is_empty():
			cases.remove_at(case_index)
		else:
			cases[case_index] = case_data
	if str(last_result.get("user_id", "")) == user_id:
		last_result = {}
	if rank != null:
		rank.reset_simulation_user(user_id)
	_save()
	changed.emit()


func _share_for(plan: Dictionary, user_id: String) -> float:
	for share in plan.get("moderator_shares", []):
		if typeof(share) == TYPE_DICTIONARY and str(share.get("id", "")) == user_id:
			return float(share.get("share_ink", 0.0))
	return 0.0


# ---------------------------------------------------------------- vòng đời & hẹn giờ

func process_due() -> int:
	if not local_mutations_enabled:
		return 0
	var changes := 0
	var now := _now()
	changes += _retry_simulation_reader_refunds()
	changes += _reconcile_unreleased_reporter_refunds()
	changes += sweep_pending_centers(now, false)
	if rank != null:
		if rank.refresh():
			changes += 1
		changes += _process_rank_timeouts(now)
	for case_data in cases:
		if typeof(case_data) != TYPE_DICTIONARY or ReportCenterTypes.is_resolved(case_data):
			continue
		var stage := case_stage(case_data)
		if stage == ReportCenterTypes.STAGE_PENDING:
			continue
		if stage == ReportCenterTypes.STAGE_COLLECT:
			changes += _expire_pending_topups(case_data, now)
			if str(_settle_collection_window(case_data, now)) != "waiting":
				changes += 1
		elif stage == ReportCenterTypes.STAGE_L1:
			if has_panel(case_data):
				if _process_panel_due(case_data, now):
					changes += 1
				continue
			var l1 := l1_of(case_data)
			var tick := ReportCenterEngine.funnel_tick(
				valid_l1_votes(case_data).size(),
				ReportCenterEngine.funnel_extension_count(l1),
				int(l1.get("deadline", 0)),
				now,
				l1_decision(case_data) != ReportCenterTypes.VERDICT_INCONCLUSIVE
			)
			match str(tick.get("action", "waiting")):
				"close":
					var verdict := l1_close_verdict(case_data)
					_close_l1(case_data, verdict, now)
					changes += 1
				"extend":
					_extend_funnel(case_data, int(tick.get("next_deadline", 0)), now)
					changes += 1
				"dismiss":
					_dismiss_low_votes(case_data, now)
					changes += 1
		elif stage == ReportCenterTypes.STAGE_TRANSLATOR_CHOICE:
			var choice: Dictionary = case_data.get("translator_choice", {})
			if str(choice.get("state", "")) == "open" and now >= int(choice.get("deadline", 0)):
				_expire_translation_choice(case_data, now)
				changes += 1
		elif stage == ReportCenterTypes.STAGE_APPEAL:
			var appeal := appeal_of(case_data)
			if str(appeal.get("state", "")) == ReportCenterTypes.APPEAL_OPEN and now >= int(appeal.get("deadline", 0)):
				appeal["state"] = ReportCenterTypes.APPEAL_NOT_FILED
				case_data["appeal"] = appeal
				_finalize(case_data, ReportCenterTypes.VERDICT_VIOLATION, now)
				changes += 1
		elif stage == ReportCenterTypes.STAGE_REVIEW:
			var appeal2 := appeal_of(case_data)
			if _review_ready(case_data):
				if str(appeal2.get("review_mode", "")) == ReportCenterTypes.REVIEW_MODE_INDEPENDENT:
					_finish_independent_review(case_data, now)
					changes += 1
					continue
				if ReportCenterTypes.is_translation(case_data):
					_finish_translation_appeal(case_data, now)
					changes += 1
					continue
				var outcome := review_outcome(case_data)
				var verdict := str(outcome.get("verdict", ReportCenterTypes.VERDICT_VIOLATION))
				_finalize(case_data, verdict, now)
				changes += 1
			elif now >= int(appeal2.get("deadline", 0)):
				if str(appeal2.get("review_mode", "")) == ReportCenterTypes.REVIEW_MODE_INDEPENDENT:
					var outcome := {"verdict": ReportCenterTypes.VERDICT_INCONCLUSIVE, "reason": "quorum_not_reached"}
					_archive_independent_review(case_data, outcome, now)
					_finalize_inconclusive(case_data, now, "Lượt xét độc lập không đạt quorum trước hạn; cọc được hoàn.")
				else:
					_extend_review(case_data, now)
				changes += 1
	if changes > 0:
		_save()
		changed.emit()
	return changes


func _process_rank_timeouts(now: int) -> int:
	var changes := 0
	if rank == null:
		return changes
	for case_id_value in rank.open_assignment_ids():
		var case_id := str(case_id_value)
		var case_data := get_case(case_id)
		if case_data.is_empty() or ReportCenterTypes.is_resolved(case_data):
			rank.close_assignment(case_id, "closed")
			continue
		var assignment := rank.assignment(case_id)
		if has_panel(case_data):
			# Hội đồng mù có cơ chế hạn riêng: trễ hẹn bị treo "Ca của tôi"
			# trong _process_panel_due, không tính quá hạn qua rank để tránh phạt hai lần.
			if not my_vote_in(case_data).is_empty():
				rank.close_assignment(case_id, "voted")
			continue
		var deadline := int(assignment.get("deadline", 0))
		if deadline <= 0:
			continue
		var tier := int(assignment.get("tier", 1))
		var stage_deadline := _stage_deadline(case_data)
		if stage_deadline > deadline and tier == review_vote_tier(case_data):
			rank.register_assignment(case_id, tier, stage_deadline)
			continue
		if now < deadline:
			continue
		if not my_vote_in(case_data).is_empty():
			rank.close_assignment(case_id, "voted")
			continue
		rank.record_timeout(case_id, now, false)
		changes += 1
	return changes


## Hạn cửa sổ gom của vụ việc; vụ lưu từ bản cũ thiếu window_deadline thì suy ra
# từ window_started_at để không bị chốt nhầm ngay khi nâng cấp.
func case_window_deadline(case_data: Dictionary) -> int:
	var deadline := int(case_data.get("window_deadline", 0))
	if deadline > 0:
		return deadline
	var started := int(case_data.get("window_started_at", 0))
	if started > 0:
		return started + ReportCenterTypes.COLLECTION_WINDOW_DAYS * 86400
	return 0


## Chốt cửa sổ gom 30 ngày: đủ 5 người tố cáo hợp lệ thì mới mở phễu Cấp 1,
# chưa đủ thì hoàn 100% cọc. Trước khi hết hạn, dù đã đủ 5 người, vụ việc
# vẫn tiếp tục nhận tố cáo và KHÔNG mở phiên kiểm duyệt.
func _settle_collection_window(case_data: Dictionary, now: int) -> String:
	if case_stage(case_data) != ReportCenterTypes.STAGE_COLLECT:
		return "none"
	var deadline := case_window_deadline(case_data)
	if deadline > 0 and now < deadline:
		return "waiting"
	if reporter_count(case_data, true) >= ReportCenterTypes.REPORT_THRESHOLD:
		if _maybe_open_l1(case_data, now):
			return "opened"
		_suspend_no_panel(case_data, now)
		return "suspended"
	_expire_collection(case_data, now)
	return "refunded"


func _suspend_no_panel(case_data: Dictionary, now: int) -> void:
	_dismiss_low_votes(case_data, now, true)
	case_data["status"] = ReportCenterTypes.STATUS_QUORUM_SUSPENDED
	case_data["reopen_after"] = now + ReportCenterTypes.QUORUM_FAIL_REOPEN_DAYS * 86400
	case_data["quorum_reason"] = "no_eligible_panel"
	var final: Dictionary = case_data.get("final", {})
	final["reason"] = "no_eligible_panel"
	case_data["final"] = final
	case_data["resolution"] = final
	_timeline(case_data, "panel_unavailable", "Không thể lập hội đồng đủ điều kiện sau khi cửa sổ gom kết thúc; vụ được treo, hoàn cọc tố cáo và có thể gửi lại sau %s." % _date_text(int(case_data.get("reopen_after", 0))), now)


func _maybe_open_l1(case_data: Dictionary, now: int) -> bool:
	if case_stage(case_data) != ReportCenterTypes.STAGE_COLLECT:
		return false
	var deadline := case_window_deadline(case_data)
	if deadline > 0 and now < deadline:
		return false
	if reporter_count(case_data, true) < ReportCenterTypes.REPORT_THRESHOLD:
		return false
	var plan := _panel_plan(case_data)
	if not bool(plan.get("ok", false)):
		return false
	var l1 := l1_of(case_data)
	var case_id := str(case_data.get("id", ""))
	var slots: Array = []
	for pick_value in plan.get("slots", []):
		if typeof(pick_value) != TYPE_DICTIONARY:
			continue
		var pick: Dictionary = pick_value
		var uid := str(pick.get("user_id", ""))
		var slot_tier := clampi(int(pick.get("tier", 1)), 1, 3)
		slots.append({
			"user_id": uid,
			"tier": slot_tier,
			"anon_code": ModeratorRankEngine.session_code(case_id, uid, slot_tier),
			"assigned_at": now,
			"due_at": now + ReportCenterTypes.PANEL_ASSIGNMENT_HOURS * 3600,
			"state": "open",
			"round": 1
		})
	l1["opened_at"] = now
	l1["panel"] = slots
	l1["panel_size"] = slots.size()
	l1["reassignments"] = 0
	l1["deadline"] = now + ReportCenterTypes.PANEL_ASSIGNMENT_HOURS * 3600
	l1["votes"] = []
	l1["result"] = ""
	l1["consensus_permille"] = 0
	l1["extension_count"] = 0
	l1["closed_at"] = 0
	case_data["l1"] = l1
	case_data["stage"] = ReportCenterTypes.STAGE_L1
	case_data["status"] = ReportCenterTypes.STATUS_L1_REVIEW
	_append_ledger("l1_open", "Mở hội đồng mù %d suất · %s" % [slots.size(), str(case_data.get("story_title", ""))], 0.0, case_id, "Hết cửa sổ 30 ngày với %d người tố cáo hợp lệ · hội đồng phân theo tỷ lệ cấp chứng chỉ ngôn ngữ %s, hạn %dh/phiếu." % [reporter_count(case_data, true), str(plan.get("language", "")).to_upper(), ReportCenterTypes.PANEL_ASSIGNMENT_HOURS])
	for slot in slots:
		_push_translation_notice(case_data, str(slot.get("user_id", "")), "panel_assigned", "Bạn nhận một suất hội đồng mù cho vụ '%s' (%s). Hạn bỏ phiếu: %dh trong mục Ca của tôi. Danh tính các thành viên được ẩn." % [str(case_data.get("story_title", "Tác phẩm")), ReportCenterTypes.tier_short(int(slot.get("tier", 1))), ReportCenterTypes.PANEL_ASSIGNMENT_HOURS], true)
	return true


# ---------------------------------------------------------------- hội đồng mù

## Lập kế hoạch hội đồng mù theo đúng tỷ lệ cấp chứng chỉ ĐƠN NGỮ của ngôn ngữ vụ
# việc: floor(40%% Cấp 1) + floor(30%% Cấp 2) + floor(10%% Cấp 3); nếu cộng đồng
# chưa có ai Cấp 2 và Cấp 3 thì floor(60%% Cấp 1). Luôn floor, không đảm bảo số
# tối thiểu. Loại người tố cáo, tác giả/dịch giả, người bị treo ca, người không
# còn ACTIVE. Roster chọn xác định theo hash mã vụ và đóng băng suốt vụ.
func _panel_plan(case_data: Dictionary) -> Dictionary:
	var language := case_language(case_data)
	var census := moderator_census(language)
	var excluded := _panel_excluded(case_data)
	var pool1 := _panel_pool(census.get("tier1", []), excluded)
	var pool2 := _panel_pool(census.get("tier2", []), excluded)
	var pool3 := _panel_pool(census.get("tier3", []), excluded)
	var seed_value := absi(str(case_data.get("id", "")).hash())
	var picks: Array = []
	if pool2.is_empty() and pool3.is_empty():
		picks.append_array(_pick_panel(pool1, int(floor(float(pool1.size()) * ReportCenterTypes.PANEL_TIER1_ONLY_RATIO)), 1, seed_value))
	else:
		picks.append_array(_pick_panel(pool1, int(floor(float(pool1.size()) * ReportCenterTypes.PANEL_TIER1_RATIO)), 1, seed_value))
		picks.append_array(_pick_panel(pool2, int(floor(float(pool2.size()) * ReportCenterTypes.PANEL_TIER2_RATIO)), 2, seed_value + 7))
		picks.append_array(_pick_panel(pool3, int(floor(float(pool3.size()) * ReportCenterTypes.PANEL_TIER3_RATIO)), 3, seed_value + 13))
	if picks.is_empty():
		return {"ok": false, "language": language, "slots": [], "message": "Chưa thể lập hội đồng mù: không còn kiểm duyệt viên đủ điều kiện cho ngôn ngữ %s sau khi loại người tố cáo, tác giả/dịch giả và người bị treo ca." % language.to_upper()}
	return {"ok": true, "language": language, "slots": picks, "message": ""}


func _panel_excluded(case_data: Dictionary) -> Dictionary:
	var excluded := {}
	for raw_reporter in case_data.get("reporters", []):
		if typeof(raw_reporter) == TYPE_DICTIONARY:
			var reporter_id := str(raw_reporter.get("user_id", ""))
			if not reporter_id.is_empty():
				excluded[reporter_id] = true
	for party_key in ["author_user_id", "translator_user_id"]:
		var party_id := str(case_data.get(party_key, "")).strip_edges()
		if not party_id.is_empty():
			excluded[party_id] = true
	return excluded


func _panel_pool(raw_ids: Array, excluded: Dictionary) -> Array:
	var out: Array = []
	for raw_id in raw_ids:
		var user_id := str(raw_id).strip_edges()
		if user_id.is_empty() or excluded.has(user_id) or out.has(user_id):
			continue
		if not _panel_member_available(user_id):
			continue
		out.append(user_id)
	out.sort()
	return out


func _panel_member_available(user_id: String) -> bool:
	if rank == null:
		return true
	if rank.status_for(user_id) != ModeratorRankTypes.STATUS_ACTIVE:
		return false
	return not rank.is_shift_suspended(user_id)


func _pick_panel(pool: Array, count: int, tier_value: int, seed_value: int) -> Array:
	var ordered := pool.duplicate()
	ordered.sort_custom(func(a, b) -> bool:
		return _panel_key(seed_value, str(a)) < _panel_key(seed_value, str(b))
	)
	var out: Array = []
	for index in mini(count, ordered.size()):
		out.append({"user_id": str(ordered[index]), "tier": tier_value})
	return out


func _panel_key(seed_value: int, user_id: String) -> int:
	return absi(("%d|%s" % [seed_value, user_id]).hash())


func has_panel(case_data: Dictionary) -> bool:
	return not (l1_of(case_data).get("panel", []) as Array).is_empty()


func panel_slots(case_data: Dictionary) -> Array:
	var raw: Variant = l1_of(case_data).get("panel", [])
	return raw if typeof(raw) == TYPE_ARRAY else []


## Suất đang mở gần nhất của một kiểm duyệt viên trong hội đồng (trống nếu không có).
func panel_open_slot_for(case_data: Dictionary, user_id: String) -> Dictionary:
	if user_id.is_empty():
		return {}
	for slot_value in panel_slots(case_data):
		if typeof(slot_value) != TYPE_DICTIONARY:
			continue
		var slot: Dictionary = slot_value
		if str(slot.get("user_id", "")) == user_id and str(slot.get("state", "")) == "open":
			return slot
	return {}


func _panel_open_count(case_data: Dictionary) -> int:
	var count := 0
	for slot_value in panel_slots(case_data):
		if typeof(slot_value) == TYPE_DICTIONARY and str((slot_value as Dictionary).get("state", "")) == "open":
			count += 1
	return count


func _panel_size(case_data: Dictionary) -> int:
	var l1 := l1_of(case_data)
	var panel_size := int(l1.get("panel_size", 0))
	return panel_size if panel_size > 0 else panel_slots(case_data).size()


func _panel_valid_votes(case_data: Dictionary) -> int:
	var count := 0
	for vote in l1_votes(case_data):
		if not bool(vote.get("invalid", false)):
			count += 1
	return count


## Ngưỡng dự phòng: ≥ 2/3 số suất hội đồng (làm tròn lên) và ≥ 60%% phiếu hợp lệ.
func _panel_participation_required(case_data: Dictionary) -> int:
	var panel_size := _panel_size(case_data)
	return int(ceil(float(panel_size) * float(ReportCenterTypes.PANEL_FALLBACK_PARTICIPATION_NUMERATOR) / float(ReportCenterTypes.PANEL_FALLBACK_PARTICIPATION_DENOMINATOR)))


func _panel_meets_threshold(case_data: Dictionary) -> bool:
	var votes := l1_votes(case_data)
	if votes.is_empty():
		return false
	var valid := _panel_valid_votes(case_data)
	if valid < _panel_participation_required(case_data):
		return false
	return float(valid) * 100.0 >= float(votes.size()) * float(ReportCenterTypes.PANEL_FALLBACK_VALID_VOTE_PERCENT)


func _mark_panel_slot_voted(l1: Dictionary, user_id: String, at: int) -> void:
	for slot_value in l1.get("panel", []):
		if typeof(slot_value) != TYPE_DICTIONARY:
			continue
		var slot: Dictionary = slot_value
		if str(slot.get("user_id", "")) == user_id and str(slot.get("state", "")) == "open":
			slot["state"] = "voted"
			slot["voted_at"] = at
			return


func _panel_max_due(l1: Dictionary) -> int:
	var due := 0
	for slot_value in l1.get("panel", []):
		if typeof(slot_value) != TYPE_DICTIONARY:
			continue
		var slot: Dictionary = slot_value
		if str(slot.get("state", "")) == "open":
			due = maxi(due, int(slot.get("due_at", 0)))
	return due


## Xử lý tick cho vụ hội đồng mù: quá hạn 24h thì treo "Ca của tôi" của kiểm duyệt
# viên 7 ngày (cộng dồn, cap 30 ngày), chuyển suất cho người khác (tối đa 3 lần
# chuyển/vụ); khi không còn suất mở thì kết luận hoặc treo vụ thiếu hội đồng.
func _process_panel_due(case_data: Dictionary, now: int) -> bool:
	var l1 := l1_of(case_data)
	var slots: Array = l1.get("panel", [])
	var case_id := str(case_data.get("id", ""))
	var dirty := false
	for slot_value in slots:
		if typeof(slot_value) != TYPE_DICTIONARY:
			continue
		var slot: Dictionary = slot_value
		if str(slot.get("state", "")) != "open" or now < int(slot.get("due_at", 0)):
			continue
		slot["state"] = "timed_out"
		slot["timed_out_at"] = now
		dirty = true
		var uid := str(slot.get("user_id", ""))
		if rank != null:
			rank.suspend_shift_for(uid, ReportCenterTypes.PANEL_LATE_SUSPEND_DAYS, ReportCenterTypes.PANEL_LATE_SUSPEND_CAP_DAYS, now)
			if uid == current_user_id:
				rank.close_assignment(case_id, "lapsed")
		_timeline(case_data, "panel_late", "Một suất hội đồng %s không hoàn thành trong %dh: phiếu bị loại khỏi suất đó, Ca của tôi của kiểm duyệt viên này bị treo %d ngày, đơn được chuyển người khác." % [ReportCenterTypes.tier_short(int(slot.get("tier", 1))), ReportCenterTypes.PANEL_ASSIGNMENT_HOURS, ReportCenterTypes.PANEL_LATE_SUSPEND_DAYS], now)
	var reassignments := int(l1.get("reassignments", 0))
	var used := {}
	for slot_value in slots:
		if typeof(slot_value) == TYPE_DICTIONARY:
			used[str((slot_value as Dictionary).get("user_id", ""))] = true
	for slot_value in slots:
		if reassignments >= ReportCenterTypes.PANEL_MAX_REASSIGNMENTS:
			break
		if typeof(slot_value) != TYPE_DICTIONARY:
			continue
		var slot: Dictionary = slot_value
		if str(slot.get("state", "")) != "timed_out" or bool(slot.get("replaced", false)):
			continue
		var replacement := _panel_replacement(case_data, clampi(int(slot.get("tier", 1)), 1, 3), used, now, reassignments + 1)
		if replacement.is_empty():
			continue
		reassignments += 1
		used[str(replacement.get("user_id", ""))] = true
		slot["replaced"] = true
		slots.append(replacement)
		dirty = true
		_timeline(case_data, "panel_reassign", "Suất hội đồng quá hạn được chuyển cho kiểm duyệt viên khác (lần %d/%d), hạn %dh mới từ %s." % [reassignments, ReportCenterTypes.PANEL_MAX_REASSIGNMENTS, ReportCenterTypes.PANEL_ASSIGNMENT_HOURS, _date_text(int(replacement.get("due_at", 0)))], now)
	l1["panel"] = slots
	l1["reassignments"] = reassignments
	var next_due := _panel_max_due(l1)
	if next_due > 0:
		l1["deadline"] = next_due
	case_data["l1"] = l1
	if _panel_settle_if_done(case_data, now):
		return true
	return dirty


func _panel_replacement(case_data: Dictionary, tier_value: int, used: Dictionary, now: int, round_value: int) -> Dictionary:
	var census := moderator_census(case_language(case_data))
	var excluded := _panel_excluded(case_data)
	var tier_order: Array = [tier_value]
	for other in [1, 2, 3]:
		if other != tier_value:
			tier_order.append(other)
	for tier_probe in tier_order:
		for raw_id in census.get("tier%d" % tier_probe, []):
			var user_id := str(raw_id)
			if user_id.is_empty() or used.has(user_id) or excluded.has(user_id):
				continue
			if not _panel_member_available(user_id):
				continue
			return {
				"user_id": user_id,
				"tier": tier_probe,
				"anon_code": ModeratorRankEngine.session_code(str(case_data.get("id", "")), user_id, tier_probe),
				"assigned_at": now,
				"due_at": now + ReportCenterTypes.PANEL_ASSIGNMENT_HOURS * 3600,
				"state": "open",
				"round": round_value
			}
	return {}


## Khi mọi suất đã có kết cục (bỏ phiếu hoặc hết hạn không còn nguồn thay thế):
# đủ ngưỡng → kết luận theo đồng thuận hiện hành; không đủ → treo vụ, hoàn cọc,
# cho tố cáo lại sau 30 ngày.
func _panel_settle_if_done(case_data: Dictionary, now: int) -> bool:
	if not has_panel(case_data) or ReportCenterTypes.is_resolved(case_data):
		return false
	if _panel_open_count(case_data) > 0:
		return false
	if _panel_meets_threshold(case_data):
		_close_l1(case_data, l1_close_verdict(case_data), now)
	else:
		_fail_panel_quorum(case_data, now)
	return true


func _fail_panel_quorum(case_data: Dictionary, now: int) -> void:
	_dismiss_low_votes(case_data, now, true)
	var case_id := str(case_data.get("id", ""))
	case_data["status"] = ReportCenterTypes.STATUS_QUORUM_SUSPENDED
	case_data["reopen_after"] = now + ReportCenterTypes.QUORUM_FAIL_REOPEN_DAYS * 86400
	_timeline(case_data, "quorum_suspended", "Không đủ hội đồng kết luận sau %d lần chuyển suất: vụ bị treo, cọc %s INK được hoàn về ví người tố cáo; có thể tố cáo lại sau %s." % [
		ReportCenterTypes.PANEL_MAX_REASSIGNMENTS,
		UiKit.token(ReportCenterTypes.REPORT_DEPOSIT_INK),
		_date_text(int(case_data.get("reopen_after", 0)))
	], now)
	_append_ledger("quorum_suspended", "Treo vụ · không đủ hội đồng · %s" % str(case_data.get("story_title", "")), 0.0, case_id, "Hội đồng mù không đạt ngưỡng 2/3 số suất và 60%% phiếu hợp lệ; đã hoàn cọc tố cáo.")


func _close_l1(case_data: Dictionary, result_verdict: String, now: int) -> void:
	var l1 := l1_of(case_data)
	l1["closed_at"] = now
	l1["result"] = result_verdict
	l1["consensus_permille"] = int(consensus(case_data).get("ratio_permille", 0))
	var tie := ReportCenterEngine.tie_break(valid_l1_votes(case_data))
	l1["tie"] = bool(tie.get("tie", false))
	l1["tie_resolution"] = str(tie.get("resolution", ""))
	l1["deciding_tier"] = int(tie.get("tier", 0))
	case_data["l1"] = l1
	if result_verdict == ReportCenterTypes.VERDICT_INCONCLUSIVE:
		_begin_independent_review(case_data, now)
		return
	# Vụ bản dịch không bao giờ đi qua bước tác giả khiếu nại hay _finalize:
	# vi phạm → dịch giả 72h; không vi phạm → đóng sạch, không chuyển tác giả.
	if ReportCenterTypes.is_translation(case_data):
		if result_verdict == ReportCenterTypes.VERDICT_VIOLATION:
			_confirm_translation_violation(case_data, now)
		else:
			_close_translation_clean(case_data, now)
		return
	if result_verdict == ReportCenterTypes.VERDICT_VIOLATION:
		case_data["stage"] = ReportCenterTypes.STAGE_APPEAL
		case_data["status"] = ReportCenterTypes.STATUS_L1_APPROVED
		var appeal := appeal_of(case_data)
		if str(appeal.get("state", ReportCenterTypes.APPEAL_NONE)) == ReportCenterTypes.APPEAL_NONE:
			appeal["state"] = ReportCenterTypes.APPEAL_OPEN
			appeal["deposit_ink"] = ReportCenterTypes.APPEAL_DEPOSIT_INK
			appeal["requested_at"] = now
			appeal["deadline"] = now + ReportCenterTypes.APPEAL_WINDOW_HOURS * 3600
			case_data["appeal"] = appeal
		var case_id := str(case_data.get("id", ""))
		_append_ledger("l1_approved", "Cấp 1 chấp thuận · %s" % str(case_data.get("story_title", "")), 0.0, case_id, "Đồng thuận %d%% · đã gửi tác giả, mở hạn khiếu nại 72h; chưa chia INK." % int(l1["consensus_permille"] / 10))
		case_data["appeal_notice_deadline"] = int(appeal.get("deadline", 0))
		_timeline(case_data, "author_appeal_open", "Tác giả nhận kết luận Cấp 1 và có 72 giờ để khiếu nại bằng cọc 100 INK; chưa chia thưởng.", now)
		_push_translation_notice(case_data, str(case_data.get("author_user_id", "")), "appeal_open", "Kết luận Cấp 1 xác định tác phẩm vi phạm. Bạn có 72 giờ để khiếu nại bằng cọc 100 INK; nếu không khiếu nại trong hạn, vụ việc sẽ chốt và xử lý quỹ.")
	else:
		_finalize(case_data, ReportCenterTypes.VERDICT_CLEAN, now)


func _begin_independent_review(case_data: Dictionary, now: int) -> void:
	var plan := _review_plan(case_data, false)
	if not bool(plan.get("ok", false)):
		_finalize_inconclusive(case_data, now, "Không thể lập hội đồng độc lập đủ điều kiện.")
		return
	var appeal := ReportCenterData._empty_appeal()
	appeal["reason"] = "Lượt xét độc lập do kết quả Cấp 1 chưa đạt ngưỡng 90%."
	appeal["evidence"] = "Đối chiếu độc lập hồ sơ và bằng chứng đã nộp trong vụ tố cáo."
	case_data["appeal"] = appeal
	if not _start_review(case_data, now, false, plan):
		_finalize_inconclusive(case_data, now, "Không còn kiểm duyệt viên độc lập đủ điều kiện.")
		return
	appeal = appeal_of(case_data)
	appeal["review_mode"] = ReportCenterTypes.REVIEW_MODE_INDEPENDENT
	case_data["appeal"] = appeal
	case_data["independent_review_started_at"] = now
	case_data["status"] = ReportCenterTypes.STATUS_APPEAL_REVIEW
	_timeline(case_data, "independent_review_open", "Kết quả L1 chưa đạt ngưỡng 90% cho một trong hai phía; mở đúng một lượt xét độc lập không thu cọc khiếu nại.", now)


func _archive_independent_review(case_data: Dictionary, outcome: Dictionary, now: int) -> void:
	var review := appeal_of(case_data).duplicate(true)
	review["decided_at"] = now
	review["result"] = str(outcome.get("verdict", ReportCenterTypes.VERDICT_INCONCLUSIVE))
	review["outcome"] = outcome.duplicate(true)
	review["mode"] = ReportCenterTypes.REVIEW_MODE_INDEPENDENT
	case_data["independent_review"] = review
	case_data["appeal"] = ReportCenterData._empty_appeal()


func _finish_independent_review(case_data: Dictionary, now: int) -> void:
	var outcome := review_outcome(case_data)
	var verdict := str(outcome.get("verdict", ReportCenterTypes.VERDICT_INCONCLUSIVE))
	_archive_independent_review(case_data, outcome, now)
	if verdict == ReportCenterTypes.VERDICT_INCONCLUSIVE:
		_finalize_inconclusive(case_data, now, "Lượt xét độc lập vẫn không đạt ngưỡng 90% cho bất kỳ kết luận nào.")
		return
	_close_l1(case_data, verdict, now)


func _finalize_inconclusive(case_data: Dictionary, now: int, reason: String) -> void:
	if ReportCenterTypes.is_resolved(case_data):
		return
	var case_id := str(case_data.get("id", ""))
	var case_title := str(case_data.get("story_title", "Tác phẩm"))
	var refund_paid := 0.0
	var refund_pending := 0.0
	for raw_reporter in case_data.get("reporters", []):
		if typeof(raw_reporter) != TYPE_DICTIONARY:
			continue
		var reporter: Dictionary = raw_reporter
		if bool(reporter.get("settled", false)) and not bool(reporter.get("refund_pending", false)):
			continue
		var refund := _refund_reporter_deposit(
			reporter,
			case_id,
			"Hoàn cọc tố cáo · %s" % case_title,
			reason,
			now
		)
		refund_paid = snappedf(refund_paid + float(refund.get("credited_ink", 0.0)), 0.01)
		refund_pending = snappedf(refund_pending + float(refund.get("pending_ink", 0.0)), 0.01)
	for vote in all_votes(case_data):
		if bool(vote.get("simulated", false)) or bool(vote.get("settled", false)):
			continue
		var voter_user := str(vote.get("user_id", ""))
		var stake := snappedf(float(vote.get("stake_ink", ReportCenterTypes.MODERATION_STAKE_INK)), 0.01)
		var voter_wallet: Variant = wallet_for_user(voter_user)
		var refunded := false
		if voter_wallet != null and voter_wallet.has_method("release_moderation_stake"):
			var refund: Dictionary = voter_wallet.release_moderation_stake(stake, "Hoàn cọc kiểm duyệt · %s" % case_title, reason, case_id)
			refunded = bool(refund.get("ok", false)) and (
				float(refund.get("amount_ink", 0.0)) >= stake - 0.005 or bool(refund.get("already_refunded", false))
			)
		vote["neutral"] = true
		vote["refund_expected"] = true
		vote["refund_pending"] = not refunded
		vote["settled"] = refunded
		if refunded:
			refund_paid = snappedf(refund_paid + stake, 0.01)
		else:
			refund_pending = snappedf(refund_pending + stake, 0.01)
	case_data["stage"] = ReportCenterTypes.STAGE_DONE
	case_data["status"] = ReportCenterTypes.STATUS_INCONCLUSIVE
	case_data["settled_at"] = now
	case_data["reopen_after"] = now + ReportCenterTypes.NEUTRAL_REOPEN_DAYS * 86400
	case_data["refund_paid_ink"] = refund_paid
	case_data["refund_pending_ink"] = refund_pending
	case_data["reconciliation_pending_ink"] = refund_pending
	case_data["settlement_status"] = "pending_reconciliation" if refund_pending > 0.005 else "settled"
	case_data["report_removed"] = true
	_remove_store_report(case_id)
	var record := {
		"verdict": ReportCenterTypes.VERDICT_INCONCLUSIVE,
		"neutral": true,
		"reason": reason,
		"at": now,
		"reopen_after": int(case_data["reopen_after"]),
		"refund_paid_ink": refund_paid,
		"refund_pending_ink": refund_pending,
		"story_kept_active": true,
		"penalty_split_ink": 0.0,
		"rank_scoring": false
	}
	case_data["final"] = record
	case_data["resolution"] = record
	_timeline(case_data, "neutral_resolution", "Kết thúc trung lập: hoàn cọc tố cáo/kiểm duyệt, không chia quỹ phạt, không chấm điểm phiếu; tác phẩm giữ hoạt động. Chỉ gửi vụ mới sau 30 ngày và bằng chứng mới.", now)
	_append_ledger("neutral_resolution", "Kết thúc trung lập · %s" % case_title, 0.0, case_id, reason)


func _extend_funnel(case_data: Dictionary, next_deadline: int, now: int) -> void:
	var l1 := l1_of(case_data)
	var extension_count := ReportCenterEngine.funnel_extension_count(l1) + 1
	l1["extension_count"] = extension_count
	l1["deadline"] = next_deadline
	case_data["l1"] = l1
	case_data["status"] = ReportCenterTypes.STATUS_L1_EXTENDED
	_append_ledger(
		"l1_extend",
		"Gia hạn phễu 48h · %s" % str(case_data.get("story_title", "")),
		0.0,
		str(case_data.get("id", "")),
		"Sau 48h mới có %d/%d phiếu hợp lệ · gia hạn lần %d/%d (duy nhất), giữ nguyên phiếu đã bỏ." % [
			l1_votes(case_data).size(),
			ReportCenterTypes.FUNNEL_MIN_VOTES,
			extension_count,
			ReportCenterTypes.FUNNEL_MAX_EXTENSIONS
		]
	)


func _dismiss_low_votes(case_data: Dictionary, now: int, panel_quorum: bool = false) -> void:
	var case_id := str(case_data.get("id", ""))
	var case_title := str(case_data.get("story_title", "Tác phẩm"))
	var votes := l1_votes(case_data)
	var plan := ReportCenterEngine.dismissal_plan(case_data.get("reporters", []), votes)
	var user_lines: Array = []
	var user_payout := 0.0
	var reporter_refunded := 0.0
	var reporter_pending := 0.0
	for reporter in case_data.get("reporters", []):
		if typeof(reporter) != TYPE_DICTIONARY or bool(reporter.get("settled", false)) or bool(reporter.get("simulated", false)):
			continue
		var reporter_user := str(reporter.get("user_id", ""))
		var deposit := snappedf(float(reporter.get("deposit_ink", ReportCenterTypes.REPORT_DEPOSIT_INK)), 0.01)
		var refund_result := _refund_reporter_deposit(
			reporter,
			case_id,
			"Hoàn cọc tố cáo · %s" % case_title,
			"Vụ bị gỡ vì thiếu phiếu kiểm duyệt sau 48h và một lần gia hạn." if not panel_quorum else "Hội đồng mù không đủ phiếu kết luận sau 3 lần chuyển suất.",
			now
		)
		var credited := snappedf(float(refund_result.get("credited_ink", 0.0)), 0.01)
		var pending := snappedf(float(refund_result.get("pending_ink", 0.0)), 0.01)
		reporter_refunded = snappedf(reporter_refunded + credited, 0.01)
		reporter_pending = snappedf(reporter_pending + pending, 0.01)
		if reporter_user == current_user_id and credited > 0.0:
			user_payout = snappedf(user_payout + credited, 0.01)
			user_lines.append({"label": "Hoàn cọc tố cáo · Độc giả ẩn danh", "amount_ink": credited})
		if credited > 0.0:
			_append_ledger("report_refund", "Hoàn cọc tố cáo (thiếu phiếu) · %s" % case_title, credited, case_id, "Độc giả ẩn danh · hoàn 100%% cọc %s INK, đã cộng về ví." % UiKit.token(deposit))
		if pending > 0.0:
			_append_ledger("report_refund_pending", "Chờ hoàn cọc tố cáo (thiếu phiếu) · %s" % case_title, 0.0, case_id, "Chưa cộng được %s INK vào ví người tố cáo; hệ thống sẽ tự đối soát lại." % UiKit.token(pending))
	for vote in votes:
		if bool(vote.get("settled", false)):
			continue
		var voter_user := str(vote.get("user_id", ""))
		var voter_wallet: Variant = wallet_for_user(voter_user)
		var tier := int(vote.get("tier", 1))
		var stake := float(vote.get("stake_ink", ReportCenterTypes.MODERATION_STAKE_INK))
		if voter_wallet != null and voter_wallet.has_method("release_moderation_stake"):
			var stake_refund: Dictionary = voter_wallet.release_moderation_stake(stake, "Hoàn cọc kiểm duyệt · %s" % case_title, "Vụ bị gỡ vì thiếu phiếu; hoàn 100%% cọc kiểm duyệt.", case_id)
			if voter_user == current_user_id and bool(stake_refund.get("ok", false)):
				user_payout = snappedf(user_payout + stake, 0.01)
				user_lines.append({"label": "Hoàn cọc kiểm duyệt · %s" % str(vote.get("anon_code", "ẩn danh")), "amount_ink": stake})
		_append_ledger("moderation_refund", "Hoàn cọc kiểm duyệt (thiếu phiếu) · %s" % case_title, stake, case_id, "%s · Cấp %d · vụ gỡ trước khi chốt." % [str(vote.get("anon_code", "ẩn danh")), tier])
		vote["settled"] = true
	var l1 := l1_of(case_data)
	l1["closed_at"] = now
	l1["result"] = ""
	case_data["l1"] = l1
	case_data["stage"] = ReportCenterTypes.STAGE_DONE
	case_data["status"] = ReportCenterTypes.STATUS_DISMISSED
	case_data["dismissed_at"] = now
	case_data["deposit_state"] = "Đang giữ · chu kỳ 90 ngày"
	case_data["refund_paid_ink"] = reporter_refunded
	case_data["refund_pending_ink"] = reporter_pending
	var record := {
		"verdict": "",
		"dismissed": true,
		"at": now,
		"plan": {},
		"user_lines": user_lines,
		"user_payout_ink": user_payout,
		"vote_count": votes.size(),
		"refund_total_ink": float(plan.get("total_refund_ink", 0.0)),
		"refund_paid_ink": reporter_refunded,
		"refund_pending_ink": reporter_pending
	}
	case_data["final"] = record
	case_data["resolution"] = record
	_append_ledger(
		"funnel_dismissed",
		"%s · %s" % ["Treo vụ (không đủ hội đồng)" if panel_quorum else "Gỡ vụ khỏi trung tâm", case_title],
		0.0,
		case_id,
		"Hội đồng mù không đạt quorum 2/3 số suất và 60%% phiếu hợp lệ · hoàn cọc tố cáo và cọc kiểm duyệt, không chốt vi phạm."
		if panel_quorum else
		"Chỉ %d/%d phiếu sau 48h + gia hạn 48h · hoàn cọc tố cáo và cọc kiểm duyệt, không chốt vi phạm." % [votes.size(), ReportCenterTypes.FUNNEL_MIN_VOTES]
	)


func _expire_collection(case_data: Dictionary, now: int) -> void:
	var case_id := str(case_data.get("id", ""))
	var case_title := str(case_data.get("story_title", "Tác phẩm"))
	var user_lines: Array = []
	var user_payout := 0.0
	var refunded_total := 0.0
	var pending_total := 0.0
	for raw_reporter in case_data.get("reporters", []):
		if typeof(raw_reporter) != TYPE_DICTIONARY:
			continue
		var reporter: Dictionary = raw_reporter
		if bool(reporter.get("simulated", false)):
			continue
		if bool(reporter.get("settled", false)) and not bool(reporter.get("refund_pending", false)):
			continue
		var reporter_user := str(reporter.get("user_id", ""))
		var refund_result := _refund_reporter_deposit(
			reporter,
			case_id,
			"Hoàn cọc tố cáo · %s" % case_title,
			"Quá 30 ngày chưa đủ 5 độc giả tố cáo.",
			now
		)
		var credited := snappedf(float(refund_result.get("credited_ink", 0.0)), 0.01)
		var pending := snappedf(float(refund_result.get("pending_ink", 0.0)), 0.01)
		refunded_total = snappedf(refunded_total + credited, 0.01)
		pending_total = snappedf(pending_total + pending, 0.01)
		if reporter_user == current_user_id and credited > 0.0:
			user_payout = snappedf(user_payout + credited, 0.01)
			user_lines.append({"label": "Hoàn cọc tố cáo · Độc giả ẩn danh", "amount_ink": credited})
		if credited > 0.0:
			_append_ledger("report_refund", "Hoàn cọc do quá hạn gom · %s" % case_title, credited, case_id, "Độc giả ẩn danh · chưa đủ 5 độc giả trong 30 ngày; đã cộng về ví.")
		if pending > 0.0:
			_append_ledger("report_refund_pending", "Chờ hoàn cọc quá hạn gom · %s" % case_title, 0.0, case_id, "Chưa cộng được %s INK vào ví người tố cáo; hệ thống sẽ tự đối soát lại." % UiKit.token(pending))
	case_data["stage"] = ReportCenterTypes.STAGE_DONE
	case_data["status"] = ReportCenterTypes.STATUS_EXPIRED
	case_data["deposit_state"] = "Đang giữ · chu kỳ 90 ngày"
	case_data["refund_paid_ink"] = refunded_total
	case_data["refund_pending_ink"] = pending_total
	case_data["final"] = {
		"verdict": "",
		"expired": true,
		"at": now,
		"plan": {},
		"user_lines": user_lines,
		"user_payout_ink": user_payout,
		"refund_total_ink": refunded_total,
		"refund_pending_ink": pending_total
	}
	case_data["resolution"] = case_data["final"]


## Hoàn cọc 20 INK về đúng ví của người tố cáo qua wallet_for_user(), tránh bỏ sót
# khi tài khoản đang đăng nhập khác với người gửi tố cáo.
func _refund_reporter_deposit(reporter: Dictionary, case_id: String, wallet_label: String, wallet_detail: String, now: int, refund_reason: String = "") -> Dictionary:
	var reporter_user := str(reporter.get("user_id", ""))
	var deposit := snappedf(float(reporter.get("deposit_ink", ReportCenterTypes.REPORT_DEPOSIT_INK)), 0.01)
	reporter["name"] = "Độc giả ẩn danh"
	if bool(reporter.get("simulated", false)):
		# Suất tố cáo mô phỏng không có ví thật: không ghi nợ hoàn cọc.
		reporter["settled"] = true
		reporter["refunded"] = false
		reporter["wallet_refunded"] = false
		reporter["refund_pending"] = false
		reporter["refund_paid_ink"] = 0.0
		reporter["refund_pending_ink"] = 0.0
		return {"wallet_refunded": false, "refunded": false, "credited_ink": 0.0, "pending_ink": 0.0}
	var reporter_wallet: Variant = wallet_for_user(reporter_user)
	var credited := 0.0
	var wallet_refunded := deposit <= 0.0
	if deposit > 0.0 and reporter_wallet != null and reporter_wallet.has_method("release_report_deposit"):
		var release: Dictionary = reporter_wallet.release_report_deposit(deposit, wallet_label, wallet_detail, case_id)
		credited = snappedf(float(release.get("amount_ink", 0.0)), 0.01)
		if bool(release.get("already_refunded", false)):
			credited = deposit
		if credited < deposit:
			credited = maxf(credited, _wallet_report_refund_credited(reporter_wallet, case_id))
		wallet_refunded = credited >= deposit - 0.0001
	elif deposit > 0.0:
		# Chưa tìm thấy ví để cộng: giữ trạng thái chờ thay vì báo đã hoàn.
		credited = maxf(credited, _wallet_report_refund_credited(reporter_wallet, case_id))
		wallet_refunded = credited >= deposit - 0.0001
	var pending := snappedf(maxf(0.0, deposit - credited), 0.01)
	reporter["settled"] = true
	reporter["refund_expected"] = true
	reporter["refunded"] = wallet_refunded
	reporter["wallet_refunded"] = wallet_refunded
	reporter["refund_ink"] = deposit
	reporter["refund_paid_ink"] = credited
	reporter["refund_pending_ink"] = pending
	reporter["refund_pending"] = pending > 0.0
	if wallet_refunded:
		reporter["refunded_at"] = now
	elif int(reporter.get("refund_pending_since", 0)) <= 0:
		reporter["refund_pending_since"] = now
	if not refund_reason.is_empty():
		reporter["refund_reason"] = refund_reason
	return {"wallet_refunded": wallet_refunded, "refunded": wallet_refunded, "credited_ink": credited, "pending_ink": pending}


func _wallet_report_refund_credited(target_wallet: Variant, case_id: String) -> float:
	if target_wallet == null or case_id.is_empty():
		return 0.0
	if target_wallet.has_method("credited_report_refund_for_case"):
		return snappedf(float(target_wallet.credited_report_refund_for_case(case_id)), 0.01)
	var credited := 0.0
	var rows: Variant = target_wallet.get("ledger")
	if typeof(rows) != TYPE_ARRAY:
		return 0.0
	for raw in (rows as Array):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = raw
		if str(entry.get("type", "")) != "report_deposit_refund":
			continue
		if str(entry.get("case_id", "")) != case_id:
			continue
		credited += maxf(0.0, float(entry.get("change", 0.0)))
	return snappedf(credited, 0.01)


## Tổng hợp tiền hoàn cọc tố cáo của một vụ để giao diện nói đúng thực tế.
func case_refund_totals(case_data: Dictionary) -> Dictionary:
	var expected := 0.0
	var refunded := 0.0
	var reporter_count := 0
	var paid_count := 0
	for raw_reporter in case_data.get("reporters", []):
		if typeof(raw_reporter) != TYPE_DICTIONARY:
			continue
		var reporter: Dictionary = raw_reporter
		var deposit := snappedf(float(reporter.get("deposit_ink", ReportCenterTypes.REPORT_DEPOSIT_INK)), 0.01)
		if deposit <= 0.0 or bool(reporter.get("simulated", false)):
			continue
		reporter_count += 1
		expected = snappedf(expected + deposit, 0.01)
		var paid := snappedf(float(reporter.get("refund_paid_ink", 0.0)), 0.01)
		var case_id_text := str(case_data.get("id", ""))
		var reporter_wallet: Variant = wallet_for_user(str(reporter.get("user_id", "")))
		if reporter_wallet != null and reporter_wallet.has_method("credited_report_refund_for_case"):
			# Ví đọc được là nguồn sự thật: chỉ tính tiền thực sự đã cộng vào tài khoản.
			paid = snappedf(float(reporter_wallet.credited_report_refund_for_case(case_id_text)), 0.01)
		if paid >= deposit - 0.0001:
			paid_count += 1
		refunded = snappedf(refunded + minf(deposit, paid), 0.01)
	return {
		"expected_ink": expected,
		"refunded_ink": refunded,
		"pending_ink": snappedf(maxf(0.0, expected - refunded), 0.01),
		"reporter_count": reporter_count,
		"paid_count": paid_count
	}


func _wallet_has_report_settlement(target_wallet: Variant, case_id: String) -> bool:
	if target_wallet == null or case_id.is_empty():
		return false
	var rows: Variant = target_wallet.get("ledger")
	if typeof(rows) != TYPE_ARRAY:
		return false
	for raw in (rows as Array):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = raw
		if str(entry.get("case_id", "")) != case_id:
			continue
		var entry_type := str(entry.get("type", ""))
		if entry_type == "report_deposit_refund" or entry_type == "report_deposit_forfeit":
			return true
	return false


func _active_locked_report_deposit_for_user(user_id: String) -> float:
	if user_id.is_empty():
		return 0.0
	var total := 0.0
	for raw_case in cases:
		if typeof(raw_case) != TYPE_DICTIONARY:
			continue
		var case_data: Dictionary = raw_case
		if ReportCenterTypes.is_resolved(case_data):
			continue
		for raw_reporter in case_data.get("reporters", []):
			if typeof(raw_reporter) != TYPE_DICTIONARY:
				continue
			var reporter: Dictionary = raw_reporter
			if str(reporter.get("user_id", "")) != user_id:
				continue
			if bool(reporter.get("settled", false)) or not bool(reporter.get("locked", false)):
				continue
			total = snappedf(total + maxf(0.0, float(reporter.get("deposit_ink", ReportCenterTypes.REPORT_DEPOSIT_INK))), 0.01)
	return total


## Đối soát các khoản cọc đã đánh dấu hoàn ở Trung tâm tố cáo nhưng trước đó bị bỏ sót
# bước giải phóng khỏi ví của người tố cáo (chỉ hoàn khi cọc còn đang khóa thật).
func _reconcile_unreleased_reporter_refunds() -> int:
	var changes := 0
	var now := _now()
	for raw_case in cases:
		if typeof(raw_case) != TYPE_DICTIONARY:
			continue
		var case_data: Dictionary = raw_case
		if not ReportCenterTypes.is_resolved(case_data):
			continue
		var case_id := str(case_data.get("id", ""))
		var case_title := str(case_data.get("story_title", "Tác phẩm"))
		var status := str(case_data.get("status", ""))
		var detail := "Hoàn cọc tố cáo đã xác nhận."
		if status == ReportCenterTypes.STATUS_EXPIRED:
			detail = "Quá 30 ngày chưa đủ 5 độc giả tố cáo."
		elif status == ReportCenterTypes.STATUS_DISMISSED:
			detail = "Vụ bị gỡ vì thiếu phiếu kiểm duyệt sau 48h và một lần gia hạn."
		elif status == ReportCenterTypes.STATUS_QUORUM_SUSPENDED:
			detail = "Vụ treo vì hội đồng mù không đủ ngưỡng kết luận; hoàn 100% cọc tố cáo."
		elif status == ReportCenterTypes.STATUS_INCONCLUSIVE:
			detail = "Vụ kết thúc trung lập sau lượt xét độc lập; hoàn 100% cọc tố cáo."
		elif bool(case_data.get("story_deleted_by_author", false)):
			detail = "Tác phẩm bị tác giả xóa: hoàn 100% cọc tố cáo."
		var should_refund := bool(case_data.get("story_deleted_by_author", false)) or status == ReportCenterTypes.STATUS_EXPIRED or status == ReportCenterTypes.STATUS_DISMISSED or status == ReportCenterTypes.STATUS_QUORUM_SUSPENDED or status == ReportCenterTypes.STATUS_INCONCLUSIVE
		for raw_reporter in case_data.get("reporters", []):
			if typeof(raw_reporter) != TYPE_DICTIONARY:
				continue
			var reporter: Dictionary = raw_reporter
			if bool(reporter.get("simulated", false)):
				continue
			if not should_refund and not bool(reporter.get("refund_expected", false)):
				continue
			var deposit := snappedf(float(reporter.get("deposit_ink", ReportCenterTypes.REPORT_DEPOSIT_INK)), 0.01)
			if deposit <= 0.0:
				continue
			var reporter_user := str(reporter.get("user_id", ""))
			var reporter_wallet: Variant = wallet_for_user(reporter_user)
			if reporter_wallet == null or not reporter_wallet.has_method("release_report_deposit"):
				# Không có ví để cộng tiền: giữ trạng thái chờ, tuyệt đối không báo đã hoàn.
				if bool(reporter.get("refunded", false)) or bool(reporter.get("wallet_refunded", false)) or not bool(reporter.get("refund_pending", false)):
					reporter["settled"] = true
					reporter["refund_expected"] = true
					reporter["refunded"] = false
					reporter["wallet_refunded"] = false
					reporter["refund_pending"] = true
					reporter["refund_paid_ink"] = 0.0
					reporter["refund_pending_ink"] = deposit
					changes += 1
				continue
			var credited := _wallet_report_refund_credited(reporter_wallet, case_id)
			if credited >= deposit - 0.0001:
				if not bool(reporter.get("wallet_refunded", false)) or not bool(reporter.get("refunded", false)) or bool(reporter.get("refund_pending", false)) or absf(float(reporter.get("refund_paid_ink", 0.0)) - deposit) > 0.005 or float(reporter.get("refund_pending_ink", 0.0)) > 0.005:
					reporter["settled"] = true
					reporter["refund_expected"] = true
					reporter["refunded"] = true
					reporter["wallet_refunded"] = true
					reporter["refund_pending"] = false
					reporter["refund_paid_ink"] = deposit
					reporter["refund_pending_ink"] = 0.0
					if int(reporter.get("refunded_at", 0)) <= 0:
						reporter["refunded_at"] = now
					changes += 1
				continue
			var remaining := snappedf(deposit - credited, 0.01)
			var case_outstanding := snappedf(float(reporter_wallet.report_deposit_locked_leaf), 0.01)
			if reporter_wallet.has_method("report_deposit_outstanding_for_case"):
				case_outstanding = snappedf(float(reporter_wallet.report_deposit_outstanding_for_case(case_id)), 0.01)
			# Chỉ giải phóng phần thực sự còn khóa cho chính vụ này; không đụng cọc của vụ khác.
			var releasable := snappedf(minf(remaining, case_outstanding), 0.01)
			if releasable <= 0.0:
				# Không còn gì để hoàn trong ví: giữ trạng thái chờ, không báo đã hoàn.
				if bool(reporter.get("refunded", false)) or bool(reporter.get("wallet_refunded", false)) or not bool(reporter.get("refund_pending", false)):
					reporter["settled"] = true
					reporter["refund_expected"] = true
					reporter["refunded"] = false
					reporter["wallet_refunded"] = false
					reporter["refund_pending"] = true
					reporter["refund_paid_ink"] = credited
					reporter["refund_pending_ink"] = remaining
					changes += 1
				continue
			var refund: Dictionary = reporter_wallet.release_report_deposit(
				releasable,
				"Hoàn cọc tố cáo · %s" % case_title,
				detail,
				case_id
			)
			var credited_after := _wallet_report_refund_credited(reporter_wallet, case_id)
			var pending := snappedf(maxf(0.0, deposit - credited_after), 0.01)
			reporter["settled"] = true
			reporter["refund_expected"] = true
			reporter["refund_paid_ink"] = credited_after
			reporter["refund_pending_ink"] = pending
			reporter["refund_pending"] = pending > 0.0
			reporter["wallet_refunded"] = pending <= 0.0
			reporter["refunded"] = pending <= 0.0
			if pending <= 0.0 and int(reporter.get("refunded_at", 0)) <= 0:
				reporter["refunded_at"] = now
			if float(refund.get("amount_ink", 0.0)) > 0.0 or pending <= 0.0:
				changes += 1
		var moderation_pending := 0.0
		var moderation_paid := 0.0
		if status == ReportCenterTypes.STATUS_INCONCLUSIVE:
			for vote in all_votes(case_data):
				if not bool(vote.get("refund_expected", false)):
					continue
				var stake := snappedf(float(vote.get("stake_ink", ReportCenterTypes.MODERATION_STAKE_INK)), 0.01)
				var voter_wallet: Variant = wallet_for_user(str(vote.get("user_id", "")))
				if voter_wallet != null and voter_wallet.has_method("credited_moderation_refund_for_case"):
					var credited_vote := snappedf(float(voter_wallet.credited_moderation_refund_for_case(case_id)), 0.01)
					if credited_vote >= stake - 0.005:
						if not bool(vote.get("settled", false)) or bool(vote.get("refund_pending", false)):
							vote["settled"] = true
							vote["refund_pending"] = false
							changes += 1
						moderation_paid = snappedf(moderation_paid + stake, 0.01)
						continue
					if voter_wallet.has_method("release_moderation_stake"):
						var refund_vote: Dictionary = voter_wallet.release_moderation_stake(
							stake,
							"Hoàn cọc kiểm duyệt · %s" % case_title,
							"Kết thúc trung lập; hoàn 100% cọc kiểm duyệt.",
							case_id
						)
						credited_vote = snappedf(float(voter_wallet.credited_moderation_refund_for_case(case_id)), 0.01)
						if bool(refund_vote.get("ok", false)) and credited_vote >= stake - 0.005:
							vote["settled"] = true
							vote["refund_pending"] = false
							moderation_paid = snappedf(moderation_paid + stake, 0.01)
							changes += 1
							continue
				vote["settled"] = false
				vote["refund_pending"] = true
				moderation_pending = snappedf(moderation_pending + stake, 0.01)
		var totals := case_refund_totals(case_data)
		var total_paid := snappedf(float(totals.get("refunded_ink", 0.0)) + moderation_paid, 0.01)
		var total_pending := snappedf(float(totals.get("pending_ink", 0.0)) + moderation_pending, 0.01)
		if absf(float(case_data.get("refund_paid_ink", -1.0)) - total_paid) > 0.005 or absf(float(case_data.get("refund_pending_ink", -1.0)) - total_pending) > 0.005:
			case_data["refund_paid_ink"] = total_paid
			case_data["refund_pending_ink"] = total_pending
			case_data["reconciliation_pending_ink"] = total_pending
			case_data["settlement_status"] = "pending_reconciliation" if total_pending > 0.005 else "settled"
			changes += 1
	return changes


func _review_ready(case_data: Dictionary) -> bool:
	var appeal := appeal_of(case_data)
	var assigned: Array = appeal.get("reviewer_ids", [])
	var original_seats := int(appeal.get("reviewer_seat_count", assigned.size()))
	return ReportCenterEngine.panel_ready(valid_review_votes(case_data).size(), original_seats, review_votes(case_data).size())


func _extend_review(case_data: Dictionary, now: int) -> void:
	var appeal := appeal_of(case_data)
	var reviewer_ids: Array = appeal.get("reviewer_ids", [])
	var original_seats := maxi(1, int(appeal.get("reviewer_seat_count", reviewer_ids.size())))
	var minimum_votes := int(ceil(float(original_seats) * float(ReportCenterTypes.PANEL_FALLBACK_PARTICIPATION_NUMERATOR) / float(ReportCenterTypes.PANEL_FALLBACK_PARTICIPATION_DENOMINATOR)))
	var valid_votes := valid_review_votes(case_data)
	var added: Array = []
	var used: Dictionary = {}
	for raw_user_id in reviewer_ids:
		used[str(raw_user_id)] = true
	for vote in review_votes(case_data):
		var user_id := str(vote.get("user_id", ""))
		if not user_id.is_empty():
			used[user_id] = true
	var reassignments := int(appeal.get("review_reassignments", 0))
	var missing_votes := maxi(0, minimum_votes - valid_votes.size())
	if missing_votes > 0 and reassignments < ReportCenterTypes.PANEL_MAX_REASSIGNMENTS:
		var force_tier1 := str(appeal.get("route", "")) == ReportCenterTypes.ROUTE_TIER1_HALF
		var plan := _review_plan(case_data, force_tier1)
		if bool(plan.get("ok", false)):
			for raw_user_id in plan.get("assigned", []):
				var user_id := str(raw_user_id)
				if user_id.is_empty() or used.has(user_id):
					continue
				added.append(user_id)
				used[user_id] = true
				reassignments += 1
				if added.size() >= missing_votes or reassignments >= ReportCenterTypes.PANEL_MAX_REASSIGNMENTS:
					break
	reviewer_ids.append_array(added)
	appeal["reviewer_ids"] = reviewer_ids
	appeal["reviewer_seat_count"] = original_seats
	appeal["review_reassignments"] = reassignments
	appeal["quorum_wait_count"] = int(appeal.get("quorum_wait_count", 0)) + 1
	appeal["deadline"] = now + ReportCenterTypes.REVIEW_WINDOW_HOURS * 3600
	case_data["appeal"] = appeal
	_timeline(case_data, "review_quorum_wait", "Hội đồng xét lại chưa đạt quorum: %d/%d phiếu hợp lệ, cần ít nhất %d; đã giao thêm %d suất và tiếp tục chờ đến %s. Không chốt vụ hoặc tất toán cọc khi thiếu quorum." % [
		valid_votes.size(),
		original_seats,
		minimum_votes,
		added.size(),
		_date_text(int(appeal.get("deadline", 0)))
	], now)


## Lập kế hoạch hội đồng xét lại TRƯỚC khi khóa cọc 100 INK. Tuyển Cấp 2 & 3
# cùng đúng ngôn ngữ nội dung; nếu thiếu một trong hai cấp thì dùng Cấp 1 còn
# lại. Nhóm Cấp 1 quá nhỏ thì giao toàn bộ; không còn ai thì trả ok=false để
# nơi gọi báo lỗi và KHÔNG tạo phiên xét lại chết.
func _review_plan(case_data: Dictionary, force_tier1: bool) -> Dictionary:
	var language := case_language(case_data)
	var excluded := {}
	for reporter in case_data.get("reporters", []):
		if typeof(reporter) == TYPE_DICTIONARY:
			excluded[str(reporter.get("user_id", ""))] = true
	for vote in l1_votes(case_data):
		excluded[str(vote.get("user_id", ""))] = true
	for party_key in ["author_user_id", "translator_user_id"]:
		var party_id := str(case_data.get(party_key, "")).strip_edges()
		if not party_id.is_empty():
			excluded[party_id] = true
	var eligible_tier2 := _exclude_users(_simulation_moderators_for_tier(2, language), excluded)
	var eligible_tier3 := _exclude_users(_simulation_moderators_for_tier(3, language), excluded)
	if not force_tier1 and not eligible_tier2.is_empty() and not eligible_tier3.is_empty():
		return {"ok": true, "route": ReportCenterTypes.ROUTE_TIER23, "assigned": eligible_tier2 + eligible_tier3, "language": language, "message": ""}
	var pool := _exclude_users(_simulation_moderators_for_tier(1, language), excluded)
	if pool.is_empty():
		return {
			"ok": false,
			"route": "",
			"assigned": [],
			"language": language,
			"message": "Chưa có kiểm duyệt viên đủ điều kiện cho vụ này: không còn Cấp 2/Cấp 3 và nhóm Cấp 1 cũng trống sau khi loại người tố cáo, người đã bỏ phiếu Cấp 1, tác giả/dịch giả và người thiếu chứng chỉ ngôn ngữ. Không khóa 100 INK; hãy bổ sung kiểm duyệt viên rồi gửi lại."
		}
	var assigned: Array = pool
	if pool.size() > REVIEW_TIER1_FULL_POOL_MAX:
		var half := ReportCenterEngine.select_half(pool, absi(str(case_data.get("id", "")).hash()))
		if not half.is_empty():
			assigned = half
	return {"ok": true, "route": ReportCenterTypes.ROUTE_TIER1_HALF, "assigned": assigned, "language": language, "message": ""}


func _start_review(case_data: Dictionary, now: int, force_tier1: bool, plan: Dictionary = {}) -> bool:
	var resolved_plan: Dictionary = plan
	if resolved_plan.is_empty():
		resolved_plan = _review_plan(case_data, force_tier1)
	var assigned: Array = resolved_plan.get("assigned", []) if bool(resolved_plan.get("ok", false)) else []
	if assigned.is_empty():
		return false
	var appeal := appeal_of(case_data)
	appeal["state"] = ReportCenterTypes.APPEAL_REVIEWING
	appeal["route"] = str(resolved_plan.get("route", ""))
	appeal["reviewer_ids"] = assigned
	appeal["reviewer_seat_count"] = assigned.size()
	appeal["review_reassignments"] = 0
	appeal["quorum_wait_count"] = 0
	appeal["votes"] = []
	appeal["deadline"] = now + ReportCenterTypes.REVIEW_WINDOW_HOURS * 3600
	case_data["appeal"] = appeal
	case_data["stage"] = ReportCenterTypes.STAGE_REVIEW
	case_data["status"] = ReportCenterTypes.STATUS_APPEAL_REVIEW
	return true


## Cấp bậc thực tế của lá phiếu đang mở. Vòng xét lại đi tuyến Cấp 1 dự phòng
# vẫn là phiếu Cấp 1, không phải Cấp 2 chỉ vì nó nằm ở bước "xét lại".
func review_vote_tier(case_data: Dictionary) -> int:
	var stage := case_stage(case_data)
	if stage == ReportCenterTypes.STAGE_L1:
		return 1
	if stage != ReportCenterTypes.STAGE_REVIEW:
		return maxi(1, stage_tier(stage))
	if str(appeal_of(case_data).get("route", "")) == ReportCenterTypes.ROUTE_TIER1_HALF:
		return 1
	return maxi(1, current_tier())


func _exclude_users(user_ids: Array, excluded: Dictionary) -> Array:
	var out: Array = []
	for raw_id in user_ids:
		var user_id := str(raw_id).strip_edges()
		if user_id.is_empty() or excluded.has(user_id) or out.has(user_id):
			continue
		if rank != null and rank.status_for(user_id) != ModeratorRankTypes.STATUS_ACTIVE:
			continue
		out.append(user_id)
	return out


# ---------------------------------------------------------------- mô phỏng

func simulate_add_reports(case_id: String, count: int = 1) -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if case_stage(case_data) != ReportCenterTypes.STAGE_COLLECT:
		return {"ok": false, "message": "Vụ việc đã qua cửa sổ gom tố cáo."}
	if typeof(case_data.get("reporters", null)) != TYPE_ARRAY:
		case_data["reporters"] = []
	var added := 0
	var index := reporter_count(case_data, false) + 1
	var guard := 0
	while added < count and guard < 50:
		guard += 1
		var reporter_id := "sim_rep_%02d" % index
		index += 1
		if _has_reporter(case_data, reporter_id):
			continue
		case_data["reporters"].append({
			"user_id": reporter_id,
			"name": "Độc giả mô phỏng %d" % index,
			"valid": true,
			"deposit_ink": ReportCenterTypes.REPORT_DEPOSIT_INK,
			"locked": false,
			"settled": false,
			"refunded": false,
			"simulated": true,
			"at": _now()
		})
		added += 1
	_settle_collection_window(case_data, _now())
	_save()
	changed.emit()
	var count_now := reporter_count(case_data, true)
	if case_stage(case_data) != ReportCenterTypes.STAGE_COLLECT:
		return {"ok": true, "message": "Đã thêm %d tố cáo · cửa sổ 30 ngày đã đóng · vụ việc chuyển bước %s." % [added, ReportCenterTypes.stage_label(case_stage(case_data))], "case": case_data}
	if count_now >= ReportCenterTypes.REPORT_THRESHOLD:
		return {"ok": true, "message": "Đã thêm %d tố cáo · hiện %d/%d độc giả · vẫn chờ hết cửa sổ 30 ngày mới mở kiểm duyệt." % [added, count_now, ReportCenterTypes.REPORT_THRESHOLD], "case": case_data}
	return {"ok": true, "message": "Đã thêm %d tố cáo · hiện %d/%d độc giả." % [added, count_now, ReportCenterTypes.REPORT_THRESHOLD], "case": case_data}


func simulate_expire_window(case_id: String) -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if case_stage(case_data) != ReportCenterTypes.STAGE_COLLECT:
		return {"ok": false, "message": "Chỉ vụ đang gom tố cáo mới tua hạn 30 ngày."}
	var now := _now()
	case_data["window_started_at"] = now - (ReportCenterTypes.COLLECTION_WINDOW_DAYS + 1) * 86400
	case_data["window_deadline"] = int(case_data["window_started_at"]) + ReportCenterTypes.COLLECTION_WINDOW_DAYS * 86400
	_settle_collection_window(case_data, now)
	_save()
	changed.emit()
	if case_stage(case_data) == ReportCenterTypes.STAGE_DONE:
		var totals := case_refund_totals(case_data)
		if float(totals.get("pending_ink", 0.0)) > 0.005:
			return {"ok": true, "message": "Đã tua quá 30 ngày · chưa đủ 5 độc giả · đã hoàn %s INK, còn %s INK chờ hoàn về ví người tố cáo." % [UiKit.token(float(totals.get("refunded_ink", 0.0))), UiKit.token(float(totals.get("pending_ink", 0.0)))], "case": case_data}
		return {"ok": true, "message": "Đã tua quá 30 ngày · chưa đủ 5 độc giả · đã hoàn %s INK cho %d người gửi." % [UiKit.token(float(totals.get("refunded_ink", 0.0))), int(totals.get("reporter_count", 0))], "case": case_data}
	if case_stage(case_data) == ReportCenterTypes.STAGE_L1:
		var panel_note := "hội đồng mù Cấp 1 (%dh/phiếu)" % ReportCenterTypes.PANEL_ASSIGNMENT_HOURS if has_panel(case_data) else "phễu Cấp 1 (48h)"
		return {"ok": true, "message": "Đã hết cửa sổ 30 ngày · đủ %d độc giả · chuyển %s." % [reporter_count(case_data, true), panel_note], "case": case_data}
	return {"ok": true, "message": "Đã tua cửa sổ 30 ngày.", "case": case_data}


func simulate_funnel_tick(case_id: String) -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if case_stage(case_data) == ReportCenterTypes.STAGE_COLLECT:
		var missing := maxi(0, ReportCenterTypes.REPORT_THRESHOLD - reporter_count(case_data, true))
		if missing > 0:
			simulate_add_reports(case_id, missing)
		simulate_expire_window(case_id)
	if case_stage(case_data) != ReportCenterTypes.STAGE_L1:
		return {"ok": false, "message": "Vụ việc không ở phiên Cấp 1 để tua hạn."}
	var now := _now()
	var l1 := l1_of(case_data)
	if has_panel(case_data):
		for slot_value in l1.get("panel", []):
			if typeof(slot_value) == TYPE_DICTIONARY and str((slot_value as Dictionary).get("state", "")) == "open":
				(slot_value as Dictionary)["due_at"] = now
		_process_panel_due(case_data, now)
		l1 = l1_of(case_data)
		case_data["l1"] = l1
		_save()
		changed.emit()
		var panel_votes := l1_votes(case_data).size()
		var panel_size := _panel_size(case_data)
		var stage_now := case_stage(case_data)
		if stage_now == ReportCenterTypes.STAGE_APPEAL:
			return {"ok": true, "action": "close", "message": "Tua hạn hội đồng · đủ %d/%d suất · chốt %s · chuyển tác giả khiếu nại." % [panel_votes, panel_size, ReportCenterTypes.verdict_label(str(l1.get("result", "")))], "case": case_data}
		if stage_now == ReportCenterTypes.STAGE_DONE:
			if str(case_data.get("status", "")) == ReportCenterTypes.STATUS_QUORUM_SUSPENDED:
				return {"ok": true, "action": "quorum", "message": "Tua hạn hội đồng · chỉ %d/%d phiếu hợp lệ · treo vụ, hoàn cọc, tố cáo lại sau 30 ngày." % [panel_votes, panel_size], "case": case_data}
			return {"ok": true, "action": "close", "message": "Tua hạn hội đồng · chốt %s." % ReportCenterTypes.verdict_label(str(l1.get("result", ""))), "case": case_data}
		return {"ok": true, "action": "panel", "message": "Tua hạn hội đồng · %d/%d suất đã bỏ phiếu, suất mới được chuyển tiếp." % [panel_votes, panel_size], "case": case_data}
	l1["deadline"] = now
	case_data["l1"] = l1
	var tick := funnel_state(case_data)
	var action := str(tick.get("action", "waiting"))
	var vote_count := l1_votes(case_data).size()
	match action:
		"close":
			var verdict := l1_close_verdict(case_data)
			_close_l1(case_data, verdict, now)
		"extend":
			_extend_funnel(case_data, int(tick.get("next_deadline", now + ReportCenterTypes.FUNNEL_ROUND_HOURS * 3600)), now)
		"dismiss":
			_dismiss_low_votes(case_data, now)
	_save()
	changed.emit()
	var message := "Tua 48h · %d/%d phiếu." % [vote_count, ReportCenterTypes.FUNNEL_MIN_VOTES]
	match action:
		"close":
			message = "Tua 48h · đủ %d phiếu · chốt %s theo đồng thuận %d%%." % [vote_count, ReportCenterTypes.verdict_label(str(l1_of(case_data).get("result", ""))), approval_percent(case_data)]
		"extend":
			message = "Tua 48h · mới %d/%d phiếu · tự gia hạn thêm 48h (lần 1/1), giữ phiếu đã bỏ." % [vote_count, ReportCenterTypes.FUNNEL_MIN_VOTES]
		"dismiss":
			message = "Tua 48h · vẫn %d/%d phiếu sau gia hạn · gỡ vụ, hoàn cọc tố cáo và cọc kiểm duyệt." % [vote_count, ReportCenterTypes.FUNNEL_MIN_VOTES]
	return {"ok": true, "message": message, "action": action, "case": case_data}


func simulate_dismiss_low_votes(case_id: String) -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if case_stage(case_data) == ReportCenterTypes.STAGE_COLLECT:
		var missing := maxi(0, ReportCenterTypes.REPORT_THRESHOLD - reporter_count(case_data, true))
		if missing > 0:
			simulate_add_reports(case_id, missing)
		simulate_expire_window(case_id)
	if case_stage(case_data) != ReportCenterTypes.STAGE_L1:
		return {"ok": false, "message": "Chỉ vụ đang ở phiên Cấp 1 mới gỡ được vì thiếu phiếu."}
	var now := _now()
	var l1 := l1_of(case_data)
	if has_panel(case_data):
		# Mô phỏng hội đồng mù thất bại: mọi suất mở hết hạn, không còn lượt chuyển.
		for slot_value in l1.get("panel", []):
			if typeof(slot_value) == TYPE_DICTIONARY and str((slot_value as Dictionary).get("state", "")) == "open":
				(slot_value as Dictionary)["state"] = "timed_out"
				(slot_value as Dictionary)["replaced"] = true
		l1["reassignments"] = ReportCenterTypes.PANEL_MAX_REASSIGNMENTS
		case_data["l1"] = l1
		var votes_p := l1_votes(case_data).size()
		_panel_settle_if_done(case_data, now)
		_save()
		changed.emit()
		return {"ok": true, "message": "Đã treo vụ · hội đồng mù chỉ có %d phiếu trên tổng %d suất · hoàn cọc tố cáo, tố cáo lại sau 30 ngày." % [votes_p, _panel_size(case_data)], "case": case_data}
	if ReportCenterEngine.funnel_extension_count(l1) == 0:
		_extend_funnel(case_data, now + ReportCenterTypes.FUNNEL_ROUND_HOURS * 3600, now)
	var votes := l1_votes(case_data).size()
	_dismiss_low_votes(case_data, now)
	_save()
	changed.emit()
	return {"ok": true, "message": "Đã gỡ vụ sau 48h + gia hạn · %d/%d phiếu · hoàn 20 INK cho người tố cáo và 100%% cọc kiểm duyệt." % [votes, ReportCenterTypes.FUNNEL_MIN_VOTES], "case": case_data}


func simulate_l1_consensus(case_id: String, verdict: String = ReportCenterTypes.VERDICT_VIOLATION) -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if case_stage(case_data) == ReportCenterTypes.STAGE_COLLECT:
		var missing := maxi(0, ReportCenterTypes.REPORT_THRESHOLD - reporter_count(case_data, true))
		if missing > 0:
			simulate_add_reports(case_id, missing)
		simulate_expire_window(case_id)
	if case_stage(case_data) != ReportCenterTypes.STAGE_L1:
		return {"ok": false, "message": "Vụ việc không ở vòng duyệt Cấp 1."}
	if has_panel(case_data):
		var l1p := l1_of(case_data)
		for slot_value in l1p.get("panel", []):
			if typeof(slot_value) != TYPE_DICTIONARY:
				continue
			var slot: Dictionary = slot_value
			if str(slot.get("state", "")) != "open":
				continue
			var slot_uid := str(slot.get("user_id", ""))
			var slot_votes: Array = l1p.get("votes", [])
			slot_votes.append(_sim_vote(case_data, slot_uid, clampi(int(slot.get("tier", 1)), 1, 3), verdict, "l1"))
			l1p["votes"] = slot_votes
			_mark_panel_slot_voted(l1p, slot_uid, _now())
		case_data["l1"] = l1p
		_panel_settle_if_done(case_data, _now())
		_save()
		changed.emit()
		return {"ok": true, "message": "Hội đồng mù đủ %d/%d suất · đồng thuận vi phạm %d%% · %s." % [
			l1_votes(case_data).size(), _panel_size(case_data), approval_percent(case_data),
			"chuyển tác giả khiếu nại" if case_stage(case_data) == ReportCenterTypes.STAGE_APPEAL else ("treo vụ · không đủ hội đồng" if str(case_data.get("status", "")) == ReportCenterTypes.STATUS_QUORUM_SUSPENDED else ReportCenterTypes.stage_label(case_stage(case_data)))
		], "case": case_data}
	var used := {}
	for vote in l1_votes(case_data):
		used[str(vote.get("user_id", ""))] = true
	var pool := _simulation_moderators_for_tier(1)
	var guard := 0
	while l1_votes(case_data).size() < ReportCenterTypes.FUNNEL_MIN_VOTES and guard < 40:
		guard += 1
		var picked := ""
		for reviewer_id in pool:
			if str(reviewer_id) != current_user_id and not used.has(reviewer_id):
				picked = str(reviewer_id)
				break
		if picked.is_empty():
			picked = "sim_mod_%02d" % guard
		used[picked] = true
		var l1 := l1_of(case_data)
		var votes: Array = l1.get("votes", [])
		votes.append(_sim_vote(case_data, picked, 1, verdict, "l1"))
		l1["votes"] = votes
		case_data["l1"] = l1
	var simulated_decision := l1_decision(case_data)
	if simulated_decision != ReportCenterTypes.VERDICT_INCONCLUSIVE and valid_l1_votes(case_data).size() >= ReportCenterTypes.FUNNEL_MIN_VOTES:
		_close_l1(case_data, simulated_decision, _now())
	_save()
	changed.emit()
	var result_label := "chưa phía nào đạt 90%; chờ thêm phiếu hoặc hết hạn"
	if case_stage(case_data) == ReportCenterTypes.STAGE_APPEAL:
		result_label = "chuyển tác giả khiếu nại"
	elif case_stage(case_data) == ReportCenterTypes.STAGE_REVIEW:
		result_label = "mở lượt xét độc lập" if str(appeal_of(case_data).get("review_mode", "")) == ReportCenterTypes.REVIEW_MODE_INDEPENDENT else "đang xét khiếu nại"
	elif case_stage(case_data) == ReportCenterTypes.STAGE_DONE:
		result_label = "chốt %s" % ReportCenterTypes.verdict_label(str(l1_of(case_data).get("result", "")))
	return {"ok": true, "message": "Phễu đủ %d phiếu · vi phạm %d%% / không vi phạm %d%% · %s." % [
		l1_votes(case_data).size(), approval_percent(case_data), clean_approval_percent(case_data), result_label
	], "case": case_data}


func simulate_appeal(case_id: String, route_hint: String = "") -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if case_stage(case_data) == ReportCenterTypes.STAGE_L1:
		simulate_l1_consensus(case_id, ReportCenterTypes.VERDICT_VIOLATION)
	if case_stage(case_data) != ReportCenterTypes.STAGE_APPEAL:
		return {"ok": false, "message": "Vụ việc chưa ở bước chờ tác giả khiếu nại."}
	if is_author_of(case_data) and wallet_available() >= ReportCenterTypes.APPEAL_DEPOSIT_INK:
		var real := author_appeal(case_id, "Hai tác phẩm khác nhau về cốt truyện và mốc thời gian đăng tải.", "Bản thảo lưu trữ và nhật ký chỉnh sửa kèm mốc thời gian xác thực.")
		if bool(real.get("ok", false)):
			return real
	var appeal := appeal_of(case_data)
	appeal["reason"] = "Tác giả cho rằng chỉ trùng ý tưởng, không sao chép câu chữ."
	appeal["evidence"] = "Bản thảo lưu trữ 2020, nhật ký chỉnh sửa và hợp đồng xuất bản."
	appeal["deposit_ink"] = ReportCenterTypes.APPEAL_DEPOSIT_INK
	appeal["deposit_paid"] = true
	appeal["payer_user_id"] = str(case_data.get("author_user_id", ""))
	appeal["requested_at"] = _now()
	case_data["appeal"] = appeal
	if not _start_review(case_data, _now(), route_hint == "tier1"):
		appeal["state"] = ReportCenterTypes.APPEAL_OPEN
		appeal["deposit_paid"] = false
		case_data["appeal"] = appeal
		_save()
		changed.emit()
		return {"ok": false, "message": "Chưa có kiểm duyệt viên đủ điều kiện cho vụ này nên không mở phiên xét lại và không giữ cọc 100 INK."}
	_append_ledger("appeal_deposit", "Cọc khiếu nại mô phỏng · %s" % str(case_data.get("story_title", "")), 0.0, case_id, "Cọc 100 INK từ tác giả trong phiên mô phỏng.")
	_save()
	changed.emit()
	var assigned: Array = appeal_of(case_data).get("reviewer_ids", [])
	return {"ok": true, "message": "Đã nhận khiếu nại 100 INK · %s · %d người xét lại." % [ReportCenterTypes.route_label(str(appeal_of(case_data).get("route", ""))), assigned.size()], "case": case_data}


func simulate_review(case_id: String, verdict: String = ReportCenterTypes.VERDICT_VIOLATION) -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if case_stage(case_data) != ReportCenterTypes.STAGE_REVIEW:
		return {"ok": false, "message": "Vụ việc không ở vòng xét duyệt lại."}
	var appeal := appeal_of(case_data)
	var assigned: Array = appeal.get("reviewer_ids", [])
	var used := {}
	for vote in review_votes(case_data):
		used[str(vote.get("user_id", ""))] = true
	var need := int(ceil(float(assigned.size()) / 2.0))
	var guard := 0
	while review_votes(case_data).size() < need and guard < 40:
		guard += 1
		var picked := ""
		for reviewer_id in assigned:
			if str(reviewer_id) != current_user_id and not used.has(str(reviewer_id)):
				picked = str(reviewer_id)
				break
		if picked.is_empty():
			break
		used[picked] = true
		var tier := 2
		var route := str(appeal.get("route", ""))
		if route == ReportCenterTypes.ROUTE_TIER1_HALF:
			tier = 1
		elif rank != null:
			var reviewer_profile: Dictionary = rank.profile_for(picked)
			tier = int(reviewer_profile.get("tier", 2))
		elif picked.begins_with("mod_l3"):
			tier = 3
		elif picked.begins_with("mod_l1"):
			tier = 1
		var votes: Array = appeal.get("votes", [])
		votes.append(_sim_vote(case_data, picked, tier, verdict, "review"))
		appeal["votes"] = votes
		case_data["appeal"] = appeal
	var outcome := review_outcome(case_data)
	if str(appeal_of(case_data).get("review_mode", "")) == ReportCenterTypes.REVIEW_MODE_INDEPENDENT:
		if _review_ready(case_data):
			_finish_independent_review(case_data, _now())
		else:
			return {"ok": false, "message": "Lượt xét độc lập chưa đạt quorum để mô phỏng kết luận."}
	elif ReportCenterTypes.is_translation(case_data):
		_finish_translation_appeal(case_data, _now())
	else:
		_finalize(case_data, str(outcome.get("verdict", verdict)), _now())
	_save()
	changed.emit()
	return {"ok": true, "message": "Hội đồng xét lại đã chốt: %s." % ReportCenterTypes.verdict_label(str(outcome.get("verdict", verdict))), "case": case_data}


func simulate_final(case_id: String, verdict: String) -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if ReportCenterTypes.is_resolved(case_data):
		return {"ok": false, "message": "Vụ việc đã chốt."}
	if ReportCenterTypes.is_translation(case_data):
		var translation_result := _resolve_translation_case(case_data, verdict)
		changed.emit()
		return translation_result
	var result := _finalize(case_data, verdict, _now())
	changed.emit()
	return result


func simulate_case(case_id: String, verdict: String) -> Dictionary:
	var case_data := get_case(case_id)
	if case_data.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if ReportCenterTypes.is_resolved(case_data):
		return {"ok": false, "message": "Vụ việc đã chốt."}
	if case_stage(case_data) == ReportCenterTypes.STAGE_COLLECT:
		var missing := maxi(0, ReportCenterTypes.REPORT_THRESHOLD - reporter_count(case_data, true))
		if missing > 0:
			simulate_add_reports(case_id, missing)
		simulate_expire_window(case_id)
	if case_stage(case_data) == ReportCenterTypes.STAGE_L1:
		simulate_l1_consensus(case_id, verdict)
	if ReportCenterTypes.is_translation(case_data):
		return {"ok": true, "message": "Đã mô phỏng tới bước %s." % ReportCenterTypes.stage_label(case_stage(case_data)), "case": case_data}
	if ReportCenterTypes.is_resolved(case_data):
		return {"ok": true, "message": "Đã chốt vụ việc theo kết luận %s." % ReportCenterTypes.verdict_label(verdict), "case": case_data}
	if case_stage(case_data) == ReportCenterTypes.STAGE_APPEAL:
		simulate_appeal(case_id, "")
	if case_stage(case_data) == ReportCenterTypes.STAGE_REVIEW:
		return simulate_review(case_id, verdict)
	var result := _finalize(case_data, verdict, _now())
	changed.emit()
	return result


func _sim_vote(case_data: Dictionary, reviewer_id: String, tier: int, verdict: String, round_key: String) -> Dictionary:
	var note := "Đối chiếu đủ căn cứ, giữ kết luận vi phạm." if verdict == ReportCenterTypes.VERDICT_VIOLATION else "Bằng chứng chưa đủ, giữ kết luận không vi phạm."
	return {
		"user_id": reviewer_id,
		"name": str(ReportCenterData.REVIEWER_NAMES.get(reviewer_id, "Kiểm duyệt viên mô phỏng")),
		"anon_code": ModeratorRankEngine.session_code(str(case_data.get("id", "")), reviewer_id, tier),
		"tier": tier,
		"weight_permille": ReportCenterTypes.weight_permille(tier),
		"verdict": verdict,
		"note": note,
		"stake_ink": ReportCenterTypes.MODERATION_STAKE_INK,
		"locked": true,
		"settled": false,
		"correct": false,
		"rank_recorded": false,
		"round": round_key,
		"deadline": _stage_deadline(case_data),
		"at": _now(),
		"simulated": true
	}


# ---------------------------------------------------------------- lưu trữ

func _load() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var saved_cases: Variant = parsed.get("cases", [])
	if typeof(saved_cases) == TYPE_ARRAY:
		cases = saved_cases
		_migrate_case_origins()
	var saved_result: Variant = parsed.get("last_result", {})
	if typeof(saved_result) == TYPE_DICTIONARY:
		last_result = saved_result
	var saved_ledger: Variant = parsed.get("ledger", [])
	if typeof(saved_ledger) == TYPE_ARRAY:
		ledger = saved_ledger
	accepting_shifts = bool(parsed.get("accepting_shifts", true))
	seed_version = int(parsed.get("seed_version", 0))


func _save() -> void:
	if not persist_enabled:
		return
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({
		"cases": cases,
		"last_result": last_result,
		"ledger": ledger,
		"accepting_shifts": accepting_shifts,
		"seed_version": seed_version
	}))
	file.close()


func _reseed() -> void:
	# Reset and first launch both start with no case records.
	cases = []
	ledger = []
	last_result = {}


func _migrate_case_origins() -> void:
	for case_data in cases:
		if typeof(case_data) != TYPE_DICTIONARY:
			continue
		for reporter in case_data.get("reporters", []):
			if typeof(reporter) == TYPE_DICTIONARY:
				reporter["name"] = "Độc giả ẩn danh"
		if store != null and store.has_method("story_by_id"):
			var identity_story: Dictionary = store.story_by_id(str(case_data.get("story_id", "")))
			if not identity_story.is_empty() and str(case_data.get("author_user_id", "")).strip_edges().is_empty():
				var author_name := str(identity_story.get("author", case_data.get("author", "")))
				case_data["author_user_id"] = store.author_account_id(author_name) if store.has_method("author_account_id") else ReportCenterData.author_user_id_for(author_name)
		var code := StoryOriginEngine.normalize_reason(case_data.get("reason_code", case_data.get("reason", "")))
		if not code.is_empty():
			case_data["reason_code"] = code
			if not case_data.has("reason_label"):
				case_data["reason_label"] = StoryOriginEngine.reason_label(code)
		if not case_data.has("origin") and store != null and store.has_method("story_by_id"):
			var story: Dictionary = store.story_by_id(str(case_data.get("story_id", "")))
			if not story.is_empty():
				case_data["origin"] = StoryOriginEngine.origin_of_story(story)
				case_data["web2_source"] = StoryOriginEngine.source_of_story(story)


func _migrate_store_reports() -> void:
	if store == null:
		return
	var reports: Array = store.reports
	var touched := false
	for report in reports:
		if report is Dictionary:
			for identity_key in ["user_id", "reporter_id", "user_name", "reporter_name", "name"]:
				if report.has(identity_key):
					report.erase(identity_key)
					touched = true
			if not bool(report.get("anonymous", false)):
				report["anonymous"] = true
				touched = true
		if str(report.get("report_center_case_id", "")) != "":
			continue
		var reason := StoryOriginEngine.normalize_reason(report.get("reason", ""))
		if reason.is_empty():
			continue
		var story: Dictionary = store.story_by_id(str(report.get("story_id", "")))
		if story.is_empty():
			continue
		var story_id := str(story.get("id", ""))
		var case_data := _find_open_case(story_id, reason)
		if case_data.is_empty():
			case_data = _find_case(story_id, reason)
		if case_data.is_empty():
			case_data = _new_case(story, reason, str(report.get("evidence", "")), str(report.get("chapter_numbers", "")), str(report.get("scope", "story")), "")
			cases.push_front(case_data)
		report["report_center_case_id"] = str(case_data.get("id", ""))
		touched = true
	if touched:
		store.call("_save")


func _new_case(story: Dictionary, reason: String, evidence: String, chapters: String, scope: String, source: String, content_language: String = "", custom_reason: String = "") -> Dictionary:
	var now := _now()
	var reason_code := StoryOriginEngine.normalize_reason(reason)
	var story_origin := StoryOriginEngine.origin_of_story(story)
	var story_source := StoryOriginEngine.source_of_story(story)
	var author_name := str(story.get("author", "Tác giả"))
	var author_user_id := ""
	if store != null and store.has_method("author_account_id"):
		author_user_id = str(store.author_account_id(author_name))
	if author_user_id.is_empty():
		author_user_id = ReportCenterData.author_user_id_for(author_name)
	var case_nonce := randi() % 1000000
	var case_id := "case_%s_%d_%d_%d" % [str(story.get("id", "story")).replace("story_", ""), absi(reason_code.hash()) % 997, now, case_nonce]
	return {
		"id": case_id,
		"target": ReportCenterTypes.TARGET_STORY,
		"story_id": str(story.get("id", "")),
		"story_slug": str(story.get("slug", "")),
		"story_title": str(story.get("title", "Tác phẩm")),
		"author": str(story.get("author", "Tác giả")),
		"author_user_id": author_user_id,
		"reason": StoryOriginEngine.reason_filter_label(reason_code),
		"reason_code": reason_code,
		"reason_label": StoryOriginEngine.reason_label(reason_code),
		"reason_text": custom_reason,
		"origin": story_origin,
		"web2_source": story_source,
		"scope": scope,
		"chapters": chapters if scope == "chapter" else "Cả bộ truyện",
		"evidence": evidence,
		"source": source,
		"content_language": _content_language_for(story, content_language),
		"window_started_at": now,
		"window_deadline": ReportCenterEngine.window_deadline(now),
		"reporters": [],
		"stage": ReportCenterTypes.STAGE_COLLECT,
		"status": ReportCenterTypes.STATUS_COLLECTING,
		"l1": ReportCenterData._empty_l1(),
		"appeal": ReportCenterData._empty_appeal(),
		"final": {},
		"resolution": {},
		"story_deposit_ink": ReportCenterTypes.STORY_DEPOSIT_INK,
		"deposit_started_at": now,
		"deposit_due_at": now + ReportCenterTypes.STORY_DEPOSIT_DAYS * 86400,
		"deposit_state": "Đang giữ · chu kỳ 90 ngày",
		"seeded": false
	}


## Ngôn ngữ của nội dung bị tố cáo: ưu tiên giá trị người gọi chỉ rõ (bản dịch cụ
# thể), rồi content_language của tác phẩm, rồi ngôn ngữ gốc. Chuẩn hoá ISO.
func _content_language_for(story: Dictionary, explicit: String = "") -> String:
	var code := MARKET.normalize_code(explicit)
	if not code.is_empty():
		return code
	code = MARKET.normalize_code(str(story.get("content_language", "")))
	if not code.is_empty():
		return code
	code = str(story.get("source_language", "")).strip_edges()
	if code.is_empty():
		code = str(story.get("original_language", "")).strip_edges()
	if code.is_empty():
		code = ExploreTypes.LANGUAGE_ORIGINAL
	return MARKET.normalize_code(code)


func _find_case(story_id: String, reason: String) -> Dictionary:
	var wanted := StoryOriginEngine.normalize_reason(reason)
	for case_data in cases:
		if typeof(case_data) != TYPE_DICTIONARY:
			continue
		if str(case_data.get("story_id", "")) != story_id:
			continue
		if ReportCenterTypes.is_translation(case_data):
			continue
		var existing := StoryOriginEngine.normalize_reason(case_data.get("reason_code", case_data.get("reason", "")))
		if existing == wanted:
			return case_data
	return {}


## Vụ đang mở của cùng tác phẩm để ghép tố cáo từ mọi nhóm lỗi.
## Số người tố cáo KHÔNG giới hạn: đủ 5 người thì vụ đã mở phễu kiểm duyệt,
## người thứ 6 trở đi vẫn được ghép vào chính vụ đó và khóa cọc 20 INK như
## bình thường. Chỉ vụ đã có kết luận cuối cùng mới bắt đầu vụ mới.
func _find_open_case(story_id: String, _reason: String) -> Dictionary:
	var now_at := _now()
	for raw_case in cases:
		if typeof(raw_case) != TYPE_DICTIONARY:
			continue
		var case_data: Dictionary = raw_case
		if str(case_data.get("story_id", "")) != story_id:
			continue
		if ReportCenterTypes.is_translation(case_data) or ReportCenterTypes.is_resolved(case_data):
			continue
		# Vụ còn gom nhưng đã quá hạn 30 ngày sẽ được process_due() hoàn cọc và
		# đóng; không ghép người mới vào vụ đó.
		if case_stage(case_data) == ReportCenterTypes.STAGE_COLLECT:
			var deadline := case_window_deadline(case_data)
			if deadline > 0 and now_at >= deadline:
				continue
		return case_data
	return {}


func _find_active_work_case(story_id: String) -> Dictionary:
	for raw_case in cases:
		if typeof(raw_case) != TYPE_DICTIONARY:
			continue
		var case_data: Dictionary = raw_case
		if str(case_data.get("story_id", "")) != story_id:
			continue
		if ReportCenterTypes.is_translation(case_data) or ReportCenterTypes.is_resolved(case_data):
			continue
		return case_data
	return {}


func _has_reporter(case_data: Dictionary, user_id: String) -> bool:
	for reporter in case_data.get("reporters", []):
		if typeof(reporter) == TYPE_DICTIONARY and str(reporter.get("user_id", "")) == user_id:
			return true
	return false


func _reporter_entry(case_data: Dictionary, user_id: String) -> Dictionary:
	var latest: Dictionary = {}
	for raw in case_data.get("reporters", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var reporter: Dictionary = raw
		if str(reporter.get("user_id", "")) != user_id:
			continue
		if latest.is_empty() or int(reporter.get("at", 0)) >= int(latest.get("at", 0)):
			latest = reporter
	return latest


func _stage_deadline(case_data: Dictionary) -> int:
	match case_stage(case_data):
		ReportCenterTypes.STAGE_COLLECT:
			return int(case_data.get("window_deadline", 0))
		ReportCenterTypes.STAGE_L1:
			return int(l1_of(case_data).get("deadline", 0))
		ReportCenterTypes.STAGE_APPEAL, ReportCenterTypes.STAGE_REVIEW:
			return int(appeal_of(case_data).get("deadline", 0))
		ReportCenterTypes.STAGE_TRANSLATOR_CHOICE:
			var choice: Dictionary = case_data.get("translator_choice", {})
			return int(choice.get("deadline", 0))
	return 0


func _sort_deadline(case_data: Dictionary) -> int:
	var deadline := _stage_deadline(case_data)
	return deadline if deadline > 0 else 4102444800


func _append_ledger(kind: String, label_text: String, amount_ink: float, case_id: String, detail: String) -> void:
	ledger.append({
		"at": _now(),
		"kind": kind,
		"label": label_text,
		"amount_ink": snappedf(amount_ink, 0.01),
		"case_id": case_id,
		"detail": detail
	})
	if ledger.size() > 160:
		ledger = ledger.slice(ledger.size() - 160, ledger.size())


func _duration(seconds_left: int) -> String:
	if seconds_left <= 0:
		return AppLanguage.t("0 phút")
	var hours := floori(float(seconds_left) / 3600.0)
	var minutes := floori(float(seconds_left % 3600) / 60.0)
	if hours >= 24:
		return AppLanguage.tf("%d ngày %d giờ", [floori(float(hours) / 24.0), hours % 24])
	if hours <= 0:
		return AppLanguage.tf("%d phút", [minutes])
	return AppLanguage.tf("%d giờ %d phút", [hours, minutes])


func _date_text(ts: int) -> String:
	if ts <= 0:
		return "—"
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var d := Time.get_datetime_dict_from_unix_time(ts + bias)
	return "%02d/%02d · %02d:%02d" % [int(d.get("day", 1)), int(d.get("month", 1)), int(d.get("hour", 0)), int(d.get("minute", 0))]


func _now() -> int:
	return now_override if now_override > 0 else int(Time.get_unix_time_from_system())
