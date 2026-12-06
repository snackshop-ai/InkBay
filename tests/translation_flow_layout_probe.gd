extends SceneTree

## Đo tràn viền 12 ngôn ngữ cho toàn bộ luồng tố cáo bản dịch: thẻ trung tâm,
## chi tiết, sheet dịch giả 72h, sheet tác giả 2 lựa chọn, không gian Phụ trách
## và hàng chất lượng ở Studio. Đồng thời đếm AudioStreamPlayer (phải bằng 0).

const CaseUI := preload("res://scripts/mobile/translation_case_ui.gd")
const MTranslatorView := preload("res://scripts/mobile/m_translator.gd")
const TYPES := preload("res://scripts/report_center_types.gd")

const CASE_ID := "tcase_layout_probe"
const TRANSLATOR_ID := "translator_layout"
const AUTHOR_ID := "author_layout"

var total_issues := 0
var scanned := 0
var audio_total := 0
var phone_width := 390.0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var codes := ["en", "vi", "es", "fr", "de", "ru", "pt", "id", "th", "ja", "ko", "zh"]
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		codes = []
		for arg in args:
			codes.append(str(arg))
	var scene: PackedScene = load("res://main.tscn")
	var app: Node = scene.instantiate()
	get_root().add_child(app)
	await process_frame
	await process_frame
	var phone := app.get("phone") as Control
	if phone != null:
		phone_width = maxf(phone.size.x, 320.0)
	var case_data := _fixture(app)
	app.report_center.cases.append(case_data)
	for code in codes:
		await _scan_language(app, case_data, str(code))
	app.report_center.cases.erase(case_data)
	app.report_center.current_user_id = "reader_demo"
	print("LAYOUT_AUDIO total=%d" % audio_total)
	print("LAYOUT_TOTAL issues=%d" % total_issues)
	quit(0)


func _scan_language(app: Node, case_data: Dictionary, code: String) -> void:
	AppLanguage.set_code(code)
	app.store.settings["app_language"] = code
	for i in range(6):
		await process_frame
	var now := int(Time.get_unix_time_from_system())
	app.report_center.current_user_id = TRANSLATOR_ID

	# Giai đoạn gom và phễu: chưa khóa cọc chất lượng.
	_set_state(case_data, TYPES.STAGE_COLLECT, TYPES.STATUS_COLLECTING, now)
	case_data["window_deadline"] = now + 30 * 86400
	app.show_report_center()
	await _frames(5)
	await _scan(app, code, "collect_list")

	_set_state(case_data, TYPES.STAGE_L1, TYPES.STATUS_L1_REVIEW, now)
	case_data["l1"] = _l1(now)
	app.show_report_center()
	await _frames(5)
	await _scan(app, code, "l1_list")

	# Dịch giả 72h: thẻ, chi tiết và sheet Chấp nhận / Khiếu nại.
	_set_state(case_data, TYPES.STAGE_TRANSLATOR_CHOICE, TYPES.STATUS_TRANSLATOR_CHOICE, now)
	case_data["translator_choice"] = {"state": "open", "opened_at": now, "deadline": now + 72 * 3600, "deposit_required_ink": 100.0}
	app.show_report_center()
	await _frames(5)
	await _scan(app, code, "choice_list")
	CaseUI.open_case_detail(app, CASE_ID)
	await _frames(5)
	await _scan(app, code, "choice_detail")
	app.close_sheet()
	await _frames(2)
	CaseUI.open_translator_choice(app, CASE_ID)
	await _frames(5)
	await _scan(app, code, "choice_sheet")
	app.close_sheet()
	await _frames(2)

	# Không gian Phụ trách của dịch giả.
	var host := app.get("phone") as Control
	if host != null:
		var view := MTranslatorView.new()
		host.add_child(view)
		view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		view.build(app, "managed")
		await _frames(5)
		await _scan(view, code, "translator_workspace")
		view.queue_free()
		await _frames(2)

	# Khiếu nại dịch giả đang được hội đồng xét.
	_set_state(case_data, TYPES.STAGE_REVIEW, TYPES.STATUS_TRANSLATION_APPEAL, now)
	case_data["translator_choice"]["state"] = "appealed"
	case_data["appeal"] = _appeal(now)
	app.show_report_center()
	await _frames(5)
	await _scan(app, code, "appeal_list")
	CaseUI.open_case_detail(app, CASE_ID)
	await _frames(5)
	await _scan(app, code, "appeal_detail")
	app.close_sheet()
	await _frames(2)

	# Tác giả nhận vụ: danh sách, sheet 2 nút, hàng Studio.
	app.report_center.current_user_id = AUTHOR_ID
	_set_state(case_data, TYPES.STAGE_AUTHOR_REVIEW, TYPES.STATUS_TRANSLATION_ROUTED, now)
	case_data["translator_choice"] = {"state": "accepted", "opened_at": now - 3600, "deadline": now + 71 * 3600, "decided_at": now - 120}
	case_data["author_routed_at"] = now
	case_data["author_review"] = {"routed_at": now, "reason": "Dịch giả chấp nhận tố cáo", "buttons": ["remind", "terminate"], "decision": ""}
	app.show_report_center()
	await _frames(5)
	await _scan(app, code, "author_list")
	CaseUI.open_author_case(app, CASE_ID)
	await _frames(5)
	await _scan(app, code, "author_sheet")
	app.close_sheet()
	await _frames(2)
	app.show_studio()
	await _frames(6)
	await _scan(app, code, "studio_quality")

	# Kết cục: nhắc nhở, chấm dứt, khiếu nại thắng, không vi phạm, gỡ vụ.
	app.report_center.current_user_id = TRANSLATOR_ID
	var endings := [
		["reminded", TYPES.STATUS_TRANSLATION_REMINDED, "remind"],
		["terminated", TYPES.STATUS_TRANSLATION_TERMINATED, "terminate"],
		["cleared", TYPES.STATUS_TRANSLATION_CLEARED, ""],
		["clean", TYPES.STATUS_CLEAN, ""],
		["dismissed", TYPES.STATUS_DISMISSED, ""],
		["expired", TYPES.STATUS_EXPIRED, ""]
	]
	for row in endings:
		var label := str(row[0])
		var status := str(row[1])
		var decision := str(row[2])
		_set_state(case_data, TYPES.STAGE_DONE, status, now)
		case_data["author_decision"] = decision
		case_data["decision_note"] = "Giữ hợp đồng, yêu cầu hiệu đính và đối chiếu lại toàn bộ chương bị tố cáo chất lượng."
		case_data["settled_at"] = now
		case_data["final"] = {"verdict": TYPES.VERDICT_VIOLATION if status == TYPES.STATUS_TRANSLATION_REMINDED or status == TYPES.STATUS_TRANSLATION_TERMINATED else TYPES.VERDICT_CLEAN, "at": now}
		if status == TYPES.STATUS_TRANSLATION_TERMINATED:
			case_data["deposit_split"] = {
				"total_ink": 100.0, "reporter_count": 5, "moderator_count": 10,
				"reconciliation_id": "TRCN-%s" % CASE_ID, "remainder_ink": 0.01
			}
			case_data["reconciliation_remainder_ink"] = 0.01
			case_data["reconciliation_id"] = "TRCN-%s" % CASE_ID
		app.show_report_center()
		await _frames(5)
		await _scan(app, code, label + "_list")
		CaseUI.open_case_detail(app, CASE_ID)
		await _frames(5)
		await _scan(app, code, label + "_detail")
		app.close_sheet()
		await _frames(2)


