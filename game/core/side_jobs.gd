extends RefCounted
## The eight side jobs (SG-152): short games outside the 128, opened from odd
## corners of the island. They give no sticker and open no gate. The first
## medal pays film and the first gold pays parts.
##
## There is one ledger for that: the medal kept in Progress.field_records under
## the job's id. The refit wallet (MAIN-102) reads those medals itself through
## `claim_refit_income`; until it exists the medals simply wait in the save, so
## nothing earned early is lost.

const PATH := "res://game/data/side_jobs.json"
const PREFIX := "job-"
static var _rows: Array[Dictionary] = []


static func all() -> Array[Dictionary]:
	if _rows.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		if parsed is Array:
			for row: Variant in parsed:
				if row is Dictionary and str(row.get("id", "")).begins_with(PREFIX): _rows.append(row)
		if _rows.is_empty(): push_warning("Side jobs: %s holds no jobs." % PATH)
	return _rows


static func find(id_or_mode: String) -> Dictionary:
	for row in all():
		if str(row.id) == id_or_mode or str(row.mode) == id_or_mode: return row
	return {}


## Files a finished round. Returns {"medal", "best", "new_best", "coins",
## "first", "gold", "parts", "film", "waiting"}; `waiting` means the wallet is
## not there yet and the pay is kept with the medal.
static func settle(progress: Node, id: String, score: int, medal: int) -> Dictionary:
	var before := medal_of(progress, id)
	var kept: Dictionary = progress.record_field_result(id, score, medal)
	kept.first = bool(kept.saved) and before < 1 and medal >= 1
	kept.gold = bool(kept.saved) and before < 3 and medal >= 3
	kept.film = 0
	kept.parts = 0
	kept.waiting = false
	if not kept.first and not kept.gold: return kept
	if not progress.has_method("claim_refit_income"):
		kept.waiting = true
		return kept
	var gain: Variant = progress.claim_refit_income()
	if gain is Vector2i:
		kept.parts = gain.x
		kept.film = gain.y
	return kept


static func medal_of(progress: Node, id: String) -> int:
	return int(progress.field_records.get(id, {}).get("medal", 0)) if progress != null else 0


## One dry line about what the round paid.
static func pay_line(pay: Dictionary) -> String:
	if pay.is_empty(): return "練習的時候不會給酬勞。"
	if not bool(pay.saved): return "剛剛的紀錄沒有存到，你再做一次就會補上。"
	var parts: Array[String] = []
	if bool(pay.waiting):
		if bool(pay.first): parts.append("一份底片")
		if bool(pay.gold): parts.append("一份零件")
		return "先幫你記在帳上：%s。等改造台開了就可以領。" % "、".join(parts)
	if int(pay.film) > 0: parts.append("底片 +%d" % int(pay.film))
	if int(pay.parts) > 0: parts.append("零件 +%d" % int(pay.parts))
	if int(pay.coins) > 0: parts.append("代幣 +%d" % int(pay.coins))
	if not parts.is_empty(): return "　".join(parts)
	if bool(pay.new_best): return "你破紀錄了，%d 分。不過酬勞之前就領過了。" % int(pay.best)
	return "你的最高分是 %d 分，這次沒有新的酬勞。" % int(pay.best) if int(pay.best) > 0 else "沒有拿到獎牌，所以沒有酬勞。"
