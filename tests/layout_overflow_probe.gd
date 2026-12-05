extends SceneTree

const RoleGateway = preload("res://scripts/mobile/role_gateway_components.gd")
const CertBank = preload("res://scripts/cert_question_bank.gd")
const NativeExamBank = preload("res://scripts/language_exam_question_bank.gd")
const NativeTypes = preload("res://scripts/language_exam_types.gd")
const NativeGrader = preload("res://scripts/language_exam_grader.gd")
const CertEngine = preload("res://scripts/translator_cert_engine.gd")
const CertTypes = preload("res://scripts/translator_cert_types.gd")
const ModEngine = preload("res://scripts/moderator_cert_engine.gd")
const ModTypes = preload("res://scripts/moderator_cert_types.gd")
const RevEngine = preload("res://scripts/reviewer_cert_engine.gd")
const CertificateDetailsSheet = preload("res://scripts/mobile/certificate_details_sheet.gd")
const MTranslatorView = preload("res://scripts/mobile/m_translator.gd")

# Do tran vien / cat chu tren tung man hinh o ca hai ngon ngu giao dien.
# Chay: Summer.exe --headless -s res://tests/layout_overflow_probe.gd
# Moi dong LAYOUT_* liet ke Control co chu bi cat hoac noi dung ngang rong hon khung.

