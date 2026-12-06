extends Control

const RecruitmentFlow = preload("res://scripts/recruitment_flow_state.gd")
const MarketplaceEngine = preload("res://scripts/translator_marketplace_engine.gd")
const MComicReaderView = preload("res://scripts/mobile/m_comic_reader.gd")
const SimulationLabStateScript = preload("res://scripts/simulation_lab_state.gd")
const DeviceProfileScript = preload("res://scripts/presentation/device_profile.gd")
const PresentationStateScript = preload("res://scripts/presentation/presentation_state.gd")
const PresentationRouterScript = preload("res://scripts/presentation/presentation_router.gd")
const DesktopShellScript = preload("res://scripts/presentation/desktop_shell.gd")
const MobileShellScript = preload("res://scripts/presentation/mobile_shell.gd")

const DESIGN := Vector2(390.0, 844.0)
const BEZEL := 12.0

const TAB_TITLES := {
	"explore": "Khám phá",
	"library": "Tủ sách",
	"studio": "Sáng tác",
	"wallet": "Ví",
	"profile": "Hồ sơ"
}

const TAB_NUMBERS := {"explore": "01", "library": "02", "studio": "03", "wallet": "04", "profile": "05"}

var store: NetStore
var read_stats := ReadStatsState.new()
var wallet_state := WalletState.new()
var wallet_vault := WalletVaultState.new()
var invite := InviteState.new()
var pi := PiGatewayState.new()
var pi_deposit_pending: Dictionary = {}
var pi_settled: Dictionary = {}
var story_staking := StoryStakingEngine.new()
var report_center := ReportCenterState.new()
var moderator_rank := ModeratorRankState.new()
var language_assessment := AssessmentState.new()
var translator_cert := TranslatorCertState.new()
var language_exam := LanguageExamState.new()
var moderator_cert := ModeratorCertState.new()
var evaluation_cert := EvaluationCertState.new()
var reviewer_cert := ReviewerCertState.new()
var author_publish: AuthorPublishState
var comic_state: ComicState
var simulation_lab: SimulationLabState = SimulationLabStateScript.new()
var simulation_selected_work := ""
var simulation_selected_chapter := 1
var simulation_selected_translation := ""
var simulation_selected_report := ""
var pi_test_mode := true
var pi_server_wallet: Dictionary = {}
var pi_wallet_loading := false
var pi_wallet_error := ""

var phone: Control
var screen: Control
var content: Control
var nav: Control
var toast_layer: Control
var sheet_layer: Control
var device_profile
var presentation_profile := DeviceProfileScript.DESKTOP
var _presentation_rebuilding := false
# Chiều cao/chiều rộng logic của khung ứng dụng: viewport dọc như điện thoại
# vừa khít 100% (390 × cao theo cửa sổ); máy tính dùng khung rộng theo cửa sổ.
var shell_h := DESIGN.y
var shell_w := DESIGN.x

var current_view: Control
var active_tab := "explore"
var wallet_ledger_filter := WalletVaultTypes.FILTER_ALL
var wallet_ledger_status := InkLedgerTypes.STATUS_ALL
var wallet_show_all_history := false
var wallet_balance_hidden := false
var library_segment := "all"
var studio_section := "dashboard"
var translation_role := "author"
var current_mode := "tab"
var tab_items := {}
var current_user_id := ""
var sandbox_bar: PanelContainer
var sandbox_account_picker: OptionButton
var sandbox_reset_button: Button
var sandbox_reset_time_button: Button
var sandbox_advance_button: Button
var sandbox_platform_balance_button: Button
var sandbox_clock_label: Label
var sandbox_switching := false
var sandbox_wallet_cache: Dictionary = {}
const SANDBOX_ROOT := "user://inkbay_sandbox/"
const PI_TEST_ROOT := "user://inkbay_pi_testnet/"
const SANDBOX_BAR_HEIGHT := 70.0


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PI_TEST_ROOT))
	store = NetStore.new(false, "", "", PI_TEST_ROOT + "net_store.json", false)


func _ready() -> void:
	current_user_id = ""
	_configure_pi_test_paths()
	var now := int(Time.get_unix_time_from_system())
	wallet_state.persist_enabled = false
	wallet_state.initialize(store)
	invite.initialize(store, wallet_state)
	wallet_state.invite_state = invite
	wallet_vault.initialize(wallet_state, store)
	wallet_state.wallet_vault = wallet_vault
	story_staking.initialize(store, wallet_state, false)
	story_staking.simulated_now = now
	wallet_state.story_staking_time = now
	read_stats.initialize(store)
	report_center.local_mutations_enabled = false
	report_center.initialize(store, wallet_state, current_user_id)
	moderator_rank.initialize(current_user_id)
	report_center.set_rank_state(moderator_rank)
	_sync_wallet_vault_role()
	language_assessment.initialize()
	_sync_language_assessment_role()
	if language_assessment.current_user_id != current_user_id:
		language_assessment.set_current_user(current_user_id)
	translator_cert.initialize(current_user_id)
	translator_cert.bind_assessment(language_assessment)
	store.bind_translator_cert(translator_cert)
	language_exam.initialize(current_user_id, false)
	moderator_cert.initialize(current_user_id)
	moderator_cert.bind_assessment(language_assessment)
	moderator_cert.bind_native_exam(language_exam)
	report_center.set_moderator_cert(moderator_cert)
	evaluation_cert.initialize(current_user_id)
	evaluation_cert.migrate_verified_languages(store.legacy_verified_languages())
	evaluation_cert.bind_assessment(language_assessment)
	evaluation_cert.bind_native_exam(language_exam)
	store.bind_evaluation_cert(evaluation_cert)
	reviewer_cert.initialize(current_user_id)
	reviewer_cert.bind_assessment(language_assessment)
	reviewer_cert.bind_native_exam(language_exam)
	reviewer_cert.bind_cert_store(evaluation_cert)
	translator_cert.bind_native_exam(language_exam)
	author_publish = AuthorPublishState.new(wallet_state, store, report_center)
	author_publish.now_override = now
	comic_state = ComicState.new()
	comic_state.save_path = PI_TEST_ROOT + "comic_state.json"
	comic_state.initialize(store, wallet_state, author_publish)
	comic_state.now_offset = 0
	report_center.now_override = now
	wallet_vault.now_override = now
	report_center.set_comic_state(comic_state)
	invite.now_override = now
	moderator_rank.now_override = now
	language_exam.now_override = now
	language_assessment.now_override = now
	report_center.story_removed = Callable(self, "_on_report_story_removed")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Ngôn ngữ giao diện là trạng thái toàn cục: nạp trước khi dựng bất kỳ màn
	# hình nào, và mọi lần đổi ở Hồ sơ đều dựng lại toàn bộ khung + màn hiện tại.
	AiUiTranslator.hydrate(store.settings.get("ui_translation_cache", {}))
	AppLanguage.set_code(str(store.settings.get("app_language", AppLanguage.DEFAULT_CODE)))
	# Tên người không đi qua lớp dịch: giữ nguyên ở mọi appLanguage.
	AppLanguage.register_proper_name(str(store.settings.get("profile_display_name", "")))
	AppLanguage.register_proper_name(str(store.creator_author))
	# Tên truyện, bút danh, tên tác giả và tên riêng trong dữ liệu là nội dung
	# người dùng: đăng ký trước khi dựng màn hình để appLanguage đổi mà tên vẫn
	# nguyên, không bị từ điển giao diện dịch sang ngôn ngữ khác.
	_register_content_names()
	AppLanguage.add_listener(_on_app_language_changed)
	device_profile = DeviceProfileScript.new()
	device_profile.name = "DeviceProfile"
	add_child(device_profile)
	device_profile.connect("profile_changed", Callable(self, "_on_device_profile_changed"))
	device_profile.call("configure", get_viewport())
	var root_bg := ColorRect.new()
	root_bg.color = UiKit.PAPER
	root_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_bg)
	_build_shell()
	_build_content()
	_build_nav()
	_build_overlays()
	show_explore()
	resized.connect(_layout)
	_layout.call_deferred()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tab="):
			go_tab(a.trim_prefix("--tab="))

	# Cổng Pi chỉ có trong bản web: một timer hỏi realm trang xem Pi SDK còn sống
	# không rồi đọc các xác nhận Pi Server API.
	var pi_clock := Timer.new()
	pi_clock.name = "PiGatewayClock"
	pi_clock.wait_time = 0.4
	pi_clock.autostart = true
	pi_clock.timeout.connect(_on_pi_clock)
	add_child(pi_clock)


func _on_device_profile_changed(profile: String) -> void:
	if profile not in ["mobile", "desktop"]:
		return
	var changed := presentation_profile != profile
	presentation_profile = profile
	MobileUi.set_wide_mode(PresentationRouterScript.is_desktop(profile))
	if not changed or phone == null:
		return
	_layout()
	_rebuild_current_screen.call_deferred()


func _configure_pi_test_paths() -> void:
	wallet_state.save_path = PI_TEST_ROOT + "wallet.json"
	wallet_vault.save_path = PI_TEST_ROOT + "wallet_vault.json"
	invite.save_path = PI_TEST_ROOT + "invite.json"
	report_center.save_path = PI_TEST_ROOT + "report_center.json"
	moderator_rank.save_path = PI_TEST_ROOT + "moderator_rank.json"
	language_assessment.save_path = PI_TEST_ROOT + "language_assessment.json"
	language_exam.save_prefix = PI_TEST_ROOT + "language_exam_"
	language_exam.allow_legacy_import = false
	translator_cert.save_prefix = PI_TEST_ROOT + "translator_cert_"
	translator_cert.allow_legacy_import = false
	moderator_cert.save_prefix = PI_TEST_ROOT + "moderator_cert_"
	moderator_cert.allow_legacy_import = false
	evaluation_cert.save_prefix = PI_TEST_ROOT + "evaluation_cert_"
	evaluation_cert.allow_legacy_import = false
	reviewer_cert.save_prefix = PI_TEST_ROOT + "reviewer_cert_"
	reviewer_cert.allow_legacy_import = false


func _register_content_names() -> void:
	var buckets: Array = [store.stories, store.chapters, store.custom_stories, store.reports]
	if comic_state != null:
		buckets.append(comic_state.published)
	for bucket in buckets:
		_register_names_from(bucket)


func _register_names_from(data: Variant) -> void:
	if typeof(data) == TYPE_DICTIONARY:
		var dict: Dictionary = data
		for key in dict.keys():
			var field := str(key).to_lower()
			var value: Variant = dict[key]
			if typeof(value) == TYPE_DICTIONARY or typeof(value) == TYPE_ARRAY:
				_register_names_from(value)
				continue
			if field.contains("title") or field.contains("author") or field.contains("pen_name") \
					or field.contains("display_name") or field.contains("username") or field.contains("handles"):
				AppLanguage.register_proper_name(str(value))
	elif typeof(data) == TYPE_ARRAY:
		for item in (data as Array):
			_register_names_from(item)


func _ensure_sandbox_directory() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SANDBOX_ROOT))


