extends SceneTree

## Probe chạy thật app InkBay ở chế độ headless để kiểm chứng các yêu cầu Pi:
## 1) Hồ sơ có nút Đăng nhập bằng Pi ngay sau tên người dùng, đổi thành pill khi đã liên kết;
## 2) Hồ sơ hiển thị liên kết mời .pinet.com để mở trong Trình duyệt Pi;
## 3) Ví có nút Nạp bên cạnh Rút, section full-width xếp dọc và cuộn được;
##    sheet nạp mở được, xác nhận theo số Pi nhập;
## 4) sự kiện thanh toán Pi hoàn tất tự động cộng INK đúng tài khoản, có chống ghi đúp;
## 5) Khám phá dùng dải ngang (rail) ở bản desktop, lưới một cột ở bản điện thoại.
## Chạy: Summer.exe --headless --path . -s res://tests/pi_flow_boot_probe.gd
## persist của ví và mã mời được tắt ngay sau boot; các khoá Pi trong settings khôi phục cuối probe.

const CoverScript := preload("res://scripts/cover.gd")
const GridScript := preload("res://scripts/mobile/grid_flow_container.gd")


var app: Node = null
var checks := 0
var failures := 0
var saved_uid := ""
var saved_username := ""
var saved_pi_account := ""
var saved_pending := ""


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene: PackedScene = load("res://main.tscn")
	var root_node := scene.instantiate()
	get_root().add_child(root_node)
	app = root_node
	for frame in 5:
		await process_frame
	if app == null or app.get("current_view") == null:
		print("PI_FLOW_BOOT=NO_APP")
		quit(1)
		return
	var wallet: WalletState = app.get("wallet_state")
	wallet.persist_enabled = false
	var invite: InviteState = app.get("invite")
	invite.persist_enabled = false
	var settings: Dictionary = app.get("store").settings
	app.get("store").persistence_enabled = false
	saved_uid = str(settings.get("pi_uid", ""))
	saved_username = str(settings.get("pi_username", ""))
	saved_pi_account = str(settings.get("pi_account_id", ""))
	saved_pending = str(settings.get("pending_invite_code", ""))
	settings["pi_uid"] = ""
	settings["pi_username"] = ""
	settings["pi_account_id"] = ""
	settings.erase("pending_invite_code")
	await _wiring(wallet, invite)
	await _wallet_actions()
	await _all_tabs_vertical_scroll()
	await _deposit_sheet()
	await _credit_flow(wallet)
	await _profile_pi(invite)
	_seed_stories()
	await _explore_layout()
	_restore(settings)
	print("PI_FLOW_CHECKS=%d FAILED=%d" % [checks, failures])
	print("PI_FLOW_BOOT=" + ("PASS" if failures == 0 else "FAIL"))
	quit(0)


func _wiring(wallet: WalletState, invite: InviteState) -> void:
	var gateway = app.get("pi")
	_check("gateway_instance", gateway != null and gateway is PiGatewayState)
	_check("gateway_pending_map", typeof(app.get("pi_deposit_pending")) == TYPE_DICTIONARY)
	_check("gateway_settled_map", typeof(app.get("pi_settled")) == TYPE_DICTIONARY)
	_check("gateway_clock_running", _find(app, "PiGatewayClock") != null)
	_check("deposit_api_present", wallet.has_method("record_pi_deposit") and wallet.has_method("validate_pi_deposit"))
	_check("deposit_ledger_lookup_empty", wallet.find_pi_deposit("PROBE-NOPE").is_empty())
	_check("invite_personal_code_len", str(invite.personal_code(str(app.get("current_user_id")))).length() == 6)
	gateway._apply({"name": "pi-ready", "detail": {"sandbox": true}})
	gateway._apply({"name": "pi-login", "detail": {"uid": "probe-gateway-uid", "username": "probe_gateway"}})
	_check("gateway_tracks_file_bridge_login", gateway.signed_in() and gateway.is_sandbox())
	gateway._apply({"name": "pi-logout", "detail": {}})


