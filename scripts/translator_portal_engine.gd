class_name TranslatorPortalEngine
extends RefCounted

## Hàm thuần cho Trung tâm Dịch giả ở góc nhìn Độc giả & Dịch giả (INKBAY).
## Chỉ đọc dữ liệu đã có: không đọc/ghi user:// và không bao giờ phát sinh INK.
## Kinh tế khép kín 100 INK = 1 Pi: cọc ứng tuyển 100 INK, cọc khiếu nại 100 INK,
## doanh thu bản dịch khóa 90 ngày chỉ chuyển giữa các trạng thái đã ghi nhận.

const MARKET = preload("res://scripts/translator_marketplace_engine.gd")
const TYPES = preload("res://scripts/recruitment_flow_types.gd")
const EXPLORE := preload("res://scripts/explore_ranking_engine.gd")
const VAULT_TYPES = preload("res://scripts/wallet_vault_types.gd")
const VAULT_ENGINE = preload("res://scripts/wallet_vault_engine.gd")
const AssessTypes = preload("res://scripts/assessment_types.gd")
const CertTypes = preload("res://scripts/translator_cert_types.gd")
const CertBank = preload("res://scripts/cert_question_bank.gd")

const FORMAT_NOVEL := "NOVEL"
const FORMAT_COMIC := "COMIC"
const FORMAT_ALL := "all"
const DEPOSIT_INK := 200.0
const APPEAL_INK := 100.0
const WAITLIST_DAYS := 30
const APPEAL_WINDOW_SECONDS := 72 * 60 * 60

const TEST_NOVEL := "Bài test 200–500 từ đầu chương do tác giả chọn"
const TEST_COMIC := "Bài test đúng 10 ảnh đạt chuẩn kích thước, đúng chương"

## Hội đồng thẩm định khiếu nại gồm độc giả bản ngữ của ngôn ngữ bản dịch.
## Họ không mang huy hiệu Tác giả hay Dịch giả để tránh xung đột lợi ích.
const COUNCIL_NAMES := {
	"vi": ["Nguyễn Thu Hà", "Trần Quốc Bảo", "Lê Minh Châu"],
	"en": ["Emma Collins", "Daniel Reyes", "Grace Park"],
	"ja": ["佐藤 美咲", "田中 健", "小林 葵"],
	"ko": ["김서연", "박준호", "이하늘"],
	"zh": ["林晓梅", "陈志远", "周雨桐"],
	"fr": ["Camille Laurent", "Hugo Martin", "Léa Dubois"],
	"es": ["Lucía Ferrer", "Mateo Ruiz", "Elena Soto"],
	"th": ["อารยา ศรีสุข", "ธนกร ใจดี", "มณี รัตนา"]
}


static func format_of(story: Dictionary) -> String:
	if bool(story.get("is_comic", false)) or str(story.get("format", "")).to_upper() == FORMAT_COMIC:
		return FORMAT_COMIC
	return FORMAT_NOVEL


static func format_label(format: String) -> String:
	return "COMIC" if str(format).to_upper() == FORMAT_COMIC else "NOVEL"


static func format_name(format: String) -> String:
	return "Truyện tranh" if str(format).to_upper() == FORMAT_COMIC else "Truyện chữ"


static func origin_label(store: Variant, story: Dictionary) -> String:
	if store != null and store.has_method("story_is_web2_source") and bool(store.story_is_web2_source(story)):
		return "Nguồn Web2"
	return "Tự sáng tác"


static func original_language_code(story: Dictionary) -> String:
	var code := str(story.get("original_language", story.get("source_language", "vi"))).strip_edges().to_lower()
	return code if not code.is_empty() else "vi"


static func original_language_label(story: Dictionary) -> String:
	return TYPES.language_name(original_language_code(story))


