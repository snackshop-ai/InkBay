extends SceneTree

## Chay mot suite smoke duy nhat:
## Summer.exe --headless --path <project> -s res://tests/run_one_smoke.gd -- res://tests/foo.gd


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var path := str(args[0]) if args.size() > 0 else "res://tests/unlimited_reporters_cases.gd"
	var script: Script = load(path)
	if script == null:
		print("LOAD_FAILED ", path)
		quit(2)
		return
	var test: RefCounted = script.new()
	var result: Dictionary = test.run()
	for key in result.keys():
		print("%s = %s" % [key, str(result[key])])
	print("FAILED=", int(result.get("smoke_failed_count", result.get("probe_failed_count", 999))))
	quit(0)