var total_issues := 0
var scanned := 0
var reviewer_checked := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var codes := ["en", "vi", "es", "fr", "de", "ru", "pt", "id", "th", "ja", "ko", "zh"]
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var forced_profile := ""
	for arg_index in range(args.size() - 1, -1, -1):
		var arg := str(args[arg_index])
		if arg.begins_with("profile:"):
			forced_profile = arg.trim_prefix("profile:")
			args.remove_at(arg_index)
	var report_only := false
	if args.size() > 0 and str(args[0]) == "reportonly":
		report_only = true
		args = args.slice(1)
	var rev_only := false
	if args.size() > 0 and str(args[0]) == "revonly":
		rev_only = true
		args = args.slice(1)
	var mod_only := false
	if args.size() > 0 and str(args[0]) == "modonly":
		mod_only = true
		args = args.slice(1)
	var tr_only := false
	if args.size() > 0 and str(args[0]) == "tronly":
		tr_only = true
		args = args.slice(1)
	var cert_only := false
	if args.size() > 0 and str(args[0]) == "certonly":
		cert_only = true
		args = args.slice(1)
	var nat_only := false
	if args.size() > 0 and str(args[0]) == "natonly":
		nat_only = true
		args = args.slice(1)
	var ct_stats_only := false
	if args.size() > 0 and str(args[0]) == "ctstatsonly":
		ct_stats_only = true
		args = args.slice(1)
	var portal_only := false
	if args.size() > 0 and str(args[0]) == "portalonly":
		portal_only = true
		args = args.slice(1)
	if args.size() > 0:
		codes = []
		for arg in args:
			codes.append(str(arg))
	if forced_profile == "mobile":
		get_root().size = Vector2i(390, 844)
	elif forced_profile == "desktop":
		get_root().size = Vector2i(1280, 800)
	var scene: PackedScene = load("res://main.tscn")
	var root_node := scene.instantiate()
	get_root().add_child(root_node)
	await process_frame
	await process_frame
	var app: Node = root_node
	await _sanity(app)
	if forced_profile in ["mobile", "desktop"]:
		app.call("_on_device_profile_changed", forced_profile)
		for i in range(6):
			await process_frame
		var profile_phone := app.get("phone") as Control
		print("LAYOUT_PROFILE selected=%s viewport=%s app=%s phone=%s scale=%s" % [
			forced_profile, get_root().size, app.get("size"),
			profile_phone.size if profile_phone != null else Vector2.ZERO,
			profile_phone.scale if profile_phone != null else Vector2.ONE
		])
	elif not forced_profile.is_empty():
		push_error("Unsupported layout profile: %s" % forced_profile)
		quit(1)
		return
	if report_only:
		var total_audio := 0
		for ui_code in codes:
			AppLanguage.set_code(str(ui_code))
			app.store.settings["app_language"] = str(ui_code)
			app.show_report_center()
			for i in range(6):
				await process_frame
			var report_issues: Array = []
			scanned = 0
			_walk(root_node, app, report_issues)
			var audio_count := _count_audio(root_node)
			print("REPORT_LAYOUT %-4s issues=%d audio=%d scanned=%d" % [str(ui_code), report_issues.size(), audio_count, scanned])
			for issue in report_issues:
				print("   ISSUE %s min=%.0fx%.0f | %-40s | %s" % [str(issue["kind"]), (issue["min"] as Vector2).x, (issue["min"] as Vector2).y, str(issue["path"]), str(issue["text"])])
			total_issues += report_issues.size()
			total_audio += audio_count
		total_issues += total_audio
		print("REPORT_LAYOUT_TOTAL locales=%d issues=%d audio=%d" % [codes.size(), total_issues, total_audio])
		quit(1 if total_issues > 0 else 0)
		return
	if nat_only:
		app.language_exam.persist = false
		app.language_exam.reset_progress()
		for ui_code in codes:
			AppLanguage.set_code(str(ui_code))
			app.store.settings["app_language"] = str(ui_code)
			for i in range(4):
				await process_frame
			total_issues += await _native_exam_screens(app, str(ui_code))
		print("LAYOUT_TOTAL issues=%d" % total_issues)
		quit(1 if total_issues > 0 else 0)
		return
	if portal_only:
		for ui_code in codes:
			AppLanguage.set_code(str(ui_code))
			app.store.settings["app_language"] = str(ui_code)
			for i in range(6):
				await process_frame
			total_issues += await _recruitment_screens(app, str(ui_code))
		print("LAYOUT_TOTAL issues=%d" % total_issues)
		quit(1 if total_issues > 0 else 0)
		return
	if ct_stats_only:
		for ui_code in codes:
			AppLanguage.set_code(str(ui_code))
			app.store.settings["app_language"] = str(ui_code)
			for i in range(6):
				await process_frame
			total_issues += await _creator_translation_stats(app, str(ui_code))
		print("LAYOUT_TOTAL issues=%d" % total_issues)
		quit(1 if total_issues > 0 else 0)
		return
	if cert_only:
		app.language_exam.persist = false
		app.language_exam.reset_progress()
		for entry in CertTypes.LANGUAGES:
			_grant_native(app, str((entry as Dictionary).get("code", "")))
		for ui_code in codes:
			AppLanguage.set_code(str(ui_code))
			app.store.settings["app_language"] = str(ui_code)
			for i in range(6):
				await process_frame
			total_issues += await _certificate_sheet(app, str(ui_code))
		print("LAYOUT_TOTAL issues=%d" % total_issues)
		quit(1 if total_issues > 0 else 0)
		return
	if tr_only:
		app.language_exam.persist = false
		app.language_exam.reset_progress()
		for entry in CertTypes.LANGUAGES:
			_grant_native(app, str((entry as Dictionary).get("code", "")))
		for ui_code in codes:
			AppLanguage.set_code(str(ui_code))
			app.store.settings["app_language"] = str(ui_code)
			for i in range(6):
				await process_frame
			total_issues += await _translator_screens(app, str(ui_code))
		print("LAYOUT_TOTAL issues=%d" % total_issues)
		quit(1 if total_issues > 0 else 0)
		return
	if mod_only:
		app.language_exam.persist = false
		app.language_exam.reset_progress()
		app.moderator_cert.reset_progress()
		for entry in ModTypes.LANGUAGES:
			_grant_native(app, str((entry as Dictionary).get("code", "")))
		for ui_code in codes:
			AppLanguage.set_code(str(ui_code))
			app.store.settings["app_language"] = str(ui_code)
			for i in range(6):
				await process_frame
			total_issues += await _moderator_screens(app, str(ui_code))
		print("LAYOUT_TOTAL issues=%d" % total_issues)
		quit(1 if total_issues > 0 else 0)
		return
	if rev_only:
		app.language_exam.persist = false
		app.language_exam.reset_progress()
		for entry in NativeTypes.LANGUAGES:
			_grant_native(app, str((entry as Dictionary).get("code", "")))
		for ui_code in codes:
			AppLanguage.set_code(str(ui_code))
			app.store.settings["app_language"] = str(ui_code)
			for i in range(6):
				await process_frame
			total_issues += await _reviewer_exams(app, str(ui_code))
		print("LAYOUT_TOTAL issues=%d" % total_issues)
		quit(1 if total_issues > 0 else 0)
		return
	var slug := ""
	var stories: Array = app.store.stories
	if not stories.is_empty():
		slug = str((stories[0] as Dictionary).get("slug", ""))
	var story_id := ""
	if not stories.is_empty():
		story_id = str((stories[0] as Dictionary).get("id", ""))
	for code in codes:
		AppLanguage.set_code(str(code))
		app.store.settings["app_language"] = str(code)
		for i in range(6):
			await process_frame
		var steps := [
			["home", func() -> void: app.show_home()],
			["explore", func() -> void: app.show_explore()],
			["discover", func() -> void: app.show_discover()],
			["library", func() -> void: app.show_library()],
			["studio", func() -> void: app.show_studio()],
			["comic_studio", func() -> void: app.show_comic_studio()],
			["publish_story", func() -> void: app.show_publish_story()],
			["settings", func() -> void: app.show_settings()],
			["author_center", func() -> void: app.open_author_center()],
			["reader", func() -> void: app.show_reader(slug, 0)],
			["translator_cert", func() -> void: app.show_translator_cert()],
			["moderator_cert", func() -> void: app.show_moderator_cert()],
			["language_assessment", func() -> void: app.show_language_assessment("en")],
			["wallet", func() -> void: app.show_wallet_tab()],
			["wallet_show_all", func() -> void:
				app.set("wallet_show_all_history", true)
				app.show_wallet_tab()],
			["wallet_filter_unlock", func() -> void:
				app.set("wallet_show_all_history", true)
				app.set("wallet_ledger_filter", "unlock_invite")
				app.show_wallet_tab()],
			["wallet_filter_escrow", func() -> void:
				app.set("wallet_show_all_history", true)
				app.set("wallet_ledger_filter", "escrow_review")
				app.show_wallet_tab()],
			["wallet_status_locked", func() -> void:
				app.set("wallet_ledger_filter", "all")
				app.set("wallet_show_all_history", true)
				app.set("wallet_ledger_status", "locked90")
				app.show_wallet_tab()],
			["profile_invite", func() -> void: app.show_profile()],
			["report_center", func() -> void: app.show_report_center()],
			["simulation_lab", func() -> void: app.show_simulation_lab()],
			["review_center", func() -> void: app.show_review_center()],
			["translator_center", func() -> void: app.show_translator_center()],
			["translator_portal", func() -> void: app.show_translator_portal()],
			["creator_translation", func() -> void: app.show_creator_translation()],
			["language_exam", func() -> void: app.show_language_exam("en")],
			["language_exam_vi", func() -> void: app.show_language_exam("vi")],
			["story_detail", func() -> void: app.show_story(slug)],
			["edit_story", func() -> void: app.open_edit_story(story_id)],
			["story_staking", func() -> void: app.open_story_staking()],
			["write_chapter", func() -> void: app.open_write_chapter(story_id)],
			["search", func() -> void: app.show_search("ink")],
		]
		app.set("wallet_ledger_status", "all")
		app.set("wallet_ledger_filter", "all")
		app.set("wallet_show_all_history", false)
		for step in steps:
			var name := str(step[0])
			var action: Callable = step[1]
			action.call()
			for i in range(6):
				await process_frame
			var issues: Array = []
			scanned = 0
			_walk(root_node, app, issues)
			var audio_count := _count_audio(root_node)
			if audio_count > 0:
				issues.append({"kind": "audio", "min": Vector2.ZERO, "path": "app", "text": "audio nodes=%d" % audio_count})
			print("LAYOUT %-4s %-24s issues=%d audio=%d scanned=%d" % [str(code), name, issues.size(), audio_count, scanned])
			for issue in issues:
				print("   ISSUE %s min=%.0fx%.0f | %-40s | %s" % [str(issue["kind"]), (issue["min"] as Vector2).x, (issue["min"] as Vector2).y, str(issue["path"]), str(issue["text"])])
			total_issues += issues.size()
		total_issues += await _native_exam_screens(app)
		if not reviewer_checked:
			reviewer_checked = true
			total_issues += await _reviewer_exams(app)
		await _sheets(app)
	await _ledger_details(app)
	print("LAYOUT_TOTAL profile=%s issues=%d" % [forced_profile if not forced_profile.is_empty() else "automatic", total_issues])
	quit(1 if total_issues > 0 else 0)


