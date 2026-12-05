class_name ExploreStoryCard
extends RefCounted

const TYPES := preload("res://scripts/explore_types.gd")

## Bề rộng dải poster trên desktop: 390 px chứa hai ô, khung rộng hơn chứa thêm.
const POSTER_W := 196.0
const POSTER_H := 196.0

## Thẻ truyện đồng nhất 5 dòng cho mọi khu vực của Khám phá:
## 1) định dạng + nguồn gốc + ngôn ngữ gốc, 2) tên truyện, 3) tác giả + thể loại chuẩn,
## 4) tổng INK stake + tổng lượt đọc hợp lệ + Boost Score, 5) số bản dịch hiện có.


static func build(app: Control, entry: Dictionary, opts: Dictionary = {}) -> Control:
	var story: Dictionary = entry.get("story", {})
	var style := UiKit.box(UiKit.SURFACE, 16, UiKit.LINE, 1, Vector4(10, 10, 12, 10))
	style.shadow_color = Color(0.12, 0.09, 0.06, 0.07)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 2)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", style)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)

	var cover_wrap := Control.new()
	cover_wrap.custom_minimum_size = Vector2(76, 114)
	cover_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cover_wrap)
	var cover := MobileUi.cover(story, 76, 114, 24, 9, false)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover_wrap.add_child(cover)
	var rank := int(opts.get("rank", 0))
	if rank > 0:
		cover_wrap.add_child(_rank_badge(rank))

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 3)
	row.add_child(info)

	var line_one := UiKit.flow(5)
	var is_comic := str(entry.get("format", "")) == TYPES.FORMAT_COMIC
	line_one.add_child(_pill(str(entry.get("format_label", TYPES.FORMAT_NOVEL)), UiKit.CREAM, UiKit.ACCENT_DARK if is_comic else UiKit.PINE))
	var is_web2 := str(entry.get("origin", "")) == TYPES.ORIGIN_WEB2
	line_one.add_child(_pill(str(entry.get("origin_label", "Tự sáng tác")), UiKit.WARN_INK if is_web2 else UiKit.OK, UiKit.WARN_BG if is_web2 else UiKit.OK_SOFT))
	var original_language := str(entry.get("original_language_label", TYPES.language_label(str(entry.get("original_language", TYPES.LANGUAGE_ORIGINAL)))))
	var language_pill := _pill(original_language, UiKit.INK_2, UiKit.CREAM)
	language_pill.tooltip_text = "Ngôn ngữ gốc · " + original_language
	line_one.add_child(language_pill)
	info.add_child(line_one)

	var title := UiKit.label(str(entry.get("title", "Tác phẩm")), 12, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(title)

	var meta := UiKit.label("%s · %s" % [str(entry.get("author", "Tác giả")), str(entry.get("genre", TYPES.DEFAULT_GENRE))], 8, UiKit.MUTED)
	meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(meta)

	var economy := UiKit.flow(4)
	economy.add_child(UiKit.label("◈ %s INK" % UiKit.token(float(entry.get("stake_ink", 0.0))), 8, UiKit.GOLD, true))
	economy.add_child(UiKit.label("·", 8, UiKit.MUTED))
	economy.add_child(UiKit.label("%s lượt đọc" % ReadStatsEngine.format_reads(int(entry.get("reads", 0))), 8, UiKit.INK_2))
	economy.add_child(UiKit.label("·", 8, UiKit.MUTED))
	economy.add_child(UiKit.label("Boost Score %.3f" % float(entry.get("boost_score", 0.0)), 8, UiKit.ACCENT, true))
	info.add_child(economy)

	var translations := int(entry.get("translation_count", 0))
	var line_five := UiKit.label(str(entry.get("translation_text", TYPES.translation_label(translations))), 8, UiKit.ACCENT if translations > 0 else UiKit.MUTED, translations > 0)
	line_five.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(line_five)

	MobileUi.ignore_mouse(card)
	var slug := str(entry.get("slug", ""))
	UiKit.clickable(card, func() -> void: app.show_story(slug))
	card.tooltip_text = "Mở chi tiết truyện · Lưu truyện · Stake · Cộng đồng"
	card.set_meta("story_id", str(entry.get("story_id", "")))
	return card


## Thẻ poster cho dải ngang của bảng xếp hạng trên desktop: bìa lớn phía trên,
# tên truyện rồi hai hàng số liệu (thể loại + lượt đọc, stake + Boost Score).
# Bản điện thoại vẫn dùng thẻ 5 dòng nằm ngang ở trên.
static func build_poster(app: Control, entry: Dictionary, opts: Dictionary = {}) -> Control:
	var story: Dictionary = entry.get("story", {})
	var style := UiKit.box(UiKit.SURFACE, 14, UiKit.LINE, 1, Vector4(9, 9, 9, 10))
	style.shadow_color = Color(0.12, 0.09, 0.06, 0.07)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 2)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(POSTER_W + 18.0, 0)
	card.add_theme_stylebox_override("panel", style)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)

	var cover_wrap := Control.new()
	cover_wrap.custom_minimum_size = Vector2(POSTER_W, POSTER_H)
	col.add_child(cover_wrap)
	var cover := MobileUi.cover(story, POSTER_W, POSTER_H, 34, 12, false)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover_wrap.add_child(cover)
	var rank := int(opts.get("rank", 0))
	if rank > 0:
		cover_wrap.add_child(_rank_badge(rank))

	var title := UiKit.label(str(entry.get("title", "Tác phẩm")), 11, UiKit.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(title)

	col.add_child(_meta_row(
		str(entry.get("genre", TYPES.DEFAULT_GENRE)).to_upper(),
		"%s lượt đọc" % ReadStatsEngine.format_reads(int(entry.get("reads", 0)))
	))
	col.add_child(_meta_row(
		"◈ %s INK" % UiKit.token(float(entry.get("stake_ink", 0.0))),
		"Boost %.3f" % float(entry.get("boost_score", 0.0))
	))

	MobileUi.ignore_mouse(card)
	var slug := str(entry.get("slug", ""))
	UiKit.clickable(card, func() -> void: app.show_story(slug))
	card.tooltip_text = "Mở chi tiết truyện · Lưu truyện · Stake · Cộng đồng"
	card.set_meta("story_id", str(entry.get("story_id", "")))
	return card


static func _meta_row(left_text: String, right_text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var left := UiKit.label(left_text, 8, UiKit.MUTED)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(left)
	var right := UiKit.label(right_text, 8, UiKit.INK_2, true)
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.size_flags_horizontal = Control.SIZE_SHRINK_END
	row.add_child(right)
	return row


static func _pill(text: String, fg: Color, bg: Color) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", UiKit.box(bg, 5, Color(0, 0, 0, 0), 0, Vector4(6, 2, 7, 2)))
	var label := UiKit.tracked(text.to_upper(), 7, fg, 1)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pill.add_child(label)
	return pill


static func _rank_badge(rank: int) -> PanelContainer:
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(24, 18)
	badge.position = Vector2(4, 4)
	badge.add_theme_stylebox_override("panel", UiKit.box(UiKit.GOLD if rank == 1 else UiKit.PINE, 6, Color(1, 1, 1, 0.35), 1, Vector4(0, 0, 0, 0)))
	var number := UiKit.label(str(rank), 9, UiKit.CREAM, true)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(number)
	return badge

