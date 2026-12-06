extends RefCounted

## Smoke test cho màn Chi tiết truyện:
## - metadata định dạng, thể loại, ngôn ngữ gốc, nguồn gốc và số bản dịch;
## - hàng tác giả có avatar, huy hiệu, nút Theo dõi đổi trạng thái tức thì;
## - hồ sơ tác giả mở nhanh và liệt kê tác phẩm khác;
## - chọn ngôn ngữ bản dịch kèm tên dịch giả, không lặp bộ chọn;
## - nút Cộng đồng và phòng chat giữ nguyên, tố cáo không nằm trong khối thao tác;
## - không có mã chết `_nearest_due`, không in INK thưởng.

const ENGINE := preload("res://scripts/story_detail_engine.gd")


class StubStore extends RefCounted:
	var follows: Dictionary = {}
	var stories: Array = [
		{
			"id": "s1", "slug": "nguoi-giu-den-bien", "title": "Người Giữ Đèn Biển",
			"author": "Hạ Vũ", "author_account_id": "writer_one", "genre": "Trinh thám", "format": "NOVEL",
			"origin": "ORIGINAL_CREATION", "source_language": "vi", "reads": 128400, "rating": 4.8
		},
		{
			"id": "s2", "slug": "mua-ha-khong-co-mua", "title": "Mùa Hạ Không Có Mưa",
			"author": "Hạ Vũ", "genre": "Lãng mạn", "format": "NOVEL",
			"origin": "WEB2_SOURCE", "source_language": "vi", "reads": 98000, "rating": 4.6
		},
		{
			"id": "s3", "slug": "suong-mu-tren-mai-ngoi", "title": "Sương Mù Trên Mái Ngói",
			"author": "Trần Mộc", "genre": "Huyền bí", "format": "COMIC",
			"origin": "WEB2_SOURCE", "source_language": "zh", "reads": 48250, "rating": 4.7
		}
	]

	func chapters_of(story_id: String) -> Array:
		var out: Array = []
		var total := 4 if story_id == "s1" else 2
		for index in range(1, total + 1):
			out.append({"id": "%s-%d" % [story_id, index], "story_id": story_id, "index": index, "title": "Chương %d" % index, "price": 0 if index <= 2 else 10, "body": ["Nội dung"]})
		return out

	func translator_languages_for_story(story_id: String) -> Array:
		var out: Array = [{"code": "vi", "name": "Tiếng Việt", "status": "Bản gốc", "translator": "Bản gốc"}]
		if story_id == "s1":
			out.append({"code": "en", "name": "English", "status": "Đã xuất bản", "translator": "Minh Anh"})
			out.append({"code": "ja", "name": "日本語", "status": "Đang thẩm định", "translator": "Ẩn danh"})
		return out

	func translator_author_translations() -> Array:
		return [{"story_id": "s1", "code": "en", "status": "Đã xuất bản"}]

	func translator_chapter_text(story_id: String, code: String, index: int) -> String:
		if story_id == "s1" and code == "en" and index == 1:
			return "Ha stepped off the bus at four in the morning. The town was still asleep."
		return ""

	func translator_projects() -> Array:
		return []

	func author_profile(name: String) -> Dictionary:
		return {
			"name": name, "handle": "@havu", "followers": 12400, "verified": name == "Hạ Vũ",
			"color": "#3f5a52", "bio": "Trinh thám ở những nơi có muối trong gió.",
			"new_followers": 128, "stories": 2, "reads": 226400
		}

	func stories_by_author(name: String) -> Array:
		var out: Array = []
		for story in stories:
			if str(story.get("author", "")) == name:
				out.append(story)
		return out

	func is_following(name: String) -> bool:
		return follows.has(name)

	func toggle_follow(name: String) -> bool:
		if follows.has(name):
			follows.erase(name)
			return false
		follows[name] = true
		return true

	func is_unlocked(_chapter_id: String) -> bool:
		return false

	func is_story_author(story: Dictionary) -> bool:
		return str(story.get("author_account_id", "")) == "writer_one"


var checks_run := 0


func run() -> Dictionary:
	var out: Dictionary = {}
	var store := StubStore.new()
	var engine := ENGINE.new()
	engine.initialize(store, null, null)
	_check_meta(out, store, engine)
	_check_editions(out, engine)
	_check_follow(out, store)
	_check_owner_access(out, store, engine)
	_check_screen_source(out)
	_check_community_kept(out)
	_check_no_fake_ink(out)
	out["smoke_total"] = _bool_count(out)
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out


