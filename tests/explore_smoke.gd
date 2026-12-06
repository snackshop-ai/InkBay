extends RefCounted

## Kiểm thử Khám phá InkBay: 8 thể loại chuẩn, lọc định dạng, nguồn gốc,
## số bản dịch, Top Stake và Đọc nhiều nhất. Chỉ dùng dữ liệu giả trong bộ nhớ,
## không đọc/ghi user:// và không phát sinh INK.


class StubStore extends RefCounted:
	var stories: Array = [
		{
			"id": "s1", "slug": "nguoi-giu-den-bien", "title": "Người Giữ Đèn Biển",
			"author": "Hạ Vũ", "genre": "Trinh thám", "tags": ["Đô thị", "Bí ẩn"],
			"status": "Đang ra", "format": "NOVEL", "origin": "ORIGINAL_CREATION", "source_language": "vi",
			"featured": false, "reads": 100
		},
		{
			"id": "s2", "slug": "mua-ha-khong-co-mua", "title": "Mùa Hạ Không Có Mưa",
			"author": "Trần Mộc", "genre": "Lãng mạn", "tags": ["Học đường"],
			"status": "Đang ra", "origin": "WEB2_SOURCE", "source_language": "vi",
			"featured": true, "reads": 300
		},
		{
			"id": "s3", "slug": "truyen-tranh-mau", "title": "Truyện Tranh Mẫu",
			"author": "An Nhiên", "genre": "Kỳ ảo", "tags": ["Phiêu lưu"],
			"status": "Đang ra", "format": "COMIC", "is_comic": true,
			"origin": "ORIGINAL_CREATION", "source_language": "zh", "featured": false, "reads": 200
		},
		{
			"id": "s4", "slug": "ban-nhap", "title": "Bản Nháp",
			"author": "Ẩn Danh", "genre": "Hài hước", "tags": [],
			"status": "Bản nháp", "origin": "ORIGINAL_CREATION", "featured": true, "reads": 9000
		}
	]

	func translator_languages_for_story(story_id: String) -> Array:
		var out: Array = [{"code": "vi", "name": "Tiếng Việt", "status": "Bản gốc"}]
		if story_id == "s1":
			out.append({"code": "en", "name": "English", "status": "Đã xuất bản", "translator": "Minh Anh"})
			out.append({"code": "ja", "name": "日本語", "status": "Đang thẩm định", "translator": "Ẩn danh"})
		elif story_id == "s2":
			out.append({"code": "en", "name": "English", "status": "Đã xuất bản", "translator": "Lan"})
			out.append({"code": "ko", "name": "한국어", "status": "Đã xuất bản", "translator": "Hae"})
		return out


class StubStaking extends RefCounted:
	var totals := {"s1": 1200.0, "s2": 500.0, "s3": 2500.0, "s4": 99000.0}
	# Boost = INK × hệ số thời lượng (kèm trần 40% điểm tác giả) theo đúng
	# effective_boost_score của StoryStakingEngine.
	var boosts := {"s1": 2400.0, "s2": 750.0, "s3": 7500.0, "s4": 10.0}

	func ranking_for(story_id: String) -> Dictionary:
		return {
			"total_staked_leaf": float(totals.get(story_id, 0.0)),
			"effective_boost_score": float(boosts.get(story_id, 0.0))
		}


class StubStoreTie extends RefCounted:
	var stories: Array = [
		{"id": "t1", "slug": "t1", "title": "Truyện B", "author": "An", "genre": "Kỳ ảo",
			"status": "Đang ra", "featured": false, "reads": 5},
		{"id": "t2", "slug": "t2", "title": "Truyện A", "author": "An", "genre": "Kỳ ảo",
			"status": "Đang ra", "featured": false, "reads": 999},
		{"id": "t3", "slug": "t3", "title": "Truyện C", "author": "An", "genre": "Kỳ ảo",
			"status": "Đang ra", "featured": false, "reads": 999}
	]

	func translator_languages_for_story(_story_id: String) -> Array:
		return []


class StubStakingTie extends RefCounted:
	# t1 ít INK hơn nhưng boost cao nhất; t2/t3 boost bằng nhau dù INK bằng nhau
	# → tie-break đọc bằng nhau (999) nên phân định bằng tên A–Z.
	var data := {
		"t1": {"total_staked_leaf": 800.0, "effective_boost_score": 3200.0},
		"t2": {"total_staked_leaf": 1200.0, "effective_boost_score": 800.0},
		"t3": {"total_staked_leaf": 5000.0, "effective_boost_score": 800.0}
	}

	func ranking_for(story_id: String) -> Dictionary:
		return data.get(story_id, {})


