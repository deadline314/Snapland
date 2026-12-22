extends "res://game/combat/bench/bench_page.gd"
## Slips on the wall: a known fight, one thing changed, one thing asked for.
## Three are up at first; every one finished puts up the next.

const Contracts = preload("res://game/combat/data/contracts.gd")
const Encounters = preload("res://game/combat/data/encounters.gd")
const Enemies = preload("res://game/combat/data/enemies.gd")
const Arenas = preload("res://game/combat/data/arenas.gd")
const TWISTS := {"glass": "雙方都脆", "armoured": "外殼加厚", "fast_foes": "動作加快", "no_film": "底片不補"}
const OPEN_FIRST := 3


func _init() -> void:
	for index in range(Contracts.ORDER.size()):
		var column := index % 2
		cells.append({"id": Contracts.ORDER[index], "rect": Rect2(48.0 + column * 300.0, 120.0 + int(index / 2.0) * 100.0, 286, 88)})


func title() -> String:
	return "懸賞"


func open(contract: String) -> bool:
	return Contracts.ORDER.find(contract) < OPEN_FIRST + ledger.contracts.size()


func detail() -> Dictionary:
	var row: Dictionary = Contracts.TABLE[id()]
	if not open(id()):
		return {"name": "還沒貼出來", "chip": "", "lines": [["再完成 %d 張懸賞，這張就會貼出來。" % (Contracts.ORDER.find(id()) - OPEN_FIRST - ledger.contracts.size() + 1), DIM]], "price": {}, "say": "那張還在印，你先把牆上的做完。", "act": "", "try": ""}
	var fight: Dictionary = Encounters.TABLE[row.encounter]
	var times := int(ledger.contracts.get(id(), 0))
	var twists := PackedStringArray()
	for twist: String in row.twists: twists.append(TWISTS[twist])
	var lines: Array = [[row.text, INK], ["條件　%s" % Contracts.ask_text(id()), GOLD]]
	if not twists.is_empty(): lines.append(["加註　%s" % "、".join(twists), RED])
	var pay := {"parts": int(row.parts) if times == 0 else ceili(int(row.parts) / 2.0), "film": int(row.film) if times == 0 else 0}
	return {"name": row.name, "chip": str(Arenas.row(str(fight.arena)).name), "lines": lines, "price": pay, "pay": true, "say": "這個你做過 %d 次了，第二次開始只給一半。" % times if times > 0 else "做完之後拿來給我蓋章，我當場付給你。", "act": "接下", "try": "", "encounter": row.encounter}


func paint(canvas: CanvasItem) -> void:
	for index in range(cells.size()):
		var rect: Rect2 = cells[index].rect
		var contract := str(cells[index].id)
		var row: Dictionary = Contracts.TABLE[contract]
		var shown := open(contract)
		canvas.draw_set_transform(Vector2.ZERO)
		canvas.draw_rect(rect, Color("#cfc7b0") if shown else Color("#1a2226"))
		canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.5 - 26, -6), Vector2(52, 13)), Color("#8c7a4a", 0.75) if shown else Color("#28343a"))
		if not shown:
			words(canvas, rect.position + Vector2(16, 52), "……", 24, Color("#3d4b52"))
			continue
		var done: bool = ledger.contracts.has(contract)
		words(canvas, rect.position + Vector2(16, 34), str(row.name), 23, Color("#1a1712"), true)
		words(canvas, rect.position + Vector2(16, 62), Contracts.ask_text(contract), 17, Color("#5a2a1c"))
		words_right(canvas, rect.position + Vector2(rect.size.x - 14, 62), "零件 %d" % int(row.parts), 16, Color("#6d4a16"))
		if done:
			canvas.draw_arc(rect.position + Vector2(rect.size.x - 40, 27), 17.0, 0, TAU, 24, Color("#a8321f"), 2.5)
			words(canvas, rect.position + Vector2(rect.size.x - 49, 34), "清", 18, Color("#a8321f"), true)
