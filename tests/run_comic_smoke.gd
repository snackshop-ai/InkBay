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
	"explore": "res://tests/explore_smoke.gd",
	"library": "res://tests/library_smoke.gd",
	"creator_overview": "res://tests/creator_overview_smoke.gd",
	"creator_works": "res://tests/creator_works_smoke.gd",
	"creator_translation": "res://tests/creator_translation_smoke.gd",
	"translator_portal": "res://tests/translator_portal_smoke.gd"
}


func _init() -> void:
	var total_failed := 0
	var names: Array = SUITES.keys()
	names.sort()
	for name in names:
		var script: Script = load(str(SUITES[name]))
		if script == null:
			print("SUITE ", name, " :: LOAD_FAILED")
			total_failed += 1
			continue
		var test: RefCounted = script.new()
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
