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
var save_path := SAVE_PATH


func initialize(p_wallet: WalletState, p_store: Variant) -> void:
	wallet = p_wallet
	store = p_store
	translation = []
	reports = []
	appeal = {}
	stakes = []
	ledger = []
	member_name = ""
	_load()
	_save()


func _system_now() -> int:
	return int(Time.get_unix_time_from_system())


func now() -> int:
	if now_override > 0:
		return now_override
	return _system_now()


func _seed(at: int) -> void:
	translation = []
	reports = []
	appeal = {}
	stakes = []
	ledger = []
	last_event = "Ví khởi tạo sạch; chưa có giao dịch."


## Bổ sung các bản ghi mẫu còn thiếu cho Lịch sử biến động INK.
# Chỉ thêm bản ghi lịch sử đã đối soát, không đổi số dư và không sinh INK.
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


func invite_commissions(status_filter: String = "") -> Array:
	if wallet == null:
		return []
	var invite_state: Variant = wallet.get("invite_state")
	if invite_state == null or not invite_state.has_method("commissions_for"):
		return []
	var account_id := str(wallet.call("local_user_id")) if wallet.has_method("local_user_id") else ""
	if account_id.is_empty():
		return []
	return invite_state.call("commissions_for", account_id, status_filter)


func pending_invite_total() -> float:
	var total := 0.0
	for raw in invite_commissions(InviteState.STATUS_PENDING):
		var item: Dictionary = raw
		total += float(item.get("commission_ink", 0.0))
	return snappedf(total, 0.01)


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
			"label": "Ký quỹ tác phẩm · khóa 365 ngày",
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
	var author_locked := snappedf(float(wallet.author_revenue_locked_leaf), 0.01)
	if author_locked > 0.009:
		rows.append({
			"key": "author_revenue",
			"label": "Doanh thu tác giả · khóa 90 ngày",
			"ink": author_locked
		})
	var invite_locked := pending_invite_total()
	if invite_locked > 0.009:
		rows.append({
			"key": "invite_commission",
			"label": "Hoa hồng mã mời · rà soát 90 ngày",
			"ink": invite_locked
		})
	return rows


func locked_total_exact() -> float:
	var total := 0.0
	for row in locked_breakdown():
		var item: Dictionary = row
		total += float(item.get("ink", 0.0))
	return snappedf(total, 0.01)


## Chi tiết từng khoản đang khóa cho sheet "Xem chi tiết" trên Ví.
# Số INK lấy thẳng từ locked_breakdown() nên tổng luôn khớp locked_total_exact()
# và không có khoản nào bị đếm hai lần hay tự sinh thêm INK.
func locked_details() -> Array:
	var rows: Array = []
	for raw in locked_breakdown():
		var item: Dictionary = (raw as Dictionary).duplicate(true)
		var ink := float(item.get("ink", 0.0))
		if ink <= 0.0:
			continue
		item["pi"] = WalletVaultEngine.to_pi(ink)
		var meta := _locked_meta(str(item.get("key", "")))
		for key in meta.keys():
			item[key] = meta[key]
		rows.append(item)
	return rows


