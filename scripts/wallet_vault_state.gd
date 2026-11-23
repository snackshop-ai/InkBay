class_name WalletVaultState
extends RefCounted

# Lớp trạng thái của Ví Pi & INK.
# Mọi thao tác đều đi qua số dư khả dụng thật của WalletState hoặc các nhóm
# đang khóa do chính lớp này quản lý; không có hàm nào tự sinh INK mới.

signal changed

const SAVE_PATH := "user://wallet_vault.json"
const SAVE_VERSION := 1

var wallet: WalletState
var store: Variant
var translation: Array = []
var reports: Array = []
var appeal: Dictionary = {}
var stakes: Array = []
var ledger: Array = []
var member_name := WalletVaultData.MEMBER_NAME
var now_override := 0
var wallet_delta := 0.0
var role_author := false
var role_translator := false
var last_event := ""
var _seq := 0
var persist_enabled := true


func initialize(p_wallet: WalletState, p_store: Variant) -> void:
	wallet = p_wallet
	store = p_store
	_seed(_system_now())
	var had_save := FileAccess.file_exists(SAVE_PATH)
	_load()
	if not had_save:
		_save()


func _system_now() -> int:
	return int(Time.get_unix_time_from_system())


func now() -> int:
	if now_override > 0:
		return now_override
	return _system_now()


func _seed(at: int) -> void:
	var data := WalletVaultData.seed(at)
	translation = data.get("translation", [])
	reports = data.get("reports", [])
	appeal = data.get("appeal", {})
	stakes = data.get("stakes", [])
	ledger = data.get("ledger", [])
	last_event = "Dữ liệu mẫu đã sẵn sàng."


func set_role(has_author: bool, has_translator: bool) -> void:
	role_author = has_author
	role_translator = has_translator


func role_lock_reason() -> String:
	if role_author:
		return "Huy hiệu Tác giả đang khóa quyền kiểm duyệt. Bạn vẫn xem và quản lý dòng tiền bình thường; các ca đang mở được hoàn tất, không nhận ca mới."
	if role_translator:
		return "Huy hiệu Dịch giả đang khóa quyền kiểm duyệt. Dòng tiền doanh thu bản dịch vẫn được khóa 90 ngày và theo dõi đầy đủ."
	return ""


# ---------------------------------------------------------------- tổng hợp

func tip_total() -> float:
	var total := 0.0
	for entry in ledger:
		if str(entry.get("type", "")) == WalletVaultTypes.TYPE_TIP and not bool(entry.get("external", false)):
			total += float(entry.get("change", 0.0))
	return snappedf(total, 0.01)


func _base_summary() -> Dictionary:
	return WalletVaultEngine.totals(
		wallet.available_leaf,
		tip_total(),
		translation,
		reports,
		appeal,
		stakes,
		wallet.story_escrow_locked_leaf
	)


## Từng nhóm INK đang bị khóa. Tổng các dòng luôn khớp locked_total để phần
# "INK đang bị khóa" trên Ví không bỏ sót cọc ứng tuyển hay khoản nội bộ nào.
func locked_breakdown() -> Array:
	var summary := _base_summary()
	var wallet_pools := snappedf(
		wallet.translator_application_locked_leaf
		+ wallet.recruitment_pool_locked_leaf
		+ wallet.review_locked_leaf
		+ wallet.translator_pool_locked_leaf,
		0.01
	)
	var known_internal := snappedf(wallet_pools + wallet.story_staked_leaf, 0.01)
	var other := snappedf(maxf(0.0, wallet.locked_leaf - known_internal), 0.01)
	var rows := [
		{
			"key": "story",
			"label": "Ký quỹ tác phẩm · khóa 90 ngày",
			"ink": float(summary.get("story_locked", 0.0))
		},
		{
			"key": "translation",
			"label": "Doanh thu bản dịch · khóa 90 ngày",
			"ink": float(summary.get("translation_locked", 0.0))
		},
		{
			"key": "translator",
			"label": "Cọc ứng tuyển dịch giả · hàng chờ 30 ngày",
			"ink": wallet_pools
		},
		{
			"key": "report",
			"label": "Cọc tố cáo · 30 ngày",
			"ink": snappedf(float(summary.get("report_locked", 0.0)) + wallet.report_deposit_locked_leaf, 0.01)
		},
		{
			"key": "appeal",
			"label": "Cọc khiếu nại · chờ xét lại",
			"ink": snappedf(float(summary.get("appeal_locked", 0.0)) + wallet.appeal_deposit_locked_leaf, 0.01)
		},
		{
			"key": "moderation",
			"label": "Cọc kiểm duyệt",
			"ink": snappedf(wallet.moderation_stake_locked_leaf, 0.01)
		},
		{
			"key": "stake",
			"label": "Stake INK · hoàn 100% gốc",
			"ink": snappedf(float(summary.get("stake_locked", 0.0)) + wallet.story_staked_leaf, 0.01)
		}
	]
	if other > 0.009:
		rows.append({
			"key": "other",
			"label": "Khoản khóa khác",
			"ink": other
		})
	return rows


func locked_total_exact() -> float:
	var total := 0.0
	for row in locked_breakdown():
		var item: Dictionary = row
		total += float(item.get("ink", 0.0))
	return snappedf(total, 0.01)