func _wallet_actions() -> void:
	app.call("show_wallet_tab")
	for frame in 4:
		await process_frame
	var deposit := _find(app, "WalletDepositButton")
	var withdraw := _find(app, "WalletWithdrawButton")
	_check("wallet_has_deposit_button", deposit != null)
	_check("wallet_has_withdraw_button", withdraw != null)
	_check("deposit_before_withdraw", deposit != null and withdraw != null and deposit.get_index() < withdraw.get_index())
	var total_assets := _find(app, "WalletSummaryCard") as Control
	var earn_ink := _find(app, "WalletEarnInkSection") as Control
	_check("wallet_sections_stack_in_order",
		total_assets != null and earn_ink != null
		and total_assets.get_parent() == earn_ink.get_parent()
		and total_assets.get_index() < earn_ink.get_index())
	var wallet_view := app.get("current_view") as MWalletView
	var wallet_scroll: ScrollContainer = wallet_view.page_scroll if wallet_view != null else null
	_check("wallet_sections_fill_page_width",
		total_assets != null and earn_ink != null and wallet_scroll != null
		and total_assets.size.x >= wallet_scroll.size.x * 0.85
		and absf(total_assets.size.x - earn_ink.size.x) < 1.0)
	_check("wallet_vertical_scroll_enabled",
		wallet_scroll != null and wallet_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO)
	if wallet_scroll != null:
		_check("wallet_content_has_full_scroll_range", wallet_scroll.get_v_scroll_bar().max_value > 150.0,
			wallet_scroll.get_v_scroll_bar().max_value)
	if deposit != null:
		_check("deposit_label_nap", str(deposit.get("text")).strip_edges() in ["Nạp", "Top up"], str(deposit.get("text")))
		_check("deposit_enabled", not bool(deposit.get("disabled")))
		deposit.emit_signal("pressed")
		for frame in 2:
			await process_frame
		_check("deposit_button_opens_sheet", _find(app, "PiDepositAmount") != null)
	app.call("_close_sheets")


func _all_tabs_vertical_scroll() -> void:
	var tabs := [
		{"name": "explore", "method": "show_explore"},
		{"name": "library", "method": "show_library"},
		{"name": "studio", "method": "show_studio"},
		{"name": "wallet", "method": "show_wallet_tab"},
		{"name": "profile", "method": "show_profile"}
	]
	for tab in tabs:
		app.call(str(tab["method"]))
		for frame in 3:
			await process_frame
		var view: Node = app.get("current_view")
		_check("app_%s_has_vertical_scroll" % str(tab["name"]),
			view != null and _has_vertical_scroll(view))
	app.call("show_wallet_tab")
	for frame in 3:
		await process_frame


func _has_vertical_scroll(node: Node) -> bool:
	if node is ScrollContainer and (node as ScrollContainer).vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		return true
	for child in node.get_children():
		if _has_vertical_scroll(child):
			return true
	return false


func _deposit_sheet() -> void:
	app.call("open_wallet_deposit")
	for frame in 4:
		await process_frame
	var sheet_layer: Control = app.get("sheet_layer")
	_check("sheet_overlay_fills_screen",
		sheet_layer != null and sheet_layer.size.x > 0.0 and sheet_layer.size.y > 0.0,
		str(sheet_layer.size) if sheet_layer != null else "missing")
	var amount := _find(app, "PiDepositAmount")
	var confirm := _find(app, "PiDepositConfirm")
	var status := _find(app, "PiDepositStatus")
	_check("sheet_amount_field", amount != null)
	_check("sheet_confirm_button", confirm != null)
	_check("sheet_status_label", status != null)
	if confirm != null:
		_check("sheet_confirm_starts_disabled", bool(confirm.get("disabled")))
	if amount != null and confirm != null:
		amount.set("text", "0,05")
		amount.emit_signal("text_changed", "0,05")
		for frame in 3:
			await process_frame
		_check("sheet_blocks_below_min", bool(confirm.get("disabled")))
		amount.set("text", "0,5")
		amount.emit_signal("text_changed", "0,5")
		for frame in 3:
			await process_frame
		# Desktop đầu tiên không có Pi SDK: số Pi hợp lệ nhưng cổng web chặn nên
		# nút vẫn tắt; thông báo phải là trạng thái cổng Pi, không còn là lỗi nhập.
		var ok_note := _find(app, "PiDepositError")
		var ok_text := str(ok_note.get("text")) if ok_note != null else ""
		var sheet_gateway = app.get("pi")
		_check("gateway_blocks_on_desktop", sheet_gateway != null and not sheet_gateway.available() and bool(confirm.get("disabled")))
		_check("gateway_note_explained", ok_text.contains("Cổng Pi") or ok_text.contains("Pi SDK") or ok_text.contains("web"), ok_text)
	app.call("_close_sheets")
	await process_frame