func _sandbox_safe_id(value: String) -> String:
	var safe := ""
	for index in value.length():
		var ch := value.substr(index, 1)
		if (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == "_" or ch == "-":
			safe += ch
		else:
			safe += "_"
	return safe if not safe.is_empty() else "anonymous"


func _configure_sandbox_paths(account_id: String) -> void:
	_ensure_sandbox_directory()
	var safe := _sandbox_safe_id(account_id)
	wallet_state.save_path = SANDBOX_ROOT + "wallet_%s.json" % safe
	wallet_state.simulation_user_id = "sim_" + account_id
	wallet_vault.save_path = SANDBOX_ROOT + "wallet_vault_%s.json" % safe
	invite.save_path = SANDBOX_ROOT + "invite_codes.json"
	report_center.save_path = SANDBOX_ROOT + "report_center.json"
	moderator_rank.save_path = SANDBOX_ROOT + "moderator_rank.json"
	language_assessment.save_path = SANDBOX_ROOT + "language_assessment.json"
	language_exam.save_prefix = SANDBOX_ROOT + "language_exam_"
	language_exam.allow_legacy_import = false
	translator_cert.save_prefix = SANDBOX_ROOT + "translator_cert_"
	translator_cert.allow_legacy_import = false
	moderator_cert.save_prefix = SANDBOX_ROOT + "moderator_cert_"
	moderator_cert.allow_legacy_import = false
	evaluation_cert.save_prefix = SANDBOX_ROOT + "evaluation_cert_"
	evaluation_cert.allow_legacy_import = false
	reviewer_cert.save_prefix = SANDBOX_ROOT + "reviewer_cert_"
	reviewer_cert.allow_legacy_import = false


func _simulation_wallet_for(user_id: String) -> Variant:
	if user_id == current_user_id:
		return wallet_state
	if not user_id.begins_with("sim_"):
		return null
	var account_id := user_id.trim_prefix("sim_")
	if not simulation_lab.accounts.has(account_id):
		return null
	if sandbox_wallet_cache.has(user_id):
		return sandbox_wallet_cache[user_id]
	var remote_wallet := WalletState.new()
	remote_wallet.save_path = SANDBOX_ROOT + "wallet_%s.json" % _sandbox_safe_id(account_id)
	remote_wallet.simulation_user_id = user_id
	remote_wallet.initialize(store)
	remote_wallet.author_wallet_resolver = Callable(self, "_simulation_wallet_for")
	var remote_vault := WalletVaultState.new()
	remote_vault.save_path = SANDBOX_ROOT + "wallet_vault_%s.json" % _sandbox_safe_id(account_id)
	remote_vault.now_override = simulation_lab.virtual_now
	remote_vault.initialize(remote_wallet, store)
	remote_wallet.wallet_vault = remote_vault
	remote_wallet.invite_state = invite
	sandbox_wallet_cache[user_id] = remote_wallet
	return remote_wallet


func _all_story_stake_positions() -> Array:
	var out: Array = []
	if simulation_lab.account_order.is_empty():
		return wallet_state.story_staking_positions.duplicate(true)
	for raw_id in simulation_lab.account_order:
		var user_id := "sim_" + str(raw_id)
		var account_wallet: Variant = _simulation_wallet_for(user_id)
		if account_wallet == null:
			continue
		var raw_positions: Variant = account_wallet.get("story_staking_positions")
		if typeof(raw_positions) != TYPE_ARRAY:
			continue
		for raw_position in raw_positions:
			if typeof(raw_position) == TYPE_DICTIONARY:
				out.append((raw_position as Dictionary).duplicate(true))
	return out


func _seed_all_sandbox_wallets(current_account_id: String) -> void:
	# Tạo sẵn ví riêng cho toàn bộ roster để mỗi tài khoản có đúng số vốn mở đầu
	# ngay sau reset, thay vì chỉ được cấp ví khi người dùng chuyển sang tài khoản.
	for raw_id in simulation_lab.account_order:
		var account_id := str(raw_id)
		if account_id == current_account_id:
			continue
		var temp_wallet := WalletState.new()
		temp_wallet.save_path = SANDBOX_ROOT + "wallet_%s.json" % _sandbox_safe_id(account_id)
		var existed := FileAccess.file_exists(temp_wallet.save_path)
		temp_wallet.initialize(store)
		if not existed:
			temp_wallet.seed_simulation_balance(SimulationLabStateScript.OPENING_INK)


func _backfill_platform_revenue_ledger() -> void:
	var seen: Dictionary = {}
	var imported := false
	for raw in store.platform_revenue_ledger:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var saved: Dictionary = raw
		var purchase_id := str(saved.get("purchase_id", ""))
		var purchase_key := str(saved.get("purchase_key", ""))
		var source_id := str(saved.get("source_ledger_id", ""))
		if purchase_key.is_empty() and not purchase_id.is_empty():
			purchase_key = "%s:%s" % [str(saved.get("purchaser_user_id", "")), purchase_id]
		if not purchase_key.is_empty():
			seen[purchase_key] = true
		if not source_id.is_empty():
			seen[source_id] = true
	for raw_account_id in simulation_lab.account_order:
		var account_id := str(raw_account_id)
		var user_id := "sim_" + account_id
		var account_wallet: Variant = _simulation_wallet_for(user_id)
		if account_wallet == null:
			continue
		var raw_purchases: Variant = account_wallet.get("unlock_purchases")
		if typeof(raw_purchases) == TYPE_ARRAY:
			for raw_purchase in raw_purchases:
				if typeof(raw_purchase) != TYPE_DICTIONARY:
					continue
				var purchase_row: Dictionary = raw_purchase
				var old_purchase_id := str(purchase_row.get("id", ""))
				var old_purchase_key := "%s:%s" % [user_id, old_purchase_id] if not old_purchase_id.is_empty() else ""
				if not old_purchase_key.is_empty() and seen.has(old_purchase_key):
					continue
				var purchase_chapter_id := str(purchase_row.get("chapter_id", ""))
				var purchase_gross := snappedf(maxf(0.0, float(purchase_row.get("price_ink", 0.0))), 0.01)
				if purchase_gross <= 0.0:
					continue
				var matched_entry: Dictionary = {}
				var closest_gap := 2147483647
				for candidate_raw in account_wallet.get("ledger"):
					if typeof(candidate_raw) != TYPE_DICTIONARY:
						continue
					var candidate: Dictionary = candidate_raw
					if str(candidate.get("type", "")) != "chapter_unlock_leaf":
						continue
					if not old_purchase_id.is_empty() and str(candidate.get("purchase_id", "")) == old_purchase_id:
						matched_entry = candidate
						break
					if str(candidate.get("chapter_id", "")) != purchase_chapter_id \
							or absf(absf(float(candidate.get("change", 0.0))) - purchase_gross) > 0.01:
						continue
					var gap := absi(int(candidate.get("at_unix", 0)) - int(purchase_row.get("at", 0)))
					if gap < closest_gap:
						closest_gap = gap
						matched_entry = candidate
				var purchase_split: Dictionary = purchase_row.get("split", matched_entry.get("split", {}))
				if purchase_split.is_empty():
					var purchase_chapter: Dictionary = store.chapter_by_id(purchase_chapter_id)
					purchase_split = account_wallet.call("chapter_revenue_split", purchase_chapter) if not purchase_chapter.is_empty() else {}
				if purchase_split.is_empty() or bool(purchase_split.get("unset", false)):
					purchase_split = {"author_pct": 90.0, "translator_pct": 0.0, "platform_pct": 10.0}
				var old_has_inviter := bool(purchase_row.get("has_inviter", false)) \
					or not str(purchase_row.get("inviter_account_id", "")).is_empty() \
					or float(purchase_row.get("inviter_ink", 0.0)) > 0.0 \
					or not str(matched_entry.get("inviter_account_id", "")).is_empty()
				var purchase_shares: Dictionary = account_wallet.call("chapter_revenue_amounts", purchase_gross, purchase_split, old_has_inviter)
				var purchase_platform_ink := float(purchase_shares.get("platform_ink", 0.0))
				if purchase_platform_ink <= 0.0:
					continue
				var source_id := "%s:%s" % [user_id, str(matched_entry.get("id", "purchase:%s" % old_purchase_id))]
				var purchase_story_id := str(purchase_row.get("story_id", ""))
				var purchase_story: Dictionary = store.story_by_id(purchase_story_id)
				store.platform_revenue_ledger.push_back({
					"id": "PLAT-LEGACY-%s-%s" % [_sandbox_safe_id(account_id), _sandbox_safe_id(old_purchase_id)],
					"purchase_id": old_purchase_id,
					"purchase_key": old_purchase_key,
					"source_ledger_id": source_id,
					"story_id": purchase_story_id,
					"story_title": str(purchase_row.get("story_title", purchase_story.get("title", "Tác phẩm"))),
					"chapter_label": str(purchase_row.get("chapter_label", "Mở khóa chương")),
					"gross_ink": purchase_gross,
					"platform_fee_ink": float(purchase_shares.get("platform_base_ink", purchase_platform_ink + float(purchase_shares.get("inviter_ink", 0.0)))),
					"platform_ink": purchase_platform_ink,
					"inviter_ink": float(purchase_shares.get("inviter_ink", 0.0)),
					"purchaser_user_id": user_id,
					"at_unix": int(purchase_row.get("at", 0))
				})
				seen[source_id] = true
				if not old_purchase_key.is_empty():
					seen[old_purchase_key] = true
				imported = true
		for raw_entry in account_wallet.get("ledger"):
			if typeof(raw_entry) != TYPE_DICTIONARY:
				continue
			var entry: Dictionary = raw_entry
			if str(entry.get("type", "")) != "chapter_unlock_leaf":
				continue
			var purchase_id := str(entry.get("purchase_id", ""))
			var purchase_key := "%s:%s" % [user_id, purchase_id] if not purchase_id.is_empty() else ""
			var source_id := "%s:%s" % [user_id, str(entry.get("id", ""))]
			if seen.has(source_id) or (not purchase_key.is_empty() and seen.has(purchase_key)):
				continue
			var gross := absf(float(entry.get("change", 0.0)))
			if gross <= 0.0:
				continue
			var split: Dictionary = entry.get("split", {})
			if split.is_empty():
				split = {"author_pct": 90.0, "translator_pct": 0.0, "platform_pct": 10.0}
			var has_inviter := not str(entry.get("inviter_account_id", "")).is_empty() or float(entry.get("inviter_ink", 0.0)) > 0.0
			var shares: Dictionary = account_wallet.call("chapter_revenue_amounts", gross, split, has_inviter)
			var platform_ink := float(shares.get("platform_ink", 0.0))
			if platform_ink <= 0.0:
				continue
			var story_id := str(entry.get("story_id", ""))
			var story: Dictionary = store.story_by_id(story_id)
			var story_title := str(entry.get("story_title", story.get("title", "Tác phẩm")))
			store.platform_revenue_ledger.push_back({
				"id": "PLAT-LEGACY-%s-%s" % [_sandbox_safe_id(account_id), _sandbox_safe_id(str(entry.get("id", "")))],
				"purchase_id": purchase_id,
				"purchase_key": purchase_key,
				"source_ledger_id": source_id,
				"story_id": story_id,
				"story_title": story_title,
				"chapter_label": str(entry.get("chapter_label", entry.get("label", "Mở khóa chương"))),
				"gross_ink": gross,
				"platform_fee_ink": float(shares.get("platform_base_ink", platform_ink + float(shares.get("inviter_ink", 0.0)))),
				"platform_ink": platform_ink,
				"inviter_ink": float(shares.get("inviter_ink", 0.0)),
				"purchaser_user_id": user_id,
				"at_unix": int(entry.get("at_unix", 0))
			})
			seen[source_id] = true
			if not purchase_key.is_empty():
				seen[purchase_key] = true
			imported = true
	if imported:
		store.platform_revenue_ledger.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(a.get("at_unix", 0)) > int(b.get("at_unix", 0))
		)
		store._save()


func _configure_sandbox_identity(account: Dictionary) -> void:
	var account_id := str(account.get("id", "reader_tuan"))
	var display_name := str(account.get("name", "Tuấn"))
	var primary_role := str(account.get("primary_role", "reader"))
	current_user_id = "sim_" + account_id
	store.register_simulation_identity(current_user_id, display_name, primary_role)
	store.switch_simulation_account(account_id, display_name, primary_role)
	store.configure_simulation_badges(primary_role == "author", primary_role == "translator")
	store.current_role = "author" if primary_role == "author" else ("translator" if primary_role == "translator" else "reader")