func _locked_meta(key: String) -> Dictionary:
	match key:
		"story":
			var since := 0
			var due := 0
			var titles: Array = []
			var unlock_items: Array = []
			for raw in wallet.story_escrows:
				var escrow: Dictionary = raw
				if not AuthorPublishTypes.is_active(str(escrow.get("status", AuthorPublishTypes.STATUS_SAFE))):
					continue
				var amount := float(escrow.get("deposit_ink", 0.0))
				if amount <= 0.0:
					continue
				var title := str(escrow.get("title", "")).strip_edges()
				if not title.is_empty():
					titles.append(title)
				var started := int(escrow.get("started_at", 0))
				var refund_due := int(escrow.get("refund_due_at", 0))
				if refund_due <= 0 and started > 0:
					refund_due = AuthorPublishEngine.refund_due_at(started)
				if started > 0 and (since == 0 or started < since):
					since = started
				if refund_due > 0 and (due == 0 or refund_due < due):
					due = refund_due
				unlock_items.append({
					"label": title if not title.is_empty() else "Ký quỹ tác phẩm",
					"amount_ink": amount,
					"since": started,
					"unlock_at": refund_due,
					"unlock": "Đủ 365 ngày và không có kết luận vi phạm."
				})
			return {
				"reason": "Ký quỹ bắt buộc khi đăng truyện gốc; giữ đủ 365 ngày để bảo đảm quyền tác giả.",
				"since": since,
				"unlock_at": due,
				"unlock": "Hoàn đủ cọc khi hết 365 ngày không vi phạm; vi phạm thì tịch thu theo kết luận.",
				"sources": titles,
				"unlock_items": unlock_items
			}
		"translation":
			var since := 0
			var due := 0
			var titles: Array = []
			var unlock_items: Array = []
			for raw in translation:
				var entry: Dictionary = raw
				if str(entry.get("status", "")) != WalletVaultTypes.TX_LOCKED:
					continue
				var earned := int(entry.get("earned_at", 0))
				var release := earned + WalletVaultTypes.TRANSLATION_LOCK_DAYS * 86400 if earned > 0 else 0
				if since == 0 or earned < since:
					if earned > 0:
						since = earned
				if due == 0 or release < due:
					if release > 0:
						due = release
				var amount := float(entry.get("amount_ink", 0.0))
				var title := str(entry.get("story_title", "")).strip_edges()
				var chapter := str(entry.get("chapter_label", "")).strip_edges()
				var label := "%s · %s" % [title, chapter] if not chapter.is_empty() else title
				titles.append(label)
				unlock_items.append({
					"label": label if not label.is_empty() else "Doanh thu bản dịch",
					"amount_ink": amount,
					"since": earned,
					"unlock_at": release,
					"unlock": "Hết 90 ngày và bản dịch không bị kết luận vi phạm."
				})
			return {
				"reason": "Doanh thu mở khóa bản dịch bị giữ lại để rà soát tố cáo chất lượng bản dịch.",
				"since": since,
				"unlock_at": due,
				"unlock": "Mở khóa sau 90 ngày kể từ từng khoản doanh thu, nếu bản dịch không bị kết luận vi phạm.",
				"sources": titles,
				"unlock_items": unlock_items
			}
		"translator":
			var since := 0
			var due := 0
			var sources: Array = []
			var unlock_items: Array = []
			for raw_id in wallet.translator_application_stakes.keys():
				var application_id := str(raw_id)
				var amount := float(wallet.translator_application_stakes.get(raw_id, 0.0))
				if amount <= 0.0:
					continue
				var application_entry: Dictionary = {}
				for raw_entry in wallet.ledger:
					var entry: Dictionary = raw_entry
					if str(entry.get("application_id", "")) == application_id:
						application_entry = entry
						break
				var locked_at := int(application_entry.get("at_unix", 0))
				var deadline := locked_at + 30 * 86400 if locked_at > 0 else 0
				if locked_at > 0 and (since == 0 or locked_at < since):
					since = locked_at
				if deadline > 0 and (due == 0 or deadline < due):
					due = deadline
				var label := str(application_entry.get("label", "Cọc ứng tuyển dịch giả"))
				sources.append(label)
				unlock_items.append({
					"label": label,
					"amount_ink": amount,
					"since": locked_at,
					"unlock_at": deadline,
					"unlock": "Hoàn khi tác giả quyết định; nếu chưa được chọn, mốc chờ tối đa là 30 ngày kể từ lúc nộp đơn."
				})
			return {
				"reason": "Cọc 200 INK khi ứng tuyển vị trí dịch giả cho một cặp ngôn ngữ.",
				"since": since,
				"unlock_at": due,
				"unlock": "Hoàn đủ khi tác giả chọn bạn hoặc khi hết 30 ngày chờ mà không được chọn.",
				"sources": sources,
				"unlock_items": unlock_items
			}
		"report":
			var since := 0
			var due := 0
			var unlock_items: Array = []
			for raw in reports:
				var report: Dictionary = raw
				var status := str(report.get("status", ""))
				if status != WalletVaultTypes.REPORT_COLLECTING and status != WalletVaultTypes.REPORT_OPEN:
					continue
				var opened := int(report.get("opened_at", 0))
				if opened > 0 and (since == 0 or opened < since):
					since = opened
				var deadline := opened + WalletVaultTypes.REPORT_WINDOW_DAYS * 86400 if opened > 0 else 0
				if deadline > 0 and (due == 0 or deadline < due):
					due = deadline
				var amount := float(report.get("deposit_ink", WalletVaultTypes.REPORT_DEPOSIT_INK))
				var label := str(report.get("story_title", "Vụ tố cáo"))
				unlock_items.append({
					"label": label,
					"amount_ink": amount,
					"since": opened,
					"unlock_at": deadline,
					"unlock": "Hết cửa sổ 30 ngày nếu không bị kết luận tố cáo sai."
				})
			return {
				"reason": "Cọc 20 INK khi bạn gửi tố cáo một tác phẩm, giữ trong cửa sổ 30 ngày.",
				"since": since,
				"unlock_at": due,
				"unlock": "Hoàn đủ 20 INK khi hết cửa sổ 30 ngày mà không bị kết luận tố cáo sai.",
				"sources": [],
				"unlock_items": unlock_items
			}
		"appeal":
			var opened := int(appeal.get("opened_at", 0))
			var titles: Array = []
			var story_title := str(appeal.get("story_title", "")).strip_edges()
			if not story_title.is_empty():
				titles.append(story_title)
			return {
				"reason": "Cọc 100 INK khi tác giả yêu cầu Cấp 2 & Cấp 3 xét lại kết luận vi phạm.",
				"since": opened,
				"unlock_at": 0,
				"unlock": "Thắng khiếu nại hoàn đủ 100 INK; thua thì tịch thu theo kết luận cuối.",
				"sources": titles
			}
		"moderation":
			return {
				"reason": "Cọc 5 INK cho mỗi vai trò kiểm duyệt đang giữ để bảo đảm trách nhiệm xét duyệt.",
				"since": 0,
				"unlock_at": 0,
				"unlock": "Hoàn khi kết thúc nhiệm kỳ kiểm duyệt và bàn giao đủ hồ sơ.",
				"sources": []
			}
		"stake":
			var since := 0
			var due := 0
			var titles: Array = []
			var unlock_items: Array = []
			for raw in stakes:
				var position: Dictionary = raw
				if str(position.get("status", "")) != WalletVaultTypes.STAKE_ACTIVE:
					continue
				var started := int(position.get("started_at", 0))
				var ends := int(position.get("ends_at", 0))
				if started > 0 and (since == 0 or started < since):
					since = started
				if ends > 0 and (due == 0 or ends < due):
					due = ends
				var title := str(position.get("story_title", "")).strip_edges()
				if not title.is_empty():
					titles.append(title)
				unlock_items.append({
					"label": title if not title.is_empty() else "Vị thế stake",
					"amount_ink": float(position.get("amount_ink", 0.0)),
					"since": started,
					"unlock_at": ends,
					"unlock": "Hoàn 100% vốn gốc khi hết kỳ stake."
				})
			return {
				"reason": "Bạn chủ động stake INK để nhận thưởng theo chu kỳ của tác phẩm.",
				"since": since,
				"unlock_at": due,
				"unlock": "Hoàn 100% gốc khi hết kỳ stake gần nhất.",
				"sources": titles,
				"unlock_items": unlock_items
			}
		"author_revenue":
			var since := 0
			var due := 0
			var titles: Array = []
			var unlock_items: Array = []
			for raw in wallet.author_revenue_locks:
				var row: Dictionary = raw
				if str(row.get("status", "")) != "locked":
					continue
				var locked_at := int(row.get("locked_at", 0))
				var unlock_at := int(row.get("unlock_at", 0))
				if locked_at > 0 and (since == 0 or locked_at < since):
					since = locked_at
				if unlock_at > 0 and (due == 0 or unlock_at < due):
					due = unlock_at
				var chapter := str(row.get("chapter_label", "")).strip_edges()
				var title := str(row.get("story_title", "")).strip_edges()
				var label := "%s · %s" % [title, chapter] if not chapter.is_empty() else title
				titles.append(label)
				unlock_items.append({
					"label": label if not label.is_empty() else "Doanh thu tác giả",
					"amount_ink": float(row.get("amount_ink", 0.0)),
					"since": locked_at,
					"unlock_at": unlock_at,
					"unlock": "Tự chuyển về số dư khả dụng sau đủ 90 ngày."
				})
			return {
				"reason": "Doanh thu mở khóa của tác giả được cộng thẳng vào ví và giữ 90 ngày để xử lý khiếu nại bản quyền.",
				"since": since,
				"unlock_at": due,
				"unlock": "Tự chuyển về số dư khả dụng sau đúng 90 ngày kể từ từng khoản doanh thu.",
				"sources": titles,
				"unlock_items": unlock_items
			}
		"invite_commission":
			var since := 0
			var due := 0
			var sources: Array = []
			var unlock_items: Array = []
			for raw in invite_commissions(InviteState.STATUS_PENDING):
				var item: Dictionary = raw
				var created_at := int(item.get("created_at", 0))
				var release_at := int(item.get("release_at", 0))
				if created_at > 0 and (since == 0 or created_at < since):
					since = created_at
				if release_at > 0 and (due == 0 or release_at < due):
					due = release_at
				var label := "%s · %s" % [str(item.get("story_title", "Tác phẩm")), str(item.get("chapter_label", "Chương"))]
				sources.append(label)
				unlock_items.append({
					"label": label,
					"amount_ink": float(item.get("commission_ink", 0.0)),
					"since": created_at,
					"unlock_at": release_at,
					"unlock": "Tự chuyển sang số dư khả dụng nếu không bị thu hồi do hoàn tiền vi phạm."
				})
			return {
				"reason": "Hoa hồng 1% từ lượt mở khóa của người được mời, đang được giữ để rà soát trước khi cộng vào số dư khả dụng.",
				"since": since,
				"unlock_at": due,
				"unlock": "Tự chuyển vào số dư khả dụng sau 90 ngày nếu không bị thu hồi do hoàn tiền vi phạm.",
				"sources": sources,
				"unlock_items": unlock_items
			}
		_:
			return {
				"reason": "Chênh lệch nhỏ giữa sổ cái và các nhóm khóa, được đối soát tự động.",
				"since": 0,
				"unlock_at": 0,
				"unlock": "Đối soát lại khi các giao dịch liên quan kết thúc.",
				"sources": []
			}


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
	var stored: Dictionary = appeal.get("settlement", {})
	if not stored.is_empty():
		return stored
	if appeal.is_empty():
		return {}
	var pool := float(appeal.get("forfeited_pool_ink", 0.0))
	var reporters: Array = appeal.get("reporters", [])
	var moderators: Array = appeal.get("moderators", [])
	if pool <= 0.0 or (reporters.is_empty() and moderators.is_empty()):
		return {}
	return WalletVaultEngine.violation_split(pool, reporters, moderators)

