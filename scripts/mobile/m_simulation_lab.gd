class_name MSimulationLabView
extends Control

## Full-featured rehearsal surface backed only by SimulationLabState.
## It never calls the production wallet, store, report or certification engines.

const SimulationStateScript = preload("res://scripts/simulation_lab_state.gd")

var app: Control
var state: SimulationLabState
var content_column: VBoxContainer
var title_field: LineEdit
var first_chapter_field: LineEdit
var work_body_field: TextEdit
var chapter_title_field: LineEdit
var chapter_body_field: TextEdit
var translation_sample_field: TextEdit
var report_reason_field: LineEdit
var report_evidence_field: TextEdit
var appeal_reason_field: LineEdit
var appeal_evidence_field: TextEdit
var invite_field: LineEdit
var clock_days_field: LineEdit
var clock_label: Label
var work_type_choice: OptionButton
var work_language_choice: OptionButton
var target_language_choice: OptionButton
var work_choice: OptionButton
var chapter_choice: OptionButton
var translation_choice: OptionButton
var report_choice: OptionButton
var verdict_choice: OptionButton
var new_chapter_price: SpinBox
var reviewer_count: SpinBox
var review_score: SpinBox
var review_comment: TextEdit
var moderation_note: LineEdit


func build(p_app: Control) -> void:
	app = p_app
	state = app.simulation_lab
	for id in state.account_order:
		AppLanguage.register_proper_name(str(state.accounts[id].get("name", "")))
	for story in state.stories:
		AppLanguage.register_proper_name(str(story.get("title", "")))
	for report in state.reports:
		AppLanguage.register_proper_name(str(report.get("reason", "")))
		for reporter in report.get("reporters", []): AppLanguage.register_proper_name(str(reporter.get("evidence", "")))
		for vote in report.get("votes", []): AppLanguage.register_proper_name(str(vote.get("note", "")))
		for vote in report.get("review_votes", []): AppLanguage.register_proper_name(str(vote.get("note", "")))
		var appeal: Dictionary = report.get("appeal", {})
		AppLanguage.register_proper_name(str(appeal.get("reason", "")))
		AppLanguage.register_proper_name(str(appeal.get("evidence", "")))
	var page := MobileUi.page(16, 8, 28)
	add_child(page["scroll"])
	(page["scroll"] as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_column = page["col"]
	content_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_column.custom_minimum_size = Vector2(0, 0)
	content_column.add_theme_constant_override("separation", 12)
	_build_header()
	_build_accounts_and_wallet()
	_build_clock()
	_build_creation()
	_build_work_controls()
	_build_translation_applications()
	_build_reviews()
	_build_reports()
	_build_invites()
	_build_journal_and_notices()


func _build_header() -> void:
	var card := UiKit.panel(UiKit.PINE, 17, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.35), 1, Vector4(13, 12, 13, 12))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 0)
	content_column.add_child(card)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.custom_minimum_size = Vector2(0, 0)
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var back := UiKit.ghost_light("Quay lại", 10)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void: app.go_back())
	box.add_child(back)
	box.add_child(UiKit.wrap("Sandbox mô phỏng INKBAY", 20, UiKit.CREAM, true))
	box.add_child(UiKit.wrap("Mọi dữ liệu, INK, đồng hồ và nghiệp vụ ở đây được tách khỏi môi trường thật. Chỉ chạy khi bạn thao tác.", 9, Color(0.96, 0.92, 0.85, 0.78)))
	box.add_child(UiKit.wrap("NOVEL / COMIC · chữ và truyện tranh · không có audio", 9, UiKit.GOLD_BRIGHT))