func totals() -> Dictionary:
	var summary := _base_summary()
	summary["custody_locked"] = snappedf(
		wallet.report_deposit_locked_leaf + wallet.moderation_stake_locked_leaf + wallet.appeal_deposit_locked_leaf,
		0.01
	)
	var breakdown := locked_breakdown()
	summary["locked_breakdown"] = breakdown
	summary["locked_total"] = locked_total_exact()
	summary["total_assets"] = snappedf(float(summary.get("available", 0.0)) + float(summary["locked_total"]), 0.01)
	summary["available_pi"] = WalletVaultEngine.to_pi(float(summary.get("available", 0.0)))
	summary["locked_pi"] = WalletVaultEngine.to_pi(float(summary["locked_total"]))
	summary["total_pi"] = WalletVaultEngine.to_pi(float(summary["total_assets"]))
	return summary


func translation_locked_count() -> int:
	var count := 0
	for entry in translation:
		if str(entry.get("status", "")) == WalletVaultTypes.TX_LOCKED:
			count += 1
	return count


func active_stake_count() -> int:
	var count := 0
	for position in stakes:
		if str(position.get("status", "")) == WalletVaultTypes.STAKE_ACTIVE:
			count += 1
	return count


func report_progress(window: Dictionary) -> float:
	return WalletVaultEngine.report_progress(window)


func report_state(window: Dictionary) -> String:
	return WalletVaultEngine.report_state(window, now())


func translation_remaining(entry: Dictionary) -> int:
	return WalletVaultEngine.translation_remaining_days(entry, now())


func translation_ratio(entry: Dictionary) -> float:
	return WalletVaultEngine.translation_ratio(entry, now())


func story_escrows() -> Array:
	return wallet.story_escrows


func settlement_plan() -> Dictionary:
	if str(appeal.get("status", "")) == WalletVaultTypes.APPEAL_LOST:
		var stored: Dictionary = appeal.get("settlement", {})
		if not stored.is_empty():
			return stored
	var pool := 1000.0
	if not appeal.is_empty():
		pool += float(appeal.get("deposit_ink", WalletVaultTypes.APPEAL_DEPOSIT_INK))
	return WalletVaultEngine.violation_split(pool, WalletVaultData.reporters(), WalletVaultData.moderators())


func ledger_entries(filter_key: String = WalletVaultTypes.FILTER_ALL) -> Array:
	var rows: Array = []
	for entry in ledger:
		rows.append(entry)
	for entry in wallet.ledger:
		rows.append(WalletVaultEngine.map_wallet_entry(entry))
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var at_a := int(a.get("at_unix", 0))
		var at_b := int(b.get("at_unix", 0))
		if at_a <= 0 and at_b <= 0:
			return false
		if at_a <= 0:
			return false
		if at_b <= 0:
			return true
		return at_a > at_b
	)
	return WalletVaultEngine.filter_entries(rows, filter_key)


func _find(rows: Array, id: String) -> Dictionary:
	for row in rows:
		if str(row.get("id", "")) == id:
			return row
	return {}


func _next_id() -> String:
	_seq += 1
	return "VD-%d-%03d" % [now(), _seq]


func _add_ledger(type: String, label: String, change: float, status: String, detail: String, extra: Dictionary = {}) -> Dictionary:
	var row := {
		"id": _next_id(),
		"type": type,
		"label": label,
		"change": snappedf(change, 0.01),
		"unit": "INK",
		"at": WalletVaultEngine.short_date_label(now()),
		"at_unix": now(),
		"status": status,
		"detail": detail
	}
	for key in extra.keys():
		row[key] = extra[key]
	row["category"] = WalletVaultEngine.category_for(type)
	row["pi"] = WalletVaultEngine.to_pi(absf(float(row.get("change", 0.0))))
	ledger.push_front(row)
	return row


## Bản sao chỉ dùng cho kiểm thử: không ghi user://wallet_vault.json và dùng
# chung ví thử của bài smoke.
func clone_for_test() -> WalletVaultState:
	var copy := WalletVaultState.new()
	copy.wallet = wallet
	copy.store = store
	copy.persist_enabled = false
	copy.translation = translation.duplicate(true)
	copy.reports = reports.duplicate(true)
	copy.appeal = appeal.duplicate(true)
	copy.stakes = stakes.duplicate(true)
	copy.ledger = ledger.duplicate(true)
	copy.member_name = member_name
	copy.now_override = now_override
	copy.wallet_delta = wallet_delta
	copy.role_author = role_author
	copy.role_translator = role_translator
	copy.last_event = last_event
	copy._seq = _seq
	return copy


func _credit(amount: float) -> void:
	wallet.available_leaf = snappedf(wallet.available_leaf + amount, 0.01)
	wallet_delta = snappedf(wallet_delta + amount, 0.01)


func _debit(amount: float) -> void:
	wallet.available_leaf = snappedf(maxf(0.0, wallet.available_leaf - amount), 0.01)
	wallet_delta = snappedf(wallet_delta - amount, 0.01)


func _is_own_story(title: String) -> bool:
	for escrow in wallet.story_escrows:
		if str(escrow.get("title", "")) == title and AuthorPublishTypes.is_active(str(escrow.get("status", ""))):
			return true
	return false


