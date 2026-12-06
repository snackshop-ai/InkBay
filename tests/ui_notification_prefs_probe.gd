extends SceneTree

# Probe 4 thay đổi UI (Hồ sơ + Khám phá): tên hiển thị duy nhất, gỡ nút hoa hồng
# sau liên kết mã mời, công tắc đơn notify_all, chuông có badge + tuyến đọc/xóa.

const INVITE := preload("res://scripts/mobile/invite_components.gd")
const NOTIFICATIONS := preload("res://scripts/notification_engine.gd")

var passed := 0
var failed := 0


class FakeInvite:
	func account_label(account_id: String) -> String:
		return account_id


func _init() -> void:
	call_deferred("_run")


func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS ", name)
	else:
		failed += 1
		print("FAIL ", name)
		print("PROBE_FAILED=", name)


func _collect(node: Node, out: Array) -> void:
	out.append(node)
	for child in node.get_children():
		_collect(child, out)


func _find(nodes: Array, cls: String, predicate: Callable) -> Array:
	var out: Array = []
	for node in nodes:
		if str(node.get_class()) != cls:
			continue
		if predicate.call(node):
			out.append(node)
	return out


func _run() -> void:
	var scene: PackedScene = load("res://main.tscn")
	var app: Node = scene.instantiate()
	get_root().add_child(app)
	for i in range(10):
		await process_frame

	# 1) Tên hiển thị duy nhất.
	var profile_view := MProfileView.new()
	profile_view.app = app
	var roster_name := ""
	for raw_account in app.simulation_lab.accounts.values():
		if typeof(raw_account) == TYPE_DICTIONARY and str(raw_account.get("name", "")).begins_with("Moderator VI"):
			roster_name = str(raw_account["name"])
			break
	_check("roster_name_found", not roster_name.is_empty())
	_check("dup_roster_name_blocked", profile_view._display_name_taken(roster_name, ""))
	_check("dup_case_insensitive", profile_view._display_name_taken(roster_name.to_upper(), ""))
	_check("fresh_name_allowed", not profile_view._display_name_taken("Người Đầu Tiên 99X", ""))
	_check("own_name_allowed", not profile_view._display_name_taken(roster_name, roster_name))

	# 2) Panel đã liên kết: không còn nút Xem hoa hồng + dòng chú thích.
	var box := VBoxContainer.new()
	INVITE._build_linked(box, app, FakeInvite.new(), "u1", {"code": "AB12-CD34", "inviter_account_id": "reader_1"})
	var nodes: Array = []
	_collect(box, nodes)
	var bad_buttons: Array = _find(nodes, "Button", func(n: Node) -> bool:
		return str(n.text).contains("hoa hồng") or str(n.text).contains("Hoa hồng")
	)
	_check("commission_button_removed", bad_buttons.is_empty())
	var bad_labels: Array = []
	for node in nodes:
		if not (node is Label):
			continue
		if str(node.text).contains("Mã mời đã khóa. Hoa hồng"):
			bad_labels.append(node)
	_check("commission_caption_removed", bad_labels.is_empty())
	var code_found := false
	for node in nodes:
		if node is Label and str(node.text) == "AB12-CD34":
			code_found = true
	_check("linked_panel_kept", code_found)
	box.queue_free()

	# 3) Hồ sơ: công tắc đơn, không còn 4 checkbox phân loại.
	app.show_profile()
	for i in range(6):
		await process_frame
	var tree_nodes: Array = []
	_collect(app, tree_nodes)
	var toggles: Array = _find(tree_nodes, "CheckButton", func(n: Node) -> bool:
		return n.name == "NotifyAllToggle"
	)
	_check("notify_all_toggle_present", toggles.size() == 1)
	var switch: CheckButton = toggles[0] if toggles.size() == 1 else null
	_check("notify_all_default_on", switch != null and switch.button_pressed)
	var category_boxes: Array = _find(tree_nodes, "CheckButton", func(n: Node) -> bool:
		return str(n.text).contains("Chương mới từ tác giả") or str(n.text).contains("Mốc 30 ngày") or str(n.text).contains("Tố cáo, khiếu nại 100 INK") or str(n.text).contains("Biến động số dư INK")
	)
	_check("category_checkboxes_removed", category_boxes.is_empty())
	var hint_labels: Array = []
	for node in tree_nodes:
		if node is Label and str(node.text).contains("Chọn loại thông báo bạn muốn nhận"):
			hint_labels.append(node)
	_check("hint_line_removed", hint_labels.is_empty())

	# 4) Công tắc tắt → không còn thông báo; bật lại → mặc định luôn bật.
	if switch != null:
		switch.button_pressed = false
		await process_frame
		_check("master_off_persisted", app.store.settings.get("notify_all", true) == false)
		var off_entries: Array = NOTIFICATIONS.collect(app.store, app.wallet_vault, app.report_center, app.author_publish)
		_check("master_off_collect_empty", off_entries.is_empty())
		switch.button_pressed = true
		await process_frame
		_check("master_on_persisted", app.store.settings.get("notify_all", true) == true)

	# 5) Chuông Khám phá: badge + sheet + đánh dấu đã đọc / xóa.
	app.go_tab("explore")
	for i in range(6):
		await process_frame
	var views: Array = []
	_collect(app, views)
	var explore_view: Node = null
	for node in views:
		if node.get_script() != null and str(node.get_script().resource_path).ends_with("m_explore.gd"):
			explore_view = node
			break
	_check("explore_view_found", explore_view != null)
	var bells: Array = _find(views, "Button", func(n: Node) -> bool:
		return n.name == "NotificationBell"
	)
	_check("bell_present", bells.size() == 1)
	var badges: Array = []
	for node in views:
		if node is Label and node.name == "NotificationBadge":
			badges.append(node)
	_check("badge_present", badges.size() == 1)
	if explore_view != null:
		var visible: Array = explore_view._visible_notifications()
		var badge: Label = badges[0] if badges.size() == 1 else null
		var expected_unread: int = explore_view._unread_notifications(visible)
		var want_text := "9+" if expected_unread > 9 else str(expected_unread)
		_check("badge_matches_unread", badge != null and badge.visible == (expected_unread > 0) and (expected_unread == 0 or badge.text == want_text))
		# Đọc + ẩn theo id phải lưu vào settings của tài khoản hiện tại.
		explore_view._persist_read_ids(["probe-id-1"])
		explore_view._dismiss_notification("probe-id-2")
		var read_ids: Array = app.store.settings.get("notify_read_ids", [])
		var dismissed_ids: Array = app.store.settings.get("notify_dismissed_ids", [])
		_check("read_ids_persisted", read_ids.has("probe-id-1"))
		_check("dismissed_ids_persisted", dismissed_ids.has("probe-id-2") and read_ids.has("probe-id-2"))
		# Tuyến mở giao diện tương ứng.
		explore_view._open_notification_target({"kind": NOTIFICATIONS.ROUTE_TAB, "key": "wallet"})
		_check("route_tab_wallet", str(app.active_tab) == "wallet")
		app.go_tab("explore")
		for i in range(4):
			await process_frame
		var refetch: Array = []
		_collect(app, refetch)
		explore_view = null
		for node in refetch:
			if node.get_script() != null and str(node.get_script().resource_path).ends_with("m_explore.gd"):
				explore_view = node
				break
		_check("explore_view_refetched", explore_view != null)
		if explore_view == null:
			print("UI_NOTIF_PROBE_PASSED=", passed)
			print("probe_failed_count=", failed + 1)
			print("PROBE_FAILED=explore_view_refetched")
			quit(0)
			return
		explore_view._open_notification_target({"kind": NOTIFICATIONS.ROUTE_REPORT_CENTER})
		_check("route_report_center", str(app.nav_key).contains("report_center"))
		# Dọn id probe khỏi settings để lại trạng thái sạch.
		app.store.settings["notify_read_ids"] = []
		app.store.settings["notify_dismissed_ids"] = []
		app.store.save_settings()
		if badge != null and is_instance_valid(badge) and is_instance_valid(explore_view):
			explore_view._refresh_notification_badge()
			_check("badge_hidden_after_cleanup", not badge.visible or str(app.active_tab) != "explore")

	print("UI_NOTIF_PROBE_PASSED=", passed)
	print("probe_failed_count=", failed)
	print("PROBE_TOTAL=", passed + failed)
	quit(0)
