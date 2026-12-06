extends SceneTree

## Kiểm tra mã mời 6 ký tự: đủ 3 nhóm ký tự, không trùng, phân biệt hoa/thường,
## chống tự mời, liên kết một lần, ẩn ô nhập sau khi liên kết, không phát INK.

var checks: Dictionary = {}
var app_ref: Node = null


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_generation()
	_uniqueness()
	_linking()
	await _ui()
	_i18n()
	var failed := 0
	for key in checks.keys():
		if not bool(checks[key]):
			failed += 1
			print("INVITE_CODE_FAIL " + str(key))
	print("INVITE_CODE_SMOKE total=%d failed=%d" % [checks.size(), failed])
	quit(0 if failed == 0 else 1)


func _generation() -> void:
	var ok_format := true
	var seen: Dictionary = {}
	var collisions := 0
	for i in 3000:
		var code := InviteCode.random_code()
		if code.length() != 6 or not InviteCode.is_valid(code):
			ok_format = false
		if seen.has(code):
			collisions += 1
		seen[code] = true
	_check("format_3000_all_groups", ok_format)
	_check("format_3000_no_collision", collisions == 0)
	_check("rejects_short", not InviteCode.is_valid("Ab3xY"))
	_check("rejects_all_digits", not InviteCode.is_valid("123456"))
	_check("rejects_all_upper", not InviteCode.is_valid("ABCDEF"))
	_check("rejects_symbols", not InviteCode.is_valid("Ab3xY!"))

	var counter := [0]
	var retried := InviteCode.generate_unique(func(_candidate: String) -> bool:
		counter[0] += 1
		return counter[0] <= 50
	)
	_check("retries_until_free", InviteCode.is_valid(retried) and int(counter[0]) == 51)
	_check("bounded_attempts", InviteCode.generate_unique(func(_candidate: String) -> bool: return true, 8) == "")


func _uniqueness() -> void:
	var state := InviteState.new()
	state.persist_enabled = false
	state.initialize(null, null)
	var codes: Dictionary = {}
	var ok := true
	for i in 800:
		var account := "acct_%d" % i
		var code := state.personal_code(account)
		if not InviteCode.is_valid(code) or codes.has(code):
			ok = false
		codes[code] = true
		if state.account_for_code(code) != account:
			ok = false
	_check("unique_800_accounts", ok and codes.size() == 800)
	_check("personal_code_stable", state.personal_code("acct_0") == state.personal_code("acct_0"))

	var mirror := InviteState.new()
	mirror.persist_enabled = false
	mirror.initialize(null, null)
	mirror.code_index = state.code_index.duplicate(true)
	mirror.account_codes = state.account_codes.duplicate(true)
	var after_reload := true
	for i in 200:
		var code := mirror.personal_code("reload_%d" % i)
		if state.code_index.has(code) or not InviteCode.is_valid(code):
			after_reload = false
	_check("reload_avoids_existing_codes", after_reload)

	var case_state := InviteState.new()
	case_state.persist_enabled = false
	case_state.initialize(null, null)
	var upper_reg := case_state.register_code("Ab3xY9", "case_a")
	var lower_reg := case_state.register_code("ab3Xy9", "case_b")
	_check("case_sensitive_register", upper_reg == "Ab3xY9" and lower_reg == "ab3Xy9")
	_check("case_sensitive_lookup",
		case_state.account_for_code("Ab3xY9") == "case_a"
		and case_state.account_for_code("ab3Xy9") == "case_b")
	_check("case_wrong_owner_rejected", case_state.account_for_code("AB3XY9") == "")
	_check("duplicate_code_rejected", case_state.register_code("Ab3xY9", "case_c") == "")
	_check("invalid_code_rejected", case_state.register_code("abcdef", "case_d") == "")