class StubReads extends RefCounted:
	var totals := {"s1": 5000, "s2": 9000, "s3": 3000, "s4": 999999}

	func total_of(story_id: String) -> int:
		return int(totals.get(story_id, 0))


func run() -> Dictionary:
	var out: Dictionary = {}
	_check_genres(out)
	_check_format_and_origin(out)
	_check_filters(out)
	_check_translations(out)
	_check_languages(out)
	_check_rankings(out)
	_check_discovery(out)
	_check_language_filters(out)
	out["smoke_total"] = _bool_count(out)
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out


func _check_genres(out: Dictionary) -> void:
	_check(out, "genre_count_8", ExploreTypes.GENRES.size() == 8, "genres=%d" % ExploreTypes.GENRES.size())
	var expected := [
		"Tiên Hiệp / Huyền Huyễn", "Ngôn Tình / Lãng Mạn", "Hành Động / Phiêu Lưu",
		"Đô Thị / Đời Thường", "Trinh Thám / Kinh Dị", "Khoa Huyễn / Hệ Thống",
		"Lịch Sử / Kiếm Hiệp", "Hài Hước / Đời Vui"
	]
	for index in expected.size():
		_check(out, "genre_%d_%s" % [index, expected[index]], str(ExploreTypes.GENRES[index]) == str(expected[index]))
	_check(out, "alias_trinh_tham", ExploreTypes.genre_index("Trinh thám") == 4)
	_check(out, "alias_lang_man", ExploreTypes.genre_index("Lãng mạn") == 1)
	_check(out, "alias_khoa_hoc_vien_tuong", ExploreTypes.genre_index("Khoa học viễn tưởng") == 5)
	_check(out, "alias_ky_ao", ExploreTypes.genre_index("Kỳ ảo") == 0)
	_check(out, "alias_unknown_falls_back", ExploreTypes.genre_index("Không rõ") == -1 and ExploreTypes.genre_at(-1) == ExploreTypes.DEFAULT_GENRE)

	var store := StubStore.new()
	_check(out, "canonical_s1", ExploreRankingEngine.canonical_genre(store.stories[0]) == "Trinh Thám / Kinh Dị")
	_check(out, "canonical_s3_from_tags", ExploreRankingEngine.canonical_genre(store.stories[2]) == "Tiên Hiệp / Huyền Huyễn")


func _check_format_and_origin(out: Dictionary) -> void:
	var store := StubStore.new()
	_check(out, "format_novel", ExploreRankingEngine.format_of(store.stories[0]) == ExploreTypes.FORMAT_NOVEL)
	_check(out, "format_comic_flag", ExploreRankingEngine.format_of(store.stories[2]) == ExploreTypes.FORMAT_COMIC)
	_check(out, "format_labels", ExploreTypes.format_label("COMIC") == "COMIC" and ExploreTypes.format_label("NOVEL") == "NOVEL")
	_check(out, "origin_original", ExploreRankingEngine.origin_of(store.stories[0]) == ExploreTypes.ORIGIN_ORIGINAL)
	_check(out, "origin_web2", ExploreRankingEngine.origin_of(store.stories[1]) == ExploreTypes.ORIGIN_WEB2)
	_check(out, "origin_labels", ExploreTypes.origin_label("WEB2_SOURCE") == "Nguồn Web2" and ExploreTypes.origin_label("ORIGINAL_CREATION") == "Tự sáng tác")
	_check(out, "pi_ratio_100_ink", is_equal_approx(ExploreTypes.pi_from_ink(1000.0), 10.0))


