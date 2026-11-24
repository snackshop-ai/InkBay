class_name CreatorOverviewState
extends RefCounted

## Dữ liệu mẫu cho tab Tổng quan Sáng tác.
## Chỉ bổ sung một báo cáo chất lượng đang chờ tác giả Hạ Vũ quyết định;
## không cộng, in hay chuyển bất kỳ INK nào.

const RECRUITMENT := preload("res://scripts/recruitment_flow_state.gd")
const RECRUITMENT_TYPES := preload("res://scripts/recruitment_flow_types.gd")

const DEMO_AUTHOR := "Hạ Vũ"
const DEMO_STORY_ID := "s1"
const DEMO_CONTRACT_ID := "tcontract_demo_havu_s1_en"
const DEMO_CASE_ID := "qcase_demo_havu_s1_en"


static func ensure_quality_demo(store: NetStore, author: String) -> bool:
	if store == null or author != DEMO_AUTHOR:
		return false
	var story: Dictionary = store.story_by_id(DEMO_STORY_ID)
	if story.is_empty() or str(story.get("author", "")) != author:
		return false
	var state: Dictionary = RECRUITMENT.ensure(store, author)
	var cases: Dictionary = state.get("quality_cases", {})
	if cases.has(DEMO_CASE_ID):
		return false
	var now := int(Time.get_unix_time_from_system())
	var contracts: Array = store.translator.get("translator_contracts", [])
	var has_contract := false
	for raw in contracts:
		if typeof(raw) == TYPE_DICTIONARY and str((raw as Dictionary).get("id", "")) == DEMO_CONTRACT_ID:
			has_contract = true
			break
	if not has_contract:
		contracts.append({
			"id": DEMO_CONTRACT_ID,
			"application_id": "demo_quality_application",
			"author": author,
			"story_id": DEMO_STORY_ID,
			"story_title": str(story.get("title", "Người Giữ Đèn Biển")),
			"translator": "Mộc Lam",
			"translator_id": "translator_moclam",
			"language": "en",
			"language_name": "Tiếng Anh",
			"status": "QUALITY_REVIEW_HOLD",
			"deposit_ink": 200.0,
			"revenue_lock_days": 90,
			"chapter_refund_policy": RECRUITMENT_TYPES.CHAPTER_REFUND_NO,
			"chapter_refund_on_breach": false,
			"warning_count": 0,
			"accepted_at": now - 20 * 86400,
			"quality_breach_status": ""
		})
		store.translator["translator_contracts"] = contracts
	cases[DEMO_CASE_ID] = {
		"id": DEMO_CASE_ID,
		"contract_id": DEMO_CONTRACT_ID,
		"application_id": "demo_quality_application",
		"story_id": DEMO_STORY_ID,
		"story_title": str(story.get("title", "Người Giữ Đèn Biển")),
		"author": author,
		"translator": "Mộc Lam",
		"language": "en",
		"chapter_index": 3,
		"note": "Nhiều câu dịch máy, sơ sài và lệch nghĩa so với bản gốc ở chương 3.",
		"reporter": "Ngọc Hà",
		"reported_at": now - 6 * 3600,
		"status": RECRUITMENT_TYPES.QUALITY_PENDING,
		"decision_note": "",
		"decided_at": 0
	}
	state["quality_cases"] = cases
	store.translator["recruitment_flow"] = state
	store._save()
	return true