class_name AppLanguageExtra
extends RefCounted

# Từ điển tiếng Anh bổ sung, tách theo từng khu vực màn hình để dễ bảo trì.
# Khóa là chuỗi gốc tiếng Việt trong mã nguồn; giá trị là bản tiếng Anh. Bản
# tiếng Anh này là gốc để dịch tiếp sang 12 ngôn ngữ ưu tiên và các ngôn ngữ
# khác, nên mọi khóa mới phải giữ nguyên %s / %d / %.2f của chuỗi gốc.

const Parts := [
	preload("res://scripts/i18n/en_fixes.gd"),
	preload("res://scripts/i18n/en_data.gd"),
	preload("res://scripts/i18n/en_translator_center.gd"),
	preload("res://scripts/i18n/en_studio.gd"),
	preload("res://scripts/i18n/en_reader.gd"),
	preload("res://scripts/i18n/en_comic.gd"),
	preload("res://scripts/i18n/en_write_chapter.gd"),
	preload("res://scripts/i18n/en_story.gd"),
	preload("res://scripts/i18n/en_edit_story.gd"),
	preload("res://scripts/i18n/en_staking.gd"),
	preload("res://scripts/i18n/en_story_detail.gd"),
	preload("res://scripts/i18n/en_library.gd"),
	preload("res://scripts/i18n/en_assessment.gd"),
	preload("res://scripts/i18n/en_publish.gd"),
	preload("res://scripts/i18n/en_report_center.gd"),
	preload("res://scripts/i18n/en_certificates.gd"),
	preload("res://scripts/i18n/en_misc.gd"),
	preload("res://scripts/i18n/en_wallet_ledger.gd"),
	preload("res://scripts/i18n/en_wallet_ledger_types.gd"),
	preload("res://scripts/i18n/en_badges.gd"),
	preload("res://scripts/i18n/en_gap.gd"),
	preload("res://scripts/i18n/en_ui_tail.gd"),
	preload("res://scripts/i18n/en_units.gd"),
	preload("res://scripts/i18n/en_modules.gd"),
	preload("res://scripts/i18n/en_help.gd"),
	preload("res://scripts/i18n/en_whitepaper.gd"),
	preload("res://scripts/i18n/en_invite.gd"),
	preload("res://scripts/i18n/en_roles.gd"),
	preload("res://scripts/i18n/en_auto.gd"),
	preload("res://scripts/i18n/en_translation_report.gd"),
	preload("res://scripts/i18n/en_simulation_lab.gd"),
]


static func parts() -> Array:
	var out: Array = []
	for part in Parts:
		out.append(part.MAP)
	return out