func _check_filters(out: Dictionary) -> void:
	var store := StubStore.new()
	var staking := StubStaking.new()
	var reads := StubReads.new()
	var all_rows := ExploreRankingEngine.matching_entries(store, staking, reads, ExploreTypes.FORMAT_ALL, "", "")
	_check(out, "all_excludes_draft", all_rows.size() == 3, "rows=%d" % all_rows.size())
	var novels := ExploreRankingEngine.matching_entries(store, staking, reads, ExploreTypes.FORMAT_NOVEL, "", "")
	_check(out, "filter_novel", novels.size() == 2 and not _has_id(novels, "s3"))
	var comics := ExploreRankingEngine.matching_entries(store, staking, reads, ExploreTypes.FORMAT_COMIC, "", "")
	_check(out, "filter_comic", comics.size() == 1 and str((comics[0] as Dictionary).get("story_id", "")) == "s3")
	var romance := ExploreRankingEngine.matching_entries(store, staking, reads, ExploreTypes.FORMAT_ALL, "Ngôn Tình / Lãng Mạn", "")
	_check(out, "filter_canonical_genre", romance.size() == 1 and str((romance[0] as Dictionary).get("story_id", "")) == "s2")
	var by_author := ExploreRankingEngine.matching_entries(store, staking, reads, ExploreTypes.FORMAT_ALL, "", "Hạ Vũ")
	_check(out, "query_author", by_author.size() == 1 and str((by_author[0] as Dictionary).get("story_id", "")) == "s1")
	var by_title := ExploreRankingEngine.matching_entries(store, staking, reads, ExploreTypes.FORMAT_ALL, "", "biển")
	_check(out, "query_title_no_diacritic_still_matches", by_title.size() == 1)
	var by_genre := ExploreRankingEngine.matching_entries(store, staking, reads, ExploreTypes.FORMAT_ALL, "", "lãng mạn")
	_check(out, "query_genre", by_genre.size() == 1 and str((by_genre[0] as Dictionary).get("story_id", "")) == "s2")
	var nothing := ExploreRankingEngine.matching_entries(store, staking, reads, ExploreTypes.FORMAT_COMIC, "Lịch Sử / Kiếm Hiệp", "")
	_check(out, "filters_intersect", nothing.is_empty())


func _check_translations(out: Dictionary) -> void:
	var store := StubStore.new()
	_check(out, "translations_only_published", ExploreRankingEngine.published_translation_count(store, "s1") == 1)
	_check(out, "translations_two", ExploreRankingEngine.published_translation_count(store, "s2") == 2)
	_check(out, "translations_none", ExploreRankingEngine.published_translation_count(store, "s3") == 0)
	_check(out, "translation_label_zero", ExploreTypes.translation_label(0) == "0 bản dịch")
	_check(out, "translation_label_two", ExploreTypes.translation_label(2) == "2 bản dịch")

	var entry: Dictionary = ExploreRankingEngine.build_entry(store, StubStaking.new(), StubReads.new(), store.stories[0])
	_check(out, "entry_has_five_lines", entry.has("format_label") and entry.has("title") and entry.has("genre") and entry.has("stake_ink") and entry.has("translation_text"))
	_check(out, "entry_translation_text", str(entry.get("translation_text", "")) == "1 bản dịch")
	_check(out, "entry_stake_pi", is_equal_approx(float(entry.get("stake_pi", 0.0)), 12.0))
	_check(out, "entry_reads_from_stats", int(entry.get("reads", 0)) == 5000)


func _check_rankings(out: Dictionary) -> void:
	var store := StubStore.new()
	var staking := StubStaking.new()
	var reads := StubReads.new()
	var top := ExploreRankingEngine.top_stake_entries(store, staking, reads, ExploreTypes.FORMAT_ALL, "", "", 5)
	_check(out, "top_stake_size", top.size() == 3)
	_check(out, "top_stake_order", _ids(top) == ["s3", "s1", "s2"], str(_ids(top)))
	_check(out, "top_stake_ranks", int((top[0] as Dictionary).get("rank", 0)) == 1 and int((top[1] as Dictionary).get("rank", 0)) == 2)
	_check(out, "top_stake_desc", float((top[0] as Dictionary).get("stake_ink", 0.0)) > float((top[1] as Dictionary).get("stake_ink", 0.0)))
	var most_read := ExploreRankingEngine.most_read_entries(store, staking, reads, ExploreTypes.FORMAT_ALL, "", "", 5)
	_check(out, "most_read_order", _ids(most_read) == ["s2", "s1", "s3"], str(_ids(most_read)))
	_check(out, "most_read_desc", int((most_read[0] as Dictionary).get("reads", 0)) > int((most_read[1] as Dictionary).get("reads", 0)))
	var comic_top := ExploreRankingEngine.top_stake_entries(store, staking, reads, ExploreTypes.FORMAT_COMIC, "", "", 5)
	_check(out, "top_stake_respects_filter", _ids(comic_top) == ["s3"], str(_ids(comic_top)))
	_check(out, "top_stake_boost_recorded", is_equal_approx(float((top[0] as Dictionary).get("boost_score", 0.0)), 7500.0))
	var tie := ExploreRankingEngine.top_stake_entries(StubStoreTie.new(), StubStakingTie.new(), null, ExploreTypes.FORMAT_ALL, "", "", 5)
	# t1 ít INK + ít đọc hơn nhưng boost cao nhất → vẫn đứng đầu; t2/t3 hòa boost
	# và hòa lượt đọc → tách bằng tên A–Z.
	_check(out, "top_stake_boost_beats_reads", _ids(tie) == ["t1", "t2", "t3"], str(_ids(tie)))
	var tie_read := ExploreRankingEngine.most_read_entries(StubStoreTie.new(), StubStakingTie.new(), null, ExploreTypes.FORMAT_ALL, "", "", 5)
	# t3 stake 5.000 INK nhưng hòa lượt đọc với t2 → t2 ("Truyện A") thắng nhờ A–Z,
	# stake không còn là tie-break của Đọc nhiều nhất.
	_check(out, "most_read_tie_uses_title_only", _ids(tie_read) == ["t2", "t3", "t1"], str(_ids(tie_read)))