func _configure_sandbox_roster() -> void:
	var roster: Array = []
	for account_id in simulation_lab.account_order:
		if simulation_lab.accounts.has(account_id):
			roster.append(simulation_lab.accounts[account_id])
			AppLanguage.register_proper_name(str(simulation_lab.accounts[account_id].get("name", "")))
	report_center.set_simulation_account_roster(roster)
	for account_id in simulation_lab.account_order:
		if not simulation_lab.accounts.has(account_id):
			continue
		var account: Dictionary = simulation_lab.accounts[account_id]
		report_center.set_simulation_identity("sim_" + str(account_id), str(account.get("name", "Độc giả")), str(account.get("primary_role", "reader")))


func _seed_sandbox_certificates(account: Dictionary) -> void:
	var now := simulation_lab.virtual_now
	var native_codes: Array = account.get("native_languages", [])
	for raw_code in native_codes:
		var code := str(raw_code).strip_edges().to_lower()
		if code.is_empty() or language_exam.native_evidence_status(code) == "ACTIVE":
			continue
		var certificate_code := "SIM-NATIVE-%s-%s" % [code.to_upper(), _sandbox_safe_id(current_user_id)]
		language_exam.records[code] = {
			"language": code, "status": "ACTIVE", "retry_available_at": 0, "seen": [],
			"attempts": [{"id": "sandbox-initial-%s" % code, "language": code,
				"report": {"passed": true, "sandbox_credential": true}, "certificate_code": certificate_code,
				"review_outcome": "PASS", "resolved_at": now, "qa_preview": false}]
		}
	language_exam._save()
	var moderator_codes: Array = account.get("moderator_languages", [])
	for raw_code in moderator_codes:
		var code := str(raw_code).strip_edges().to_lower()
		if code.is_empty() or moderator_cert.has_active_for(code):
			continue
		var row: Dictionary = moderator_cert._blank_record(code)
		row["status"] = "ACTIVE"
		row["tier"] = 1
		row["best_score"] = 100.0
		row["attempts"] = 1
		row["cert_code"] = "SIM-MOD-%s-%s" % [code.to_upper(), _sandbox_safe_id(current_user_id)]
		row["issued_at"] = now
		moderator_cert.records[code] = row
	moderator_cert._sync_profile_from_records()
	moderator_cert._save()
	# Cấp bậc kiểm duyệt của tài khoản SIM đạt được bằng đúng cơ chế thăng cấp:
	# mỗi ca quá khứ (chẩn đoán trùng quyết định chung cuộc, nộp đúng hạn) đi qua
	# ModeratorRankEngine.evaluate/apply_decision cho tới khi hồ sơ tự lên Cấp 2/3.
	var rank_target := int(account.get("moderator_tier", 1))
	if rank_target > 1:
		var safe_rank := _sandbox_safe_id(current_user_id)
		var case_index := 0
		while int(moderator_rank.tier()) < rank_target and case_index < 80:
			moderator_rank.record_resolution(
				"sandbox-promo-%s-%d" % [safe_rank, case_index],
				int(moderator_rank.tier()),
				ReportCenterTypes.VERDICT_VIOLATION,
				ReportCenterTypes.VERDICT_VIOLATION,
				true,
				now - (80 - case_index) * 86400
			)
			case_index += 1
	var reviewer_codes: Array = account.get("reviewer_languages", [])
	for raw_code in reviewer_codes:
		var code := str(raw_code).strip_edges().to_lower()
		if code.is_empty() or reviewer_cert.has_active_for(code):
			continue
		var row: Dictionary = reviewer_cert._blank_record(code)
		row["status"] = "ACTIVE"
		row["best_score"] = 100.0
		row["attempts"] = 1
		row["cert_code"] = "SIM-REVIEW-%s-%s" % [code.to_upper(), _sandbox_safe_id(current_user_id)]
		row["issued_at"] = now
		reviewer_cert.records[code] = row
	reviewer_cert._save()
	var review_languages: Array = []
	for raw_code in reviewer_codes:
		var review_code := str(raw_code).strip_edges().to_lower()
		if review_code.is_empty():
			continue
		if not review_languages.has(review_code):
			review_languages.append(review_code)
		if evaluation_cert.status_for(review_code) != "ACTIVE":
			evaluation_cert.set_status(review_code, "ACTIVE", "sandbox_reviewer_certificate")
	if not review_languages.is_empty():
		store.configure_simulation_reviewer(
			str(account.get("id", "")),
			review_languages,
			account.get("native_languages", [])
		)
	var pairs: Array = account.get("translator_pairs", [])
	for raw_pair in pairs:
		var direction := str(raw_pair).strip_edges().to_lower()
		if direction.is_empty() or translator_cert.status(direction) == "ACTIVE":
			continue
		var row: Dictionary = translator_cert._blank_record(direction)
		row["status"] = "ACTIVE"
		row["best_score"] = 100.0
		row["attempts"] = 1
		row["cert_code"] = "SIM-TRANSLATOR-%s-%s" % [direction.replace("->", "-").to_upper(), _sandbox_safe_id(current_user_id)]
		row["issued_at"] = now
		translator_cert.records[direction] = row
	translator_cert._save()
	store.configure_simulation_badges(str(account.get("primary_role", "")) == "author", str(account.get("primary_role", "")) == "translator")
	_sync_wallet_vault_role()
	_sync_language_assessment_role()


func _switch_sandbox_account(account_id: String) -> void:
	if sandbox_switching or not simulation_lab.accounts.has(account_id):
		return
	sandbox_switching = true
	wallet_state.save_now()
	wallet_vault._save()
	sandbox_wallet_cache.clear()
	simulation_lab.select_account(account_id)
	var account: Dictionary = simulation_lab.account(account_id)
	_configure_sandbox_identity(account)
	_configure_sandbox_paths(account_id)
	var wallet_was_initialized := FileAccess.file_exists(wallet_state.save_path)
	wallet_state.initialize(store)
	if not wallet_was_initialized:
		wallet_state.seed_simulation_balance(SimulationLabStateScript.OPENING_INK)
	wallet_state.invite_state = invite
	wallet_vault.initialize(wallet_state, store)
	wallet_state.wallet_vault = wallet_vault
	story_staking.initialize(store, wallet_state, false)
	story_staking.simulated_now = simulation_lab.virtual_now
	story_staking.stake_positions_provider = Callable(self, "_all_story_stake_positions")
	wallet_state.story_staking_time = simulation_lab.virtual_now
	read_stats.initialize(store)
	report_center.set_current_user(current_user_id)
	moderator_rank.set_user(current_user_id)
	language_assessment.set_current_user(current_user_id)
	translator_cert.set_user(current_user_id)
	language_exam.set_current_user(current_user_id)
	moderator_cert.set_user(current_user_id)
	evaluation_cert.set_user(current_user_id)
	reviewer_cert.set_user(current_user_id)
	store.bind_translator_cert(translator_cert)
	store.bind_evaluation_cert(evaluation_cert)
	report_center.set_rank_state(moderator_rank)
	report_center.set_moderator_cert(moderator_cert)
	report_center.set_simulation_identity(current_user_id, str(account.get("name", "")), str(account.get("primary_role", "reader")))
	_seed_sandbox_certificates(account)
	_sync_wallet_vault_role()
	_sync_language_assessment_role()
	if author_publish != null:
		author_publish.now_override = simulation_lab.virtual_now
	if comic_state != null:
		comic_state.now_offset = simulation_lab.virtual_now - int(Time.get_unix_time_from_system())
	report_center.now_override = simulation_lab.virtual_now
	wallet_vault.now_override = simulation_lab.virtual_now
	invite.now_override = simulation_lab.virtual_now
	moderator_rank.now_override = simulation_lab.virtual_now
	language_exam.now_override = simulation_lab.virtual_now
	language_assessment.now_override = simulation_lab.virtual_now
	AppLanguage.register_proper_name(str(account.get("name", "")))
	var target_language := str(store.settings.get("app_language", AppLanguage.DEFAULT_CODE))
	var language_changed := AppLanguage.code() != target_language
	AppLanguage.set_code(target_language)
	_refresh_sandbox_picker()
	_refresh_sandbox_platform_balance()
	_refresh_sandbox_clock_label()
	sandbox_switching = false
	if not language_changed and _nav_rebuild.is_valid():
		_nav_rebuild.call()


func _refresh_sandbox_picker() -> void:
	if sandbox_account_picker == null:
		return
	for index in sandbox_account_picker.item_count:
		if str(sandbox_account_picker.get_item_metadata(index)) == simulation_lab.current_account_id:
			sandbox_account_picker.select(index)
			return


func _open_sandbox_clock_menu() -> void:
	var menu := PopupMenu.new()
	menu.add_item(AppLanguage.t("+1 ngày"), 86400)
	menu.add_item(AppLanguage.t("+48 giờ"), 172800)
	menu.add_item(AppLanguage.t("+72 giờ"), 259200)
	menu.add_item(AppLanguage.t("+30 ngày"), 2592000)
	menu.add_item(AppLanguage.t("+90 ngày"), 7776000)
	menu.id_pressed.connect(_advance_sandbox_time)
	add_child(menu)
	menu.position = get_global_mouse_position()
	menu.popup()


func _advance_sandbox_time(seconds: int) -> void:
	simulation_lab.advance_clock_only(seconds)
	var now := simulation_lab.virtual_now
	_sync_sandbox_clock(now)
	_refresh_sandbox_clock_label()
	_on_review_runtime_clock()
	if _nav_rebuild.is_valid():
		_nav_rebuild.call()


func _sync_sandbox_clock(now: int) -> void:
	report_center.now_override = now
	wallet_vault.now_override = now
	if author_publish != null:
		author_publish.now_override = now
	if comic_state != null:
		comic_state.now_offset = now - int(Time.get_unix_time_from_system())
	wallet_state.story_staking_time = now
	story_staking.simulated_now = now
	wallet_state.save_now()
	invite.now_override = now
	moderator_rank.now_override = now
	language_exam.now_override = now
	language_assessment.now_override = now
	for raw_wallet in sandbox_wallet_cache.values():
		var cached_wallet: Variant = raw_wallet
		if cached_wallet == null:
			continue
		cached_wallet.set("story_staking_time", now)
		var cached_vault: Variant = cached_wallet.get("wallet_vault")
		if cached_vault != null:
			cached_vault.set("now_override", now)


func _reset_sandbox_time() -> void:
	simulation_lab.reset_clock_to_now()
	var now := simulation_lab.virtual_now
	_sync_sandbox_clock(now)
	_refresh_sandbox_clock_label()
	_on_review_runtime_clock()
	if _nav_rebuild.is_valid():
		_nav_rebuild.call()


func _refresh_sandbox_clock_label() -> void:
	if not is_instance_valid(sandbox_clock_label) or simulation_lab == null:
		return
	sandbox_clock_label.text = WalletVaultEngine.short_date_label(simulation_lab.virtual_now)
	sandbox_clock_label.tooltip_text = AppLanguage.t("Thời gian mô phỏng hiện tại")


func _refresh_sandbox_platform_balance() -> void:
	if not is_instance_valid(sandbox_platform_balance_button) or store == null:
		return
	var total := float(store.platform_revenue_ink)
	sandbox_platform_balance_button.text = "Ví nền tảng %s INK" % UiKit.token(total)
	sandbox_platform_balance_button.tooltip_text = AppLanguage.tf("Số dư Ví nền tảng khả dụng ngay, không bị khóa: %s INK · nhấn để xem lịch sử", [UiKit.token(total)])


