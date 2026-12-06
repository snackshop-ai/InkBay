extends SceneTree

const Gateway = preload("res://scripts/mobile/role_gateway_components.gd")

var failures: Array = []

func _check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else (" :: " + str(detail))))
	if not ok:
		failures.append(name)

func _init() -> void:
	call_deferred("_run")

func _switch(app: Node, account_id: String) -> void:
	app._switch_sandbox_account(account_id)
	for i in 4:
		await process_frame

func _run() -> void:
	var scene: PackedScene = load("res://main.tscn")
	var app: Node = scene.instantiate()
	get_root().add_child(app)
	for i in 5:
		await process_frame
	var original := str(app.simulation_lab.current_account_id)
	var reviewer_ids: Array = []
	for id in app.simulation_lab.account_order:
		var row: Dictionary = app.simulation_lab.accounts[id]
		if str(row.get("primary_role", "")) == "reviewer":
			reviewer_ids.append(id)
	_check("reviewer_account_count_25", reviewer_ids.size() == 25, reviewer_ids.size())
	_check("has_thanh", reviewer_ids.has("reviewer_thanh"))
	_check("has_binh", reviewer_ids.has("reviewer_binh"))
	var vi_others := 0
	var wallets_ok := true
	for id in reviewer_ids:
		var row: Dictionary = app.simulation_lab.accounts[id]
		var wallet: Dictionary = row.get("wallet", {})
		if not is_equal_approx(float(wallet.get("available", 0.0)), 2000.0):
			wallets_ok = false
		if id == "reviewer_thanh" or id == "reviewer_binh":
			continue
		if row.get("reviewer_languages", []) == ["vi"] and row.get("native_languages", []) == ["vi"]:
			vi_others += 1
	_check("twenty_vi_reviewers_plus_thanh", vi_others == 20, vi_others)
	_check("sim_accounts_2000_ink", wallets_ok)

	await _switch(app, "reviewer_thanh")
	_check("thanh_evaluation_cert_vi", app.evaluation_cert.status_for("vi") == "ACTIVE")
	_check("thanh_reviewer_cert_vi", app.reviewer_cert.status_for("vi") == "ACTIVE")
	_check("thanh_native_vi", app.language_exam.native_evidence_status("vi") == "ACTIVE")
	_check("thanh_gateway_open", bool(Gateway._role_open(app, "reviewer")))
	_check("thanh_no_conflict", app.store.reviewer_conflict_reason().is_empty())
	_check("thanh_eligible_vi", bool(app.store.translator_reviewer_status("vi").get("eligible", false)))
	_check("thanh_wallet_2000", is_equal_approx(float(app.wallet_state.available_leaf), 2000.0), app.wallet_state.available_leaf)

	await _switch(app, "reviewer_binh")
	_check("binh_evaluation_cert_en", app.evaluation_cert.status_for("en") == "ACTIVE")
	_check("binh_not_vi", not app.evaluation_cert.has_active_for("vi"))
	_check("binh_reviewer_cert_en", app.reviewer_cert.status_for("en") == "ACTIVE")
	_check("binh_native_en", app.language_exam.native_evidence_status("en") == "ACTIVE")
	_check("binh_gateway_open", bool(Gateway._role_open(app, "reviewer")))
	_check("binh_eligible_en", bool(app.store.translator_reviewer_status("en").get("eligible", false)))
	_check("binh_ineligible_vi", not bool(app.store.translator_reviewer_status("vi").get("eligible", false)))
	_check("binh_wallet_2000", is_equal_approx(float(app.wallet_state.available_leaf), 2000.0), app.wallet_state.available_leaf)

	var all_open := true
	var all_eligible := true
	var all_wallets := true
	var roster_notes: Array = []
	for id in reviewer_ids:
		await _switch(app, id)
		var row: Dictionary = app.simulation_lab.accounts[id]
		var lang := "vi"
		var langs: Array = row.get("reviewer_languages", [])
		if not langs.is_empty():
			lang = str(langs[0])
		var open_ok := bool(Gateway._role_open(app, "reviewer"))
		var eligible_ok := bool(app.store.translator_reviewer_status(lang).get("eligible", false))
		if not open_ok:
			all_open = false
			roster_notes.append(str(id) + ":gate")
		if not eligible_ok:
			all_eligible = false
			roster_notes.append(str(id) + ":" + lang)
		if not is_equal_approx(float(app.wallet_state.available_leaf), 2000.0):
			all_wallets = false
			roster_notes.append(str(id) + ":ink=" + str(app.wallet_state.available_leaf))
	_check("all_reviewers_role_open", all_open, roster_notes)
	_check("all_reviewers_eligible_own_language", all_eligible, roster_notes)
	_check("all_reviewers_wallet_2000", all_wallets, roster_notes)

	await _switch(app, "reviewer_thanh")
	app.show_review_center("vi")
	for i in 3:
		await process_frame
	_check("review_center_opens_for_thanh", app.current_view != null and str(app.current_mode) == "detail", app.current_mode)
	await _switch(app, "reviewer_binh")
	app.show_review_center("en")
	for i in 3:
		await process_frame
	_check("review_center_opens_for_binh", app.current_view != null and str(app.current_mode) == "detail", app.current_mode)

	await _switch(app, original)
	print("probe_total = ", 25)
	print("probe_failed_count = ", failures.size())
	print("probe_passed = ", failures.is_empty())
	quit(0)