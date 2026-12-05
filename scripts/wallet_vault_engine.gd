class_name WalletVaultEngine
extends RefCounted

# Toàn bộ hàm trong file này là hàm thuần: không đọc/ghi state, không phát INK.


static func to_pi(ink_amount: float) -> float:
	return snappedf(maxf(0.0, ink_amount) / WalletVaultTypes.RATE_INK_PER_PI, 0.0001)


static func to_ink(pi_amount: float) -> float:
	return snappedf(maxf(0.0, pi_amount) * WalletVaultTypes.RATE_INK_PER_PI, 0.01)


static func pi_label(ink_amount: float) -> String:
	return "%s Pi" % UiKit.token(to_pi(ink_amount))


static func ink_pi_label(ink_amount: float) -> String:
	return "%s INK" % UiKit.token(ink_amount)


static func to_cents(ink_amount: float) -> int:
	return int(round(maxf(0.0, ink_amount) * 100.0))


static func from_cents(cents: int) -> float:
	return snappedf(float(cents) / 100.0, 0.01)


static func date_label(unix_time: int) -> String:
	var date := Time.get_date_dict_from_unix_time(unix_time + _local_offset_seconds())
	return "%02d/%02d/%04d" % [int(date.day), int(date.month), int(date.year)]


static func date_time_label(unix_time: int) -> String:
	var date_time := Time.get_datetime_dict_from_unix_time(unix_time + _local_offset_seconds())
	return "%02d/%02d/%04d · %02d:%02d" % [
		int(date_time.day), int(date_time.month), int(date_time.year),
		int(date_time.hour), int(date_time.minute)
	]


static func short_date_label(unix_time: int) -> String:
	var date := Time.get_datetime_dict_from_unix_time(unix_time + _local_offset_seconds())
	return "%02d/%02d · %02d:%02d" % [int(date.day), int(date.month), int(date.hour), int(date.minute)]


static func _local_offset_seconds() -> int:
	var zone := Time.get_time_zone_from_system()
	return int(zone.get("bias", 0)) * 60


static func days_left(target_at: int, now: int) -> int:
	return maxi(0, int(ceil(float(target_at - now) / 86400.0)))


static func remaining_time_label(target_at: int, now: int) -> String:
	var remaining_minutes := int(ceil(float(target_at - now) / 60.0))
	if remaining_minutes <= 0:
		return "đã đến thời điểm mở khóa"
	var days := int(floor(float(remaining_minutes) / 1440.0))
	var hours := int(floor(float(remaining_minutes % 1440) / 60.0))
	var minutes := remaining_minutes % 60
	var label := "còn "
	if days > 0:
		label += "%d ngày " % days
	if hours > 0:
		label += "%d giờ " % hours
	if minutes > 0 or (days == 0 and hours == 0):
		label += "%d phút" % maxi(1, minutes)
	return label.strip_edges()


static func days_elapsed(started_at: int, now: int) -> int:
	return maxi(0, int(floor(float(now - started_at) / 86400.0)))


static func progress(started_at: int, ended_at: int, now: int) -> float:
	var span := maxi(1, ended_at - started_at)
	return clampf(float(now - started_at) / float(span), 0.0, 1.0)


# ---------------------------------------------------------------- bản dịch khóa 90 ngày

static func translation_unlock_at(earned_at: int) -> int:
	return earned_at + WalletVaultTypes.TRANSLATION_LOCK_DAYS * 86400


static func translation_remaining_days(entry: Dictionary, now: int) -> int:
	return days_left(translation_unlock_at(int(entry.get("earned_at", now))), now)


static func translation_ratio(entry: Dictionary, now: int) -> float:
	var earned_at := int(entry.get("earned_at", now))
	return progress(earned_at, translation_unlock_at(earned_at), now)