func _open_platform_wallet_history() -> void:
	var sheet := open_sheet("Ví nền tảng · Lịch sử giao dịch", 620.0)
	var box: VBoxContainer = sheet["box"]
	var balance := float(store.platform_revenue_ink)
	var rows: Array = store.platform_revenue_ledger.duplicate(true)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("at_unix", 0)) > int(b.get("at_unix", 0))
	)
	box.add_child(UiKit.wrap(AppLanguage.tf("Số dư khả dụng ngay, không bị khóa: %s INK · %d giao dịch", [UiKit.token(balance), rows.size()]), 10, UiKit.MUTED))
	var logged_total := 0.0
	for raw in rows:
		var item: Dictionary = raw
		var platform_ink := float(item.get("platform_ink", 0.0))
		logged_total += platform_ink
		var card := UiKit.panel(UiKit.PAPER_2, 12, UiKit.LINE, 1, Vector4(10, 9, 10, 9))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		card.add_child(col)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 6)
		var story_title := UiKit.wrap(str(item.get("story_title", "Tác phẩm")), 10, UiKit.INK, true)
		story_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(story_title)
		head.add_child(UiKit.label("+%s INK" % UiKit.token(platform_ink), 10, UiKit.OK, true))
		col.add_child(head)
		col.add_child(UiKit.wrap(str(item.get("chapter_label", "Mở khóa chương")), 8, UiKit.INK_2))
		var at := int(item.get("at_unix", 0))
		var purchaser := _sandbox_account_label(str(item.get("purchaser_user_id", "")))
		var date_text := WalletVaultEngine.short_date_label(at) if at > 0 else "Chưa rõ thời điểm"
		col.add_child(UiKit.wrap("%s · Người đọc: %s" % [date_text, purchaser], 7, UiKit.MUTED))
		col.add_child(UiKit.wrap("Mã giao dịch: %s" % str(item.get("id", "—")), 7, UiKit.MUTED))
		var fee := float(item.get("platform_fee_ink", platform_ink))
		var fee_detail := "Phí nền tảng 10%%: %s INK · khả dụng ngay trong Ví nền tảng: %s INK" % [UiKit.token(fee), UiKit.token(platform_ink)]
		var inviter_ink := float(item.get("inviter_ink", 0.0))
		if inviter_ink > 0.0:
			fee_detail += " · hoa hồng mã mời khóa 90 ngày: %s INK" % UiKit.token(inviter_ink)
		col.add_child(UiKit.wrap(fee_detail, 8, UiKit.INK_2))
		box.add_child(card)
	if rows.is_empty():
		box.add_child(UiKit.wrap("Chưa có giao dịch phí mở khóa chương được ghi nhận.", 10, UiKit.MUTED))
	var untraced := maxf(0.0, balance - logged_total)
	if untraced > 0.009:
		box.add_child(UiKit.wrap(AppLanguage.tf("Số dư tích lũy chưa có chi tiết giao dịch trong nhật ký cũ: %s INK. Các giao dịch mới sẽ được lưu từng dòng tại đây.", [UiKit.token(untraced)]), 8, UiKit.WARN_INK))


func _sandbox_account_label(user_id: String) -> String:
	if user_id.begins_with("sim_"):
		var account_id := user_id.trim_prefix("sim_")
		if simulation_lab.accounts.has(account_id):
			return str(simulation_lab.accounts[account_id].get("name", account_id))
	return user_id if not user_id.is_empty() else "Không rõ"


func _on_invite_state_changed() -> void:
	_refresh_sandbox_platform_balance()
	if active_tab == "wallet" and _nav_rebuild.is_valid():
		_nav_rebuild.call()


func _reset_sandbox_section() -> void:
	if current_view == null:
		return
	var section := _sandbox_section_for_route()
	match section:
		"wallet":
			report_center.reset_simulation_user(current_user_id)
			wallet_state.reset_simulation_wallet(SimulationLabStateScript.OPENING_INK)
			wallet_vault.reset_sandbox_account()
		"profile":
			language_assessment.reset_current_user_progress()
			language_exam.records = {}
			language_exam._seed()
			translator_cert.reset_progress()
			moderator_cert.reset_progress()
			reviewer_cert.reset_progress()
			evaluation_cert.reset_progress()
			moderator_rank.reset_simulation_user(current_user_id)
			store.settings = {"theme": "sepia", "size": 18, "spacing": 1.9, "app_language": "en"}
			store._save()
			AppLanguage.set_code("en")
			_seed_sandbox_certificates(simulation_lab.account())
		"reports":
			report_center.reset_simulation_user(current_user_id)
			wallet_state.reset_simulation_report_activity()
			wallet_vault.reset_sandbox_reports()
		"studio":
			report_center.reset_simulation_user(current_user_id)
			store.reset_simulation_studio(current_user_id, str(simulation_lab.account().get("name", "")))
			var primary_role := str(simulation_lab.account().get("primary_role", "reader"))
			store.configure_simulation_badges(primary_role == "author", primary_role == "translator")
			store.current_role = "author" if primary_role == "author" else ("translator" if primary_role == "translator" else "reader")
			if comic_state != null:
				comic_state.reset_simulation_account(current_user_id)
			wallet_state.reset_simulation_wallet(SimulationLabStateScript.OPENING_INK)
			wallet_vault.reset_sandbox_account()
		"library":
			store.reset_simulation_library()
		"explore":
			store.follows = {}
			store._save()
	if _nav_rebuild.is_valid():
		_nav_rebuild.call()


func _sandbox_section_for_route() -> String:
	if nav_key == "tab:wallet" or nav_key.begins_with("wallet") or nav_key == "story_staking":
		return "wallet"
	if nav_key == "tab:profile" or nav_key == "settings" or nav_key.begins_with("exam:") or nav_key.begins_with("assessment:") or nav_key.begins_with("translator_cert:") or nav_key.begins_with("moderator_cert:") or nav_key.begins_with("reviewer_cert:"):
		return "profile"
	if nav_key == "report_center":
		return "reports"
	if nav_key.begins_with("comic:reader:"):
		return "library"
	if nav_key == "tab:studio" or nav_key.begins_with("publish_story") or nav_key.begins_with("edit_story:") or nav_key.begins_with("write_chapter:") or nav_key.begins_with("comic:") or nav_key.begins_with("translator") or nav_key.begins_with("creator_translation") or nav_key.begins_with("review_center"):
		return "studio"
	if nav_key == "tab:library" or nav_key.begins_with("reader:") or nav_key.begins_with("story:"):
		return "library"
	return "explore"


## AppLanguageContext của bản Godot: một listener duy nhất ở gốc ứng dụng, nên
## đổi ngôn ngữ ở Hồ sơ là đổi luôn thanh điều hướng và màn hình đang mở.
func _on_app_language_changed() -> void:
	_refresh_nav_labels()
	if current_view != null and _nav_rebuild.is_valid():
		_nav_rebuild.call()
	AppLanguage.localize_tree(current_view)
	# Bảng chi tiết và thông báo đang mở cũng đổi ngay, không đợi mở lại.
	AppLanguage.localize_tree(sheet_layer)
	AppLanguage.localize_tree(toast_layer)
	AppLanguage.localize_tree(sandbox_bar)


func _refresh_nav_labels() -> void:
	for tab_key in tab_items.keys():
		var entry: Dictionary = tab_items[tab_key]
		var lbl: Label = entry.get("label", null)
		if lbl != null:
			lbl.text = AppLanguage.t(str(TAB_TITLES.get(tab_key, tab_key)))


func _exit_tree() -> void:
	AppLanguage.remove_listener(_on_app_language_changed)


func _on_review_runtime_clock() -> void:
	if pi_test_mode:
		return
	# Sweep thời hạn trong chính kho sandbox. Không chạy trên dữ liệu môi trường thật.
	var sandbox_now := simulation_lab.virtual_now
	report_center.now_override = sandbox_now
	wallet_vault.now_override = sandbox_now
	var changed := process_review_runtime()
	if not story_staking.process_due().is_empty():
		changed = true
	if report_center.process_due() > 0:
		changed = true
	if not wallet_state.process_due_translator_escrows(sandbox_now).is_empty():
		changed = true
	if not author_publish.process_refunds(sandbox_now).is_empty():
		changed = true
	if comic_state != null and not comic_state.sweep_waitlist().is_empty():
		changed = true
	var vault_changed := false
	if not wallet_vault.release_due_translations().is_empty():
		vault_changed = true
	if not wallet_vault.expire_due_reports().is_empty():
		vault_changed = true
	if not wallet_vault.refund_due_stakes().is_empty():
		vault_changed = true
	if wallet_state.release_due_author_revenue(sandbox_now) > 0.0:
		vault_changed = true
	var invite_release: Dictionary = invite.release_due()
	if int(invite_release.get("changed_count", 0)) > 0:
		vault_changed = true
	if language_assessment.has_pending_review():
		var pending: Dictionary = language_assessment.pending_review()
		var review_due := int(pending.get("created_at", 0)) + AssessmentTypes.REVIEW_WINDOW_HOURS * 3600
		if review_due <= language_assessment.now():
			language_assessment.resolve_pending_review()
			changed = true
	if vault_changed:
		changed = true
	if current_view == null:
		return
	if current_view.has_method("_update_recruitment_countdowns"):
		current_view.call("_update_recruitment_countdowns")
	if not changed:
		return
	if active_tab == "wallet" and (vault_changed or changed):
		refresh_wallet()
	elif active_tab == "library" and current_view.has_method("refresh_library"):
		current_view.call("refresh_library")
	elif current_mode == "detail" and current_view.has_method("_render"):
		current_view.call("_render")


func _on_report_story_removed(story_id: String, author: String) -> void:
	if story_id.is_empty():
		return
	var owner := author if not author.is_empty() else store.current_author_name()
	CreatorWorksState.close_removed_story_work(store, owner, story_id)
	if comic_state != null and comic_state.has_method("forget_story"):
		comic_state.forget_story(story_id)


## Truyện bị kết luận vi phạm phải biến mất khỏi ứng dụng, kể cả khi bản lưu
# được tạo trước khi có bước xóa tự động. Bản ghi ký quỹ vẫn giữ nguyên.
func _reconcile_forfeited_stories() -> void:
	if author_publish == null:
		return
	for raw in wallet_state.story_escrows:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var escrow: Dictionary = raw
		if str(escrow.get("status", "")) != AuthorPublishTypes.STATUS_FORFEITED:
			continue
		var story_id := str(escrow.get("story_id", ""))
		if story_id.is_empty():
			continue
		var owner := str(escrow.get("author", store.current_author_name()))
		var story: Dictionary = store.story_by_id(story_id)
		if story.is_empty():
			continue
		if not bool(store.delete_author_story(story_id, owner).get("ok", false)):
			continue
		escrow["story_deleted"] = true
		escrow["violation_deleted"] = true
		_on_report_story_removed(story_id, owner)


## Điện thoại dùng nội dung toàn chiều ngang và thanh tab sát đáy; desktop dùng
## cột nội dung rộng có giới hạn cùng thanh điều hướng nổi ở giữa.
func _build_shell() -> void:
	phone = Control.new()
	phone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone.anchor_right = 1.0
	phone.anchor_bottom = 1.0
	add_child(phone)

	screen = Panel.new()
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var screen_style := UiKit.box(UiKit.PAPER, 0, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0))
	screen.add_theme_stylebox_override("panel", screen_style)
	phone.add_child(screen)


func _build_content() -> void:
	content = Control.new()
	content.position = Vector2.ZERO
	content.size = Vector2(DESIGN.x, shell_h - (MobileShellScript.BOTTOM + MobileShellScript.HEIGHT + 8.0))
	content.clip_contents = true
	content.mouse_filter = Control.MOUSE_FILTER_PASS
	screen.add_child(content)


func _build_nav() -> void:
	var tabs := [
		{"key": "explore", "label": str(TAB_TITLES["explore"]), "icon": "compass"},
		{"key": "library", "label": str(TAB_TITLES["library"]), "icon": "library"},
		{"key": "studio", "label": str(TAB_TITLES["studio"]), "icon": "pen"},
		{"key": "wallet", "label": str(TAB_TITLES["wallet"]), "icon": "wallet"},
		{"key": "profile", "label": str(TAB_TITLES["profile"]), "icon": "user"}
	]
	nav = PresentationRouterScript.build_nav(presentation_profile, Callable(self, "_tab_item"), tabs)
	screen.add_child(nav)
	_set_tab_active(active_tab)


