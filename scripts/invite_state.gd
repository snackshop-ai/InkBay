class_name InviteState
extends RefCounted

## Mã mời (Invite Code) — kinh tế khép kín, không in thêm INK.
##
## Mỗi tài khoản chỉ liên kết đúng một mã mời và không được tự mời chính mình.
## Khi người được mời dùng INK khả dụng mở khóa một chương trả phí, 1% giá mở
## khóa được trích từ 10% phí nền tảng: 90% tác giả/dịch giả (khóa 90 ngày),
## 1% cho người mời (giữ rà soát 90 ngày), phần còn lại của 10% (+ dư lẻ) nền
## tảng giữ. Không áp dụng cho tip, cọc hay stake.
##
## Hoa hồng đang giữ không nằm trong ví của ai. Đủ 90 ngày không vi phạm thì
## được giải phóng cho người mời; nếu chương/tác phẩm bị chốt vi phạm thì khoản
## 1% tương ứng bị thu hồi đồng bộ trên sổ cái (không bao giờ in INK ảo).

signal changed

const SAVE_PATH := "user://invite_codes.json"
const COMMISSION_PCT := 1.0
const LOCK_DAYS := 90
const LOCK_SECONDS := LOCK_DAYS * 86400
const STATUS_PENDING := "pending"
const STATUS_AVAILABLE := "available"
const STATUS_CLAWED := "clawed"
const MAX_COMMISSIONS := 400
const CODE_LENGTH := InviteCode.LENGTH
const MAX_CODE_ATTEMPTS := InviteCode.MAX_ATTEMPTS

var store: Variant = null
var wallet_state: Variant = null
var wallet_resolver: Callable = Callable()
var persist_enabled := true
var save_path := SAVE_PATH
var now_override := 0

## CODE đã chuẩn hóa → account_id
var code_index: Dictionary = {}
## account_id → CODE cá nhân
var account_codes: Dictionary = {}
## invitee_account_id → {code, inviter_account_id, linked_at}
var links: Dictionary = {}
## Lịch sử hoa hồng, mới nhất ở đầu.
var commissions: Array = []
var last_event := ""


func initialize(p_store: Variant, p_wallet: Variant = null) -> void:
	store = p_store
	wallet_state = p_wallet
	_load()
	_repair_index()
	_save()


# ---------------------------------------------------------------- mã cá nhân

## Chuỗi người dùng nhập → khóa tra cứu.
## Mã mời gồm đúng 6 ký tự, phân biệt hoa/thường.
func normalize_code(raw: String) -> String:
	return raw.strip_edges()


## Mã cá nhân ổn định của một tài khoản; đăng ký luôn vào danh mục tra cứu.
## Mã cũ (không đúng 6 ký tự) chỉ còn là bí danh, tài khoản được cấp mã mới.
func personal_code(account_id: String) -> String:
	var account := account_id.strip_edges()
	if account.is_empty():
		return ""
	if account_codes.has(account):
		var existing := str(account_codes[account])
		if InviteCode.is_valid(existing) and str(code_index.get(existing, "")) == account:
			return existing
	var code := _allocate_code(account)
	if code.is_empty():
		return str(account_codes.get(account, ""))
	return code


func register_code(raw_code: String, account_id: String) -> String:
	var account := account_id.strip_edges()
	var code := normalize_code(raw_code)
	if account.is_empty() or code.is_empty():
		return ""
	if not InviteCode.is_valid(code):
		return ""
	var owner := str(code_index.get(code, ""))
	if not owner.is_empty() and owner != account:
		return ""
	code_index[code] = account
	account_codes[account] = code
	_save()
	return code


func account_for_code(raw_code: String) -> String:
	var code := normalize_code(raw_code)
	if code.is_empty():
		return ""
	return str(code_index.get(code, ""))


func account_label(account_id: String) -> String:
	var account := account_id.strip_edges()
	if store != null and str(store.get("current_account_id")) == account and store.has_method("current_author_name"):
		var name := str(store.call("current_author_name")).strip_edges()
		if not name.is_empty():
			return name
	return account if not account.is_empty() else "Tài khoản INKBAY"