static func option_a_plan(entry: Dictionary) -> Dictionary:
	var amount_cents := to_cents(float(entry.get("amount_ink", 0.0)))
	var readers: Array = entry.get("readers", [])
	var paid_total_cents := 0
	for reader in readers:
		paid_total_cents += to_cents(float(reader.get("paid_ink", 0.0)))
	var rows: Array = []
	var refund_cents := 0
	if paid_total_cents <= 0:
		return {"total_ink": from_cents(amount_cents), "refund_total_ink": 0.0, "unrefunded_ink": from_cents(amount_cents), "rows": []}
	for reader in readers:
		var paid_cents := to_cents(float(reader.get("paid_ink", 0.0)))
		var share := amount_cents * paid_cents / paid_total_cents
		refund_cents += share
		rows.append({
			"name": str(reader.get("name", "Độc giả")),
			"paid_ink": from_cents(paid_cents),
			"refund_ink": from_cents(share),
			"refund_pi": to_pi(from_cents(share))
		})
	if refund_cents < amount_cents:
		var extra := amount_cents - refund_cents
		rows[0]["refund_ink"] = from_cents(to_cents(float(rows[0].get("refund_ink", 0.0))) + extra)
		refund_cents = amount_cents
	return {
		"total_ink": from_cents(amount_cents),
		"refund_total_ink": from_cents(refund_cents),
		"unrefunded_ink": 0.0,
		"rows": rows
	}


# ---------------------------------------------------------------- cọc tố cáo 30 ngày

static func report_deadline(opened_at: int) -> int:
	return opened_at + WalletVaultTypes.REPORT_WINDOW_DAYS * 86400


static func report_remaining_days(window: Dictionary, now: int) -> int:
	return days_left(report_deadline(int(window.get("opened_at", now))), now)


static func report_progress(window: Dictionary) -> float:
	var count := int(window.get("readers", []).size())
	return clampf(float(count) / float(WalletVaultTypes.REPORT_MIN_READERS), 0.0, 1.0)


static func report_state(window: Dictionary, now: int) -> String:
	var status := str(window.get("status", WalletVaultTypes.REPORT_COLLECTING))
	if status == WalletVaultTypes.REPORT_COLLECTING:
		var deadline := report_deadline(int(window.get("opened_at", now)))
		if now >= deadline:
			if window.get("readers", []).size() >= WalletVaultTypes.REPORT_MIN_READERS:
				return WalletVaultTypes.REPORT_OPEN
			return WalletVaultTypes.REPORT_EXPIRED
	return status


# ---------------------------------------------------------------- chia quỹ 20% / 80%

## Chia quỹ 20% / 80% bằng phép chia LÀM TRÒN XUỐNG theo đơn vị INK (cent).
# Tổng các phần chia + phần dư luôn bằng đúng quỹ thực có: phần dư không bao
# giờ được thổi thành INK ảo mà quay về "Quỹ dư đối soát" của quỹ phạt.
static func violation_split(pool_ink: float, reporters: Array, moderators: Array) -> Dictionary:
	var total_cents := to_cents(pool_ink)
	var reporter_pool_cents := int(floor(float(total_cents) * WalletVaultTypes.REPORTER_POOL_RATIO))
	var moderator_pool_cents := total_cents - reporter_pool_cents
	var reporter_even := _split_even_floor(reporter_pool_cents, reporters.size())
	var moderator_weighted := _split_weighted_floor(moderator_pool_cents, moderators)
	var reporter_shares: Array = reporter_even["shares"]
	var moderator_shares: Array = moderator_weighted["shares"]
	var split_cents := 0
	for cents in reporter_shares:
		split_cents += int(cents)
	for cents in moderator_shares:
		split_cents += int(cents)
	var remainder_cents := total_cents - split_cents
	var reporter_rows: Array = []
	var reporter_refund_cents := 0
	for index in reporter_shares.size():
		var name := "Người tố cáo %d" % (index + 1)
		if index < reporters.size():
			name = str(reporters[index].get("name", name))
		var share_ink := from_cents(int(reporter_shares[index]))
		reporter_refund_cents += to_cents(WalletVaultTypes.REPORTER_REFUND_INK)
		reporter_rows.append({
			"name": name,
			"share_ink": share_ink,
			"refund_ink": WalletVaultTypes.REPORTER_REFUND_INK,
			"total_ink": snappedf(share_ink + WalletVaultTypes.REPORTER_REFUND_INK, 0.01)
		})
	var moderator_rows: Array = []
	for index in moderator_shares.size():
		var entry: Dictionary = moderators[index]
		var share_ink := from_cents(int(moderator_shares[index]))
		var stake := float(entry.get("stake_ink", WalletVaultTypes.MODERATION_STAKE_INK))
		moderator_rows.append({
			"anon_code": str(entry.get("anon_code", "C1-XXX")),
			"tier": int(entry.get("tier", 1)),
			"weight": float(entry.get("weight_permille", 1000)) / 1000.0,
			"share_ink": share_ink,
			"stake_refund_ink": stake,
			"total_ink": snappedf(share_ink + stake, 0.01)
		})
	var reporter_total := float(reporter_pool_cents) / 100.0
	var moderator_total := float(moderator_pool_cents) / 100.0
	return {
		"total_ink": from_cents(total_cents),
		"reporter_pool_ink": reporter_total,
		"moderator_pool_ink": moderator_total,
		"reporter_rows": reporter_rows,
		"moderator_rows": moderator_rows,
		"reporter_total_ink": snappedf(_sum(reporter_rows, "share_ink"), 0.01),
		"moderator_total_ink": snappedf(_sum(moderator_rows, "share_ink"), 0.01),
		"reporter_refund_total_ink": from_cents(reporter_refund_cents),
		"moderator_stake_refund_total_ink": snappedf(_sum(moderator_rows, "stake_refund_ink"), 0.01),
		"reporter_count": reporter_rows.size(),
		"moderator_count": moderator_rows.size(),
		"allocated_ink": from_cents(split_cents),
		"remainder_ink": from_cents(remainder_cents),
		"reconciliation_id": "RCN-VS-%d" % total_cents,
		"balanced": split_cents + remainder_cents == total_cents
	}


