extends "res://game/combat/bench/bench_page.gd"
## Every fight cleared so far with its best letter and time, bosses on top.
## Fights not found yet only say which district they walk in.

const Encounters = preload("res://game/combat/data/encounters.gd")
const Enemies = preload("res://game/combat/data/enemies.gd")
const Arenas = preload("res://game/combat/data/arenas.gd")
const TONES := {"S": Color("#ffd35a"), "A": Color("#ff8a4a"), "B": Color("#7fd0d8"), "C": Color("#9aa6a6")}


func _init() -> void:
	var bosses := 0
	var others := 0
	for fight: String in Encounters.TABLE:
		if Encounters.TABLE[fight].has("boss"):
			cells.append({"id": fight, "rect": Rect2(48.0 + bosses * 148.0, 118, 140, 96)})
			bosses += 1
	for fight: String in Encounters.TABLE:
		if Encounters.TABLE[fight].has("boss"): continue
		cells.append({"id": fight, "rect": Rect2(48.0 + (others % 4) * 148.0, 232.0 + int(others / 4.0) * 61.0, 140, 54)})
		others += 1


func title() -> String:
	return "重打"


func known(fight: String) -> bool:
	return ledger.best.has(fight) or (Encounters.TABLE[fight].has("boss") and ledger.met.has(fight))


static func fight_name(fight: String) -> String:
	var row: Dictionary = Encounters.TABLE[fight]
	if row.has("boss"): return str(Enemies.body(row.boss).name)
	return "%s %s" % [Arenas.row(str(row.arena)).name, ["一", "二", "三"][int(fight.get_slice("_", 1)) - 1]]


func detail() -> Dictionary:
	var fight := id()
	var row: Dictionary = Encounters.TABLE[fight]
	if not known(fight):
		return {"name": "還沒打過", "chip": str(Arenas.row(str(row.arena)).name), "lines": [["他們在%s附近走來走去。" % Arenas.row(str(row.arena)).name, DIM]], "price": {}, "say": "沒有紀錄的我不能登記，你先去打一次。", "act": "", "try": "", "encounter": ""}
	var best: Dictionary = ledger.best.get(fight, {})
	var lines: Array = []
	if best.is_empty(): lines.append(["還沒贏過。", RED])
	else:
		lines.append(["最好　%s　%.1f 秒" % [best.rank, float(best.seconds)], TONES[best.rank]])
		lines.append(["最長 %d 連段　打贏過 %d 次" % [int(best.combo), int(best.clears)], DIM])
	var kinds := PackedStringArray()
	for wave: Array in row.waves:
		for kind: String in wave:
			var who := str(Enemies.body(kind).name)
			if not kinds.has(who): kinds.append(who)
	if not row.has("boss"): lines.append(["、".join(kinds), DIM])
	return {"name": fight_name(fight), "chip": str(Arenas.row(str(row.arena)).name), "lines": lines, "price": {}, "say": "再打一次還是會給零件，評價另外算。" if not best.is_empty() else "上次你是被抬出來的。", "act": "進場", "try": "", "encounter": fight}


func paint(canvas: CanvasItem) -> void:
	for index in range(cells.size()):
		var fight := str(cells[index].id)
		var rect: Rect2 = cells[index].rect
		var boss: bool = Encounters.TABLE[fight].has("boss")
		canvas.draw_rect(rect, PLATE)
		canvas.draw_rect(Rect2(rect.position, Vector2(4, rect.size.y)), RED if boss else Color("#2f4148"))
		if not known(fight):
			words(canvas, rect.position + Vector2(16, rect.size.y * 0.5 + 6), "？？", 18, Color("#44545b"))
			continue
		words(canvas, rect.position + Vector2(14, 26 if boss else 22), fight_name(fight), 19 if boss else 15, INK)
		var best: Dictionary = ledger.best.get(fight, {})
		if best.is_empty():
			words(canvas, rect.position + Vector2(14, rect.size.y - 14), "還沒贏", 15, RED)
			continue
		words(canvas, rect.position + Vector2(14, rect.size.y - 11), "%.1f 秒" % float(best.seconds), 15, DIM)
		words_right(canvas, rect.end - Vector2(10, 10), str(best.rank), 40 if boss else 26, TONES[best.rank], true)
