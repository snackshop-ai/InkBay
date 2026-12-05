extends RefCounted

const ROLE_ORDER := ["author", "translator", "moderator", "reviewer", "ambassador"]


static func section(app: Control) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.add_child(_section_head())
	for role_key in ROLE_ORDER:
		column.add_child(_card(app, _decorate(app, _role_data(app, str(role_key)))))
	return column


static func _section_head() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(UiKit.label("Kiếm INK", 15, UiKit.INK, true))
	return row


static func _card(app: Control, data: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var tone: Color = data.get("tone", UiKit.ACCENT)
	var title_label := UiKit.wrap(str(data.get("title", "")), 13, tone, true)
	title_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title_label)
	head.add_child(UiKit.badge(str(data.get("badge", "")), data.get("badge_color", UiKit.MUTED), data.get("badge_bg", UiKit.PAPER_DEEP)))
	box.add_child(head)
	box.add_child(UiKit.wrap(str(data.get("description", "")), 8, UiKit.INK_2))
	box.add_child(UiKit.wrap(str(data.get("detail", "")), 8, UiKit.MUTED))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	box.add_child(actions)
	var view := UiKit.button("Xem chi tiết", false, 9)
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var role_key := str(data.get("key", ""))
	view.pressed.connect(func() -> void: open_role_sheet(app, role_key))
	actions.add_child(view)
	var center := UiKit.button(_center_title(role_key), true, 9)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.pressed.connect(func() -> void: _route(app, role_key))
	actions.add_child(center)
	return card


static func open_role_sheet(app: Control, role_key: String) -> void:
	var data := _decorate(app, _role_data(app, role_key))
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
	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(UiKit.wrap("Tỷ giá cố định 100 INK = 1 Pi. Mọi khoản cọc, hoàn cọc và doanh thu đều là INK thật đã có; hệ thống không in thêm INK thưởng ảo.", 9, UiKit.INK_2))
	if role_key == "translator" and not _has_active_cert(app):
		box.add_child(_cue("CẦN CHỨNG CHỈ DỊCH GIẢ ACTIVE ĐÚNG NGÔN NGỮ ĐÍCH", UiKit.WARN_INK, UiKit.WARN_BG))
		box.add_child(UiKit.wrap("Bạn cần có Chứng chỉ Dịch giả ACTIVE trước khi vào trung tâm. Khi ứng tuyển, chứng chỉ còn phải khớp ngôn ngữ đích. Dùng nút bên dưới để thi chứng chỉ.", 9, UiKit.MUTED))
	if (role_key == "moderator" or role_key == "reviewer") and _has_role_badge(app):
		box.add_child(_cue("ĐANG CÓ HUY HIỆU TÁC GIẢ / DỊCH GIẢ", UiKit.WARN_INK, UiKit.WARN_BG))
		box.add_child(UiKit.wrap("Rào chắn: chỉ người không mang huy hiệu Tác giả và không mang huy hiệu Dịch giả (!hasAuthorBadge && !hasTranslatorBadge) mới được kiểm duyệt hoặc đánh giá.", 9, UiKit.MUTED))
	if role_key == "reviewer" and not _native_cert_active(app):
		box.add_child(_cue("CẦN CHỨNG CHỈ NGÔN NGỮ BẢN ĐỊA TRƯỚC", UiKit.WARN_INK, UiKit.WARN_BG))
		box.add_child(UiKit.wrap("Chứng chỉ đánh giá chỉ mở sau khi bạn thi đạt Chứng chỉ ngôn ngữ bản địa. Hãy hoàn thành bài thi ngôn ngữ bản địa trước rồi quay lại thi Chứng chỉ đánh giá.", 9, UiKit.MUTED))
	var footer: VBoxContainer = sheet["footer"]
	if role_key == "translator" and not _has_active_cert(app):
		var exam := UiKit.ghost_button("Thi Chứng chỉ Dịch giả", 10)
		exam.custom_minimum_size = Vector2(0, 40)
		exam.pressed.connect(func() -> void:
			app._close_sheets()
			app.open_translator_cert()
		)
		footer.add_child(exam)
	if role_key == "reviewer" and not _native_cert_active(app):
		var native_exam := UiKit.ghost_button("Thi chứng chỉ ngôn ngữ bản địa", 10)
		native_exam.custom_minimum_size = Vector2(0, 40)
		native_exam.pressed.connect(func() -> void:
			app._close_sheets()
			app.open_language_exam("")
		)
		footer.add_child(native_exam)
	var ack := UiKit.button("Đã rõ", true, 11)
	ack.custom_minimum_size = Vector2(0, 44)
	ack.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(ack)