static func _split_even_floor(total_cents: int, count: int) -> Dictionary:
	if count <= 0:
		return {"shares": [], "remainder_cents": maxi(0, total_cents)}
	var base := int(floor(float(total_cents) / float(count)))
	var shares: Array = []
	for index in count:
		shares.append(base)
	return {"shares": shares, "remainder_cents": total_cents - base * count}


static func _split_weighted_floor(total_cents: int, entries: Array) -> Dictionary:
	if entries.is_empty():
		return {"shares": [], "remainder_cents": maxi(0, total_cents)}
	var total_weight := 0
	for entry in entries:
		total_weight += maxi(0, int(entry.get("weight_permille", 1000)))
	if total_weight <= 0:
		return _split_even_floor(total_cents, entries.size())
	var shares: Array = []
	var given := 0
	for entry in entries:
		var weight := maxi(0, int(entry.get("weight_permille", 1000)))
		var share := int(floor(float(total_cents) * float(weight) / float(total_weight)))
		shares.append(share)
		given += share
	return {"shares": shares, "remainder_cents": total_cents - given}


static func _sum(rows: Array, key: String) -> float:
	var total := 0
	for row in rows:
		total += to_cents(float(row.get(key, 0.0)))
	return from_cents(total)


# ---------------------------------------------------------------- tổng hợp số dư

static func totals(available_ink: float, tip_ink: float, translation: Array, reports: Array, appeal: Dictionary, stakes: Array, story_locked_ink: float) -> Dictionary:
	var translation_locked := 0.0
	for entry in translation:
		if str(entry.get("status", "")) == WalletVaultTypes.TX_LOCKED:
			translation_locked += float(entry.get("amount_ink", 0.0))
	var report_locked := 0.0
	for window in reports:
		if str(window.get("status", "")) == WalletVaultTypes.REPORT_COLLECTING or str(window.get("status", "")) == WalletVaultTypes.REPORT_OPEN:
			report_locked += float(window.get("deposit_ink", WalletVaultTypes.REPORT_DEPOSIT_INK))
	var appeal_locked := 0.0
	if str(appeal.get("status", "")) == WalletVaultTypes.APPEAL_PENDING:
		appeal_locked = float(appeal.get("deposit_ink", WalletVaultTypes.APPEAL_DEPOSIT_INK))
	var stake_locked := 0.0
	for position in stakes:
		if str(position.get("status", "")) == WalletVaultTypes.STAKE_ACTIVE:
			stake_locked += float(position.get("amount_ink", 0.0))
	var locked_total := translation_locked + report_locked + appeal_locked + stake_locked + story_locked_ink
	return {
		"available": snappedf(available_ink, 0.01),
		"tip": snappedf(tip_ink, 0.01),
		"translation_locked": snappedf(translation_locked, 0.01),
		"report_locked": snappedf(report_locked, 0.01),
		"appeal_locked": snappedf(appeal_locked, 0.01),
		"stake_locked": snappedf(stake_locked, 0.01),
		"story_locked": snappedf(story_locked_ink, 0.01),
		"locked_total": snappedf(locked_total, 0.01),
		"total_assets": snappedf(available_ink + locked_total, 0.01)
	}