## Dịch thuật sáng tác · tab Thống kê: 5 ô số liệu và 4 tab ở 12 ngôn ngữ giao diện.
## Ô số liệu phải tự xuống dòng (HFlowContainer) thay vì đẩy trang rộng hơn màn hình.
func _recruitment_screens(app: Node, code: String) -> int:
	var total := 0
	var host := app.get("phone") as Control
	if host == null:
		host = app
	var view := MTranslatorView.new()
	host.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.build(app, "overview")
	total += await _translator_scan(app, view, "%s_portal_all" % code)
	view.portal_cert_filter = "match"
	view._refresh_recruitment_rows(view._portal_code())
	for i in range(3):
		await process_frame
	total += await _translator_scan(app, view, "%s_portal_match" % code)
	view.portal_cert_filter = ""
	view._refresh_recruitment_rows(view._portal_code())
	for i in range(3):
		await process_frame
	total += await _translator_scan(app, view, "%s_portal_back" % code)
	view.queue_free()
	for i in range(2):
		await process_frame
	return total


func _creator_translation_stats(app: Node, code: String) -> int:
	_ensure_creator_fixture(app)
	app.show_creator_translation()
	for i in range(6):
		await process_frame
	var tab := _find_node(app, "CreatorTab_stats")
	if tab is Button:
		(tab as Button).emit_signal("pressed")
	for i in range(6):
		await process_frame
	var issues: Array = []
	scanned = 0
	_walk(app, app, issues)
	print("LAYOUT %-4s %-24s issues=%d scanned=%d" % [code, "creator_tr_stats", issues.size(), scanned])
	for issue in issues:
		print("   ISSUE %s min=%.0fx%.0f | %-40s | %s" % [str(issue["kind"]), (issue["min"] as Vector2).x, (issue["min"] as Vector2).y, str(issue["path"]), str(issue["text"])])
	return issues.size()


## Tài khoản mẫu chưa có tác phẩm thì màn Dịch thuật sáng tác chỉ hiện thẻ trống,
## nên tab Thống kê không dựng. Thêm một tác phẩm fixture trong bộ nhớ (không lưu)
## để đo bố cục thật của 5 ô số liệu.
func _ensure_creator_fixture(app: Node) -> void:
	var store: Variant = app.store
	if store == null:
		return
	var author := str(store.current_author_name())
	if not (store.stories_by_author(author) as Array).is_empty():
		return
	var template: Dictionary = {}
	for raw in store.stories:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var story: Dictionary = raw
		if str(story.get("format", "")).to_upper() != "COMIC":
			template = story.duplicate(true)
			break
	if template.is_empty():
		return
	template["id"] = "s_layout_stats"
	template["slug"] = "layout-stats-fixture"
	template["title"] = "Fixture Thống kê"
	template["author"] = author
	store.stories.append(template)


