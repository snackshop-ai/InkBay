extends RefCounted

## Smoke test cho Chứng chỉ Ngôn ngữ bản địa (NATIVE) trên Godot:
## 12 mục / 100 điểm (A 5x7, B 5x7, C 2x15), chấm tự động bằng Code +
## Structured Rubric, đạt >= 80/100 và không sai câu điểm liệt, cooldown 72 giờ,
## ngân hàng 12 ngôn ngữ chống trùng lặp, 100% văn bản, không phát INK.

const T := preload("res://scripts/language_exam_types.gd")
const Bank := preload("res://scripts/language_exam_question_bank.gd")
const Grader := preload("res://scripts/language_exam_grader.gd")
const State := preload("res://scripts/language_exam_state.gd")
const Resolver := preload("res://scripts/certificate_details_resolver.gd")
const S := preload("res://scripts/language_exam_strings.gd")
const World := preload("res://scripts/world_languages_catalog.gd")
const Lang := preload("res://scripts/language_resolver.gd")
const UiWorld := preload("res://scripts/world_ui_languages.gd")
const UiTrans := preload("res://scripts/ai_ui_translator.gd")
const Gloss := preload("res://scripts/ui_language_glossaries.gd")

const NOW := 1764000000


func run() -> Dictionary:
    var out: Dictionary = {}
    _check_types(out)
    _check_bank(out)
    _check_paper(out)
    _check_grading(out)
    _check_flags(out)
    _check_state(out)
    _check_resolver(out)
    _check_world(out)
    _check_ui_language_flow(out)
    _check_strings(out)
    _check_screen_source(out)
    out["smoke_total"] = _bool_count(out)
    out["smoke_failed_count"] = _failed_count(out)
    out["smoke_passed"] = _failed_count(out) == 0
    return out


func _check_types(out: Dictionary) -> void:
    var weight_sum := 0.0
    var count_sum := 0
    var point_sum := 0.0
    for group in T.GROUPS:
        weight_sum += T.group_weight(group)
        count_sum += T.group_question_count(group)
        point_sum += T.group_points(group) * T.group_question_count(group)
    _check(out, "nat_three_groups", T.GROUPS.size() == 3, T.GROUPS)
    _check(out, "nat_weights_sum_100", is_equal_approx(weight_sum, 100.0), weight_sum)
    _check(out, "nat_counts_sum_12", count_sum == T.EXAM_QUESTION_COUNT and count_sum == 12, count_sum)
    _check(out, "nat_points_sum_100", is_equal_approx(point_sum, 100.0), point_sum)
    _check(out, "nat_group_counts_5_5_2", T.group_question_count(T.GROUP_A) == 5 and T.group_question_count(T.GROUP_B) == 5 and T.group_question_count(T.GROUP_C) == 2, T.GROUP_ITEM_COUNTS)
    _check(out, "nat_item_points_7_7_15", is_equal_approx(T.group_points(T.GROUP_A), 7.0) and is_equal_approx(T.group_points(T.GROUP_B), 7.0) and is_equal_approx(T.group_points(T.GROUP_C), 15.0), T.GROUP_ITEM_POINTS)
    _check(out, "nat_rubric_three_criteria", T.RUBRIC_CRITERIA == 3 and is_equal_approx(T.RUBRIC_CRITERION_POINTS, 5.0) and T.RUBRIC_KEYS.size() == 3, T.RUBRIC_KEYS)
    _check(out, "nat_pass_80", T.PASS_SCORE == 80 and T.TOTAL_PASS_PERCENT == 80, T.PASS_SCORE)
    _check(out, "nat_group_floor_zero", T.GROUP_PASS_PERCENT == 0, T.GROUP_PASS_PERCENT)
    _check(out, "nat_cooldown_72h", T.RETRY_COOLDOWN_HOURS == 72, T.RETRY_COOLDOWN_HOURS)
    _check(out, "nat_min_seconds_90", T.MIN_EXAM_SECONDS == 90, T.MIN_EXAM_SECONDS)
    _check(out, "nat_post_review_off", not T.POST_REVIEW_ENABLED, T.POST_REVIEW_ENABLED)
    _check(out, "nat_three_criticalls", T.CRITICAL_KINDS.size() == 3 and T.CRITICAL_KINDS.has(T.CRITICAL_MACHINE) and T.CRITICAL_KINDS.has(T.CRITICAL_LAYER) and T.CRITICAL_KINDS.has(T.CRITICAL_BYPASS), T.CRITICAL_KINDS)
    _check(out, "nat_twelve_languages", T.LANGUAGES.size() == 12, T.LANGUAGES.size())
    _check(out, "nat_clock", T.format_clock(605) == "10:05", T.format_clock(605))


