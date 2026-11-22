class_name ReportCenterData
extends RefCounted

const SEED_VERSION := 10

const PROFILES := {
	"reader_demo": {"tier": 1, "accuracy": 0.91, "votes": 24, "author": false, "translator": false, "name": "Độc giả thường"},
	"reader_tier2": {"tier": 2, "accuracy": 0.95, "votes": 68, "author": false, "translator": false, "name": "Bảo Trân"},
	"reader_tier3": {"tier": 3, "accuracy": 0.97, "votes": 142, "author": false, "translator": false, "name": "Quốc Huy"},
	"author_havu": {"tier": 1, "accuracy": 0.88, "votes": 12, "author": true, "translator": false, "name": "Hạ Vũ"},
	"translator_minhanh": {"tier": 1, "accuracy": 0.9, "votes": 18, "author": false, "translator": true, "name": "Minh Anh"}
}

const REVIEWER_POOL := [
	{"id": "reader_demo", "tier": 1},
	{"id": "mod_l1_01", "tier": 1}, {"id": "mod_l1_02", "tier": 1}, {"id": "mod_l1_03", "tier": 1},
	{"id": "mod_l1_04", "tier": 1}, {"id": "mod_l1_05", "tier": 1}, {"id": "mod_l1_06", "tier": 1},
	{"id": "mod_l1_07", "tier": 1}, {"id": "mod_l1_08", "tier": 1}, {"id": "mod_l1_09", "tier": 1},
	{"id": "mod_l1_10", "tier": 1}, {"id": "mod_l1_11", "tier": 1}, {"id": "mod_l1_12", "tier": 1},
	{"id": "reader_tier2", "tier": 2},
	{"id": "mod_l2_01", "tier": 2}, {"id": "mod_l2_02", "tier": 2}, {"id": "mod_l2_03", "tier": 2},
	{"id": "mod_l2_04", "tier": 2}, {"id": "mod_l2_05", "tier": 2}, {"id": "mod_l2_06", "tier": 2},
	{"id": "reader_tier3", "tier": 3},
	{"id": "mod_l3_01", "tier": 3}, {"id": "mod_l3_02", "tier": 3}, {"id": "mod_l3_03", "tier": 3}
]

const REVIEWER_NAMES := {
	"reader_demo": "Độc giả thường", "reader_tier2": "Bảo Trân", "reader_tier3": "Quốc Huy",
	"mod_l1_01": "Kiểm duyệt C1-01", "mod_l1_02": "Kiểm duyệt C1-02", "mod_l1_03": "Kiểm duyệt C1-03",
	"mod_l1_04": "Kiểm duyệt C1-04", "mod_l1_05": "Kiểm duyệt C1-05", "mod_l1_06": "Kiểm duyệt C1-06",
	"mod_l1_07": "Kiểm duyệt C1-07", "mod_l1_08": "Kiểm duyệt C1-08", "mod_l1_09": "Kiểm duyệt C1-09",
	"mod_l1_10": "Kiểm duyệt C1-10", "mod_l1_11": "Kiểm duyệt C1-11", "mod_l1_12": "Kiểm duyệt C1-12",
	"mod_l2_01": "Kiểm duyệt C2-01", "mod_l2_02": "Kiểm duyệt C2-02", "mod_l2_03": "Kiểm duyệt C2-03",
	"mod_l2_04": "Kiểm duyệt C2-04", "mod_l2_05": "Kiểm duyệt C2-05", "mod_l2_06": "Kiểm duyệt C2-06",
	"mod_l3_01": "Kiểm duyệt C3-01", "mod_l3_02": "Kiểm duyệt C3-02", "mod_l3_03": "Kiểm duyệt C3-03"
}

const AUTHOR_ACCOUNT_BY_NAME := {"Hạ Vũ": "author_havu"}


static func profile(user_id: String) -> Dictionary:
	var found: Variant = PROFILES.get(user_id, {})
	if typeof(found) == TYPE_DICTIONARY and not found.is_empty():
		return found.duplicate(true)
	return {"tier": 1, "accuracy": 0.9, "votes": 0, "author": false, "translator": false, "name": "Độc giả"}


static func reviewer_pool(tier: int) -> Array:
	var out: Array = []
	for item in REVIEWER_POOL:
		if int(item.get("tier", 0)) == tier:
			out.append(item)
	return out


static func author_user_id_for(author_name: String) -> String:
	return str(AUTHOR_ACCOUNT_BY_NAME.get(author_name, ""))


