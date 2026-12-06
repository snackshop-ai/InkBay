extends RefCounted

## Kiểm thử thuần cho quy tắc ký quỹ 1 lần, cổng Sửa truyện và phạt 10 ngày.
## Không đọc/ghi user://, không phát sinh INK.

const ESCROW := preload("res://scripts/escrow_status_engine.gd")
const GATE := preload("res://scripts/story_edit_gate_engine.gd")
const RT := preload("res://scripts/report_center_types.gd")
const PENALTY := preload("res://scripts/violation_penalty_engine.gd")
const PUBLISH := preload("res://scripts/author_publish_state.gd")
const TYPES := preload("res://scripts/author_publish_types.gd")

const DAY := 86400
const NOW := 1760000000


class StubStore extends RefCounted:
	var author := "Hạ Vũ"
	var account := "u_havu"
	var badge := false
	var tokens := {"PI": 0.0}

	func current_author_name() -> String:
		return author

	func current_author_account_id() -> String:
		return account

	func author_account_id(_name: String) -> String:
		return account

	func author_badge_active() -> bool:
		return badge

	func activate_story_author_badge() -> void:
		badge = true


class TestRun extends RefCounted:
	var total := 0
	var failed := 0
	var failures: Array = []

	func check(id: String, ok: bool, detail: String = "") -> void:
		total += 1
		if not ok:
			failed += 1
			failures.append("%s :: %s" % [id, detail])


func _escrow(status: String, started_at: int, extra: Dictionary = {}) -> Dictionary:
	var record := {
		"story_id": "s1",
		"title": "Truyện Thử",
		"deposit_ink": 1000.0,
		"started_at": started_at,
		"refund_due_at": started_at + TYPES.STORY_DEPOSIT_SECONDS,
		"status": status
	}
	record.merge(extra, true)
	return record


func _story(status: String = "Đang ra") -> Dictionary:
	return {
		"id": "s1",
		"title": "Truyện Thử",
		"author": "Hạ Vũ",
		"format": "NOVEL",
		"status": status
	}


func run() -> Dictionary:
	var t := TestRun.new()
	_check_status(t)
	_check_single_deposit(t)
	_check_edit_gate(t)
	_check_penalty(t)
	var out := {
		"smoke_total": t.total,
		"smoke_failed_count": t.failed,
		"smoke_passed": t.failed == 0
	}
	for index in range(t.failures.size()):
		out["failed_%d" % index] = t.failures[index]
	return out


func _check_status(t: TestRun) -> void:
	t.check("author_escrow_365_days", TYPES.STORY_DEPOSIT_DAYS == 365 and TYPES.STORY_DEPOSIT_SECONDS == 365 * DAY)
	var locked := _escrow(TYPES.STATUS_SAFE, NOW - 10 * DAY)
	var due := _escrow(TYPES.STATUS_SAFE, NOW - 366 * DAY)
	var refunded := _escrow(TYPES.STATUS_REFUNDED, NOW - 400 * DAY)
	var notice := _escrow(TYPES.STATUS_NOTICE, NOW - 5 * DAY)
	var appeal := _escrow(TYPES.STATUS_APPEAL, NOW - 5 * DAY)
	var forfeited := _escrow(TYPES.STATUS_FORFEITED, NOW - 200 * DAY)
	t.check("status_locked", ESCROW.state_of(locked, NOW) == ESCROW.STATE_LOCKED, ESCROW.state_of(locked, NOW))
	t.check("status_due_refunded", ESCROW.state_of(due, NOW) == ESCROW.STATE_REFUNDED, ESCROW.state_of(due, NOW))
	t.check("status_refunded", ESCROW.state_of(refunded, NOW) == ESCROW.STATE_REFUNDED, ESCROW.state_of(refunded, NOW))
	t.check("status_reported", ESCROW.state_of(notice, NOW) == ESCROW.STATE_REPORTED, ESCROW.state_of(notice, NOW))
	t.check("status_appeal", ESCROW.state_of(appeal, NOW) == ESCROW.STATE_APPEAL, ESCROW.state_of(appeal, NOW))
	t.check("status_forfeited", ESCROW.state_of(forfeited, NOW) == ESCROW.STATE_FORFEITED, ESCROW.state_of(forfeited, NOW))
	t.check("needs_deposit_new", ESCROW.needs_deposit({}, _story("Bản nháp")), "draft must pay")
	t.check("no_deposit_published", not ESCROW.needs_deposit({}, _story()), "legacy published story must not pay")
	t.check("no_deposit_record", not ESCROW.needs_deposit(locked, _story()), "existing record must not pay")
	t.check("headline_refunded", ESCROW.headline(refunded, NOW).contains("Đã hoàn cọc"), ESCROW.headline(refunded, NOW))
	t.check("headline_no_pi", not ESCROW.headline(refunded, NOW).contains("Pi"), "no Pi reference")


func _check_single_deposit(t: TestRun) -> void:
	var wallet := WalletState.new()
	wallet.persist_enabled = false
	wallet.initialize(StubStore.new())
	wallet.story_escrows = []
	wallet.available_leaf = 5000.0
	var author_publish := PUBLISH.new(wallet, StubStore.new(), null)
	var story := _story()
	var proof := {"origin": TYPES.ORIGINAL_CREATION}
	var first: Dictionary = author_publish.publish_story(story, proof)
	t.check("first_publish_ok", bool(first.get("ok", false)), str(first.get("message", "")))
	t.check("first_charge_1000", is_equal_approx(float(wallet.available_leaf), 4000.0), str(wallet.available_leaf))
	t.check("one_record", wallet.story_escrows.size() == 1, str(wallet.story_escrows.size()))
	var second: Dictionary = author_publish.publish_story(story, proof)
	t.check("second_publish_ok", bool(second.get("ok", false)), str(second.get("message", "")))
	t.check("second_no_charge", is_equal_approx(float(wallet.available_leaf), 4000.0), str(wallet.available_leaf))
	t.check("still_one_record", wallet.story_escrows.size() == 1, str(wallet.story_escrows.size()))
	t.check("second_already_funded", bool(second.get("already_funded", false)), str(second.get("message", "")))