func _build_accounts_and_wallet() -> void:
	var box := _card("Tài khoản & Ví mô phỏng", "Đổi góc nhìn để thao tác đúng quyền của từng tài khoản.")
	var rows: Array = []
	for id in state.account_order:
		var row: Dictionary = state.accounts[id]
		# Keep selector rows short; the selected account's role and certificates
		# are displayed below so translated role names cannot force a wide menu.
		rows.append({"id": str(id), "label": str(row.get("name", id))})
	var account_select := _selector(box, "Tài khoản đang hoạt động", rows, state.current_account_id)
	account_select.item_selected.connect(func(index: int) -> void:
		var id := str(account_select.get_item_metadata(index))
		var outcome := state.select_account(id)
		if bool(outcome.get("ok", false)):
			app.simulation_selected_work = ""
			app.simulation_selected_report = ""
			app.show_simulation_lab()
	)
	var current := state.account()
	box.add_child(UiKit.wrap("%s · %s" % [str(current.get("name", "")), state.role_label()], 12, UiKit.INK, true))
	box.add_child(UiKit.wrap("Chứng chỉ sandbox: %s" % _certificate_summary(current), 9, UiKit.MUTED))
	box.add_child(UiKit.wrap("Huy hiệu Tác giả: %s · Dịch giả: %s" % ["Có" if bool(current.get("has_author_badge", false)) else "Không", "Có" if bool(current.get("has_translator_badge", false)) else "Không"], 8, UiKit.MUTED))
	var wallet: Dictionary = state.wallet_summary()
	var pending := 0.0
	for item in state.pending_reconciliation:
		if str(item.get("account_id", "")) == state.current_account_id and str(item.get("status", "")) == "chờ đối soát bổ sung":
			pending += float(item.get("amount", 0.0))
	var rows_box := HFlowContainer.new()
	rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows_box.custom_minimum_size = Vector2(0, 0)
	rows_box.add_theme_constant_override("h_separation", 7)
	rows_box.add_theme_constant_override("v_separation", 7)
	box.add_child(rows_box)
	rows_box.add_child(_metric("Khả dụng", "%s INK" % MobileUi.pi_text(float(wallet.get("available", 0.0)))))
	rows_box.add_child(_metric("Đang khóa", "%s INK" % MobileUi.pi_text(float(wallet.get("locked", 0.0)))))
	rows_box.add_child(_metric("Chờ đối soát", "%s INK" % MobileUi.pi_text(pending)))
	box.add_child(UiKit.wrap("Tổng: %s INK · quy đổi xem trước: floor(%s / 100) = %s Pi" % [MobileUi.pi_text(float(wallet.total)), MobileUi.pi_text(float(wallet.total)), str(int(wallet.pi_floor))], 9, UiKit.MUTED))
	var system: Dictionary = state.system_summary()
	box.add_child(UiKit.wrap("Nguồn sandbox: %s INK vốn mô phỏng · Quỹ vi phạm: %s INK · phí nền tảng: %s INK · đối soát %s" % [MobileUi.pi_text(float(system.opening_capital)), MobileUi.pi_text(float(system.penalty_fund)), MobileUi.pi_text(float(system.platform_revenue)), "cân bằng" if state.reconcile().balanced else "LỆCH"], 9, UiKit.MUTED))
	_build_rank_controls(box, current)
	var actions := HFlowContainer.new()
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.custom_minimum_size = Vector2(0, 0)
	actions.add_theme_constant_override("h_separation", 7)
	actions.add_theme_constant_override("v_separation", 7)
	box.add_child(actions)
	_add_button(actions, "Chạy kiểm tra toàn vẹn", func() -> void: _run_self_check(), false)
	_add_button(actions, "Reset Simulation", func() -> void: _confirm_reset(), false)


func _build_rank_controls(parent: VBoxContainer, current: Dictionary) -> void:
	var tiers := [{"id": "1", "label": "Cấp 1"}, {"id": "2", "label": "Cấp 2"}, {"id": "3", "label": "Cấp 3"}]
	var account_id := state.current_account_id
	var reporter := _selector(parent, "Cấp bậc nhóm tố cáo (thử trọng số)", tiers, str(current.get("reporter_tier", 1)))
	reporter.item_selected.connect(func(index: int) -> void:
		_finish(state.set_rank_tier(account_id, "reporter", int(reporter.get_item_metadata(index))))
	)
	if str(current.get("primary_role", "")) == "moderator":
		var moderator := _selector(parent, "Cấp bậc kiểm duyệt", tiers, str(current.get("moderator_tier", 1)))
		moderator.item_selected.connect(func(index: int) -> void:
			_finish(state.set_rank_tier(account_id, "moderator", int(moderator.get_item_metadata(index))))
		)
	if str(current.get("primary_role", "")) == "reviewer":
		var reviewer := _selector(parent, "Cấp bậc đánh giá", tiers, str(current.get("reviewer_tier", 1)))
		reviewer.item_selected.connect(func(index: int) -> void:
			_finish(state.set_rank_tier(account_id, "reviewer", int(reviewer.get_item_metadata(index))))
		)


func _build_clock() -> void:
	var box := _card("Đồng hồ sự kiện", "Tua thời gian để kích hoạt hoàn cọc 90 ngày, phiên đánh giá 10 ngày, tố cáo 30 ngày / 48 giờ và khiếu nại 72 giờ.")
	clock_label = UiKit.wrap("Giờ mô phỏng: %s" % state.time_label(), 10, UiKit.INK, true)
	box.add_child(clock_label)
	var quick := HFlowContainer.new()
	quick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quick.custom_minimum_size = Vector2(0, 0)
	quick.add_theme_constant_override("h_separation", 6)
	quick.add_theme_constant_override("v_separation", 6)
	box.add_child(quick)
	_add_button(quick, "+48 giờ", func() -> void: _finish(state.advance_hours(48.0)), false)
	_add_button(quick, "+72 giờ", func() -> void: _finish(state.advance_hours(72.0)), false)
	_add_button(quick, "+30 ngày", func() -> void: _finish(state.advance_days(30.0)), false)
	_add_button(quick, "+90 ngày", func() -> void: _finish(state.advance_days(90.0)), false)
	clock_days_field = _line(box, "Tua số ngày", "Ví dụ: 1 hoặc 90")
	_add_button(box, "Tua đồng hồ mô phỏng", func() -> void: _finish(state.advance_days(clock_days_field.text.to_float())), true)