func _is_translated_story(title: String) -> bool:
	if store == null:
		return false
	for contract in store.translator.get("translator_contracts", []):
		if str(contract.get("status", "")) != "ACCEPTED_ACTIVE_CONTRACT":
			continue
		if str(contract.get("story_title", "")) == title:
			return true
	return false


# ---------------------------------------------------------------- doanh thu bản dịch

## Ghi doanh thu bản dịch của dịch giả đang có hợp đồng vào khóa 90 ngày.
# Khoản này chưa từng vào số dư khả dụng nên không trừ thêm lần hai; chỉ tạo
# một khoản đang khóa để theo dõi và mở khóa sau 90 ngày sạch vi phạm.
func lock_translation_revenue(story: Dictionary, translator_name: String, amount_ink: float, chapter_label: String) -> Dictionary:
	var amount := snappedf(amount_ink, 0.01)
	if story.is_empty() or translator_name.strip_edges().is_empty() or amount <= 0.0:
		return {"ok": false, "message": "Không có khoản doanh thu bản dịch hợp lệ để khóa."}
	var entry_id := "tx_%d_%d" % [now(), translation.size() + 1]
	var suffix := 1
	while not _find(translation, entry_id).is_empty():
		suffix += 1
		entry_id = "tx_%d_%d" % [now(), translation.size() + suffix]
	var entry := {
		"id": entry_id,
		"story_id": str(story.get("id", "")),
		"story_title": str(story.get("title", "Tác phẩm")),
		"chapter_label": chapter_label,
		"translator": translator_name,
		"amount_ink": amount,
		"earned_at": now(),
		"status": WalletVaultTypes.TX_LOCKED,
		"readers": [],
		"note": "Doanh thu bản dịch khóa 90 ngày để rà soát chất lượng. Tip trực tiếp không bị khóa."
	}
	translation.push_front(entry)
	_add_ledger(
		WalletVaultTypes.TYPE_TRANSLATION_LOCK,
		"Doanh thu bản dịch vào khóa 90 ngày",
		-amount,
		"Đang khóa",
		"%s INK từ %s được giữ trong khóa 90 ngày của dịch giả %s; chưa vào số dư khả dụng. Hết 90 ngày sạch vi phạm sẽ mở khóa đủ." % [WalletVaultEngine.ink_pi_label(amount), chapter_label, translator_name],
		{"story": str(story.get("title", "")), "bucket": WalletVaultTypes.BUCKET_TRANSLATION, "translator": translator_name}
	)
	last_event = "Đã khóa %s doanh thu bản dịch “%s” trong 90 ngày." % [WalletVaultEngine.ink_pi_label(amount), str(story.get("title", ""))]
	_save()
	changed.emit()
	return {"ok": true, "entry": entry, "message": last_event}

func release_translation(id: String) -> Dictionary:
	var entry := _find(translation, id)
	if entry.is_empty():
		return {"ok": false, "message": "Không tìm thấy khoản doanh thu bản dịch."}
	if str(entry.get("status", "")) != WalletVaultTypes.TX_LOCKED:
		return {"ok": false, "message": "Khoản doanh thu này không còn ở trạng thái khóa 90 ngày."}
	var unlock_at := WalletVaultEngine.translation_unlock_at(int(entry.get("earned_at", now())))
	if now() < unlock_at:
		return {"ok": false, "message": "Còn %d ngày nữa mới đủ chu kỳ khóa 90 ngày." % WalletVaultEngine.days_left(unlock_at, now())}
	var amount := float(entry.get("amount_ink", 0.0))
	entry["status"] = WalletVaultTypes.TX_RELEASED
	entry["released_at"] = now()
	_credit(amount)
	wallet.save_now()
	_add_ledger(
		WalletVaultTypes.TYPE_TRANSLATION_RELEASE,
		"Mở khóa doanh thu bản dịch · %s" % str(entry.get("story_title", "Tác phẩm")),
		amount,
		"Đã mở khóa",
		"Hết 90 ngày sạch vi phạm: chuyển %s từ khóa 90 ngày sang số dư khả dụng. %s" % [WalletVaultEngine.ink_pi_label(amount), str(entry.get("chapter_label", ""))],
		{"story": str(entry.get("story_title", "")), "bucket": WalletVaultTypes.BUCKET_TRANSLATION}
	)
	last_event = "Đã mở khóa %s từ bản dịch “%s”." % [WalletVaultEngine.ink_pi_label(amount), str(entry.get("story_title", ""))]
	_save()
	changed.emit()
	return {"ok": true, "message": last_event, "amount_ink": amount}