func _check_meta(out: Dictionary, store: StubStore, engine) -> void:
	var novel: Dictionary = store.stories[0]
	var web2: Dictionary = store.stories[1]
	var comic: Dictionary = store.stories[2]
	_check(out, "format_novel", engine.format_code(novel) == "NOVEL", engine.format_code(novel))
	_check(out, "format_comic", engine.format_code(comic) == "COMIC", engine.format_code(comic))
	_check(out, "format_label_novel", engine.format_label(novel) == "Truyện chữ", engine.format_label(novel))
	_check(out, "format_label_comic", engine.format_label(comic) == "Truyện tranh", engine.format_label(comic))
	_check(out, "language_vi", engine.source_language_label(novel) == "Tiếng Việt", engine.source_language_label(novel))
	_check(out, "language_zh", engine.source_language_label(comic) == "中文", engine.source_language_label(comic))
	_check(out, "origin_original", str(novel.get("origin", "")) == "ORIGINAL_CREATION", novel.get("origin", ""))
	_check(out, "translation_count_one", engine.translation_count("s1") == 1, engine.translation_count("s1"))
	_check(out, "translation_label_one", engine.translation_count_label("s1") == "1 bản dịch", engine.translation_count_label("s1"))
	_check(out, "translation_count_none", engine.translation_count("s2") == 0, engine.translation_count("s2"))
	_check(out, "translation_label_none", engine.translation_count_label("s2") == "Chưa có bản dịch", engine.translation_count_label("s2"))
	_check(out, "web2_flag_present", str(web2.get("origin", "")) == "WEB2_SOURCE", web2.get("origin", ""))


func _check_editions(out: Dictionary, engine) -> void:
	var editions: Array = engine.editions_for_story("s1")
	_check(out, "editions_count", editions.size() == 2, editions.size())
	_check(out, "edition_original", bool((editions[0] as Dictionary).get("is_original", false)), editions[0])
	var translated: Dictionary = editions[1]
	_check(out, "edition_code_en", str(translated.get("code", "")) == "en", translated.get("code", ""))
	_check(out, "edition_translator", str(translated.get("translator", "")) == "Minh Anh", translated.get("translator", ""))
	_check(out, "edition_chapters", (translated.get("chapters", []) as Array).size() == 4, (translated.get("chapters", []) as Array).size())
	var first_ch: Dictionary = (translated.get("chapters", []) as Array)[0]
	_check(out, "edition_chapter_translated", bool(first_ch.get("translated", false)) and str((first_ch.get("body", []) as Array)[0]).begins_with("Ha stepped off the bus"), first_ch)
	var picked: Dictionary = engine.edition_by_code("s1", "en")
	_check(out, "edition_pick_en", str(picked.get("code", "")) == "en", picked.get("code", ""))


func _check_follow(out: Dictionary, store: StubStore) -> void:
	_check(out, "follow_initial_off", not store.is_following("Hạ Vũ"), store.follows)
	var now: bool = store.toggle_follow("Hạ Vũ")
	_check(out, "follow_toggle_on", now and store.is_following("Hạ Vũ"), store.follows)
	now = store.toggle_follow("Hạ Vũ")
	_check(out, "follow_toggle_off", not now and not store.is_following("Hạ Vũ"), store.follows)
	var profile: Dictionary = store.author_profile("Hạ Vũ")
	_check(out, "follow_profile_badge", bool(profile.get("verified", false)), profile)
	_check(out, "follow_profile_works", store.stories_by_author("Hạ Vũ").size() == 2, store.stories_by_author("Hạ Vũ").size())


func _check_owner_access(out: Dictionary, store: StubStore, engine) -> void:
	var paid_chapter := {"id": "s1-3", "story_id": "s1", "index": 3, "price": 10}
	var other_story: Dictionary = store.stories[2]
	var other_paid_chapter := {"id": "s3-paid", "story_id": "s3", "price": 10}
	_check(out, "author_paid_chapter_access", engine.chapter_access(store.stories[0], paid_chapter) == "author", engine.chapter_access(store.stories[0], paid_chapter))
	_check(out, "non_author_paid_chapter_locked", engine.chapter_access(other_story, other_paid_chapter) == "locked", engine.chapter_access(other_story, other_paid_chapter))
	var owner_unlock: Dictionary = engine.unlock_chapter(store.stories[0], paid_chapter)
	_check(out, "author_unlock_is_free", bool(owner_unlock.get("ok", false)) and str(owner_unlock.get("message", "")).contains("sẵn sàng"), owner_unlock)