func _check_bank(out: Dictionary) -> void:
    var issues := Bank.coverage_issues()
    _check(out, "nat_bank_coverage_clean", issues.is_empty(), issues)
    var langs := Bank.supported_languages()
    _check(out, "nat_bank_12_languages", langs.size() == 12, langs)
    var missing: Array = []
    var thin: Array = []
    for entry in T.LANGUAGES:
        var code := str((entry as Dictionary).get("code", ""))
        if not langs.has(code):
            missing.append(code)
        if Bank.item_count(code) < 60:
            thin.append("%s=%d" % [code, Bank.item_count(code)])
    _check(out, "nat_bank_all_languages", missing.is_empty(), missing)
    _check(out, "nat_bank_60_per_language", thin.is_empty(), thin)
    var total := Bank.total_item_count()
    _check(out, "nat_bank_total_720", total >= 720, total)
    _check(out, "nat_bank_duration", Bank.duration_for("en") == 2700 and Bank.duration_for("fr") == 2700, Bank.duration_for("en"))


func _check_paper(out: Dictionary) -> void:
    var paper := Bank.build_paper("en", NOW, 4242, [])
    _check(out, "nat_paper_language", str(paper.get("language", "")) == "en", paper.get("language", ""))
    _check(out, "nat_paper_duration", int(paper.get("duration_seconds", 0)) == 2700, paper.get("duration_seconds", 0))
    var questions: Array = paper.get("questions", [])
    _check(out, "nat_paper_12_items", questions.size() == 12, questions.size())
    var counts: Dictionary = paper.get("group_counts", {})
    _check(out, "nat_paper_5_5_2", int(counts.get(T.GROUP_A, 0)) == 5 and int(counts.get(T.GROUP_B, 0)) == 5 and int(counts.get(T.GROUP_C, 0)) == 2, counts)
    var ids: Dictionary = {}
    var options_ok := true
    var rubric_ok := true
    var criticals: Dictionary = {}
    var formats: Dictionary = {}
    for question in questions:
        var row: Dictionary = question
        ids[str(row.get("id", ""))] = true
        var critical := str(row.get("critical", ""))
        if not critical.is_empty():
            criticals[critical] = true
        if str(row.get("kind", "")) == "rubric":
            formats[str(row.get("format", ""))] = true
            var rubric: Array = row.get("rubric", [])
            var picks: Array = row.get("correct_picks", [])
            if rubric.size() != 3 or picks.size() != 3:
                rubric_ok = false
            for criterion in rubric:
                if ((criterion as Dictionary).get("levels", []) as Array).size() != 3:
                    rubric_ok = false
            for pick in picks:
                if int(pick) < 0 or int(pick) > 2:
                    rubric_ok = false
            if str(row.get("excerpt", "")).strip_edges().is_empty():
                rubric_ok = false
        else:
            var texts: Dictionary = {}
            for option in row.get("options", []):
                texts[str((option as Dictionary).get("text", "")).strip_edges()] = true
            if texts.size() != 4:
                options_ok = false
            if not T.is_option(str(row.get("correct_option_id", ""))):
                options_ok = false
    _check(out, "nat_paper_unique_ids", ids.size() == 12, ids.size())
    _check(out, "nat_paper_four_options", options_ok, "four distinct options per choice item")
    _check(out, "nat_paper_rubric_shape", rubric_ok, "3 criteria x 3 levels, 3 picks in range")
    _check(out, "nat_paper_three_criticalls", criticals.size() == 3, criticals)
    _check(out, "nat_paper_novel_comic", formats.has("NOVEL") and formats.has("COMIC"), formats)

    var bad: Array = []
    for entry in T.LANGUAGES:
        var code := str((entry as Dictionary).get("code", ""))
        var built := Bank.build_paper(code, NOW, 900 + code.hash(), [])
        var rows: Array = built.get("questions", [])
        var group_counts: Dictionary = built.get("group_counts", {})
        if rows.size() != 12:
            bad.append("%s=%d" % [code, rows.size()])
        if int(group_counts.get(T.GROUP_A, 0)) != 5 or int(group_counts.get(T.GROUP_B, 0)) != 5 or int(group_counts.get(T.GROUP_C, 0)) != 2:
            bad.append("%s-groups" % code)
        var kinds: Dictionary = {}
        for question in rows:
            var kind := str((question as Dictionary).get("critical", ""))
            if not kind.is_empty():
                kinds[kind] = true
        if kinds.size() != 3:
            bad.append("%s-criticals" % code)
    _check(out, "nat_paper_all_languages", bad.is_empty(), bad)

    var same_a := Bank.build_paper("vi", NOW, 77, [])
    var same_b := Bank.build_paper("vi", NOW, 77, [])
    var a_ids := _ids(same_a)
    _check(out, "nat_paper_deterministic_seed", a_ids == _ids(same_b), "same seed must rebuild the same paper")
    var other := Bank.build_paper("vi", NOW + 1, 78, a_ids)
    var other_ids := _ids(other)
    var overlap := 0
    for id in other_ids:
        if a_ids.has(id):
            overlap += 1
    _check(out, "nat_paper_unseen_first", overlap <= 4, overlap)


func _ids(paper: Dictionary) -> Array:
    var out: Array = []
    for question in paper.get("questions", []):
        out.append(str((question as Dictionary).get("id", "")))
    return out


func _signals(elapsed: int, switches: int = 0, timeout: bool = false) -> Dictionary:
    return {
        "started_at": NOW - elapsed,
        "submitted_at": NOW,
        "completion_duration_seconds": elapsed,
        "tab_or_screen_blur_count": switches,
        "submitted_by_timeout": timeout,
    }