func _check_languages(out: Dictionary) -> void:
	var store := StubStore.new()
	var s1: Dictionary = ExploreRankingEngine.build_entry(store, StubStaking.new(), StubReads.new(), store.stories[0])
	_check(out, "original_language_default_vi", str(s1.get("original_language", "")) == "vi")
	_check(out, "original_language_label_vi", str(s1.get("original_language_label", "")) == "Tiếng Việt")
	var s3: Dictionary = ExploreRankingEngine.build_entry(store, StubStaking.new(), StubReads.new(), store.stories[2])
	_check(out, "original_language_zh", str(s3.get("original_language", "")) == "zh" and str(s3.get("original_language_label", "")) == "Tiếng Trung")
	var s1_langs: Array = s1.get("available_translation_languages", [])
	_check(out, "available_languages_published_only", s1_langs.size() == 1 and str((s1_langs[0] as Dictionary).get("code", "")) == "en", str(s1_langs))
	_check(out, "available_language_label", str((s1_langs[0] as Dictionary).get("label", "")) == "Tiếng Anh")
	var s2: Dictionary = ExploreRankingEngine.build_entry(store, StubStaking.new(), StubReads.new(), store.stories[1])
	var s2_langs: Array = s2.get("available_translation_languages", [])
	_check(out, "available_languages_two", s2_langs.size() == 2 and str((s2_langs[0] as Dictionary).get("code", "")) == "en" and str((s2_langs[1] as Dictionary).get("code", "")) == "ko", str(s2_langs))
	_check(out, "available_matches_count", int(s2.get("translation_count", 0)) == s2_langs.size())
	var catalog := ExploreRankingEngine.catalog_translation_languages(store)
	_check(out, "catalog_has_all_supported", catalog.size() == 9, str(catalog))
	_check(out, "catalog_language_order", str((catalog[0] as Dictionary).get("code", "")) == "en" and str((catalog[1] as Dictionary).get("code", "")) == "vi", str(catalog))
	var catalog_counts := {}
	for option in catalog:
		catalog_counts[str((option as Dictionary).get("code", ""))] = int((option as Dictionary).get("count", -1))
	_check(out, "catalog_counts", int(catalog_counts.get("en", -1)) == 2 and int(catalog_counts.get("ko", -1)) == 1 and int(catalog_counts.get("ja", -1)) == 0 and int(catalog_counts.get("de", -1)) == 0, str(catalog_counts))
	_check(out, "native_labels", ExploreTypes.native_language_label("en") == "English" and ExploreTypes.native_language_label("zh") == "中文" and ExploreTypes.native_language_label("de") == "Deutsch" and ExploreTypes.native_language_label("xx") == "Tiếng Việt")
	_check(out, "language_labels", ExploreTypes.language_label("ja") == "Tiếng Nhật" and ExploreTypes.language_label("ko") == "Tiếng Hàn" and ExploreTypes.language_label("fr") == "Tiếng Pháp")
	_check(out, "language_unknown_falls_back", ExploreTypes.language_label("xx") == "Tiếng Việt")


func _check_discovery(out: Dictionary) -> void:
	var store := StubStore.new()
	var staking := StubStaking.new()
	var reads := StubReads.new()
	var discover := ExploreRankingEngine.discover_entries(store, staking, reads, ExploreTypes.FORMAT_ALL, "", "")
	_check(out, "discover_excludes_draft", discover.size() == 3)
	_check(out, "discover_featured_first", _ids(discover) == ["s2", "s3", "s1"], str(_ids(discover)))
	var search := ExploreRankingEngine.discover_entries(store, staking, reads, ExploreTypes.FORMAT_ALL, "", "trần mộc")
	_check(out, "discover_query", _ids(search) == ["s2"], str(_ids(search)))