# ---------------------------------------------------------------- sổ cái

static func category_for(type: String, fallback_bucket: String = "") -> String:
	match type:
		WalletVaultTypes.TYPE_TIP, WalletVaultTypes.TYPE_TRANSLATION_RELEASE, WalletVaultTypes.TYPE_REPORT_REFUND, WalletVaultTypes.TYPE_APPEAL_REFUND, WalletVaultTypes.TYPE_STORY_REFUND, WalletVaultTypes.TYPE_STAKE_REFUND:
			return WalletVaultTypes.FILTER_AVAILABLE
		WalletVaultTypes.TYPE_TRANSLATION_LOCK, WalletVaultTypes.TYPE_TRANSLATION_CLAWBACK, WalletVaultTypes.TYPE_READER_REFUND:
			return WalletVaultTypes.FILTER_LOCKED90
		WalletVaultTypes.TYPE_STORY_LOCK, WalletVaultTypes.TYPE_REPORT_LOCK, WalletVaultTypes.TYPE_APPEAL_LOCK, WalletVaultTypes.TYPE_APPEAL_FORFEIT:
			return WalletVaultTypes.FILTER_DEPOSITS
		WalletVaultTypes.TYPE_REPORTER_SHARE, WalletVaultTypes.TYPE_MODERATOR_SHARE:
			return WalletVaultTypes.FILTER_SPLIT
		WalletVaultTypes.TYPE_STAKE_LOCK:
			return WalletVaultTypes.FILTER_STAKE
		"swap_in", "swap_out", "tip_author", "tip_translator", "unlock_earning", "chapter_unlock_leaf", "pi_withdrawal", "report_deposit_refund", "moderation_stake_refund", "appeal_deposit_refund", "story_escrow_refund":
			return WalletVaultTypes.FILTER_AVAILABLE
		"report_deposit", "moderation_stake", "appeal_deposit", "story_escrow", "translator_fee", "translator_pool", "report_deposit_forfeit", "moderation_stake_forfeit", "appeal_deposit_forfeit", "story_escrow_forfeit":
			return WalletVaultTypes.FILTER_DEPOSITS
		"review_stake", "review_pool", "story_stake", "story_unstake_refund", "AUTO_UNSTAKE_REFUND":
			return WalletVaultTypes.FILTER_STAKE
	if fallback_bucket == WalletVaultTypes.BUCKET_STAKE:
		return WalletVaultTypes.FILTER_STAKE
	return WalletVaultTypes.FILTER_AVAILABLE


static func map_wallet_entry(entry: Dictionary) -> Dictionary:
	var type := str(entry.get("type", ""))
	var change := float(entry.get("change", 0.0))
	var unit := str(entry.get("unit", "INK"))
	var mapped := entry.duplicate(true)
	mapped["category"] = category_for(type)
	if unit == "Pi":
		mapped["pi"] = snappedf(absf(change), 0.0001)
		mapped["ink_equiv"] = to_ink(absf(change))
	else:
		mapped["pi"] = to_pi(absf(change))
		mapped["ink_equiv"] = absf(change)
	mapped["external"] = false
	mapped["at_unix"] = int(entry.get("at_unix", 0))
	return mapped


static func filter_entries(entries: Array, filter_key: String) -> Array:
	if filter_key == WalletVaultTypes.FILTER_ALL:
		return entries.duplicate()
	var out: Array = []
	for entry in entries:
		if str(entry.get("category", "")) == filter_key:
			out.append(entry)
	return out