func _wrong_option(question: Dictionary) -> String:
    var correct := str(question.get("correct_option_id", ""))
    for option in question.get("options", []):
        var row: Dictionary = option
        if str(row.get("id", "")) != correct:
            return str(row.get("id", ""))
    return correct


func _wrong_picks(question: Dictionary, bad_count: int) -> Array:
    var picks: Array = (question.get("correct_picks", []) as Array).duplicate()
    var start := maxi(0, picks.size() - bad_count)
    for index in range(start, picks.size()):
        picks[index] = (int(picks[index]) + 1) % 3
    return picks


func _first_choice(paper: Dictionary, group: String, need_critical: bool) -> Dictionary:
    for question in paper.get("questions", []):
        var row: Dictionary = question
        if str(row.get("kind", "")) != "choice" or str(row.get("group", "")) != group:
            continue
        var critical := str(row.get("critical", ""))
        if need_critical and critical.is_empty():
            continue
        if not need_critical and not critical.is_empty():
            continue
        return row
    return {}


func _first_rubric(paper: Dictionary) -> Dictionary:
    for question in paper.get("questions", []):
        var row: Dictionary = question
        if str(row.get("kind", "")) == "rubric":
            return row
    return {}


func _earned_for(report: Dictionary, question_id: String) -> float:
    for result in report.get("question_results", []):
        var row: Dictionary = result
        if str(row.get("question_id", "")) == question_id:
            return float(row.get("earned_points", 0.0))
    return -1.0

func _check_grading(out: Dictionary) -> void:
    var paper := Bank.build_paper("en", NOW, 99, [])
    var answers := Bank.all_correct_answers(paper)
    var perfect := Grader.grade(paper, answers, _signals(1200))
    _check(out, "nat_grade_perfect_100", is_equal_approx(float(perfect.get("score", 0.0)), 100.0), perfect.get("score", 0.0))
    _check(out, "nat_grade_perfect_passed", bool(perfect.get("passed", false)), perfect.get("decision", ""))
    _check(out, "nat_grade_answered_12", int(perfect.get("answered_count", 0)) == 12, perfect.get("answered_count", 0))
    _check(out, "nat_grade_no_flags", (perfect.get("flags", []) as Array).is_empty(), perfect.get("flags", []))
    _check(out, "nat_grade_pass_decision", str(perfect.get("decision", "")) == T.DECISION_PASS, perfect.get("decision", ""))

    var a_row := _first_choice(paper, T.GROUP_A, false)
    var one := answers.duplicate()
    one[str(a_row.get("id", ""))] = _wrong_option(a_row)
    var one_report := Grader.grade(paper, one, _signals(1200))
    _check(out, "nat_grade_one_miss_93", is_equal_approx(float(one_report.get("score", 0.0)), 93.0), one_report.get("score", 0.0))
    _check(out, "nat_grade_one_miss_passes", bool(one_report.get("passed", false)), one_report.get("decision", ""))

    var rubric_row := _first_rubric(paper)
    var rubric_id := str(rubric_row.get("id", ""))
    var rubric_fail := answers.duplicate()
    rubric_fail[rubric_id] = _wrong_picks(rubric_row, 3)
    var rubric_report := Grader.grade(paper, rubric_fail, _signals(1200))
    _check(out, "nat_grade_rubric_miss_85", is_equal_approx(float(rubric_report.get("score", 0.0)), 85.0), rubric_report.get("score", 0.0))
    _check(out, "nat_grade_rubric_miss_passes", bool(rubric_report.get("passed", false)), rubric_report.get("decision", ""))

    var partial := answers.duplicate()
    partial[rubric_id] = _wrong_picks(rubric_row, 1)
    var partial_report := Grader.grade(paper, partial, _signals(1200))
    _check(out, "nat_grade_partial_rubric_10", is_equal_approx(_earned_for(partial_report, rubric_id), 10.0), _earned_for(partial_report, rubric_id))
    _check(out, "nat_grade_partial_score_95", is_equal_approx(float(partial_report.get("score", 0.0)), 95.0), partial_report.get("score", 0.0))

    var two := answers.duplicate()
    two[str(a_row.get("id", ""))] = _wrong_option(a_row)
    two[rubric_id] = _wrong_picks(rubric_row, 3)
    var two_report := Grader.grade(paper, two, _signals(1200))
    _check(out, "nat_grade_two_miss_78", is_equal_approx(float(two_report.get("score", 0.0)), 78.0), two_report.get("score", 0.0))
    _check(out, "nat_grade_two_miss_fails", not bool(two_report.get("passed", true)) and str(two_report.get("decision", "")) == T.DECISION_FAIL, two_report.get("decision", ""))

    var critical_row := _first_choice(paper, T.GROUP_A, true)
    var crit := answers.duplicate()
    crit[str(critical_row.get("id", ""))] = _wrong_option(critical_row)
    var crit_report := Grader.grade(paper, crit, _signals(1200))
    _check(out, "nat_grade_critical_score_93", is_equal_approx(float(crit_report.get("score", 0.0)), 93.0), crit_report.get("score", 0.0))
    _check(out, "nat_grade_critical_blocks", not bool(crit_report.get("passed", true)) and not bool(crit_report.get("critical_ok", true)), crit_report.get("critical_failed", []))
    _check(out, "nat_grade_critical_decision", str(crit_report.get("decision", "")) == T.DECISION_CRITICAL, crit_report.get("decision", ""))
    var bites := 0
    for item in crit_report.get("critical_failed", []):
        var row: Dictionary = item
        if str(row.get("kind", "")) == str(critical_row.get("critical", "")):
            bites += 1
    _check(out, "nat_grade_critical_kind_listed", bites == 1, crit_report.get("critical_failed", []))

    var rush := Grader.grade(paper, answers, _signals(30))
    _check(out, "nat_grade_anomaly_30s", str(rush.get("decision", "")) == T.DECISION_ANOMALY and not bool(rush.get("passed", true)), rush.get("decision", ""))
    _check(out, "nat_grade_reading_floor", int(rush.get("reading_floor_seconds", 0)) >= 60, rush.get("reading_floor_seconds", 0))