func _set_state(case_data: Dictionary, stage: String, status: String, now: int) -> void:
	case_data["stage"] = stage
	case_data["status"] = status
	case_data["author_routed_at"] = now if stage == TYPES.STAGE_AUTHOR_REVIEW or stage == TYPES.STAGE_DONE else 0
	case_data["quality_deposit_held_ink"] = 100.0 if stage == TYPES.STAGE_AUTHOR_REVIEW or status == TYPES.STATUS_TRANSLATOR_CHOICE or status == TYPES.STATUS_TRANSLATION_APPEAL else 0.0
	case_data["quality_deposit_settled"] = stage == TYPES.STAGE_DONE


func _fixture(app: Node) -> Dictionary:
	var now := int(Time.get_unix_time_from_system())
	var reporters: Array = []
	for i in range(5):
		reporters.append({"user_id": "reader_%d" % i, "name": "Độc giả %d" % (i + 1), "deposit_ink": 20.0, "valid": true, "settled": false})
	var votes: Array = []
	for i in range(10):
		votes.append({
			"user_id": "mod_%d" % i, "anon_code": "M-%03d" % i, "tier": 1 + (i % 3),
			"verdict": TYPES.VERDICT_VIOLATION, "stake_ink": 20.0,
			"note": "Đối chiếu câu gốc và câu dịch thấy sai nghĩa ở nhiều đoạn."
		})
	var timeline: Array = []
	for i in range(8):
		timeline.append({"at": now - (8 - i) * 3600, "kind": "probe", "text": "Hội đồng đối chiếu bản dịch chương 12 với nguyên tác và ghi nhận sai nghĩa ở đoạn hội thoại dài."})
	return {
		"id": CASE_ID,
		"target": TYPES.TARGET_TRANSLATION,
		"story_id": "story_layout_probe",
		"story_slug": "",
		"story_title": "Hành trình của những người dịch cuối cùng ở vùng biên giới phía bắc",
		"work_format": "NOVEL",
		"author": str(app.store.current_author_name()),
		"author_user_id": AUTHOR_ID,
		"translator": "Dịch giả Nguyễn Hoàng Minh Anh",
		"translator_user_id": TRANSLATOR_ID,
		"contract_id": "",
		"application_id": "",
		"content_language": "en",
		"language": "en",
		"language_name": "Tiếng Anh",
		"reason": "Chất lượng bản dịch",
		"reason_code": "translation_quality",
		"reason_label": "Bản dịch sai nghĩa / dịch máy / sơ sài",
		"origin": "translation",
		"scope": "translation",
		"chapters": "Chương 12 và 13",
		"chapter_index": 12,
		"evidence": "Nhiều đoạn hội thoại bị dịch máy, sai đại từ nhân xưng và mất nghĩa ban đầu.",
		"note": "Nhiều đoạn hội thoại bị dịch máy, sai đại từ nhân xưng và mất nghĩa ban đầu.",
		"source": "reader_report",
		"reporter": "Độc giả 1",
		"window_started_at": now - 3600,
		"window_deadline": now + 29 * 86400,
		"reporters": reporters,
		"l1": _l1(now),
		"votes": votes,
		"appeal": _appeal(now),
		"translator_choice": {},
		"author_review": {},
		"author_buttons": ["remind", "terminate"],
		"author_decision": "",
		"translator_decision": "",
		"timeline": timeline,
		"quality_deposit_required_ink": 100.0,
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


func _l1(now: int) -> Dictionary:
	var votes: Array = []
	for i in range(10):
		votes.append({"user_id": "mod_%d" % i, "anon_code": "M-%03d" % i, "tier": 1 + (i % 3), "verdict": TYPES.VERDICT_VIOLATION, "stake_ink": 20.0})
	return {"opened_at": now - 7200, "deadline": now + 46 * 3600, "closed_at": 0, "votes": votes, "result": TYPES.VERDICT_VIOLATION, "consensus_permille": 950, "extension_count": 1}


func _appeal(now: int) -> Dictionary:
	return {"state": TYPES.APPEAL_REVIEWING, "requested_at": now - 3600, "deadline": now + 24 * 3600, "reason": "Bản dịch giữ đúng nghĩa và đã hiệu đính.", "evidence": "Bản dịch giữ đúng nghĩa và đã hiệu đính.", "deposit_ink": 100.0, "deposit_paid": true, "wallet_locked": true, "route": TYPES.ROUTE_TIER23, "reviewer_ids": ["rev_1", "rev_2", "rev_3", "rev_4"], "votes": [], "decided_at": 0, "refunded": false}


func _frames(count: int) -> void:
	for i in range(count):
		await process_frame


func _scan(root: Node, code: String, label: String) -> void:
	var issues: Array = []
	scanned = 0
	_walk(root, root, issues)
	audio_total += _count_audio(root)
	print("LAYOUT %-4s %-24s issues=%d scanned=%d" % [code, label, issues.size(), scanned])
	for issue in issues:
		print("   ISSUE %s %s %s size=%.0fx%.0f min=%.0fx%.0f avail=%.0f | %s | %s" % [str(issue["kind"]), str(issue.get("cls", "")), str(issue.get("node_name", "")), (issue.get("size", Vector2.ZERO) as Vector2).x, (issue.get("size", Vector2.ZERO) as Vector2).y, (issue["min"] as Vector2).x, (issue["min"] as Vector2).y, float(issue.get("avail", 0.0)), str(issue.get("chain", "")), str(issue["text"])])
	total_issues += issues.size()


func _count_audio(node: Node) -> int:
	var count := 0
	if node is AudioStreamPlayer or node is AudioStreamPlayer2D or node is AudioStreamPlayer3D:
		count += 1
	for child in node.get_children():
		count += _count_audio(child)
	return count


func _walk(node: Node, root: Node, issues: Array) -> void:
	for child in node.get_children():
		if child is Control and (child as Control).is_visible_in_tree():
			var control := child as Control
			scanned += 1
			var min_size := control.get_combined_minimum_size()
			if not _in_hstrip(control) and min_size.x > _avail_width(control) + 2.0:
				if not (control is ScrollContainer and (control as ScrollContainer).vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED):
					issues.append(_issue("wide_container", control, _widest_leaves(control), min_size, _avail_width(control)))
			var text := ""
			if control is Label:
				text = (control as Label).text
			elif control is Button:
				text = (control as Button).text
			elif control is RichTextLabel:
				text = (control as RichTextLabel).text
			if text.strip_edges() != "":
				var no_wrap := true
				if control is Label:
					no_wrap = (control as Label).autowrap_mode == TextServer.AUTOWRAP_OFF
				elif control is Button:
					no_wrap = (control as Button).autowrap_mode == TextServer.AUTOWRAP_OFF
				else:
					no_wrap = false
				if control is Button:
					var wrapped := control as Button
					if wrapped.autowrap_mode != TextServer.AUTOWRAP_OFF and wrapped.size.x > 0.5:
						var font := wrapped.get_theme_font("font")
						var fs := wrapped.get_theme_font_size("font_size")
						var style := wrapped.get_theme_stylebox("normal").get_minimum_size()
						var inner_w := maxf(wrapped.size.x - style.x, 1.0)
						var need_h := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, inner_w, fs).y + style.y
						if wrapped.size.y > need_h * 1.8 + 12.0:
							issues.append(_issue("tall_button", wrapped, text, Vector2(need_h, wrapped.size.y), inner_w))
				if no_wrap and min_size.x > _avail_width(control) + 2.0:
					issues.append(_issue("clip_h", control, text, min_size, _avail_width(control)))
				if _right_overflow(control) > 2.0:
					issues.append(_issue("bleed_right", control, text, min_size, phone_width))
				if control is Label and no_wrap and min_size.x > control.size.x + 2.0 and control.size.x > 0.5:
					issues.append(_issue("clipped_local", control, text, min_size, control.size.x))
				if control is Label:
					var label := control as Label
					if label.autowrap_mode != TextServer.AUTOWRAP_OFF and text.length() >= 6:
						if label.size.x > 0.5 and label.size.x < 64.0 and label.get_line_count() >= 3:
							issues.append(_issue("narrow_wrap", control, text, Vector2(label.size.x, float(label.get_line_count())), label.size.x))
						if label.get_combined_minimum_size().y > label.size.y + 2.0:
							issues.append(_issue("clip_v", control, text, Vector2(label.get_combined_minimum_size().y, label.size.y), label.size.x))
			_walk(control, root, issues)
		else:
			_walk(child, root, issues)


