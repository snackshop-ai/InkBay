extends SceneTree

## Probe khoi dong sach: sau khi go seed, ung dung phai mo duoc moi man o trang
## thai null/empty va co che doi vai SIM van duoc noi dung that.

var _fails := 0


func _init() -> void:
	call_deferred("_run")


func _check(name: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		print("PASS ", name)
	else:
		_fails += 1
		print("FAIL ", name, " :: ", detail)


func _run() -> void:
	var scene: PackedScene = load("res://main.tscn")
	var app := scene.instantiate()
	get_root().add_child(app)
	for i in range(6):
		await process_frame
	var expected_tabs := ["explore", "library", "studio", "wallet", "profile"]
	_check("boot_opens_explore", str(app.active_tab) == "explore" and str(app.nav_key) == "tab:explore", app.nav_key)
	_check("all_five_tabs_registered", app.tab_items.size() == expected_tabs.size(), app.tab_items.keys())
	for tab in expected_tabs:
		_check("tab_registered_%s" % tab, app.tab_items.has(tab), app.tab_items.keys())
		app.go_tab(tab)
		await process_frame
		_check("pi_root_tab_%s" % tab, str(app.active_tab) == tab and str(app.nav_key) == "tab:" + tab, app.nav_key)
	_check("pi_test_safety_preserved", bool(app.pi_test_mode) and not app.report_center.local_mutations_enabled and not app.wallet_state.persist_enabled)
	app.go_tab("profile")
	await process_frame
	var before_locked_detail_key := str(app.nav_key)
	app.show_publish_story()
	await process_frame
	_check("pi_test_detail_keeps_root_navigation", str(app.nav_key) == before_locked_detail_key and str(app.current_mode) == "tab")
	_check("no_seed_stories", app.store.stories.is_empty(), app.store.stories.size())
	_check("no_seed_comics", app.store.comics().is_empty(), app.store.comics().size())
	_check("image_spec_kept", app.store.comic_image_spec().has("target_width"), app.store.comic_image_spec())
	for step in [
		["home", func() -> void: app.show_home()],
		["explore", func() -> void: app.show_explore()],
		["discover", func() -> void: app.show_discover()],
		["library", func() -> void: app.show_library()],
		["studio", func() -> void: app.show_studio()],
		["publish_story", func() -> void: app.show_publish_story()],
		["report_center", func() -> void: app.show_report_center()],
		["translator_center", func() -> void: app.show_translator_center()],
		["wallet", func() -> void: app.show_wallet_tab()],
		["profile", func() -> void: app.show_profile()]
	]:
		(step[1] as Callable).call()
		await process_frame
		var view: Control = app.current_view
		_check("screen_%s" % str(step[0]), view != null and view.get_child_count() > 0, view)
		if str(step[0]) == "profile" and view != null:
			_check("profile_shows_standard_sections", view.find_child("SettingsBlock", true, false) != null)
			var pi_login: Node = view.find_child("PiLoginButton", true, false)
			var pi_account: Node = view.find_child("PiAccountPill", true, false)
			_check("profile_has_pi_auth_entry", pi_login is Button or pi_account != null, pi_login)
			if pi_login is Button:
				var login_button := pi_login as Button
				_check("profile_pi_login_button_is_explicit", login_button.text.to_lower().contains("pi"), login_button.text)
				_check("profile_pi_login_button_wired", login_button.pressed.get_connections().size() > 0)
	# Doi vai SIM: tac gia vao ung dung that.
	app.simulation_lab.initialize()
	var author_id := "author_anh"
	if not app.simulation_lab.accounts.has(author_id):
		for key in app.simulation_lab.accounts.keys():
			if str((app.simulation_lab.accounts[key] as Dictionary).get("primary_role", "")) == "author":
				author_id = str(key)
				break
	app._switch_sandbox_account(author_id)
	await process_frame
	_check("sim_switch_identity", str(app.current_user_id) == "sim_" + author_id, app.current_user_id)
	_check("sim_account_selected", str(app.simulation_lab.current_account_id) == author_id, app.simulation_lab.current_account_id)
	var view: Control = app.current_view
	_check("sim_screen_alive", view != null and view.get_child_count() > 0, view)
	print("PROBE_FAILED=", _fails)
	quit(0)