func _build_creation() -> void:
	var box := _card("Tạo NOVEL / COMIC", "Bất kỳ tài khoản nào cũng có thể tạo; cần 1,000 INK khả dụng để khóa cọc 90 ngày. Hành động này chỉ chạy khi bấm nút.")
	work_type_choice = _selector(box, "Loại tác phẩm", [
		{"id": "NOVEL", "label": "NOVEL · truyện chữ"},
		{"id": "COMIC", "label": "COMIC · truyện tranh"}
	], "NOVEL")
	work_language_choice = _language_selector(box, "Ngôn ngữ gốc (ISO lowercase)", "vi")
	title_field = _line(box, "Tên tác phẩm", "Nhập tên tác phẩm")
	first_chapter_field = _line(box, "Tên chương đầu", "Nhập tên chương")
	work_body_field = _textarea(box, "Nội dung chương đầu · văn bản, không audio", "Nội dung tối thiểu 20 ký tự", 110)
	_add_button(box, "Tạo tác phẩm và khóa 1,000 INK", func() -> void:
		_finish(state.create_work(str(work_type_choice.get_item_metadata(work_type_choice.selected)), title_field.text,
			str(work_language_choice.get_item_metadata(work_language_choice.selected)), first_chapter_field.text, work_body_field.text))
	, true)


func _build_work_controls() -> void:
	var box := _card("Tác phẩm & thao tác độc giả / dịch giả", "Chọn tác phẩm để thêm chương, mở khóa chương, nộp dịch hoặc tố cáo bản gốc/bản dịch.")
	var work_rows: Array = []
	for index in state.stories.size():
		var story: Dictionary = state.stories[index]
		work_rows.append({"id": str(story.get("id", "")), "label": "W%02d · %s · %s" % [index + 1, str(story.get("format", "NOVEL")), str(story.get("original_language", "")).to_upper()]})
	work_choice = _selector(box, "Tác phẩm", work_rows, app.simulation_selected_work)
	work_choice.item_selected.connect(func(index: int) -> void:
		app.simulation_selected_work = str(work_choice.get_item_metadata(index))
		app.simulation_selected_chapter = 1
		app.simulation_selected_translation = ""
		app.show_simulation_lab()
	)
	var story := _selected_story()
	var chapter_rows: Array = []
	for chapter in story.get("chapters", []):
		chapter_rows.append({"id": str(chapter.get("index", 1)), "label": "Chương %d" % int(chapter.get("index", 1))})
	chapter_choice = _selector(box, "Chương", chapter_rows, str(app.simulation_selected_chapter))
	chapter_choice.item_selected.connect(func(index: int) -> void:
		app.simulation_selected_chapter = int(chapter_choice.get_item_metadata(index))
		app.show_simulation_lab()
	)
	var selected_chapter := _chapter_by_index(story, _selected_chapter_index())
	if not selected_chapter.is_empty():
		box.add_child(UiKit.wrap("Chương đã chọn: %s · %s INK" % [str(selected_chapter.get("title", "")), str(selected_chapter.get("price", 0))], 9, UiKit.INK_2))
	var translation_rows: Array = [{"id": "", "label": "Bản gốc · %s" % str(story.get("original_language", "—"))}]
	for translation in story.get("translations", []):
		if str(translation.get("status", "")) in ["active", "warned", "completed"]:
			translation_rows.append({"id": str(translation.get("id", "")), "label": "Bản dịch · %s" % str(translation.get("target_language", ""))})
	translation_choice = _selector(box, "Phiên bản nội dung", translation_rows, app.simulation_selected_translation)
	translation_choice.item_selected.connect(func(index: int) -> void:
		app.simulation_selected_translation = str(translation_choice.get_item_metadata(index))
		app.show_simulation_lab()
	)
	chapter_title_field = _line(box, "Tên chương mới", "Nhập tên chương")
	chapter_body_field = _textarea(box, "Nội dung chương mới · chỉ chữ", "Văn bản chương", 90)
	new_chapter_price = _spin(box, "Giá mở khóa (INK)", 0, 100000, 8)
	_add_button(box, "Đăng chương mới", func() -> void:
		_finish(state.publish_chapter(_selected_work_id(), chapter_title_field.text, chapter_body_field.text, int(new_chapter_price.value)))
	, false)
	_add_button(box, "Mở khóa chương đã chọn", func() -> void:
		_finish(state.unlock_chapter(_selected_work_id(), _selected_chapter_index(), _selected_translation_id()))
	, true)
	var target_rows := _eligible_translation_targets(story)
	if target_rows.is_empty():
		target_rows.append({"id": "", "label": "Không có chiều dịch NATIVE ACTIVE phù hợp"})
	target_language_choice = _selector(box, "Ngôn ngữ đích của bản dịch · NATIVE ACTIVE", target_rows, "")
	translation_sample_field = _textarea(box, "Bản dịch thử / văn bản bản dịch", "Bản dịch tối thiểu 40 ký tự", 90)
	_add_button(box, "Ứng tuyển dịch · cọc 200 INK", func() -> void:
		_finish(state.apply_translation(_selected_work_id(), str(target_language_choice.get_item_metadata(target_language_choice.selected)), translation_sample_field.text))
	, false)
	_build_report_form(box)
	var empty_hint := "Chưa có tác phẩm trong sandbox. Tạo tác phẩm ở phần trên để bắt đầu thử." if state.stories.is_empty() else "%d tác phẩm đang có trong sandbox." % state.stories.size()
	box.add_child(UiKit.wrap(empty_hint, 9, UiKit.MUTED))
	for story_index in state.stories.size():
		var story_item: Dictionary = state.stories[story_index]
		var escrow_text := "%s INK · %s" % [MobileUi.pi_text(float(story_item.get("escrow_ink", 0.0))), _escrow_status_label(str(story_item.get("escrow_status", "")))]
		box.add_child(UiKit.wrap("W%02d · %s · %s · gốc %s · cọc %s · %d chương" % [story_index + 1, str(story_item.get("format", "")), str(story_item.get("title", "")), str(story_item.get("original_language", "")), escrow_text, (story_item.get("chapters", []) as Array).size()], 9, UiKit.INK_2))


