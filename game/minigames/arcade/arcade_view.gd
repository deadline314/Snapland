extends Control
## Shared picture for arcade minigames on the 1280 x 720 design canvas.
##
## A game view extends this and overrides `_draw_backdrop()` and `_draw_scene()`.
## The base then lays the medal strip, the ready banner, feedback words, the
## closing card and one control-hint line on top; there is no button panel.
## The whole picture is a pure function of the driver state (`now` is the
## driver clock), so pausing freezes it and reduced motion only removes easing.

const CameraFlash = preload("res://game/ui/camera_flash.gd")
const Visitor = preload("res://game/minigames/arcade/arcade_guest.gd")
const Medal = preload("res://game/ui/arcade_medal.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const Prompts := preload("res://game/ui/input_prompts.gd")
const Pixels = preload("res://game/minigames/arcade/arcade_pixels.gd")
## The shared minigame drawing kit; the helpers below are thin wrappers over it.
const Props = preload("res://game/ui/pixel_props.gd")
const StageSets = preload("res://game/minigames/arcade/stage_sets.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
## Shared feedback-word lettering (two-tone outline, pop and squash).
const Caption = preload("res://game/ui/caption_style.gd")
const RoundDriver = preload("res://game/minigames/arcade/arcade_driver.gd")
const PhotoSheet = preload("res://game/ui/photo_sheet.gd")
const DESIGN := Vector2(1280, 720)
## Dusky plum the circus sprites' shadows lean toward.
const SPRITE_SHADE := Color(0.05, 0.02, 0.09)
const INK := Color("#0b0e11")
const CREAM := Color("#e8dcc0")
const GOLD := Color("#f3b453")
const MINT := Color("#a9bda6")
const ROSE := Color("#ff6a4d")
## Dark lacquer, gilt and velvet for the shared overlays.
const LACQUER := Color("#3a2433")
const GILT := Color("#c9953e")
const VELVET := Color("#5c2440")
## Brown paper of the key-hint strip; cream key tops stand out on it.
const KRAFT := Color("#e2c48e")
## The shared overlays are screens of the park's staff terminal: black plates,
## cold hairlines, bone text, amber for what matters, red for what went wrong.
## Key caps drawn on the stage itself, which is dark in every district.
const KEY_FACE := Color("#12181d")
const KEY_EDGE := Color("#667680")
const TERM_PLATE := Color("#0d1216")
const TERM_HAIR := Color("#2b363d")
const TERM_HAIR_LIT := Color("#667680")
const TERM_BONE := Color("#e8dcc0")
const TERM_DIM := Color("#aea48c")
const TERM_AMBER := Color("#f3b453")
const TERM_ALARM := Color("#ff6a4d")
## The HUD covers the canvas above this line.
const PLAY_TOP := 122.0
const STRIP := Rect2(410, 130, 460, 12)
const WORD_SECONDS := 0.95
## Screen pixels per texel of a baked sprite.
const TEXEL := 4.0

## True when the backdrop is one of the painted places with air in it.
var _airy := false
var state: Dictionary = {}
var reduced_motion := false
## Driver clock in seconds; every animation is derived from it.
var now := 0.0
## Where feedback words pop; a game may move it next to the action.
var word_anchor := Vector2(640, 236)
var _font: Font
## Title/caption role and chunky digits role (font_profiles.gd).
var _display: Font
var _digits: Font
var player_art := Visitor.new()
## Where the drawing helpers draw: this picture, or the sheet photos leave out.
var pen: CanvasItem = self
var _asides: Array[Callable] = []
var _painted := false


func _init() -> void:
	size = DESIGN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	PhotoSheet.over(self, _paint_sheet)


## Bound before _ready so a view can prepare poses without a second copy
## of the atlas. A headless driver never creates this view.
func bind_visitor(look: Dictionary, gear: Dictionary, renderer: Visitor.Renderer = null) -> void:
	player_art.dress(look, gear, renderer)


func present(next_state: Dictionary, reduced: bool) -> void:
	state = next_state
	reduced_motion = reduced
	now = float(state.get("clock", 0.0))
	queue_redraw()
	_asides.clear()


func _draw() -> void:
	if state.is_empty():
		return
	_font = Paper.font()
	_display = Paper.display_font()
	_digits = Paper.numeral_font()
	_draw_backdrop()
	if _airy: StageSets.air(self, now, reduced_motion)
	_draw_scene()
	draw_set_transform(Vector2.ZERO)
	_draw_word()
	aside(_draw_readouts)


## What only the player needs: photos of the round do not show it.
func _draw_readouts() -> void:
	if not bool(state.get("photo_ready", false)):
		_draw_medal_strip()
		_draw_hint()
	var stage := str(state.get("stage", "play"))
	if stage == "ready":
		_draw_ready_banner()
	elif stage != "play":
		_draw_closing_card()


## Draw something that tells the player what to press or how it is going. It lies
## on top of the scene and is left out of the round's photos. Inside `draw` use
## the helpers below, or `pen.draw_...`.
func aside(draw: Callable) -> void:
	if pen != self:
		draw.call()
		return
	if _painted: _asides.clear()
	_painted = false
	_asides.append(draw)


func _paint_sheet(sheet: CanvasItem) -> void:
	pen = sheet
	for draw in _asides: draw.call()
	_painted = true
	pen = self


# --- Hooks ------------------------------------------------------------------

## Far layers: sky, walls, floor.
func _draw_backdrop() -> void:
	draw_rect(Rect2(Vector2.ZERO, DESIGN), Color("#2b2440"))


## Everything the player watches and acts on.
func _draw_scene() -> void:
	pass


# --- Helpers for game views -------------------------------------------------

## Put a painted picture behind the pixel layer with smooth filtering, cropped
## to `region` and stretched over the canvas. Call once from `_ready()`.
func use_backdrop_art(path: String, region: Rect2, tint := Color.WHITE) -> bool:
	var art := StageSets.of(self)
	if art != null:
		# A place of its own is already painted in its own light.
		region = Rect2(Vector2.ZERO, art.get_size())
		tint = Color.WHITE if StageSets.sunny(self) else Color(0.86, 0.86, 0.9)
		_airy = true
	elif ResourceLoader.exists(path): art = load(path) as Texture2D
	if art == null:
		push_warning("Arcade view: backdrop %s is missing; drawing a flat wall instead." % path)
		return false
	var crop := AtlasTexture.new()
	crop.atlas = art
	crop.region = region
	var picture := TextureRect.new()
	picture.name = "BackdropArt"
	picture.texture = crop
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if _airy else CanvasItem.TEXTURE_FILTER_LINEAR
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size = DESIGN
	picture.modulate = tint
	picture.show_behind_parent = true
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	return true


## The cinema and theatre pack four landscape sets into one atlas each.
## Exclude the separator pixels and retain the original hard texel edges.
func use_set_quadrant(path: String, location: int) -> bool:
	if not ResourceLoader.exists(path) or location < 0 or location >= 4:
		return false
	var tex := load(path) as Texture2D
	if tex == null:
		return false
	var half := tex.get_size() * 0.5
	var origin := Vector2(location % 2, int(location / 2.0)) * half
	if not use_backdrop_art(path, Rect2(origin, half).grow(-2.0)):
		return false
	$BackdropArt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return true


## Stage boards from `top` to the bottom edge, with haze where they meet the wall.
func stage_floor(top: float, wood: Color, seam: Color) -> void:
	var haze := 1.0
	if StageSets.sunny(self):
		wood = wood.lerp(Color("#dba269"), 0.55)
		seam = seam.lerp(Color("#8a5636"), 0.6)
		haze = 0.35
	for band in 4:
		pen.draw_rect(Rect2(0, top - 96.0 + band * 24.0, DESIGN.x, 24), Color(0.09, 0.05, 0.14, (0.14 + band * 0.12) * haze))
	var rows := int((DESIGN.y - top) / TEXEL) + 1
	var boards := Pixels.bake("stage|%s|%s|%d" % [wood.to_html(), seam.to_html(), rows], Vector2i(320, rows), func(x: int, y: int) -> Color:
		return Pixels.stage_boards(wood, seam, x, y))
	stamp(boards, Vector2(0, top))
	# A moulded skirting board where the boards meet the wall.
	panel(Rect2(-8, top - 14.0, DESIGN.x + 16.0, 18), "planks", wood.lightened(0.06))
	pen.draw_rect(Rect2(0, top + 4.0, DESIGN.x, 8), Color(0.08, 0.03, 0.1, 0.3 * haze))


## A baked material (see Pixels.surface) stretched over `rect`, outline included.
func panel(rect: Rect2, kind: String, base: Color, trim := Color(0, 0, 0, 0), texel := TEXEL, tint := Color.WHITE) -> void:
	Props.surface(pen, rect, kind, base, trim, texel, tint)


## A chipped gilt frame `border` design pixels wide around `rect`'s edge.
func gilt_frame(rect: Rect2, border: float, base := GILT, texel := TEXEL, tint := Color.WHITE) -> void:
	Props.gilt_frame(pen, rect, border, base, texel, tint)


## A highlight sweeping across something round and shiny every `period` seconds.
func glint(center: Vector2, radius: float, period := 3.0, offset := 0.0) -> void:
	if not reduced_motion:
		Props.glint(pen, center, radius, fposmod(now + offset, period) / 0.45)


## A slanted band of light crossing `rect` as `phase` runs from 0 to 1, drawn
## in texel rows so it stays pixel art.
func sheen(rect: Rect2, phase: float, width: float, alpha := 0.18, slant := 0.6) -> void:
	if not reduced_motion:
		Props.sheen(pen, rect, phase, width, alpha, slant, TEXEL)


## Dust kicked up where something lands; `elapsed` counts from the impact.
func dust_puffs(at: Vector2, elapsed: float, spread := 60.0) -> void:
	if not reduced_motion:
		Props.dust_puffs(pen, at, elapsed, spread)


## Draw a baked sprite (arcade_pixels.gd) so texel (0, 0) of its shape lands on `at`.
func stamp(texture: Texture2D, at: Vector2, scale_factor := TEXEL, tint := Color.WHITE) -> void:
	Props.stamp(pen, texture, at, scale_factor, tint)


## The shadow a hung or standing sprite throws on whatever is behind it.
func cast_shadow(texture: Texture2D, at: Vector2, offset := Vector2(10, 14), scale_factor := TEXEL, strength := 0.3) -> void:
	Props.sprite_shadow(pen, texture, at, offset, scale_factor, strength, SPRITE_SHADE)


## Darkened side edges keep the eye on the middle and sink sprites into the painting.
func vignette(strength := 0.5) -> void:
	if StageSets.sunny(self): strength *= 0.4
	Props.vignette(pen, Rect2(0, PLAY_TOP, DESIGN.x, DESIGN.y - PLAY_TOP), strength, Color(0.04, 0.02, 0.07))


## A wooden bench or shelf from `top` to the bottom edge: grained boards, a lit
## front lip, and dusk gathering where it meets the wall.
func bench(top: float, wood: Color) -> void:
	for band in 4:
		pen.draw_rect(Rect2(0, top - 72.0 + band * 18.0, DESIGN.x, 18), Color(0.09, 0.05, 0.14, 0.1 + band * 0.1))
	var rows := int((DESIGN.y - top) / TEXEL) + 1
	var boards := Pixels.bake("bench|%s|%d" % [wood.to_html(), rows], Vector2i(320, rows), func(x: int, y: int) -> Color:
		if y < 2:
			return Pixels.grainy(wood.lightened(0.24), x, y, 0.1)
		if y == 2:
			return wood.darkened(0.5)
		return Pixels.wood(wood.darkened(minf(0.5, 0.1 + 0.012 * y)), x, y - 3, 11, false))
	stamp(boards, Vector2(0, top))


## Seconds since a moment the driver stamped with its clock.
func age(stamp: float) -> float:
	return now - stamp


## 0 -> 1 with a small overshoot; things arriving on screen.
func pop_in(elapsed: float, seconds := 0.26) -> float:
	var t := clampf(elapsed / seconds, 0.0, 1.0)
	if reduced_motion:
		return 1.0
	t -= 1.0
	return t * t * (2.7 * t + 1.7) + 1.0


## Squash-and-stretch right after an impact: wide and flat, then settling.
func squash(elapsed: float, strength := 0.22, seconds := 0.34) -> Vector2:
	if reduced_motion or elapsed < 0.0 or elapsed >= seconds:
		return Vector2.ONE
	var t := elapsed / seconds
	var push := strength * (1.0 - t) * cos(t * TAU * 1.5)
	return Vector2(1.0 + push, 1.0 - push)


## A looping 0..1..0 pulse; still when motion is reduced.
func pulse(rate := 1.0, offset := 0.0) -> float:
	return 0.5 if reduced_motion else 0.5 + 0.5 * sin((now * rate + offset) * TAU)


## Soft contact shadow so objects sit on the floor instead of floating.
func ground_shadow(center: Vector2, radii: Vector2, strength := 0.34) -> void:
	Props.oval_shadow(pen, center, radii, strength, SPRITE_SHADE)


## Centred text with a dark pixel outline; `scale_factor` pops it around its
## centre. Pass `outlined` false for dark ink on a light plate, and `face` to
## use a role font (`_display`, `_digits`) instead of the body face.
func label(center: Vector2, content: String, font_size: int, color := CREAM, scale_factor := 1.0, alpha := 1.0, outlined := true, face: Font = null) -> void:
	var font := face if face != null else _font
	if font == null or content.is_empty():
		return
	var extent := font.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	pen.draw_set_transform(center, 0.0, Vector2.ONE * scale_factor)
	var origin := Vector2(-extent.x * 0.5, extent.y * 0.32)
	if outlined:
		pen.draw_string_outline(font, origin, content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, clampi(int(font_size * 0.22), 3, 12), Color(INK, alpha))
	pen.draw_string(font, origin, content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(color, alpha))
	pen.draw_set_transform(Vector2.ZERO)


## A `label` with a count, an order or a key in it; photos do not show it.
func readout(center: Vector2, content: String, font_size: int, color := CREAM, scale_factor := 1.0, alpha := 1.0, outlined := true, face: Font = null) -> void:
	aside(label.bind(center, content, font_size, color, scale_factor, alpha, outlined, face))


func label_width(content: String, font_size: int) -> float:
	return _font.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x if _font != null else 0.0


## A flat dark plate with a hairline.
func plate(rect: Rect2, face: Color, edge: Color, _outline := INK) -> void:
	pen.draw_rect(rect, face)
	Paper.Board.outline(pen.get_canvas_item(), rect, edge, 2.0)


## A keyboard key cap centred on `center`; returns its width. Photos leave it out.
func key_cap(center: Vector2, content: String, pressed := false, font_size := 20) -> float:
	var width := maxf(40.0, label_width(content, font_size) + 22.0)
	aside(_paint_key_cap.bind(center, width, content, pressed, font_size))
	return width


func _paint_key_cap(center: Vector2, width: float, content: String, pressed: bool, font_size: int) -> void:
	var height := font_size + 16.0
	var rect := Rect2(center.x - width * 0.5, center.y - height * 0.5, width, height).abs()
	pen.draw_rect(rect, GOLD if pressed else KEY_FACE)
	Paper.Board.outline(pen.get_canvas_item(), rect, GOLD if pressed else KEY_EDGE, 2.0)
	if _font != null:
		var extent := _font.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		pen.draw_string(_font, Vector2(center.x - extent.x * 0.5, center.y + (_font.get_ascent(font_size) - _font.get_descent(font_size)) * 0.5), content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, INK if pressed else CREAM)


## A flat slip of photo stock with a hairline, for a word on the stage.
func paper_scrap(rect: Rect2, _angle: float, _salt: int, tone := Collage.CREAM) -> void:
	pen.draw_rect(rect, tone)
	Paper.Board.outline(pen.get_canvas_item(), rect, INK, 2.0)


# --- Shared layers ----------------------------------------------------------

## A black terminal plate with a hairline edge and four bright corner strokes.
func terminal_plate(rect: Rect2, alpha := 1.0, edge := TERM_HAIR) -> void:
	pen.draw_rect(rect, Color(TERM_PLATE, 0.93 * alpha))
	pen.draw_rect(rect, Color(edge, alpha), false, 2.0)
	var reach := minf(14.0, rect.size.y * 0.3)
	for corner in 4:
		var side := Vector2(corner % 2, corner >> 1)
		var at := rect.position + rect.size * side
		var inward := Vector2(1.0 - 2.0 * side.x, 1.0 - 2.0 * side.y)
		pen.draw_line(at, at + Vector2(reach * inward.x, 0), Color(TERM_HAIR_LIT, alpha), 3.0)
		pen.draw_line(at, at + Vector2(0, reach * inward.y), Color(TERM_HAIR_LIT, alpha), 3.0)


func _draw_medal_strip() -> void:
	var lines: Array = state.get("thresholds", [])
	if lines.size() != 3:
		return
	if bool(state.get("endless", false)):
		_draw_picture_goal()
		return
	var score := int(state.get("score", 0))
	var full := float(lines[2]) * 1.12
	var earned := int(state.get("medal", 0))
	pen.draw_rect(STRIP.grow(7.0), Color(TERM_PLATE, 0.92))
	pen.draw_rect(STRIP.grow(7.0), TERM_HAIR, false, 2.0)
	# A row of small lamps, so progress clicks on one at a time.
	var lamps := 46
	var pitch := STRIP.size.x / lamps
	var lit_lamps := int(clampf(float(score) / full, 0.0, 1.0) * lamps + 0.001)
	var tone: Color = Medal.FACES[earned] if earned > 0 else TERM_BONE
	for index in lamps:
		var on := index < lit_lamps
		var lamp := Rect2(STRIP.position.x + index * pitch + 1.0, STRIP.position.y, pitch - 3.0, STRIP.size.y)
		pen.draw_rect(lamp, tone if on else Color(TERM_HAIR, 0.75))
		if on and index == lit_lamps - 1:
			pen.draw_rect(lamp.grow(2.0), Color(tone, 0.35 + 0.3 * pulse(2.0)))
	for index in 3:
		var at := Vector2(STRIP.position.x + STRIP.size.x * float(lines[index]) / full, STRIP.get_center().y)
		var lit := earned > index
		Medal.paint(pen, at + Vector2(0, 2), 2.0, index + 1, lit)
		# Its own dark tab: the picture behind may be as pale as the figures.
		var wide := _digits.get_string_size(str(lines[index]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x if _digits != null else 30.0
		pen.draw_rect(Rect2(at + Vector2(34.0 - wide * 0.5 - 4.0, -24.0), Vector2(wide + 8.0, 17.0)), Color(TERM_PLATE, 0.92)) # flat: meter
		label(at + Vector2(34, -15), str(lines[index]), 16, Medal.FACES[index + 1] if lit else TERM_DIM, 1.0, 1.0, true, _digits)


## An open-ended run: how far the score is from the running picture.
## Flat: meter
func _draw_picture_goal() -> void:
	pen.draw_rect(STRIP.grow(7.0), Color(TERM_PLATE, 0.92))
	pen.draw_rect(STRIP.grow(7.0), TERM_HAIR, false, 2.0)
	var from := int(state.get("frame_from", 0))
	var goal := int(state.get("frame_goal", 1))
	var score := int(state.get("score", 0))
	var done := score >= goal
	var lamps := 46
	var pitch := STRIP.size.x / lamps
	var lit := int(clampf(float(score - from) / maxf(1.0, goal - from), 0.0, 1.0) * lamps + 0.001)
	for index in lamps:
		pen.draw_rect(Rect2(STRIP.position.x + index * pitch + 1.0, STRIP.position.y, pitch - 3.0, STRIP.size.y), (MINT if done else TERM_AMBER) if index < lit else Color(TERM_HAIR, 0.75))
	var note := "這一格拍得成" if done else "這一格還差 %d 分" % (goal - score)
	var plate := Rect2(STRIP.get_center() + Vector2(-92, 13), Vector2(184, 28))
	pen.draw_rect(plate, Color(TERM_PLATE, 0.92))
	pen.draw_rect(plate, TERM_HAIR, false, 2.0)
	label(STRIP.get_center() + Vector2(0, 26), note, 17, MINT if done else TERM_BONE)


## The control line in the words of whatever the player holds.
static func told_hint(pairs: Array) -> Array:
	return pairs.map(func(pair: Array) -> Array: return [Prompts.words(str(pair[0])), Prompts.words(str(pair[1]))])


func _draw_hint() -> void:
	var pairs := told_hint(state.get("hint", []))
	if pairs.is_empty() or _font == null:
		return
	var font_size := 20
	var width := 0.0
	for pair: Array in pairs:
		width += maxf(44.0, label_width(str(pair[0]), font_size) + 26.0) + 12.0 + label_width(str(pair[1]), font_size) + 34.0
	width -= 34.0
	var x := 640.0 - width * 0.5
	var y := 690.0
	terminal_plate(Rect2(x - 22.0, y - 27.0, width + 44.0, 54.0))
	var tapping := str(state.get("stage", "")) == "ready" and pulse(1.8) > 0.62
	for pair: Array in pairs:
		var cap := maxf(44.0, label_width(str(pair[0]), font_size) + 26.0)
		key_cap(Vector2(x + cap * 0.5, y), str(pair[0]), tapping, font_size)
		x += cap + 12.0
		var words := label_width(str(pair[1]), font_size)
		label(Vector2(x + words * 0.5, y), str(pair[1]), font_size, TERM_BONE, 1.0, 1.0, false)
		x += words + 34.0
	var variant_label := str(state.get("variant_label", ""))
	if not variant_label.is_empty():
		_side_plate(variant_label, 20.0, TERM_AMBER)
	if bool(state.get("assisted", false)):
		_side_plate("輔助中", 1260.0 - label_width("輔助中", 17) - 44.0, MINT)


## A small status plate at the foot of the screen with one lit lamp.
func _side_plate(content: String, left: float, lamp: Color) -> void:
	var rect := Rect2(left, 669.0, label_width(content, 17) + 44.0, 40.0)
	terminal_plate(rect)
	pen.draw_rect(Rect2(left + 12.0, 684.0, 9, 9), Color(lamp, 0.6 + 0.4 * pulse(0.8)))
	label(Vector2(left + 28.0 + label_width(content, 17) * 0.5, 689.0), content, 17, TERM_BONE, 1.0, 1.0, false)


func _draw_word() -> void:
	var word := str(state.get("word", ""))
	var elapsed := age(float(state.get("word_at", -99.0)))
	if word.is_empty() or elapsed < 0.0 or elapsed > WORD_SECONDS:
		return
	var good := bool(state.get("word_good", true))
	var fade := 1.0 - smoothstep(WORD_SECONDS - 0.25, WORD_SECONDS, elapsed)
	# The letters pop in and settle, then the word drifts up as it fades.
	var rise := 0.0 if reduced_motion else -18.0 * smoothstep(0.4, WORD_SECONDS, elapsed)
	Caption.draw(pen, word_anchor + Vector2(0, rise), word, 54, good, elapsed, reduced_motion, fade)


## The space the feedback word takes up now; empty when there is none.
func word_box() -> Rect2:
	var word := str(state.get("word", ""))
	var elapsed := age(float(state.get("word_at", -99.0)))
	if word.is_empty() or elapsed < 0.0 or elapsed > WORD_SECONDS: return Rect2()
	return Caption.box(word_anchor + Vector2(0, -9), word, 54)


func _draw_ready_banner() -> void:
	var stage_time := float(state.get("stage_time", 0.0))
	var total := float(state.get("ready_seconds", 2.4))
	var enter := 1.0 if reduced_motion else smoothstep(0.0, 0.18, stage_time)
	# The banner sits low so the scene above it doubles as the opening demo.
	var band := Rect2(0, 536.0 + 40.0 * (1.0 - enter), 1280, 112)
	pen.draw_rect(band, Color(TERM_PLATE, 0.94 * enter))
	pen.draw_rect(Rect2(band.position, Vector2(1280, 2)), Color(TERM_HAIR_LIT, enter))
	pen.draw_rect(Rect2(band.position.x, band.end.y - 2.0, 1280, 2), Color(TERM_HAIR_LIT, enter))
	# Worn hazard paint runs off both ends and stops short of the words.
	for index in 9:
		for side in 2:
			var x := -30.0 + index * 26.0 if side == 0 else 1310.0 - index * 26.0
			var fade := enter * (1.0 - index / 9.0) * 0.8
			var lean := 34.0
			pen.draw_colored_polygon(PackedVector2Array([Vector2(x, band.end.y - 2.0), Vector2(x + 13.0, band.end.y - 2.0), Vector2(x + 13.0 + lean, band.position.y + 2.0), Vector2(x + lean, band.position.y + 2.0)]), Color(TERM_AMBER, fade * 0.55))
	label(Vector2(600, band.position.y + 43.0), Prompts.words(str(state.get("verb", ""))), 38, TERM_BONE, pop_in(stage_time, 0.3), enter, true, _display)
	var variant_label := str(state.get("variant_label", ""))
	if not variant_label.is_empty():
		label(Vector2(600, band.position.y + 86.0), "這場的狀況：" + variant_label, 20, TERM_AMBER, 1.0, enter)
	# Three even beats, then play begins.
	var beat := total / 3.0
	var count := clampi(3 - int(stage_time / beat), 1, 3)
	var beat_age := fmod(stage_time, beat)
	var dial := Rect2(962, band.position.y + 12.0, 88, 88)
	pen.draw_rect(dial, Color("#05070a"))
	pen.draw_rect(dial, TERM_AMBER, false, 3.0)
	# The frame burns down with every beat.
	pen.draw_rect(Rect2(dial.position.x, dial.end.y - 6.0, dial.size.x * (1.0 - beat_age / beat), 6.0), TERM_AMBER)
	label(dial.get_center() - Vector2(0, 2), str(count), 60, TERM_AMBER, 0.7 + 0.3 * pop_in(beat_age, 0.22), 1.0, true, _digits)


func _draw_closing_card() -> void:
	var elapsed := float(state.get("stage_time", 0.0)) if str(state.get("stage", "")) == "closing" else 9.0
	pen.draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(Color("#04060a"), 0.68 * (1.0 if reduced_motion else smoothstep(0.0, 0.2, elapsed))))
	var earned := int(state.get("medal", 0))
	var lines: Array = state.get("thresholds", [0, 0, 0])
	var tone: Color = Medal.FACES[earned] if earned > 0 else TERM_ALARM
	# The shutter: a black plate slams across the whole picture.
	var open := 1.0 if reduced_motion else 1.0 - pow(1.0 - clampf(elapsed / 0.16, 0.0, 1.0), 3.0)
	var tall := 236.0 * open
	var band := Rect2(0, 366.0 - tall * 0.5, 1280, tall)
	pen.draw_rect(band, Color(TERM_PLATE, 0.97))
	pen.draw_rect(Rect2(band.position, Vector2(1280, 4)), tone)
	pen.draw_rect(Rect2(0, band.end.y - 4.0, 1280, 4), tone)
	if open < 1.0:
		return
	for row in 14:
		pen.draw_rect(Rect2(0, band.position.y + 10.0 + row * 16.0, 1280, 1), Color(TERM_HAIR, 0.45))
	var centre := Vector2(640, 366)
	var strip := bool(state.get("endless", false))
	_card_text(centre, 0.0, Vector2(-430, -72), "拍成的格數" if strip else "時間到", 24, TERM_DIM, 1.0, false)
	# The score counts up once the plate has shut.
	var total := int(state.get("strip_kept" if strip else "score", 0))
	if strip: lines = RoundDriver.STRIP_GOALS
	var shown := total
	if not reduced_motion:
		shown = roundi(total * smoothstep(0.2, 0.56, elapsed))
	var tick := 0.0 if reduced_motion or shown >= total else 0.06 * absf(sin(shown * 0.9))
	_card_text(centre, 0.0, Vector2(-430, 0), str(shown), 92, TERM_BONE, 1.0 + tick, true, _digits)
	# How far the next line was: the reason to go again.
	if earned < 3:
		_card_text(centre, 0.0, Vector2(-430, 78), ("再 %d 格就有%s" if strip else "再 %d 分就有%s") % [maxi(1, int(lines[earned]) - total), Medal.NAMES[earned + 1]], 22, TERM_AMBER, 1.0, false)
	else:
		_card_text(centre, 0.0, Vector2(-430, 78), "全部拿到了", 22, TERM_AMBER, 1.0, false)
	# The medal drops in after a beat and squashes as it lands.
	var drop_age := elapsed - 0.3
	var fall := 0.0 if reduced_motion else -300.0 * (1.0 - smoothstep(0.0, 0.26, drop_age))
	var landed_for := drop_age - 0.26
	if drop_age >= 0.0 or reduced_motion:
		if landed_for >= 0.0 and not reduced_motion:
			var ring := clampf(landed_for / 0.45, 0.0, 1.0)
			pen.draw_arc(centre + Vector2(0, 4), 60.0 + 190.0 * (1.0 - pow(1.0 - ring, 3.0)), 0.0, TAU, 40, Color(tone, 0.8 * (1.0 - ring)), 8.0 * (1.0 - ring) + 1.0)
		pen.draw_set_transform(centre + Vector2(0, 14.0 + fall), 0.0, squash(landed_for, 0.3))
		Medal.paint(pen, Vector2.ZERO, 9.0, earned)
		pen.draw_set_transform(Vector2.ZERO)
		if earned > 0 and landed_for > 0.44:
			glint(centre + Vector2(0, 14), 56.0, 2.4, -0.96)
	if landed_for >= 0.0 or reduced_motion:
		_card_text(centre, 0.0, Vector2(400, -34), Medal.NAMES[earned], 54, tone, pop_in(landed_for, 0.18), true, _display)
		_card_text(centre, 0.0, Vector2(400, 44), str(state.get("verdict", "")), 24, TERM_BONE, 1.0, false)
	# Chips of paint jump off the plate; a better medal hits harder.
	if not reduced_motion and landed_for >= 0.0 and landed_for < 0.9:
		for index in 12 + earned * 14:
			var key := float(index) * 7.31
			var aim := Vector2.from_angle(fposmod(sin(key) * 431.3, 1.0) * TAU) * Vector2(1.7, 0.9)
			var speed := 160.0 + fposmod(sin(key * 3.1) * 77.7, 1.0) * 340.0
			var at := centre + aim * (50.0 + speed * (1.0 - exp(-landed_for * 4.0))) + Vector2(0, 300.0 * landed_for * landed_for)
			pen.draw_rect(Rect2(at.floor(), Vector2(4 + index % 5, 4)), Color(tone, 1.0 - smoothstep(0.4, 0.9, landed_for)))


## Text on the tilted closing card, centred on `offset` in card space.
func _card_text(centre: Vector2, angle: float, offset: Vector2, content: String, font_size: int, color: Color, scale_factor: float, outlined: bool, face: Font = null) -> void:
	var font := face if face != null else _font
	if font == null:
		return
	var extent := font.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	pen.draw_set_transform(centre + offset.rotated(angle), angle, Vector2.ONE * scale_factor)
	var origin := Vector2(-extent.x * 0.5, extent.y * 0.32)
	if outlined:
		pen.draw_string_outline(font, origin, content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, clampi(int(font_size * 0.22), 3, 12), INK)
	pen.draw_string(font, origin, content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	pen.draw_set_transform(Vector2.ZERO)