static func _block(box: VBoxContainer, title_text: String, rows: Array) -> void:
	box.add_child(UiKit.tracked(title_text.to_upper(), 8, UiKit.ACCENT, 1))
	for row in rows:
		box.add_child(UiKit.wrap("• " + str(row), 9, UiKit.INK_2))


static func _cue(text: String, fg: Color, bg: Color) -> Control:
	var panel := UiKit.panel(bg, 6, Color(0, 0, 0, 0), 0, Vector4(8, 4, 8, 4))
	panel.add_child(UiKit.wrap(text, 9, fg))
	return panel


static func _has_active_cert(app: Control) -> bool:
	var cert = app.translator_cert
	return cert != null and not cert.active_pairs().is_empty()


static func _has_role_badge(app: Control) -> bool:
	return app.report_center.has_author_badge() or app.report_center.has_translator_badge()


static func _native_cert_active(app: Control) -> bool:
	return not _active_native_languages(app).is_empty()


## Mọi ngôn ngữ bản địa ACTIVE có BẰNG CHỨNG thật, chuẩn hóa lowercase ISO.
# Dữ liệu seed/QA preview không mở cổng vai trò.
static func _active_native_languages(app: Control) -> Array:
	var exam: Variant = app.get("language_exam")
	var out: Array = []
	if exam != null and exam.has_method("active_languages"):
		for code in exam.active_languages():
			var key := WorldLanguages.canonicalize(str(code))
			if key.is_empty() or out.has(key):
				continue
			var status := ""
			if exam.has_method("native_evidence_status"):
				status = str(exam.call("native_evidence_status", key))
			elif exam.has_method("status"):
				status = str(exam.call("status", key))
			if status == "ACTIVE":
				out.append(key)
	out.sort()
	return out


## Chứng chỉ Đánh giá ACTIVE theo từng ngôn ngữ đích; dữ liệu di sản chỉ là
# phương án dự phòng khi phiên chưa có kho chứng chỉ Đánh giá.
## Chỉ đọc chứng chỉ Đánh giá thật của tài khoản hiện tại. Không fallback sang
# dữ liệu reviewer/seed cũ vì như vậy sẽ mở cổng khi chưa có chứng chỉ.
static func _evaluation_languages(app: Control) -> Array:
	var cert: Variant = app.get("evaluation_cert")
	var out: Array = []
	if cert != null and cert.has_method("active_languages"):
		for code in cert.active_languages():
			var key := WorldLanguages.canonicalize(str(code))
			if not key.is_empty() and not out.has(key):
				out.append(key)
	out.sort()
	return out


static func _languages_text(codes: Array) -> String:
	if codes.is_empty():
		return "—"
	var parts: Array = []
	for code in codes:
		parts.append(str(code).to_upper())
	return ", ".join(PackedStringArray(parts))


static func _moderation_text(cert: Variant) -> String:
	if cert == null or not cert.has_method("active_languages"):
		return "—"
	var parts: Array = []
	for code in cert.active_languages():
		var tier_value := int(cert.tier_for(str(code))) if cert.has_method("tier_for") else 0
		parts.append("%s · %s" % [str(code).to_upper(), ModeratorCertTypes.tier_short(tier_value)])
	return "—" if parts.is_empty() else ", ".join(PackedStringArray(parts))


static func _center_title(role_key: String) -> String:
	match role_key:
		"author": return "Trung tâm sáng tác"
		"translator": return "Trung tâm dịch thuật"
		"moderator": return "Trung tâm tố cáo"
		"reviewer": return "Trung tâm đánh giá"
		"ambassador": return "Trung tâm giới thiệu"
	return ""


## Trạng thái vào trung tâm giống thẻ "Trở thành tác giả": chỉ Đang mở / Đang đóng,
# không viết điều kiện chứng chỉ lên thẻ. Điều kiện đọc đúng kho của tài khoản.
static func _decorate(app: Control, data: Dictionary) -> Dictionary:
	var open := _role_open(app, str(data.get("key", "")))
	data["badge"] = AppLanguage.t("ĐANG MỞ") if open else AppLanguage.t("ĐANG ĐÓNG")
	data["badge_color"] = UiKit.OK if open else UiKit.MUTED
	data["badge_bg"] = UiKit.OK_SOFT if open else UiKit.PAPER_DEEP
	return data