func _build_sandbox_bar() -> void:
	sandbox_bar = PanelContainer.new()
	sandbox_bar.position = Vector2(9, 2)
	sandbox_bar.size = Vector2(DESIGN.x - 18, SANDBOX_BAR_HEIGHT - 4)
	sandbox_bar.add_theme_stylebox_override("panel", UiKit.box(UiKit.PINE, UITokens.R_LG, Color(UiKit.GOLD_BRIGHT.r, UiKit.GOLD_BRIGHT.g, UiKit.GOLD_BRIGHT.b, 0.45), 1, Vector4(7, 3, 7, 3)))
	sandbox_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	screen.add_child(sandbox_bar)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 1)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sandbox_bar.add_child(rows)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_child(row)
	var marker := UiKit.label("SIM", 8, UiKit.GOLD_BRIGHT, true)
	marker.custom_minimum_size = Vector2(25, 0)
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(marker)
	sandbox_account_picker = OptionButton.new()
	sandbox_account_picker.custom_minimum_size = Vector2(0, 30)
	sandbox_account_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sandbox_account_picker.add_theme_font_size_override("font_size", UiKit.readable_font_size(9))
	sandbox_account_picker.tooltip_text = AppLanguage.t("Account / Perspective Switcher · dữ liệu chỉ trong Sandbox")
	for account_id in simulation_lab.account_order:
		if not simulation_lab.accounts.has(account_id):
			continue
		var account: Dictionary = simulation_lab.accounts[account_id]
		sandbox_account_picker.add_item(str(account.get("name", account_id)))
		sandbox_account_picker.set_item_metadata(sandbox_account_picker.item_count - 1, str(account_id))
		sandbox_account_picker.get_popup().set_item_tooltip(sandbox_account_picker.item_count - 1, "%s · %s" % [str(account.get("name", "")), _sandbox_role_label(str(account.get("primary_role", "reader")))])
	_refresh_sandbox_picker()
	sandbox_account_picker.item_selected.connect(func(index: int) -> void:
		_switch_sandbox_account(str(sandbox_account_picker.get_item_metadata(index)))
	)
	row.add_child(sandbox_account_picker)
	sandbox_platform_balance_button = UiKit.ghost_light("Ví nền tảng 0 INK", 8)
	sandbox_platform_balance_button.custom_minimum_size = Vector2(132, 28)
	sandbox_platform_balance_button.pressed.connect(_open_platform_wallet_history)
	row.add_child(sandbox_platform_balance_button)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 5)
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_child(actions)
	sandbox_clock_label = UiKit.label("--/-- · --:--", 8, Color(1, 1, 1, 0.82))
	sandbox_clock_label.custom_minimum_size = Vector2(100, 0)
	sandbox_clock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	actions.add_child(sandbox_clock_label)
	var action_spacer := Control.new()
	action_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(action_spacer)
	sandbox_advance_button = UiKit.ghost_light("⏩ Tua", 8)
	sandbox_advance_button.custom_minimum_size = Vector2(58, 28)
	sandbox_advance_button.tooltip_text = AppLanguage.t("Tua một ngày trên đồng hồ Sandbox")
	sandbox_advance_button.pressed.connect(_open_sandbox_clock_menu)
	actions.add_child(sandbox_advance_button)
	sandbox_reset_time_button = UiKit.ghost_light("↻ Reset giờ", 8)
	sandbox_reset_time_button.custom_minimum_size = Vector2(78, 28)
	sandbox_reset_time_button.tooltip_text = AppLanguage.t("Reset thời gian Sandbox về hiện tại")
	sandbox_reset_time_button.pressed.connect(_reset_sandbox_time)
	actions.add_child(sandbox_reset_time_button)
	sandbox_reset_button = UiKit.ghost_light("↻ Reset mục", 8)
	sandbox_reset_button.custom_minimum_size = Vector2(80, 28)
	sandbox_reset_button.tooltip_text = AppLanguage.t("Reset dữ liệu của mục đang mở cho tài khoản đang chọn")
	sandbox_reset_button.pressed.connect(_confirm_reset_sandbox_section)
	actions.add_child(sandbox_reset_button)
	AppLanguage.localize_tree(sandbox_bar)


func _sandbox_role_label(role: String) -> String:
	match role:
		"author": return AppLanguage.t("Tác giả")
		"translator": return AppLanguage.t("Dịch giả")
		"moderator": return AppLanguage.t("Kiểm duyệt")
		"reviewer": return AppLanguage.t("Đánh giá")
		_: return AppLanguage.t("Độc giả")


func _confirm_reset_sandbox_section() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = AppLanguage.t("Reset dữ liệu mục")
	dialog.dialog_text = AppLanguage.t("Đặt lại dữ liệu Sandbox của mục đang mở cho %s để thử lại? Các tài khoản khác được giữ nguyên.") % current_user_label()
	dialog.confirmed.connect(_reset_sandbox_section)
	add_child(dialog)
	dialog.popup_centered()


func _tab_item(key: String, label_text: String, icon_kind: String) -> Control:
	var item := PanelContainer.new()
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var wide := PresentationRouterScript.is_desktop(presentation_profile)
	item.custom_minimum_size.y = 60.0 if wide else 96.0
	item.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0), UITokens.R_SM, Color(0, 0, 0, 0), 0, Vector4(2, 2, 2, 2)))
	item.mouse_filter = Control.MOUSE_FILTER_STOP
	item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	item.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			go_tab(key)
	)

	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 4 if not wide else 1)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_child(content)

	var holder := PanelContainer.new()
	holder.custom_minimum_size = Vector2(36, 36) if wide else Vector2(48, 48)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0), UITokens.R_SM, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	var icon := NavIcon.new().setup(icon_kind, UiKit.MUTED, 1.45 if wide else 1.9)
	icon.custom_minimum_size = Vector2(28, 28) if wide else Vector2(42, 42)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.add_child(icon)
	content.add_child(holder)

	var lbl := UiKit.label(label_text, 12, UiKit.MUTED)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(lbl)

	tab_items[key] = {"item": item, "icon": icon, "label": lbl, "holder": holder}
	return item


func _set_tab_active(key: String) -> void:
	var wide := PresentationRouterScript.is_desktop(presentation_profile)
	for tab_key in tab_items.keys():
		var entry: Dictionary = tab_items[tab_key]
		var is_active: bool = tab_key == key
		var item: PanelContainer = entry["item"]
		var icon: NavIcon = entry["icon"]
		icon.set_color(UiKit.ACCENT if is_active else UiKit.MUTED)
		icon.custom_minimum_size = Vector2(28, 28) if wide else Vector2(42, 42)
		item.custom_minimum_size.y = 60.0 if wide else 96.0
		entry["label"].add_theme_color_override("font_color", UiKit.ACCENT if is_active else UiKit.MUTED)
		entry["label"].add_theme_font_size_override("font_size", 20 if wide else 21)
		var holder: PanelContainer = entry["holder"]
		if is_active:
			item.add_theme_stylebox_override("panel", UiKit.box(UiKit.ACCENT_SOFT, UITokens.R_SM, UiKit.ACCENT, 1, Vector4(2, 2, 2, 2)))
			if wide:
				holder.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0), UITokens.R_SM, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
				holder.custom_minimum_size = Vector2(36, 36)
			else:
				holder.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0), UITokens.R_SM, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
				holder.custom_minimum_size = Vector2(48, 48)
		else:
			item.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0), UITokens.R_SM, Color(0, 0, 0, 0), 0, Vector4(2, 2, 2, 2)))
			holder.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0), UITokens.R_SM, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
			holder.custom_minimum_size = Vector2(36, 36) if wide else Vector2(48, 48)


func _build_overlays() -> void:
	sheet_layer = Control.new()
	sheet_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(sheet_layer)

	toast_layer = Control.new()
	toast_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toast_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(toast_layer)


func _layout() -> void:
	if phone == null:
		return
	# Viewport dọc như điện thoại: phủ hết chiều rộng,
	# chiều cao logic bám đúng khung nên nội dung chạm sát mép trên dưới.
	# Máy tính (ngang >= 960): giữ khung logic theo cửa sổ nhưng giới hạn cột nội dung.
	var wide := PresentationRouterScript.is_desktop(presentation_profile)
	var s := 1.0 if wide else minf(clampf(size.x / DESIGN.x, 0.55, 1.5), maxf(size.y / 560.0, 0.55))
	shell_h = clampf(roundf(size.y / s), 560.0, 4096.0)
	shell_w = clampf(roundf(size.x / s), DESIGN.x, 4096.0)
	phone.scale = Vector2(s, s)
	phone.position = Vector2(roundf((size.x - shell_w * s) * 0.5), 0.0)
	if wide != MobileUi.is_wide_mode():
		MobileUi.set_wide_mode(wide)
		_rebuild_current_screen.call_deferred()
	_relayout_shell()
	_layout_open_sheets()


## Dựng lại màn hình đang mở khi trình duyệt/cửa sổ đổi giữa khung điện thoại
## và desktop: các màn đọc MobileUi.wide_mode ngay trong build() nên phải dựng
## mới mới đổi giữa cột đơn và lưới nhiều cột.
func _rebuild_current_screen() -> void:
	if not _nav_rebuild.is_valid():
		return
	var view_state := PresentationStateScript.capture(current_view)
	var route_key := nav_key
	_presentation_rebuilding = true
	_nav_restoring = true
	_nav_rebuild.call()
	_nav_restoring = false
	_presentation_rebuilding = false
	await get_tree().process_frame
	if is_instance_valid(current_view) and nav_key == route_key:
		PresentationStateScript.restore(current_view, view_state)


## Hình học các thành phần ghim trên khung động: content và nav.
func _relayout_shell() -> void:
	if content == null:
		return
	var detail := current_mode == "detail"
	var wide := PresentationRouterScript.is_desktop(presentation_profile)
	if nav:
		PresentationRouterScript.layout_nav(presentation_profile, nav, shell_w, shell_h)
		_set_tab_active(active_tab)
	var content_max_width := DesktopShellScript.CONTENT_MAX_WIDTH if wide else MobileShellScript.CONTENT_MAX_WIDTH
	var content_width := minf(shell_w, content_max_width)
	content.position = Vector2((shell_w - content_width) * 0.5, 0)
	var content_bottom := shell_h
	if nav and nav.visible and not detail:
		content_bottom = nav.position.y - 8.0
	content.size = Vector2(content_width, maxf(content_bottom, 0.0))



func refresh_wallet() -> void:
	if pi_test_mode:
		if active_tab == "wallet" and nav_key == "tab:wallet":
			show_wallet_tab()
		return
	wallet_state.sync_pi_from_store()
	if active_tab == "wallet" and nav_key == "tab:wallet":
		show_wallet_tab()


func _sync_wallet_vault_role() -> void:
	if pi_test_mode:
		return
	wallet_vault.set_role(report_center.has_author_badge(), report_center.has_translator_badge())


func _sync_language_assessment_role() -> void:
	language_assessment.set_role(report_center.has_author_badge(), report_center.has_translator_badge())


func open_wallet_pi_withdrawal() -> void:
	if pi_test_mode:
		toast(AppLanguage.t("Rút Pi chưa được bật trong chế độ kiểm thử Testnet."))
		return
	if current_view != null and current_view.has_method("open_pi_withdrawal"):
		current_view.call("open_pi_withdrawal")


func open_wallet_deposit() -> void:
	if pi_test_mode and not pi.signed_in():
		toast(AppLanguage.t("Hãy đăng nhập Pi Testnet trước khi nạp."))
		go_tab("profile")
		return
	if current_view != null and current_view.has_method("open_deposit"):
		current_view.call("open_deposit")
		return
	_close_sheets()
	go_tab("wallet")
	if current_view != null and current_view.has_method("open_deposit"):
		current_view.call("open_deposit")


## ------------------------------------------------------------------- cổng Pi
# PiGateway nhận kết quả Pi Server API; ở Testnet số dư chỉ đọc từ backend, không
# ghi vào WalletState cục bộ.