func _check_flags(out: Dictionary) -> void:
    var paper := Bank.build_paper("ja", NOW, 7, [])
    var answers := Bank.all_correct_answers(paper)
    var first := str((paper.get("questions", [])[0] as Dictionary).get("id", ""))
    answers.erase(first)
    var report := Grader.grade(paper, answers, _signals(1800, 7, true))
    var codes: Array = []
    for flag in report.get("flags", []):
        codes.append(str((flag as Dictionary).get("code", "")))
    _check(out, "nat_flag_timeout", codes.has(T.FLAG_TIMEOUT), codes)
    _check(out, "nat_flag_switching", codes.has(T.FLAG_SWITCHING), codes)
    _check(out, "nat_flag_incomplete", codes.has(T.FLAG_INCOMPLETE), codes)
    _check(out, "nat_flag_high_priority", str(report.get("review_priority", "")) == "high", report.get("review_priority", ""))
    var rush := Grader.grade(paper, answers, _signals(20))
    var rush_codes: Array = []
    for flag in rush.get("flags", []):
        rush_codes.append(str((flag as Dictionary).get("code", "")))
    _check(out, "nat_flag_too_fast", rush_codes.has(T.FLAG_TOO_FAST), rush_codes)
    _check(out, "nat_flag_min_duration", rush_codes.has(T.FLAG_MIN_DURATION), rush_codes)


func _wrong_answer(question: Dictionary) -> Variant:
    if str(question.get("kind", "")) == "rubric":
        return _wrong_picks(question, 3)
    return _wrong_option(question)