## Cùng điều kiện với nút mở trung tâm: mở nghĩa là vào được ngay.
static func _role_open(app: Control, role_key: String) -> bool:
	match role_key:
		"translator":
			return _has_active_cert(app)
		"moderator":
			var cert: Variant = app.moderator_cert
			if cert == null or not cert.has_active_cert():
				return false
			return not _has_role_badge(app)
		"reviewer":
			if not _native_cert_active(app) or _evaluation_languages(app).is_empty():
				return false
			return not _has_role_badge(app)
		_:
			return true


static func _notice(app: Control, message: String, exam_role: String = "") -> void:
	var sheet: Dictionary = app.open_sheet("Điều kiện vào trung tâm", 300.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap(message, 10, UiKit.INK_2))
	var footer: VBoxContainer = sheet["footer"]
	if not exam_role.is_empty():
		var exam := UiKit.button("Thi chứng chỉ ngôn ngữ bản địa" if exam_role == "native" else ("Thi chứng chỉ" if exam_role == "translator" else "Xem chứng chỉ trong Hồ sơ"), true, 10)
		exam.custom_minimum_size = Vector2(0, 40)
		exam.pressed.connect(func() -> void:
			app._close_sheets()
			if exam_role == "native":
				app.open_language_exam("")
			elif exam_role == "translator":
				app.open_translator_cert()
			else:
				app.go_tab("profile")
		)
		footer.add_child(exam)
	var close := UiKit.ghost_button("Đã hiểu", 10)
	close.custom_minimum_size = Vector2(0, 40)
	close.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(close)


static func _route(app: Control, role_key: String) -> void:
	match role_key:
		"author":
			app.studio_section = "dashboard"
			app.show_studio()
		"translator":
			if not _has_active_cert(app):
				_notice(app, "Bạn cần hoàn thành Chứng chỉ Dịch giả và có ít nhất một cặp ngôn ngữ ACTIVE mới có thể vào Trung tâm dịch thuật.", "translator")
				return
			app.studio_section = "localization"
			app.show_studio()
		"moderator":
			if app.moderator_cert == null or not app.moderator_cert.has_active_cert():
				if app.moderator_cert != null and app.moderator_cert.status() == ModeratorCertTypes.STATUS_SUSPENDED:
					_notice(app, "Chứng chỉ Kiểm duyệt đang bị đình chỉ. Bạn cần chờ chứng chỉ được phục hồi mới có thể vào Trung tâm tố cáo.")
				else:
					_notice(app, "Bạn cần hoàn thành Chứng chỉ Kiểm duyệt mới có thể vào Trung tâm tố cáo. Mở Hồ sơ → Chứng chỉ của tôi để xem điều kiện và đăng ký thi.", "moderator")
				return
			if _has_role_badge(app):
				_notice(app, str(app.store.reviewer_conflict_reason()))
				return
			app.open_report_center()
		"reviewer":
			if not _native_cert_active(app):
				_notice(app, "Bạn cần thi đạt Chứng chỉ ngôn ngữ bản địa trước khi thi Chứng chỉ đánh giá. Hãy hoàn thành bài thi ngôn ngữ bản địa rồi quay lại Trung tâm đánh giá.", "native")
				return
			if _evaluation_languages(app).is_empty():
				_notice(app, "Bạn cần hoàn thành Chứng chỉ Đánh giá mới có thể vào Trung tâm đánh giá. Mở Hồ sơ → Chứng chỉ của tôi để xem và hoàn thành điều kiện.", "reviewer")
				return
			if _has_role_badge(app):
				_notice(app, str(app.store.reviewer_conflict_reason()))
				return
			app.open_review_center()
		"ambassador":
			InviteComponents.open_center_sheet(app)