static func genre_label(story: Dictionary, post: Dictionary = {}) -> String:
	var merged := story.duplicate(true)
	if str(merged.get("genre", "")).is_empty() and not post.is_empty():
		merged["genre"] = str(post.get("genre", ""))
	return EXPLORE.canonical_genre(merged)


static func test_requirement(media: String) -> String:
	return TEST_COMIC if str(media).to_upper() == FORMAT_COMIC else TEST_NOVEL


static func deposit_line() -> String:
	return "Cọc 200 INK (= 2,00 Pi) · hàng chờ 30 ngày · tối đa 1 dịch giả/ngôn ngữ"


static func pi_text(ink: float) -> String:
	return "%s Pi" % UiKit.token(float(ink) / 100.0)


static func cert_status(pairs: Array) -> Dictionary:
	var labels: Array[String] = []
	for pair in pairs:
		var key := CertTypes.normalize_direction(pair)
		if key.is_empty():
			continue
		labels.append(CertTypes.direction_short(key))
	if labels.is_empty():
		return {
			"active": false,
			"label": "Chưa có chứng chỉ dịch giả",
			"pairs_text": ""
		}
	return {
		"active": true,
		"label": "Chứng chỉ Dịch giả ACTIVE",
		"pairs_text": " · ".join(PackedStringArray(labels))
	}


## Trạng thái chứng chỉ theo từng ngôn ngữ: bài đánh giá ngôn ngữ, đề thi và
## chứng chỉ dịch giả của chính ngôn ngữ đó. Chỉ đọc dữ liệu đầu vào.
## Trạng thái chứng chỉ Dịch giả của một ngôn ngữ ĐÍCH: bất kỳ chiều ACTIVE nào
# vào ngôn ngữ đó cũng đủ cho dòng tổng quan; chi tiết vẫn theo đúng chiều.
static func cert_state_for(active_pairs: Array, pending_pairs: Array, target: String) -> String:
	var tgt := CertTypes.normalize_language(target)
	var pend := false
	for pair in active_pairs:
		if CertTypes.direction_target(CertTypes.normalize_direction(pair)) == tgt:
			return CertTypes.STATUS_ACTIVE
	for pair in pending_pairs:
		if CertTypes.direction_target(CertTypes.normalize_direction(pair)) == tgt:
			pend = true
	return CertTypes.STATUS_PENDING_REVIEW if pend else CertTypes.STATUS_NONE


static func language_cert_rows(ctx: Dictionary) -> Array:
	var ui := AppLanguage.normalize(str(ctx.get("ui_code", "en")))
	var active: Array = ctx.get("active_pairs", [])
	var pending: Array = ctx.get("pending_pairs", [])
	var statuses: Dictionary = ctx.get("assessment_statuses", {})
	var open_map: Dictionary = ctx.get("exam_open", {})
	var rows: Array = []
	for raw in AssessTypes.EXAM_LANGUAGES:
		var code := str(raw)
		var pair := CertTypes.pair_code(code)
		var assessment := AssessTypes.language_status_key(str(statuses.get(code, AssessTypes.LANG_NOT_STARTED)))
		var cert := cert_state_for(active, pending, code)
		var exam_open := bool(open_map.get(code, CertBank.is_open(pair)))
		var action := "take_cert"
		var reason := ""
		if assessment == AssessTypes.LANG_PENDING_REVIEW:
			action = "language_pending"
			reason = AppLanguage.label(ui, "Bài đánh giá ngôn ngữ đang chờ xét duyệt; tạm khóa mở lại bài thi.", "The language assessment is pending review; the exam stays locked.")
		elif assessment != AssessTypes.LANG_ACTIVE:
			action = "start_language_exam"
			reason = AppLanguage.label(ui, "Cần đạt bài đánh giá ngôn ngữ trước khi thi chứng chỉ dịch giả.", "Pass the language assessment before taking the translator certificate.")
		elif cert == CertTypes.STATUS_ACTIVE:
			action = "cert_active"
		elif not exam_open:
			action = "cert_closed"
			reason = AppLanguage.label(ui, "Chưa mở đề chứng chỉ dịch giả cho ngôn ngữ này.", "The certificate exam for this language is not open yet.")
		elif cert == CertTypes.STATUS_PENDING_REVIEW:
			action = "cert_pending"
		rows.append({
			"language": code,
			"language_name": AssessTypes.language_name(code, ui),
			"pair": pair,
			"assessment_status": assessment,
			"assessment_label": AssessTypes.language_status_label(assessment, ui),
			"cert_status": cert,
			"exam_open": exam_open,
			"action": action,
			"locked_reason": reason
		})
	return rows