# ---------------------------------------------------------------- liên kết

func linked_entry(account_id: String) -> Dictionary:
	var entry: Variant = links.get(account_id.strip_edges(), {})
	if typeof(entry) != TYPE_DICTIONARY:
		return {}
	return entry


func linked_code(account_id: String) -> String:
	return str(linked_entry(account_id).get("code", ""))


func is_linked(account_id: String) -> bool:
	return not linked_code(account_id).is_empty()


func inviter_for(account_id: String) -> String:
	return str(linked_entry(account_id).get("inviter_account_id", "")).strip_edges()


func link(invitee_id: String, raw_code: String) -> Dictionary:
	var invitee := invitee_id.strip_edges()
	if invitee.is_empty():
		return {"ok": false, "code": "no_account", "message": "Bạn cần đăng nhập tài khoản INKBAY trước khi liên kết mã mời."}
	if is_linked(invitee):
		return {
			"ok": false,
			"code": "already_linked",
			"message": "Tài khoản đã liên kết mã mời %s và không thể đổi." % linked_code(invitee)
		}
	var code := normalize_code(raw_code)
	if code.is_empty():
		return {"ok": false, "code": "empty", "message": "Hãy nhập mã mời trước khi áp dụng."}
	if not InviteCode.is_valid(code):
		return {
			"ok": false,
			"code": "bad_format",
			"message": "Mã mời phải đúng 6 ký tự, gồm chữ hoa, chữ thường và chữ số."
		}
	var inviter := account_for_code(code)
	if inviter.is_empty():
		return {"ok": false, "code": "not_found", "message": "Mã mời không tồn tại. Kiểm tra lại mã và thử lại."}
	if inviter == invitee:
		return {"ok": false, "code": "self_invite", "message": "Không thể tự mời chính mình. Hãy nhập mã của người khác."}
	var inviter_link := linked_entry(inviter)
	if not inviter_link.is_empty() and str(inviter_link.get("inviter_account_id", "")) == invitee:
		return {"ok": false, "code": "cycle", "message": "Không thể liên kết: mã này thuộc tài khoản đang được bạn giới thiệu."}
	links[invitee] = {
		"code": code,
		"inviter_account_id": inviter,
		"linked_at": _now()
	}
	last_event = "Đã liên kết mã mời %s." % code
	_save()
	changed.emit()
	return {"ok": true, "code": "linked", "message": last_event, "invite_code": code, "inviter_account_id": inviter}


# ---------------------------------------------------------------- hoa hồng

## Ghi hoa hồng 1% cho một lượt mở khóa chương trả phí. Trả về {} nếu người mua
## chưa liên kết mã, hoặc giá quá nhỏ để 1% làm tròn xuống bằng 0.
func record_purchase(invitee_id: String, story: Dictionary, chapter: Dictionary, purchase_id: String, price_ink: float, at: int = 0, chapter_label: String = "") -> Dictionary:
	var invitee := invitee_id.strip_edges()
	var inviter := inviter_for(invitee)
	if invitee.is_empty() or inviter.is_empty() or inviter == invitee:
		return {}
	var purchase := str(purchase_id)
	if purchase.is_empty() or _commission_for_purchase(purchase) >= 0:
		return {}
	var price_cents := WalletVaultEngine.to_cents(price_ink)
	var commission_cents := int(floor(float(price_cents) * COMMISSION_PCT / 100.0))
	if commission_cents <= 0:
		return {}
	var now := at if at > 0 else _now()
	var commission := {
		"id": "IVC-%d-%03d" % [now, commissions.size() + 1],
		"inviter_account_id": inviter,
		"invitee_account_id": invitee,
		"story_id": str(story.get("id", "")),
		"story_title": str(story.get("title", "Tác phẩm")),
		"chapter_id": str(chapter.get("id", "")),
		"chapter_label": chapter_label if not chapter_label.is_empty() else "Chương %d" % int(chapter.get("index", 0)),
		"purchase_id": purchase,
		"price_ink": WalletVaultEngine.from_cents(price_cents),
		"commission_ink": WalletVaultEngine.from_cents(commission_cents),
		"status": STATUS_PENDING,
		"created_at": now,
		"release_at": now + LOCK_SECONDS,
		"released_at": 0,
		"clawed_at": 0,
		"clawed_ink": 0.0,
		"credited": false
	}
	commissions.push_front(commission)
	while commissions.size() > MAX_COMMISSIONS:
		commissions.pop_back()
	last_event = "Ghi nhận hoa hồng 1%% · %s INK từ “%s”." % [UiKit.token(float(commission.get("commission_ink", 0.0))), str(commission.get("story_title", ""))]
	_save()
	changed.emit()
	return commission


