extends "res://game/minigames/arcade/arcade_view.gd"
## A tiny stage per encounter. Each piece turns about its own hinge. The
## guest uses the island wardrobe, registered shoes and a fixed floor line.
const ActorRig = preload("res://game/minigames/arcade/part_rig.gd")
const Guest = preload("res://game/world/avatar_renderer.gd")
const Steps = preload("res://game/world/boardwalk_steps.gd")
const Art = preload("res://game/ui/district_art.gd")
var backdrop: Texture2D
var keeper: ActorRig
var wings: ActorRig.Stage
var traveller: Guest
var appearance := {}
var clothes := {}
var _portraits := {}
var _dressed := false


func bind_visitor(look: Dictionary, gear: Dictionary, renderer: Guest = null) -> void:
	super.bind_visitor(look, gear, renderer)
	appearance = look.duplicate()
	clothes = gear.duplicate()
	traveller = renderer
	_portraits.clear()
	_dressed = true


func _ready() -> void:
	if _dressed: return
	var progress := get_node_or_null("/root/Progress")
	if progress != null: bind_visitor(progress.appearance, progress.equipped)


func mount_actor(parts: ActorRig, bounds: Vector2i, origin: Vector2) -> void:
	keeper = parts
	if keeper == null: return
	wings = ActorRig.Stage.new(bounds, parts, origin)
	add_child(wings)


func present(next_state: Dictionary, reduced: bool) -> void:
	super.present(next_state, reduced)
	if state.is_empty() or keeper == null: return
	keeper.reduced_motion = reduced_motion
	_direct()


func _direct() -> void:
	pass


func _draw() -> void:
	if state.is_empty(): return
	_font = Paper.font()
	_display = Paper.display_font()
	_digits = Paper.numeral_font()
	_draw_backdrop()
	_draw_scene()
	draw_set_transform(Vector2.ZERO)
	if state.ending == "": _draw_word()
	aside(_draw_readouts)


func _draw_readouts() -> void:
	if state.ending == "": _draw_hint()
	if state.stage == "ready":
		_draw_ready_banner()
	elif state.stage != "play":
		_draw_closing_card()


func _draw_backdrop() -> void:
	if backdrop == null: super._draw_backdrop()
	else: draw_texture_rect(backdrop, Rect2(Vector2.ZERO, DESIGN), false)


func actor(at: Vector2, zoom := 1.0, tint := Color.WHITE) -> void:
	if wings == null: return
	var start := (at - wings.origin * zoom).round()
	draw_texture_rect(wings.get_texture(), Rect2(start, Vector2(wings.size) * zoom), false, tint)


func guest(feet: Vector2, zoom: float, facing := "front", exposure := -1, tint := Color.WHITE) -> void:
	if traveller == null: traveller = Guest.new()
	if exposure >= 0 and traveller.island_steps == null: traveller.island_steps = Steps.new()
	var index := Steps.VIEWS.find(facing) * (Steps.KEYS + 1) + exposure + 1
	if not _portraits.has(index):
		var action := "walk" if exposure >= 0 else "idle"
		_portraits[index] = traveller.texture(appearance, clothes, facing, maxi(0, exposure / 2), action, exposure)
	var baseline := Vector2(Guest.CANVAS_SIZE.x * 0.5, Guest.FEET_BASELINE)
	if exposure >= 0 and not reduced_motion: baseline -= Steps.balance(facing, exposure)
	stamp(_portraits[index], (feet - baseline * zoom).round(), zoom, tint)


func cue(at: Vector2, text: String, colour: Color, full := 0.0, wide := 240.0) -> void:
	aside(_paint_cue.bind(at, text, colour, full, wide))


func _paint_cue(at: Vector2, text: String, colour: Color, full: float, wide: float) -> void:
	var rect := Rect2(at - Vector2(wide, 62) * 0.5, Vector2(wide, 62))
	plate(rect, Color("#182440"), colour)
	if full > 0.0:
		pen.draw_rect(Rect2(rect.position + Vector2(7, 51), Vector2((wide - 14.0) * clampf(full, 0, 1), 5)), colour)
	label(at - Vector2(0, 3), text, 29, colour, 1, 1, false, _display)


static func piece(sheet: Texture2D, rect: Rect2) -> AtlasTexture:
	var crop := AtlasTexture.new()
	crop.atlas = sheet
	crop.region = rect
	crop.filter_clip = true
	return crop