static func wallet_rows(totals: Dictionary) -> Dictionary:
	var available := float(totals.get("available", 0.0))
	var locked := float(totals.get("locked_total", 0.0))
	return {
		"available_ink": available,
		"locked_ink": locked,
		"available_text": "%s INK · %s" % [UiKit.token(available), pi_text(available)],
		"locked_text": "%s INK · %s" % [UiKit.token(locked), pi_text(locked)]
	}


## Doanh thu bản dịch đang khóa 90 ngày của một bộ truyện. Chỉ đọc các bản
# ghi đã có trong Ví, không tạo khoản mới và không phát sinh INK.
static func translation_lock(entries: Array, story_id: String, now: int) -> Dictionary:
	var total := 0.0
	var count := 0
	var days := 0
	for raw in entries:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		if not story_id.is_empty() and str(row.get("story_id", "")) != story_id:
			continue
		if str(row.get("status", "")) != VAULT_TYPES.TX_LOCKED:
			continue
		count += 1
		total += float(row.get("amount_ink", 0.0))
		days = maxi(days, VAULT_ENGINE.translation_remaining_days(row, now))
	return {
		"count": count,
		"has_lock": count > 0,
		"locked_ink": total,
		"days_left": days
	}


static func filter_rows(rows: Array, query: String, language: String, format: String) -> Array:
	var needle := query.strip_edges().to_lower()
	var language_filter := str(language).strip_edges().to_lower()
	var format_filter := str(format).strip_edges().to_upper()
	var out: Array = []
	for raw in rows:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		if format_filter != "ALL" and not format_filter.is_empty() and str(row.get("format", "")).to_upper() != format_filter:
			continue
		if not language_filter.is_empty() and language_filter != "all" and str(row.get("language", "")).to_lower() != language_filter:
			continue
		if not needle.is_empty():
			var haystack := "%s %s %s %s" % [
				str(row.get("title", "")), str(row.get("author", "")),
				str(row.get("genre", "")), str(row.get("language_name", ""))
			]
			if not haystack.to_lower().contains(needle):
				continue
		out.append(row)
	return out


## Một tin thực sự nhận được: chứng chỉ đúng chiều, không phải truyện của chính
# mình, ngôn ngữ đích chưa có dịch giả và tài khoản chưa nộp hồ sơ cho tin đó.
static func row_can_accept(row: Dictionary) -> bool:
	if bool(row.get("self_owned", false)) or bool(row.get("accepted", false)) or bool(row.get("applied", false)):
		return false
	return bool(row.get("cert_ok", false))


## Bộ lọc "Có thể nhận": chỉ giữ tin khớp ĐÚNG chiều chứng chỉ Dịch giả ACTIVE
# (EN→VI không nhận VI→EN) và còn nhận được hồ sơ.
static func filter_by_cert(rows: Array, mode: String) -> Array:
	if str(mode).strip_edges() != "match":
		return rows
	var out: Array = []
	for raw in rows:
		if typeof(raw) == TYPE_DICTIONARY and row_can_accept(raw as Dictionary):
			out.append(raw)
	return out