func ledger_entries(filter_key: String = WalletVaultTypes.FILTER_ALL) -> Array:
	var rows: Array = []
	for entry in ledger:
		rows.append(entry)
	for entry in wallet.ledger:
		rows.append(WalletVaultEngine.map_wallet_entry(entry))
	for raw in invite_commissions(InviteState.STATUS_PENDING):
		var item: Dictionary = raw
		var amount := snappedf(float(item.get("commission_ink", 0.0)), 0.01)
		if amount <= 0.0:
			continue
		var story_title := str(item.get("story_title", "Tác phẩm"))
		var invitee_label := str(item.get("invitee_label", item.get("invitee_account_id", "người được mời")))
		var created_at := int(item.get("created_at", 0))
		var release_at := int(item.get("release_at", 0))
		rows.append({
			"id": "INVITE-LOCKED-%s" % str(item.get("id", "")),
			"type": "invite_commission_locked",
			"label": "Hoa hồng mã mời · %s" % story_title,
			"detail": "Hoa hồng 1% từ lượt mở khóa của %s · %s, đang chờ hết kỳ rà soát 90 ngày." % [invitee_label, str(item.get("chapter_label", "Chương"))],
			"change": amount,
			"display_ink": amount,
			"unit": "INK",
			"status": "Đang khóa 90 ngày",
			"at": WalletVaultEngine.short_date_label(created_at) if created_at > 0 else "—",
			"at_unix": created_at,
			"deadline_at": release_at,
			"deadline_days": InviteState.LOCK_DAYS,
			"category": WalletVaultTypes.FILTER_LOCKED90,
			"external": false,
			"simulation_only": wallet.save_path.begins_with("user://inkbay_sandbox/")
		})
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