func violate_translation(id: String) -> Dictionary:
	var entry := _find(translation, id)
	if entry.is_empty():
		return {"ok": false, "message": "Không tìm thấy khoản doanh thu bản dịch."}
	if str(entry.get("status", "")) != WalletVaultTypes.TX_LOCKED:
		return {"ok": false, "message": "Chỉ khoản đang khóa mới áp dụng Phương án A."}
	var amount := float(entry.get("amount_ink", 0.0))
	var plan := WalletVaultEngine.option_a_plan(entry)
	entry["status"] = WalletVaultTypes.TX_CLAWED
	entry["violated_at"] = now()
	entry["option_a"] = plan
	_add_ledger(
		WalletVaultTypes.TYPE_TRANSLATION_CLAWBACK,
		"Hủy doanh thu bản dịch · vi phạm",
		-amount,
		"Hủy · vi phạm",
		"Phương án A: không chuyển %s sang khả dụng; toàn bộ được hoàn lại cho %d độc giả đã mở khóa." % [WalletVaultEngine.ink_pi_label(amount), plan.get("rows", []).size()],
		{"story": str(entry.get("story_title", "")), "bucket": WalletVaultTypes.BUCKET_TRANSLATION}
	)
	for row in plan.get("rows", []):
		var refund_ink := float(row.get("refund_ink", 0.0))
		_add_ledger(
			WalletVaultTypes.TYPE_READER_REFUND,
			"Hoàn INK mở khóa · %s" % str(row.get("name", "Độc giả")),
			refund_ink,
			"Đã hoàn cho độc giả",
			"Phương án A: độc giả đã trả %s để mở khóa, được hoàn %s từ doanh thu bản dịch bị hủy. %s" % [WalletVaultEngine.ink_pi_label(float(row.get("paid_ink", 0.0))), WalletVaultEngine.ink_pi_label(refund_ink), str(entry.get("story_title", ""))],
			{"external": true, "reader": str(row.get("name", "")), "bucket": WalletVaultTypes.BUCKET_TRANSLATION}
		)
	wallet.save_now()
	last_event = "Đã chốt VI PHẠM bản dịch “%s”: hoàn %s cho %d độc giả theo Phương án A." % [str(entry.get("story_title", "")), WalletVaultEngine.ink_pi_label(float(plan.get("refund_total_ink", 0.0))), plan.get("rows", []).size()]
	_save()
	changed.emit()
	return {"ok": true, "message": last_event, "plan": plan}


func release_due_translations() -> Array:
	var released: Array = []
	for entry in translation.duplicate():
		if str(entry.get("status", "")) != WalletVaultTypes.TX_LOCKED:
			continue
		if now() < WalletVaultEngine.translation_unlock_at(int(entry.get("earned_at", now()))):
			continue
		var result := release_translation(str(entry.get("id", "")))
		if bool(result.get("ok", false)):
			released.append(str(entry.get("id", "")))
	return released


# ---------------------------------------------------------------- cọc tố cáo 30 ngày

func add_report_reader(id: String) -> Dictionary:
	var window := _find(reports, id)
	if window.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if str(window.get("status", "")) != WalletVaultTypes.REPORT_COLLECTING:
		return {"ok": false, "message": "Cửa sổ gom tố cáo đã đóng."}
	var readers: Array = window.get("readers", [])
	if readers.size() >= WalletVaultTypes.REPORT_MIN_READERS:
		return {"ok": false, "message": "Vụ việc đã đủ 5 độc giả và đang ở phễu Trung tâm Tố cáo."}
	var pool := WalletVaultData.reporters()
	var used: Array = []
	for row in readers:
		used.append(str(row.get("name", "")))
	var chosen := "Độc giả %d" % (readers.size() + 1)
	for row in pool:
		if not used.has(str(row.get("name", ""))):
			chosen = str(row.get("name", chosen))
			break
	readers.append({"name": chosen, "at": now()})
	window["readers"] = readers
	if readers.size() >= WalletVaultTypes.REPORT_MIN_READERS:
		window["status"] = WalletVaultTypes.REPORT_OPEN
		window["opened_funnel_at"] = now()
		_add_ledger(
			WalletVaultTypes.TYPE_REPORT_LOCK,
			"Đủ 5 độc giả · mở phễu tố cáo",
			0.0,
			"Đã mở phễu",
			"“%s” đã đạt 5/5 độc giả khác nhau trong 30 ngày; hồ sơ chuyển lên Trung tâm Tố cáo và mở phễu 48 giờ." % str(window.get("story_title", "Tác phẩm")),
			{"story": str(window.get("story_title", "")), "bucket": WalletVaultTypes.BUCKET_REPORT}
		)
	else:
		_add_ledger(
			WalletVaultTypes.TYPE_REPORT_LOCK,
			"Thêm lượt tố cáo · %s" % chosen,
			0.0,
			"Đang gom",
			"Vụ “%s” hiện có %d/%d độc giả trong cửa sổ 30 ngày." % [str(window.get("story_title", "Tác phẩm")), readers.size(), WalletVaultTypes.REPORT_MIN_READERS],
			{"story": str(window.get("story_title", "")), "bucket": WalletVaultTypes.BUCKET_REPORT}
		)
	_save()
	changed.emit()
	return {"ok": true, "message": "Đã thêm lượt tố cáo của %s · %d/%d độc giả." % [chosen, readers.size(), WalletVaultTypes.REPORT_MIN_READERS], "window": window}