func _credit_flow(wallet: WalletState) -> void:
	var before := float(wallet.available_leaf)
	var reserve_before := float(wallet.reserve_pi)
	var rows_before := _deposit_rows(wallet)
	var reference := "PROBE-REF-1"
	app.get("store").settings["pi_uid"] = "probe-credit-uid"
	app.get("store").settings["pi_account_id"] = str(app.get("current_user_id"))
	app.call("_handle_pi_event", "pi-payment-ready", {
		"payment_id": "PROBE-PAY-1", "amount": 0.5, "reference": reference, "memo": "probe nap",
		"uid": "probe-credit-uid", "account_id": str(app.get("current_user_id"))
	})
	var pending_map: Dictionary = app.get("pi_deposit_pending")
	_check("pending_tracked", pending_map.has("PROBE-PAY-1"), JSON.stringify(pending_map))
	app.call("_handle_pi_event", "pi-payment-completed", {
		"payment_id": "PROBE-PAY-1", "amount": 0.5, "pi_amount": 0.5,
		"reference": reference, "uid": "probe-credit-uid",
		"confirmation": WalletTypes.CONFIRM_SERVER, "server_verified": false, "ink_amount": 50.0
	})
	_check("client_completion_not_credited", is_equal_approx(float(wallet.available_leaf), before))
	app.call("_handle_pi_event", "pi-payment-completed", {
		"payment_id": "PROBE-PAY-1", "amount": 0.5, "pi_amount": 0.5,
		"reference": reference, "uid": "wrong-pi-uid",
		"confirmation": WalletTypes.CONFIRM_TESTNET, "server_verified": true, "ink_amount": 50.0
	})
	_check("wrong_pi_uid_not_credited", is_equal_approx(float(wallet.available_leaf), before))
	var verified_completion := {
		"payment_id": "PROBE-PAY-1", "amount": 0.5, "pi_amount": 0.5,
		"reference": reference, "uid": "probe-credit-uid",
		"account_id": str(app.get("current_user_id")),
		"confirmation": WalletTypes.CONFIRM_TESTNET, "server_verified": true, "ink_amount": 50.0
	}
	app.call("_handle_pi_event", "pi-payment-completed", verified_completion)
	var credited := float(wallet.available_leaf) - before
	_check("auto_credit_50_ink", absf(credited - 50.0) < 0.01, "%f" % credited)
	_check("reserve_grew_half", absf(float(wallet.reserve_pi) - reserve_before - 0.5) < 0.01, str(wallet.reserve_pi))
	var entry: Dictionary = wallet.find_pi_deposit("PROBE-PAY-1")
	_check("ledger_dp_entry", str(entry.get("id", "")).begins_with("DP") and str(entry.get("type", "")) == WalletTypes.TYPE_PI_DEPOSIT)
	_check("ledger_amount_pair", absf(float(entry.get("change", 0.0)) - 50.0) < 0.01 and absf(float(entry.get("pi_paid", 0.0)) - 0.5) < 0.0001)
	var settled: Dictionary = app.get("pi_settled")
	_check("reference_marked_done", str(settled.get(reference, {}).get("state", "")) == "done", JSON.stringify(settled.get(reference, {})))
	# SDK bắn lại sự kiện hoàn tất / approved / status: không được in INK lần hai.
	app.call("_handle_pi_event", "pi-payment-completed", verified_completion)
	app.call("_handle_pi_event", "pi-payment-approved", {"payment_id": "PROBE-PAY-1"})
	app.call("_handle_pi_event", "pi-payment-status", {"payment_id": "PROBE-PAY-1", "status": "completed", "amount": 0.5})
	_check("replay_no_double_credit", absf(float(wallet.available_leaf) - before - 50.0) < 0.01, str(wallet.available_leaf))
	_check("replay_single_ledger_row", _deposit_rows(wallet) == rows_before + 1, str(_deposit_rows(wallet) - rows_before))
	# Cả status cũ lẫn sự kiện server chưa xác minh đều không được phép ghi.
	var mid := float(wallet.available_leaf)
	app.call("_handle_pi_event", "pi-payment-status", {
		"payment_id": "PROBE-PAY-2", "status": "completed", "amount": 1.0, "reference": "PROBE-REF-2"
	})
	_check("status_event_not_credited", is_equal_approx(float(wallet.available_leaf), mid))
	app.call("_handle_pi_event", "pi-payment-ready", {
		"payment_id": "PROBE-PAY-2", "amount": 1.0, "reference": "PROBE-REF-2",
		"uid": "probe-credit-uid", "account_id": str(app.get("current_user_id"))
	})
	app.call("_handle_pi_event", "pi-payment-completed", {
		"payment_id": "PROBE-PAY-2", "amount": 1.0, "pi_amount": 1.0,
		"reference": "PROBE-REF-2", "uid": "probe-credit-uid",
		"account_id": str(app.get("current_user_id")),
		"confirmation": WalletTypes.CONFIRM_TESTNET, "server_verified": true, "ink_amount": 100.0
	})
	_check("verified_completion_credits_100", absf(float(wallet.available_leaf) - mid - 100.0) < 0.01, str(wallet.available_leaf))
	_check("testnet_confirmation_flag", str(wallet.find_pi_deposit("PROBE-PAY-2").get("confirmation", "")) == WalletTypes.CONFIRM_TESTNET)
	# Không có payment_id → không ghi; huỷ thanh toán → không đổi số dư.
	var guard := float(wallet.available_leaf)
	app.call("_handle_pi_event", "pi-payment-completed", {"payment_id": "", "amount": 5.0})
	_check("missing_payment_id_not_credited", is_equal_approx(float(wallet.available_leaf), guard))
	app.call("_handle_pi_event", "pi-payment-cancelled", {"payment_id": "PROBE-PAY-3"})
	_check("cancel_keeps_balance", is_equal_approx(float(wallet.available_leaf), guard))
	_check("only_two_probe_rows", _deposit_rows(wallet) == rows_before + 2, str(_deposit_rows(wallet) - rows_before))