func _avail_width(control: Control) -> float:
	var clip := _clip_ancestor(control)
	if clip != null:
		return maxf(clip.size.x, 1.0)
	return phone_width


func _clip_ancestor(control: Control) -> Control:
	var node := control.get_parent()
	while node != null:
		if node is Control and (node as Control).clip_contents:
			return node as Control
		node = node.get_parent()
	return null


func _right_overflow(control: Control) -> float:
	var clip := _clip_ancestor(control)
	if clip == null:
		return maxf(control.get_global_rect().end.x - phone_width - 2.0, 0.0)
	var x := control.position.x
	var node := control.get_parent()
	while node != null and node != clip:
		if node is Control:
			x += (node as Control).position.x
		node = node.get_parent()
	return maxf(x + control.size.x - clip.size.x - 2.0, 0.0)


func _in_hstrip(control: Control) -> bool:
	var node := control.get_parent()
	while node != null:
		if node is ScrollContainer and (node as ScrollContainer).horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			return true
		node = node.get_parent()
	return false


func _issue(kind: String, control: Control, text: String, min_size: Vector2, avail: float = 0.0) -> Dictionary:
	return {"kind": kind, "path": str(control.get_path()), "cls": control.get_class(), "node_name": str(control.name), "size": control.size, "text": text.replace("\n", " / ").substr(0, 180), "min": min_size, "avail": avail, "chain": _chain(control)}