func add_report_reader(_id: String) -> Dictionary:
	return {"ok": false, "message": "Chỉ người dùng đã xác thực mới có thể gửi tố cáo; không thể thêm độc giả giả."}

func expire_report(id: String) -> Dictionary:
	var window := _find(reports, id)
	if window.is_empty():
		return {"ok": false, "message": "Không tìm thấy vụ tố cáo."}
	if str(window.get("status", "")) == WalletVaultTypes.REPORT_EXPIRED:
		return {"ok": false, "message": "Cọc tố cáo của vụ này đã được hoàn trước đó."}
	var current := WalletVaultEngine.report_state(window, now())
	if current != WalletVaultTypes.REPORT_EXPIRED:
		return {"ok": false, "message": "Vụ việc chưa đến mốc hoàn cọc: còn trong cửa sổ 30 ngày hoặc đã đủ điều kiện mở kiểm duyệt."}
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
			"Khiếu nại được chấp nhận: kết luận KHÔNG VI PHẠM, ký quỹ %s của tác phẩm giữ nguyên chu kỳ 365 ngày và hoàn %s cọc khiếu nại." % [WalletVaultEngine.ink_pi_label(WalletVaultTypes.STORY_DEPOSIT_INK), WalletVaultEngine.ink_pi_label(deposit)],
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

