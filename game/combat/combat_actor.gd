extends RefCounted
## One fighter's simulation state. No nodes: the stage reads these fields and
## the tests drive them directly. Hero and enemies share the body and physics;
## what each decides to do lives in combat_model.gd and combat_brain.gd.

enum State { SPAWN, FREE, CHARGE, MOVE, DODGE, WARN, ATTACK, RECOVER, HURT, AIR, DOWN, RISE, STAGGER, CRITICAL, FROZEN, HELD, FINISH, GONE }

const Enemies = preload("res://game/combat/data/enemies.gd")

var id := 0
var kind := "usher"
var hero := false
var body: Dictionary = {}
var pos := Vector3.ZERO
## Position at the previous step, for the stage's interpolation.
var last := Vector3.ZERO
var vel := Vector3.ZERO
var facing := 1
var state := State.FREE
var t := 0
## Remaining hitstop; the actor's own clock does not run during it.
var stop := 0
var hp := 1.0
var hp_max := 1.0
var poise := 1.0
var poise_max := 1.0
var height := 1.8
var radius := 0.42
var mass := 1.0
var iframes := 0
var juggle := 0
var grounded_hits := 0
var armour_ticks := 0
var guard_down := 0
var buffed := 0
var slowed := 0
var frozen_store := 0.0
var since_hit := 9999
var stagger_ticks := 0

# --- hero -----------------------------------------------------------------------
var move_id := ""
var move: Dictionary = {}
var struck: Array[int] = []
var step_speed := 0.0
var step_z := 0.0
var landed := false
var dodge_dir := Vector2.ZERO
var charge := 0

# --- enemy ----------------------------------------------------------------------
var attack_id := ""
var attack: Dictionary = {}
var warn_total := 1
var aim := Vector2.RIGHT
var token := false
var token_age := 0
var rest := 60
var side := 1
var sway := 0.0
var cools: Dictionary = {}
var last_attack := ""
var shots_left := 0
var phase := 0
## A mirror double: one hit breaks it, and it throws no shadow.
var fake := false
var fake_life := 0
var hold := 0
var wander := 0.0


func setup(actor_kind: String, scale_hp := 1.0) -> void:
	kind = actor_kind
	body = Enemies.body(actor_kind)
	height = float(body.height)
	radius = float(body.radius)
	mass = float(body.mass)
	hp_max = float(body.hp) * scale_hp
	hp = hp_max
	poise_max = float(body.poise)
	poise = poise_max
	rest = int(body.rest)


func set_state(next: int) -> void:
	state = next as State
	t = 0


func alive() -> bool:
	return state != State.GONE


## Standing, thinking or swinging: anything the hero still has to respect.
func threatening() -> bool:
	return state != State.GONE and state != State.CRITICAL and state != State.HELD


func breakable() -> bool:
	return state == State.STAGGER or state == State.CRITICAL


func boss() -> bool:
	return bool(body.get("boss", false))


func sturdy() -> bool:
	return bool(body.get("sturdy", false))


func airborne() -> bool:
	return pos.y > 0.02 or state == State.AIR


func hover() -> float:
	return float(body.get("hover", 0.0))


## Share of the telegraph that has passed, 0..1.
func warn_share() -> float:
	return clampf(float(t) / float(maxi(1, warn_total)), 0.0, 1.0) if state == State.WARN else 0.0


func warn_left() -> int:
	return warn_total - t if state == State.WARN else 9999