func _find_node(node: Node, target: String) -> Node:
	if str(node.name) == target:
		return node
	for child in node.get_children():
		var hit := _find_node(child, target)
		if hit != null:
			return hit
	return null


## NATIVE: 12 đề × (trang chủ + 12 màn câu + kết quả) cho từng ngôn ngữ giao diện.
## Đếm AudioStreamPlayer để xác nhận màn thi 0 thành phần âm thanh.
func _native_exam_screens(app: Node, _only: String = "") -> int:
	var total := 0
	var host := app.get("phone") as Control
	if host == null:
		host = app
	for paper_lang in ["en", "vi", "zh", "ja", "ko", "es", "fr", "de", "pt", "ru", "id", "th"]:
		var view := MLanguageExamView.new()
		host.add_child(view)
		view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		view.build(app, str(paper_lang))
		view.set_process(false)
		total += await _native_scan(app, view, "nat_home_" + str(paper_lang))
		var paper: Dictionary = NativeExamBank.build_paper(str(paper_lang), 20260101, 7, [])
		var answers: Dictionary = NativeExamBank.all_correct_answers(paper)
		view.paper = paper
		view.answers = answers
		view.started_at = 0
		view.mode = "exam"
		for q in range(paper.get("questions", []).size()):
			view.question_index = q
			view._render()
			total += await _native_scan(app, view, "nat_%s_q%02d" % [str(paper_lang), q + 1])
		view.mode = "result"
		view.report = NativeGrader.grade(paper, answers, {"submitted_at": 20260101, "completion_duration_seconds": 900, "tab_or_screen_blur_count": 0, "submitted_by_timeout": false})
		view._render()
		total += await _native_scan(app, view, "nat_%s_result" % str(paper_lang))
		var audio := _count_audio(view)
		if audio != 0:
			print("LAYOUT %-4s %-24s issues=%d" % [AppLanguage.code(), "nat_%s_audio" % str(paper_lang), audio])
			total += audio
		view.queue_free()
		for i in range(2):
			await process_frame
	return total


func _native_scan(app: Node, view: Control, label: String) -> int:
	for i in range(3):
		await process_frame
	var issues: Array = []
	scanned = 0
	_walk(view, app, issues)
	print("LAYOUT %-4s %-24s issues=%d scanned=%d" % [AppLanguage.code(), label, issues.size(), scanned])
	for issue in issues:
		print("   ISSUE %s min=%.0fx%.0f | %-40s | %s" % [str(issue["kind"]), (issue["min"] as Vector2).x, (issue["min"] as Vector2).y, str(issue["path"]), str(issue["text"])])
	return issues.size()
## Hộp thoại "Chứng chỉ của tôi": 4 thẻ, mỗi thẻ đúng hai nút Chi tiết / Thi ngay.
func _certificate_sheet(app: Node, code: String) -> int:
	var total := 0
	CertificateDetailsSheet.open(app, code, code, func(_lang: String) -> void: pass)
	var layer := app.get("sheet_layer") as Control
	if layer != null:
		total += await _translator_scan(app, layer, "%s_cert_sheet" % code)
	app.close_sheet()
	for i in range(2):
		await process_frame
	return total


## TRANSLATOR đủ 12 ngôn ngữ giao diện: danh sách (2 ô chọn + nút đảo chiều +
## 11 thẻ chiều), 13 màn câu của một chiều đại diện, màn kết quả. Đếm audio = 0.
func _translator_screens(app: Node, code: String) -> int:
	var total := 0
	var host := app.get("phone") as Control
	if host == null:
		host = app
	var view := MTranslatorCertView.new()
	host.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.build(app, code)
	total += await _translator_scan(app, view, "%s_tr_list" % code)
	var source := "vi" if code == "en" else ("ja" if code == "de" else "en")
	var direction := CertTypes.direction(source, code)
	view._open_direction_sheet(direction)
	var sheet_layer := app.get("sheet_layer") as Control
	if sheet_layer != null:
		total += await _translator_scan(app, sheet_layer, "%s_tr_intro" % code)
	app.close_sheet()
	for i in range(2):
		await process_frame
	var paper: Dictionary = CertEngine.draw_exam(direction, [], 20260101 + code.length())
	var answers: Dictionary = CertEngine.all_correct_answers(paper)
	view.set_process(false)
	view.mode = "exam"
	view.selected_direction = direction
	view.paper = paper
	view.answers = answers
	view.started_at = CertEngine.now_unix()
	for q in range(CertTypes.EXAM_QUESTION_COUNT):
		view.q_index = q
		view._render()
		total += await _translator_scan(app, view, "%s_tr_q%02d" % [code, q + 1])
	view.mode = "result"
	view.result = CertEngine.grade(paper, answers, 300)
	view._render()
	total += await _translator_scan(app, view, "%s_tr_result" % code)
	var audio := _count_audio(view)
	if audio != 0:
		print("LAYOUT %-4s %-24s issues=%d" % [AppLanguage.code(), code + "_tr_audio", audio])
		total += audio
	view.queue_free()
	for i in range(2):
		await process_frame
	return total