static func evaluation_summary(session: Dictionary) -> Dictionary:
	var report: Dictionary = session.get("report", {})
	var valid := int(report.get("k_valid", 0))
	if valid <= 0 or report.is_empty():
		return {"has_evaluation": false}
	var comments: Array[String] = []
	for raw in report.get("comments", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var text := str((raw as Dictionary).get("text", "")).strip_edges()
		if not text.is_empty():
			comments.append(text)
	return {
		"has_evaluation": true,
		"score": float(report.get("median_score", 0.0)),
		"score_text": "%s/5" % UiKit.token(float(report.get("median_score", 0.0))),
		"reviewers": valid,
		"decision": str(report.get("decision", "")),
		"fidelity": float(report.get("fidelity_median", 0.0)),
		"naturalness": float(report.get("naturalness_median", 0.0)),
		"voice": float(report.get("voice_median", 0.0)),
		"no_machine": float(report.get("no_machine_median", 0.0)),
		"comments": comments.slice(0, 2),
		"settled_at": int(report.get("settled_at", 0)),
		"preserved": true
	}


static func sample_excerpt(session: Dictionary, limit: int = 180) -> String:
	var text := str(session.get("sample_source", "")).strip_edges().replace("\n", " ")
	if text.length() <= limit:
		return text
	return text.substr(0, limit).strip_edges() + "…"


static func council_for(language: String) -> Array:
	var code := str(language).strip_edges().to_lower()
	var names: Array = COUNCIL_NAMES.get(code, COUNCIL_NAMES["vi"])
	var out: Array = []
	for index in range(names.size()):
		out.append({
			"id": "appeal_%s_%02d" % [code, index + 1],
			"name": str(names[index]),
			"language": code,
			"language_label": TYPES.language_name(code),
			"role": "Độc giả bản ngữ",
			"has_author_badge": false,
			"has_translator_badge": false
		})
	return out


static func council_eligible(member: Dictionary) -> bool:
	return not bool(member.get("has_author_badge", false)) and not bool(member.get("has_translator_badge", false))


static func appeal_state(case_data: Dictionary) -> String:
	var appeal: Dictionary = case_data.get("appeal", {})
	return str(appeal.get("state", ""))


static func appeal_reason(case_data: Dictionary, available_ink: float) -> String:
	if case_data.is_empty():
		return "Không tìm thấy báo cáo chất lượng cho bản dịch này."
	var status := str(case_data.get("status", ""))
	if status != TYPES.QUALITY_RETAINED:
		if status == TYPES.QUALITY_PENDING:
			return "Tác giả đang xem xét báo cáo; chỉ khiếu nại được sau khi có cảnh cáo."
		if status == TYPES.QUALITY_TERMINATED:
			return "Hợp đồng đã chấm dứt; không còn cảnh báo để khiếu nại."
		return "Báo cáo chất lượng này không ở bước cho phép khiếu nại."
	var appeal: Dictionary = case_data.get("appeal", {})
	match str(appeal.get("state", "")):
		"open":
			return "Hội đồng bản ngữ đang xét khiếu nại; chỉ mở lại sau khi có kết luận."
		"won":
			return "Khiếu nại đã thắng: cảnh báo đã gỡ và 100 INK đã hoàn."
		"lost":
			return "Khiếu nại đã thua: cảnh báo giữ nguyên và 100 INK đã bị tịch thu."
	if available_ink + 0.000001 < APPEAL_INK:
		return "Cần ít nhất 100 INK khả dụng để đặt cọc khiếu nại."
	return ""


static func appeal_terms() -> String:
	return "Cọc 100 INK từ INK khả dụng. Hội đồng độc giả bản ngữ (!hasAuthorBadge && !hasTranslatorBadge) xét trong 72 giờ: thắng hoàn đủ 100 INK và gỡ cảnh báo; thua giữ cảnh báo, không hoàn 100 INK và tác giả có thể chấm dứt hợp đồng. Cả hai nhánh đều không hoàn tiền mở chương."


static func appeal_status_line(case_data: Dictionary) -> String:
	var appeal: Dictionary = case_data.get("appeal", {})
	match str(appeal.get("state", "")):
		"open":
			var left := maxi(0, int(ceil(float(int(appeal.get("deadline", 0)) - int(Time.get_unix_time_from_system())) / 3600.0)))
			return "Hội đồng bản ngữ đang xét · còn %d giờ · cọc 100 INK đang giữ" % left
		"won":
			return "Kết luận: KHÔNG VI PHẠM · đã gỡ cảnh báo và hoàn 100 INK"
		"lost":
			return "Kết luận: VI PHẠM · giữ cảnh báo, đã tịch thu 100 INK, tác giả có thể chấm dứt"
	return ""


## Mô tả ngắn cho một báo cáo chất lượng: chương, ngày báo cáo và người tố cáo.
# Chỉ đọc dữ liệu đã có, không tạo bản ghi và không phát sinh INK.
static func case_meta(case_data: Dictionary) -> String:
	if case_data.is_empty():
		return ""
	var reported_at := int(case_data.get("reported_at", 0))
	var when := "vừa gửi"
	if reported_at > 0:
		var date := Time.get_datetime_dict_from_unix_time(reported_at)
		when = "%02d/%02d/%04d" % [int(date.day), int(date.month), int(date.year)]
	return "Chương %d · báo cáo %s · người tố cáo: %s" % [
		int(case_data.get("chapter_index", 0)), when, str(case_data.get("reporter", "ẩn danh"))
	]


## Tiến độ bản dịch chính thức của một bộ truyện theo ngôn ngữ. Số chương đã
# xuất bản lấy từ hub dịch của tác giả; tổng chương lấy từ chính bộ truyện.
static func progress_for(store: Variant, story_id: String, language: String) -> Dictionary:
	var published := 0
	var total := 0
	if store != null and not story_id.is_empty():
		var hubs: Variant = store.translator.get("author_translation_hubs", {})
		if typeof(hubs) == TYPE_DICTIONARY:
			for hub_raw in (hubs as Dictionary).values():
				if typeof(hub_raw) != TYPE_DICTIONARY:
					continue
				for row_raw in (hub_raw as Dictionary).get("translations", []):
					if typeof(row_raw) != TYPE_DICTIONARY:
						continue
					var row: Dictionary = row_raw
					if str(row.get("story_id", "")) != story_id:
						continue
					if str(row.get("target_language", "")).to_lower() != str(language).to_lower():
						continue
					published = maxi(published, int(row.get("published_chapters", 0)))
		if store.has_method("chapters_of"):
			total = store.chapters_of(story_id).size()
	return _progress_row(published, total)


## Tiến độ hiển thị cho một báo cáo chất lượng: ưu tiên số chương ghi trên
# báo cáo, sau đó mới dò hub dịch. Không ghi đè dữ liệu đã lưu.
static func case_progress(case_data: Dictionary, store: Variant) -> Dictionary:
	if int(case_data.get("total_chapters", 0)) > 0:
		return _progress_row(
			int(case_data.get("published_chapters", 0)),
			int(case_data.get("total_chapters", 0))
		)
	return progress_for(store, str(case_data.get("story_id", "")), str(case_data.get("language", "")))


static func _progress_row(published: int, total: int) -> Dictionary:
	var pct := 0.0
	if total > 0:
		pct = clampf(float(published) / float(total) * 100.0, 0.0, 100.0)
	return {
		"published": published,
		"total": total,
		"pct": pct,
		"text": "%d/%d chương · %.0f%%" % [published, total, pct]
	}


## Số ngày còn lại của mốc khóa doanh thu bản dịch 90 ngày theo hợp đồng.
static func revenue_lock_days_left(contract: Dictionary, now: int) -> int:
	var until := int(contract.get("revenue_lock_until", 0))
	if until <= now:
		return 0
	return int(ceil(float(until - now) / 86400.0))
