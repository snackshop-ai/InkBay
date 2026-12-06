extends SceneTree

## Kiem tra don SIM 61 tai khoản moi va co che thang cap kiem duyet dan loi vao
## ModeratorRankEngine (khong dat tier tay). Xong don tep tam trong user://.

const LAB := preload("res://scripts/simulation_lab_state.gd")

var _fails := 0


func _check(name: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		print("PASS ", name)
	else:
		_fails += 1
		print("FAIL ", name, " :: ", detail)


func _init() -> void:
	call_deferred("_run")


func _switch(app: Node, account_id: String) -> void:
	app._switch_sandbox_account(account_id)
	for i in 4:
		await process_frame


func _run() -> void:
	var lab = LAB.new()
	lab.reset_simulation()
	_check("roster_61", lab.accounts.size() == 61, lab.accounts.size())
	_check("order_61", lab.account_order.size() == 61, lab.account_order.size())
	var counts := {}
	for id in lab.accounts.keys():
		var role := str((lab.accounts[id] as Dictionary).get("primary_role", ""))
		counts[role] = int(counts.get(role, 0)) + 1
	_check("moderators_25", int(counts.get("moderator", 0)) == 25, counts)
	_check("reviewers_25", int(counts.get("reviewer", 0)) == 25, counts)
	_check("capital_balanced", bool(lab.reconcile().get("balanced", false)))
	_check("self_check_ok", bool(lab.self_check().get("ok", false)), lab.self_check().get("errors", []))
	var tier2 := 0
	var tier3 := 0
	for index in range(11, 21):
		var id := "moderator_vi_%02d" % index
		var row: Dictionary = lab.accounts.get(id, {})
		if row.is_empty():
			_check("missing_" + id, false, "id not in roster")
			continue
		var native_status: Dictionary = row.get("native_status", {})
		var ok_cert := str(native_status.get("vi", "")) == "ACTIVE" and (row.get("moderator_languages", []) as Array).has("vi") and float((row.get("wallet", {}) as Dictionary).get("available", 0.0)) == 2000.0
		_check("vi_%02d_cert_and_ink" % index, ok_cert, row)
		var tier := int(row.get("moderator_tier", 1))
		if tier == 2:
			tier2 += 1
		elif tier == 3:
			tier3 += 1
	_check("seven_tier_two", tier2 == 7, tier2)
	_check("three_tier_three", tier3 == 3, tier3)
	for index in range(1, 4):
		var id := "moderator_en_%02d" % index
		var row: Dictionary = lab.accounts.get(id, {})
		var ok := not row.is_empty() and str((row.get("native_status", {}) as Dictionary).get("en", "")) == "ACTIVE" and (row.get("moderator_languages", []) as Array).has("en") and int(row.get("moderator_tier", 1)) == 1 and float((row.get("wallet", {}) as Dictionary).get("available", 0.0)) == 2000.0
		_check("en_moderator_%02d" % index, ok, row)
	for index in range(11, 21):
		var id := "reviewer_vi_%02d" % index
		var row: Dictionary = lab.accounts.get(id, {})
		var ok := not row.is_empty() and (row.get("reviewer_languages", []) as Array).has("vi") and str((row.get("native_status", {}) as Dictionary).get("vi", "")) == "ACTIVE" and float((row.get("wallet", {}) as Dictionary).get("available", 0.0)) == 2000.0
		_check("vi_reviewer_%02d" % index, ok, row)
	for index in range(1, 4):
		var id := "reviewer_en_%02d" % index
		var row: Dictionary = lab.accounts.get(id, {})
		var ok := not row.is_empty() and (row.get("reviewer_languages", []) as Array).has("en") and str((row.get("native_status", {}) as Dictionary).get("en", "")) == "ACTIVE" and float((row.get("wallet", {}) as Dictionary).get("available", 0.0)) == 2000.0
		_check("en_reviewer_%02d" % index, ok, row)
	_probe_promotion_mechanism()
	await _probe_app_rank_seeding()
	print("PROBE_FAILED=", _fails)
	quit(0 if _fails == 0 else 1)


func _probe_promotion_mechanism() -> void:
	var rank := ModeratorRankState.new()
	rank.save_path = "user://inkbay_sandbox/probe_rank_tiers.json"
	var now := int(Time.get_unix_time_from_system())
	rank.set_user("sim_probe_t2")
	var index := 0
	while rank.tier() < 2 and index < 80:
		rank.record_resolution("probe-t2-%d" % index, rank.tier(), ReportCenterTypes.VERDICT_VIOLATION, ReportCenterTypes.VERDICT_VIOLATION, true, now - (80 - index) * 86400)
		index += 1
	_check("engine_promotes_to_tier2", rank.tier() == 2 and index == 15, "tier=%d cases=%d" % [rank.tier(), index])
	rank.set_user("sim_probe_t3")
	index = 0
	while rank.tier() < 3 and index < 80:
		rank.record_resolution("probe-t3-%d" % index, rank.tier(), ReportCenterTypes.VERDICT_VIOLATION, ReportCenterTypes.VERDICT_VIOLATION, true, now - (80 - index) * 86400)
		index += 1
	_check("engine_promotes_to_tier3", rank.tier() == 3 and index == 35, "tier=%d cases=%d" % [rank.tier(), index])
	_check("tier3_history_events", rank.recent_events(12).size() >= 2, rank.recent_events(12))
	var dir := DirAccess.open("user://inkbay_sandbox")
	if dir != null:
		dir.remove("probe_rank_tiers.json")


func _probe_app_rank_seeding() -> void:
	var scene: PackedScene = load("res://main.tscn")
	var app: Node = scene.instantiate()
	get_root().add_child(app)
	for i in 5:
		await process_frame
	for id in ["moderator_vi_11", "moderator_vi_17", "moderator_vi_18", "moderator_vi_20", "moderator_en_01", "moderator_dung"]:
		await _switch(app, id)
		var row: Dictionary = app.simulation_lab.accounts[id]
		var expected := int(row.get("moderator_tier", 1))
		_check("app_rank_%s" % id, int(app.moderator_rank.tier()) == expected, "tier=%d expected=%d" % [app.moderator_rank.tier(), expected])
		if expected > 1:
			var has_promo := false
			for ev in app.moderator_rank.recent_events(12):
				if str((ev as Dictionary).get("type", "")) == "promotion":
					has_promo = true
			_check("app_promotion_event_%s" % id, has_promo, "no promotion event in history")
		var langs: Array = row.get("moderator_languages", [])
		if not langs.is_empty():
			_check("app_moderator_cert_%s" % id, app.moderator_cert.has_active_for(str(langs[0])))
		_check("app_wallet_%s" % id, is_equal_approx(float(app.wallet_state.available_leaf), 2000.0), app.wallet_state.available_leaf)
		_check("app_role_gate_%s" % id, str(app.current_user_id) == "sim_" + id, app.current_user_id)
	app.queue_free()
	await process_frame
	_wipe_sandbox()


func _wipe_sandbox() -> void:
	DirAccess.remove_absolute("user://inkbay_sandbox")