static func reviewer_ids(tier: int) -> Array:
	var out: Array = []
	for item in reviewer_pool(tier):
		out.append(str(item.get("id", "")))
	return out


static func _reporter(user_id: String, name: String, valid: bool, at: int, settled: bool = false, refunded: bool = false) -> Dictionary:
	return {
		"user_id": user_id,
		"name": name,
		"valid": valid,
		"deposit_ink": ReportCenterTypes.REPORT_DEPOSIT_INK,
		"locked": true,
		"settled": settled,
		"refunded": refunded,
		"at": at
	}


static func _vote(case_id: String, user_id: String, tier: int, verdict: String, note: String, at: int, deadline: int, round_key: String = "l1", settled: bool = false) -> Dictionary:
	return {
		"user_id": user_id,
		"name": str(REVIEWER_NAMES.get(user_id, "Kiểm duyệt viên ẩn danh")),
		"anon_code": ModeratorRankEngine.session_code(case_id, user_id, tier),
		"tier": tier,
		"weight_permille": ReportCenterTypes.weight_permille(tier),
		"verdict": verdict,
		"note": note,
		"stake_ink": ReportCenterTypes.MODERATION_STAKE_INK,
		"locked": true,
		"settled": settled,
		"correct": false,
		"round": round_key,
		"deadline": deadline,
		"at": at,
		"simulated": true
	}


static func _story_ref(store: Variant, title: String, author_fallback: String) -> Dictionary:
	if store != null:
		for story in store.stories:
			if str(story.get("title", "")) == title:
				return story
	return {"id": "story_" + title.to_lower().replace(" ", "_"), "slug": "", "title": title, "author": author_fallback}


static func _slug(text: String) -> String:
	var clean := text.to_lower()
	var out := ""
	for i in clean.length():
		var ch := clean.substr(i, 1)
		if ch >= "a" and ch <= "z":
			out += ch
		elif ch >= "0" and ch <= "9":
			out += ch
		elif out.ends_with("_") == false and not out.is_empty():
			out += "_"
	return out.strip_edges().trim_suffix("_")


static func _empty_l1() -> Dictionary:
	return {
		"opened_at": 0,
		"deadline": 0,
		"closed_at": 0,
		"votes": [],
		"result": "",
		"consensus_permille": 0,
		"extension_count": 0
	}


static func _empty_appeal() -> Dictionary:
	return {
		"state": ReportCenterTypes.APPEAL_NONE,
		"requested_at": 0,
		"deadline": 0,
		"reason": "",
		"evidence": "",
		"deposit_ink": 0.0,
		"deposit_paid": false,
		"wallet_locked": false,
		"route": "",
		"reviewer_ids": [],
		"votes": [],
		"decided_at": 0,
		"refunded": false
	}


static func _case(story: Dictionary, author_user_id: String, reason: String, chapters: String, evidence: String, source: String, started_at: int, stage: String, status: String) -> Dictionary:
	var story_id := str(story.get("id", "story"))
	var case_id := "case_%s_%s" % [story_id, _slug(reason)]
	return {
		"id": case_id,
		"story_id": story_id,
		"story_slug": str(story.get("slug", "")),
		"story_title": str(story.get("title", "Tác phẩm")),
		"author": str(story.get("author", "Tác giả")),
		"author_user_id": author_user_id,
		"reason": reason,
		"scope": "chapter" if chapters != "" and chapters != "Cả bộ truyện" else "story",
		"chapters": chapters if chapters != "" else "Cả bộ truyện",
		"evidence": evidence,
		"source": source,
		"window_started_at": started_at,
		"window_deadline": ReportCenterEngine.window_deadline(started_at),
		"reporters": [],
		"stage": stage,
		"status": status,
		"l1": _empty_l1(),
		"appeal": _empty_appeal(),
		"final": {},
		"resolution": {},
		"story_deposit_ink": ReportCenterTypes.STORY_DEPOSIT_INK,
		"deposit_started_at": started_at - 8 * 86400,
		"deposit_due_at": started_at - 8 * 86400 + ReportCenterTypes.STORY_DEPOSIT_DAYS * 86400,
		"deposit_state": "Đang giữ · chu kỳ 90 ngày",
		"seeded": true
	}