func _check_screen_source(out: Dictionary) -> void:
	var detail := _read("res://scripts/mobile/m_story_detail.gd")
	var sheet := _read("res://scripts/mobile/author_profile_sheet.gd")
	var header := _function_body(detail, "_build_header")
	var author_row := _function_body(detail, "_build_author_row")
	var meta_line := _function_body(detail, "_build_meta_line")
	var switcher := _function_body(detail, "_build_edition_switcher")
	var actions := _function_body(detail, "_build_actions")
	var chapter_row := _function_body(detail, "_chapter_row")
	_check(out, "header_author_row", header.contains("_build_author_row"), "_build_author_row")
	_check(out, "header_meta_line", header.contains("_build_meta_line"), "_build_meta_line")
	_check(out, "header_format_badge", header.contains("format_code(story)") and header.contains("· khóa"), "format badge")
	_check(out, "author_row_avatar", author_row.contains("MobileUi.avatar("), "avatar")
	_check(out, "author_row_profile", author_row.contains("_open_author_profile"), "_open_author_profile")
	_check(out, "author_row_follow", author_row.contains("AuthorProfileSheet.follow_button"), "follow_button")
	_check(out, "author_row_badge", author_row.contains("verified_badge"), "verified_badge")
	_check(out, "meta_line_language", meta_line.contains("source_language_label"), meta_line)
	_check(out, "meta_line_origin", meta_line.contains("origin_badge"), meta_line)
	_check(out, "meta_line_translations", meta_line.contains("translation_count_label"), meta_line)
	_check(out, "switcher_title", switcher.contains("Ngôn ngữ bản dịch"), switcher)
	_check(out, "switcher_translator", switcher.contains("translator"), switcher)
	_check(out, "author_chapter_badge", chapter_row.contains("Tác phẩm của bạn"), chapter_row)
	_check(out, "actions_has_community", actions.contains("_open_community_chat"), "community action")
	_check(out, "actions_no_report", not actions.contains("Tố cáo") and not actions.contains("_open_origin_report_sheet"), actions)
	_check(out, "no_dead_nearest_due", not detail.contains("_nearest_due"), "_nearest_due")
	_check(out, "removed_rating_stars", not header.contains("★") and not header.contains("đánh giá"), "rating removed")
	_check(out, "removed_origin_card", not detail.contains("func _build_origin_card") and not detail.contains("source_card(story, false)"), "origin card removed")
	_check(out, "removed_read_stats", not detail.contains("func _build_read_stats") and not detail.contains("Thống kê lượt đọc"), "read stats removed")
	_check(out, "removed_translations", not detail.contains("func _build_translations") and not detail.contains("Tuyển dịch giả cộng đồng") and not detail.contains("Ứng tuyển dịch giả"), "translations removed")
	_check(out, "removed_origin_report", not detail.contains("Tố cáo bản gốc") and not detail.contains("_open_origin_report_sheet"), "origin report removed")
	_check(out, "profile_sheet_bio", sheet.contains("TIỂU SỬ") and sheet.contains("bio"), "bio")
	_check(out, "profile_sheet_works", sheet.contains("Tác phẩm khác trên INKBAY") and sheet.contains("show_story"), "works")
	_check(out, "profile_follow_states", sheet.contains("Đang theo dõi") and sheet.contains("Theo dõi"), "follow states")
	_check(out, "profile_follow_no_ink", sheet.contains("không phát sinh INK thưởng"), "no bonus")


func _check_community_kept(out: Dictionary) -> void:
	var detail := _read("res://scripts/mobile/m_story_detail.gd")
	var chat := _read("res://scripts/mobile/story_chat_components.gd")
	_check(out, "community_open", detail.contains("func _open_community_chat") and detail.contains("func open_community_only"), "chat")
	_check(out, "community_send", detail.contains("func _send_chat_message"), "_send_chat_message")
	_check(out, "community_buttons", chat.contains('UiKit.button("Cộng đồng"') and chat.contains('"Lưu truyện"') and chat.contains('"Stake"'), "action row")


func _check_no_fake_ink(out: Dictionary) -> void:
	var detail := _read("res://scripts/mobile/m_story_detail.gd")
	var author_row := _function_body(detail, "_build_author_row")
	_check(out, "no_bonus_follow_wallet", not author_row.contains("wallet") and not author_row.contains("available_leaf"), "wallet in follow")
	_check(out, "no_bonus_grant", not detail.contains("grant_ink") and not detail.contains("bonus_ink"), "bonus grab")


func _read(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	return file.get_as_text()


func _function_body(source: String, func_name: String) -> String:
	var lines := source.split("\n")
	var out: Array = []
	var capturing := false
	var prefix := "func " + func_name + "("
	for raw in lines:
		var line := str(raw)
		if not capturing:
			if line.begins_with(prefix):
				capturing = true
				out.append(line)
			continue
		if line.begins_with("func ") or line.begins_with("static func "):
			break
		out.append(line)
	return "\n".join(out)


func _check(out: Dictionary, key: String, condition: bool, detail: Variant = "") -> void:
	checks_run += 1
	if not condition and not out.has("failed_" + key):
		out["failed_" + key] = detail


func _bool_count(_out: Dictionary) -> int:
	return checks_run


func _failed_count(out: Dictionary) -> int:
	var count := 0
	for key in out.keys():
		if str(key).begins_with("failed_"):
			count += 1
	return count