func _on_pi_clock() -> void:
	for event in pi.poll():
		_handle_pi_event(str(event.get("name", "")), event.get("detail", {}))
	# Bản web cắt JavaScriptBridge.eval nên trang Pi ghi sự kiện vào user://pi_bridge.json.
	# D1 vẫn là nguồn sự thật cho số dư và giao dịch đã ghi.
	for event in pi.drain_settlements():
		_handle_pi_event(str(event.get("name", "")), event.get("detail", {}))


func refresh_pi_wallet() -> void:
	if not pi.signed_in():
		pi_wallet_loading = false
		pi_wallet_error = AppLanguage.t("Đăng nhập Pi để đọc số dư từ máy chủ.")
		_refresh_pi_surfaces()
		return
	pi_wallet_loading = true
	pi_wallet_error = ""
	var result: Dictionary = pi.refresh_wallet()
	if not bool(result.get("ok", false)):
		pi_wallet_loading = false
		pi_wallet_error = str(result.get("message", "Không thể yêu cầu số dư Pi Testnet."))
		_refresh_pi_surfaces()
		return
	_refresh_pi_surfaces()


func _handle_pi_event(event_name: String, detail: Variant) -> void:
	var data: Dictionary = detail if typeof(detail) == TYPE_DICTIONARY else {}
	match event_name:
		"ui-device-profile":
			if device_profile != null:
				device_profile.call("update_web_hints", data)
		"pi-login":
			_bind_pi_account(data)
		"pi-logout":
			store.settings["pi_uid"] = ""
			store.settings["pi_username"] = ""
			store.settings["pi_account_id"] = ""
			current_user_id = ""
			pi_server_wallet = {}
			pi_wallet_error = ""
			pi_wallet_loading = false
			store.save_settings()
			toast(AppLanguage.t("Đã huỷ đăng nhập Pi trên phiên này."))
			_refresh_pi_surfaces()
		"pi-wallet":
			var uid := str(data.get("uid", ""))
			var amount: Variant = data.get("balance_ink", null)
			if bool(data.get("server_verified", false)) and bool(data.get("sandbox", false)) \
					and uid == str(store.settings.get("pi_uid", "")) \
					and (typeof(amount) == TYPE_FLOAT or typeof(amount) == TYPE_INT) \
					and float(amount) >= 0.0 and typeof(data.get("deposits", [])) == TYPE_ARRAY:
				pi_server_wallet = data.duplicate(true)
				_confirm_pi_settlements_from_wallet()
				pi_wallet_error = ""
				pi_wallet_loading = false
				_refresh_pi_surfaces()
		"pi-invite":
			if not pi_test_mode:
				_capture_invite_link_code(str(data.get("code", "")))
		"pi-payment-ready":
			_track_pi_payment(data)
		"pi-payment-completed":
			_settle_pi_payment(data)
		"pi-payment-cancelled":
			_mark_pi_cancelled(str(data.get("payment_id", "")))
			_refresh_pi_surfaces()
		"pi-error":
			var message := str(data.get("message", ""))
			if str(data.get("where", "")) == "wallet":
				pi_wallet_error = message
				pi_wallet_loading = false
				_refresh_pi_surfaces()
			var failed_ref := str(data.get("reference", ""))
			if not failed_ref.is_empty():
				var where := str(data.get("where", ""))
				var settlement_state := "pending" if where in ["approve", "complete", "incomplete-payment"] else "failed"
				pi_settled[failed_ref] = {"state": settlement_state, "message": message}
			if not message.is_empty():
				toast(message)
		_:
			pass


func _bind_pi_account(data: Dictionary) -> void:
	var uid := str(data.get("uid", "")).strip_edges()
	if uid.is_empty():
		return
	if not bool(data.get("sandbox", false)) or not pi.is_sandbox():
		toast(AppLanguage.t("Chỉ cho phép đăng nhập Pi Testnet trong chế độ kiểm thử này."))
		return
	var username := str(data.get("username", ""))
	var previous := str(store.settings.get("pi_uid", ""))
	if not previous.is_empty() and previous != uid:
		toast(AppLanguage.t("Tài khoản Pi vừa đăng nhập khác tài khoản đã liên kết trước đây."))
	current_user_id = uid
	store.settings["pi_uid"] = uid
	store.settings["pi_username"] = username
	store.settings["pi_account_id"] = uid
	store.settings["profile_display_name"] = username if not username.is_empty() else uid
	store.save_settings()
	toast(AppLanguage.t("Đã đăng nhập Pi: %s") % (username if not username.is_empty() else uid))
	_refresh_pi_surfaces()
	refresh_pi_wallet()


## Liên kết mời .pinet.com mang theo mã trong URL: áp luôn nếu tài khoản chưa có
# mã mời, nếu không thì giữ để màn Hồ sơ gợi ý.
func _capture_invite_link_code(raw_code: String) -> void:
	var code := invite.normalize_code(raw_code)
	if code.is_empty():
		return
	store.settings["pending_invite_code"] = code
	store.save_settings()
	if invite.is_linked(current_user_id):
		return
	var result: Dictionary = invite.link(current_user_id, code)
	if bool(result.get("ok", false)):
		toast(AppLanguage.t("Đã liên kết mã mời từ liên kết Pi."))
	elif str(result.get("code", "")) != "already_linked":
		toast(str(result.get("message", "")))
	_refresh_pi_surfaces()


func _track_pi_payment(data: Dictionary) -> void:
	var payment_id := str(data.get("payment_id", "")).strip_edges()
	if payment_id.is_empty():
		return
	if pi_test_mode and (
		str(data.get("uid", "")) != str(store.settings.get("pi_uid", ""))
		or str(data.get("account_id", "")) != current_user_id
	):
		return
	pi_deposit_pending[payment_id] = {
		"amount": float(data.get("amount", 0.0)),
		"reference": str(data.get("reference", "")),
		"memo": str(data.get("memo", "")),
		"uid": str(data.get("uid", "")),
		"account_id": str(data.get("account_id", current_user_id)),
	}


## Sự kiện hoàn tất chỉ kích hoạt tải lại ví; nó không được tự cộng INK vào ví cục bộ.
func _settle_pi_payment(data: Dictionary) -> void:
	var payment_id := str(data.get("payment_id", "")).strip_edges()
	var confirmation := str(data.get("confirmation", ""))
	var pi_uid := str(data.get("uid", "")).strip_edges()
	if payment_id.is_empty() or confirmation != WalletTypes.CONFIRM_TESTNET \
			or not bool(data.get("server_verified", false)):
		return
	if pi_uid.is_empty() or pi_uid != str(store.settings.get("pi_uid", "")):
		return
	var record: Dictionary = pi_deposit_pending.get(payment_id, {})
	var pi_amount := float(data.get("pi_amount", data.get("amount", 0.0)))
	var reference := str(data.get("reference", "")).strip_edges()
	var expected_reference := str(record.get("reference", ""))
	var expected_amount := float(record.get("amount", 0.0))
	if pi_amount <= 0.0 or reference.is_empty():
		return
	if not expected_reference.is_empty() and expected_reference != reference:
		return
	if expected_amount > 0.0 and absf(expected_amount - pi_amount) > 0.0000001:
		return
	var record_uid := str(record.get("uid", ""))
	if not record_uid.is_empty() and record_uid != pi_uid:
		return
	var account_id := str(record.get("account_id", data.get("account_id", store.settings.get("pi_account_id", current_user_id))))
	if account_id.is_empty():
		return
	if not pi_test_mode or not bool(data.get("sandbox", false)) or account_id != pi_uid:
		return
	var server_ink := float(data.get("ink_amount", -1.0))
	var expected_ink := WalletWithdrawalEngine.round_ink(pi_amount * WalletTypes.RATE_INK_PER_PI)
	if server_ink < 0.0 or absf(server_ink - expected_ink) > 0.01:
		return
	if not pi.claim_payment(payment_id):
		return
	pi_deposit_pending.erase(payment_id)
	pi_settled[reference] = {
		"state": "pending",
		"ink": server_ink,
		"pi": pi_amount,
		"payment_id": payment_id,
		"message": AppLanguage.t("Đã nhận xác nhận thanh toán; đang đối chiếu sổ ví máy chủ."),
	}
	refresh_pi_wallet()
	_refresh_pi_surfaces()


func _confirm_pi_settlements_from_wallet() -> void:
	var deposits: Variant = pi_server_wallet.get("deposits", [])
	if typeof(deposits) != TYPE_ARRAY:
		return
	for raw_reference in pi_settled.keys():
		var reference := str(raw_reference)
		var settlement: Dictionary = pi_settled.get(reference, {})
		if str(settlement.get("state", "")) != "pending":
			continue
		for raw_deposit in deposits:
			if typeof(raw_deposit) != TYPE_DICTIONARY:
				continue
			var deposit: Dictionary = raw_deposit
			if str(deposit.get("payment_id", "")) != str(settlement.get("payment_id", "")) \
					or str(deposit.get("reference", "")) != reference:
				continue
			var ink_amount := float(deposit.get("ink_amount", -1.0))
			if ink_amount < 0.0 or absf(ink_amount - float(settlement.get("ink", -1.0))) > 0.01:
				continue
			settlement["state"] = "done"
			settlement["ink"] = ink_amount
			settlement["message"] = ""
			pi_settled[reference] = settlement
			break


func _mark_pi_cancelled(payment_id: String) -> void:
	var record: Dictionary = pi_deposit_pending.get(payment_id.strip_edges(), {})
	pi_deposit_pending.erase(payment_id.strip_edges())
	var reference := str(record.get("reference", ""))
	if not reference.is_empty():
		pi_settled[reference] = {"state": "cancelled", "message": "Đã huỷ giao dịch Pi. Số dư không thay đổi."}
	toast(AppLanguage.t("Đã huỷ giao dịch Pi. Số dư không thay đổi."))


func _refresh_pi_surfaces() -> void:
	if sheet_layer != null and sheet_layer.get_child_count() > 0:
		return
	match active_tab:
		"wallet":
			refresh_wallet()
		"profile":
			show_profile()
		_:
			pass


func open_wallet_convert() -> void:
	if pi_test_mode:
		toast(AppLanguage.t("Quy đổi INK chưa được bật trong chế độ kiểm thử Testnet."))
		return
	if current_view != null and current_view.has_method("open_convert"):
		current_view.call("open_convert")


func current_user_label() -> String:
	if pi_test_mode:
		if pi.signed_in():
			var user := pi.user()
			return str(user.get("username", user.get("uid", "Pi Testnet")))
		return AppLanguage.t("Chưa đăng nhập Pi Testnet")
	var account := simulation_lab.account()
	return "%s · %s" % [str(account.get("name", "Độc giả")), _sandbox_role_label(str(account.get("primary_role", "reader")))]


# ---------------------------------------------------------------- điều hướng
#
# Mỗi màn hình ghi lại khóa và cách dựng lại chính nó. "Quay lại" bật đúng màn
# hình vừa rời khỏi (kể cả chi tiết mở từ chi tiết), không nhảy về tab.

var nav_key := ""
var nav_history: Array = []
var _nav_rebuild: Callable = Callable()
var _nav_restoring := false


func _enter_screen(key: String, rebuild: Callable, is_tab: bool = false) -> void:
	if not PresentationRouterScript.supports_route(key):
		push_error("Presentation route is not registered: %s" % key)
		return
	if pi_test_mode and not is_tab:
		return
	if _nav_restoring:
		nav_key = key
		_nav_rebuild = rebuild
		return
	if key == nav_key:
		_nav_rebuild = rebuild
		return
	if is_tab:
		nav_history.clear()
	else:
		var seen := _history_index(key)
		if seen >= 0:
			nav_history.resize(seen)
		elif not nav_key.is_empty():
			nav_history.append({"key": nav_key, "rebuild": _nav_rebuild})
	nav_key = key
	_nav_rebuild = rebuild


func _history_index(key: String) -> int:
	for i in range(nav_history.size() - 1, -1, -1):
		var entry: Dictionary = nav_history[i]
		if str(entry.get("key", "")) == key:
			return i
	return -1