func _check_language_filters(out: Dictionary) -> void:
	var store := StubStore.new()
	var staking := StubStaking.new()
	var reads := StubReads.new()
	var en_rows := ExploreRankingEngine.matching_entries(store, staking, reads, ExploreTypes.FORMAT_ALL, "", "", "en")
	_check(out, "language_filter_en", _ids(en_rows) == ["s1", "s2"], str(_ids(en_rows)))
	var ko_rows := ExploreRankingEngine.matching_entries(store, staking, reads, ExploreTypes.FORMAT_ALL, "", "", "ko")
	_check(out, "language_filter_ko", _ids(ko_rows) == ["s2"], str(_ids(ko_rows)))
	var ja_rows := ExploreRankingEngine.matching_entries(store, staking, reads, ExploreTypes.FORMAT_ALL, "", "", "ja")
	_check(out, "language_filter_reviewing_excluded", ja_rows.is_empty())
	var all_rows := ExploreRankingEngine.matching_entries(store, staking, reads, ExploreTypes.FORMAT_ALL, "", "", ExploreTypes.LANGUAGE_ALL)
	_check(out, "language_filter_all", all_rows.size() == 3)
	var combined := ExploreRankingEngine.matching_entries(store, staking, reads, ExploreTypes.FORMAT_NOVEL, "", "", "en")
	_check(out, "language_filter_combines_format", _ids(combined) == ["s1", "s2"], str(_ids(combined)))
	var comic_en := ExploreRankingEngine.matching_entries(store, staking, reads, ExploreTypes.FORMAT_COMIC, "", "", "en")
	_check(out, "language_filter_combines_empty", comic_en.is_empty())
	var genre_ko := ExploreRankingEngine.matching_entries(store, staking, reads, ExploreTypes.FORMAT_ALL, "Ngôn Tình / Lãng Mạn", "", "ko")
	_check(out, "language_filter_combines_genre", _ids(genre_ko) == ["s2"], str(_ids(genre_ko)))
	var query_en := ExploreRankingEngine.matching_entries(store, staking, reads, ExploreTypes.FORMAT_ALL, "", "Hạ Vũ", "en")
	_check(out, "language_filter_combines_query", _ids(query_en) == ["s1"], str(_ids(query_en)))
	var unknown := ExploreRankingEngine.matching_entries(store, staking, reads, ExploreTypes.FORMAT_ALL, "", "", "th")
	_check(out, "language_filter_unknown_empty", unknown.is_empty())
	var top_en := ExploreRankingEngine.top_stake_entries(store, staking, reads, ExploreTypes.FORMAT_ALL, "", "", 5, "en")
	_check(out, "language_top_stake", _ids(top_en) == ["s1", "s2"], str(_ids(top_en)))
	var most_ko := ExploreRankingEngine.most_read_entries(store, staking, reads, ExploreTypes.FORMAT_ALL, "", "", 5, "ko")
	_check(out, "language_most_read", _ids(most_ko) == ["s2"], str(_ids(most_ko)))
	var discover_en := ExploreRankingEngine.discover_entries(store, staking, reads, ExploreTypes.FORMAT_ALL, "", "", "en")
	_check(out, "language_discover", _ids(discover_en) == ["s2", "s1"], str(_ids(discover_en)))
	_check(out, "language_matches_helper", ExploreTypes.translation_language_matches({"available_translation_languages": []}, "") and not ExploreTypes.translation_language_matches({"available_translation_languages": []}, "en"))


func _ids(rows: Array) -> Array:
	var out: Array = []
	for row in rows:
		out.append(str((row as Dictionary).get("story_id", "")))
	return out


func _has_id(rows: Array, story_id: String) -> bool:
	return _ids(rows).has(story_id)


func _check(out: Dictionary, key: String, value: bool, detail: Variant = null) -> void:
	out[key] = bool(value)
	if not bool(value):
		out["failed_" + key] = str(detail) if detail != null else "false"


func _bool_count(out: Dictionary) -> int:
	var total := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("smoke_"):
			total += 1
	return total


func _failed_count(out: Dictionary) -> int:
	var failed := 0
	for key in out.keys():
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("smoke_"):
			if not bool(out[key]):
				failed += 1
	return failed