## Giải phóng các khoản đã đủ 90 ngày rà soát và ghi có đúng ví người mời.
## Trong Sandbox, wallet_resolver tìm ví riêng của các tài khoản mô phỏng khác.
func release_due(now_ts: int = 0) -> Dictionary:
	var now := now_ts if now_ts > 0 else _now()
	var local_id := _local_id()
	var released_ink := 0.0
	var changed_count := 0
	for item in commissions:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var status := str(item.get("status", STATUS_PENDING))
		if status == STATUS_PENDING and int(item.get("release_at", 0)) > now:
			continue
		if status != STATUS_PENDING and not (status == STATUS_AVAILABLE and not bool(item.get("credited", false))):
			continue
		var inviter_id := str(item.get("inviter_account_id", ""))
		var target_wallet: Variant = null
		if inviter_id == local_id:
			target_wallet = wallet_state
		elif wallet_resolver.is_valid():
			target_wallet = wallet_resolver.call(inviter_id)
		if target_wallet == null or not target_wallet.has_method("credit_available_ink"):
			continue
		var amount := float(item.get("commission_ink", 0.0))
		if amount <= 0.0:
			continue
		if status == STATUS_PENDING:
			item["status"] = STATUS_AVAILABLE
			item["released_at"] = now
		target_wallet.call(
			"credit_available_ink",
			amount,
			"Hoa hồng mã mời · %s" % str(item.get("story_title", "Tác phẩm")),
			"Hoa hồng 1%% từ lượt mở khóa của người được mời %s; đã đủ 90 ngày rà soát." % account_label(str(item.get("invitee_account_id", ""))),
			"invite_commission"
		)
		item["credited"] = true
		changed_count += 1
		released_ink += amount
	if changed_count > 0:
		_save()
		changed.emit()
	return {"released_ink": snappedf(released_ink, 0.01), "changed_count": changed_count}