func go_back() -> void:
	while not nav_history.is_empty():
		var entry: Dictionary = nav_history.pop_back()
		var before := nav_key
		_nav_restoring = true
		var rebuild: Variant = entry.get("rebuild", null)
		if rebuild is Callable:
			(rebuild as Callable).call()
		_nav_restoring = false
		if nav_key != before:
			return
	back_to_tab()


func _swap(view: Control, mode: String, tab_key: String = "") -> void:
	if pi_test_mode and (mode != "tab" or not TAB_TITLES.has(tab_key)):
		view.queue_free()
		toast(AppLanguage.t("Mục này đang bị khóa trong Pi Testnet vì chưa có backend lưu trữ an toàn."))
		return
	if content == null:
		view.queue_free()
		return
	if not PresentationRouterScript.bind_view(nav_key, presentation_profile, view):
		view.queue_free()
		push_error("Could not bind screen to presentation route: %s" % nav_key)
		return
	if not _presentation_rebuilding:
		_close_sheets()
	if current_view:
		current_view.queue_free()
	current_view = view
	current_mode = mode
	var detail := mode == "detail"
	if nav:
		nav.visible = not detail
	_relayout_shell()
	content.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	AppLanguage.localize_tree(view)
	if mode == "tab":
		active_tab = tab_key
		_set_tab_active(tab_key)
	view.modulate.a = 0.0
	var tw := view.create_tween()
	tw.tween_property(view, "modulate:a", 1.0, 0.16)


func go_tab(key: String) -> void:
	_close_sheets()
	match key:
		"explore": show_explore()
		"library": show_library()
		"studio": show_studio()
		"wallet": show_wallet_tab()
		"profile": show_profile()
		_: show_explore()


func show_home() -> void:
	show_explore()


func show_explore() -> void:
	_enter_screen("tab:explore", func() -> void: show_explore(), true)
	var view := MExploreView.new()
	view.build(self)
	_swap(view, "tab", "explore")


func show_library() -> void:
	_enter_screen("tab:library", func() -> void: show_library(), true)
	var view := MLibraryView.new()
	view.build(self)
	_swap(view, "tab", "library")


func show_studio() -> void:
	_enter_screen("tab:studio", func() -> void: show_studio(), true)
	var view := MStudioView.new()
	view.build(self)
	_swap(view, "tab", "studio")


func show_publish_story() -> void:
	_enter_screen("publish_story", func() -> void: show_publish_story())
	var view := MPublishStoryView.new()
	view.build(self)
	_swap(view, "detail")


## Mở giao diện Chỉnh sửa truyện (nhân bản từ Đăng truyện mới) cho nút Quản lý.
func open_edit_story(p_story_id: String) -> void:
	if store.story_by_id(p_story_id).is_empty():
		toast("Không tìm thấy tác phẩm cần sửa.")
		return
	_enter_screen("edit_story:%s" % p_story_id, func() -> void: open_edit_story(p_story_id))
	var view := MEditStoryView.new()
	view.build_for_story(self, p_story_id)
	_swap(view, "detail")


## Mở giao diện Viết chương (NOVEL / COMIC) cho một tác phẩm đã xuất bản.
## Giá mở khóa gợi ý lấy từ chương trước; không đặt cọc lại, không phát INK.
func open_write_chapter(p_story_id: String) -> void:
	if store.story_by_id(p_story_id).is_empty():
		toast("Không tìm thấy tác phẩm cần viết chương.")
		return
	_enter_screen("write_chapter:%s" % p_story_id, func() -> void: open_write_chapter(p_story_id))
	var view := MWriteChapterView.new()
	view.build_for_story(self, p_story_id)
	_swap(view, "detail")


func show_comic_studio(section: String = "upload", slug: String = "", chapter: int = 1) -> void:
	if comic_state == null:
		return
	_enter_screen("comic:%s:%s:%d" % [section, slug, chapter], func() -> void: show_comic_studio(section, slug, chapter))
	var view := MComicView.new()
	view.build(self, section, slug, chapter)
	_swap(view, "detail")


func show_translator_center(p_section: String = "overview", project_id: String = "") -> void:
	if p_section == "overview" and project_id.is_empty():
		open_translation_tab("portal")
		return
	_enter_screen("translator_center:%s:%s" % [p_section, project_id], func() -> void: show_translator_center(p_section, project_id))
	var view := MTranslatorView.new()
	view.build(self, p_section, project_id)
	_swap(view, "detail")


## Mở thẳng màn hình Dịch thuật theo vai trò được chọn.
func open_translation_tab(role_key: String = "author") -> void:
	studio_section = "localization"
	if role_key == "portal":
		translation_role = "portal"
		show_translator_portal("overview")
		return
	translation_role = "author"
	show_creator_translation()


## Màn hình Dịch Thuật Sáng Tác — vai trò Tác giả (mở từ tab Dịch thuật).
func show_creator_translation() -> void:
	studio_section = "localization"
	translation_role = "author"
	_enter_screen("creator_translation", func() -> void: show_creator_translation())
	var view := CreatorTranslationView.new()
	view.build(self)
	_swap(view, "detail")


## Trang chi tiết của cổng Dịch giả (không gian dịch, kiểm duyệt chéo).
func show_translator_portal(p_section: String = "overview", project_id: String = "") -> void:
	_enter_screen("translator_portal:%s:%s" % [p_section, project_id], func() -> void: show_translator_portal(p_section, project_id))
	var view := MTranslatorView.new()
	view.build(self, p_section, project_id, false)
	_swap(view, "detail")


func process_review_runtime() -> bool:
	var changed := false
	if not RecruitmentFlow.process_due_sessions(store, wallet_state).is_empty():
		changed = true
	if not RecruitmentFlow.process_waitlist(store, wallet_state).is_empty():
		changed = true
	for expired in store.translator_expire_review_assignments():
		wallet_state.settle_review_stake(str(expired.get("app_id", "")), false)
		changed = true
	for app_id in store.translator_close_due_sessions():
		var application := store.translator_application(str(app_id))
		var assignment := store.translator_review_assignment(str(app_id))
		var session_ready := str(application.get("status", "")) == "ready"
		if str(assignment.get("status", "")) == "submitted":
			var count := maxi(1, int(application.get("review_count", 1)))
			wallet_state.settle_review_stake(str(app_id), true, 200.0 / float(count) if session_ready else 0.0)
		wallet_state.release_translation_pool(str(app_id), not session_ready)
		changed = true
	return changed


func cancel_native_review(app_id: String) -> Dictionary:
	var result: Dictionary = store.translator_cancel_accepted_review(app_id)
	if bool(result.get("ok", false)):
		wallet_state.cancel_review_stake(app_id)
	return result


func open_translator_center(p_section: String = "overview") -> void:
	show_translator_center(p_section)


func show_review_center(language: String = "") -> void:
	var code := str(language).strip_edges().to_lower()
	_enter_screen("review_center:%s" % code, func() -> void: show_review_center(code))
	var view := MTranslatorView.new()
	view.build(self, "review", "", true)
	if not code.is_empty() and view.has_method("set_native_language"):
		view.call("set_native_language", code)
	_swap(view, "detail")


func open_review_center(language: String = "") -> void:
	show_review_center(language)


func open_translator_application(_app_id: String) -> void:
	show_translator_center("applications")


func open_translation_workspace(project_id: String) -> void:
	show_translator_center("workspace", project_id)


func open_translator_review(app_id: String) -> void:
	show_translator_center("review")
	if current_view != null and current_view.has_method("open_review"):
		current_view.call("open_review", app_id)


func open_translator_apply(story_slug: String) -> void:
	show_story(story_slug)
	if current_view != null and current_view.has_method("open_application_flow"):
		current_view.call("open_application_flow")


func open_author_join() -> void:
	show_studio()


func open_author_center() -> void:
	show_studio()


func open_author_withdraw() -> void:
	go_tab("wallet")


func show_wallet_tab() -> void:
	if not pi_test_mode and not _presentation_rebuilding:
		wallet_state.sync_pi_from_store()
		_sync_wallet_vault_role()
	_enter_screen("tab:wallet", func() -> void: show_wallet_tab(), true)
	var view := MWalletView.new()
	view.build(self)
	_swap(view, "tab", "wallet")
	if not _presentation_rebuilding and pi_test_mode and pi.signed_in() \
			and str(pi_server_wallet.get("uid", "")) != str(store.settings.get("pi_uid", "")) \
			and not pi_wallet_loading:
		refresh_pi_wallet()

func open_story_staking() -> void:
	_enter_screen("story_staking", func() -> void: open_story_staking())
	var view := MStoryStakingView.new()
	view.build(self)
	_swap(view, "detail")


func show_profile() -> void:
	_enter_screen("tab:profile", func() -> void: show_profile(), true)
	var view := MProfileView.new()
	view.build(self)
	_swap(view, "tab", "profile")


func show_simulation_lab() -> void:
	toast(AppLanguage.t("Chế độ mô phỏng đã tắt."))


func confirm_reset_sandbox_all() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = AppLanguage.t("Reset Simulation")
	dialog.dialog_text = AppLanguage.t("Xóa dữ liệu sandbox của toàn bộ tài khoản và khởi tạo lại 61 tài khoản với 2,000 INK mỗi tài khoản? Không chạy nghiệp vụ nào.")
	dialog.confirmed.connect(_reset_sandbox_all)
	add_child(dialog)
	dialog.popup_centered()


func _reset_sandbox_all() -> void:
	var safe_root := ProjectSettings.globalize_path(SANDBOX_ROOT).simplify_path()
	var expected_root := ProjectSettings.globalize_path("user://inkbay_sandbox/").simplify_path()
	if safe_root != expected_root:
		toast(AppLanguage.t("Không thể xác minh đường dẫn dữ liệu sandbox."))
		return
	for filename in DirAccess.get_files_at(SANDBOX_ROOT):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SANDBOX_ROOT + filename))
	for directory in DirAccess.get_directories_at(SANDBOX_ROOT):
		_clear_sandbox_subdirectory(SANDBOX_ROOT + directory + "/")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SANDBOX_ROOT + directory))
	var legacy_simulation_file := "user://inkbay_simulation_lab_v2.json"
	if FileAccess.file_exists(legacy_simulation_file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(legacy_simulation_file))
	get_tree().call_deferred("reload_current_scene")


func _clear_sandbox_subdirectory(path: String) -> void:
	var normalized := path.simplify_path()
	var root := ProjectSettings.globalize_path(SANDBOX_ROOT).simplify_path()
	var target := ProjectSettings.globalize_path(normalized).simplify_path()
	if not target.begins_with(root + "/"):
		return
	for filename in DirAccess.get_files_at(normalized):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(normalized + filename))
	for child in DirAccess.get_directories_at(normalized):
		_clear_sandbox_subdirectory(normalized + child + "/")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(normalized + child))


func show_report_center() -> void:
	_enter_screen("report_center", func() -> void: show_report_center())
	var view := MReportCenterView.new()
	view.build(self)
	_swap(view, "detail")


func open_report_center() -> void:
	show_report_center()


func show_language_assessment(language: String = "") -> void:
	_enter_screen("assessment:%s" % language, func() -> void: show_language_assessment(language))
	var view := MAssessmentView.new()
	view.build(self, language)
	_swap(view, "detail")


func open_language_assessment(language: String = "") -> void:
	show_language_assessment(language)


func show_language_exam(language: String = "") -> void:
	_enter_screen("exam:%s" % language, func() -> void: show_language_exam(language))
	var view := MLanguageExamView.new()
	view.build(self, language)
	_swap(view, "detail")


func open_language_exam(language: String = "") -> void:
	show_language_exam(language)


func show_translator_cert(language: String = "") -> void:
	_enter_screen("translator_cert:%s" % language, func() -> void: show_translator_cert(language))
	var view := MTranslatorCertView.new()
	view.build(self, language)
	_swap(view, "detail")


