extends SceneTree

# Probe UI: lựa chọn "Khác" trong form tố cáo + nút "Xem chi tiết" liệt kê
# toàn bộ đơn tố cáo ẩn danh cho Kiểm duyệt viên.

const OTHER_CODE := "OTHER_CUSTOM"

var passed := 0
var failed := 0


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


func _labels_containing(nodes: Array, needle: String) -> Array:
	var out: Array = []
	for node in nodes:
		if node is Label and str(node.text).contains(needle):
			out.append(node)
	return out


func _run() -> void:
	# 0) Các script liên quan phải parse sạch.
	for path in [
		"res://scripts/report_center_state.gd",
		"res://scripts/report_center_components.gd",
		"res://scripts/story_origin_engine.gd",
		"res://scripts/mobile/m_report_center.gd",
		"res://scripts/mobile/m_comic.gd",
		"res://scripts/mobile/m_story_detail.gd",
		"res://scripts/mobile/translation_case_ui.gd",
		"res://scripts/views/reader.gd",
		"res://scripts/views/story.gd"
	]:
		_check("parses_" + path.get_file(), load(path) != null)
	_check("filter_includes_other", ReportCenterTypes.REASON_FILTERS.has("Lý do khác"))
	_check("other_maps_from_label", StoryOriginEngine.normalize_reason("Khác") == OTHER_CODE and StoryOriginEngine.normalize_reason("Lý do khác") == OTHER_CODE)
	_check("other_allowed_both_origins", StoryOriginEngine.reason_allowed("original_creation", OTHER_CODE) and StoryOriginEngine.reason_allowed("web2_source", OTHER_CODE))

	var scene: PackedScene = load("res://main.tscn")
	var app: Node = scene.instantiate()
	get_root().add_child(app)
	for i in range(10):
		await process_frame
	# Probe đối chiếu chuỗi tiếng Việt gốc; mặc định khởi động là "en" nên phải
	# ép "vi" (chỉ trong bộ nhớ, không ghi lại settings).
	AppLanguage.set_code("vi")

	# 1) Form "Gửi tố cáo": chip Khác hiện ra và chọn vào thì có ô nhập lý do.
	app.store.stories.append({
		"id": "probe_story_other", "slug": "probe-story-other", "title": "Truyện Probe Lý Do Khác",
		"author": "Tác Giả Probe", "content_language": "vi", "source_language": "vi"
	})
	app.show_report_center()
	for i in range(6):
		await process_frame
	var views: Array = []
	_collect(app, views)
	var center_view: Node = null
	for node in views:
		if node.get_script() != null and str(node.get_script().resource_path).ends_with("m_report_center.gd"):
			center_view = node
			break
	_check("report_center_view_found", center_view != null)
	if center_view == null:
		app.store.stories.pop_back()
		quit(0)
		return
	center_view._open_submit_modal()
	await process_frame
	var nodes: Array = []
	_collect(app, nodes)
	var other_chips: Array = []
	for node in nodes:
		if node is Button and str(node.text) == "Khác" and not node.disabled:
			other_chips.append(node)
	_check("other_chip_present", other_chips.size() >= 1)
	center_view.submit_form["story_index"] = int(app.store.stories.size()) - 1
	center_view.submit_form["reason"] = OTHER_CODE
	center_view._refresh_submit_form()
	await process_frame
	nodes = []
	_collect(app, nodes)
	_check("custom_reason_label", _labels_containing(nodes, "Lý do tố cáo của bạn · tối thiểu 8 ký tự").size() == 1)
	var custom_inputs: Array = []
	for node in nodes:
		if node is LineEdit and str(node.placeholder_text).begins_with("Nêu rõ hành vi vi phạm"):
			custom_inputs.append(node)
	_check("custom_reason_input", custom_inputs.size() == 1)
	var submit_buttons: Array = []
	for node in nodes:
		if node is Button and str(node.text).begins_with("Gửi tố cáo · cọc"):
			submit_buttons.append(node)
	var hint_labels: Array = _labels_containing(nodes, "Nhập lý do tố cáo tự chọn")
	center_view.submit_form["custom_reason"] = "Ngắn"
	var hints: Array = _labels_containing(nodes, "Sẵn sàng gửi")
	var any_hint: bool = not hint_labels.is_empty() or not hints.is_empty()
	_check("submit_button_found", submit_buttons.size() == 1 and any_hint)
	if submit_buttons.size() == 1 and any_hint:
		var button: Button = submit_buttons[0]
		var hint: Label = (hint_labels + hints)[0]
		center_view._update_submit_state(hint, button)
		_check("short_custom_blocks_submit", button.disabled and "Nhập lý do tố cáo tự chọn".length() > 0 and str(hint.text).contains("tự chọn"))
		center_view.submit_form["custom_reason"] = "Truyện lấy nguyên văn một series khác nhưng đổi tên nhân vật"
		center_view._update_submit_state(hint, button)
		_check("valid_custom_clears_reason_error", not str(hint.text).contains("tự chọn"))
	app._close_sheets()
	center_view.submit_form = {}

	# 2) Nút + sheet "Xem chi tiết" đơn tố cáo: ẩn danh tuyệt đối, giữ lý do tự nhập.
	var fake_case := {
		"id": "probe_case_reports",
		"story_title": "Truyện Probe Lý Do Khác",
		"reason": "Lý do khác",
		"reason_code": OTHER_CODE,
		"evidence": "Bằng chứng khởi tạo vụ",
		"reporters": [
			{
				"user_id": "u_secret_alpha", "name": "Độc giả ẩn danh", "reason_code": OTHER_CODE,
				"reason_text": "Mượn tên nhân vật serie khác", "evidence": "Bằng chứng số một",
				"chapters": "Chương 3", "scope": "story", "valid": true, "locked": true, "at": 100
			},
			{
				"user_id": "u_secret_beta", "name": "Độc giả ẩn danh", "reason_code": "CONTENT_POLICY_VIOLATION",
				"evidence": "Bằng chứng số hai", "chapters": "", "scope": "story",
				"valid": true, "deposit_pending": true, "at": 200
			}
		]
	}
	var components := ReportCenterComponents.new(app)
	var detail_button: Button = components.reports_detail_button(fake_case)
	_check("detail_button_label", str(detail_button.text) == "Xem chi tiết 2 đơn tố cáo")
	components.open_reports_detail(fake_case)
	await process_frame
	nodes = []
	_collect(app, nodes)
	_check("anonymous_slots", _labels_containing(nodes, "Ẩn danh #1").size() >= 1 and _labels_containing(nodes, "Ẩn danh #2").size() >= 1)
	_check("custom_reason_visible", _labels_containing(nodes, "Lý do khác · Mượn tên nhân vật serie khác").size() == 1)
	_check("preset_reason_visible", _labels_containing(nodes, "Lý do: Vi phạm quy chuẩn nội dung").size() == 1)
	_check("deposit_states_visible", _labels_containing(nodes, "Đã giữ cọc 20 INK").size() >= 1 and _labels_containing(nodes, "Chờ thu cọc").size() >= 1)
	var leak := false
	for node in nodes:
		if node is Label and str(node.text).contains("u_secret"):
			leak = true
	_check("no_user_id_leak", not leak)
	app._close_sheets()

	# 3) Vụ bản dịch tự nhập lý do: case mang nhãn "Lý do khác" trong data.
	var translation_shape := StoryOriginEngine.reason_filter_label(OTHER_CODE)
	_check("filter_label_other", translation_shape == "Lý do khác")

	app.store.stories.pop_back()
	print("UI_REPORT_PROBE_PASSED=", passed)
	print("probe_failed_count=", failed)
	print("PROBE_TOTAL=", passed + failed)
	quit(0)