func _build_report_form(parent: VBoxContainer) -> void:
	box_gap(parent)
	parent.add_child(UiKit.wrap("Tố cáo ẩn danh: 20 INK; đủ 5 độc giả trong 30 ngày sẽ mở phiên kiểm duyệt 48 giờ.", 9, UiKit.MUTED))
	report_reason_field = _line(parent, "Lý do tố cáo", "Nhập nhóm lý do")
	report_evidence_field = _textarea(parent, "Bằng chứng", "Nêu bằng chứng cụ thể", 72)
	_add_button(parent, "Gửi tố cáo · cọc 20 INK", func() -> void:
		_finish(state.report_content(_selected_work_id(), report_reason_field.text, report_evidence_field.text, "", _selected_translation_id()))
	, false)


func _build_translation_applications() -> void:
	var box := _card("Ứng tuyển dịch & quyết định của tác giả", "Một dịch giả cho mỗi tác phẩm và ngôn ngữ đích; ứng tuyển giữ 200 INK đến khi tác giả quyết định hoặc hết hợp đồng.")
	var visible := 0
	for application in state.translation_applications:
		if str(application.get("status", "")) != "pending": continue
		visible += 1
		var story := _story_by_id(str(application.get("story_id", "")))
		var translator: Dictionary = state.accounts.get(str(application.get("translator_id", "")), {})
		box.add_child(UiKit.wrap("%s · %s · %s · 200 INK đang khóa" % [str(story.get("title", "")), str(application.get("pair", "")), str(translator.get("name", "Dịch giả"))], 10, UiKit.INK_2))
		var app_id := str(application.get("id", ""))
		_add_button(box, "Chấp nhận hợp đồng", func() -> void: _finish(state.decide_translation(app_id, true)), true)
		_add_button(box, "Từ chối và hoàn cọc", func() -> void: _finish(state.decide_translation(app_id, false)), false)
	if visible == 0:
		box.add_child(UiKit.wrap("Chưa có hồ sơ dịch đang chờ.", 9, UiKit.MUTED))


func _build_reviews() -> void:
	var box := _card("Đánh giá & quỹ (200 + 2N) INK", "Phiên kéo dài 10 ngày. Ứng viên cọc 200 INK; từng lượt đánh giá khóa 2 INK; quỹ chỉ phân phối từ khoản đã khóa thực tế, chia theo trọng số tầng.")
	reviewer_count = _spin(box, "Số người đánh giá được mời", 1, 12, 3)
	_add_button(box, "Mở phiên đánh giá cho tác phẩm đang chọn", func() -> void:
		_finish(state.start_review_session(_selected_work_id(), int(reviewer_count.value)))
	, true)
	var open_count := 0
	for session in state.review_sessions:
		if str(session.get("status", "")) != "open" or state.current_account_id not in session.get("reviewer_ids", []): continue
		open_count += 1
		var session_id := str(session.get("id", ""))
		var story := _story_by_id(str(session.get("story_id", "")))
		box.add_child(UiKit.wrap("%s · phiên %s · hạn %s" % [str(story.get("title", "")), session_id, state.time_label(int(session.get("deadline", 0)))], 9, UiKit.INK_2))
		var score := _spin(box, "Điểm đánh giá (1–5)", 1, 5, 4)
		var comment := _textarea(box, "Nhận xét", "Nhận xét tối thiểu 20 ký tự", 72)
		_add_button(box, "Gửi đánh giá", func() -> void: _finish(state.submit_review(session_id, int(score.value), comment.text)), false)
	if open_count == 0:
		box.add_child(UiKit.wrap("Tài khoản hiện tại không có phiên đánh giá đang mở.", 9, UiKit.MUTED))
	for session in state.review_sessions:
		if str(session.get("owner_id", "")) != state.current_account_id: continue
		var result: Dictionary = session.get("results", {})
		box.add_child(UiKit.wrap("Phiên %s · %s · quỹ %s INK · đã chi %s INK" % [str(session.get("id", "")), str(session.get("status", "")), MobileUi.pi_text(float(result.get("pool", session.get("base_pool", 100.0)))), MobileUi.pi_text(float(result.get("paid", 0.0)))], 9, UiKit.MUTED))