func open_translator_cert(language: String = "") -> void:
	show_translator_cert(language)


func show_moderator_cert(language: String = "") -> void:
	var code := str(language).strip_edges().to_lower()
	_enter_screen("moderator_cert:%s" % code, func() -> void: show_moderator_cert(code))
	var view := MModeratorCertView.new()
	view.build(self, code)
	_swap(view, "detail")


func open_moderator_cert(language: String = "") -> void:
	show_moderator_cert(language)


func show_reviewer_cert(language: String = "") -> void:
	var code := str(language).strip_edges().to_lower()
	_enter_screen("reviewer_cert:%s" % code, func() -> void: show_reviewer_cert(code))
	var view := MReviewerCertView.new()
	view.build(self, code)
	_swap(view, "detail")


func open_reviewer_cert(language: String = "") -> void:
	show_reviewer_cert(language)


func show_settings() -> void:
	_enter_screen("settings", func() -> void: show_settings())
	var view := SettingsView.new()
	view.build(self)
	_swap(view, "detail")


func show_search(query: String = "") -> void:
	_enter_screen("search:%s" % query, func() -> void: show_search(query))
	var view := DiscoverView.new()
	view.build(self, query)
	_swap(view, "detail")


func show_discover() -> void:
	show_search("")


func show_story(slug: String, edition_code: String = "vi") -> void:
	_enter_screen("story:%s:%s" % [slug, edition_code], func() -> void: show_story(slug, edition_code))
	var view := MStoryDetailView.new()
	view.build(self, slug, edition_code)
	_swap(view, "detail")


func show_reader(slug: String, chapter_index: Variant, settings_open: bool = false, edition_code: String = "vi") -> void:
	var comic_story: Dictionary = store.story_by_slug(slug)
	if store.is_comic(comic_story):
		if not _presentation_rebuilding:
			_record_chapter_read(comic_story, int(chapter_index), "vi")
		_enter_screen("comic_reader:%s:%s" % [slug, str(chapter_index)], func() -> void: show_reader(slug, chapter_index, settings_open, edition_code))
		var reader := MComicReaderView.new()
		reader.build(self, slug, int(chapter_index))
		_swap(reader, "detail")
		return
	_enter_screen("reader:%s:%s" % [slug, str(chapter_index)], func() -> void: show_reader(slug, chapter_index, settings_open, edition_code))
	var view := ReaderView.new()
	var language_code := edition_code
	var story: Dictionary = store.story_by_slug(slug)
	var detail_engine := StoryDetailEngine.new()
	detail_engine.initialize(store, wallet_state, story_staking)
	var language_available := false
	for edition in detail_engine.editions_for_story(str(story.get("id", ""))):
		if str(edition.get("code", "")) == language_code:
			language_available = true
	if not language_available:
		language_code = "vi"
	if not _presentation_rebuilding:
		_record_chapter_read(story, int(chapter_index), language_code)
	view.build(self, slug, int(chapter_index), settings_open, language_code)
	_swap(view, "detail")


func _record_chapter_read(story: Dictionary, chapter_index: int, edition_code: String) -> void:
	if story.is_empty():
		return
	var story_id := str(story.get("id", ""))
	var chapter: Dictionary = store.get_chapter(story_id, chapter_index)
	if chapter.is_empty():
		return
	if not bool(store.can_read(chapter).get("ok", false)):
		return
	read_stats.record_read(story_id, edition_code, str(chapter.get("id", "")), current_user_id)
	store.note_reading_edition(story_id, chapter_index, edition_code)


func refresh_read_stats() -> void:
	if current_view != null and current_view.has_method("refresh_read_stats"):
		current_view.call("refresh_read_stats")


func buy_pass_for(_p_slug: String) -> String:
	return "Tính năng này đã được gỡ khỏi ứng dụng. Mỗi chương được mở khoá riêng bằng INK."


func toggle_download_chapter(p_slug: String, p_index: Variant) -> String:
	var story: Dictionary = store.story_by_slug(p_slug)
	var chapter: Dictionary = store.get_chapter(str(story.get("id", "")), int(p_index))
	if chapter.is_empty():
		return "Không tìm thấy chương."
	var chapter_id := str(chapter.get("id", ""))
	if store.is_downloaded(chapter_id):
		store.remove_download(chapter_id)
		return "Đã xoá bản tải offline"
	store.download_chapter(chapter)
	return "Đã tải chương · đọc được khi không có mạng"


func back_to_tab() -> void:
	go_tab(active_tab)


func claim_rewards() -> void:
	var result: Dictionary = store.claim_reward()
	if not bool(result.get("ok", false)):
		toast(str(result.get("message", "Chưa có thưởng để chốt.")))
		return
	refresh_wallet()
	show_wallet_tab()
	toast("Đã chốt +%s XP vào hồ sơ đọc" % UiKit.token(float(result.get("xp", 0.0))))


func toast(text: String) -> void:
	if toast_layer == null:
		return
	for child in toast_layer.get_children():
		child.queue_free()
	var panel := UiKit.panel(UiKit.PINE, 999, Color(0, 0, 0, 0), 0, Vector4(18, 10, 18, 10))
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	var bottom := 34.0
	if nav.visible:
		if PresentationRouterScript.is_desktop(presentation_profile):
			bottom = DesktopShellScript.BOTTOM + DesktopShellScript.HEIGHT + 14.0
		else:
			bottom = MobileShellScript.BOTTOM + MobileShellScript.HEIGHT + 14.0
	panel.offset_left = -160.0
	panel.offset_right = 160.0
	panel.offset_top = -bottom
	panel.offset_bottom = -bottom
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := UiKit.label(text, 11, UiKit.CREAM)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(0, 24)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	toast_layer.add_child(panel)
	panel.modulate.a = 0.0
	var tw := panel.create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.14)
	tw.tween_interval(2.0)
	tw.tween_property(panel, "modulate:a", 0.0, 0.3)
	tw.tween_callback(panel.queue_free)


func open_sheet(title_text: String, height: float = 560.0) -> Dictionary:
	_close_sheets()
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet_layer.add_child(overlay)

	var dim := ColorRect.new()
	dim.color = Color(0.06, 0.045, 0.03, 0.0)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_close_sheets()
	)

	var panel := UiKit.panel(UiKit.SURFACE, UITokens.R_LG, UiKit.LINE_STRONG, 1, Vector4(18, 12, 18, 16))
	panel.name = "SheetPanel"
	panel.anchor_left = 0.0
	panel.anchor_right = 0.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_top = shell_h - height + 30.0
	panel.offset_bottom = shell_h - 10.0
	overlay.add_child(panel)
	_layout_sheet(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)

	var grabber_row := HBoxContainer.new()
	grabber_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var grabber := Panel.new()
	grabber.custom_minimum_size = Vector2(42, 4)
	grabber.add_theme_stylebox_override("panel", UiKit.box(UiKit.LINE_STRONG, 2, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))
	grabber_row.add_child(grabber)
	col.add_child(grabber_row)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := UiKit.wrap(title_text, 19, UiKit.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	var close := UiKit.ghost_button(AppLanguage.t("Đóng"), 11)
	close.pressed.connect(_close_sheets)
	head.add_child(close)
	col.add_child(head)
	col.add_child(UiKit.vline(1, UiKit.LINE))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.clip_contents = true
	scroll.get_v_scroll_bar().modulate = Color(1, 1, 1, 0)
	col.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)

	var footer := VBoxContainer.new()
	footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_theme_constant_override("separation", 8)
	col.add_child(footer)

	panel.offset_top = -height
	panel.modulate.a = 0.0
	_fit_sheet.call_deferred(panel, scroll, body, dim, height)
	return {"overlay": overlay, "box": body, "panel": panel, "footer": footer}


func _layout_open_sheets() -> void:
	if sheet_layer == null:
		return
	for overlay in sheet_layer.get_children():
		var panel := overlay.get_node_or_null("SheetPanel") as Control
		if panel != null:
			_layout_sheet(panel)
			var panel_height := panel.size.y
			if panel_height <= 0.0:
				panel_height = panel.offset_bottom - panel.offset_top
			panel.offset_bottom = shell_h - 10.0
			panel.offset_top = panel.offset_bottom - panel_height


func _layout_sheet(panel: Control) -> void:
	var wide := PresentationRouterScript.is_desktop(presentation_profile)
	var max_width := DesktopShellScript.CONTENT_MAX_WIDTH if wide else MobileShellScript.CONTENT_MAX_WIDTH
	var side := DesktopShellScript.SIDE if wide else MobileShellScript.SIDE
	var width := minf(maxf(shell_w - side * 2.0, 0.0), max_width)
	panel.offset_left = (shell_w - width) * 0.5
	panel.offset_right = panel.offset_left + width


func _fit_sheet(panel: Control, scroll: ScrollContainer, body: VBoxContainer, dim: ColorRect, max_height: float) -> void:
	await get_tree().process_frame
	if not is_instance_valid(panel):
		return
	var screen_h := shell_h
	var limit := minf(max_height, maxf(320.0, screen_h - 44.0))
	var chrome := maxf(0.0, panel.size.y - scroll.size.y)
	var target := clampf(body.size.y + chrome + 14.0, 240.0, limit)
	panel.offset_top = shell_h - target + 30.0
	var tw := panel.create_tween()
	tw.set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.16)
	tw.tween_property(panel, "offset_top", shell_h - target - 10.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var dim_tw := dim.create_tween()
	dim_tw.tween_property(dim, "color", Color(0.06, 0.045, 0.03, 0.56), 0.2)
	await get_tree().create_timer(0.3).timeout
	if not is_instance_valid(panel) or not is_instance_valid(scroll) or not is_instance_valid(body):
		return
	var missing := body.size.y - scroll.size.y
	if missing > 0.5:
		var grown := minf(panel.size.y + missing + 6.0, limit)
		if grown > panel.size.y:
			var grow_tw := panel.create_tween()
			grow_tw.tween_property(panel, "offset_top", shell_h - grown - 10.0, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)





func _close_sheets() -> void:
	if sheet_layer == null:
		return
	for child in sheet_layer.get_children():
		child.queue_free()


func close_sheet() -> void:
	_close_sheets()


func open_rules_sheet(topic: String) -> void:
	UIRules.open(self, topic)


func open_whitepaper() -> void:
	WhitepaperSheet.open(self)


func open_wallet() -> void:
	go_tab("wallet")
	var sheet := open_sheet("Nạp INK & rút Pi về ví", 470.0)
	var box: VBoxContainer = sheet["box"]
	box.add_child(UiKit.wrap("Pi chỉ dùng ở cổng nạp, quy đổi và rút. Mọi giao dịch trong ứng dụng dùng INK.", 11, UiKit.MUTED))
	box.add_child(UiKit.label("%s INK khả dụng" % UiKit.token(wallet_state.available_leaf), 26, UiKit.INK, true))
	box.add_child(UiKit.label("Tỷ giá cố định: 1 Pi = 100 INK", 10, UiKit.OK))
	box.add_child(UiKit.wrap("Cổng Pi chưa được kết nối. Không có khoản nạp nào được ghi.", 9, UiKit.MUTED))
	var withdraw_pi := UiKit.ghost_button("Rút Pi về ví của tôi", 11)
	withdraw_pi.pressed.connect(func() -> void:
		_close_sheets()
		open_wallet_pi_withdrawal()
	)
	box.add_child(withdraw_pi)
	box.add_child(UiKit.vline(1, UiKit.LINE))
	var go := UiKit.button("Mở Ví", false, 11)
	go.pressed.connect(func() -> void:
		_close_sheets()
		go_tab("wallet")
	)
	box.add_child(go)


## Dọn trạng thái của các lần kiểm thử trước để bài smoke chạy lại được:
# hoàn cọc còn treo, trả các hồ sơ mẫu EN về "Chờ tác giả", gỡ hợp đồng,
# dự án và bản dịch phát sinh từ chính bài kiểm thử.
