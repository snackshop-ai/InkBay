extends SceneTree


func _init() -> void:
	var failures := 0
	AppLanguage.set_code("en")
	failures += _expect("pattern: reputation", AppLanguage.t("Uy tín 12 · 3 truyện"), "Reputation 12 · 3 stories")
	failures += _expect("template: reputation", AppLanguage.tf("Uy tín %d · %d truyện", [12, 3]), "Reputation 12 · 3 stories")
	failures += _expect("countdown prefix", AppLanguage.t("Còn ") + "2d 03h", "Ends in 2d 03h")
	failures += _expect("pattern: chapters", AppLanguage.t("12/48 chương"), "12/48 chapters")
	failures += _expect("pattern: percent", AppLanguage.t("Tác giả Hana · Chia 60% · 30 ngày"), "Author Hana · Split 60% · 30 days")
	failures += _expect("plain", AppLanguage.t("Ngôn ngữ đã có dịch giả"), "Language already has a translator")
	failures += _expect("unknown stays vietnamese", AppLanguage.t("Chuỗi hoàn toàn mới"), "Chuỗi hoàn toàn mới")
	AppLanguage.set_code("vi")
	failures += _expect("vi untouched", AppLanguage.t("Uy tín 12 · 3 truyện"), "Uy tín 12 · 3 truyện")
	if failures == 0:
		print("I18N_PATTERN_OK")
	else:
		print("I18N_PATTERN_FAIL %d" % failures)
	quit(0 if failures == 0 else 1)


func _expect(label: String, got: String, want: String) -> int:
	if got == want:
		return 0
	print("FAIL %s\n  got:  %s\n  want: %s" % [label, got, want])
	return 1
