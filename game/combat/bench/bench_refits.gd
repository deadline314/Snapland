extends "res://game/combat/bench/bench_page.gd"
## The three lines of refits as strips of negatives: each frame is a still of
## the move itself, developed once it is bought.

const Modules = preload("res://game/combat/data/modules.gd")
const STILLS := "res://assets/combat/refits/%s.webp"
const CELL := Vector2(90, 78)
const LEFT := 48.0
const TOP := 128.0
const ROW := 142.0

var _stills: Dictionary = {}


func _init() -> void:
	for line in range(Modules.LINES.size()):
		var order: Array = Modules.ORDER[Modules.LINES[line].id]
		for index in range(order.size()):
			cells.append({"id": order[index], "rect": Rect2(LEFT + 8.0 + index * (CELL.x + 8.0), TOP + 26.0 + line * ROW, CELL.x, CELL.y)})
			var path: String = STILLS % order[index]
			if ResourceLoader.exists(path): _stills[order[index]] = load(path)


func title() -> String:
	return "改裝"


func detail() -> Dictionary:
	var row: Dictionary = Modules.TABLE[id()]
	var refusal := Ledger.refusal(ledger, id())
	var worn: bool = ledger.worn.has(id())
	var act := ""
	var say := ""
	match refusal:
		"owned":
			act = "拆下" if worn else "裝上"
			say = "已經裝在你身上了，鬆掉的話再拿來找我。" if worn else "這個是你的了。要換的話自己換，工具在左邊。"
		"":
			act = "買下"
			say = "%s要%s，不能殺價。" % [row.name, price(row)]
		"need": say = "你要先裝「%s」，線路是串在一起的，沒辦法跳過。" % Modules.TABLE[Modules.need(id())].name
		"price":
			var lack := {"parts": maxi(0, int(row.parts) - int(ledger.parts)), "film": maxi(0, int(row.film) - int(ledger.film))}
			say = "你還差%s。外面走來走去的那些，身上就有。" % price(lack)
	var partners := PackedStringArray()
	for other: String in row.with: partners.append(str(Modules.TABLE[other].name) + ("（有）" if ledger.owned.has(other) else ""))
	return {"name": row.name, "chip": row.verb, "lines": [[row.text, INK], ["跟 %s 一起裝更好用" % "、".join(partners), DIM]], "price": row if refusal != "owned" else {}, "say": say, "act": act, "try": "試打"}


static func price(row: Dictionary) -> String:
	var list := PackedStringArray()
	if int(row.parts) > 0: list.append(" 零件 %d" % int(row.parts))
	if int(row.film) > 0: list.append(" 底片 %d" % int(row.film))
	return "、".join(list)


func paint(canvas: CanvasItem) -> void:
	for line in range(Modules.LINES.size()):
		var y := TOP + line * ROW
		words(canvas, Vector2(LEFT, y + 6), str(Modules.LINES[line].name), 26, INK, true)
		words(canvas, Vector2(LEFT + 36, y + 5), str(Modules.LINES[line].hint), 17, DIM)
		_strip(canvas, Rect2(LEFT, y + 14.0, 6 * (CELL.x + 8.0) + 8.0, CELL.y + 24.0))
	for index in range(cells.size()): _frame(canvas, index)
	_slots(canvas)


func _strip(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, Color("#07090b"))
	var holes := int(rect.size.x / 14.0)
	for index in range(holes):
		for y: float in [rect.position.y + 3.0, rect.end.y - 9.0]: canvas.draw_rect(Rect2(rect.position.x + 5.0 + index * 14.0, y, 7, 6), Color("#1c262b"))


func _frame(canvas: CanvasItem, index: int) -> void:
	var module := str(cells[index].id)
	var rect: Rect2 = cells[index].rect
	var row: Dictionary = Modules.TABLE[module]
	var refusal := Ledger.refusal(ledger, module)
	var owned := refusal == "owned"
	var tone := Color.WHITE if owned else (Color("#9fb6bd") if refusal == "" else (Color("#5a6b72") if refusal == "price" else Color("#232c31")))
	canvas.draw_rect(rect, Color("#10191e"))
	if _stills.has(module): canvas.draw_texture_rect(_stills[module], rect, false, tone)
	canvas.draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 21), Vector2(rect.size.x, 21)), Color(0.01, 0.02, 0.03, 0.82))
	words(canvas, rect.position + Vector2(5, rect.size.y - 6), str(row.name), 15, INK if refusal != "need" else DIM)
	if refusal == "need": _lock(canvas, rect.get_center() - Vector2(0, 12))
	elif not owned:
		var cost := str(int(row.parts)) if int(row.parts) > 0 else ""
		if not cost.is_empty(): words_right(canvas, rect.position + Vector2(rect.size.x - (5 if int(row.film) == 0 else 25), 16), cost, 15, PARTS)
		if int(row.film) > 0: words_right(canvas, rect.position + Vector2(rect.size.x - 5, 16), str(int(row.film)), 15, FILM)
	if ledger.worn.has(module):
		frame(canvas, rect, PARTS, 3.0)
		canvas.draw_rect(Rect2(rect.position, Vector2(18, 18)), PARTS)
		words(canvas, rect.position + Vector2(5, 14), str(ledger.worn.find(module) + 1), 14, Color("#141008"), true)
	elif refusal == "": frame(canvas, rect, GOLD, 1.5)


func _lock(canvas: CanvasItem, centre: Vector2) -> void:
	canvas.draw_arc(centre - Vector2(0, 5), 6.0, PI, TAU, 10, DIM, 2.0)
	canvas.draw_rect(Rect2(centre - Vector2(9, 5), Vector2(18, 13)), DIM)


func _slots(canvas: CanvasItem) -> void:
	var y := TOP + 3 * ROW + 2.0
	words(canvas, Vector2(LEFT, y + 32), "已裝", 19, DIM)
	for index in range(Modules.SLOTS):
		var rect := Rect2(LEFT + 60.0 + index * 178.0, y, 168, 50)
		canvas.draw_rect(rect, PLATE)
		var filled: bool = index < ledger.worn.size()
		frame(canvas, rect, PARTS if filled else Color("#2a363c"), 1.5)
		if not filled:
			words(canvas, rect.position + Vector2(14, 32), "空", 17, Color("#3d4b52"))
			continue
		var row: Dictionary = Modules.TABLE[ledger.worn[index]]
		words(canvas, rect.position + Vector2(12, 22), str(row.name), 18, INK)
		words(canvas, rect.position + Vector2(12, 41), str(row.verb), 14, PARTS)
