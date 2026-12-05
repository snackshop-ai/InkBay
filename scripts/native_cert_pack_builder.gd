class_name NativeCertPackBuilder
extends RefCounted

# Hàm dựng gói ngữ liệu Chứng chỉ Ngôn ngữ bản địa (NATIVE) cho từng ngôn ngữ.
# Mỗi gói: 8 tình huống Nhóm A, 5 tình huống Nhóm B, 10 hồ sơ Nhóm C
# (5 NOVEL + 5 COMIC). Toàn bộ là văn bản; không audio, không phát INK.

const RUBRIC_KEYS := ["grammar", "natural", "context"]


static func core(id: String, tag: String, ck: String, ctx: String, ok: String, b1: String, b2: String, b3: String, why: String) -> Dictionary:
	return {"id": id, "tag": tag, "ck": ck, "ctx": ctx, "ok": ok, "b1": b1, "b2": b2, "b3": b3, "why": why}


static func rubric(key: String, title: String, prompt: String, levels: Array) -> Dictionary:
	return {"key": key, "title": title, "prompt": prompt, "levels": levels}


static func prompts(a_ok: String, a_bad: String, b_ok: String, b_bad: String, c_prompt: String, alt_prefix: String, alt_why: String, rubrics: Array) -> Dictionary:
	return {
		"a_ok": a_ok,
		"a_bad": a_bad,
		"b_ok": b_ok,
		"b_bad": b_bad,
		"c_prompt": c_prompt,
		"alt_note_prefix": alt_prefix,
		"alt_why": alt_why,
		"rubric": rubrics,
	}


static func dossier(id: String, kind: String, tag: String, excerpt: String, note: String, why: String, defect: String, alt: Array) -> Dictionary:
	return {
		"id": id,
		"kind": kind,
		"tag": tag,
		"title": tag,
		"excerpt": excerpt,
		"note": note,
		"why": why,
		"defect": defect,
		"alt": alt,
	}