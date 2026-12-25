extends RefCounted
## Everything the sticker machines can put on a print. A park zone's stamps,
## backdrop and border open up as its photo stickers are collected, so each
## minigame's sticker buys something to decorate the next one with.
const ART := "res://assets/ui/photo/%s.webp"
const SHEETS := ["st_party", "st_sea", "st_night", "st_green"]
const GRID := 4
const Wardrobe := preload("res://game/core/wardrobe_catalog.gd")

## zone: name, print colour, where its stamps sit (sheet, first cell, count), and
## the piece of clothing that suits the place: worn there, the print comes out shiny.
const ZONES := {
	"welcome": {"name": "迎賓大道", "tint": Color("#ff8a5c"), "sheet": 0, "from": 0, "count": 16, "dress": "hat-straw"},
	"harbor": {"name": "潮汐碼頭", "tint": Color("#2fa6a0"), "sheet": 1, "from": 0, "count": 9, "dress": "hat-sailor"},
	"candy": {"name": "糖果工廠", "tint": Color("#ff6fae"), "sheet": 1, "from": 9, "count": 7, "dress": "hat-flower"},
	"nightmarket": {"name": "霓虹夜市", "tint": Color("#d64bd8"), "sheet": 2, "from": 0, "count": 5, "dress": "outfit-gold"},
	"circus": {"name": "鏡之馬戲團", "tint": Color("#d8433f"), "sheet": 2, "from": 5, "count": 5, "dress": "outfit-coral"},
	"toy": {"name": "發條玩具城", "tint": Color("#e9a92c"), "sheet": 2, "from": 10, "count": 6, "dress": "outfit-rainvest"},
	"garden": {"name": "苔光溫室", "tint": Color("#5fae4e"), "sheet": 3, "from": 0, "count": 5, "dress": "hat-straw"},
	"hotel": {"name": "幽幽旅館", "tint": Color("#5d8f80"), "sheet": 3, "from": 5, "count": 5, "dress": "outfit-navy"},
	"sky": {"name": "雲端遊樂場", "tint": Color("#5a9be0"), "sheet": 3, "from": 10, "count": 3, "dress": "outfit-tide"},
	"cinema": {"name": "星光影城", "tint": Color("#c79a3a"), "sheet": 3, "from": 13, "count": 2, "dress": "outfit-gold"},
	"theatre": {"name": "地底惡魔劇場", "tint": Color("#7a3f94"), "sheet": 3, "from": 15, "count": 1, "dress": "outfit-coral"},
}
## Stamps of the welcome sheet that are there from the first print.
const STARTERS := 8
const INKS := [Color("#ff4fa3"), Color("#ffd23f"), Color("#46d3e6"), Color("#7be05a"), Color("#ffffff"), Color("#241a2c")]

## Stamps somebody can wear: how big in widths of the head, where from between the
## eyes ("top": from the top of the head), and how far over it is turned.
const WORN := {
	2: {"size": 0.78, "top": true, "at": Vector2(0, -0.03), "turn": 0.0},
	3: {"size": 1.12, "top": true, "at": Vector2(0, 0.26), "turn": 0.0},
	4: {"size": 0.74, "top": false, "at": Vector2(0, 0.02), "turn": 0.0},
	8: {"size": 0.54, "top": true, "at": Vector2(0.34, 0.16), "turn": 0.32},
}

static var _art: Dictionary = {}


static func art(file: String) -> Texture2D:
	if not _art.has(file):
		var path := ART % file
		_art[file] = load(path) if ResourceLoader.exists(path) else null
		if _art[file] == null: push_warning("Sticker machine art is missing: " + path)
	return _art[file]


static func forget() -> void:
	_art.clear()


## Photos of a zone needed before its `index`-th stamp comes out.
static func need(zone: String, index: int) -> int:
	if zone == "welcome": return 0 if index < STARTERS else (index - STARTERS + 1) * 2
	return 1 + index * 2


## The wardrobe item that suits a zone, as the catalogue lists it.
static func dress(zone: String) -> Dictionary:
	return Wardrobe.item(str(ZONES.get(zone, ZONES.welcome).dress))


static func suits(zone: String, worn: Dictionary) -> bool:
	return str(ZONES.get(zone, ZONES.welcome).dress) in worn.values()


static func zone_of_stamp(id: int) -> String:
	for zone: String in ZONES:
		var row: Dictionary = ZONES[zone]
		var first: int = row.sheet * GRID * GRID + row.from
		if id >= first and id < first + int(row.count): return zone
	return "welcome"


## Every stamp in the book: {id, zone, need, open}, open ones first. `bought` are
## the ones film has paid for (RefitLedger.buy_stamp).
static func stamps(counts: Dictionary, bought: Array = []) -> Array:
	var open := []
	var shut := []
	for zone: String in ZONES:
		var row: Dictionary = ZONES[zone]
		for index in int(row.count):
			var wanted := need(zone, index)
			var have := int(counts.get(zone, 0))
			var id: int = row.sheet * GRID * GRID + row.from + index
			var entry := {"id": id, "zone": zone, "need": wanted - have, "open": have >= wanted or id in bought}
			(open if entry.open else shut).append(entry)
	shut.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.need < b.need)
	return open + shut


static func open_zones(counts: Dictionary) -> Array[String]:
	var found: Array[String] = ["welcome"]
	for zone: String in ZONES:
		if zone != "welcome" and int(counts.get(zone, 0)) > 0: found.append(zone)
	return found


static func _cell(id: int) -> Array:
	var sheet := art(SHEETS[clampi(id / (GRID * GRID), 0, SHEETS.size() - 1)])
	if sheet == null: return []
	var cell := sheet.get_size() / float(GRID)
	var index := id % (GRID * GRID)
	return [sheet, Rect2(Vector2(index % GRID, index / GRID) * cell, cell)]


## Upright in `spot`, under whatever transform the canvas has.
static func draw_stamp_in(canvas: CanvasItem, id: int, spot: Rect2, tone := Color.WHITE) -> void:
	var found := _cell(id)
	if not found.is_empty(): canvas.draw_texture_rect_region(found[0], spot, found[1], tone)


static func draw_stamp(canvas: CanvasItem, id: int, at: Vector2, extent: float, turn := 0.0, tone := Color.WHITE, flip := false) -> void:
	var found := _cell(id)
	if found.is_empty(): return
	canvas.draw_set_transform(at, turn, Vector2(-1, 1) if flip else Vector2.ONE)
	canvas.draw_texture_rect_region(found[0], Rect2(Vector2(-extent, -extent) * 0.5, Vector2(extent, extent)), found[1], tone)
	canvas.draw_set_transform(Vector2.ZERO)
