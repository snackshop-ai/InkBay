extends RefCounted

## Smoke test cho tab NFT trong Sáng tác: thứ tự 4 tab, nội dung màn trạng thái
## và ràng buộc không có nút giao dịch giả hay INK thưởng.

const STUDIO := preload("res://scripts/mobile/m_studio.gd")
const NFT := preload("res://scripts/mobile/creator_nft_screen.gd")


func run() -> Dictionary:
	var out: Dictionary = {}
	_check_segments(out)
	_check_copy(out)
	_check_no_fake_actions(out)
	_check_story_chat_kept(out)
	out["smoke_total"] = _bool_count(out)
	out["smoke_failed_count"] = _failed_count(out)
	out["smoke_passed"] = _failed_count(out) == 0
	return out


func _check_segments(out: Dictionary) -> void:
	var segments: Array = STUDIO.SEGMENTS
	_check(out, "nft_segment_count", segments.size() == 4, segments.size())
	var keys: Array[String] = []
	var labels: Array[String] = []
	for raw in segments:
		var seg: Dictionary = raw
		keys.append(str(seg.get("key", "")))
		labels.append(str(seg.get("label", "")))
	_check(out, "nft_segment_order", keys == ["dashboard", "works", "localization", "nft"], keys)
	_check(out, "nft_segment_labels", labels == ["Tổng quan", "Tác phẩm", "Dịch thuật", "NFT"], labels)
	_check(out, "nft_segment_no_community", not keys.has("community") and not labels.has("Cộng đồng"), labels)


func _check_copy(out: Dictionary) -> void:
	_check(out, "nft_status_badge", NFT.STATUS == "Đang phát triển", NFT.STATUS)
	_check(out, "nft_title", NFT.TITLE == "NFT Tác Phẩm", NFT.TITLE)
	_check(out, "nft_message", NFT.MESSAGE == "Tính năng đang trong giai đoạn phát triển...", NFT.MESSAGE)
	_check(out, "nft_detail_scope", NFT.DETAIL.contains("Công cụ phát hành và quản lý vật phẩm số"), NFT.DETAIL)
	_check(out, "nft_detail_closed", NFT.DETAIL.contains("chưa mở giao dịch"), NFT.DETAIL)
	_check(out, "nft_detail_no_bonus", NFT.DETAIL.contains("chưa mở giao dịch") and NFT.DETAIL.contains("INK thưởng"), NFT.DETAIL)
	var card: Control = NFT.build()
	_check(out, "nft_card_built", card != null and card.get_child_count() > 0, card)
	_check(out, "nft_card_has_no_button", card != null and not _has_button(card), "button found")


func _check_no_fake_actions(out: Dictionary) -> void:
	var screen_source := _read("res://scripts/mobile/creator_nft_screen.gd")
	var studio_source := _read("res://scripts/mobile/m_studio.gd")
	_check(out, "nft_source_no_button_node", not screen_source.contains("Button.new("), "Button.new(")
	_check(out, "nft_source_no_ui_button", not screen_source.contains("UiKit.button("), "UiKit.button(")
	_check(out, "nft_source_no_wallet_rows", not screen_source.contains("wallet"), "wallet")
	_check(out, "studio_no_community_state", not studio_source.contains("author_community_state"), "author_community_state")
	_check(out, "studio_no_community_tab_build", not studio_source.contains("_build_community"), "_build_community")
	_check(out, "studio_nft_build_present", studio_source.contains("_build_nft"), "_build_nft")


func _check_story_chat_kept(out: Dictionary) -> void:
	var studio_source := _read("res://scripts/mobile/m_studio.gd")
	var detail_source := _read("res://scripts/mobile/m_story_detail.gd")
	_check(out, "studio_story_community_entry", studio_source.contains("_open_story_community"), "_open_story_community")
	_check(out, "story_detail_community_chat", detail_source.contains("func open_community_only") and detail_source.contains("_open_community_chat"), "open_community_only")


func _has_button(node: Node) -> bool:
	if node is Button:
		return true
	for child in node.get_children():
		if _has_button(child):
			return true
	return false


func _read(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	return file.get_as_text()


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
		if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("smoke_") and not bool(out[key]):
			failed += 1
	return failed