static func _role_data(app: Control, role_key: String) -> Dictionary:
	match role_key:
		"author":
			var stories: Array = app.store.stories_by_author(str(app.store.creator_author))
			var pending: int = app.store.translator_pending_count()
			var escrow := float(app.wallet_state.story_escrow_locked_leaf)
			return {
				"key": "author",
				"title": "Trở thành tác giả",
				"tone": UiKit.PINE,
				"badge": "ĐANG MỞ",
				"badge_color": UiKit.OK,
				"badge_bg": UiKit.OK_SOFT,
				"description": "Quản lý bản dịch cho truyện của mình và điều phối dịch giả.",
				"detail": AppLanguage.tf("Ký quỹ 365 ngày %s INK · %d tác phẩm · %d hồ sơ cần xử lý", [UiKit.token(escrow), stories.size(), pending]),
				"tagline": "Đăng truyện, giữ ký quỹ 1.000 INK / 365 ngày và quản lý bản dịch cho chính tác phẩm của bạn.",
				"principles": [
					"Mỗi tác phẩm ký quỹ 1.000 INK trong 90 ngày; sạch vi phạm hoàn đủ, vi phạm thì tịch thu.",
					"Mỗi ngôn ngữ chỉ chốt tối đa 1 dịch giả cho tác phẩm; duyệt hàng chờ 30 ngày với cọc 200 INK của dịch giả.",
					"Kết quả đánh giá cũ được giữ nguyên khi duyệt; quá 30 ngày chưa chọn thì hệ thống tự động hoàn đủ 200 INK.",
					"Hết hàng chờ phải đăng tin tuyển mới kèm bài test: NOVEL dùng bài test chữ, COMIC cần 10 ảnh đạt chuẩn kích thước ảnh.",
					"INK là đơn vị duy nhất, quy đổi 100 INK = 1 Pi; doanh thu chỉ đến từ lượt mở khóa thật, không in thêm."
				],
				"functions": [
					"Quản lý bản dịch cho truyện của mình: duyệt hàng chờ, chốt dịch giả và theo dõi tiến độ từng ngôn ngữ.",
					"Đăng bài test thử thách NOVEL hoặc 10 ảnh COMIC đạt chuẩn kích thước ảnh khi mở tin tuyển mới.",
					"Xem xét chấm dứt hợp đồng nếu bản dịch bị tố cáo vi phạm dịch máy / sơ sài / lệch nghĩa."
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
			var tier_text := AppLanguage.t("Chưa đăng ký") if str(app.store.translator_tier()) == "none" else str(app.store.translator_tier_name())
			var badge := "CHƯA CÓ CHỨNG CHỈ"
			if pairs > 0:
				badge = AppLanguage.tf("ĐÃ CẤP %d CẶP", [pairs])
			return {
				"key": "translator",
				"title": "Trở thành dịch giả",
				"tone": UiKit.ACCENT,
				"badge": badge,
				"badge_color": UiKit.OK if pairs > 0 else UiKit.MUTED,
				"badge_bg": UiKit.OK_SOFT if pairs > 0 else UiKit.PAPER_DEEP,
				"description": "Xem bảng tin tuyển chung, ứng tuyển và theo dõi tiến độ, doanh thu.",
				"detail": AppLanguage.tf("%s · %d cặp đạt · %d bản dịch chạy · cọc 200 INK", [tier_text, pairs, projects.size()]),
				"tagline": "Cần Chứng chỉ Dịch giả ACTIVE để vào trung tâm và đúng ngôn ngữ đích để ứng tuyển.",
				"principles": [
					"Cần ít nhất một Chứng chỉ Dịch giả ACTIVE để vào trung tâm; chứng chỉ phải khớp ngôn ngữ đích khi ứng tuyển.",
					"Đã có chứng chỉ ACTIVE — kể cả khi đang mang hasAuthorBadge — vẫn đặt cọc 200 INK vào hàng chờ 30 ngày để nhận dịch truyện của tác giả khác.",
					"Cấm tuyệt đối tự dịch truyện của chính mình; hệ thống chặn ở mọi bước ứng tuyển và ký hợp đồng.",
					"Doanh thu bản dịch khóa 90 ngày để rà soát chất lượng; quy đổi 100 INK = 1 Pi, không in thêm INK ảo.",
					"Bản dịch bị tố cáo có quyền Khiếu nại ngay với cọc 100 INK; thắng hoàn đủ 100 INK, thua giữ nguyên không hoàn."
				],
				"functions": [
					"Xem bảng tin tuyển chung của các tác giả và ứng tuyển kèm bài test thử thách.",
					"Đặt cọc 200 INK vào hàng chờ 30 ngày; quá hạn chưa được chọn thì hoàn đủ 200 INK về INK khả dụng.",
					"Nộp bản dịch theo chương, theo dõi tiến độ và doanh thu đang khóa 90 ngày.",
					"Gửi khiếu nại với cọc 100 INK khi bản dịch bị tố cáo."
				],
				"benefits": [
					"Nhận phần INK mở khóa chương bản dịch theo tỷ lệ tác giả chốt (ví dụ 30% khi chia 60/30).",
					"Doanh thu bản dịch khóa 90 ngày để rà soát chất lượng.",
					"Tip trực tiếp từ độc giả vào ví dùng ngay; mọi khoản quy đổi theo 100 INK = 1 Pi."
				]
			}
		"moderator":
			var cert: ModeratorCertState = app.moderator_cert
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
				"title": "Trở thành người kiểm duyệt",
				"tone": UiKit.GOLD,
				"badge": badge,
				"badge_color": badge_color,
				"badge_bg": badge_bg,
				"description": "Xử lý tố cáo, hội đồng mù theo suất 24 giờ và xét khiếu nại đúng ngôn ngữ chứng chỉ.",
				"detail": AppLanguage.tf("Ngôn ngữ bản địa: %s · Chứng chỉ kiểm duyệt: %s · thi trượt khóa 72 giờ", [_languages_text(_active_native_languages(app)), _moderation_text(cert)]),
				"tagline": "Kiểm duyệt viên giữ cho kết luận công bằng: chỉ độc giả thuần tuý, đúng ngôn ngữ và không thiên vị.",
				"principles": [
					"Rào chắn bắt buộc: !hasAuthorBadge && !hasTranslatorBadge — đang mang huy hiệu Tác giả hoặc Dịch giả thì không được kiểm duyệt.",
					"Phải có chứng chỉ ngôn ngữ bản địa trước, rồi mới thi chứng chỉ kiểm duyệt.",
					"Chỉ nhận ca đúng ngôn ngữ bản địa đã đạt và đúng thể loại truyện; phiếu kiểm duyệt ẩn danh.",
					"Bài thi 45% quy chuẩn và lỗi bản dịch / 30% luồng tố cáo / 25% đạo đức; đạt từ 80/100 và đúng 100% câu bắt buộc.",
					"Không bỏ phiếu cho vụ mình tố cáo; mọi phiếu hiển thị bằng mã ẩn danh."
				],
				"functions": [
					"Trung tâm Tố cáo: hội đồng mù 40% Cấp 1 · 30% Cấp 2 · 10% Cấp 3 (floor), suất 24 giờ; kết luận khi 100% suất bỏ phiếu hoặc dự phòng ≥2/3 suất với ≥60% phiếu hợp lệ.",
					"Xét khiếu nại cọc 100 INK ở Cấp 2–3, hoặc 50% Cấp 1 ngẫu nhiên.",
					"Nhận ca đúng ngôn ngữ bản địa đã đạt và đúng thể loại truyện."
				],
				"benefits": [
					"Chia 80% quỹ 1.100 INK theo trọng số Cấp 1 / 2 / 3 (1.0x / 1.25x / 1.5x) và hoàn cọc kiểm duyệt.",
					"Không phát INK thưởng khi thi đỗ; thu nhập chỉ đến từ vụ việc thật.",
					"Thi trượt khóa thi lại 72 giờ; bị đình chỉ khi vi phạm quy tắc kiểm duyệt."
				]
			}
		"ambassador":
			var invite: Variant = app.get("invite")
			var summary: Dictionary = {}
			if invite != null and invite.has_method("summary"):
				summary = invite.call("summary", str(app.get("current_user_id")))
			var invitees := int(summary.get("valid_invitees", 0))
			var code := str(summary.get("personal_code", ""))
			var code_text := code if not code.is_empty() else AppLanguage.t("chưa có")
			return {
				"key": "ambassador",
				"title": "Trở thành đại sứ",
				"tone": UiKit.GOLD,
				"badge": AppLanguage.tf("%d NGƯỜI ĐƯỢC MỜI", [invitees]) if invitees > 0 else "MỜI NGAY",
				"badge_color": UiKit.OK if invitees > 0 else UiKit.ACCENT,
				"badge_bg": UiKit.OK_SOFT if invitees > 0 else UiKit.ACCENT_SOFT,
				"description": "Chia sẻ mã mời và nhận 1% hoa hồng từ lượt mở khóa chương trả phí của người được mời.",
				"detail": AppLanguage.tf("Mã %s · %d người được mời · %s INK khả dụng · %s INK đang rà soát", [code_text, invitees, UiKit.token(float(summary.get("available_ink", 0.0))), UiKit.token(float(summary.get("pending_ink", 0.0)))]),
				"tagline": "Đại sứ chia sẻ mã mời cho độc giả mới; 1% hoa hồng trích từ phí nền tảng và được rà soát 90 ngày.",
				"principles": [
					"Mỗi tài khoản liên kết đúng một mã mời và không thể tự mời chính mình.",
					"1% hoa hồng chỉ tính trên lượt mở khóa chương trả phí bằng INK khả dụng của người được mời, trích từ 10% phí nền tảng.",
					"Hoa hồng rà soát 90 ngày trước khi thành INK khả dụng; tác phẩm vi phạm bị hoàn tiền 100% và hoa hồng tương ứng bị thu hồi.",
					"Không áp dụng cho tip, cọc hay stake; hệ thống không in thêm INK và không có thưởng ảo.",
					"Mã mời dùng trong ứng dụng: người mới nhập mã ở Hồ sơ để liên kết một lần."
				],
				"functions": [
					"Trung tâm giới thiệu: sao chép mã cá nhân và chia sẻ cho người mới.",
					"Theo dõi số người được mời và hoa hồng khả dụng, đang rà soát, đã thu hồi.",
					"Xem lịch sử từng lượt mở khóa tạo hoa hồng."
				],
				"benefits": [
					"Nhận 1% giá mở khóa từ mỗi chương trả phí của người được mời.",
					"Hoa hồng chuyển sang INK khả dụng sau 90 ngày rà soát.",
					"Không giới hạn số người mời; mỗi người chỉ liên kết một mã."
				]
			}
		_:
			var status: Dictionary = app.store.translator_reviewer_status()
			var trust := int(status.get("trust_score", 0))
			var trust_min := int(status.get("trust_min", 80))
			var ready := not _evaluation_languages(app).is_empty()
			return {
				"key": "reviewer",
				"title": "Trở thành người đánh giá",
				"tone": UiKit.OK,
				"badge": "ĐÃ CÓ CHỨNG CHỈ ĐÁNH GIÁ" if ready else "CẦN CHỨNG CHỈ ĐÁNH GIÁ",
				"badge_color": UiKit.OK if ready else UiKit.MUTED,
				"badge_bg": UiKit.OK_SOFT if ready else UiKit.PAPER_DEEP,
				"description": "Chấm bản dịch đúng ngôn ngữ bản địa đã đạt và góp ý độ sát nghĩa.",
				"detail": AppLanguage.tf("Ngôn ngữ bản địa: %s · Trust Score %d/%d · cọc 2 INK mỗi lượt", [_languages_text(_evaluation_languages(app)), trust, trust_min]),
				"tagline": "Người đánh giá giúp tác giả biết bản dịch có sát nghĩa, tự nhiên và đúng sắc thái hay không.",
				"principles": [
					"Rào chắn bắt buộc: !hasAuthorBadge && !hasTranslatorBadge — đang mang huy hiệu Tác giả hoặc Dịch giả thì không được đánh giá.",
					"Cần Chứng chỉ Đánh giá và chứng chỉ ngôn ngữ bản địa; chỉ chấm bản dịch đúng ngôn ngữ mình đã đạt.",
					"Cọc 2 INK mỗi lượt đánh giá; phiếu và danh tính người góp ý được ẩn.",
					"Đánh giá theo độ sát nghĩa, tính tự nhiên và sắc thái thể loại, không chấm cảm tính."
				],
				"functions": [
					"Trung tâm Đánh giá: chấm phiên kiểm duyệt mù 10 ngày của ứng viên.",
					"Góp ý bản dịch và xác nhận chất lượng theo từng ngôn ngữ.",
					"Theo dõi Trust Score, số ca đã chấm và lịch sử đánh giá."
				],
				"benefits": [
					"Chia quỹ phiên (200 INK cọc ứng viên cộng 2 INK mỗi lượt) theo trọng số tầng: Tầng 1 · 1000‰, Tầng 2 · 1500‰.",
					"Trust Score tăng khi chấm đúng và đúng hạn; ưu tiên nhận ca đúng ngôn ngữ.",
					"Không in thêm INK; thu nhập lấy từ cọc và quỹ phiên thật."
				]
			}
