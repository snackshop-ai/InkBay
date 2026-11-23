class_name AuthorOverviewState
extends RefCounted

const AUTHOR_TRANSLATIONS = preload("res://scripts/author_translation_state.gd")

## Doanh thu thật của đúng tài khoản: tổng creator đã ghi nhận. Phần bản dịch
## đọc từ sổ chia của chính tác giả, phần gốc là phần còn lại. Tài khoản chưa
## có dữ liệu trả 0 thay vì số mẫu dùng chung.
static func revenue(store: NetStore, author: String, _range_key: String) -> Dictionary:
	var total_ink := float(store.creator_stats(author).get("revenue", 0))
	var translated_ink := 0.0
	if not author.is_empty():
		var hub := AUTHOR_TRANSLATIONS.ensure(store, author)
		for translation in hub.get("translations", []):
			var author_pct := float(translation.get("author_pct", 60.0))
			for chapter in translation.get("chapters", []):
				translated_ink += float(chapter.get("gross_leaf", 0.0)) * author_pct / 100.0
	translated_ink = minf(maxf(0.0, translated_ink), total_ink)
	var original_ink := maxf(0.0, total_ink - translated_ink)
	var trend := "Chưa có doanh thu" if total_ink <= 0.0 else "Tích lũy thực tế"
	return {
		"original_leaf": original_ink,
		"translation_leaf": translated_ink,
		"total_leaf": total_ink,
		"reference_pi": total_ink / 100.0,
		"trend": trend,
		"range": "all"
	}


static func followers_this_week(store: NetStore, author: String) -> int:
	return int(store.author_profile(author).get("new_followers", 0))
