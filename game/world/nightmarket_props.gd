extends RefCounted
## Building blocks of the black market. Everything goes through the scenery and
## cold kits: textured boxes batch per surface and trim merges into the shared
## detail mesh. Self-lit parts (tubes, bulbs, pixel emblems) merge into one
## glowing mesh, and the hanging work lamps are one swaying batch.

const Kit := preload("res://game/world/scenery_kit.gd")
const Cold := preload("res://game/world/cold_kit.gd")
const NEON_GLOW := preload("res://game/world/neon_glow.gdshader")
const FACADES := ["res://assets/world/nightmarket/facade-a.png", "res://assets/world/nightmarket/facade-b.png"]
const CROWD_ART := "res://assets/world/nightmarket/crowd.png"
const INK := Color("#0d0c16")
const NIGHT := Color("#0a0911")
const PLUM := Color("#2c2436")
## The market's one bright colour, and the little cyan that sets it off.
const MAGENTA := Color("#ff3d9a")
const CYAN := Color("#46d6e6")
const PALE := Color("#e6dfea")
const BULB := Color("#ffc9dd")
const ROSE := Color("#ff2e7c")
const VIOLET := Color("#e04ad0")
const EMBER := Color("#ff5a3a")
const IRON := Color("#2b2d3a")
const DARK_WOOD := Color("#2b2328")
const PALE_WOOD := Color("#6b5a4e")
const STEEL := Color("#6d7480")
const BRASS := Color("#6f5c4c")
const BAMBOO := Color("#7a6c54")
const RUST := Color("#5c3226")
const CONCRETE := Color("#77737f")
const NEON_COLORS: Array[Color] = [MAGENTA, MAGENTA, ROSE, CYAN, VIOLET]
const LANTERN_COLORS: Array[Color] = [MAGENTA, PALE, BULB, ROSE]
## Plastic sheets over the stalls.
const TARPS: Array[Color] = [Color("#666a8c"), Color("#7d4068"), Color("#4e7480"), Color("#6e675f")]
## What the tall signs sell. Every word is a trade the company forbids.
const TRADES := ["典當", "押注", "借錢", "濾芯", "熱湯", "修手", "過夜", "收購", "假證", "換臉", "拆機", "代人"]
## Signboard glyphs are this tall, so a board fits one line of text.
const SIGN_GLYPH := 0.52
const EMBLEM_CELL := 0.08
## Glyph pitch on a tall sign, top to bottom.
const TALL_LINE := 0.54
## Eight-by-eight pixel emblems, one per game. Letters pick the light colour.
const EMBLEM_COLORS := {"c": MAGENTA, "m": CYAN, "p": PALE, "y": BULB, "r": ROSE, "v": VIOLET}
const EMBLEMS := {
	"umbrella": ["..cccc..", ".cccccc.", "cccccccc", "c..p..c.", "...p....", "...p....", "...p.p..", "....pp.."],
	"skewer": ["......p.", ".....rr.", "....rr..", "...yy...", "..rr....", ".yy.....", "p.......", "........"],
	"lantern": ["pppppppp", "...p....", "..rrrr..", ".rryyrr.", ".rryyrr.", "..rrrr..", "...y....", "...y...."],
	"coin": ["..yyyy..", ".yyyyyy.", "yyy..yyy", "yy....yy", "yy....yy", "yyy..yyy", ".yyyyyy.", "..yyyy.."],
	"scent": [".m...m..", "..m...m.", ".m...m..", "..m...m.", "........", "pppppppp", ".pppppp.", "..pppp.."],
	"banner": ["p.......", "pcccccc.", "pccpccc.", "pcccccc.", "pccc....", "p.......", "p.......", "p......."],
	"pancake": ["..yyyy..", ".yyyyyy.", "yyrrrryy", "yyr..ryy", "yyr.rryy", "yyrrryyy", ".yyyyyy.", "..yyyy.."],
	"parasol": ["...cc...", ".ppccpp.", ".ppccpp.", "ccccpccc", "cccpcccc", ".ppccpp.", ".ppccpp.", "...cc..."],
	"soup": ["..p..p..", ".p..p...", "..p..p..", "........", "rrrrrrrr", "ryyyyyyr", ".rrrrrr.", "..rrrr.."],
	"cart": ["........", ".mmmmmm.", ".mmmmmmp", ".mmmmmmp", "pppppppp", ".p....p.", "ppp..ppp", ".p....p."],
	"sugar": ["..yyyy..", ".y....y.", "y..yy..y", "y.y..y.y", "y.yy...y", ".y...yy.", "..yyy...", "...p...."],
	"stack": ["........", "...mm...", "..mmmm..", "..cccc..", ".cccccc.", ".pppppp.", "pppppppp", "pppppppp"],
}

var world: Node3D
var kit: Kit
var cold: Cold
## Everything that lights itself; committed by finish().
var neon := Kit.Sculpt.new()
var neon_material: ShaderMaterial
var lantern_material: ShaderMaterial
## Every signboard's text, so the boards read from across the market.
var sign_labels: Array[Label3D] = []
var _stacked: Array[Label3D] = []
var _lantern: ArrayMesh
var _figure: ArrayMesh
var _trade := 0

func _init(owner: Node3D, scenery_kit: Kit) -> void:
	world = owner
	kit = scenery_kit
	cold = Cold.new(kit)
	neon_material = _glow_material("neon", 0.45, 0.0)
	lantern_material = _glow_material("lantern", 0.0, 0.1)