func _profile_pi(invite: InviteState) -> void:
	app.call("show_profile")
	for frame in 4:
		await process_frame
	var login := _find(app, "PiLoginButton")
	_check("profile_login_button_when_signed_out", login != null)
	_check("login_sits_after_name_label", login != null and _after_name_row(login))
	_check("pill_absent_before_login", _find(app, "PiAccountPill") == null)
	var link := _find(app, "PinetInviteLink")
	var code := str(invite.personal_code(str(app.get("current_user_id"))))
	_check("profile_has_pinet_link", link != null)
	_check("pinet_link_shape", link != null and str(link.get("text")) == "https://inkbay.pinet.com/invite/" + code, str(link.get("text")) if link != null else "")
	_check("pinet_copy_button", _find(app, "PinetCopyButton") != null)
	_check("pinet_open_button", _find(app, "PinetOpenButton") != null)
	_check("pinet_link_readonly", link != null and not bool(link.get("editable")))
	app.call("_handle_pi_event", "pi-login", {"uid": "probe-uid-1", "username": "probe_reader"})
	app.call("show_profile")
	for frame in 4:
		await process_frame
	var pill := _find(app, "PiAccountPill")
	_check("pill_after_login", pill != null)
	_check("login_button_gone_after_login", _find(app, "PiLoginButton") == null)
	_check("pill_shows_username", pill != null and _text_of(pill).to_upper().contains("PROBE_READER"), _text_of(pill))
	_check("uid_stored", str(app.get("store").settings.get("pi_uid", "")) == "probe-uid-1")


## Bảng xếp hạng chỉ có poster khi kho truyện có tác phẩm đã công bố. Thêm ba
# truyện probe (store không ghi đĩa) để đo cả hai kiểu bố cục bằng dữ liệu thật.
func _seed_stories() -> void:
	var store: Variant = app.get("store")
	if store == null:
		return
	for index in 3:
		store.add_story("Tác Giả Probe", "Truyện Probe %d" % (index + 1), "Tóm tắt probe.", "Tiên hiệp", 0, "Mở đầu probe.")
	print("PI_FLOW_INFO seeded_stories=%d" % (store.stories as Array).size())


