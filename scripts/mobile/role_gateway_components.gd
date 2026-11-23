extends RefCounted

# Khối "Khu vực sáng tác & dịch thuật" của màn Ví.
# Mỗi thẻ mở bảng mô tả Nguyên tắc / Chức năng / Phúc lợi của vai trò;
# chỉ sau khi bấm "Đã rõ" mới điều hướng sang màn hình chức năng tương ứng.

const AssessmentTypes = preload("res://scripts/assessment_types.gd")
const ModeratorCertTypes = preload("res://scripts/moderator_cert_types.gd")

const ROLE_ORDER := ["author", "translator", "moderator", "reviewer"]


static func section(app: Control) -> Control:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 8)
	section.add_child(_section_head())
	for role_key in ROLE_ORDER:
		section.add_child(_card(app, _role_data(app, str(role_key))))
	return section


static func _section_head() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(UiKit.label("Khu vực sáng tác & dịch thuật", 15, UiKit.INK, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)
	return row


static func _card(app: Control, data: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var tone: Color = data.get("tone", UiKit.ACCENT)
	var title_label := UiKit.label(str(data.get("title", "")), 13, tone, true)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_label)
	head.add_child(UiKit.badge(str(data.get("badge", "")), data.get("badge_color", UiKit.MUTED), data.get("badge_bg", UiKit.PAPER_DEEP)))
	box.add_child(head)
	box.add_child(UiKit.wrap(str(data.get("description", "")), 8, UiKit.INK_2))
	box.add_child(UiKit.wrap(str(data.get("detail", "")), 8, UiKit.MUTED))
	var view := UiKit.button("Xem", false, 9)
	view.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var role_key := str(data.get("key", ""))
	view.pressed.connect(func() -> void: open_role_sheet(app, role_key))
	box.add_child(view)
	return card


static func open_role_sheet(app: Control, role_key: String) -> void:
	var data := _role_data(app, role_key)
	var sheet: Dictionary = app.open_sheet(str(data.get("title", "")), 660.0)
	var box: VBoxContainer = sheet["box"]
	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 6)
	status_row.add_child(UiKit.badge(str(data.get("badge", "")), data.get("badge_color", UiKit.MUTED), data.get("badge_bg", UiKit.PAPER_DEEP)))
	box.add_child(status_row)
	box.add_child(UiKit.wrap(str(data.get("tagline", "")), 10, UiKit.INK_2))
	_block(box, "Nguyên tắc", data.get("principles", []))
	_block(box, "Chức năng", data.get("functions", []))
	_block(box, "Phúc lợi", data.get("benefits", []))
	box.add_child(UiKit.wrap("Bấm Đã rõ để vào màn hình chức năng của vai trò này.", 8, UiKit.MUTED))
	var footer: VBoxContainer = sheet["footer"]
	var ack := UiKit.button("Đã rõ", true, 11)
	ack.custom_minimum_size = Vector2(0, 44)
	ack.pressed.connect(func() -> void:
		app._close_sheets()
		_route(app, role_key)
	)
	footer.add_child(ack)


static func _block(box: VBoxContainer, title_text: String, rows: Array) -> void:
	box.add_child(UiKit.tracked(title_text.to_upper(), 8, UiKit.ACCENT, 1))
	for row in rows:
		box.add_child(UiKit.wrap("• " + str(row), 9, UiKit.INK_2))


static func _route(app: Control, role_key: String) -> void:
	match role_key:
		"author":
			if str(app.store.account_role()) != "author":
				app.apply_account_role("author")
			app.show_studio()
		"translator":
			var cert = app.translator_cert
			if cert == null or cert.active_pairs().is_empty():
				if str(app.store.account_role()) != "translator":
					app.apply_account_role("translator")
				app.open_translator_cert()
			else:
				# Tác giả đã có chứng chỉ ACTIVE vào thẳng Trung tâm Dịch giả,
				# giữ nguyên huy hiệu Tác giả thay vì đổi vai.
				app.open_translator_center("overview")
		"moderator":
			if app.language_assessment.tier() <= 0:
				app.open_language_assessment()
			else:
				app.open_moderator_cert()
		"reviewer":
			if app.language_assessment.tier() <= 0:
				app.open_language_assessment()
			else:
				app.open_review_center()