func _chain(control: Control) -> String:
	var parts: Array = []
	var node := control.get_parent()
	var depth := 0
	while node != null and depth < 6:
		if node is Control:
			var c := node as Control
			parts.append("%s:%.0fx%.0f%s" % [c.get_class(), c.size.x, c.size.y, "C" if c.clip_contents else ""])
		node = node.get_parent()
		depth += 1
	return " > ".join(parts)


func _widest_leaves(node: Node) -> String:
	var found: Array = []
	_collect_leaves(node, found)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["w"]) > float(b["w"]))
	if found.is_empty():
		return ""
	return "<<%.0f %s aw=%d in %s [%s]>>" % [float(found[0]["w"]), str(found[0]["kind"]), int(found[0].get("aw", -1)), str(found[0].get("parent", "")), str(found[0]["text"]).left(60)]


func _collect_leaves(node: Node, found: Array) -> void:
	for child in node.get_children():
		if child is Label or child is Button or child is CheckBox:
			var control := child as Control
			var text := str(control.get("text"))
			if text.strip_edges() != "":
				var aw := -1
				if control is Label:
					aw = int((control as Label).autowrap_mode)
				elif control is Button:
					aw = int((control as Button).autowrap_mode)
				found.append({"w": control.get_combined_minimum_size().x, "kind": control.get_class(), "aw": aw, "parent": control.get_parent().get_class(), "text": text.replace("\n", " / ")})
		_collect_leaves(child, found)