func expire_report(id: String) -> Dictionary:
	var window := _find(reports, id)
	if window.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if str(window.get("status", "")) == WalletVaultTypes.REPORT_EXPIRED:
		return {"ok": false, "message": "Cọc tố cáo của vụ này đã được hoàn trước đó."}
	var current := WalletVaultEngine.report_state(window, now())
	if current != WalletVaultTypes.REPORT_EXPIRED:
		return {"ok": false, "message": "Vụ việc chưa quá hạn 30 ngày hoặc đã đủ ngưỡng 5 độc giả."}
	var deposit := float(window.get("deposit_ink", WalletVaultTypes.REPORT_DEPOSIT_INK))
	window["status"] = WalletVaultTypes.REPORT_EXPIRED
	window["closed_at"] = now()
	_credit(deposit)
	wallet.save_now()
	_add_ledger(
		WalletVaultTypes.TYPE_REPORT_REFUND,
		"Hoàn cọc tố cáo · quá 30 ngày",
		deposit,
		"Đã hoàn",
		"“%s” chỉ đạt %d/%d độc giả trong 30 ngày. Hoàn 100%% cọc %s về số dư khả dụng. Nhóm lỗi: %s." % [str(window.get("story_title", "Tác phẩm")), window.get("readers", []).size(), WalletVaultTypes.REPORT_MIN_READERS, WalletVaultEngine.ink_pi_label(deposit), str(window.get("reason", ""))],
		{"story": str(window.get("story_title", "")), "bucket": WalletVaultTypes.BUCKET_REPORT}
	)
	last_event = "Đã đóng cửa sổ gom và hoàn %s cọc tố cáo." % WalletVaultEngine.ink_pi_label(deposit)
	_save()
	changed.emit()
	return {"ok": true, "message": last_event, "amount_ink": deposit}


func expire_due_reports() -> Array:
	var expired: Array = []
	for window in reports.duplicate():
		if str(window.get("status", "")) == WalletVaultTypes.REPORT_EXPIRED:
			continue
		if WalletVaultEngine.report_state(window, now()) != WalletVaultTypes.REPORT_EXPIRED:
			continue
		var result := expire_report(str(window.get("id", "")))
		if bool(result.get("ok", false)):
			expired.append(str(window.get("id", "")))
	return expired


# ---------------------------------------------------------------- khiếu nại 100 INK

func file_appeal(story_title: String = "Học Viện Bóng Đêm") -> Dictionary:
	if str(appeal.get("status", "")) == WalletVaultTypes.APPEAL_PENDING:
		return {"ok": false, "message": "Hồ sơ khiếu nại đang chờ Cấp 2 & Cấp 3 xét duyệt."}
	var deposit := WalletVaultTypes.APPEAL_DEPOSIT_INK
	if wallet.available_leaf + 0.000001 < deposit:
		return {"ok": false, "message": "Cần %s khả dụng để đặt cọc khiếu nại." % WalletVaultEngine.ink_pi_label(deposit)}
	_debit(deposit)
	appeal = {
		"id": "ap_%d" % now(),
		"story_title": story_title,
		"chapter_label": "Hồ sơ khiếu nại mô phỏng",
		"deposit_ink": deposit,
		"story_deposit_ink": WalletVaultTypes.STORY_DEPOSIT_INK,
		"status": WalletVaultTypes.APPEAL_PENDING,
		"consensus_permille": 920,
		"route": "Cấp 2 & Cấp 3 xét duyệt lại",
		"reason": "Tác giả bổ sung bằng chứng xác minh chính chủ và mốc thời gian đăng tải.",
		"evidence": "Nhật ký chỉnh sửa bản thảo, mã xác minh Web2 và lịch sử xuất bản.",
		"opened_at": now(),
		"decided_at": 0,
		"settlement": {}
	}
	wallet.save_now()
	_add_ledger(
		WalletVaultTypes.TYPE_APPEAL_LOCK,
		"Cọc khiếu nại · %s" % story_title,
		-deposit,
		"Chờ xét lại",
		"Kết quả Cấp 1 đạt 92%% đồng thuận. Tác giả đặt cọc %s để Cấp 2 & Cấp 3 xét duyệt lại." % WalletVaultEngine.ink_pi_label(deposit),
		{"story": story_title, "bucket": WalletVaultTypes.BUCKET_APPEAL}
	)
	last_event = "Đã tạo khiếu nại và giữ %s cọc." % WalletVaultEngine.ink_pi_label(deposit)
	_save()
	changed.emit()
	return {"ok": true, "message": last_event}


