class_name TranslationHubData
extends RefCounted

## Cổng Dịch thuật 2 vai trò trong khu vực Sáng tác (InkBay).
## Tab Dịch thuật chỉ hiện 2 nút vai trò; chạm vào một nút sẽ mở màn hình
## tương ứng, không bung nội dung ngay bên dưới tab.
## Kinh tế khép kín 100 INK = 1 Pi: phần này chỉ điều hướng, không tạo INK.

const ROLE_AUTHOR := "author"
const ROLE_PORTAL := "portal"

const SCREEN_CREATOR := "creator_translation"
const SCREEN_PORTAL := "translator_portal"

const CARD_TITLES := {
	ROLE_AUTHOR: "Dành cho tác giả",
	ROLE_PORTAL: "Dành cho dịch giả và độc giả"
}

const SCREEN_BY_ROLE := {
	ROLE_AUTHOR: SCREEN_CREATOR,
	ROLE_PORTAL: SCREEN_PORTAL
}


static func card_title(role_key: String) -> String:
	return str(CARD_TITLES.get(role_key, ""))


static func screen_for(role_key: String) -> String:
	return str(SCREEN_BY_ROLE.get(role_key, ""))