func _check_edit_gate(t: TestRun) -> void:
	var story := _story()
	var locked := _escrow(TYPES.STATUS_SAFE, NOW - 30 * DAY)
	var refunded := _escrow(TYPES.STATUS_REFUNDED, NOW - 150 * DAY)
	var notice := _escrow(TYPES.STATUS_NOTICE, NOW - 4 * DAY)
	var appeal := _escrow(TYPES.STATUS_APPEAL, NOW - 4 * DAY)
	var forfeited := _escrow(TYPES.STATUS_FORFEITED, NOW - 40 * DAY)
	var active_gate: Dictionary = GATE.evaluate(story, locked, NOW)
	t.check("edit_locked_allowed", bool(active_gate.get("allowed", false)), str(active_gate.get("reason", "")))
	t.check("edit_locked_no_deposit", not bool(active_gate.get("needs_deposit", true)), "no re-deposit")
	t.check("edit_refunded_allowed", bool(GATE.evaluate(story, refunded, NOW).get("allowed", false)), "refunded must edit")
	var refund_gate: Dictionary = GATE.evaluate(story, refunded, NOW)
	t.check("edit_refunded_no_deposit", not bool(refund_gate.get("needs_deposit", true)), "no re-deposit")
	t.check("edit_format_locked", bool(refund_gate.get("format_locked", false)), "format stays locked")
	t.check("edit_no_publish_test", not bool(refund_gate.get("requires_publish_test", true)), "no test")
	# STATE_NOTICE chính là REPORT_NOTICE_L1: hội đồng đã kết luận >= 90% vi phạm
	# (kết quả sơ bộ). Theo GameSoul, NOTICE/APPEAL đều tạm khóa chỉnh sửa.
	var report_gate: Dictionary = GATE.evaluate(story, notice, NOW)
	t.check("edit_reported_locked", not bool(report_gate.get("allowed", true)), "notice khóa sửa truyện chờ khiếu nại")
	# Khi Trung tâm Tố cáo đã xác nhận vi phạm và tác giả đang mở khiếu nại:
	var appeal_case := {"target": RT.TARGET_STORY, "status": RT.STATUS_L1_APPROVED, "stage": RT.STAGE_APPEAL, "appeal": {"state": RT.APPEAL_OPEN}}
	var appeal_gate: Dictionary = GATE.evaluate(story, notice, NOW, appeal_case)
	t.check("edit_confirmed_appeal_blocked", not bool(appeal_gate.get("allowed", true)), "must block")
	t.check("edit_confirmed_appeal_mode", str(appeal_gate.get("mode", "")) == GATE.MODE_APPEAL, str(appeal_gate.get("mode", "")))
	t.check("edit_confirmed_appeal_reason", str(appeal_gate.get("reason", "")).contains("vi phạm"), str(appeal_gate.get("reason", "")))
	t.check("edit_appeal_blocked", not bool(GATE.evaluate(story, appeal, NOW).get("allowed", true)), "appeal blocks")
	t.check("edit_forfeited_blocked", not bool(GATE.evaluate(story, forfeited, NOW).get("allowed", true)), "forfeited blocks")
	t.check("edit_story_deleted_blocked", not bool(GATE.evaluate({}, refunded, NOW).get("allowed", true)), "deleted story blocks")


func _check_penalty(t: TestRun) -> void:
	var fresh := _escrow(TYPES.STATUS_FORFEITED, NOW - 2 * DAY, {"resolution": {"at": NOW - 2 * DAY}})
	var old := _escrow(TYPES.STATUS_FORFEITED, NOW - 40 * DAY, {"resolution": {"at": NOW - 40 * DAY}})
	var ban_now: Dictionary = PENALTY.ban_status([fresh], NOW)
	t.check("ban_active", bool(ban_now.get("active", false)), str(ban_now))
	t.check("ban_days_left", int(ban_now.get("days_left", 0)) == 8, str(ban_now.get("days_left", 0)))
	var block: Dictionary = PENALTY.can_publish_new([fresh], NOW)
	t.check("ban_blocks_new", not bool(block.get("ok", true)), str(block.get("message", "")))
	t.check("ban_message_10", str(block.get("message", "")).contains("10 ngày"), str(block.get("message", "")))
	t.check("ban_message_edit_allowed", str(block.get("message", "")).contains("Sửa truyện"), str(block.get("message", "")))
	t.check("ban_expired", not bool(PENALTY.ban_status([old], NOW).get("active", true)), str(old))
	t.check("ban_allows_publish", bool(PENALTY.can_publish_new([old], NOW).get("ok", false)), "expired ban")
	t.check("ban_ignores_refunded", bool(PENALTY.can_publish_new([_escrow(TYPES.STATUS_REFUNDED, NOW - 100 * DAY)], NOW).get("ok", false)), "refunded is not a penalty")
	var gate_story: Dictionary = GATE.evaluate(_story(), _escrow(TYPES.STATUS_REFUNDED, NOW - 100 * DAY), NOW)
	t.check("ban_edit_unaffected", bool(gate_story.get("allowed", false)), "editing existing story stays open")