func _check_state(out: Dictionary) -> void:
    var state := State.new()
    state.persist = false
    state.initialize("smoke", false)
    state.set_now_override(NOW)
    _check(out, "nat_state_fresh", state.status("en") == T.STATUS_NOT_STARTED, state.status("en"))
    var started := state.start_attempt("en", 5150)
    _check(out, "nat_state_start_ok", bool(started.get("ok", false)), started)
    var paper: Dictionary = started.get("paper", {})
    _check(out, "nat_state_paper_12", (paper.get("questions", []) as Array).size() == 12, (paper.get("questions", []) as Array).size())
    var submitted := state.submit("en", paper, Bank.all_correct_answers(paper), _signals(1000))
    _check(out, "nat_state_submit_ok", bool(submitted.get("ok", false)), submitted)
    _check(out, "nat_state_active_after_pass", state.status("en") == T.STATUS_ACTIVE, state.status("en"))
    _check(out, "nat_state_no_cooldown_pass", state.cooldown_remaining("en") == 0, state.cooldown_remaining("en"))
    var latest := state.latest_attempt("en")
    var code := str(latest.get("certificate_code", ""))
    _check(out, "nat_state_certificate_code", code.begins_with("IB-EN-") and code.length() >= 16, code)
    _check(out, "nat_state_seen_12", (state.record_for("en").get("seen", []) as Array).size() == 12, (state.record_for("en").get("seen", []) as Array).size())
    var blocked := state.start_attempt("en", 5151)
    _check(out, "nat_state_active_blocks_retake", not bool(blocked.get("ok", true)) and str(blocked.get("error", "")) == T.ERROR_STATUS_LOCKED, blocked)

    var vi_start := state.start_attempt("vi", 5152)
    _check(out, "nat_state_vi_start", bool(vi_start.get("ok", false)), vi_start)
    var vi_paper: Dictionary = vi_start.get("paper", {})
    var vi_answers: Dictionary = {}
    for question in vi_paper.get("questions", []):
        var row: Dictionary = question
        vi_answers[str(row.get("id", ""))] = _wrong_answer(row)
    var failed := state.submit("vi", vi_paper, vi_answers, _signals(1000))
    _check(out, "nat_state_fail_ok", bool(failed.get("ok", false)), failed)
    _check(out, "nat_state_fail_resets", state.status("vi") == T.STATUS_NOT_STARTED, state.status("vi"))
    var cooldown := state.cooldown_remaining("vi")
    _check(out, "nat_state_fail_cooldown_72h", cooldown > 71 * 3600 and cooldown <= 72 * 3600, cooldown)
    _check(out, "nat_state_fail_seen_12", (state.record_for("vi").get("seen", []) as Array).size() == 12, (state.record_for("vi").get("seen", []) as Array).size())
    var cooling := state.start_attempt("vi", 5153)
    _check(out, "nat_state_cooldown_blocks", str(cooling.get("error", "")) == T.ERROR_RETRY_COOLDOWN, cooling)
    state.clear_cooldown("vi")
    var retry := state.start_attempt("vi", 5154)
    _check(out, "nat_state_retry_ok", bool(retry.get("ok", false)), retry)
    var retry_paper: Dictionary = retry.get("paper", {})
    _check(out, "nat_state_retry_excludes_seen", int(retry_paper.get("excluded_count", 0)) >= 12, retry_paper.get("excluded_count", 0))
    var first_ids := _ids(vi_paper)
    var retry_overlap := 0
    for id in _ids(retry_paper):
        if first_ids.has(id):
            retry_overlap += 1
    _check(out, "nat_state_retry_unseen_first", retry_overlap <= 4, retry_overlap)
    _check(out, "nat_state_other_language_independent", state.status("ja") == T.STATUS_NOT_STARTED, state.status("ja"))

    state.set_preview_status("ja", T.STATUS_PENDING_REVIEW)
    _check(out, "nat_state_pending_status", state.status("ja") == T.STATUS_PENDING_REVIEW, state.status("ja"))
    var pending_start := state.start_attempt("ja", 5155)
    _check(out, "nat_state_pending_locks", not bool(pending_start.get("ok", true)) and str(pending_start.get("error", "")) == T.ERROR_STATUS_LOCKED, pending_start)
    var record: Dictionary = state.record_for("ja").duplicate(true)
    record["attempts"] = [{
        "id": "pending-ja",
        "language": "ja",
        "paper": {},
        "answers": {},
        "report": {},
        "submitted_at": NOW - 3600,
        "resolved_at": 0,
        "review_outcome": "",
        "certificate_code": "",
    }]
    state.records["ja"] = record
    var resolved := state.resolve_review("ja", T.OUTCOME_FAIL)
    _check(out, "nat_state_resolve_fail_ok", bool(resolved.get("ok", false)), resolved)
    _check(out, "nat_state_resolve_fail_resets", state.status("ja") == T.STATUS_NOT_STARTED, state.status("ja"))
    _check(out, "nat_state_resolve_fail_cooldown", state.cooldown_remaining("ja") > 71 * 3600, state.cooldown_remaining("ja"))
    state.set_preview_status("ja", T.STATUS_ACTIVE)
    var ja_code := str(state.latest_attempt("ja").get("certificate_code", ""))
    _check(out, "nat_state_preview_no_code", ja_code.is_empty(), ja_code)
    _check(out, "nat_state_preview_not_evidence", state.native_evidence_status("ja") != T.STATUS_ACTIVE, state.native_evidence_status("ja"))
    var unknown := state.start_attempt("ar")
    _check(out, "nat_state_unknown_bank", str(unknown.get("error", "")) == T.ERROR_BANK_UNAVAILABLE, unknown)