## Thu hồi hoa hồng của các lượt mở khóa đã hoàn tiền khi tác phẩm bị chốt vi
## phạm. Khoản còn giữ được đưa lại quỹ đối soát; khoản đã trả cho người mời
## đang đăng nhập bị khấu trừ từ số dư khả dụng, thiếu thì ghi nợ đối soát.
func clawback_purchases(purchase_ids: Array, case_id: String, story_title: String) -> Dictionary:
	var wanted := {}
	for raw_id in purchase_ids:
		var key := str(raw_id)
		if not key.is_empty():
			wanted[key] = true
	if wanted.is_empty():
		return {"clawed_count": 0, "pool_ink": 0.0, "debt_ink": 0.0, "external_ink": 0.0}
	var local_id := _local_id()
	var pool_ink := 0.0
	var debt_ink := 0.0
	var external_ink := 0.0
	var clawed_count := 0
	var now := _now()
	for item in commissions:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var status := str(item.get("status", ""))
		if status == STATUS_CLAWED or not wanted.has(str(item.get("purchase_id", ""))):
			continue
		var amount := WalletVaultEngine.to_cents(float(item.get("commission_ink", 0.0)))
		if amount <= 0:
			continue
		item["status"] = STATUS_CLAWED
		item["clawed_at"] = now
		item["clawed_ink"] = WalletVaultEngine.from_cents(amount)
		item["credited"] = false
		clawed_count += 1
		if status == STATUS_PENDING:
			# Khoản 1% còn giữ trong quỹ mã mời, đưa lại quỹ đối soát.
			pool_ink += amount
			continue
		var inviter := str(item.get("inviter_account_id", ""))
		if inviter == local_id and wallet_state != null:
			var available_cents := WalletVaultEngine.to_cents(float(wallet_state.get("available_leaf")))
			var take := mini(amount, maxi(0, available_cents))
			if take > 0:
				wallet_state.set("available_leaf", WalletVaultEngine.from_cents(available_cents - take))
				pool_ink += take
			var owed := amount - take
			if owed > 0:
				debt_ink += owed
				if wallet_state.has_method("add_recovery_debt"):
					wallet_state.call(
						"add_recovery_debt",
						WalletVaultEngine.from_cents(owed),
						case_id,
						story_title,
						inviter,
						account_label(inviter),
						"Thu hồi hoa hồng mã mời đã giải phóng của tác phẩm vi phạm; khấu trừ tiếp khi có INK."
					)
		else:
			# Tài khoản khác: ghi nhận đã thu hồi trên sổ cái của họ, không đụng ví cục bộ.
			external_ink += amount
	if clawed_count > 0:
		last_event = "Đã thu hồi %d khoản hoa hồng mã mời do tác phẩm vi phạm." % clawed_count
		_save()
		changed.emit()
	return {
		"clawed_count": clawed_count,
		"pool_ink": WalletVaultEngine.from_cents(pool_ink),
		"debt_ink": WalletVaultEngine.from_cents(debt_ink),
		"external_ink": WalletVaultEngine.from_cents(external_ink)
	}


func summary(account_id: String) -> Dictionary:
	var account := account_id.strip_edges()
	var valid_invitees := 0
	for invitee_id in links.keys():
		var entry: Variant = links[invitee_id]
		if typeof(entry) == TYPE_DICTIONARY and str(entry.get("inviter_account_id", "")) == account:
			valid_invitees += 1
	var available_cents := 0
	var pending_cents := 0
	var clawed_cents := 0
	var rows: Array = []
	for item in commissions:
		if typeof(item) != TYPE_DICTIONARY or str(item.get("inviter_account_id", "")) != account:
			continue
		var status := str(item.get("status", STATUS_PENDING))
		var amount := WalletVaultEngine.to_cents(float(item.get("commission_ink", 0.0)))
		if status == STATUS_AVAILABLE:
			available_cents += amount
		elif status == STATUS_CLAWED:
			clawed_cents += amount
		else:
			pending_cents += amount
		rows.append(_row_view(item))
	var linked := linked_entry(account)
	return {
		"account_id": account,
		"personal_code": personal_code(account),
		"valid_invitees": valid_invitees,
		"available_ink": WalletVaultEngine.from_cents(available_cents),
		"pending_ink": WalletVaultEngine.from_cents(pending_cents),
		"clawed_ink": WalletVaultEngine.from_cents(clawed_cents),
		"total_ink": WalletVaultEngine.from_cents(available_cents + pending_cents),
		"rows": rows,
		"linked": linked,
		"linked_code": str(linked.get("code", "")),
		"inviter_account_id": str(linked.get("inviter_account_id", "")),
		"inviter_label": account_label(str(linked.get("inviter_account_id", ""))) if not linked.is_empty() else ""
	}


func commissions_for(account_id: String, status_filter: String = "") -> Array:
	var account := account_id.strip_edges()
	var rows: Array = []
	if account.is_empty():
		return rows
	for item in commissions:
		if typeof(item) != TYPE_DICTIONARY or str(item.get("inviter_account_id", "")) != account:
			continue
		var status := str(item.get("status", STATUS_PENDING))
		if not status_filter.is_empty() and status != status_filter:
			continue
		rows.append(_row_view(item))
	return rows