func _linking() -> void:
	var state := InviteState.new()
	state.persist_enabled = false
	state.initialize(null, null)
	var owner_code := state.personal_code("owner_x")
	var self_link: Dictionary = state.link("owner_x", owner_code)
	_check("self_invite_blocked", str(self_link.get("code", "")) == "self_invite")
	var short_link: Dictionary = state.link("fresh_y", "abc")
	_check("bad_format_message", str(short_link.get("code", "")) == "bad_format")
	var unknown: Dictionary = state.link("fresh_y", "Zz9Qq1")
	_check("unknown_blocked", str(unknown.get("code", "")) == "not_found")
	var first: Dictionary = state.link("guest_y", owner_code)
	_check("first_link_ok", bool(first.get("ok", false)) and state.inviter_for("guest_y") == "owner_x")
	var second: Dictionary = state.link("guest_y", state.personal_code("other_z"))
	_check("single_link_only", str(second.get("code", "")) == "already_linked")
	var invitee_code := state.personal_code("guest_y")
	var cycle: Dictionary = state.link("owner_x", invitee_code)
	_check("cycle_blocked", str(cycle.get("code", "")) == "cycle")
	_check("no_commission_on_link", state.commissions.is_empty())
	_check("summary_zero_ink", is_equal_approx(float(state.summary("owner_x").get("available_ink", -1.0)), 0.0))

	_check("legacy_alias_rejected", state.register_code("INK-LEGACY", "legacy_owner").is_empty())
	_check("legacy_alias_not_indexed", state.account_for_code("ink-legacy").is_empty())
	var legacy_link: Dictionary = state.link("legacy_guest", "ink-legacy")
	_check("legacy_alias_link_rejected", str(legacy_link.get("code", "")) == "bad_format")

	var commission: Dictionary = state.record_purchase(
		"guest_y", {"id": "s1", "title": "Truyện Thử"}, {"id": "c1", "index": 1}, "UP-INV-1", 100.0
	)
	_check("commission_is_1pct_pending",
		is_equal_approx(float(commission.get("commission_ink", 0.0)), 1.0)
		and str(commission.get("status", "")) == InviteState.STATUS_PENDING)
	_check("commission_has_90d_hold",
		int(commission.get("release_at", 0)) == int(commission.get("created_at", 0)) + InviteState.LOCK_SECONDS)


func _ui() -> void:
	var scene: PackedScene = load("res://main.tscn")
	var root_node := scene.instantiate()
	get_root().add_child(root_node)
	await process_frame
	await process_frame
	var app: Node = root_node
	app_ref = app
	var invite: Variant = app.get("invite")
	invite.persist_enabled = false
	invite.links.clear()
	invite.commissions.clear()
	var uid := str(app.get("current_user_id"))
	app.show_profile()
	for i in 3:
		await process_frame

	var input := _find(app, "InviteCodeInput")
	_check("profile_has_input_when_unlinked", input != null)
	_check("profile_hides_own_code", _find(app, "InvitePersonalCode") == null)

	invite.register_code("Zt5Wq8", "friend_account")
	var linked: Dictionary = invite.link(uid, "Zt5Wq8")
	_check("ui_link_ok", bool(linked.get("ok", false)))
	app.show_profile()
	for i in 4:
		await process_frame
	input = _find(app, "InviteCodeInput")
	var linked_label := _find(app, "InviteLinkedCode")
	_check("input_hidden_after_link", input == null)
	_check("linked_code_shown", linked_label != null and str(linked_label.get("text")) == "Zt5Wq8")
	_check("own_code_still_hidden", _find(app, "InvitePersonalCode") == null)


func _i18n() -> void:
	var previous := AppLanguage.code()
	# Đổi cả cài đặt ứng dụng: listener ngôn ngữ dựng lại màn hình và đọc lại
	# app_language từ store, nên chỉ gọi set_code sẽ bị kéo về mã cũ.
	if app_ref != null:
		app_ref.store.settings["app_language"] = "en"
	AppLanguage.set_code("en")
	_check("en_format_message",
		AppLanguage.t("Mã mời phải đúng 6 ký tự, gồm chữ hoa, chữ thường và chữ số.").begins_with("An invite code"))
	_check("en_placeholder", AppLanguage.t("Ví dụ: Kx7Qm2") == "Example: Kx7Qm2")
	if app_ref != null:
		app_ref.store.settings["app_language"] = "ja"
	AppLanguage.set_code("ja")
	_check("ja_format_message",
		AppLanguage.t("Mã mời phải đúng 6 ký tự, gồm chữ hoa, chữ thường và chữ số.").contains("招待コード"))
	if app_ref != null:
		app_ref.store.settings["app_language"] = previous
	AppLanguage.set_code(previous)
	_check("code_string_not_translated", AppLanguage.t("Ab3xY9") == "Ab3xY9")


func _check(key: String, ok: bool) -> void:
	checks[key] = ok


func _find(node: Node, wanted: String) -> Node:
	if node.name == wanted:
		return node
	for child in node.get_children():
		var hit := _find(child, wanted)
		if hit != null:
			return hit
	return null