func _translator_scan(app: Node, view: Control, label: String) -> int:
	for i in range(4):
		await process_frame
	var issues: Array = []
	scanned = 0
	_walk(view, app, issues)
	print("LAYOUT %-4s %-24s issues=%d scanned=%d" % [AppLanguage.code(), label, issues.size(), scanned])
	for issue in issues:
		print("   ISSUE %s min=%.0fx%.0f | %-40s | %s" % [str(issue["kind"]), (issue["min"] as Vector2).x, (issue["min"] as Vector2).y, str(issue["path"]), str(issue["text"])])
	return issues.size()

## MODERATOR đủ 12 ngôn ngữ: danh sách + 12 màn câu + màn kết quả.
## Đếm thêm AudioStreamPlayer để xác nhận 0 thành phần audio trong màn thi.
func _moderator_screens(app: Node, code: String) -> int:
	var total := 0
	var host := app.get("phone") as Control
	if host == null:
		host = app
	var view := MModeratorCertView.new()
	host.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.build(app, code)
	total += await _moderator_scan(app, view, "%s_mod_list" % code)
	var paper: Dictionary = ModEngine.draw_exam([code], [], 20260101 + code.length())
	var answers: Dictionary = ModEngine.all_correct_answers(paper)
	for q in range(ModTypes.EXAM_QUESTION_COUNT):
		view.set_process(false)
		view.mode = "exam"
		view.selected_language = code
		view.paper = paper
		view.answers = answers
		view.q_index = q
		view.started_at = ModEngine.now_unix()
		view._render()
		total += await _moderator_scan(app, view, "%s_mod_q%02d" % [code, q + 1])
	view.mode = "result"
	view.result = ModEngine.grade(paper, answers, 300)
	view._render()
	total += await _moderator_scan(app, view, "%s_mod_result" % code)
	var audio := _count_audio(view)
	if audio != 0:
		print("LAYOUT %-4s %-24s issues=%d" % [AppLanguage.code(), code + "_mod_audio", audio])
		total += audio
	view.queue_free()
	for i in range(2):
		await process_frame
	return total


func _moderator_scan(app: Node, view: Control, label: String) -> int:
	for i in range(4):
		await process_frame
	var issues: Array = []
	scanned = 0
	_walk(view, app, issues)
	print("LAYOUT %-4s %-24s issues=%d scanned=%d" % [AppLanguage.code(), label, issues.size(), scanned])
	for issue in issues:
		print("   ISSUE %s min=%.0fx%.0f | %-40s | %s" % [str(issue["kind"]), (issue["min"] as Vector2).x, (issue["min"] as Vector2).y, str(issue["path"]), str(issue["text"])])
	return issues.size()


## Cấp bằng chứng NATIVE hợp lệ cho fixture layout: attempt thật đã chấm, không dùng
# preview/QA để mở cổng MODERATOR/REVIEWER.
func _grant_native(app: Node, code: String) -> void:
	var state = app.language_exam
	var stamp := int(state.now())
	var attempt_id := "attempt-%s-layout" % code
	state.records[code] = {
		"language": code,
		"status": NativeTypes.STATUS_ACTIVE,
		"retry_available_at": 0,
		"attempts": [{
			"id": attempt_id,
			"language": code,
			"paper": {},
			"answers": {},
			"report": {"passed": true, "total_percent": 88.0},
			"submitted_at": stamp,
			"resolved_at": stamp,
			"review_outcome": NativeTypes.OUTCOME_PASS,
			"certificate_code": state.make_certificate_code(code, stamp, attempt_id),
		}],
		"seen": [],
	}

func _count_audio(node: Node) -> int:
	var count := 0
	if node is AudioStreamPlayer or node is AudioStreamPlayer2D or node is AudioStreamPlayer3D:
		count += 1
	for child in node.get_children():
		count += _count_audio(child)
	return count


func ModBankLanguages() -> Array:
	var out: Array = []
	for entry in ModTypes.LANGUAGES:
		out.append(str((entry as Dictionary).get("code", "")))
	return out