func _check_resolver(out: Dictionary) -> void:
    var state := State.new()
    state.persist = false
    state.initialize("smoke", false)
    state.set_now_override(NOW)
    var vi_start := state.start_attempt("vi", 6161)
    var vi_paper: Dictionary = vi_start.get("paper", {})
    state.submit("vi", vi_paper, Bank.all_correct_answers(vi_paper), _signals(1200))
    var details := Resolver.build(state, "vi", {})
    _check(out, "nat_cert_native_active", str(Resolver.row_for(details, "vi").get("status", "")) == T.STATUS_ACTIVE, Resolver.row_for(details, "vi"))
    _check(out, "nat_cert_moderation_eligible", str(details.get("moderation", {}).get("status", "")) == Resolver.ROLE_ELIGIBLE, details.get("moderation", {}))
    _check(out, "nat_cert_evaluation_eligible", str(details.get("evaluation", {}).get("status", "")) == Resolver.ROLE_ELIGIBLE, details.get("evaluation", {}))
    _check(out, "nat_cert_translator_badge_not_derived", not bool(details.get("has_translator_badge", true)), details.get("has_translator_badge", true))
    _check(out, "nat_cert_translator_not_derived_from_native", _translator_row(details, "vi").get("status", "") == T.STATUS_NOT_STARTED, _translator_row(details, "vi"))
    var translator_store := FakeRoleStore.new()
    translator_store.native["vi"] = T.STATUS_ACTIVE
    translator_store.role["vi"] = "ACTIVE"
    var with_translator := Resolver.build(state, "vi", {"translator_cert": translator_store})
    _check(out, "nat_cert_translator_active_from_store", _translator_row(with_translator, "vi").get("status", "") == T.STATUS_ACTIVE, _translator_row(with_translator, "vi"))
    _check(out, "nat_cert_registry_translator", str((with_translator.get("certifiedLanguages", {}) as Dictionary).get("vi", {}).get("translatorStatus", "")) == "ACTIVE", with_translator.get("certifiedLanguages", {}))
    var blank := State.new()
    blank.persist = false
    blank.initialize("smoke", false)
    blank.set_now_override(NOW)
    var locked := Resolver.build(blank, "vi", {})
    _check(out, "nat_cert_moderation_needs_language", str(locked.get("moderation", {}).get("status", "")) == Resolver.ROLE_LOCKED, locked.get("moderation", {}))
    _check(out, "nat_cert_moderation_block_reason", str(locked.get("moderation", {}).get("blocking_reason", "")) == Resolver.BLOCK_LANGUAGE, locked.get("moderation", {}))
    _check(out, "nat_cert_evaluation_needs_language", str(locked.get("evaluation", {}).get("status", "")) == Resolver.ROLE_LOCKED, locked.get("evaluation", {}))
    _check(out, "nat_cert_evaluation_block_reason", str(locked.get("evaluation", {}).get("blocking_reason", "")) == Resolver.BLOCK_LANGUAGE, locked.get("evaluation", {}))
    _check(out, "nat_cert_start_available", bool(Resolver.row_for(locked, "vi").get("can_start_exam", false)), Resolver.row_for(locked, "vi"))
    var authored := Resolver.build(state, "vi", {"author": true, "translator": false})
    var blank_author := Resolver.build(blank, "vi", {"author": true, "translator": false})
    _check(out, "nat_cert_blank_author_needs_language", str(blank_author.get("moderation", {}).get("blocking_reason", "")) == Resolver.BLOCK_LANGUAGE, blank_author.get("moderation", {}))
    _check(out, "nat_cert_author_blocks_moderation", str(authored.get("moderation", {}).get("blocking_reason", "")) == Resolver.BLOCK_AUTHOR, authored.get("moderation", {}))
    _check(out, "nat_cert_author_blocks_evaluation", str(authored.get("evaluation", {}).get("status", "")) == Resolver.ROLE_LOCKED, authored.get("evaluation", {}))
    blank.set_preview_status("vi", T.STATUS_PENDING_REVIEW)
    var pending := Resolver.build(blank, "vi", {})
    var pending_row := Resolver.row_for(pending, "vi")
    _check(out, "nat_cert_pending_lock_reason", str(pending_row.get("lock_reason", "")) == Resolver.LOCK_PENDING, pending_row)
    _check(out, "nat_cert_pending_no_exam", not bool(pending_row.get("can_start_exam", true)), pending_row)
    _check(out, "nat_cert_pending_leaves_translator_locked", _translator_row(pending, "vi").get("status", "") == T.STATUS_NOT_STARTED, _translator_row(pending, "vi"))
    var unsupported := Resolver.build(blank, "ar", {})
    var ar_row := Resolver.row_for(unsupported, "ar")
    _check(out, "nat_cert_no_bank_row", str(ar_row.get("lock_reason", "")) == Resolver.LOCK_NO_BANK, ar_row)


func _translator_row(details: Dictionary, language: String) -> Dictionary:
    for row in details.get("translator", []):
        if str((row as Dictionary).get("language", "")) == language:
            return row
    return {}


func _check_world(out: Dictionary) -> void:
    _check(out, "world_catalogue_broad", World.count() >= 90, World.count())
    var found := World.search("tieng nhat")
    _check(out, "world_search_no_diacritics", not found.is_empty() and str((found[0] as Dictionary).get("code", "")) == "ja", found)
    var by_code := World.search("VI")
    _check(out, "world_search_code_vi", not by_code.is_empty() and str((by_code[0] as Dictionary).get("code", "")) == "vi", by_code)
    var by_legacy := World.search("vie")
    _check(out, "world_search_legacy_vi", not by_legacy.is_empty() and str((by_legacy[0] as Dictionary).get("code", "")) == "vi", by_legacy)
    var by_bcp := World.search("vi-VN")
    _check(out, "world_search_bcp47_vi", not by_bcp.is_empty() and str((by_bcp[0] as Dictionary).get("code", "")) == "vi", by_bcp)
    _check(out, "world_alias_eng", World.canonicalize("eng") == "en", World.canonicalize("eng"))
    _check(out, "world_alias_zho", World.canonicalize("zho") == "zh", World.canonicalize("zho"))
    var rtl := World.find("ar")
    _check(out, "world_rtl_arabic", str(rtl.get("dir", "")) == "rtl", rtl)
    _check(out, "world_ui_bundle_vi", World.has_full_ui("vi"), World.has_full_ui("vi"))
    _check(out, "world_ui_fallback_ja", not World.has_full_ui("ja") and Lang.resolve_ui_language("ja") == "en", Lang.resolve_ui_language("ja"))
    _check(out, "world_exam_support_ready", bool(Lang.exam_support("ja").get("ready", false)), Lang.exam_support("ja"))
    _check(out, "world_exam_support_ready_fr", bool(Lang.exam_support("fr").get("ready", false)), Lang.exam_support("fr"))
    _check(out, "world_exam_support_pending", str(Lang.exam_support("ar").get("status", "")) == "BANK_PENDING", Lang.exam_support("ar"))
    AppLanguage.set_code("ja")
    _check(out, "app_language_pinned_ja", AppLanguage.code() == "ja" and AppLanguage.requested_code() == "ja" and AppLanguage.has_full_bundle(), AppLanguage.code())
    _check(out, "app_language_glossary_ja", AppLanguage.t("Cài đặt") == "設定", AppLanguage.t("Cài đặt"))
    AppLanguage.set_code("sw")
    _check(out, "app_language_ai_sw_translated", AppLanguage.code() == "sw" and AppLanguage.is_ai_translated() and AppLanguage.t("Xem chi tiết") != "Xem chi tiết" and not AppLanguage.t("Xem chi tiết").is_empty(), AppLanguage.t("Xem chi tiết"))
    AppLanguage.set_code("en")
    _check(out, "app_language_en_bundle", AppLanguage.t("Cài đặt") == "Settings", AppLanguage.t("Cài đặt"))
    AppLanguage.set_code("vi")
    _check(out, "app_language_vi_source", AppLanguage.code() == "vi" and AppLanguage.t("Cài đặt") == "Cài đặt", AppLanguage.t("Cài đặt"))
    var picker_source := FileAccess.get_file_as_string("res://scripts/mobile/world_language_picker_sheet.gd")
    var profile_source := FileAccess.get_file_as_string("res://scripts/mobile/m_profile.gd")
    _check(out, "picker_ui_mode", picker_source.contains("picker_ui_title") and picker_source.contains("has_full_ui"), "ui picker mode missing")
    _check(out, "profile_global_picker", profile_source.contains("UiLanguageSheet.open") and profile_source.contains("AppLanguage.requested_code"), "profile picker missing")
    _check(out, "profile_ai_warning", profile_source.contains("AiTranslationWarningSheet.open") and profile_source.contains("WorldUiLanguages.is_pinned"), "profile ai warning missing")


