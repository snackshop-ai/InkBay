class_name AuthorProfileSheet
extends RefCounted

## Hồ sơ tác giả mở nhanh từ màn Chi tiết truyện: tiểu sử ngắn, huy hiệu
## tác giả, trạng thái theo dõi và các tác phẩm khác trên InkBay.
## Theo dõi chỉ đổi trạng thái nhận cập nhật, không phát sinh INK thưởng.

const FOLLOW_TOOLTIP := "Theo dõi chỉ để nhận cập nhật; không phát sinh INK thưởng."


static func open(app: Control, author_name: String, current_story_id: String = "", on_follow_change: Callable = Callable()) -> void:
	if app == null or author_name.is_empty():
		return
	var store: Variant = app.store
	var profile: Dictionary = store.author_profile(author_name)
	var sheet: Dictionary = app.open_sheet("Hồ sơ tác giả", 640.0)
	var box: VBoxContainer = sheet["box"]
	var footer: VBoxContainer = sheet["footer"]

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.add_child(MobileUi.avatar(author_name, _profile_color(profile), 56, 20))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 4)
	head.add_child(info)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	name_row.add_child(UiKit.label(author_name, 17, UiKit.INK, true))
	if bool(profile.get("verified", false)):
		name_row.add_child(MobileUi.verified_badge("TÁC GIẢ XÁC THỰC", 6))
	info.add_child(name_row)
	var follow_state := {"followers": int(profile.get("followers", 0)), "new": int(profile.get("new_followers", 0))}
	var followers_label := UiKit.label("", 8, UiKit.MUTED)
	var followers_text := func() -> String:
		return "%s người theo dõi · %s mới tuần này" % [MobileUi.followers(int(follow_state["followers"])), MobileUi.followers(int(follow_state["new"]))]
	followers_label.text = followers_text.call()
	info.add_child(followers_label)
	var handle := str(profile.get("handle", ""))
	info.add_child(UiKit.label(handle if not handle.is_empty() else "Tác giả trên InkBay", 8, UiKit.MUTED))
	box.add_child(head)

	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 5)
	chips.add_theme_constant_override("v_separation", 5)
	chips.add_child(UiKit.badge("%d tác phẩm" % int(profile.get("stories", 0)), UiKit.INK_2, UiKit.PAPER_DEEP))
	chips.add_child(UiKit.badge("%s lượt đọc" % UiKit.money(int(profile.get("reads", 0))), UiKit.OK, UiKit.OK_SOFT))
	chips.add_child(UiKit.badge("100 INK = 1 Pi", UiKit.GOLD, UiKit.WARN_BG))
	box.add_child(chips)

	var bio_card := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(12, 10, 12, 10))
	var bio_box := VBoxContainer.new()
	bio_box.add_theme_constant_override("separation", 4)
	bio_card.add_child(bio_box)
	bio_box.add_child(UiKit.tracked("TIỂU SỬ", 7, UiKit.MUTED, 1))
	bio_box.add_child(UiKit.wrap(str(profile.get("bio", "Tác giả trên InkBay.")), 10, UiKit.INK_2))
	box.add_child(bio_card)

	var follow := follow_button(store, author_name, func(following: bool) -> void:
		follow_state["followers"] = maxi(0, int(follow_state["followers"]) + (1 if following else -1))
		followers_label.text = followers_text.call()
		if on_follow_change.is_valid():
			on_follow_change.call(following)
	)
	follow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	follow.custom_minimum_size = Vector2(0, 38)
	box.add_child(follow)
	box.add_child(UiKit.wrap(FOLLOW_TOOLTIP, 8, UiKit.MUTED))

	box.add_child(UiKit.vline(1, UiKit.LINE))
	box.add_child(UiKit.label("Tác phẩm khác trên INKBAY", 13, UiKit.INK, true))
	var stories: Array = store.stories_by_author(author_name)
	var shown := 0
	for raw in stories:
		var item: Dictionary = raw
		if str(item.get("id", "")) == current_story_id:
			continue
		shown += 1
		box.add_child(_story_row(app, item))
	if shown == 0:
		box.add_child(UiKit.wrap("Chưa có tác phẩm khác ngoài truyện đang xem.", 9, UiKit.MUTED))

	var close := UiKit.ghost_button("Đóng", 10)
	close.pressed.connect(func() -> void: app._close_sheets())
	footer.add_child(close)


static func follow_button(store: Variant, author_name: String, on_change: Callable = Callable()) -> Button:
	var button := UiKit.button("", false, 8)
	button.custom_minimum_size = Vector2(88, 30)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.tooltip_text = FOLLOW_TOOLTIP
	style_follow_button(button, store.is_following(author_name))
	button.pressed.connect(func() -> void:
		var following: bool = store.toggle_follow(author_name)
		style_follow_button(button, following)
		if on_change.is_valid():
			on_change.call(following)
	)
	return button


static func style_follow_button(button: Button, following: bool) -> void:
	if button == null:
		return
	button.text = AppLanguage.t("Đang theo dõi") if following else AppLanguage.t("Theo dõi")
	var fg: Color = UiKit.MUTED if following else UiKit.GOLD
	button.add_theme_color_override("font_color", fg)
	button.add_theme_color_override("font_hover_color", UiKit.INK if following else UiKit.GOLD_BRIGHT)
	button.add_theme_color_override("font_pressed_color", fg)
	var idle_bg: Color = UiKit.PAPER_DEEP if following else Color(0, 0, 0, 0)
	var hover_bg: Color = UiKit.PAPER_DEEP if following else UiKit.WARN_BG
	var border: Color = UiKit.LINE_STRONG if following else UiKit.GOLD
	var pad := Vector4(10, 5, 10, 5)
	button.add_theme_stylebox_override("normal", UiKit.box(idle_bg, 999, border, 1, pad))
	button.add_theme_stylebox_override("hover", UiKit.box(hover_bg, 999, border, 1, pad))
	button.add_theme_stylebox_override("pressed", UiKit.box(UiKit.PAPER_DEEP, 999, UiKit.LINE_STRONG, 1, pad))
	button.add_theme_stylebox_override("focus", UiKit.box(Color(0, 0, 0, 0), 999))


static func _story_row(app: Control, item: Dictionary) -> Control:
	var card := UiKit.panel(UiKit.SURFACE, 12, UiKit.LINE, 1, Vector4(9, 8, 9, 8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var cover := MobileUi.cover(item, 36, 54, 12, 7, false)
	cover.custom_minimum_size = Vector2(36, 54)
	row.add_child(cover)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 2)
	var title := UiKit.label(str(item.get("title", "Tác phẩm")), 10, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(title)
	info.add_child(UiKit.label("%s · %s · %d chương" % [
		"Truyện tranh" if str(item.get("format", "NOVEL")) == "COMIC" else "Truyện chữ",
		str(item.get("genre", "Truyện chữ")),
		app.store.chapters_of(str(item.get("id", ""))).size()
	], 8, UiKit.MUTED))
	info.add_child(UiKit.label("%s lượt đọc · %.1f ★" % [UiKit.money(int(item.get("reads", 0))), float(item.get("rating", 0.0))], 8, UiKit.GOLD))
	row.add_child(info)
	var slug := str(item.get("slug", ""))
	MobileUi.press(card, func() -> void:
		app._close_sheets()
		app.show_story(slug)
	)
	return card


static func _profile_color(profile: Dictionary) -> Color:
	return Color.from_string(str(profile.get("color", "#3f5a52")), UiKit.ACCENT)