func resolve_appeal(won: bool) -> Dictionary:
	if appeal.is_empty() or str(appeal.get("status", "")) != WalletVaultTypes.APPEAL_PENDING:
		return {"ok": false, "message": "Không có hồ sơ khiếu nại đang chờ xét duyệt."}
	var title := str(appeal.get("story_title", "Tác phẩm"))
	var deposit := float(appeal.get("deposit_ink", WalletVaultTypes.APPEAL_DEPOSIT_INK))
	if won:
		appeal["status"] = WalletVaultTypes.APPEAL_WON
		appeal["decided_at"] = now()
		appeal["verdict"] = "KHÔNG VI PHẠM"
		_credit(deposit)
		wallet.save_now()
		_add_ledger(
			WalletVaultTypes.TYPE_APPEAL_REFUND,
			"Hoàn cọc khiếu nại · %s" % title,
			deposit,
			"Đã hoàn",
			"Khiếu nại được chấp nhận: kết luận KHÔNG VI PHẠM, ký quỹ %s của tác phẩm giữ nguyên chu kỳ 90 ngày và hoàn %s cọc khiếu nại." % [WalletVaultEngine.ink_pi_label(WalletVaultTypes.STORY_DEPOSIT_INK), WalletVaultEngine.ink_pi_label(deposit)],
			{"story": title, "bucket": WalletVaultTypes.BUCKET_APPEAL}
		)
		last_event = "Khiếu nại THẮNG · hoàn %s · ký quỹ 1.000 INK giữ nguyên." % WalletVaultEngine.ink_pi_label(deposit)
	else:
		appeal["status"] = WalletVaultTypes.APPEAL_LOST
		appeal["decided_at"] = now()
		appeal["verdict"] = "VI PHẠM"
		var plan := settlement_plan()
		appeal["settlement"] = plan
		wallet.save_now()
		_add_ledger(
			WalletVaultTypes.TYPE_APPEAL_FORFEIT,
			"Tịch thu cọc khiếu nại · %s" % title,
			0.0,
			"Đã tịch thu",
			"Khiếu nại thất bại: %s cọc khiếu nại không hoàn; tổng quỹ tịch thu %s gồm 1.000 INK ký quỹ tác phẩm và 100 INK cọc khiếu nại." % [WalletVaultEngine.ink_pi_label(deposit), WalletVaultEngine.ink_pi_label(float(plan.get("total_ink", 0.0)))],
			{"story": title, "bucket": WalletVaultTypes.BUCKET_APPEAL}
		)
		_add_ledger(
			WalletVaultTypes.TYPE_REPORTER_SHARE,
			"Quỹ 20%% · chia người tố cáo đúng",
			0.0,
			"Đã chốt",
			"%s chia đều cho %d người tố cáo đúng, kèm hoàn 20 INK cọc gốc mỗi người." % [WalletVaultEngine.ink_pi_label(float(plan.get("reporter_pool_ink", 0.0))), int(plan.get("reporter_count", 0))],
			{"story": title, "external": true, "display_ink": float(plan.get("reporter_pool_ink", 0.0)), "plan": plan}
		)
		_add_ledger(
			WalletVaultTypes.TYPE_MODERATOR_SHARE,
			"Quỹ 80%% · chia kiểm duyệt viên theo trọng số",
			0.0,
			"Đã chốt",
			"%s chia cho %d phiếu đúng theo trọng số 1,0x / 1,25x / 1,5x, kèm hoàn 100%% cọc kiểm duyệt 5 INK mỗi phiếu." % [WalletVaultEngine.ink_pi_label(float(plan.get("moderator_pool_ink", 0.0))), int(plan.get("moderator_count", 0))],
			{"story": title, "external": true, "display_ink": float(plan.get("moderator_pool_ink", 0.0)), "plan": plan}
		)
		last_event = "Khiếu nại THẤT BẠI · tịch thu %s · chia %s / %s." % [
			WalletVaultEngine.ink_pi_label(float(plan.get("total_ink", 0.0))),
			WalletVaultEngine.ink_pi_label(float(plan.get("reporter_pool_ink", 0.0))),
			WalletVaultEngine.ink_pi_label(float(plan.get("moderator_pool_ink", 0.0)))
		]
	_save()
	changed.emit()
	return {"ok": true, "message": last_event, "settlement": appeal.get("settlement", {})}


# ---------------------------------------------------------------- stake INK

