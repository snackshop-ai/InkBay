class_name CreatorNftScreen
extends RefCounted

## Tab NFT trong Sáng tác — màn trạng thái tĩnh.
## Chưa mở phát hành hay giao dịch vật phẩm số: không có nút Mint/Mua/Bán,
## không hiển thị số dư thưởng và không phát sinh INK.

const STATUS := "Đang phát triển"
const TITLE := "NFT Tác Phẩm"
const MESSAGE := "Tính năng đang trong giai đoạn phát triển..."
const DETAIL := "Công cụ phát hành và quản lý vật phẩm số gắn liền với tác phẩm đang được hoàn thiện. Hiện chưa mở giao dịch hay phát sinh INK thưởng."


static func build() -> Control:
	var card := UiKit.panel(UiKit.PINE, 20, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.34), 1, Vector4(20, 20, 20, 20))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)

	var badge_row := HBoxContainer.new()
	badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	badge_row.add_child(UiKit.badge(STATUS, UiKit.PINE, UiKit.GOLD_BRIGHT))
	box.add_child(badge_row)

	var title := UiKit.label(TITLE, 26, Color("#fbf7ee"), true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)

	var message := UiKit.wrap(MESSAGE, 12, Color(0.97, 0.93, 0.86, 0.88))
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(message)

	var rule := ColorRect.new()
	rule.color = Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.28)
	rule.custom_minimum_size = Vector2(0, 1)
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(rule)

	var detail := UiKit.wrap(DETAIL, 9, Color(0.97, 0.93, 0.86, 0.64))
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(detail)
	return card