## Bài thi Chứng chỉ Đánh giá (REVIEWER): 12 ngôn ngữ x 12 câu + màn kết quả.
## Mỗi ngôn ngữ bốc đúng đề 3 A + 5 B + 4 C rồi dựng từng câu để đo tràn viền.
func _reviewer_exams(app: Node, only: String = "") -> int:
	var total := 0
	var langs := ["en", "vi", "zh", "ja", "ko", "es", "fr", "de", "pt", "ru", "id", "th"]
	if not only.is_empty():
		langs = [only]
	for code in langs:
		var host := app.get("phone") as Control
		if host == null:
			host = app
		var list_view := MReviewerCertView.new()
		host.add_child(list_view)
		list_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		list_view.build(app)
		list_view.set_process(false)
		for i in range(3):
			await process_frame
		var list_issues: Array = []
		scanned = 0
		_walk(list_view, app, list_issues)
		print("LAYOUT %-4s %-24s issues=%d scanned=%d" % [AppLanguage.code(), "rev_list_" + str(code), list_issues.size(), scanned])
		for issue in list_issues:
			print("   ISSUE %s min=%.0fx%.0f | %-40s | %s" % [str(issue["kind"]), (issue["min"] as Vector2).x, (issue["min"] as Vector2).y, str(issue["path"]), str(issue["text"])])
		total += list_issues.size()
		list_view.queue_free()
		for i in range(2):
			await process_frame
		var paper := RevEngine.draw_exam(str(code), [], 20260101)
		var items: Array = paper.get("items", [])
		for q in range(items.size()):
			var view := MReviewerCertView.new()
			host.add_child(view)
			view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			view.build(app)
			view.mode = "exam"
			view.selected_language = str(code)
			view.paper = paper
			view.q_index = q
			view.answers = {}
			view.started_at = RevEngine.now_unix()
			view.set_process(false)
			view._render()
			for i in range(3):
				await process_frame
			var issues: Array = []
			scanned = 0
			_walk(view, app, issues)
			print("LAYOUT %-4s %-24s issues=%d scanned=%d" % [AppLanguage.code(), "rev_exam_%s_%02d" % [str(code), q + 1], issues.size(), scanned])
			for issue in issues:
				print("   ISSUE %s min=%.0fx%.0f | %-40s | %s" % [str(issue["kind"]), (issue["min"] as Vector2).x, (issue["min"] as Vector2).y, str(issue["path"]), str(issue["text"])])
			total += issues.size()
			view.queue_free()
			for i in range(2):
				await process_frame
		var rview := MReviewerCertView.new()
		host.add_child(rview)
		rview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rview.build(app)
		rview.mode = "result"
		rview.selected_language = str(code)
		rview.paper = paper
		rview.answers = RevEngine.all_correct_answers(paper)
		rview.result = RevEngine.grade(paper, rview.answers, 240)
		rview.set_process(false)
		rview._render()
		for i in range(3):
			await process_frame
		var rissues: Array = []
		scanned = 0
		_walk(rview, app, rissues)
		print("LAYOUT %-4s %-24s issues=%d scanned=%d" % [AppLanguage.code(), "rev_result_" + str(code), rissues.size(), scanned])
		for issue in rissues:
			print("   ISSUE %s min=%.0fx%.0f | %-40s | %s" % [str(issue["kind"]), (issue["min"] as Vector2).x, (issue["min"] as Vector2).y, str(issue["path"]), str(issue["text"])])
		total += rissues.size()
		rview.queue_free()
		for i in range(2):
			await process_frame
	return total


func _sheets(app: Node) -> void:
	var topic_list := ["wallet", "hiring", "certificate", "stake", "report", "chapter", "assessment"]
	var sheets: Array = []
	for topic in topic_list:
		sheets.append(["explain_" + str(topic), func() -> void: ExplainComponents.open(app, str(topic))])
	sheets.append(["language_sheet", func() -> void:
		UiLanguageSheet.open(app, AppLanguage.code(), func(_c: String) -> void: pass, func(_c: String) -> void: pass)])
	for role in ["author", "translator", "moderator", "reviewer", "ambassador"]:
		sheets.append(["role_" + str(role), func() -> void:
			RoleGateway.open_role_sheet(app, str(role))])
	sheets.append(["invite_center", func() -> void: InviteComponents.open_center_sheet(app)])
	sheets.append(["locked_details", func() -> void: WalletFundingComponents.open_locked_details(app)])
	sheets.append(["wallet_page", func() -> void: app.show_wallet_tab()])
	sheets.append(["withdraw_pi", func() -> void: app.open_wallet_pi_withdrawal()])
	sheets.append(["deposit", func() -> void: app.open_wallet_deposit()])
	sheets.append(["convert", func() -> void: app.open_wallet_convert()])
	sheets.append(["author_join", func() -> void: app.open_author_join()])
	sheets.append(["author_withdraw", func() -> void: app.open_author_withdraw()])
	sheets.append(["rules", func() -> void: app.open_rules_sheet("wallet")])
	sheets.append(["certificates", func() -> void:
		CertificateDetailsSheet.open(app, "vi", AppLanguage.code(), func(_c: String) -> void: pass)])
	for step in sheets:
		var name := str(step[0])
		var action: Callable = step[1]
		action.call()
		for i in range(6):
			await process_frame
		var issues: Array = []
		scanned = 0
		_walk(app, app, issues)
		print("LAYOUT %-4s %-24s issues=%d scanned=%d" % [AppLanguage.code(), name, issues.size(), scanned])
		for issue in issues:
			print("   ISSUE %s | %-40s | %s" % [str(issue["kind"]), str(issue["path"]), str(issue["text"])])
		total_issues += issues.size()
		app.close_sheet()
		for i in range(3):
			await process_frame


func _ledger_details(app: Node) -> void:
	var vault: WalletVaultState = app.wallet_vault
	if vault == null:
		print("LAYOUT detail skipped: no vault")
		return
	var entries: Array = vault.ledger_entries(WalletVaultTypes.FILTER_ALL)
	var shown := 0
	for entry in entries:
		if shown >= 3:
			break
		InkLedgerDetail.open(app, entry)
		for i in range(4):
			await process_frame
		var issues: Array = []
		_walk(app, app, issues)
		print("LAYOUT %-4s %-24s issues=%d" % [AppLanguage.code(), "ledger_detail_" + str(entry.get("type", "")), issues.size()])
		for issue in issues:
			print("   ISSUE %s | %-40s | %s" % [str(issue["kind"]), str(issue["path"]), str(issue["text"])])
		total_issues += issues.size()
		shown += 1
		await process_frame
		app.close_sheet()
		for i in range(3):
			await process_frame