func stake(amount_ink: float, story_title: String, days: int = 1) -> Dictionary:
	var amount := snappedf(amount_ink, 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Số INK stake phải lớn hơn 0."}
	if _is_own_story(story_title):
		return {"ok": false, "message": "Không thể tự stake cho tác phẩm do chính bạn làm tác giả."}
	if _is_translated_story(story_title):
		return {"ok": false, "message": "Dịch giả đang giữ hợp đồng không thể tự stake vào tác phẩm mình dịch."}
	if amount > wallet.available_leaf + 0.000001:
		return {"ok": false, "message": "Số dư khả dụng không đủ để stake %s." % WalletVaultEngine.ink_pi_label(amount)}
	_debit(amount)
	var position := {
		"id": "st_%d_%d" % [now(), stakes.size() + 1],
		"story_title": story_title,
		"amount_ink": amount,
		"started_at": now(),
		"ends_at": now() + maxi(1, days) * 86400,
		"status": WalletVaultTypes.STAKE_ACTIVE
	}
	stakes.push_front(position)
	wallet.save_now()
	_add_ledger(
		WalletVaultTypes.TYPE_STAKE_LOCK,
		"Stake INK · %s" % story_title,
		-amount,
		"Đang stake",
		"Khóa %s trong %d ngày để ủng hộ tác phẩm hợp lệ. Hết kỳ hoặc rút hợp lệ được hoàn 100%% gốc, không có lãi hay INK thưởng." % [WalletVaultEngine.ink_pi_label(amount), maxi(1, days)],
		{"story": story_title, "bucket": WalletVaultTypes.BUCKET_STAKE}
	)
	last_event = "Đã stake %s cho “%s” · kỳ %d ngày." % [WalletVaultEngine.ink_pi_label(amount), story_title, maxi(1, days)]
	_save()
	changed.emit()
	return {"ok": true, "message": last_event, "position": position}


func refund_stake(id: String, allow_early: bool = false) -> Dictionary:
	var position := _find(stakes, id)
	if position.is_empty():
		return {"ok": false, "message": "Không tìm thấy vị thế stake."}
	if str(position.get("status", "")) != WalletVaultTypes.STAKE_ACTIVE:
		return {"ok": false, "message": "Vị thế stake đã được hoàn trước đó."}
	var ends_at := int(position.get("ends_at", now()))
	if not allow_early and now() < ends_at:
		return {"ok": false, "message": "Còn %d ngày nữa mới hết kỳ stake." % WalletVaultEngine.days_left(ends_at, now())}
	var amount := float(position.get("amount_ink", 0.0))
	position["status"] = WalletVaultTypes.STAKE_REFUNDED
	position["refunded_at"] = now()
	_credit(amount)
	wallet.save_now()
	_add_ledger(
		WalletVaultTypes.TYPE_STAKE_REFUND,
		"Hoàn stake 100%% gốc · %s" % str(position.get("story_title", "Tác phẩm")),
		amount,
		"Đã hoàn 100%",
		"Hoàn đủ %s gốc về số dư khả dụng; không phát sinh lãi hoặc INK thưởng." % WalletVaultEngine.ink_pi_label(amount),
		{"story": str(position.get("story_title", "")), "bucket": WalletVaultTypes.BUCKET_STAKE}
	)
	last_event = "Đã hoàn 100%% gốc stake %s." % WalletVaultEngine.ink_pi_label(amount)
	_save()
	changed.emit()
	return {"ok": true, "message": last_event, "amount_ink": amount}


func refund_due_stakes() -> Array:
	var refunded: Array = []
	for position in stakes.duplicate():
		if str(position.get("status", "")) != WalletVaultTypes.STAKE_ACTIVE:
			continue
		if now() < int(position.get("ends_at", now())):
			continue
		var result := refund_stake(str(position.get("id", "")), true)
		if bool(result.get("ok", false)):
			refunded.append(str(position.get("id", "")))
	return refunded


# ---------------------------------------------------------------- Tip trực tiếp

func receive_tip(amount_ink: float, reader_name: String, story_title: String) -> Dictionary:
	var amount := snappedf(amount_ink, 0.01)
	if amount <= 0.0:
		return {"ok": false, "message": "Số INK tip phải lớn hơn 0."}
	_credit(amount)
	wallet.save_now()
	_add_ledger(
		WalletVaultTypes.TYPE_TIP,
		"Tip trực tiếp · %s" % story_title,
		amount,
		"Hoàn tất",
		"%s INK từ độc giả %s. Tip cộng thẳng vào số dư khả dụng, không bị khóa 90 ngày." % [WalletVaultEngine.ink_pi_label(amount), reader_name],
		{"story": story_title, "reader": reader_name, "bucket": WalletVaultTypes.BUCKET_TIP}
	)
	last_event = "Đã nhận %s tip trực tiếp." % WalletVaultEngine.ink_pi_label(amount)
	_save()
	changed.emit()
	return {"ok": true, "message": last_event, "amount_ink": amount}


# ---------------------------------------------------------------- ký quỹ tác phẩm

func release_story_escrow(story_id: String) -> Dictionary:
	for escrow in wallet.story_escrows:
		if str(escrow.get("story_id", "")) != story_id:
			continue
		if str(escrow.get("status", "")) != AuthorPublishTypes.STATUS_SAFE:
			return {"ok": false, "message": "Ký quỹ không ở trạng thái an toàn để hoàn."}
		if now() < int(escrow.get("refund_due_at", now())):
			return {"ok": false, "message": "Còn %d ngày nữa mới hết chu kỳ ký quỹ 90 ngày." % WalletVaultEngine.days_left(int(escrow.get("refund_due_at", now())), now())}
		var amount := float(escrow.get("deposit_ink", WalletVaultTypes.STORY_DEPOSIT_INK))
		var result: Dictionary = wallet.refund_story_escrow(
			story_id,
			"Hoàn ký quỹ 90 ngày · %s" % str(escrow.get("title", "Tác phẩm")),
			"Không có vi phạm trong 90 ngày: hoàn đủ %s." % WalletVaultEngine.ink_pi_label(amount)
		)
		if not bool(result.get("ok", false)):
			return result
		escrow["status"] = AuthorPublishTypes.STATUS_REFUNDED
		escrow["refunded_at"] = now()
		escrow["resolution"] = {
			"verdict": AuthorPublishTypes.VERDICT_CLEAN,
			"at": now(),
			"message": "Hết 90 ngày sạch vi phạm: hoàn đủ 1.000 INK về ví khả dụng."
		}
		wallet_delta = snappedf(wallet_delta + amount, 0.01)
		wallet.save_now()
		last_event = "Đã hoàn ký quỹ %s cho “%s”." % [WalletVaultEngine.ink_pi_label(amount), str(escrow.get("title", "Tác phẩm"))]
		_save()
		changed.emit()
		return {"ok": true, "message": last_event, "amount_ink": amount}
	return {"ok": false, "message": "Không tìm thấy ký quỹ của tác phẩm."}


func _refund_due_story_escrows() -> Array:
	var refunded: Array = []
	for escrow in wallet.story_escrows.duplicate():
		if str(escrow.get("status", "")) != AuthorPublishTypes.STATUS_SAFE:
			continue
		if now() < int(escrow.get("refund_due_at", now())):
			continue
		var result := release_story_escrow(str(escrow.get("story_id", "")))
		if bool(result.get("ok", false)):
			refunded.append(str(escrow.get("story_id", "")))
	return refunded


# ---------------------------------------------------------------- mô phỏng thời gian

func advance_days(days: int) -> Dictionary:
	var shift := maxi(0, days) * 86400
	if shift <= 0:
		return {"ok": false, "message": "Số ngày tua phải lớn hơn 0."}
	now_override = now() + shift
	for escrow in wallet.story_escrows:
		if not AuthorPublishTypes.is_active(str(escrow.get("status", ""))):
			continue
		escrow["started_at"] = int(escrow.get("started_at", now())) - shift
		escrow["refund_due_at"] = int(escrow.get("refund_due_at", now())) - shift
	var released := release_due_translations()
	var expired := expire_due_reports()
	var stakes_refunded := refund_due_stakes()
	var escrows_refunded := _refund_due_story_escrows()
	last_event = "Đã tua %d ngày · mở khóa %d doanh thu · hoàn %d cọc tố cáo · hoàn %d stake · hoàn %d ký quỹ." % [days, released.size(), expired.size(), stakes_refunded.size(), escrows_refunded.size()]
	wallet.save_now()
	_save()
	changed.emit()
	return {
		"ok": true,
		"message": last_event,
		"released": released,
		"expired": expired,
		"stakes_refunded": stakes_refunded,
		"escrows_refunded": escrows_refunded
	}


func reset_demo() -> Dictionary:
	if wallet_delta > 0.0:
		wallet.available_leaf = snappedf(maxf(0.0, wallet.available_leaf - wallet_delta), 0.01)
	elif wallet_delta < 0.0:
		wallet.available_leaf = snappedf(wallet.available_leaf + absf(wallet_delta), 0.01)
	wallet_delta = 0.0
	now_override = 0
	var seed_escrow := wallet.escrow_record(AuthorPublishData.SEED_STORY_ID)
	var restore_escrow := false
	if not seed_escrow.is_empty():
		var previous_status := str(seed_escrow.get("status", ""))
		restore_escrow = previous_status == AuthorPublishTypes.STATUS_REFUNDED or previous_status == AuthorPublishTypes.STATUS_FORFEITED
		if previous_status == AuthorPublishTypes.STATUS_REFUNDED:
			wallet.story_escrow_locked_leaf = snappedf(wallet.story_escrow_locked_leaf + 0.0, 0.01)
		var started := _system_now() - AuthorPublishData.SEED_DAYS_ELAPSED * 86400
		seed_escrow["started_at"] = started
		seed_escrow["refund_due_at"] = started + AuthorPublishTypes.STORY_DEPOSIT_DAYS * 86400
		seed_escrow["status"] = AuthorPublishTypes.STATUS_SAFE
		seed_escrow["refunded_at"] = 0
		seed_escrow["resolved_at"] = 0
		seed_escrow["resolution"] = {}
	if restore_escrow:
		wallet.story_escrow_locked_leaf = snappedf(wallet.story_escrow_locked_leaf + WalletVaultTypes.STORY_DEPOSIT_INK, 0.01)
	_seed(_system_now())
	last_event = "Đã đặt lại kịch bản ví mẫu."
	wallet.save_now()
	_save()
	changed.emit()
	return {"ok": true, "message": last_event}


# ---------------------------------------------------------------- lưu trữ

func _save() -> void:
	if not persist_enabled:
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	var payload := {
		"version": SAVE_VERSION,
		"now_override": now_override,
		"wallet_delta": wallet_delta,
		"seq": _seq,
		"last_event": last_event,
		"translation": translation,
		"reports": reports,
		"appeal": appeal,
		"stakes": stakes,
		"ledger": ledger
	}
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()


func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	if int(data.get("version", 0)) != SAVE_VERSION:
		return
	var stored_translation: Variant = data.get("translation", [])
	if typeof(stored_translation) == TYPE_ARRAY:
		translation = stored_translation
	var stored_reports: Variant = data.get("reports", [])
	if typeof(stored_reports) == TYPE_ARRAY:
		reports = stored_reports
	var stored_appeal: Variant = data.get("appeal", {})
	if typeof(stored_appeal) == TYPE_DICTIONARY:
		appeal = stored_appeal
	var stored_stakes: Variant = data.get("stakes", [])
	if typeof(stored_stakes) == TYPE_ARRAY:
		stakes = stored_stakes
	var stored_ledger: Variant = data.get("ledger", [])
	if typeof(stored_ledger) == TYPE_ARRAY:
		ledger = stored_ledger
	now_override = int(data.get("now_override", 0))
	wallet_delta = float(data.get("wallet_delta", 0.0))
	_seq = int(data.get("seq", 0))
	last_event = str(data.get("last_event", last_event))