static func _reporters(count: int, at: int, prefix: String = "rep") -> Array:
	var out: Array = []
	var names := ["Ngọc Hà", "Quang Dũng", "Thảo Vy", "Minh Thư", "Hoài Nam", "Lan Chi", "Yến Phạm", "Bảo Trần", "Chi Lê", "Duy Võ", "Phong Trịnh", "Mai Vũ", "Sơn Trần", "Nga Bùi"]
	for i in count:
		out.append(_reporter("%s_%02d" % [prefix, i + 1], str(names[i % names.size()]), true, at + i * 900))
	return out


static func _l1_case(case_data: Dictionary, votes: Array, opened_at: int, deadline: int, closed_at: int = 0) -> void:
	case_data["l1"] = {
		"opened_at": opened_at,
		"deadline": deadline,
		"closed_at": closed_at,
		"votes": votes,
		"result": "",
		"consensus_permille": 0,
		"extension_count": 0
	}


static func resolution_for(case_data: Dictionary, verdict: String, at: int) -> Dictionary:
	var entries: Array = []
	var wrong_stake := 0.0
	for vote in all_votes(case_data):
		var stake := float(vote.get("stake_ink", ReportCenterTypes.MODERATION_STAKE_INK))
		if str(vote.get("verdict", "")) == verdict:
			entries.append({
				"id": str(vote.get("user_id", "")),
				"anon_code": str(vote.get("anon_code", "")),
				"tier": int(vote.get("tier", 1)),
				"weight_permille": ReportCenterEngine.vote_weight(vote),
				"stake_ink": stake
			})
		else:
			wrong_stake += stake
	var valid := 0
	var invalid := 0
	for reporter in case_data.get("reporters", []):
		if bool(reporter.get("valid", true)):
			valid += 1
		else:
			invalid += 1
	var appeal: Dictionary = case_data.get("appeal", {})
	var with_appeal := bool(appeal.get("deposit_paid", false))
	var plan := ReportCenterEngine.plan(verdict, with_appeal, valid, invalid, entries, wrong_stake)
	var gate := ReportCenterEngine.approval(case_data.get("l1", {}).get("votes", []))
	return {
		"verdict": verdict,
		"at": at,
		"with_appeal": with_appeal,
		"plan": plan,
		"agreement_permille": int(gate.get("ratio_permille", 0)),
		"user_payout_ink": 0.0,
		"user_lines": []
	}


static func all_votes(case_data: Dictionary) -> Array:
	var out: Array = []
	var l1: Dictionary = case_data.get("l1", {})
	for vote in l1.get("votes", []):
		if typeof(vote) == TYPE_DICTIONARY and not vote.is_empty():
			out.append(vote)
	var appeal: Dictionary = case_data.get("appeal", {})
	for vote in appeal.get("votes", []):
		if typeof(vote) == TYPE_DICTIONARY and not vote.is_empty():
			out.append(vote)
	return out