func _build_reports() -> void:
	var box := _card("Trung tâm kiểm duyệt mô phỏng", "Có thể theo dõi vụ việc nhưng người tố cáo luôn ẩn danh. Người tố cáo bản gốc/bản dịch không được bỏ phiếu.")
	var report_rows: Array = []
	var report_number := 0
	for report in state.reports_visible():
		report_number += 1
		report_rows.append({"id": str(report.get("id", "")), "label": "R%02d · %s" % [report_number, str(report.get("content_language", "")).to_upper()]})
	report_choice = _selector(box, "Vụ việc", report_rows, app.simulation_selected_report)
	report_choice.item_selected.connect(func(index: int) -> void:
		app.simulation_selected_report = str(report_choice.get_item_metadata(index))
		app.show_simulation_lab()
	)
	verdict_choice = _selector(box, "Kết luận bỏ phiếu", [
		{"id": "VIOLATION", "label": "VIOLATION · có vi phạm"},
		{"id": "CLEAN", "label": "CLEAN · không vi phạm"}
	], "CLEAN")
	moderation_note = _line(box, "Căn cứ kiểm duyệt", "Nêu căn cứ tối thiểu 4 ký tự")
	_add_button(box, "Bỏ phiếu vòng đầu · cọc 5 INK", func() -> void:
		_finish(state.cast_moderation_vote(_selected_report_id(), _selected_verdict(), moderation_note.text))
	, false)
	_add_button(box, "Bỏ phiếu đánh giá lại · cọc 5 INK", func() -> void:
		_finish(state.cast_appeal_vote(_selected_report_id(), _selected_verdict(), moderation_note.text))
	, true)
	appeal_reason_field = _line(box, "Lý do khiếu nại của tác giả", "Nêu lý do tối thiểu 8 ký tự")
	appeal_evidence_field = _textarea(box, "Bằng chứng khiếu nại", "Nêu bằng chứng tối thiểu 12 ký tự", 72)
	_add_button(box, "Khiếu nại trong 72 giờ · cọc 100 INK", func() -> void:
		_finish(state.file_appeal(_selected_report_id(), appeal_reason_field.text, appeal_evidence_field.text))
	, false)
	var cases := state.reports_visible()
	if cases.is_empty():
		box.add_child(UiKit.wrap("Chưa có hồ sơ tố cáo. Không có thao tác nghiệp vụ nào tự chạy khi reset.", 9, UiKit.MUTED))
	var visible_case_number := 0
	for report in cases:
		visible_case_number += 1
		var summary := "R%02d · %s · %s · %s · %d tố cáo ẩn danh · %d phiếu vòng đầu · %d phiếu xét lại" % [visible_case_number, str(report.get("story_title", "")), str(report.get("content_type", "")), _report_stage_label(str(report.get("stage", ""))), (report.get("reporters", []) as Array).size(), (report.get("votes", []) as Array).size(), (report.get("review_votes", []) as Array).size()]
		box.add_child(UiKit.wrap(summary, 9, UiKit.INK_2))
		box.add_child(UiKit.wrap("Lý do: %s · ngôn ngữ bị báo cáo: %s" % [str(report.get("reason", "")), str(report.get("content_language", ""))], 9, UiKit.INK_2))
		var deadline := _case_deadline(report)
		if deadline > 0: box.add_child(UiKit.wrap("Hạn hiện tại: %s" % state.time_label(deadline), 8, UiKit.MUTED))
		if not str(report.get("stage_note", "")).is_empty(): box.add_child(UiKit.wrap(str(report.get("stage_note", "")), 9, UiKit.WARN_INK))
		for reporter in report.get("reporters", []):
			box.add_child(UiKit.wrap("Tố cáo ẩn danh · bằng chứng: %s" % str(reporter.get("evidence", "")), 8, UiKit.INK_2))
		for vote in report.get("votes", []):
			box.add_child(UiKit.wrap("Phiếu vòng đầu %s · cấp %s · %s" % [str(vote.get("verdict", "")), str(vote.get("tier", 1)), str(vote.get("note", ""))], 8, UiKit.MUTED))
		for vote in report.get("review_votes", []):
			box.add_child(UiKit.wrap("Phiếu đánh giá lại %s · cấp %s · %s" % [str(vote.get("verdict", "")), str(vote.get("tier", 1)), str(vote.get("note", ""))], 8, UiKit.MUTED))
		var appeal: Dictionary = report.get("appeal", {})
		if not appeal.is_empty():
			box.add_child(UiKit.wrap("Khiếu nại: %s · bằng chứng: %s" % [str(appeal.get("reason", "")), str(appeal.get("evidence", ""))], 8, UiKit.INK_2))
		for event in report.get("timeline", []):
			box.add_child(UiKit.wrap("%s · %s" % [state.time_label(int(event.get("at", 0))), str(event.get("text", ""))], 8, UiKit.MUTED))
		if report.has("award_total"):
			box.add_child(UiKit.wrap("Tổng thưởng cuối cùng: %s INK" % MobileUi.pi_text(float(report.get("award_total", 0.0))), 9, UiKit.OK))
		if str(report.get("content_type", "")) == "translation" and str(report.get("stage", "")) == "closed_violation" and state.current_account_id == str(report.get("author_id", "")):
			var case_id := str(report.get("id", ""))
			_add_button(box, "Nhắc nhở dịch giả · " + case_id, func() -> void: _finish(state.decide_translation_violation(case_id, "WARN")), false)
			_add_button(box, "Chấm dứt hợp đồng · " + case_id, func() -> void: _finish(state.decide_translation_violation(case_id, "TERMINATE")), false)
	if not state.pending_reconciliation.is_empty():
		var pending := 0
		for item in state.pending_reconciliation:
			if str(item.get("status", "")) == "chờ đối soát bổ sung":
				pending += 1
		box.add_child(UiKit.wrap("Chờ đối soát bổ sung: %d nghĩa vụ. Hoàn mở khóa chương tách khỏi thưởng vi phạm." % pending, 9, UiKit.WARN_INK))