# ---------------------------------------------------------------- ký quỹ tác phẩm

func release_story_escrow(story_id: String) -> Dictionary:
	for escrow in wallet.story_escrows:
		if str(escrow.get("story_id", "")) != story_id:
			continue
		if str(escrow.get("status", "")) != AuthorPublishTypes.STATUS_SAFE:
			return {"ok": false, "message": "Ký quỹ không ở trạng thái an toàn để hoàn."}
		if now() < int(escrow.get("refund_due_at", now())):
			return {"ok": false, "message": "Còn %d ngày nữa mới hết chu kỳ ký quỹ 365 ngày." % WalletVaultEngine.days_left(int(escrow.get("refund_due_at", now())), now())}
		var amount := float(escrow.get("deposit_ink", WalletVaultTypes.STORY_DEPOSIT_INK))
		var result: Dictionary = wallet.refund_story_escrow(
			story_id,
			"Hoàn ký quỹ 365 ngày · %s" % str(escrow.get("title", "Tác phẩm")),
			"Không có vi phạm trong 365 ngày: hoàn đủ %s." % WalletVaultEngine.ink_pi_label(amount)
		)
		if not bool(result.get("ok", false)):
			return result
		escrow["status"] = AuthorPublishTypes.STATUS_REFUNDED
		escrow["refunded_at"] = now()
		escrow["resolution"] = {
			"verdict": AuthorPublishTypes.VERDICT_CLEAN,
			"at": now(),
			"message": "Hết 365 ngày sạch vi phạm: hoàn đủ 1.000 INK về ví khả dụng."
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


func reset_progress() -> Dictionary:
	return {"ok": false, "message": AppLanguage.t("Không có dữ liệu cần đặt lại; ví chỉ chứa khoản thật.")}


func reset_sandbox_account() -> void:
	if not save_path.begins_with("user://inkbay_sandbox/"):
		return
	translation = []
	reports = []
	appeal = {}
	stakes = []
	ledger = []
	wallet_delta = 0.0
	_seq = 0
	last_event = "Ví sandbox đã được đặt lại cho tài khoản đang hoạt động."
	_save()
	changed.emit()


func reset_sandbox_reports() -> void:
	if not save_path.begins_with("user://inkbay_sandbox/"):
		return
	reports = []
	appeal = {}
	var report_kinds := [
		WalletVaultTypes.TYPE_REPORT_LOCK, WalletVaultTypes.TYPE_REPORT_REFUND,
		WalletVaultTypes.TYPE_APPEAL_LOCK, WalletVaultTypes.TYPE_APPEAL_REFUND,
		WalletVaultTypes.TYPE_APPEAL_FORFEIT, WalletVaultTypes.TYPE_REPORTER_SHARE,
		WalletVaultTypes.TYPE_MODERATOR_SHARE
	]
	ledger = ledger.filter(func(raw: Variant) -> bool:
		return not (raw is Dictionary) or str((raw as Dictionary).get("type", "")) not in report_kinds
	)
	last_event = "Dữ liệu tố cáo và khiếu nại sandbox của tài khoản đã được đặt lại."
	_save()
	changed.emit()

# ---------------------------------------------------------------- lưu trữ

func _save() -> void:
	if not persist_enabled:
		return
	var file := FileAccess.open(save_path, FileAccess.WRITE)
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
	if not FileAccess.file_exists(save_path):
		return
	var file := FileAccess.open(save_path, FileAccess.READ)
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