func _row_view(item: Dictionary) -> Dictionary:
	var status := str(item.get("status", STATUS_PENDING))
	var created_at := int(item.get("created_at", 0))
	return {
		"id": str(item.get("id", "")),
		"invitee_account_id": str(item.get("invitee_account_id", "")),
		"invitee_label": account_label(str(item.get("invitee_account_id", ""))),
		"story_title": str(item.get("story_title", "Tác phẩm")),
		"chapter_label": str(item.get("chapter_label", "Chương")),
		"price_ink": snappedf(float(item.get("price_ink", 0.0)), 0.01),
		"commission_ink": snappedf(float(item.get("commission_ink", 0.0)), 0.01),
		"status": status,
		"created_at": created_at,
		"date_label": WalletVaultEngine.date_label(created_at),
		"release_at": int(item.get("release_at", 0)),
		"clawed_ink": snappedf(float(item.get("clawed_ink", 0.0)), 0.01)
	}


# ---------------------------------------------------------------- nội bộ

func _commission_for_purchase(purchase_id: String) -> int:
	for index in range(commissions.size()):
		var item: Variant = commissions[index]
		if typeof(item) == TYPE_DICTIONARY and str(item.get("purchase_id", "")) == purchase_id:
			return index
	return -1


## Cấp mã 6 ký tự duy nhất cho tài khoản. Đây là cửa duy nhất ghi mã mới vào
## danh mục: chỉ ghi sau khi InviteCode xác nhận mã chưa có chủ, nên hai tài
## khoản không thể nhận cùng một mã kể cả khi sinh song song.
func _allocate_code(account: String) -> String:
	var code := InviteCode.generate_unique(_code_taken, MAX_CODE_ATTEMPTS)
	if code.is_empty():
		return ""
	code_index[code] = account
	account_codes[account] = code
	_save()
	return code


func _code_taken(candidate: String) -> bool:
	return not str(code_index.get(candidate, "")).is_empty()


## Dọn danh mục sau khi nạp tệp: mỗi mã chỉ thuộc một tài khoản, không giữ
## ánh xạ mồ côi. Mã cũ đúng chủ vẫn ở lại làm bí danh tra cứu.
func _repair_index() -> void:
	var seen: Dictionary = {}
	for raw in code_index.keys().duplicate():
		var code := str(raw)
		var owner := str(code_index[raw]).strip_edges()
		if not InviteCode.is_valid(code) or owner.is_empty() or seen.has(code):
			code_index.erase(raw)
			continue
		seen[code] = owner
	for account in account_codes.keys().duplicate():
		var code := str(account_codes[account])
		if not InviteCode.is_valid(code) or str(code_index.get(code, "")) != str(account):
			account_codes.erase(account)


func _local_id() -> String:
	if store != null:
		var value: Variant = store.get("current_account_id")
		if value != null and not str(value).strip_edges().is_empty():
			return str(value).strip_edges()
	return ""


func _now() -> int:
	return now_override if now_override > 0 else int(Time.get_unix_time_from_system())


func _load() -> void:
	if not persist_enabled:
		return
	if not FileAccess.file_exists(save_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var loaded_codes: Variant = parsed.get("code_index", {})
	if typeof(loaded_codes) == TYPE_DICTIONARY:
		code_index = loaded_codes
	var loaded_accounts: Variant = parsed.get("account_codes", {})
	if typeof(loaded_accounts) == TYPE_DICTIONARY:
		account_codes = loaded_accounts
	var loaded_links: Variant = parsed.get("links", {})
	if typeof(loaded_links) == TYPE_DICTIONARY:
		links = loaded_links
	var loaded_commissions: Variant = parsed.get("commissions", [])
	if typeof(loaded_commissions) == TYPE_ARRAY:
		commissions = loaded_commissions


func _save() -> void:
	if not persist_enabled:
		return
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({
		"code_index": code_index,
		"account_codes": account_codes,
		"links": links,
		"commissions": commissions
	}))
	file.close()