func _build_invites() -> void:
	var box := _card("Mã mời sandbox", "Mã cá nhân 6 ký tự, liên kết tối đa một lần. Tỷ lệ khi mở khóa: 90% tác giả/dịch giả, 1% người mời, 9% nền tảng.")
	var current := state.account()
	box.add_child(UiKit.wrap("Mã của tài khoản này: %s · đã liên kết: %s" % [str(current.get("invite_code", "")), "Có" if not str(current.get("invited_by", "")).is_empty() else "Chưa"], 10, UiKit.INK_2))
	invite_field = _line(box, "Liên kết mã mời", "Nhập mã 6 ký tự")
	_add_button(box, "Liên kết một lần", func() -> void: _finish(state.invite_link(invite_field.text)), false)


func _build_journal_and_notices() -> void:
	var box := _card("Lịch sử biến động INK", "Sổ cái kép của sandbox; tất cả dòng giao dịch phải cân bằng và có dấu thời gian thực/mô phỏng.")
	var shown := 0
	for transaction in state.visible_journal():
		var relevant := false
		var own_in := 0.0
		var own_out := 0.0
		var own_buckets: Array[String] = []
		for entry in transaction.get("entries", []):
			if str(entry.get("account_id", "")) == state.current_account_id:
				relevant = true
				var change := float(entry.get("amount", 0.0))
				if change > 0.0:
					own_in += change
					own_buckets.append("%s +%s" % [str(entry.get("bucket", "")), MobileUi.pi_text(change)])
				elif change < 0.0:
					own_out += -change
					own_buckets.append("%s −%s" % [str(entry.get("bucket", "")), MobileUi.pi_text(-change)])
		if not relevant: continue
		shown += 1
		var direction := "TRANSFER" if own_in > 0.0 and own_out > 0.0 else ("IN" if own_in > 0.0 else "OUT")
		var amount := maxf(own_in, own_out)
		box.add_child(UiKit.wrap("%s · %s · %s %s INK · %s · %s · %s" % [str(transaction.get("id", "")), direction,
			MobileUi.pi_text(amount), str(transaction.get("label", "")), " / ".join(PackedStringArray(own_buckets)), state.time_label(int(transaction.get("simulation_at", 0))),
			"Cân bằng" if bool(transaction.get("balanced", false)) else "LỖI CÂN BẰNG"], 8, UiKit.INK_2))
		if shown >= 20: break
	if shown == 0:
		box.add_child(UiKit.wrap("Lịch sử đang trống · 0 giao dịch.", 9, UiKit.MUTED))
	var system_box := _card("Ví hệ thống sandbox", "Vốn mô phỏng, phí nền tảng và quỹ vi phạm là các ngăn hệ thống; nguồn ban đầu không xuất hiện như giao dịch kinh doanh.")
	for bucket in ["simulation_capital", "platform_revenue", "penalty_fund", "unallocated"]:
		system_box.add_child(UiKit.wrap("%s · %s INK" % [_system_bucket_label(bucket), MobileUi.pi_text(float(state.system_balances.get(bucket, 0.0)))], 9, UiKit.INK_2))
	var system_rows := 0
	for transaction in state.visible_journal():
		var changes: Array[String] = []
		for entry in transaction.get("entries", []):
			if str(entry.get("account_id", "")) != "SYS": continue
			var delta := float(entry.get("amount", 0.0))
			changes.append("%s %s%s" % [_system_bucket_label(str(entry.get("bucket", ""))), "+" if delta > 0.0 else "−", MobileUi.pi_text(absf(delta))])
		if changes.is_empty(): continue
		system_rows += 1
		system_box.add_child(UiKit.wrap("%s · %s · %s INK · %s" % [str(transaction.get("id", "")), str(transaction.get("label", "")), " / ".join(PackedStringArray(changes)), state.time_label(int(transaction.get("simulation_at", 0)))], 8, UiKit.MUTED))
		if system_rows >= 20: break
	if system_rows == 0: system_box.add_child(UiKit.wrap("Sổ cái hệ thống đang trống · 0 giao dịch.", 9, UiKit.MUTED))
	var notices := state.notifications_visible()
	var notice_box := _card("Thông báo tài khoản", "Thông báo chỉ nằm trong sandbox và lọc theo user_id đang chọn.")
	if notices.is_empty():
		notice_box.add_child(UiKit.wrap("Chưa có thông báo.", 9, UiKit.MUTED))
	else:
		for notice in notices.slice(0, 8):
			notice_box.add_child(UiKit.wrap("%s · %s" % [state.time_label(int(notice.get("simulation_at", 0))), str(notice.get("text", ""))], 9, UiKit.INK_2))


func _card(title: String, subtitle: String = "") -> VBoxContainer:
	var panel := UiKit.panel(UiKit.SURFACE, 15, UiKit.LINE, 1, Vector4(12, 11, 12, 11))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 0)
	content_column.add_child(panel)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.custom_minimum_size = Vector2(0, 0)
	box.add_theme_constant_override("separation", 7)
	panel.add_child(box)
	box.add_child(UiKit.wrap(title, 15, UiKit.INK, true))
	if not subtitle.is_empty(): box.add_child(UiKit.wrap(subtitle, 9, UiKit.MUTED))
	return box