func _explore_layout() -> void:
	var store: Variant = app.get("store")
	var story_count := (store.stories as Array).size() if store != null else -1
	MobileUi.set_wide_mode(true)
	app.call("show_explore")
	for frame in 8:
		await process_frame
	_check("wide_mode_flag", MobileUi.is_wide_mode())
	var wide_grids := _count_type(app, GridScript)
	var wide_posters := _count_type(app, CoverScript)
	var wide_rails := _rail_boxes()
	print("PI_FLOW_INFO stories=%d wide_grids=%d wide_posters=%d wide_rails=%d notes=%d" % [
		story_count, wide_grids, wide_posters, wide_rails.size(), _board_note_count()
	])
	_check("wide_no_grid_container", wide_grids == 0, str(wide_grids))
	_check("wide_rail_boxes_present", wide_rails.size() >= 3, str(wide_rails.size()))
	_check("wide_posters_rendered", wide_posters > 0, str(wide_posters))
	_check("wide_posters_in_rail", wide_posters > 0 and _covers_under_hbox())
	_check("wide_rail_holds_several", _max_children(wide_rails) >= 2, str(_max_children(wide_rails)))
	MobileUi.set_wide_mode(false)
	app.call("show_explore")
	for frame in 8:
		await process_frame
	var phone_grids := _count_type(app, GridScript)
	var phone_cards := _count_type(app, CoverScript)
	print("PI_FLOW_INFO phone_grids=%d phone_posters=%d" % [phone_grids, phone_cards])
	_check("phone_grid_boards", phone_grids >= 3, str(phone_grids))
	_check("phone_posters_rendered", phone_cards > 0, str(phone_cards))
	_check("phone_posters_under_grid", phone_cards > 0 and _covers_under_grid())


func _rail_boxes() -> Array:
	var out: Array = []
	var queue: Array = [app]
	while not queue.is_empty():
		var current: Node = queue.pop_back()
		for child in current.get_children():
			queue.append(child)
			if child is HBoxContainer and absf((child as Control).custom_minimum_size.y - 318.0) < 0.5:
				out.append(child)
	return out


func _max_children(boxes: Array) -> int:
	var widest := 0
	for box in boxes:
		widest = maxi(widest, (box as Node).get_child_count())
	return widest


func _board_note_count() -> int:
	var found := 0
	var queue: Array = [app]
	while not queue.is_empty():
		var current: Node = queue.pop_back()
		for child in current.get_children():
			queue.append(child)
			if child is Label:
				var text := str(child.get("text"))
				if text.contains("Chưa có truyện khớp bộ lọc") or text.contains("Chưa có lượt đọc hợp lệ"):
					found += 1
	return found


func _restore(settings: Dictionary) -> void:
	app.call("_handle_pi_event", "pi-logout", {})
	settings["pi_uid"] = saved_uid
	settings["pi_username"] = saved_username
	settings["pi_account_id"] = saved_pi_account
	if saved_pending.is_empty():
		settings.erase("pending_invite_code")
	else:
		settings["pending_invite_code"] = saved_pending


func _deposit_rows(wallet: WalletState) -> int:
	return wallet.funding_entries(WalletWithdrawalEngine.FILTER_DEPOSIT).size()


func _after_name_row(node: Node) -> bool:
	var parent: Node = node.get_parent()
	if parent == null:
		return false
	for sibling in parent.get_children():
		if sibling == node:
			return false
		if sibling is Label and not str(sibling.get("text")).strip_edges().is_empty():
			return true
	return false


func _text_of(node: Node) -> String:
	for child in node.get_children():
		if child is Label:
			return str(child.get("text"))
	return ""


func _count_type(node: Node, script: Script) -> int:
	var total := 0
	if node.get_script() == script:
		total += 1
	for child in node.get_children():
		total += _count_type(child, script)
	return total


func _covers_under_grid() -> bool:
	return _covers_under_class(GridScript)


func _covers_under_hbox() -> bool:
	return _covers_under_class(null)


## Moi poster (Cover) phai nam duong cha la mot hop dung duoc chi dinh:
# GridFlowContainer o ban dien thoai, HBoxContainer o ban desktop (dai ngang).
func _covers_under_class(script: Script) -> bool:
	var queue: Array = [app]
	var seen := 0
	var ok := 0
	while not queue.is_empty():
		var current: Node = queue.pop_back()
		for child in current.get_children():
			queue.append(child)
			if child.get_script() != CoverScript:
				continue
			seen += 1
			var walker: Node = child.get_parent()
			while walker != null and walker != app:
				if (script == null and walker is HBoxContainer) or (script != null and walker.get_script() == script):
					ok += 1
					break
				walker = walker.get_parent()
	return seen > 0 and ok == seen


func _find(node: Node, target: String) -> Node:
	for child in node.get_children():
		if str(child.get("name")) == target:
			return child
		var nested := _find(child, target)
		if nested != null:
			return nested
	return null


func _check(label: String, condition: bool, detail: Variant = null) -> void:
	checks += 1
	if condition:
		print("PI_FLOW_OK " + label)
		return
	failures += 1
	print("PI_FLOW_FAIL " + label + (" :: " + str(detail) if detail != null else ""))