func _walk(node: Node, app: Node, issues: Array) -> void:
	if node is Control and node.is_visible_in_tree():
		scanned += 1
		_check_node(node as Control, app, issues)
	for child in node.get_children():
		_walk(child, app, issues)


func _check_node(control: Control, app: Node, issues: Array) -> void:
	if _in_hstrip(control):
		return
	# Khung chứa rộng hơn màn hình: con của nó sẽ tràn phải, nên cần chỉ ra
	# chính hàng/cột nào đang đòi bề ngang quá lớn.
	if control is Container:
		var need := control.get_combined_minimum_size().x
		# Thanh cuon doc chiem them be ngang trong minimum size cua ScrollContainer;
		# no khong lam noi dung tran ra ngoai.
		if control is ScrollContainer and (control as ScrollContainer).vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			need -= (control as ScrollContainer).get_v_scroll_bar().get_combined_minimum_size().x
		if need > _avail_width(control, app) + 2.0:
			var kids := ""
			for child in control.get_children():
				if child is Control:
					var label_text := str(child.get("text")) if child.get("text") != null else ""
					kids += "%s[%s]=%.0f " % [str((child as Control).get_class()), label_text.left(26), (child as Control).get_combined_minimum_size().x]
			issues.append(_issue("wide_container", control, kids + " || " + _widest_leaves(control), Vector2(need, 0)))
	var text := ""
	if control is Label:
		text = (control as Label).text
	elif control is Button:
		text = (control as Button).text
	elif control is RichTextLabel:
		text = (control as RichTextLabel).text
	if text.strip_edges() != "":
		var min_size := control.get_combined_minimum_size()
		var no_wrap := true
		if control is Label:
			no_wrap = (control as Label).autowrap_mode == TextServer.AUTOWRAP_OFF
		elif control is Button:
			no_wrap = (control as Button).autowrap_mode == TextServer.AUTOWRAP_OFF
		else:
			no_wrap = false
		# Nút autowrap có custom_minimum_size.x = 0 nằm trong HBox bị ép ngang
		# sẽ tính chiều cao theo bề ngang vài pixel và phình cao vài trăm pixel.
		if control is Button:
			var wrapped_button := control as Button
			if wrapped_button.autowrap_mode != TextServer.AUTOWRAP_OFF and wrapped_button.size.x > 0.5:
				var btn_font := wrapped_button.get_theme_font("font")
				var btn_font_size := wrapped_button.get_theme_font_size("font_size")
				var btn_style := wrapped_button.get_theme_stylebox("normal").get_minimum_size()
				var inner_w := maxf(wrapped_button.size.x - btn_style.x, 1.0)
				var need_h := btn_font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, inner_w, btn_font_size).y + btn_style.y
				# Chỉ bắt nút phình thật sự (chuẩn chỉ lệch vài pixel khi font giãn dòng).
				if wrapped_button.size.y > need_h * 1.8 + 12.0:
					issues.append(_issue("tall_button", wrapped_button, text, Vector2(need_h, wrapped_button.size.y)))
		if no_wrap and min_size.x > _avail_width(control, app) + 2.0:
			issues.append(_issue("clip_h", control, text, min_size))
		var overflow := _right_overflow(control, app)
		if overflow > 2.0:
			issues.append(_issue("bleed_right", control, text, min_size))
		# Chu bi cat ngay trong khung cua chinh no (cot qua hep, khong tu xuong dong).
		if control is Label and no_wrap and min_size.x > control.size.x + 2.0 and control.size.x > 0.5:
			issues.append(_issue("clipped_local", control, text, min_size))
		if control is Label:
			var l := control as Label
			# Chữ dựng đứng: label có autowrap nhưng khung hẹp hơn một từ, nên
			# mỗi dòng chỉ còn 1-3 ký tự.
			if l.autowrap_mode != TextServer.AUTOWRAP_OFF and text.length() >= 6:
				if l.size.x > 0.5 and l.size.x < 64.0 * _phone_scale(app) and l.get_line_count() >= 3:
					issues.append(_issue("narrow_wrap", control, text, Vector2(l.size.x, float(l.get_line_count()))))
				var need_h := l.get_combined_minimum_size().y
				if need_h > l.size.y + 2.0:
					issues.append(_issue("clip_v", control, text, Vector2(need_h, l.size.y)))
				# Hep hon ca tu dai nhat: tu bi be doi, chu roi tung ky tu.
				var widest := _widest_word_width(l, text)
				# Chu CJK / Thai / Lao / Khmer / Myanmar khong tach tu bang khoang
				# trang: AUTOWRAP_WORD_SMART tu ngat giua cac ky tu, nen "mot tu"
				# dai hon khung khong phai loi cat chu.
				if widest > 8.0 and l.size.x > 0.5 and l.size.x < widest * 0.9 and not _no_space_script(text):
					issues.append(_issue("word_crush", control, text, Vector2(l.size.x, widest)))