func _glow_material(key: String, flicker: float, sway: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = NEON_GLOW
	material.set_shader_parameter("flicker", flicker)
	material.set_shader_parameter("sway", sway)
	world.material_cache["nightmarket:" + key] = material
	world.component_motion.register_shader(material)
	return material

## Commits the glowing mesh. Call once, before the kit's finish().
func finish() -> void:
	if neon.is_empty(): return
	var signs: MeshInstance3D = world._mesh(neon.mesh(), Vector3.ZERO, neon_material)
	signs.name = "MarketNeon"
	signs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func wood(tint: Color) -> Material: return _painted("planks", tint)
func canvas(tint: Color) -> Material: return _painted("panel", tint)
func metal(tint: Color) -> Material: return _painted("plates", tint)
func siding(tint: Color) -> Material: return _painted("corrugated", tint)
func mosaic(tint: Color) -> Material: return _painted("tile", tint)
func masonry(tint: Color) -> Material: return _painted("concrete", tint)
func brick(tint: Color) -> Material: return _painted("brick", tint)

## One of the cold kit's surfaces in a colour of its own.
func _painted(kind: String, tint: Color) -> Material:
	var key := "nightmarket:%s:%s" % [kind, tint.to_html()]
	if world.material_cache.has(key): return world.material_cache[key]
	var plain := cold.material(kind) as ShaderMaterial
	if plain == null: return cold.material(kind)
	var made := plain.duplicate() as ShaderMaterial
	made.set_shader_parameter("tint", tint)
	world.material_cache[key] = made
	return made

## Repeatable 0..1 value, so the market is identical on every visit.
static func scatter(seed_value: float) -> float:
	return fposmod(sin(seed_value * 12.9898) * 43758.5453, 1.0)

## A tube that buzzes with its own rhythm; `seed_value` picks the rhythm.
static func buzzing(color: Color, seed_value: float) -> Color:
	return Color(color.r, color.g, color.b, 0.05 + 0.9 * scatter(seed_value))

## The 午夜移動市 gate: a gate that could roll away at midnight. Each post stands
## on a cart wheel, a clock above the beam sits at twelve, the name glows in
## neon and paper lanterns sway from the beam. `wide` is the clear span.
func rift_gate(at: Vector3, wide: float) -> Label3D:
	var detail := kit.detail
	for side: float in [-1.0, 1.0]:
		var foot := at + Vector3(side * wide * 0.5, 0, 0)
		# A cart wheel under each post: rim, hub and spokes.
		detail.tube(foot + Vector3(0, 0.42, 0.0), 0.42, 0.42, 0.12, DARK_WOOD, 12, Basis(Vector3.RIGHT, PI * 0.5))
		detail.tube(foot + Vector3(0, 0.42, 0.07), 0.1, 0.1, 0.06, BRASS, 8, Basis(Vector3.RIGHT, PI * 0.5))
		for spoke in 4:
			detail.box(foot + Vector3(0, 0.42, 0.04), Vector3(0.05, 0.74, 0.03), PALE_WOOD, Basis(Vector3.BACK, spoke * PI * 0.25))
		detail.box(foot + Vector3(0, 2.1, -0.14), Vector3(0.22, 3.4, 0.22), DARK_WOOD)
		detail.box(foot + Vector3(0, 0.9, -0.14), Vector3(0.3, 0.1, 0.3), BRASS)
		neon.box(foot + Vector3(0, 2.1, -0.02), Vector3(0.05, 2.6, 0.03), buzzing(CYAN if side < 0.0 else MAGENTA, side + 3.0))
		kit.blocker(foot + Vector3(0, 1.0, -0.14), Vector3(0.36, 2.0, 0.36), 0.0, "neon")
	detail.box(at + Vector3(0, 3.82, -0.14), Vector3(wide + 0.8, 0.3, 0.34), DARK_WOOD.lightened(0.1))
	detail.box(at + Vector3(0, 3.98, -0.14), Vector3(wide + 1.0, 0.06, 0.42), BRASS)
	# The midnight clock on the beam: both hands up.
	detail.tube(at + Vector3(0, 4.42, -0.1), 0.38, 0.38, 0.1, PALE, 14, Basis(Vector3.RIGHT, PI * 0.5))
	detail.tube(at + Vector3(0, 4.42, -0.12), 0.44, 0.44, 0.06, BRASS, 14, Basis(Vector3.RIGHT, PI * 0.5))
	detail.box(at + Vector3(0, 4.55, -0.03), Vector3(0.05, 0.26, 0.02), INK)
	detail.box(at + Vector3(0.02, 4.52, -0.02), Vector3(0.04, 0.2, 0.02), ROSE)
	# The name board, edged in neon.
	detail.box(at + Vector3(0, 3.36, -0.02), Vector3(wide - 0.3, 0.5, 0.08), NIGHT)
	for edge: float in [-1.0, 1.0]:
		neon.box(at + Vector3(0, 3.36 + edge * 0.27, 0.03), Vector3(wide - 0.2, 0.04, 0.03), buzzing(VIOLET, edge + 7.0))
	for i in 4:
		lantern(at + Vector3(-wide * 0.36 + i * wide * 0.24, 3.66, 0.12), LANTERN_COLORS[i % LANTERN_COLORS.size()], 0.8)
	var label: Label3D = world._local_label("午夜移動市", at + Vector3(0, 3.36, 0.08), 22)
	label.modulate = PALE
	return label

## Paper lantern hanging from `hook`; it sways and dims when the market closes.
func lantern(hook: Vector3, color: Color, size := 1.0) -> void:
	var batch := kit.batch("lanterns", _lantern_mesh(), lantern_material)
	batch.add(hook, Vector3.ONE * size, Basis.IDENTITY, color)

## Caged work lamp on a hook: a cap, a frosted tube and five guard wires.
func _lantern_mesh() -> Mesh:
	if _lantern != null: return _lantern
	var sculpt := Kit.Sculpt.new()
	var cap := Color(0.05, 0.05, 0.06)
	sculpt.box(Vector3(0, -0.10, 0), Vector3(0.025, 0.22, 0.025), cap)
	sculpt.tube(Vector3(0, -0.25, 0), 0.17, 0.09, 0.12, cap, 8)
	sculpt.tube(Vector3(0, -0.44, 0), 0.09, 0.10, 0.28, Color.WHITE, 8)
	for wire in 5:
		var out := Basis(Vector3.UP, TAU * wire / 5.0) * Vector3(0.135, 0, 0)
		sculpt.box(Vector3(0, -0.45, 0) + out, Vector3(0.018, 0.34, 0.018), cap)
	for ring: float in [-0.36, -0.60]: sculpt.tube(Vector3(0, ring, 0), 0.145, 0.145, 0.018, cap, 8)
	_lantern = sculpt.mesh()
	return _lantern

## Plastic sheet tied up by its corners, sagging where the rain collects.
## `middle` is its centre, `size` its width and depth.
func tarp(middle: Vector3, size: Vector2, tint: Color, slope := 0.12, yaw := 0.0) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var points: Array[Vector3] = []
	for row in 4:
		for column in 4:
			var u := column / 3.0 - 0.5
			var v := row / 3.0 - 0.5
			var belly := (0.25 - u * u) * (0.25 - v * v) * 16.0
			points.append(middle + turn * Vector3(u * size.x, -belly * 0.20 - v * slope * size.y, v * size.y))
	for row in 3:
		for column in 3:
			var at := row * 4 + column
			var tone := tint.darkened(0.20 * scatter(middle.x + at * 1.7)) if (row + column) % 3 != 0 else tint.lerp(PLUM, 0.45)
			kit.detail.sheet(points[at], points[at + 1], points[at + 5], tone)
			kit.detail.sheet(points[at], points[at + 5], points[at + 4], tone)
	# Torn hem on the street side, each strip its own length.
	for strip in 7:
		var share := (strip + 0.5) / 7.0
		var hem := points[12].lerp(points[15], share)
		var drop := 0.10 + 0.24 * scatter(middle.z * 3.1 + strip)
		kit.detail.box(hem + Vector3(0, -drop * 0.5, 0), Vector3(size.x / 7.6, drop, 0.02), tint.darkened(0.25 + 0.2 * (strip % 2)), turn)
	for corner: int in [0, 3, 12, 15]: kit.detail.box(points[corner] + Vector3(0, 0.12, 0), Vector3(0.02, 0.3, 0.02), IRON)

## Eight ribs of torn film on a dead umbrella; the game's stand turns it.
static func parasol_mesh(first: Color, second: Color) -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	for panel in range(8):
		var from := Basis(Vector3.UP, TAU * float(panel) / 8.0) * Vector3(0.62, -0.2, 0)
		var to := Basis(Vector3.UP, TAU * float(panel + 1) / 8.0) * Vector3(0.62, -0.2, 0)
		if panel != 5: sculpt.sheet(Vector3.ZERO, to, from, first if panel % 2 == 0 else second)
		sculpt.box(from * 0.5, Vector3(0.02, 0.02, 0.66), Color("#20222b"), Basis.looking_at(from.normalized()))
	sculpt.box(Vector3(0, -0.4, 0), Vector3(0.03, 0.8, 0.03), Color("#20222b"))
	return sculpt.mesh()

## Lights the eight-by-eight emblem `kind` on a board; `center` is its middle.
func emblem(kind: String, center: Vector3, cell := EMBLEM_CELL) -> void:
	var rows: Array = EMBLEMS.get(kind, [])
	for row in range(rows.size()):
		var line: String = rows[row]
		var column := 0
		while column < line.length():
			var letter := line[column]
			var run := 1
			while column + run < line.length() and line[column + run] == letter: run += 1
			if EMBLEM_COLORS.has(letter):
				neon.box(center + Vector3((float(column) + float(run) * 0.5 - 4.0) * cell, (3.5 - float(row)) * cell, 0), Vector3(float(run) * cell, cell, 0.03), EMBLEM_COLORS[letter])
			column += run

## Signboard bolted into a rusted tray with a neon rim, an optional emblem and the
## label's text. `center` is the middle of the board; posts reach down to
## `ground_y` unless it is mounted on something (`ground_y` at or above the board).
func sign(text: String, center: Vector3, accent: Color, emblem_kind := "", ground_y := 0.2) -> Label3D:
	var icon := 0.74 if emblem_kind != "" else 0.0
	var width := maxf(1.5, float(text.length()) * SIGN_GLYPH + 0.5) + icon
	var detail := kit.detail
	detail.box(center, Vector3(width, 0.72, 0.1), NIGHT)
	detail.box(center + Vector3(0, 0, -0.08), Vector3(width + 0.2, 0.92, 0.1), RUST.darkened(0.25))
	var seed_value := center.x * 3.7 + center.z * 1.3
	for edge: float in [-1.0, 1.0]:
		neon.box(center + Vector3(0, edge * 0.38, 0.03), Vector3(width + 0.08, 0.05, 0.06), buzzing(accent, seed_value + edge))
		neon.box(center + Vector3(edge * (width * 0.5 + 0.02), 0, 0.03), Vector3(0.05, 0.76, 0.06), buzzing(accent, seed_value + edge))
	if ground_y < center.y - 0.4:
		for side: float in [-1.0, 1.0]:
			var post_top := center.y + 0.62
			detail.box(Vector3(center.x + side * (width * 0.5 - 0.12), (post_top + ground_y) * 0.5, center.z - 0.16), Vector3(0.08, post_top - ground_y, 0.08), IRON)
		cold.reflection(Vector3(center.x, ground_y, center.z + 0.1), center.y - ground_y, accent, width * 0.8, 0.42)
	if emblem_kind != "":
		emblem(emblem_kind, center + Vector3(-width * 0.5 + 0.4, 0, 0.06))
	return _lettering(text, center + Vector3(icon * 0.5, 0.02, 0.09), 29)

func _lettering(text: String, at: Vector3, size: int) -> Label3D:
	var label: Label3D = world._label(text, at, size, PALE)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.pixel_size = 0.018
	label.visibility_range_end = 0.0
	sign_labels.append(label)
	return label

## Tall signboard on a pole, read top to bottom: an optional emblem, then one glyph
## per line. It hides far less of the street behind it than a wide board. `foot`
## is where the pole stands and `clearance` how high the board's lower edge hangs.
func tall_sign(text: String, foot: Vector3, accent: Color, emblem_kind := "", clearance := 1.3) -> Label3D:
	var icon := 0.7 if emblem_kind != "" else 0.0
	var height := float(text.length()) * TALL_LINE + 0.22 + icon
	var center := foot + Vector3(0, clearance + height * 0.5, 0)
	var detail := kit.detail
	detail.box(center, Vector3(0.78, height, 0.1), NIGHT)
	detail.box(center + Vector3(0, 0, -0.07), Vector3(0.94, height + 0.18, 0.08), RUST.darkened(0.25))
	detail.box(foot + Vector3(0, (clearance + height) * 0.5 + 0.08, -0.14), Vector3(0.09, clearance + height + 0.16, 0.09), IRON)
	detail.box(foot + Vector3(0.12, clearance + height + 0.12, -0.12), Vector3(0.3, 0.2, 0.18), STEEL.darkened(0.3))
	kit.surface(masonry(CONCRETE)).add(foot + Vector3(0, 0.09, -0.14), Vector3(0.44, 0.18, 0.36))
	var seed_value := foot.x * 3.7 + foot.z * 1.3
	for edge: float in [-1.0, 1.0]:
		neon.box(center + Vector3(edge * 0.41, 0, 0.03), Vector3(0.05, height + 0.08, 0.06), buzzing(accent, seed_value + edge))
		neon.box(center + Vector3(0, edge * (height * 0.5 + 0.02), 0.03), Vector3(0.86, 0.05, 0.06), buzzing(accent, seed_value + edge))
	cold.reflection(foot, clearance + height * 0.7, accent, 1.0, 0.55)
	if emblem_kind != "":
		emblem(emblem_kind, center + Vector3(0, height * 0.5 - 0.4, 0.06), 0.075)
	var label := _lettering(stacked(text), center + Vector3(0, -icon * 0.5, 0.09), 26)
	_stacked.append(label)
	return label

## A trade's sign hung off a wall above the street: two or three glyphs in a tray
## on brackets. `center` is its middle, `wall` the way back to the wall along X.
func trade_sign(center: Vector3, wall: float, size := 1.0) -> void:
	var word: String = TRADES[_trade % TRADES.size()]
	var accent := NEON_COLORS[_trade * 3 % NEON_COLORS.size()]
	_trade += 1
	var tall := 1.62 * size
	kit.detail.box(center, Vector3(0.84 * size, tall, 0.12), NIGHT)
	kit.detail.box(center + Vector3(0, 0, -0.08), Vector3(0.98 * size, tall + 0.14, 0.08), RUST.darkened(0.3))
	for y: float in [-0.34, 0.34]: kit.detail.box(center + Vector3(wall * 0.74 * size, y * tall, -0.04), Vector3(0.66 * size, 0.06, 0.06), IRON)
	var seed_value := center.x * 2.3 + center.y * 5.1 + center.z
	for edge: float in [-1.0, 1.0]:
		neon.box(center + Vector3(edge * 0.40 * size, 0, 0.07), Vector3(0.05, tall, 0.05), buzzing(accent, seed_value + edge))
		neon.box(center + Vector3(0, edge * 0.5 * tall, 0.07), Vector3(0.84 * size, 0.05, 0.05), buzzing(accent, seed_value + edge))
	var label: Label3D = world._label(stacked(word), center + Vector3(0, 0, 0.09), 40, accent.lerp(Color.WHITE, 0.55))
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.pixel_size = 0.0145 * size
	label.outline_size = 0
	label.visibility_range_end = 46.0

## One glyph per line, for a tall sign.
static func stacked(text: String) -> String:
	return "\n".join(text.split(""))

## Tall signs keep an even glyph pitch whatever font the labels are given.
func fit_stacked_labels() -> void:
	for label in _stacked:
		var font := label.font if label.font != null else ThemeDB.fallback_font
		label.line_spacing = TALL_LINE / label.pixel_size - _line_height(font, label.text, label.font_size)


## Height of one line as Label3D sets it: from its own characters. A font's figure for
## itself is taller than characters borrowed from a fallback font, by an amount that
## depends on the machine. Line breaks would count as characters of the font itself.
static func _line_height(font: Font, text: String, font_size: int) -> float:
	var page := TextParagraph.new()
	page.add_string(text.replace("\n", ""), font, font_size)
	return page.get_line_size(0).y


## Strokes that read as a lit character from afar, inside a square of `size`.
func glyph(center: Vector3, size: float, color: Color, seed_value: float, basis := Basis.IDENTITY) -> void:
	var lit := buzzing(color, seed_value)
	var bar := size * 0.15
	for stroke in range(3 + int(scatter(seed_value + 5.0) * 2.0)):
		var pick := seed_value + float(stroke) * 3.3
		var length := size * (0.45 + 0.55 * scatter(pick + 1.0))
		var across := (scatter(pick + 2.0) - 0.5) * size * 0.8
		var along := (scatter(pick + 3.0) - 0.5) * (size - length)
		if scatter(pick) > 0.45:
			neon.box(center + basis * Vector3(along, across, 0), Vector3(length, bar, 0.04), lit, basis)
		else:
			neon.box(center + basis * Vector3(across, along, 0), Vector3(bar, length, 0.04), lit, basis)

## Stall facing local +Z: a push cart that has not rolled in years. A plank or
## steel body, a counter and a tarp on two crooked poles. `top` picks the wares.
func cart(frame: Transform3D, stripe: Color, top: String, variation := 0, roofed := true) -> void:
	var detail := kit.detail
	var bodies: Array[Material] = [siding(Color("#9a8c9e")), wood(Color("#a09086")), metal(Color("#8a96a8"))]
	kit.surface(bodies[variation % 3]).add(frame * Vector3(0, 0.62, 0), Vector3(1.7, 0.56, 0.84), frame.basis)
	kit.surface(metal(Color("#8a8792"))).add(frame * Vector3(0, 0.93, 0.02), Vector3(1.86, 0.07, 0.98), frame.basis)
	detail.frame = frame
	detail.box(Vector3(0, 0.36, 0), Vector3(1.76, 0.06, 0.9), DARK_WOOD)
	var wheel_turn := Basis(Vector3.RIGHT, PI * 0.5)
	for side: float in [-1.0, 1.0]:
		detail.tube(Vector3(-0.45, 0.3, side * 0.48), 0.3, 0.3, 0.07, NIGHT, 10, wheel_turn)
		detail.tube(Vector3(-0.45, 0.3, side * 0.5), 0.1, 0.1, 0.09, STEEL, 6, wheel_turn)
		detail.box(Vector3(0.7, 0.17, side * 0.34), Vector3(0.07, 0.34, 0.07), DARK_WOOD)
	# A tube under the counter's edge throws the stall's only light on its wares.
	neon.frame = frame
	neon.box(Vector3(0, 0.86, 0.5), Vector3(1.5, 0.035, 0.035), buzzing(NEON_COLORS[variation % NEON_COLORS.size()], frame.origin.x + frame.origin.z))
	neon.frame = Transform3D.IDENTITY
	if roofed:
		for x: float in [-0.88, 0.88]:
			detail.box(Vector3(x, 1.56, -0.4), Vector3(0.06, 1.2, 0.06), IRON)
			detail.box(Vector3(x, 1.44, 0.42), Vector3(0.06, 0.97, 0.06), IRON, Basis(Vector3.BACK, x * 0.05))
		detail.frame = Transform3D.IDENTITY
		tarp(frame * Vector3(0, 2.16, 0.22), Vector2(2.3, 1.7), stripe, 0.24, frame.basis.get_euler().y)
		detail.frame = frame
	_cart_top(top, variation)
	detail.frame = Transform3D.IDENTITY
	if roofed:
		lantern(frame * Vector3(-0.55, 1.98, 0.62), LANTERN_COLORS[variation % LANTERN_COLORS.size()], 0.8)
	# The loading-lane cart stands in the walkway between two streets, where
	# visitors have always been able to pass.
	if top != "cargo":
		kit.blocker(frame * Vector3(0, 0.95, 0), Vector3(1.8, 1.9, 0.9), frame.basis.get_euler().y, "stall")

## Wares on a cart counter (its top is 0.965 m up); `kit.detail.frame` is the cart.
func _cart_top(top: String, variation: int) -> void:
	var detail := kit.detail
	var frame := detail.frame
	neon.frame = frame
	match top:
		"pot":
			detail.tube(Vector3(-0.42, 1.15, 0), 0.27, 0.31, 0.36, STEEL, 10)
			detail.tube(Vector3(-0.42, 1.32, 0), 0.26, 0.26, 0.03, Color("#86735b"), 10)
			detail.box(Vector3(-0.2, 1.42, 0.05), Vector3(0.05, 0.3, 0.05), BRASS, Basis(Vector3.BACK, -0.5))
			for bowl in range(3):
				bowl(Vector3(0.22 + 0.27 * float(bowl), 0.965, 0.1 - 0.12 * float(bowl % 2)), [Color("#837d74"), Color("#5c6f67"), Color("#7c5e55")][bowl])
		"steamer":
			for stack in range(2):
				for tier in range(4 - stack * 2):
					var at := Vector3(-0.42 + 0.72 * float(stack), 1.04 + 0.15 * float(tier), 0.02)
					detail.tube(at, 0.3, 0.3, 0.13, BAMBOO if tier % 2 == 0 else BAMBOO.darkened(0.12), 10)
					detail.tube(at + Vector3(0, 0.075, 0), 0.31, 0.31, 0.03, Color("#4d4137"), 10)
			detail.tube(Vector3(0.3, 1.38, 0.02), 0.3, 0.08, 0.1, BAMBOO.lightened(0.1), 10)
			bowl(Vector3(0.75, 0.965, -0.2), PALE)
		"grill", "spit":
			detail.box(Vector3(-0.15, 1.04, 0), Vector3(1.2, 0.16, 0.6), IRON)
			for coal in range(6):
				neon.box(Vector3(-0.65 + 0.2 * float(coal), 1.125, 0.02 * float(coal % 2)), Vector3(0.15, 0.03, 0.44), buzzing(EMBER if coal % 2 == 0 else BULB.darkened(0.1), float(coal) + frame.origin.z))
			if top == "grill":
				for skewer in range(5):
					detail.box(Vector3(-0.6 + 0.22 * float(skewer), 1.17, 0.04), Vector3(0.035, 0.03, 0.8), BAMBOO)
					detail.box(Vector3(-0.6 + 0.22 * float(skewer), 1.19, -0.02), Vector3(0.08, 0.05, 0.36), Color("#684b43") if skewer % 2 == 0 else Color("#7c6751"))
			else:
				for side: float in [-1.0, 1.0]:
					detail.box(Vector3(-0.15 + side * 0.56, 1.34, 0), Vector3(0.06, 0.46, 0.06), IRON)
			detail.tube(Vector3(0.72, 1.03, 0.2), 0.1, 0.08, 0.14, Color("#553a3a"), 8)
			detail.tube(Vector3(0.72, 1.03, -0.15), 0.1, 0.08, 0.14, Color("#31413c"), 8)
		"griddle":
			detail.tube(Vector3(-0.3, 1.01, 0.02), 0.4, 0.36, 0.09, IRON, 12)
			detail.tube(Vector3(-0.3, 1.065, 0.02), 0.29, 0.29, 0.025, Color("#8c7b61"), 12)
			neon.tube(Vector3(-0.3, 0.955, 0.02), 0.42, 0.42, 0.02, buzzing(EMBER, frame.origin.x), 12)
			for jar in range(3):
				detail.tube(Vector3(0.36 + 0.24 * float(jar), 1.06, -0.2 + 0.2 * float(jar % 2)), 0.09, 0.09, 0.2, [CYAN, PALE, MAGENTA][jar].darkened(0.25), 8)
			detail.box(Vector3(0.2, 1.1, 0.25), Vector3(0.44, 0.03, 0.05), BRASS, Basis(Vector3.UP, 0.5))
		"jars":
			for jar in range(5):
				var at := Vector3(-0.62 + 0.31 * float(jar), 1.07, -0.08 + 0.12 * float(jar % 2))
				detail.tube(at, 0.11, 0.09, 0.22, [Color("#465853"), Color("#706151"), Color("#5d5368"), Color("#705451"), Color("#4e5a68")][jar], 8)
				detail.tube(at + Vector3(0, 0.13, 0), 0.08, 0.1, 0.05, PALE.darkened(0.2), 8)
			neon.box(Vector3(0, 1.0, 0.36), Vector3(0.08, 0.06, 0.08), buzzing(EMBER, frame.origin.x))
		"parcels":
			for parcel in range(4):
				var column := float(parcel % 3)
				detail.box(Vector3(-0.5 + 0.48 * column, 1.12 + 0.3 * float(parcel / 3), 0.02), Vector3(0.4, 0.3, 0.5), [Color("#7d6c5d"), Color("#4d6863"), Color("#7c5f5e")][parcel % 3])
				detail.box(Vector3(-0.5 + 0.48 * column, 1.275 + 0.3 * float(parcel / 3), 0.02), Vector3(0.42, 0.03, 0.12), PALE.darkened(0.15))
		"wok":
			detail.tube(Vector3(-0.3, 1.08, 0), 0.2, 0.42, 0.2, IRON, 12)
			detail.tube(Vector3(-0.3, 1.165, 0), 0.34, 0.34, 0.02, Color("#857356"), 12)
			neon.tube(Vector3(-0.3, 0.99, 0), 0.26, 0.2, 0.05, buzzing(EMBER, frame.origin.z), 8)
			detail.box(Vector3(0.1, 1.2, 0.1), Vector3(0.5, 0.04, 0.05), BRASS, Basis(Vector3.UP, -0.4))
			for plate in range(2):
				detail.tube(Vector3(0.5 + 0.3 * float(plate), 1.0, 0.12), 0.1, 0.14, 0.05, PALE, 8)
		"urn":
			detail.tube(Vector3(-0.5, 1.22, 0), 0.24, 0.26, 0.5, BRASS, 10)
			detail.tube(Vector3(-0.5, 1.53, 0), 0.25, 0.05, 0.14, BRASS.darkened(0.2), 10)
			for bottle in range(5):
				var at := Vector3(-0.05 + 0.2 * float(bottle), 1.1, -0.12)
				detail.tube(at, 0.06, 0.06, 0.26, [Color("#566b5f"), Color("#7c6351"), Color("#635870")][bottle % 3], 6)
				detail.tube(at + Vector3(0, 0.17, 0), 0.05, 0.025, 0.1, PALE.darkened(0.3), 6)
			for cup in range(3):
				detail.tube(Vector3(0.1 + 0.25 * float(cup), 1.02, 0.25), 0.055, 0.07, 0.11, PALE, 6)
		"sugar":
			detail.box(Vector3(-0.2, 0.98, 0.05), Vector3(1.1, 0.03, 0.6), BRASS)
			for stick in range(4):
				detail.box(Vector3(-0.6 + 0.3 * float(stick), 1.2, -0.28), Vector3(0.025, 0.46, 0.025), BAMBOO)
				neon.tube(Vector3(-0.6 + 0.3 * float(stick), 1.46, -0.28), 0.1, 0.1, 0.03, BULB, 6, Basis(Vector3.RIGHT, PI * 0.5))
			detail.tube(Vector3(0.66, 1.05, 0.05), 0.13, 0.11, 0.16, BRASS.darkened(0.25), 8)
		"coins":
			detail.box(Vector3(0, 0.975, 0), Vector3(1.6, 0.03, 0.8), Color("#333c3f"))
			for dish in range(3):
				detail.tube(Vector3(-0.5 + 0.5 * float(dish), 1.01, -0.18), 0.15, 0.13, 0.05, BRASS, 8)
				detail.tube(Vector3(-0.5 + 0.5 * float(dish), 1.04, -0.18), 0.1, 0.1, 0.012, NIGHT, 8)
			for rail: float in [-1.0, 1.0]:
				neon.box(Vector3(rail * 0.36, 1.03, 0.22), Vector3(0.5, 0.06, 0.05), CYAN if rail < 0.0 else MAGENTA, Basis(Vector3.UP, rail * -0.5))
		"cargo":
			for crate in range(4):
				var layer := float(crate / 2)
				detail.box(Vector3(-0.42 + 0.84 * float(crate % 2) * (1.0 - 0.5 * layer), 1.2 + 0.46 * layer, 0.04 * float(crate)), Vector3(0.74 - 0.1 * layer, 0.44, 0.7), [Color("#66594d"), Color("#4d5358"), Color("#574b46"), Color("#4d6863")][crate], Basis(Vector3.UP, 0.08 * float(crate)))
				detail.box(Vector3(-0.42 + 0.84 * float(crate % 2) * (1.0 - 0.5 * layer), 1.2 + 0.46 * layer, 0.04 * float(crate)), Vector3(0.78 - 0.1 * layer, 0.06, 0.74), DARK_WOOD, Basis(Vector3.UP, 0.08 * float(crate)))
		"nest":
			for shell in range(4):
				detail.box(Vector3(-0.35, 1.06 + 0.17 * float(shell), 0), Vector3(0.9 - 0.16 * float(shell), 0.16, 0.7 - 0.12 * float(shell)), [Color("#605249"), Color("#414e4c"), Color("#72635a"), Color("#5d5368")][shell])
			detail.tube(Vector3(0.52, 1.1, 0.02), 0.2, 0.26, 0.26, Color("#78685d"), 10)
			detail.tube(Vector3(0.52, 1.28, 0.02), 0.17, 0.22, 0.12, STEEL, 10)
			detail.tube(Vector3(-0.2, 1.8, 0.2), 0.09, 0.09, 1.5, Color("#7c5552"), 8, Basis(Vector3.BACK, PI * 0.5))
	neon.frame = Transform3D.IDENTITY

func bowl(at: Vector3, glaze: Color) -> void:
	kit.detail.tube(at + Vector3(0, 0.05, 0), 0.1, 0.16, 0.1, glaze, 8)
	kit.detail.tube(at + Vector3(0, 0.1, 0), 0.13, 0.13, 0.012, Color("#86735b"), 8)

## Plastic stool, the kind every stall keeps a stack of.
func stool(at: Vector3, color: Color) -> void:
	kit.detail.tube(at + Vector3(0, 0.2, 0), 0.2, 0.15, 0.4, color.darkened(0.2), 6)
	kit.detail.tube(at + Vector3(0, 0.42, 0), 0.19, 0.19, 0.05, color, 6)

## Folding table with bowls, ringed by stools.
func dining_set(at: Vector3, yaw: float, variation: int) -> void:
	var detail := kit.detail
	detail.frame = Transform3D(Basis(Vector3.UP, yaw), at)
	kit.surface(metal(Color("#7a7d84"))).add(detail.frame * Vector3(0, 0.58, 0), Vector3(1.1, 0.05, 0.7), detail.frame.basis)
	for x: float in [-0.46, 0.46]:
		for z: float in [-0.28, 0.28]:
			detail.box(Vector3(x, 0.29, z), Vector3(0.04, 0.58, 0.04), IRON)
	bowl(Vector3(-0.25, 0.605, 0.08), PALE)
	bowl(Vector3(0.28, 0.605, -0.1), Color("#5c6f67"))
	detail.tube(Vector3(0.02, 0.67, 0.2), 0.05, 0.05, 0.13, Color("#7c544c"), 6)
	var seats: Array[Color] = [Color("#805854"), Color("#506677"), Color("#805854"), Color("#8a7a59")]
	for seat in range(3 + variation % 2):
		var around := Vector3([-0.4, 0.4, -0.35, 0.45][seat], 0, [0.62, 0.6, -0.62, -0.58][seat])
		detail.tube(around + Vector3(0, 0.2, 0), 0.2, 0.15, 0.4, seats[(seat + variation) % 4].darkened(0.2), 6)
		detail.tube(around + Vector3(0, 0.42, 0), 0.19, 0.19, 0.05, seats[(seat + variation) % 4], 6)
	detail.frame = Transform3D.IDENTITY

## Stacked crates with a sack or a gas bottle beside them.
func crates(at: Vector3, yaw: float, variation: int) -> void:
	var detail := kit.detail
	detail.frame = Transform3D(Basis(Vector3.UP, yaw), at)
	var woods: Array[Color] = [Color("#574b46"), Color("#4d5358"), Color("#66594d")]
	for crate in range(2 + variation % 2):
		var corner := Vector3(-0.28 + 0.58 * float(crate % 2), 0.24 + 0.48 * float(crate >> 1), 0.06 * float(crate))
		var turn := Basis(Vector3.UP, 0.18 * float(crate))
		detail.box(corner, Vector3(0.5, 0.46, 0.5), woods[(crate + variation) % 3], turn)
		detail.box(corner + Vector3(0, 0.24, 0), Vector3(0.54, 0.04, 0.54), DARK_WOOD, turn)
		detail.box(corner, Vector3(0.53, 0.06, 0.53), DARK_WOOD, turn)
	if variation % 2 == 0:
		detail.tube(Vector3(0.1, 0.3, 0.62), 0.17, 0.17, 0.6, Color("#4f5c68"), 8)
		detail.tube(Vector3(0.1, 0.65, 0.62), 0.12, 0.07, 0.1, STEEL, 8)
	else:
		detail.tube(Vector3(0.0, 0.2, 0.6), 0.26, 0.2, 0.4, Color("#726b62"), 7)
	detail.frame = Transform3D.IDENTITY

## Rubbish the night leaves: tied bags, a bucket, a wet box. `size` scales the heap.
func refuse(at: Vector3, size: float, variation: int) -> void:
	var detail := kit.detail
	for bag in 3 + variation % 2:
		var out := Basis(Vector3.UP, bag * 2.1 + variation) * Vector3(0.24, 0, 0) * size
		detail.ball(at + out + Vector3(0, 0.17 * size, 0), 0.25 * size, Color("#15141d").lightened(0.05 * (bag % 2)), Color("#1f1d2a"), 7, 4, 0.85)
		detail.tube(at + out + Vector3(0.02, 0.41 * size, 0), 0.05 * size, 0.02 * size, 0.1 * size, Color("#2a2835"), 5)
	detail.tube(at + Vector3(0.42, 0.16, 0.12) * size, 0.13 * size, 0.17 * size, 0.32 * size, [RUST, STEEL.darkened(0.3), PLUM.lightened(0.1)][variation % 3], 8)

## Parked scooter; local +X is forward.
func scooter(at: Vector3, yaw: float, paint: Color) -> void:
	var detail := kit.detail
	detail.frame = Transform3D(Basis(Vector3.UP, yaw), at)
	var wheel_turn := Basis(Vector3.RIGHT, PI * 0.5)
	for wheel: float in [-0.55, 0.55]:
		detail.tube(Vector3(wheel, 0.2, 0), 0.2, 0.2, 0.1, NIGHT, 8, wheel_turn)
	detail.box(Vector3(-0.2, 0.42, 0), Vector3(0.8, 0.26, 0.3), paint)
	detail.box(Vector3(-0.3, 0.6, 0), Vector3(0.62, 0.1, 0.28), NIGHT)
	detail.box(Vector3(0.42, 0.62, 0), Vector3(0.1, 0.72, 0.34), paint.lightened(0.1), Basis(Vector3.BACK, -0.25))
	detail.box(Vector3(0.52, 1.0, 0), Vector3(0.06, 0.06, 0.6), IRON)
	detail.box(Vector3(-0.66, 0.68, 0), Vector3(0.3, 0.26, 0.3), Color("#313c41"))
	neon.box(detail.frame * Vector3(0.6, 0.86, 0), Vector3(0.05, 0.12, 0.14), PALE, detail.frame.basis)
	neon.box(detail.frame * Vector3(-0.83, 0.5, 0), Vector3(0.04, 0.07, 0.16), ROSE, detail.frame.basis)
	detail.frame = Transform3D.IDENTITY

## Cast-iron drain grate set into the paving.
func grate(at: Vector3, along_x: bool) -> void:
	var turn := Basis.IDENTITY if along_x else Basis(Vector3.UP, PI * 0.5)
	kit.detail.box(at, Vector3(1.0, 0.012, 0.42), Color("#0f0f13"), turn)
	for bar in range(6):
		kit.detail.box(at + turn * Vector3(-0.42 + 0.168 * float(bar), 0.006, 0), Vector3(0.05, 0.02, 0.42), IRON.lightened(0.12), turn)
	for edge: float in [-1.0, 1.0]:
		kit.detail.box(at + turn * Vector3(0, 0.006, edge * 0.21), Vector3(1.04, 0.022, 0.05), IRON.lightened(0.12), turn)

## Wire sagging between two points.
func wire(from: Vector3, to: Vector3, sag: float, color := Color("#101013"), thickness := 0.035) -> void:
	const SPANS := 6
	var previous := from
	for index in range(1, SPANS + 1):
		var along := float(index) / float(SPANS)
		var point := from.lerp(to, along) - Vector3(0, sag * 4.0 * along * (1.0 - along), 0)
		kit.detail.ribbon(previous, point, thickness * 1.2, color)
		previous = point

## A strand of stolen current: two cables and a bare bulb every metre and a half.
func bulb_string(from: Vector3, to: Vector3, sag := 0.4, colors: Array[Color] = [PALE, MAGENTA, BULB]) -> void:
	wire(from, to, sag, Color("#121119"), 0.03)
	wire(from + Vector3(0, 0.1, 0), to + Vector3(0, -0.06, 0), sag * 1.3, Color("#121119"), 0.022)
	var count := maxi(2, int(from.distance_to(to) / 1.5))
	for index in range(count):
		var along := (float(index) + 0.35 + 0.3 * scatter(from.x + index)) / float(count)
		var point := from.lerp(to, along) - Vector3(0, sag * 4.0 * along * (1.0 - along) + 0.1, 0)
		kit.detail.box(point + Vector3(0, 0.07, 0), Vector3(0.05, 0.08, 0.05), INK)
		neon.box(point, Vector3(0.08, 0.11, 0.08), buzzing(colors[index % colors.size()], point.x * 5.1 + point.z))

## Timber utility pole with a crossarm, insulators and a drum transformer.
func utility_pole(ground: Vector3, height := 6.2, transformer := true) -> Vector3:
	var detail := kit.detail
	kit.piles().add(ground + Vector3(0, height * 0.5, 0), Vector3(0.22, height, 0.22))
	detail.box(ground + Vector3(0, height - 0.5, 0), Vector3(1.5, 0.09, 0.09), DARK_WOOD.darkened(0.2))
	detail.box(ground + Vector3(0, height - 1.1, 0), Vector3(1.0, 0.08, 0.08), DARK_WOOD.darkened(0.2))
	for insulator: float in [-0.65, 0.0, 0.65]:
		detail.tube(ground + Vector3(insulator, height - 0.4, 0), 0.05, 0.05, 0.12, Color("#818486"), 6)
	if transformer:
		detail.tube(ground + Vector3(0.32, height - 1.8, 0), 0.24, 0.24, 0.7, Color("#404349"), 8)
		detail.tube(ground + Vector3(0.32, height - 1.42, 0), 0.26, 0.26, 0.06, Color("#2d2f35"), 8)
	return ground + Vector3(0, height - 0.4, 0)

## A block of illegal rooms filling `rect` (x, z). `front` is the street side: "S",
## "E" or "W". Every roof is flat and carries tanks, coolers and aerials.
func shophouse(rect: Rect2, ground_y: float, height: float, front: String, style: int, dressed := true) -> void:
	var detail := kit.detail
	var center := rect.get_center()
	var seed_value := center.x * 1.7 + center.y * 2.9
	var walls: Array[Material] = [masonry(Color("#9a95ac")), mosaic(Color("#8d9ab2")), brick(Color("#9a8494")), siding(Color("#7f8fa4")), masonry(Color("#8a8390"))]
	kit.surface(walls[style % walls.size()]).add(Vector3(center.x, ground_y + height * 0.5, center.y), Vector3(rect.size.x, height, rect.size.y))
	detail.box(Vector3(center.x, ground_y + 0.15, center.y), Vector3(rect.size.x + 0.14, 0.3, rect.size.y + 0.14), INK)
	# A room added on the roof, in whatever sheet was at hand.
	var top := ground_y + height
	var annex := Vector3(rect.size.x * (0.42 + 0.2 * scatter(seed_value + 2.0)), 1.7 + 0.6 * scatter(seed_value), minf(rect.size.y * 0.7, 3.0))
	var annex_at := Vector3(center.x + (scatter(seed_value + 4.0) - 0.5) * (rect.size.x - annex.x), top, rect.position.y + annex.z * 0.5 + 0.1)
	kit.surface(siding(Color("#a07884") if style % 2 == 0 else Color("#7c949e"))).add(annex_at + Vector3(0, annex.y * 0.5, 0), annex)
	kit.surface(siding(Color("#3f3a44"))).add(annex_at + Vector3(0, annex.y + 0.08, 0.1), Vector3(annex.x + 0.4, 0.09, annex.z + 0.5), Basis(Vector3.RIGHT, 0.09))
	_window(annex_at + Vector3(annex.x * 0.2, annex.y * 0.5, annex.z * 0.5 + 0.02), seed_value + 9.0)
	_flat_roof(rect, top, seed_value)
	# Lit windows on the wall the camera faces.
	var south := Vector3(center.x, ground_y, rect.end.y)
	var floors := maxi(1, int((height - 0.5) / 1.9))
	var columns := maxi(1, int(rect.size.x / 1.35))
	for floor_index in range(1 if front == "S" else 0, floors):
		for column in range(columns):
			var at := south + Vector3((float(column) + 0.5) / float(columns) * rect.size.x - rect.size.x * 0.5, 1.35 + 1.9 * float(floor_index), 0.02)
			_window(at, seed_value + float(floor_index) * 7.0 + float(column) * 3.0)
		detail.box(south + Vector3(0, 0.42 + 1.9 * float(floor_index), 0.05), Vector3(rect.size.x + 0.06, 0.09, 0.12), INK.lightened(0.08))
	# Drain pipes and cable trunks run down the corner.
	for run in 3:
		detail.tube(south + Vector3(rect.size.x * 0.5 - 0.16 - run * 0.15, height * 0.5, 0.09), 0.055, 0.055, height, [RUST, IRON, STEEL.darkened(0.35)][run], 6)
	match front:
		"S": _shop_front(south, rect.size.x, seed_value, style, dressed)
		"E": _street_side(Vector3(rect.end.x, ground_y, center.y), rect.size.y, 1.0, seed_value, height)
		"W": _street_side(Vector3(rect.position.x, ground_y, center.y), rect.size.y, -1.0, seed_value, height)

## One small mismatched window: most are dark, some have someone standing in them.
func _window(at: Vector3, seed_value: float) -> void:
	var detail := kit.detail
	var mood := scatter(seed_value)
	var size := Vector2(0.62 + 0.24 * scatter(seed_value + 1.0), 0.72 + 0.26 * scatter(seed_value + 2.0))
	detail.plate(at + Vector3(0, 0, 0.025), size + Vector2(0.12, 0.12), INK)
	var pane := at + Vector3(0, 0, 0.045)
	if mood < 0.46:
		detail.plate(pane, size, Color("#11141f"))
	elif mood < 0.62:
		neon.plate(pane, size, buzzing((MAGENTA if mood < 0.57 else CYAN).darkened(0.55), seed_value))
	else:
		kit.glow.plate(pane, size, [Color("#5e4644"), Color("#6a5250"), Color("#544654")][int(mood * 30.0) % 3])
	if mood > 0.5 and scatter(seed_value + 6.0) > 0.45:
		# Head and shoulders, not quite in the middle.
		var stand := pane + Vector3((scatter(seed_value + 7.0) - 0.5) * size.x * 0.4, -size.y * 0.5, 0.02)
		detail.plate(stand + Vector3(0, size.y * 0.22, 0), Vector2(size.x * 0.46, size.y * 0.44), NIGHT)
		for spin: float in [0.0, PI / 6.0, PI / 3.0]: detail.plate(stand + Vector3(0, size.y * 0.56, 0.004), Vector2.ONE * size.x * 0.25, NIGHT, Basis(Vector3.BACK, spin))
	if scatter(seed_value + 3.0) > 0.55:
		for bar in 4: detail.plate(at + Vector3((bar - 1.5) * size.x * 0.27, 0, 0.10), Vector2(0.03, size.y + 0.08), IRON)
	if scatter(seed_value + 5.0) > 0.62:
		cold.vent(at + Vector3(size.x * 0.1, -size.y * 0.5 - 0.30, 0.02), 0.0, 0.56, STEEL.darkened(0.15))

## Shop front under a tarp: a shutter half down over a lit room, wares in silhouette
## and a line of dying neon. `at` is the foot of the wall's middle; it faces +Z.
func _shop_front(at: Vector3, width: float, seed_value: float, style: int, dressed: bool) -> void:
	var detail := kit.detail
	var opening := width - 1.3
	detail.box(at + Vector3(0, 1.15, 0.02), Vector3(opening, 2.1, 0.05), NIGHT)
	kit.glow.box(at + Vector3(0, 0.75, 0.04), Vector3(opening - 0.3, 1.1, 0.04), Color("#6e4a58"))
	for ware in range(int(opening / 0.42)):
		var tall := 0.3 + 0.75 * scatter(seed_value + ware)
		detail.plate(at + Vector3(-opening * 0.5 + 0.35 + 0.42 * float(ware), 0.2 + tall * 0.5, 0.085), Vector2(0.30, tall), INK)
	kit.surface(siding(Color("#878da2"))).add(at + Vector3(0, 1.78, 0.08), Vector3(opening, 0.95, 0.08))
	detail.box(at + Vector3(0, 1.30, 0.12), Vector3(opening, 0.07, 0.08), RUST)
	neon.box(at + Vector3(0, 1.24, 0.10), Vector3(opening - 0.2, 0.03, 0.03), buzzing(MAGENTA, seed_value))
	if not dressed:
		detail.box(at + Vector3(0, 2.42, 0.08), Vector3(width + 0.1, 0.12, 0.2), INK)
		return
	tarp(at + Vector3(0, 2.62, 0.62), Vector2(width - 0.5, 1.35), TARPS[style % TARPS.size()], 0.30)
	var board := at + Vector3(0, 3.22, 0.1)
	var accent := NEON_COLORS[int(seed_value * 3.0 + 40.0) % NEON_COLORS.size()]
	detail.box(board, Vector3(width - 1.2, 0.6, 0.1), NIGHT)
	for edge: float in [-1.0, 1.0]:
		neon.box(board + Vector3(0, edge * 0.32, 0.04), Vector3(width - 1.1, 0.05, 0.06), buzzing(accent, seed_value + edge))
	var letters := maxi(2, int((width - 1.8) / 0.62))
	for letter in range(letters):
		if letter == 2: continue
		glyph(board + Vector3((float(letter) - float(letters - 1) * 0.5) * 0.62, 0, 0.06), 0.36, accent, seed_value + float(letter) * 1.7)
	cold.reflection(at + Vector3(0, 0.02, 0.5), 3.0, accent, width * 0.6, 0.34)
	trade_sign(at + Vector3(width * 0.5 - 0.4, 4.5, 0.55), 0.0, 0.9)

## Tarp and a column of trade signs hung over the street; `at` is the foot of the
## street wall's middle and `outward` its direction along X.
func _street_side(at: Vector3, length: float, outward: float, seed_value: float, height: float) -> void:
	tarp(at + Vector3(outward * 0.66, 2.62, 0), Vector2(length - 0.7, 1.35), TARPS[int(absf(seed_value)) % TARPS.size()], 0.26, outward * PI * 0.5)
	kit.glow.box(at + Vector3(outward * 0.03, 0.9, 0), Vector3(0.05, 1.2, length - 1.6), Color("#6e4a58"))
	for bar in int(length / 0.5): kit.detail.box(at + Vector3(outward * 0.06, 0.9, -length * 0.5 + 0.9 + bar * 0.42), Vector3(0.05, 1.3, 0.18 + 0.12 * (bar % 2)), INK)
	kit.surface(siding(Color("#878da2"))).add(at + Vector3(outward * 0.06, 1.85, 0), Vector3(0.08, 0.8, length - 1.4))
	# The signs hang square to the wall, so the camera reads them face on.
	var hung := maxi(1, int((height - 2.9) / 1.75))
	for index in hung:
		trade_sign(at + Vector3(outward * (0.72 + 0.12 * (index % 2)), 3.7 + index * 1.78, length * 0.5 - 0.35 - 1.1 * (index % 2)), -outward, 1.0)
	if length > 4.0: trade_sign(at + Vector3(outward * 0.72, 3.9, -length * 0.5 + 1.2), -outward, 0.9)
	cold.reflection(Vector3(at.x + outward * 0.72, 0.21, at.z + length * 0.5 - 0.3), 3.4, NEON_COLORS[int(absf(seed_value)) % NEON_COLORS.size()], 1.1, 0.5)
	cold.vent(at + Vector3(outward * 0.02, 3.1, -length * 0.22), outward * PI * 0.5, 0.8, STEEL.darkened(0.2))
	cold.drip(at + Vector3(outward * 0.35, 2.8, -length * 0.22), 2.4)
	cold.pipe([at + Vector3(outward * 0.12, 0.3, -length * 0.45), at + Vector3(outward * 0.12, height - 0.4, -length * 0.45)] as Array[Vector3], 0.08, RUST)

## Wet roof with a tank on legs, two coolers, an aerial and a railing half gone.
func _flat_roof(rect: Rect2, top: float, seed_value: float) -> void:
	var detail := kit.detail
	var center := rect.get_center()
	kit.surface(masonry(Color("#6e6b7c"))).add(Vector3(center.x, top + 0.04, center.y), Vector3(rect.size.x - 0.3, 0.08, rect.size.y - 0.3))
	for side: float in [-1.0, 1.0]:
		detail.box(Vector3(center.x, top + 0.14, center.y + side * (rect.size.y * 0.5 - 0.08)), Vector3(rect.size.x + 0.1, 0.32, 0.18), INK.lightened(0.10))
		detail.box(Vector3(center.x + side * (rect.size.x * 0.5 - 0.08), top + 0.14, center.y), Vector3(0.18, 0.32, rect.size.y + 0.1), INK.lightened(0.10))
	if rect.size.y > 2.0:
		var tank := Vector3(center.x + (scatter(seed_value) - 0.5) * (rect.size.x - 2.4), top, rect.end.y - 1.0)
		for leg_x: float in [-0.4, 0.4]:
			for leg_z: float in [-0.4, 0.4]: detail.box(tank + Vector3(leg_x, 0.35, leg_z), Vector3(0.07, 0.7, 0.07), IRON)
		kit.rounds(metal(Color("#7d8290"))).add(tank + Vector3(0, 1.25, 0), Vector3(1.24, 1.1, 1.24))
		detail.tube(tank + Vector3(0, 1.88, 0), 0.64, 0.10, 0.16, STEEL.darkened(0.25), 10)
		for band: float in [0.95, 1.55]: detail.tube(tank + Vector3(0, band, 0), 0.64, 0.64, 0.05, RUST, 10)
		for cooler in 2: cold.vent(Vector3(center.x - rect.size.x * (0.30 - 0.2 * cooler), top + 0.42, rect.end.y - 0.75), 0.15 * cooler, 0.9 - 0.2 * cooler, STEEL.darkened(0.1))
	for mast in 2:
		var foot := Vector3(center.x + rect.size.x * (0.34 - 0.7 * mast), top, center.y + rect.size.y * 0.2)
		var tall := 1.6 + 1.2 * scatter(seed_value + mast)
		detail.box(foot + Vector3(0, tall * 0.5, 0), Vector3(0.04, tall, 0.04), IRON, Basis(Vector3.BACK, 0.06 - 0.1 * mast))
		for arm in 3: detail.box(foot + Vector3(0, tall * (0.72 + 0.1 * arm), 0), Vector3(0.8 - 0.2 * arm, 0.025, 0.025), IRON)

## Scaffold gate over the way in: two trussed legs, a crossing beam and two
## cameras. Returns the middle of its name board.
func gateway(at: Vector3, span: float) -> Vector3:
	var detail := kit.detail
	for side: float in [-1.0, 1.0]:
		for leg: float in [-0.24, 0.24]:
			detail.tube(at + Vector3(side * span * 0.5 + leg, 2.3, 0), 0.06, 0.06, 4.6, IRON, 6)
		for rung in 9: detail.box(at + Vector3(side * span * 0.5, 0.4 + rung * 0.5, 0), Vector3(0.62, 0.04, 0.04), IRON, Basis(Vector3.BACK, 0.7 if rung % 2 == 0 else -0.7))
		kit.surface(masonry(CONCRETE)).add(at + Vector3(side * span * 0.5, 0.22, 0), Vector3(0.9, 0.44, 0.8))
		detail.box(at + Vector3(side * (span * 0.5 - 0.7), 4.95, 0.25), Vector3(0.2, 0.18, 0.42), STEEL, Basis(Vector3.UP, side * -0.5) * Basis(Vector3.RIGHT, 0.45))
		neon.box(at + Vector3(side * (span * 0.5 - 0.7) - side * 0.1, 4.86, 0.45), Vector3(0.05, 0.05, 0.04), ROSE)
		cold.reflection(at + Vector3(side * span * 0.42, 0.01, 0.2), 3.4, MAGENTA, 0.6, 0.45)
	for y: float in [3.4, 4.6]: detail.box(at + Vector3(0, y, 0), Vector3(span + 0.7, 0.09, 0.09), IRON)
	for brace in 8: detail.box(at + Vector3((brace - 3.5) * span / 8.0, 4.0, -0.02), Vector3(0.05, 1.3, 0.05), IRON, Basis(Vector3.BACK, 0.5 if brace % 2 == 0 else -0.5))
	var board := at + Vector3(0, 3.98, 0.2)
	detail.box(board, Vector3(span - 0.6, 0.72, 0.08), NIGHT)
	for edge: float in [-1.0, 1.0]:
		neon.box(board + Vector3(0, edge * 0.38, 0.04), Vector3(span - 0.5, 0.05, 0.06), buzzing(MAGENTA, edge))
	return board

## Knee-high steel stake with a lamp in its cage, for path edges.
func path_light(at: Vector3, tint := MAGENTA) -> void:
	var detail := kit.detail
	detail.tube(at + Vector3(0, 0.32, 0), 0.07, 0.05, 0.64, IRON, 6)
	detail.tube(at + Vector3(0, 0.05, 0), 0.18, 0.12, 0.1, CONCRETE.darkened(0.4), 6)
	neon.box(at + Vector3(0, 0.72, 0), Vector3(0.11, 0.18, 0.11), tint)
	detail.tube(at + Vector3(0, 0.86, 0), 0.14, 0.05, 0.08, IRON, 6)
	cold.reflection(at + Vector3(0, 0.01, 0), 0.8, tint, 0.36, 0.5)

## Where people leave pictures of whoever did not come back: a steel locker, rows of
## faces, candles in cut cans.
func altar(at: Vector3) -> void:
	var detail := kit.detail
	kit.surface(masonry(CONCRETE.darkened(0.1))).add(at + Vector3(0, 0.3, 0), Vector3(1.3, 0.6, 0.8))
	kit.surface(metal(Color("#565b68"))).add(at + Vector3(0, 1.25, -0.16), Vector3(1.2, 1.3, 0.4))
	for row in 3:
		for column in 5:
			var picture := at + Vector3(-0.44 + column * 0.22, 0.86 + row * 0.32, 0.06)
			var turn := Basis(Vector3.BACK, (scatter(row * 5.0 + column) - 0.5) * 0.3)
			if row == 1 and column == 3: continue
			detail.box(picture, Vector3(0.17, 0.24, 0.015), Color("#a9a3a6").darkened(0.15 * (column % 3)), turn)
			detail.box(picture + Vector3(0, -0.04, 0.012), Vector3(0.10, 0.10, 0.008), INK.lightened(0.12), turn)
			detail.ball(picture + Vector3(0, 0.045, 0.012), 0.034, INK.lightened(0.12), Color.TRANSPARENT, 6, 3)
	for candle in 5:
		var cup := at + Vector3(-0.5 + candle * 0.24, 0.6, 0.24 + 0.08 * (candle % 2))
		detail.tube(cup + Vector3(0, 0.06, 0), 0.05, 0.05, 0.12, [STEEL, RUST, ROSE.darkened(0.6)][candle % 3], 7)
		if candle != 2: neon.box(cup + Vector3(0, 0.16, 0), Vector3(0.035, 0.08, 0.035), buzzing(BULB, candle + 0.3))
	tarp(at + Vector3(0, 2.08, 0.05), Vector2(1.6, 1.1), TARPS[1], 0.2)

## A shop dummy in a company vest that touts for the pawn shop. Its face has been
## sanded off; the arm that waves is separate.
func tout(at: Vector3) -> void:
	var detail := kit.detail
	var shell := Color("#8f8790")
	detail.frame = Transform3D(Basis.IDENTITY, at)
	detail.tube(Vector3(0, 0.04, 0), 0.28, 0.24, 0.08, IRON, 10)
	for leg: float in [-0.09, 0.09]: detail.tube(Vector3(leg, 0.42, 0), 0.055, 0.085, 0.72, INK.lightened(0.06), 7)
	detail.tube(Vector3(0, 1.0, 0), 0.17, 0.22, 0.52, PLUM.lightened(0.06), 9)
	detail.box(Vector3(0, 1.02, 0.17), Vector3(0.05, 0.46, 0.05), MAGENTA.darkened(0.45))
	detail.tube(Vector3(0, 1.31, 0), 0.06, 0.05, 0.12, shell.darkened(0.2), 7)
	detail.ball(Vector3(0, 1.48, 0), 0.15, shell, Color.TRANSPARENT, 10, 6, 1.18)
	for crack in 3: detail.box(Vector3(-0.03 + 0.04 * crack, 1.50 - 0.04 * crack, 0.145), Vector3(0.014, 0.12, 0.012), INK, Basis(Vector3.BACK, 0.7 - 0.5 * crack))
	detail.box(Vector3(-0.25, 0.98, 0.03), Vector3(0.09, 0.5, 0.09), PLUM.lightened(0.06), Basis(Vector3.BACK, -0.12))
	detail.box(Vector3(0.06, 1.06, 0.215), Vector3(0.12, 0.08, 0.012), PALE.darkened(0.3))
	detail.frame = Transform3D.IDENTITY
	kit.contact(at, 0.9, 0.7)

## The arm that waves; its origin is the shoulder.
static func tout_arm_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	var shell := Color("#8f8790")
	sculpt.box(Vector3(0, 0.14, 0), Vector3(0.09, 0.32, 0.09), PLUM.lightened(0.06))
	sculpt.ball(Vector3(0, 0.31, 0), 0.05, IRON)
	sculpt.box(Vector3(0, 0.44, 0.02), Vector3(0.07, 0.26, 0.07), shell.darkened(0.1))
	sculpt.box(Vector3(0, 0.62, 0.03), Vector3(0.12, 0.12, 0.04), shell)
	for finger in 4:
		if finger != 2: sculpt.box(Vector3(-0.045 + finger * 0.03, 0.73, 0.03), Vector3(0.022, 0.12, 0.03), shell)
	return sculpt.mesh()

## Somebody in a long coat, only an outline, with or without an umbrella up.
func bystander(at: Vector3, yaw: float, tall := 1.62, umbrella := false) -> void:
	if _figure == null: _figure = _figure_mesh()
	var turn := Basis(Vector3.UP, yaw)
	kit.batch("bystanders", _figure, world._vertex_color_material("scenery-detail")).add(at, Vector3.ONE * tall / 1.62, turn, Color(1, 1, 1).darkened(0.25 * scatter(at.x + at.z)))
	if umbrella:
		var hub := at + Vector3(0.12, tall + 0.62, 0.05)
		kit.detail.box(hub + Vector3(0, -0.45, 0), Vector3(0.025, 0.9, 0.025), IRON)
		for panel in 8:
			var from := Basis(Vector3.UP, TAU * panel / 8.0) * Vector3(0.62, -0.2, 0)
			var to := Basis(Vector3.UP, TAU * (panel + 1) / 8.0) * Vector3(0.62, -0.2, 0)
			kit.detail.sheet(hub, hub + to, hub + from, PLUM.lightened(0.04 + 0.05 * (panel % 2)))

func _figure_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	var coat := Color("#1b1a26")
	for leg: float in [-0.09, 0.09]: sculpt.tube(Vector3(leg, 0.2, 0), 0.07, 0.08, 0.4, INK, 6)
	sculpt.tube(Vector3(0, 0.76, 0), 0.27, 0.19, 0.84, coat, 8)
	sculpt.tube(Vector3(0, 1.24, 0), 0.20, 0.13, 0.16, coat.lightened(0.05), 8)
	sculpt.ball(Vector3(0, 1.43, 0), 0.15, coat.lightened(0.09), Color.TRANSPARENT, 9, 5, 1.12)
	sculpt.box(Vector3(0, 1.41, 0.13), Vector3(0.17, 0.15, 0.03), Color("#07070c"))
	for arm: float in [-1.0, 1.0]: sculpt.box(Vector3(arm * 0.23, 0.92, 0.04), Vector3(0.1, 0.52, 0.12), coat.darkened(0.1), Basis(Vector3.BACK, arm * 0.14))
	sculpt.box(Vector3(0, 0.92, -0.2), Vector3(0.3, 0.42, 0.16), Color("#232230"))
	return sculpt.mesh()

## The odds board that closes the north end: a scaffold two storeys tall, a dead
## screen between floodlights, and what the house pays tonight. Its label lists
## are returned so the night can move them.
func odds_board(at: Vector3) -> Dictionary:
	var detail := kit.detail
	const WIDE := 9.4
	for x: float in [-4.9, -2.0, 2.0, 4.9]:
		for depth: float in [0.0, -0.8]: detail.tube(at + Vector3(x, 4.6, depth), 0.08, 0.08, 9.2, IRON, 6)
		for step in 9: detail.box(at + Vector3(x, 0.6 + step, -0.4), Vector3(0.05, 1.25, 0.05), IRON, Basis(Vector3.RIGHT, 0.65 if step % 2 == 0 else -0.65))
	for y: float in [3.0, 6.0, 9.1]:
		for depth: float in [0.0, -0.8]: detail.box(at + Vector3(0, y, depth), Vector3(10.4, 0.09, 0.09), IRON)
		kit.surface(cold.material("grate")).add(at + Vector3(0, y + 0.06, -0.4), Vector3(10.2, 0.05, 0.8), Basis.IDENTITY, STEEL)
	var face := at + Vector3(0, 6.2, 0.18)
	kit.surface(metal(Color("#3d404c"))).add(face + Vector3(0, 0, -0.1), Vector3(WIDE, 4.5, 0.16))
	cold.screen(face + Vector3(0, 0, 0.02), Vector2(WIDE - 0.5, 4.1), Color("#5a1238"), 0.0, 0.35)
	for edge: float in [-1.0, 1.0]:
		neon.box(face + Vector3(0, edge * 2.3, 0.08), Vector3(WIDE + 0.1, 0.09, 0.08), buzzing(MAGENTA, 11.0 + edge))
		neon.box(face + Vector3(edge * (WIDE * 0.5 + 0.02), 0, 0.08), Vector3(0.09, 4.6, 0.08), buzzing(MAGENTA, 15.0 + edge))
	var head: Label3D = world._label("今夜賠率", face + Vector3(-2.0, 1.5, 0.12), 60, PALE)
	var body: Label3D = world._label("", face + Vector3(-4.1, 1.0, 0.12), 40, MAGENTA.lerp(Color.WHITE, 0.45))
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	body.offset = Vector2(0, 0)
	var clock: Label3D = world._label("", face + Vector3(3.0, 1.5, 0.12), 46, CYAN)
	for label: Label3D in [head, body, clock]:
		label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		label.visibility_range_end = 0.0
		label.outline_size = 0
	head.pixel_size = 0.0145
	body.pixel_size = 0.0125
	clock.pixel_size = 0.0135
	# A second word stands over the board in tubes as tall as a man.
	for part in 4:
		var word: Label3D = world._label("永不打烊"[part], at + Vector3(-3.0 + part * 2.0, 9.95, 0.1), 64, MAGENTA.lerp(Color.WHITE, 0.35))
		word.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		word.pixel_size = 0.021
		word.visibility_range_end = 0.0
		detail.box(at + Vector3(-3.0 + part * 2.0, 9.95, 0.0), Vector3(1.5, 1.5, 0.08), NIGHT, Basis(Vector3.BACK, 0.05 * (part % 2)))
	for side: float in [-1.0, 1.0]:
		cold.cable(at + Vector3(side * 5.0, 9.1, 0), at + Vector3(side * 11.0, 5.4, 1.5), 0.8, 0.05)
		cold.cable(at + Vector3(side * 5.0, 6.0, 0), at + Vector3(side * 8.0, 4.6, 5.0), 0.7, 0.04)
	return {"rows": body, "clock": clock}

## Spit with three roasting birds; it turns about the mesh's local Z axis.
static func spit_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.box(Vector3.ZERO, Vector3(0.04, 0.04, 1.16), Color("#676a70"))
	for bird in range(3):
		var at := Vector3(0, 0, -0.36 + 0.36 * float(bird))
		sculpt.tube(at, 0.13, 0.13, 0.24, Color("#7c654d"), 6, Basis(Vector3.RIGHT, PI * 0.5))
		sculpt.box(at + Vector3(0.1, 0.06, 0), Vector3(0.1, 0.06, 0.2), Color("#68503d"))
	return sculpt.mesh()

## Four-blade fan in a round cage; it turns about the mesh's local Z axis.
static func fan_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	for blade in range(4):
		var turn := Basis(Vector3.BACK, TAU * float(blade) / 4.0)
		sculpt.box(turn * Vector3(0.17, 0, 0), Vector3(0.3, 0.12, 0.02), Color("#71757c"), turn * Basis(Vector3.RIGHT, 0.4))
	sculpt.tube(Vector3.ZERO, 0.06, 0.06, 0.06, Color("#2a2b32"), 6, Basis(Vector3.RIGHT, PI * 0.5))
	return sculpt.mesh()