func _metric(label_text: String, value_text: String) -> Control:
	var panel := UiKit.panel(UiKit.PAPER, 10, UiKit.LINE, 1, Vector4(9, 7, 9, 7))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)
	box.add_child(UiKit.wrap(label_text, 8, UiKit.MUTED))
	box.add_child(UiKit.wrap(value_text, 11, UiKit.INK, true))
	return panel


func _selector(parent: VBoxContainer, caption: String, rows: Array, selected_id: String) -> OptionButton:
	parent.add_child(UiKit.wrap(caption, 9, UiKit.INK_2))
	var option := OptionButton.new()
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option.custom_minimum_size = Vector2(0, 38)
	option.size_flags_stretch_ratio = 1.0
	# Mục dài (tên tài khoản, ngôn ngữ đích, nhãn trạng thái) chỉ được cắt bằng
	# dấu ba chấm, không được kéo cột nội dung rộng hơn khung 390px.
	option.fit_to_longest_item = false
	option.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var selected_index := -1
	for row in rows:
		option.add_item(str(row.get("label", row.get("id", ""))))
		var index := option.item_count - 1
		option.set_item_metadata(index, row.get("id", ""))
		if str(row.get("id", "")) == selected_id: selected_index = index
	if option.item_count == 0:
		option.add_item("—")
		option.set_item_metadata(0, "")
	if selected_index >= 0: option.select(selected_index)
	else: option.select(0)
	parent.add_child(option)
	return option


func _language_selector(parent: VBoxContainer, caption: String, selected_code: String) -> OptionButton:
	var rows: Array = []
	for code in SimulationStateScript.REQUIRED_LANGUAGES:
		rows.append({"id": str(code), "label": "%s · %s" % [str(code).to_upper(), _language_name(str(code))]})
	return _selector(parent, caption, rows, selected_code.to_lower())


func _language_name(code: String) -> String:
	var row: Dictionary = WorldLanguages.find(code)
	return str(row.get("native", code))


func _eligible_translation_targets(story: Dictionary) -> Array:
	var rows: Array = []
	if story.is_empty() or not state.accounts.has(state.current_account_id): return rows
	var actor: Dictionary = state.accounts[state.current_account_id]
	var source := str(story.get("original_language", "")).strip_edges().to_lower()
	var native: Dictionary = actor.get("native_status", {})
	var pairs: Array = actor.get("translator_pairs", [])
	if str(actor.get("primary_role", "")) != "translator": return rows
	for language in SimulationStateScript.REQUIRED_LANGUAGES:
		var target := str(language).to_lower()
		if target == source or str(native.get(target, "")) != "ACTIVE": continue
		if "%s->%s" % [source, target] not in pairs: continue
		rows.append({"id": target, "label": "%s · %s" % [target.to_upper(), _language_name(target)]})
	return rows


func _line(parent: VBoxContainer, caption: String, hint: String) -> LineEdit:
	parent.add_child(UiKit.wrap(caption, 9, UiKit.INK_2))
	var field := LineEdit.new()
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.custom_minimum_size = Vector2(0, 38)
	field.placeholder_text = AppLanguage.t(hint)
	field.add_theme_font_override("font", UiKit.ui_font())
	field.add_theme_font_size_override("font_size", UiKit.readable_font_size(11))
	parent.add_child(field)
	return field


func _textarea(parent: VBoxContainer, caption: String, hint: String, height: float) -> TextEdit:
	parent.add_child(UiKit.wrap(caption, 9, UiKit.INK_2))
	var field := TextEdit.new()
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.custom_minimum_size = Vector2(0, height)
	field.placeholder_text = AppLanguage.t(hint)
	field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	field.add_theme_font_override("font", UiKit.ui_font())
	field.add_theme_font_size_override("font_size", UiKit.readable_font_size(10))
	parent.add_child(field)
	return field


func _spin(parent: VBoxContainer, caption: String, minimum: float, maximum: float, initial: float) -> SpinBox:
	parent.add_child(UiKit.wrap(caption, 9, UiKit.INK_2))
	var spin := SpinBox.new()
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spin.custom_minimum_size = Vector2(0, 36)
	spin.min_value = minimum
	spin.max_value = maximum
	spin.step = 1
	spin.value = initial
	spin.rounded = true
	parent.add_child(spin)
	return spin


func _add_button(parent: Control, title: String, callback: Callable, primary: bool) -> Button:
	var button := UiKit.button(title, primary, 10)
	# Trong hàng tự gập, nút giữ bề rộng tự nhiên để nhãn ngắn như "+30 ngày"
	# không bị chia đôi chỗ và xuống dòng; nút dọc vẫn kéo đầy cột.
	if parent is HFlowContainer:
		# Godot tính chiều cao tối thiểu của nút tự gập theo bề rộng 0, nên
		# tắt tự gập để nút không phình cao; hàng HFlow tự đẩy nút dài xuống dòng.
		button.autowrap_mode = TextServer.AUTOWRAP_OFF
		button.custom_minimum_size = Vector2(0, 38)
	else:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(0, 42)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _selected_story() -> Dictionary:
	return _story_by_id(_selected_work_id())