func _no_space_script(text: String) -> bool:
	for index in range(text.length()):
		var code := text.unicode_at(index)
		if code >= 0x0E00 and code <= 0x0EFF:
			return true
		if code >= 0x1000 and code <= 0x109F:
			return true
		if code >= 0x1780 and code <= 0x17FF:
			return true
		if (code >= 0x3000 and code <= 0x9FFF) or (code >= 0xAC00 and code <= 0xD7AF):
			return true
	return false


## Chip strip cuon ngang (MobileUi.strip) co y de lo mot phan chip o mep: bo qua.
func _in_hstrip(control: Control) -> bool:
	var node := control.get_parent()
	while node != null:
		if node is ScrollContainer and (node as ScrollContainer).horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			return true
		node = node.get_parent()
	return false


func _sanity(app: Node) -> void:
	var holder := Control.new()
	holder.size = Vector2(60, 20)
	app.add_child(holder)
	var probe := Label.new()
	probe.text = "Mot chuoi rat dai de kiem tra cat chu tren khung hep"
	probe.autowrap_mode = TextServer.AUTOWRAP_OFF
	probe.size = Vector2(60, 20)
	holder.add_child(probe)
	await process_frame
	await process_frame
	var issues: Array = []
	_walk(holder, app, issues)
	var crush_holder := Control.new()
	crush_holder.size = Vector2(60, 90)
	app.add_child(crush_holder)
	var crush := Label.new()
	crush.text = "Tiếng Bồ Đào Nha"
	crush.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	crush.size = Vector2(12, 90)
	crush_holder.add_child(crush)
	await process_frame
	await process_frame
	_walk(crush_holder, app, issues)
	# Kỳ vọng: cắt chữ ngang, cắt chữ cục bộ và chữ bị bóp theo từng ký tự.
	print("LAYOUT_SANITY issues=%d (expect >=3)" % issues.size())
	holder.queue_free()
	crush_holder.queue_free()
	await process_frame


func _issue(kind: String, control: Control, text: String, min_size: Vector2) -> Dictionary:
	return {
		"kind": kind,
		"path": str(control.get_path()),
		"text": text.replace("\n", " / ").substr(0, 190),
		"size": control.size,
		"min": min_size,
	}


## Liet ke cac Label/Button la noi doi be ngang lon nhat trong cay con.
func _widest_leaves(node: Node) -> String:
	var found: Array = []
	_collect_leaves(node, found)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["w"]) > float(b["w"]))
	var out := ""
	var shown := 0
	for entry in found:
		if shown >= 4:
			break
		out += "<<%.0f %s[%s]>> " % [float(entry["w"]), str(entry["kind"]), str(entry["text"]).left(48)]
		shown += 1
	return out


func _collect_leaves(node: Node, found: Array) -> void:
	for child in node.get_children():
		if child is Label or child is Button or child is CheckBox:
			var c := child as Control
			var text := str(c.get("text"))
			if text.strip_edges() != "":
				found.append({"w": c.get_combined_minimum_size().x, "kind": c.get_class(), "text": text.replace("\n", " / ")})
		_collect_leaves(child, found)


func _widest_word_width(l: Label, text: String) -> float:
	var font: Font = l.get_theme_font("font")
	if font == null:
		return 0.0
	var fs: int = l.get_theme_font_size("font_size")
	var widest := 0.0
	for word in text.split(" ", false):
		widest = maxf(widest, font.get_string_size(str(word), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	return widest


func _phone_scale(app: Node) -> float:
	var phone := app.get("phone") as Control
	if phone == null:
		return 1.0
	var width := phone.get_global_rect().size.x
	if width <= 1.0:
		return 1.0
	return maxf(width / 390.0, 0.01)


func _clip_limit(control: Control, app: Node) -> float:
	var limit := 390.0
	var phone := app.get("phone") as Control
	if phone != null:
		var profile := str(app.get("presentation_profile"))
		var s := 1.0 if profile == "desktop" else _phone_scale(app)
		if profile == "desktop":
			limit = phone.get_global_rect().size.x / s
		else:
			limit = minf(limit, phone.get_global_rect().size.x / s)
	var node := control.get_parent()
	while node != null:
		if node is Control and (node as Control).clip_contents:
			var profile := str(app.get("presentation_profile"))
			var s := 1.0 if profile == "desktop" else _phone_scale(app)
			limit = minf(limit, (node as Control).get_global_rect().size.x / s)
		node = node.get_parent()
	return limit


func _avail_width(control: Control, app: Node) -> float:
	return _clip_limit(control, app)


func _right_overflow(control: Control, app: Node) -> float:
	var phone := app.get("phone") as Control
	if phone == null:
		return 0.0
	var rect := control.get_global_rect()
	if rect.size.x <= 0.0:
		return 0.0
	var phone_rect := phone.get_global_rect()
	var limit := phone_rect.position.x + phone_rect.size.x
	# Khung cat gan nhat: ScrollContainer hoac Control co clip_contents. Noi dung
	# rong hon khung nay bi cat chu du van nam trong man hinh dien thoai.
	var node := control.get_parent()
	while node != null:
		if node is Control:
			var c := node as Control
			if c is ScrollContainer or c.clip_contents:
				var r := c.get_global_rect()
				limit = minf(limit, r.position.x + r.size.x)
		node = node.get_parent()
	return rect.position.x + rect.size.x - limit
