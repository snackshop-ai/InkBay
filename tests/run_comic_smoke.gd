extends SceneTree

## Chạy các bài smoke thuần (không đụng user://) bằng:
## Summer.exe --headless --path <project> -s res://tests/run_comic_smoke.gd

const SUITES := {
	"comic": "res://tests/comic_smoke.gd",
	"translator": "res://tests/translator_marketplace_smoke.gd",
	"read_stats": "res://tests/read_stats_smoke.gd",
	"publish_report": "res://tests/publish_report_smoke.gd",
	"publish_format": "res://tests/publish_format_smoke.gd",
	"story_chat": "res://tests/story_chat_smoke.gd",
	"waitlist_hiring": "res://tests/waitlist_hiring_smoke.gd",
	"wallet_withdrawal": "res://tests/wallet_withdrawal_smoke.gd",
	"pi_deposit": "res://tests/pi_deposit_smoke.gd",
	"wallet_role_gateway": "res://tests/wallet_role_gateway_smoke.gd",
	"stake_self_block": "res://tests/stake_self_block_smoke.gd",
	"explore": "res://tests/explore_smoke.gd",
	"notifications": "res://tests/notification_smoke.gd",
	"library": "res://tests/library_smoke.gd",
	"creator_overview": "res://tests/creator_overview_smoke.gd",
	"escrow_once": "res://tests/escrow_once_smoke.gd",
	"creator_works": "res://tests/creator_works_smoke.gd",
	"creator_translation": "res://tests/creator_translation_smoke.gd",
	"translator_portal": "res://tests/translator_portal_smoke.gd",
	"translation_hub": "res://tests/translation_hub_smoke.gd",
	"creator_nft": "res://tests/creator_nft_smoke.gd",
	"story_detail": "res://tests/story_detail_smoke.gd",
	"edit_story": "res://tests/edit_story_smoke.gd",
	"write_chapter": "res://tests/write_chapter_smoke.gd",
	"language_exam": "res://tests/language_exam_smoke.gd",
	"settlement_math": "res://tests/settlement_math_smoke.gd",
	"cert_bank_coverage": "res://tests/cert_bank_coverage_smoke.gd",
	"report_center_panel": "res://tests/report_center_panel_smoke.gd",
	"translation_report_routing": "res://tests/translation_report_routing_smoke.gd"
}


func _init() -> void:
	var total_failed := 0
	var names: Array = SUITES.keys()
	names.sort()
	# Cho phep loc: ... -s res://tests/run_comic_smoke.gd -- <suite_name> [<suite_name> ...]
	var requested: PackedStringArray = []
	for arg in OS.get_cmdline_user_args():
		var s := str(arg)
		if s == "--" or s.begins_with("res://"):
			continue
		requested.append(s)
	for name in names:
		if not requested.is_empty() and name not in requested:
			continue
		var script: Script = load(str(SUITES[name]))
		if script == null or not script.can_instantiate():
			print("SUITE %s :: LOAD_FAILED" % name)
			total_failed += 1
			continue
		var test: RefCounted = script.new()
		if test == null:
			print("SUITE %s :: NEW_FAILED" % name)
			total_failed += 1
			continue
		var result: Dictionary = test.run()
		var failed := int(result.get("smoke_failed_count", 999))
		print("SUITE %s total=%d failed=%d passed=%s" % [name, int(result.get("smoke_total", 0)), failed, str(result.get("smoke_passed", false))])
		if failed > 0:
			total_failed += 1
			for key in result.keys():
				if str(key).begins_with("failed_"):
					print("  FAIL ", key, " :: ", result[key])
	print("SMOKE_SUITES_FAILED=", total_failed)
	quit(0)