static func seed_cases(store: Variant) -> Array:
	var now := int(Time.get_unix_time_from_system())
	var cases: Array = []

	# 1. Đang gom tố cáo · 3/5 độc giả trong hạn 30 ngày (có tài khoản hiện tại).
	var tea := _story_ref(store, "Quán Trà Của Bà Ngoại", "Đỗ Nam")
	var tea_case := _case(tea, "", "Nội dung cấm", "Chương 3", "Chương 3 miêu tả bạo lực với động vật khá chi tiết, chưa gắn cảnh báo nội dung.", "", now - 4 * 86400, ReportCenterTypes.STAGE_COLLECT, ReportCenterTypes.STATUS_COLLECTING)
	tea_case["id"] = "case_s4_noidungcam"
	tea_case["reporters"] = [
		_reporter("reader_demo", "Độc giả thường", true, now - 3 * 86400),
		_reporter("rep_tea1", "Minh Thư", true, now - 2 * 86400),
		_reporter("rep_tea2", "Hoài Nam", true, now - 36 * 3600)
	]
	cases.append(tea_case)

	# 2. Đang gom · 4/5 độc giả, sát ngưỡng mở phễu 48h.
	var map_story := _story_ref(store, "Bản Đồ Những Ngày Đã Mất", "Linh San")
	var map_case := _case(map_story, "", "Vi phạm bản quyền", "Chương 6–8", "Ba chương trùng lời dẫn và thứ tự sự kiện với bản in 2021; kèm ảnh chụp trang 112–140.", "Bản in 2021, thư viện thành phố", now - 12 * 86400, ReportCenterTypes.STAGE_COLLECT, ReportCenterTypes.STATUS_COLLECTING)
	map_case["id"] = "case_s3_viphambanquyen"
	map_case["reporters"] = _reporters(4, now - 11 * 86400, "rep_map")
	cases.append(map_case)

	# 3. Quá 30 ngày chưa đủ 5 độc giả · đã hoàn 20 INK cho từng người.
	var summer := _story_ref(store, "Mùa Hạ Không Có Mưa", "Trần Mộc")
	var summer_case := _case(summer, "", "Đạo nhái", "Cả bộ truyện", "Nghi vấn trùng cốt truyện; bằng chứng chỉ là ba câu ngắn, chưa đủ cơ sở.", "", now - 35 * 86400, ReportCenterTypes.STAGE_DONE, ReportCenterTypes.STATUS_EXPIRED)
	summer_case["id"] = "case_s2_daonhai"
	summer_case["reporters"] = _reporters(3, now - 34 * 86400, "rep_sum")
	for reporter in summer_case["reporters"]:
		reporter["settled"] = true
		reporter["refunded"] = true
	summer_case["final"] = {"verdict": "", "at": now - 5 * 86400, "expired": true}
	cases.append(summer_case)

	# 4. Duyệt Cấp 1 · 3 vi phạm / 1 không vi phạm = 75%, chưa đạt 90%.
	var academy := _story_ref(store, "Học Viện Bóng Đêm", "Linh San")
	var academy_case := _case(academy, "", "Nội dung cấm", "Chương 4–5", "Hai chương có cảnh bạo lực tình dục chi tiết, không dán nhãn 18+.", "", now - 13 * 86400, ReportCenterTypes.STAGE_L1, ReportCenterTypes.STATUS_L1_REVIEW)
	academy_case["id"] = "case_s6_noidungcam"
	academy_case["reporters"] = _reporters(11, now - 12 * 86400, "rep_acad")
	_l1_case(academy_case, [
		_vote(academy_case["id"], "mod_l1_01", 1, ReportCenterTypes.VERDICT_VIOLATION, "Cảnh bạo lực tình dục vượt ngưỡng, không có nhãn 18+.", now - 6 * 3600, now + 18 * 3600),
		_vote(academy_case["id"], "mod_l1_02", 1, ReportCenterTypes.VERDICT_VIOLATION, "Đoạn chương 5 miêu tả quá chi tiết, đủ căn cứ.", now - 5 * 3600, now + 18 * 3600),
		_vote(academy_case["id"], "mod_l1_03", 1, ReportCenterTypes.VERDICT_VIOLATION, "Trùng mô tả với chương 4, không hạ nhẹ được.", now - 4 * 3600, now + 18 * 3600),
		_vote(academy_case["id"], "mod_l1_04", 1, ReportCenterTypes.VERDICT_CLEAN, "Có cảnh báo ở đầu truyện, đề nghị giữ theo dõi.", now - 3 * 3600, now + 18 * 3600)
	], now - 12 * 86400, now + 18 * 3600)
	cases.append(academy_case)

	# 5. Cấp 1 chấp thuận 100% · đã gửi tác giả, chờ khiếu nại 100 INK.
	var hunter := _story_ref(store, "Kẻ Săn Ký Ức", "Hạ Vũ")
	var hunter_case := _case(hunter, "author_havu", "Vi phạm bản quyền", "Chương 9–12", "Sáu đoạn hội thoại trùng nguyên văn tác phẩm đã đăng trước, kèm ảnh chụp bản gốc.", "Bản đăng 2022 trên diễn đàn văn học", now - 16 * 86400, ReportCenterTypes.STAGE_APPEAL, ReportCenterTypes.STATUS_L1_APPROVED)
	hunter_case["id"] = "case_s5_viphambanquyen"
	hunter_case["reporters"] = _reporters(12, now - 15 * 86400, "rep_hunt")
	var hunter_votes: Array = []
	for i in 10:
		hunter_votes.append(_vote(hunter_case["id"], "mod_l1_%02d" % (i + 1), 1, ReportCenterTypes.VERDICT_VIOLATION, "Đối chiếu bản gốc: trùng nguyên văn, đủ căn cứ đạo nhái.", now - 36 * 3600 + i * 600, now - 30 * 3600))
	_l1_case(hunter_case, hunter_votes, now - 15 * 86400, now - 14 * 86400, now - 40 * 3600)
	hunter_case["l1"]["result"] = ReportCenterTypes.VERDICT_VIOLATION
	hunter_case["l1"]["consensus_permille"] = 1000
	var hunter_appeal: Dictionary = _empty_appeal()
	hunter_appeal["state"] = ReportCenterTypes.APPEAL_OPEN
	hunter_appeal["requested_at"] = now - 36 * 3600
	hunter_appeal["deadline"] = now + 5 * 86400
	hunter_case["appeal"] = hunter_appeal
	cases.append(hunter_case)

	# 6. Tác giả đã khiếu nại 100 INK · Cấp 2 & 3 đang xét lại.
	var lighthouse := _story_ref(store, "Người Giữ Đèn Biển", "Hạ Vũ")
	var lighthouse_case := _case(lighthouse, "author_havu", "Đạo nhái", "Chương 2–3", "Trùng cấu trúc ba chương với bản đăng 2021; ảnh chụp kèm mốc chương.", "Bản đăng 2021 trên tạp chí mạng", now - 22 * 86400, ReportCenterTypes.STAGE_REVIEW, ReportCenterTypes.STATUS_APPEAL_REVIEW)
	lighthouse_case["id"] = "case_s1_daonhai"
	lighthouse_case["reporters"] = _reporters(14, now - 21 * 86400, "rep_lh")
	var lighthouse_votes: Array = []
	for i in 9:
		lighthouse_votes.append(_vote(lighthouse_case["id"], "mod_l1_%02d" % (i + 1), 1, ReportCenterTypes.VERDICT_VIOLATION, "Trùng cả trình tự sự kiện lẫn lời dẫn, đủ căn cứ.", now - 50 * 3600 + i * 600, now - 40 * 3600))
	_l1_case(lighthouse_case, lighthouse_votes, now - 21 * 86400, now - 20 * 86400, now - 36 * 3600)
	lighthouse_case["l1"]["result"] = ReportCenterTypes.VERDICT_VIOLATION
	lighthouse_case["l1"]["consensus_permille"] = 1000
	var lighthouse_appeal: Dictionary = _empty_appeal()
	lighthouse_appeal["state"] = ReportCenterTypes.APPEAL_REVIEWING
	lighthouse_appeal["requested_at"] = now - 20 * 3600
	lighthouse_appeal["deadline"] = now + 28 * 3600
	lighthouse_appeal["reason"] = "Hai tác phẩm cùng dùng mô-típ ngọn hải đăng, không sao chép câu chữ."
	lighthouse_appeal["evidence"] = "Bản thảo lưu trữ từ 2020, bản ghi chỉnh sửa và hợp đồng xuất bản."
	lighthouse_appeal["deposit_ink"] = ReportCenterTypes.APPEAL_DEPOSIT_INK
	lighthouse_appeal["deposit_paid"] = true
	lighthouse_appeal["route"] = ReportCenterTypes.ROUTE_TIER23
	lighthouse_appeal["reviewer_ids"] = reviewer_ids(2) + reviewer_ids(3)
	lighthouse_appeal["votes"] = [
		_vote(lighthouse_case["id"], "mod_l2_01", 2, ReportCenterTypes.VERDICT_VIOLATION, "Đối chiếu toàn văn: vẫn trùng 6 đoạn, giữ vi phạm.", now - 10 * 3600, now + 28 * 3600, "review"),
		_vote(lighthouse_case["id"], "mod_l2_02", 2, ReportCenterTypes.VERDICT_CLEAN, "Bản thảo 2020 có trước, đề nghị chấp nhận khiếu nại.", now - 8 * 3600, now + 28 * 3600, "review")
	]
	lighthouse_case["appeal"] = lighthouse_appeal
	cases.append(lighthouse_case)

	# 7. Đã chốt vi phạm, tác giả không khiếu nại · chia 1.000 INK.
	var garden := _story_ref(store, "Khu Vườn Sau Mưa", "Đỗ Nam")
	var garden_case := _case(garden, "", "Nội dung cấm", "Chương 11", "Chương 11 chứa bạo lực và ngôn từ miệt thị, đã bị cảnh báo trước đó.", "", now - 60 * 86400, ReportCenterTypes.STAGE_DONE, ReportCenterTypes.STATUS_VIOLATION)
	garden_case["id"] = "case_s8_noidungcam"
	garden_case["reporters"] = _reporters(11, now - 58 * 86400, "rep_gar")
	var garden_votes: Array = []
	for i in 10:
		garden_votes.append(_vote(garden_case["id"], "mod_l1_%02d" % (i + 1), 1, ReportCenterTypes.VERDICT_VIOLATION, "Đủ căn cứ theo quy chuẩn nội dung, giữ vi phạm.", now - 56 * 86400 + i * 600, now - 55 * 86400, "l1", true))
	_l1_case(garden_case, garden_votes, now - 57 * 86400, now - 56 * 86400, now - 55 * 86400)
	garden_case["l1"]["result"] = ReportCenterTypes.VERDICT_VIOLATION
	garden_case["l1"]["consensus_permille"] = 1000
	var garden_appeal: Dictionary = _empty_appeal()
	garden_appeal["state"] = ReportCenterTypes.APPEAL_NOT_FILED
	garden_appeal["deadline"] = now - 48 * 86400
	garden_case["appeal"] = garden_appeal
	for reporter in garden_case["reporters"]:
		reporter["settled"] = true
		reporter["refunded"] = true
	garden_case["story_deposit_ink"] = 0.0
	garden_case["deposit_state"] = "Đã tịch thu · hủy hoàn trả 90 ngày"
	garden_case["final"] = resolution_for(garden_case, ReportCenterTypes.VERDICT_VIOLATION, now - 48 * 86400)
	garden_case["resolution"] = garden_case["final"]
	cases.append(garden_case)

	# 8. Đã chốt vi phạm sau khiếu nại thất bại · chia 1.100 INK.
	var wind := _story_ref(store, "Mùa Gió Qua Ngõ Nhỏ", "Trần Mộc")
	var wind_case := _case(wind, "", "Đạo nhái", "Chương 5–7", "Ba chương trùng cốt truyện và lời thoại với bản đăng 2022; kèm ảnh chụp.", "Bản đăng 2022", now - 75 * 86400, ReportCenterTypes.STAGE_DONE, ReportCenterTypes.STATUS_VIOLATION)
	wind_case["id"] = "case_s7_daonhai"
	wind_case["reporters"] = _reporters(12, now - 73 * 86400, "rep_wind")
	var wind_votes: Array = []
	for i in 10:
		wind_votes.append(_vote(wind_case["id"], "mod_l1_%02d" % (i + 1), 1, ReportCenterTypes.VERDICT_VIOLATION, "Đối chiếu bản gốc: trùng 6 đoạn, đủ căn cứ.", now - 71 * 86400 + i * 600, now - 70 * 86400, "l1", true))
	_l1_case(wind_case, wind_votes, now - 72 * 86400, now - 71 * 86400, now - 70 * 86400)
	wind_case["l1"]["result"] = ReportCenterTypes.VERDICT_VIOLATION
	wind_case["l1"]["consensus_permille"] = 1000
	var wind_appeal: Dictionary = _empty_appeal()
	wind_appeal["state"] = ReportCenterTypes.APPEAL_REJECTED
	wind_appeal["requested_at"] = now - 69 * 86400
	wind_appeal["deadline"] = now - 68 * 86400
	wind_appeal["reason"] = "Cho rằng chỉ trùng ý tưởng, không sao chép."
	wind_appeal["evidence"] = "Bản nháp cá nhân không có mốc thời gian xác thực."
	wind_appeal["deposit_ink"] = ReportCenterTypes.APPEAL_DEPOSIT_INK
	wind_appeal["deposit_paid"] = true
	wind_appeal["route"] = ReportCenterTypes.ROUTE_TIER23
	wind_appeal["reviewer_ids"] = reviewer_ids(2) + reviewer_ids(3)
	wind_appeal["votes"] = [
		_vote(wind_case["id"], "mod_l2_01", 2, ReportCenterTypes.VERDICT_VIOLATION, "Bản nháp không có mốc thời gian, giữ vi phạm.", now - 68 * 86400, now - 67 * 86400, "review", true),
		_vote(wind_case["id"], "mod_l2_02", 2, ReportCenterTypes.VERDICT_VIOLATION, "Trùng nguyên văn, không chấp nhận khiếu nại.", now - 68 * 86400 + 600, now - 67 * 86400, "review", true),
		_vote(wind_case["id"], "mod_l3_01", 3, ReportCenterTypes.VERDICT_VIOLATION, "Chốt giữ vi phạm, tịch thu cọc khiếu nại.", now - 68 * 86400 + 1200, now - 67 * 86400, "review", true),
		_vote(wind_case["id"], "mod_l3_02", 3, ReportCenterTypes.VERDICT_CLEAN, "Đề nghị hạ xuống cảnh báo, không đủ đa số.", now - 68 * 86400 + 1800, now - 67 * 86400, "review", true)
	]
	wind_appeal["decided_at"] = now - 67 * 86400
	wind_case["appeal"] = wind_appeal
	for reporter in wind_case["reporters"]:
		reporter["settled"] = true
		reporter["refunded"] = true
	wind_case["story_deposit_ink"] = 0.0
	wind_case["deposit_state"] = "Đã tịch thu · hủy hoàn trả 90 ngày"
	wind_case["final"] = resolution_for(wind_case, ReportCenterTypes.VERDICT_VIOLATION, now - 67 * 86400)
	wind_case["resolution"] = wind_case["final"]
	cases.append(wind_case)

	# 9. Đã chốt KHÔNG vi phạm sau khiếu nại được chấp nhận · hoàn 100 INK.
	var academy_dup := _story_ref(store, "Học Viện Bóng Đêm", "Linh San")
	var accepted_case := _case(academy_dup, "", "Đạo nhái", "Chương 9", "Nghi vấn trùng đoạn mở đầu chương 9 với truyện khác.", "", now - 40 * 86400, ReportCenterTypes.STAGE_DONE, ReportCenterTypes.STATUS_CLEAN)
	accepted_case["id"] = "case_s6_daonhai"
	accepted_case["reporters"] = _reporters(10, now - 39 * 86400, "rep_ok")
	var accepted_votes: Array = []
	for i in 10:
		var verdict := ReportCenterTypes.VERDICT_VIOLATION if i < 9 else ReportCenterTypes.VERDICT_CLEAN
		accepted_votes.append(_vote(accepted_case["id"], "mod_l1_%02d" % (i + 1), 1, verdict, "Đối chiếu đoạn mở đầu và mốc đăng tải.", now - 38 * 86400 + i * 600, now - 37 * 86400, "l1", true))
	_l1_case(accepted_case, accepted_votes, now - 38 * 86400, now - 37 * 86400, now - 36 * 86400)
	accepted_case["l1"]["result"] = ReportCenterTypes.VERDICT_VIOLATION
	accepted_case["l1"]["consensus_permille"] = 900
	var accepted_appeal: Dictionary = _empty_appeal()
	accepted_appeal["state"] = ReportCenterTypes.APPEAL_ACCEPTED
	accepted_appeal["requested_at"] = now - 36 * 86400
	accepted_appeal["deadline"] = now - 35 * 86400
	accepted_appeal["reason"] = "Đoạn mở đầu là câu quen thuộc, bản thảo có trước bản bị tố cáo."
	accepted_appeal["evidence"] = "Nhật ký chỉnh sửa có mốc thời gian và bản lưu 2020."
	accepted_appeal["deposit_ink"] = ReportCenterTypes.APPEAL_DEPOSIT_INK
	accepted_appeal["deposit_paid"] = true
	accepted_appeal["route"] = ReportCenterTypes.ROUTE_TIER1_HALF
	accepted_appeal["reviewer_ids"] = ["mod_l1_02", "mod_l1_03", "mod_l1_04", "mod_l1_05", "mod_l1_06"]
	accepted_appeal["votes"] = [
		_vote(accepted_case["id"], "mod_l1_02", 1, ReportCenterTypes.VERDICT_CLEAN, "Bản lưu 2020 có trước, chấp nhận khiếu nại.", now - 35 * 86400, now - 34 * 86400, "review", true),
		_vote(accepted_case["id"], "mod_l1_03", 1, ReportCenterTypes.VERDICT_CLEAN, "Câu mở đầu phổ biến, không đủ căn cứ đạo nhái.", now - 35 * 86400 + 600, now - 34 * 86400, "review", true),
		_vote(accepted_case["id"], "mod_l1_04", 1, ReportCenterTypes.VERDICT_CLEAN, "Mốc thời gian hợp lệ, đảo kết luận.", now - 35 * 86400 + 1200, now - 34 * 86400, "review", true),
		_vote(accepted_case["id"], "mod_l1_05", 1, ReportCenterTypes.VERDICT_VIOLATION, "Vẫn thấy trùng cấu trúc, giữ vi phạm.", now - 35 * 86400 + 1800, now - 34 * 86400, "review", true),
		_vote(accepted_case["id"], "mod_l1_06", 1, ReportCenterTypes.VERDICT_CLEAN, "Bằng chứng tác giả thuyết phục, không vi phạm.", now - 35 * 86400 + 2400, now - 34 * 86400, "review", true)
	]
	accepted_appeal["decided_at"] = now - 34 * 86400
	accepted_case["appeal"] = accepted_appeal
	for reporter in accepted_case["reporters"]:
		reporter["settled"] = true
	accepted_case["final"] = resolution_for(accepted_case, ReportCenterTypes.VERDICT_CLEAN, now - 34 * 86400)
	accepted_case["resolution"] = accepted_case["final"]
	cases.append(accepted_case)

	# 10. Phễu 48h đã dùng lần gia hạn duy nhất · 6/10 phiếu, chưa đủ để chốt.
	var midnight := _story_ref(store, "Thư Viện Nửa Đêm", "Mai Vũ")
	var midnight_case := _case(midnight, "", "Đạo nhái", "Chương 2", "Ba đoạn mở đầu trùng với bản đăng 2023; người tố cáo gửi ảnh chụp kèm mốc thời gian.", "Bản đăng 2023", now - 3 * 86400, ReportCenterTypes.STAGE_L1, ReportCenterTypes.STATUS_L1_EXTENDED)
	midnight_case["id"] = "case_s9_daonhai"
	midnight_case["reporters"] = _reporters(5, now - 3 * 86400, "rep_mid")
	_l1_case(midnight_case, [
		_vote(midnight_case["id"], "mod_l1_01", 1, ReportCenterTypes.VERDICT_VIOLATION, "Trùng nguyên văn ba đoạn mở đầu, đủ căn cứ.", now - 20 * 3600, now - 12 * 3600),
		_vote(midnight_case["id"], "mod_l1_02", 1, ReportCenterTypes.VERDICT_VIOLATION, "Đối chiếu ảnh chụp bản 2023: trùng câu chữ.", now - 19 * 3600, now - 12 * 3600),
		_vote(midnight_case["id"], "mod_l1_03", 1, ReportCenterTypes.VERDICT_VIOLATION, "Mốc thời gian bản gốc sớm hơn 14 tháng.", now - 18 * 3600, now - 12 * 3600),
		_vote(midnight_case["id"], "mod_l1_04", 1, ReportCenterTypes.VERDICT_VIOLATION, "Cấu trúc và lời dẫn trùng, giữ vi phạm.", now - 17 * 3600, now - 12 * 3600),
		_vote(midnight_case["id"], "mod_l1_05", 1, ReportCenterTypes.VERDICT_CLEAN, "Chỉ trùng mô-típ, chưa thấy sao chép câu chữ.", now - 16 * 3600, now - 12 * 3600),
		_vote(midnight_case["id"], "mod_l1_06", 1, ReportCenterTypes.VERDICT_VIOLATION, "Bản lưu của tác giả không có mốc xác thực.", now - 15 * 3600, now - 12 * 3600)
	], now - 60 * 3600, now + 36 * 3600)
	midnight_case["l1"]["extension_count"] = 1
	cases.append(midnight_case)

	# 11. Đã gỡ vì thiếu phiếu sau 48h + gia hạn · hoàn cọc tố cáo và cọc kiểm duyệt.
	var monsoon := _story_ref(store, "Đảo Gió Mùa", "Mai Vũ")
	var dismissed_case := _case(monsoon, "", "Nội dung cấm", "Chương 7", "Tố cáo ngôn từ miệt thị nhưng bằng chứng chỉ là một câu trích ngắn, thiếu ngữ cảnh.", "", now - 5 * 86400, ReportCenterTypes.STAGE_DONE, ReportCenterTypes.STATUS_DISMISSED)
	dismissed_case["id"] = "case_s10_noidungcam"
	dismissed_case["reporters"] = _reporters(5, now - 4 * 86400, "rep_dis")
	for reporter in dismissed_case["reporters"]:
		reporter["settled"] = true
		reporter["refunded"] = true
	var dismissed_votes: Array = []
	for i in 4:
		dismissed_votes.append(_vote(dismissed_case["id"], "mod_l1_%02d" % (i + 1), 1, ReportCenterTypes.VERDICT_VIOLATION, "Chưa đủ hồ sơ để kết luận, cần thêm phiếu.", now - 30 * 3600 + i * 600, now - 18 * 3600, "l1", true))
	_l1_case(dismissed_case, dismissed_votes, now - 66 * 3600, now - 18 * 3600, now - 18 * 3600)
	dismissed_case["l1"]["extension_count"] = 1
	dismissed_case["dismissed_at"] = now - 18 * 3600
	dismissed_case["final"] = {"verdict": "", "dismissed": true, "at": now - 18 * 3600, "plan": {}, "user_lines": [], "vote_count": 4, "refund_total_ink": 120.0}
	dismissed_case["resolution"] = dismissed_case["final"]
	cases.append(dismissed_case)

	return cases
