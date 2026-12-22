extends RefCounted
## Shared handling for small things that answer when touched: rotating lines, a
## part that moves and settles, a lamp that wakes for a moment. A region extends
## this, places its things and keeps their lines in one table. Nothing here pays
## or saves, and every part exists before the first press.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")

var world: Node3D
var kit: Kit
var cold: ColdKit
var _lines: Dictionary = {}
var _turns := {}


func _init(owner: Node3D, scenery_kit: Kit, cold_kit: ColdKit, lines: Dictionary) -> void:
	world = owner
	kit = scenery_kit
	cold = cold_kit
	_lines = lines


## The next line for a thing, round and round.
func say(kind: String) -> String:
	var turn := int(_turns.get(kind, 0))
	_turns[kind] = turn + 1
	return _lines[kind][turn % _lines[kind].size()]


## How many times it has been pressed.
func turns(kind: String) -> int:
	return int(_turns.get(kind, 0))


## A part that acts on its own, turning about `at`.
func part(sculpt: Kit.Sculpt, at: Vector3, label := "CurioPart") -> MeshInstance3D:
	var made: MeshInstance3D = world._mesh(sculpt.mesh(), at, world._vertex_color_material("scenery-detail"), false)
	made.name = label
	return made


## Moves `property` out, holds it and lets it settle back. Reduced motion shows
## the held pose without the travel.
func nudge(node: Node3D, property: String, away: Variant, out := 0.12, hold := 0.5, back := 0.5) -> Tween:
	var key := "rest_" + property.replace(":", "_")
	if not node.has_meta(key): node.set_meta(key, node.get_indexed(property))
	var rest: Variant = node.get_meta(key)
	var tween := _fresh(node, "nudge")
	if world.reduced_motion:
		node.set_indexed(property, away)
		tween.tween_interval(out + hold)
		tween.tween_callback(func() -> void: node.set_indexed(property, rest))
		return tween
	tween.tween_property(node, property, away, out).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(hold)
	tween.tween_property(node, property, rest, back).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	return tween


## A small lit body, dark until something wakes it.
func lamp(at: Vector3, size: Vector3, color: Color, energy := 0.0, turn := Basis.IDENTITY) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color.darkened(0.75)
	paint.emission_enabled = true
	paint.emission = color
	paint.emission_energy_multiplier = energy
	var made: MeshInstance3D = world._mesh(box, at, paint, false)
	made.basis = turn
	made.name = "CurioLamp"
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made


## Lights a lamp for a while, then lets it fade to `rest`.
func shine(lit: MeshInstance3D, energy: float, seconds: float, rest := 0.0) -> void:
	var paint := lit.material_override as StandardMaterial3D
	paint.emission_energy_multiplier = energy
	_fresh(lit, "shine").tween_property(paint, "emission_energy_multiplier", rest, 0.35).set_delay(seconds)


## One movement at a time per node; a new press replaces the old one.
func _fresh(node: Node3D, slot: String) -> Tween:
	var running := node.get_meta(slot) as Tween if node.has_meta(slot) else null
	if running != null and running.is_valid(): running.kill()
	var tween := node.create_tween()
	node.set_meta(slot, tween)
	return tween