static func _role_data(app: Control, role_key: String) -> Dictionary:
	match role_key:
		"author":
			var stories: Array = app.store.stories_by_author(str(app.store.creator_author))
			var pending: int = app.store.translator_pending_count()
			var escrow := float(app.wallet_state.story_escrow_locked_leaf)
			var open_now: bool = str(app.store.account_role()) == "author"
			return {
				"key": "author",
				"title": "Author Studio",
				"tone": UiKit.PINE,
				"badge": "ĐANG MỞ" if open_now else "CẦN VAI TÁC GIẢ",
				"badge_color": UiKit.OK if open_now else UiKit.MUTED,
				"badge_bg": UiKit.OK_SOFT if open_now else UiKit.PAPER_DEEP,
				"description": "Quản lý tác phẩm, ứng viên và phiên đánh giá 3 ngày.",
				"detail": "Ký quỹ 90 ngày %s INK · %d tác phẩm · %d hồ sơ cần xử lý" % [UiKit.token(escrow), stories.size(), pending],
				"tagline": "Sáng tác là nơi bạn đăng truyện, chốt giá mở khóa từng chương và điều phối dịch giả.",
				"principles": [
					"Mỗi tác phẩm ký quỹ 1.000 INK trong 90 ngày; sạch vi phạm hoàn đủ, vi phạm thì tịch thu.",
					"Chỉ đăng nội dung bạn sở hữu hoặc có quyền phân phối; đăng lại nội dung Web2 phải xác thực chính chủ Web2–Web3.",
					"INK là đơn vị duy nhất; doanh thu chỉ đến từ lượt mở khóa thật, không in thêm."
				],
				"functions": [
					"Sáng tác: đăng truyện mới, đăng chương, sửa tiêu đề, tóm tắt và giá mở khóa.",
					"Tuyển dịch giả: đăng bài test thử thách và xem hồ sơ ứng viên.",
					"Phiên đánh giá 3 ngày: đọc góp ý của người đánh giá bản ngữ trước khi chốt hợp đồng."
				],
				"benefits": [
					"Nhận 90% INK mở khóa chương bản gốc, nền tảng 10%.",
					"Tự chốt tỷ lệ chia bản dịch khi tuyển (ví dụ 60% tác giả / 30% dịch giả, nền tảng 10%).",
					"Hoàn đủ 1.000 INK ký quỹ khi hết 90 ngày mà không vi phạm."
				]
			}
		"translator":
			var projects: Array = app.store.translator_projects()
			var cert = app.translator_cert
			var pairs: int = cert.active_pairs().size() if cert != null else 0
			var tier_text := "Chưa đăng ký" if str(app.store.translator_tier()) == "none" else str(app.store.translator_tier_name())
			var badge := "CHƯA CÓ CHỨNG CHỈ"
			if pairs > 0:
				badge = "ĐÃ CẤP %d CẶP" % pairs
			elif str(app.store.account_role()) == "translator":
				badge = "ĐANG MỞ"
			return {
				"key": "translator",
				"title": "Trung tâm Dịch giả",
				"tone": UiKit.ACCENT,
				"badge": badge,
				"badge_color": UiKit.OK if (pairs > 0 or str(app.store.account_role()) == "translator") else UiKit.MUTED,
				"badge_bg": UiKit.OK_SOFT if pairs > 0 else UiKit.PAPER_DEEP,
				"description": "Theo dõi hồ sơ, tiến độ dịch và khoản cọc.",
				"detail": "%s · %d cặp đạt · %d bản dịch chạy · cọc 200 INK" % [tier_text, pairs, projects.size()],
				"tagline": "Dịch giả cần chứng chỉ theo từng cặp ngôn ngữ trước khi ứng tuyển vào truyện của tác giả.",
				"principles": [
					"Thi chứng chỉ theo từng cặp ngôn ngữ (Trung / Anh / Nhật → Việt); đạt từ 80/100 và không dính điểm liệt.",
					"Trượt thì chờ 72 giờ mới được thi lại; thi miễn phí và không có INK thưởng.",
					"Không dịch máy thô cứng, không cắt xén; bản dịch bị tố cáo có thể mất quyền ứng tuyển."
				],
				"functions": [
					"Trung tâm Dịch giả: ứng tuyển bài test thử thách của tác giả.",
					"Nộp bản dịch theo chương, theo dõi tiến độ và khoản cọc ứng tuyển.",
					"Huy hiệu Dịch giả chỉ bật khi có chứng chỉ ACTIVE đúng cặp ngôn ngữ."
				],
				"benefits": [
					"Nhận phần INK mở khóa chương bản dịch theo tỷ lệ tác giả chốt (ví dụ 30% khi chia 60/30).",
					"Doanh thu bản dịch khóa 90 ngày để rà soát chất lượng.",
					"Tip trực tiếp từ độc giả vào ví dùng ngay."
				]
			}
		"moderator":
			var cert: ModeratorCertState = app.moderator_cert
			var lang_tier: int = app.language_assessment.tier()
			var has_cert: bool = cert != null and cert.has_active_cert()
			var badge := "CHƯA CÓ CHỨNG CHỈ"
			var badge_color: Color = UiKit.MUTED
			var badge_bg: Color = UiKit.PAPER_DEEP
			if has_cert:
				badge = ModeratorCertTypes.tier_short(cert.tier())
				badge_color = UiKit.OK
				badge_bg = UiKit.OK_SOFT
			elif cert != null and cert.status() == ModeratorCertTypes.STATUS_SUSPENDED:
				badge = "TẠM ĐÌNH CHỈ"
				badge_color = UiKit.ACCENT
				badge_bg = UiKit.ACCENT_SOFT
			return {
				"key": "moderator",
				"title": "Người kiểm duyệt",
				"tone": UiKit.GOLD,
				"badge": badge,
				"badge_color": badge_color,
				"badge_bg": badge_bg,
				"description": "Xử lý tố cáo, phễu 48 giờ và xét khiếu nại theo ngôn ngữ.",
				"detail": "Ngôn ngữ bản địa: %s · Chứng chỉ kiểm duyệt: %s · thi trượt khóa 72 giờ" % [AssessmentTypes.tier_short(lang_tier), ModeratorCertTypes.tier_short(cert.tier()) if has_cert else "chưa có"],
				"tagline": "Kiểm duyệt viên giữ cho kết luận công bằng: chỉ độc giả thuần tuý, đúng ngôn ngữ và không thiên vị.",
				"principles": [
					"Chỉ độc giả thuần tuý: đang mang huy hiệu Tác giả hoặc Dịch giả thì không được kiểm duyệt.",
					"Phải có chứng chỉ ngôn ngữ bản địa trước, rồi mới thi chứng chỉ kiểm duyệt.",
					"Bài thi 45% quy chuẩn và lỗi bản dịch / 30% phễu tố cáo / 25% đạo đức; đạt từ 80/100 và đúng 100% câu bắt buộc.",
					"Không bỏ phiếu cho vụ mình tố cáo; mọi phiếu hiển thị bằng mã ẩn danh."
				],
				"functions": [
					"Trung tâm Tố cáo: phễu 48 giờ, cần tối thiểu 10 phiếu, ngưỡng đồng thuận từ 90% ở Cấp 1.",
					"Xét khiếu nại cọc 200 INK ở Cấp 2–3, hoặc 50% Cấp 1 ngẫu nhiên.",
					"Nhận ca đúng ngôn ngữ bản địa đã đạt và đúng thể loại truyện."
				],
				"benefits": [
					"Chia 80% quỹ 1.100 INK theo trọng số Cấp 1 / 2 / 3 (1.0x / 1.25x / 1.5x) và hoàn cọc kiểm duyệt.",
					"Không phát INK thưởng khi thi đỗ; thu nhập chỉ đến từ vụ việc thật.",
					"Thi trượt khóa thi lại 72 giờ; bị đình chỉ khi vi phạm quy tắc kiểm duyệt."
				]
			}
		_:
			var lang_tier: int = app.language_assessment.tier()
			var status: Dictionary = app.store.translator_reviewer_status()
			var trust := int(status.get("trust_score", 0))
			var trust_min := int(status.get("trust_min", 80))
			var ready := lang_tier > 0
			return {
				"key": "reviewer",
				"title": "Người đánh giá",
				"tone": UiKit.OK,
				"badge": "ĐÃ CÓ CHỨNG CHỈ NGÔN NGỮ" if ready else "CẦN CHỨNG CHỈ NGÔN NGỮ",
				"badge_color": UiKit.OK if ready else UiKit.MUTED,
				"badge_bg": UiKit.OK_SOFT if ready else UiKit.PAPER_DEEP,
				"description": "Chấm bản dịch đúng ngôn ngữ đã đạt và góp ý độ sát nghĩa.",
				"detail": "Ngôn ngữ bản địa: %s · Trust Score %d/%d · cọc 1 INK mỗi lượt" % [AssessmentTypes.tier_short(lang_tier), trust, trust_min],
				"tagline": "Người đánh giá giúp tác giả biết bản dịch có sát nghĩa, tự nhiên và đúng sắc thái hay không.",
				"principles": [
					"Cần chứng chỉ ngôn ngữ bản địa; chỉ chấm bản dịch đúng ngôn ngữ mình đã đạt.",
					"Cọc 1 INK mỗi lượt đánh giá; phiếu và danh tính người góp ý được ẩn.",
					"Đánh giá theo độ sát nghĩa, tính tự nhiên và sắc thái thể loại, không chấm cảm tính."
				],
				"functions": [
					"Trung tâm Đánh giá: chấm phiên đánh giá 3 ngày của tác giả.",
					"Góp ý bản dịch và xác nhận chất lượng theo từng ngôn ngữ.",
					"Theo dõi Trust Score, số ca đã chấm và lịch sử đánh giá."
				],
				"benefits": [
					"Chia quỹ thù lao đúng 200 INK từ cọc ứng viên được chọn theo kết quả chấm.",
					"Trust Score tăng khi chấm đúng và đúng hạn; ưu tiên nhận ca đúng ngôn ngữ.",
					"Không in thêm INK; thu nhập lấy từ cọc và quỹ phiên thật."
				]
			}