func _check_ui_language_flow(out: Dictionary) -> void:
    _check(out, "ui_priority_count", UiWorld.PRIORITY_CODES.size() == 12, UiWorld.PRIORITY_CODES.size())
    _check(out, "ui_tier_standard_vi", UiWorld.tier_for("vi") == UiWorld.TIER_STANDARD, UiWorld.tier_for("vi"))
    _check(out, "ui_tier_ai_sw", UiWorld.tier_for("sw") == UiWorld.TIER_AI, UiWorld.tier_for("sw"))
    var leaked := 0
    for row in UiWorld.world_items("", 0):
        if UiWorld.PRIORITY_CODES.has(str((row as Dictionary).get("code", ""))):
            leaked += 1
    _check(out, "ui_world_excludes_pinned", leaked == 0, leaked)
    _check(out, "ui_cache_key", UiTrans.cache_key("sw") == "sw:%d" % UiTrans.UI_SCHEMA_VERSION, UiTrans.cache_key("sw"))
    _check(out, "ui_glossary_ten", Gloss.GLOSSARIES.size() == 10, Gloss.GLOSSARIES.size())
    var missing: Array = []
    for code in UiWorld.PRIORITY_CODES:
        if code == "en" or code == "vi":
            continue
        var entry: Dictionary = Gloss.entry(code)
        if str(entry.get("Cài đặt", "")).is_empty() or str(entry.get("Chứng chỉ của tôi", "")).is_empty():
            missing.append(code)
    _check(out, "ui_glossary_priority_complete", missing.is_empty(), missing)
    var sheet_source := FileAccess.get_file_as_string("res://scripts/mobile/ui_language_sheet.gd")
    var warn_source := FileAccess.get_file_as_string("res://scripts/mobile/ai_translation_warning_sheet.gd")
    _check(out, "ui_sheet_pinned_and_search", sheet_source.contains("pinned_items") and sheet_source.contains("Tìm ngôn ngữ"), "sheet missing")
    _check(out, "ui_warning_two_choices", warn_source.contains("Dùng bản dịch AI") and warn_source.contains("Chuyển sang tiếng Anh (en)"), "warning choices missing")


func _check_strings(out: Dictionary) -> void:
    var missing := S.missing_keys()
    _check(out, "copy_key_parity", missing.is_empty(), missing)
    _check(out, "copy_vi_title", S.t("title", "vi").to_lower().contains("chứng chỉ"), S.t("title", "vi"))
    _check(out, "copy_en_title", S.t("title", "en").to_lower().contains("certificate"), S.t("title", "en"))
    _check(out, "copy_threshold_80", S.t("threshold_rule", "vi").contains("80/100"), S.t("threshold_rule", "vi"))
    _check(out, "copy_rate_fixed", S.t("rate_note", "vi").contains("100 INK = 1 Pi"), S.t("rate_note", "vi"))
    _check(out, "copy_text_only", S.t("text_only_note", "vi").contains("không có phần nghe"), S.t("text_only_note", "vi"))
    _check(out, "copy_cert_language_title", S.t("cert_language", "vi") == "Chứng chỉ ngôn ngữ bản địa", S.t("cert_language", "vi"))
    _check(out, "copy_cert_moderation_title", S.t("cert_moderation", "vi") == "Chứng chỉ kiểm duyệt", S.t("cert_moderation", "vi"))
    _check(out, "copy_cert_evaluation_title", S.t("cert_evaluation", "vi") == "Chứng chỉ đánh giá", S.t("cert_evaluation", "vi"))
    _check(out, "copy_cert_translator_title", S.t("cert_translator", "vi") == "Chứng chỉ dịch thuật", S.t("cert_translator", "vi"))
    for status in T.STATUSES:
        _check(out, "copy_status_%s_vi" % status, not S.status_label(status, "vi").is_empty(), status)
        _check(out, "copy_status_%s_en" % status, not S.status_label(status, "en").is_empty(), status)
    for decision in [T.DECISION_PASS, T.DECISION_FAIL, T.DECISION_CRITICAL, T.DECISION_ANOMALY]:
        _check(out, "copy_decision_%s" % decision, not S.t("decision_%s" % decision, "vi").is_empty() and not S.t("decision_%s" % decision, "en").is_empty(), decision)
    for group in T.GROUPS:
        _check(out, "copy_group_%s" % group, not S.t("group_%s" % group, "vi").is_empty() and not S.t("group_%s_hint" % group, "vi").is_empty(), group)