func _selected_work_id() -> String:
	if work_choice == null or work_choice.item_count == 0: return ""
	return str(work_choice.get_item_metadata(work_choice.selected))


func _selected_chapter_index() -> int:
	if chapter_choice == null or chapter_choice.item_count == 0: return 1
	return maxi(1, int(chapter_choice.get_item_metadata(chapter_choice.selected)))


func _selected_translation_id() -> String:
	if translation_choice == null or translation_choice.item_count == 0: return ""
	return str(translation_choice.get_item_metadata(translation_choice.selected))


func _selected_report_id() -> String:
	if report_choice == null or report_choice.item_count == 0: return ""
	return str(report_choice.get_item_metadata(report_choice.selected))


func _selected_verdict() -> String:
	if verdict_choice == null or verdict_choice.item_count == 0: return "CLEAN"
	return str(verdict_choice.get_item_metadata(verdict_choice.selected))


func _story_by_id(id: String) -> Dictionary:
	for story in state.stories:
		if str(story.get("id", "")) == id: return story
	return {}


func _chapter_by_index(story: Dictionary, chapter_index: int) -> Dictionary:
	for chapter in story.get("chapters", []):
		if int(chapter.get("index", 0)) == chapter_index: return chapter
	return {}


func _report_stage_label(stage: String) -> String:
	match stage:
		"collect": return "Đang gom tố cáo"
		"moderation": return "Đang kiểm duyệt"
		"appeal": return "Chờ tác giả khiếu nại"
		"appeal_review": return "Đang đánh giá lại"
		"appeal_review_pending": return "Chờ phiếu đánh giá lại"
		"pending_reconciliation": return "Chờ đối soát bổ sung"
		"closed_clean": return "Đã kết luận không vi phạm"
		"closed_violation": return "Đã kết luận vi phạm"
		"dismissed": return "Đã đóng"
		_: return stage


func _case_deadline(report: Dictionary) -> int:
	match str(report.get("stage", "")):
		"collect": return int(report.get("collect_deadline", 0))
		"moderation": return int(report.get("deadline", 0))
		"appeal": return int(report.get("appeal_deadline", 0))
		"appeal_review": return int(report.get("review_deadline", 0))
		_: return 0


func _escrow_status_label(status: String) -> String:
	match status:
		"locked": return "Đang khóa"
		"refunded": return "Đã hoàn"
		"forfeited": return "Đã thu"
		_: return status


func _system_bucket_label(bucket: String) -> String:
	match bucket:
		"simulation_capital": return "Vốn mô phỏng"
		"platform_revenue": return "Phí nền tảng"
		"penalty_fund": return "Quỹ vi phạm"
		"unallocated": return "Chưa phân bổ"
		_: return bucket


func _certificate_summary(account_row: Dictionary) -> String:
	var parts: Array[String] = []
	var native_status: Dictionary = account_row.get("native_status", {})
	for language in SimulationStateScript.REQUIRED_LANGUAGES:
		var code := str(language).to_lower()
		if str(native_status.get(code, "")) == "ACTIVE":
			parts.append("NATIVE %s ACTIVE" % code.to_upper())
	var primary_role := str(account_row.get("primary_role", ""))
	if primary_role == "translator":
		for pair in account_row.get("translator_pairs", []):
			parts.append("TRANSLATOR %s" % str(pair))
	elif primary_role == "moderator":
		for language in account_row.get("moderator_languages", []):
			parts.append("MODERATOR %s" % str(language).to_upper())
	elif primary_role == "reviewer":
		for language in account_row.get("reviewer_languages", []):
			parts.append("REVIEWER %s" % str(language).to_upper())
	return " · ".join(PackedStringArray(parts)) if not parts.is_empty() else "Chưa có chứng chỉ ACTIVE"


func _finish(result: Dictionary) -> void:
	var message := str(result.get("message", "Hoàn tất."))
	if message.is_empty(): message = "Hoàn tất." if bool(result.get("ok", false)) else "Không thể hoàn tất thao tác."
	app.toast(AppLanguage.t(message))
	if bool(result.get("ok", false)):
		app.show_simulation_lab()


func _run_self_check() -> void:
	var result := state.self_check()
	var message := "Sandbox OK · %d tài khoản · %d ngôn ngữ · %d giao dịch" % [int(result.get("account_count", 0)), int(result.get("languages", 0)), int(result.get("journal_entries", 0))]
	if not bool(result.get("ok", false)):
		message = "Sandbox có lỗi: " + "; ".join(PackedStringArray(result.get("errors", [])))
	app.toast(AppLanguage.t(message))


func _confirm_reset() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = AppLanguage.t("Reset Simulation")
	dialog.dialog_text = AppLanguage.t("Xóa toàn bộ trạng thái sandbox và tạo lại 61 tài khoản với 2,000 INK mỗi tài khoản? Không chạy nghiệp vụ nào.")
	dialog.confirmed.connect(func() -> void:
		state.reset_simulation()
		app.simulation_selected_work = ""
		app.simulation_selected_chapter = 1
		app.simulation_selected_translation = ""
		app.simulation_selected_report = ""
		app.show_simulation_lab()
	)
	add_child(dialog)
	dialog.popup_centered()


func box_gap(parent: Control) -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 3)
	parent.add_child(gap)