func _check_screen_source(out: Dictionary) -> void:
    var screen := FileAccess.get_file_as_string("res://scripts/mobile/m_language_exam.gd")
    _check(out, "nat_screen_no_audio", not screen.to_lower().contains("audio"), "no audio in the exam screen")
    _check(out, "nat_screen_no_ellipsis", not screen.contains("…") and not screen.to_lower().contains("ellipsis"), "no single-line truncation")
    _check(out, "nat_screen_autowrap", screen.contains("AUTOWRAP_WORD_SMART"), "long languages must wrap")
    _check(out, "nat_screen_timer", screen.contains("_remaining()") and screen.contains("_submit(true)"), "timer auto-submit missing")
    _check(out, "nat_screen_focus_signal", screen.contains("NOTIFICATION_APPLICATION_FOCUS_OUT"), "blur signal missing")
    _check(out, "nat_screen_qa_fill", screen.contains("func sim_answer_all"), "QA fill helper missing")
    _check(out, "nat_screen_pending_lock", screen.contains("STATUS_PENDING_REVIEW") and screen.contains("locked_pending"), "pending lock missing")
    _check(out, "nat_screen_no_ink_mint", not screen.contains("available_leaf") and not screen.contains("receive_tip"), "must not mint INK")
    _check(out, "nat_screen_rubric_ui", screen.contains("RUBRIC_CRITERIA") and screen.contains("rubric"), "rubric block missing")
    _check(out, "nat_screen_novel_comic", screen.contains("NOVEL") and screen.contains("COMIC"), "text formats missing")
    var sheet := FileAccess.get_file_as_string("res://scripts/mobile/certificate_details_sheet.gd")
    _check(out, "nat_sheet_four_certs", sheet.contains("cert_language") and sheet.contains("cert_moderation") and sheet.contains("cert_evaluation") and sheet.contains("cert_translator"), "four certificates")
    _check(out, "nat_sheet_two_buttons", sheet.contains("cert_detail") and sheet.contains("take_now") and sheet.contains("detail_btn") and sheet.contains("take_btn"), "detail + take now")
    var resolver := FileAccess.get_file_as_string("res://scripts/certificate_details_resolver.gd")
    _check(out, "nat_sheet_take_now_gating", sheet.contains("_visible_rows") and sheet.contains("_empty_note") and resolver.contains("can_start_exam"), "take now gating")
    var profile := FileAccess.get_file_as_string("res://scripts/mobile/m_profile.gd")
    _check(out, "nat_profile_opens_sheet", profile.contains("CertificateDetailsSheet.open"), "sheet not wired")
    _check(out, "nat_profile_take_now", profile.contains("open_language_exam"), "exam not wired")
    var app_source := FileAccess.get_file_as_string("res://scripts/app.gd")
    _check(out, "nat_app_language_exam_state", app_source.contains("language_exam.initialize"), "state not initialised")
    _check(out, "nat_app_exam_route", app_source.contains("func open_language_exam"), "route missing")


func _check(out: Dictionary, key: String, value: bool, detail: Variant = null) -> void:
    out[key] = bool(value)
    if not bool(value):
        out["failed_" + key] = str(detail) if detail != null else "false"


func _bool_count(out: Dictionary) -> int:
    var total := 0
    for key in out.keys():
        if typeof(out[key]) == TYPE_BOOL and not str(key).begins_with("smoke_"):
            total += 1
    return total


func _failed_count(out: Dictionary) -> int:
    var failed := 0
    for key in out.keys():
        if str(key).begins_with("failed_"):
            failed += 1
    return failed


class FakeRoleStore extends RefCounted:
    var role: Dictionary = {}
    var native: Dictionary = {}

    func status_for_target(language: String) -> String:
        return str(role.get(language, "NONE"))

    func status_for(language: String) -> String:
        return str(role.get(language, "NONE"))

    func moderation_status_for(language: String) -> String:
        return str(role.get(language, "NONE"))

    func native_status_for(language: String) -> String:
        return str(native.get(language, "NOT_STARTED"))

    func cooldown_for_target(_language: String) -> int:
        return 0

    func cooldown_remaining_for(_language: String) -> int:
        return 0

    func tier_for(_language: String) -> int:
        return 1

    func cert_code(language: String) -> String:
        return "IB-TEST-%s" % str(language).to_upper()