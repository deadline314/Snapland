extends RefCounted
## The whole fight as a pure, fixed-step simulation (60 steps a second): no
## nodes, no clock, no engine input. The stage draws it, the session feeds it
## buttons and the tests drive it headless, so all three always agree.
##
## What makes it feel right lives here: buffered presses, cancel windows,
## per-actor hitstop, soft lock-on, juggles that get heavier with every hit and
## the rule that at most two enemies may swing at once.

const Actor = preload("res://game/combat/combat_actor.gd")
const Marks = preload("res://game/combat/combat_marks.gd")
const Brain = preload("res://game/combat/combat_brain.gd")
const HeroMoves = preload("res://game/combat/data/hero_moves.gd")
const Enemies = preload("res://game/combat/data/enemies.gd")
const Rules = preload("res://game/combat/combat_rules.gd")
const State = Actor.State

const STEP := 1.0 / 60.0
const GRAVITY := 25.0
const BUFFER_TICKS := 9
## A dodge waits longer: it has to outlast the part of a heavy blow that cannot be cancelled.
const DODGE_BUFFER_TICKS := 14
## A follow-up this late after a move has ended still continues the string.
const LATE_LINK_TICKS := 12
const LATE_LINKS := ["light1", "light2", "launcher", "air_light1", "air_light2"]
const ULTIMATE_CHORD := 5
const HERO_SPEED := Vector2(4.7, 3.5)
const DODGE_TICKS := 13
const DODGE_INVULNERABLE := 13
const DODGE_REST := 7
const DODGE_SPEED := 10.8
const PERFECT_DODGE_WINDOW := 10
const DODGE_COOLDOWN := 16
const CHARGE_READY := 24
const CHARGE_TAP := 11
const PERFECT_SHUTTER := 15
## The first instant of the blow itself still counts for the camera.
const LATE_SHUTTER := 4
const BREAK_FREE_PRESSES := 5
## The same big blow this often in a row and everybody in the fight sees it coming.
const READ_AFTER := 3
const READ_MEMORY := 240
const FREEZE_TICKS := 72
const STAGGER_TICKS := 165
const CRITICAL_TICKS := 190
const COMBO_TICKS := 150
const TEMPO_COMBO := 15
const MAX_ATTACKERS := 2
const LOCK_RANGE := Vector2(3.6, 1.7)
const FINISHER_RANGE := Vector2(2.6, 1.5)
const DISMANTLE_TICKS := 50
const EVIDENCE_TICKS := 44
const HP := 100.0
const FILM_CAP := 3
const POWER_FULL := 100.0
const LIGHTLESS_TICKS := 240

signal finished

var tick := 0
var hero: Actor
## Enemies in play; the dead leave the list once their exit has been shown.
var foes: Array[Actor] = []
var shots: Array[Marks.Shot] = []
var zones: Array[Marks.Zone] = []
var decoy: Marks.Decoy
var rule: Rules
var half := Vector2(8.6, 2.3)
## Things that happened since the stage last asked; see drain_events().
var events: Array[Dictionary] = []
var over := false
var won := false

# --- this fight's resources and tallies ---------------------------------------------
var exposures := FILM_CAP
var exposure_cap := FILM_CAP
var power := 0.0
var combo := 0
var combo_ticks := 0
var max_combo := 0
var hits_taken := 0
var damage_taken := 0.0
var parts := 0
var film := 0
var evidence := 0
var dismantled := 0
var perfects := 0
var verbs: Dictionary = {}
var bullet_time := 0
var lightless := 0
var wave := 0
var waves: Array = []
var wave_pause := 0

# --- options ------------------------------------------------------------------------
var modules: Dictionary = {}
var half_damage := false
var long_warning := false
var auto_combo := false
var par_seconds := 40.0
var foe_strength := 1.0
## Bounty modifiers: fast_foes, no_film, glass, armoured.
var twists: Dictionary = {}
## The bench: nothing dies, nothing ends.
var practice := false
## Practice opponents that do swing, so dodges and the camera can be tried.
var spar := false

# --- input --------------------------------------------------------------------------
var stick := Vector2.ZERO
var heavy_held := false
var light_held := false
var _buffer := ""
var _buffer_age := 99
## Pressed while a dodge was still waiting for its moment; comes right after it.
var _after_dodge := ""
var _late_from := ""
var _habit := ""
var _habit_count := 0
var _habit_tick := 0
var _habit_new := false
var _late_left := 0
var _light_age := 99
var _heavy_age := 99
var _dodges := 1
var _dodge_wait := 0
var _dodge_paid := false
var _sure_break := false
var _perfect_given := false
var _caught: Array[Marks.Shot] = []
var _relaunch := 0
var _air_used := false
var _finish_kind := ""
var _finish_target: Actor
var _mash := 0
var _attack_gap := 0
var _next_id := 1
var _brain: Brain
var _auto_step := 0
var _rng := RandomNumberGenerator.new()


func setup(encounter: Dictionary, loadout: Dictionary = {}) -> void:
	_rng.seed = int(encounter.get("seed", 7411))
	for id: Variant in loadout.get("modules", []): modules[str(id)] = true
	half_damage = bool(loadout.get("half_damage", false))
	long_warning = bool(loadout.get("long_warning", false))
	auto_combo = bool(loadout.get("auto_combo", false))
	practice = bool(encounter.get("practice", false))
	spar = practice and bool(encounter.get("spar", false))
	if practice: power = float(encounter.get("power", 0.0))
	par_seconds = float(encounter.get("par", 40.0))
	foe_strength = float(encounter.get("strength", 1.0))
	for twist: Variant in encounter.get("twists", []): twists[str(twist)] = true
	half = encounter.get("half", half)
	exposure_cap = FILM_CAP + (2 if has("longroll") else 0)
	if has("twostep"): _dodges = 2
	exposures = exposure_cap if has("longroll") else mini(2, exposure_cap)
	if twists.has("no_film"): exposures = 0
	hero = _actor("dummy")
	hero.hero = true
	hero.kind = "hero"
	hero.height = 1.8
	hero.radius = 0.36
	hero.hp_max = HP
	hero.hp = HP
	hero.pos = Vector3(-3.4, 0, 0.2)
	hero.last = hero.pos
	_brain = Brain.new(self)
	rule = Rules.of(self, str(encounter.get("rule", "")))
	waves = encounter.get("waves", [])
	wave = 0
	_open_wave(true)
	rule.begin()
	match str(encounter.get("opening", "")):
		"sneak":
			hero.pos.x = -1.6
			hero.last = hero.pos
			for foe in foes: _break_poise(foe, 1)
		"caught":
			for foe in foes: foe.rest = mini(foe.rest, 18)


## The brain and the rule point back at the model; let go of them when done.
func dispose() -> void:
	_brain.model = null
	rule.model = null


func has(id: String) -> bool:
	return modules.has(id)


func seconds() -> float:
	return float(tick) * STEP


func rand() -> float:
	return _rng.randf()


func say(kind: String, at: Vector3, more: Dictionary = {}) -> void:
	more["kind"] = kind
	more["at"] = at
	events.append(more)


## Hands the stage everything that happened since the last call.
func drain_events() -> Array[Dictionary]:
	var out := events
	events = []
	return out


# --- buttons ------------------------------------------------------------------------

## A button went down. Presses wait BUFFER_TICKS for the first legal moment.
func press(verb: String) -> void:
	if over: return
	_mash += 1
	var waiting := _wants("dodge") and _can_dodge()
	if verb == "light": _light_age = 0
	elif verb == "heavy": _heavy_age = 0
	if _light_age <= ULTIMATE_CHORD and _heavy_age <= ULTIMATE_CHORD and ultimate_ready():
		_buffer = "ultimate"
	elif waiting and verb != "dodge":
		_after_dodge = verb
		return
	else:
		_buffer = verb
	_after_dodge = ""
	_buffer_age = 0


func ultimate() -> String:
	for id: String in ["powercut", "lightless", "allflash"]:
		if has(id): return id
	return ""


func ultimate_ready() -> bool:
	return power >= POWER_FULL and not ultimate().is_empty()


# --- the step -----------------------------------------------------------------------

func step() -> void:
	if over: return
	tick += 1
	_light_age += 1
	_heavy_age += 1
	_keep_last()
	if auto_combo and light_held and not _fresh(): _auto_press()
	_step_hero()
	if bullet_time > 0: bullet_time -= 1
	if lightless > 0:
		lightless -= 1
		if lightless == 0: say("lights_on", hero.pos)
	if _attack_gap > 0: _attack_gap -= 1
	# Bullet time and the dark make the others three times slower, never the hero.
	var others := (bullet_time <= 0 and lightless <= 0) or tick % 3 == 0
	if others:
		_brain.assign_tokens()
		for foe in foes: _step_foe(foe)
		_step_zones()
		rule.step()
	_step_shots(others)
	_separate()
	if combo_ticks > 0 and hero.state != State.FINISH:
		combo_ticks -= 1
		if combo_ticks == 0:
			if combo >= 5: say("combo_end", hero.pos, {"count": combo})
			combo = 0
	if decoy != null:
		decoy.life -= 1
		if decoy.life <= 0: decoy = null
	for index in range(foes.size() - 1, -1, -1):
		if foes[index].state == State.GONE: foes.remove_at(index)
	_check_end()


func _keep_last() -> void:
	hero.last = hero.pos
	for foe in foes: foe.last = foe.pos
	for shot in shots: shot.last = shot.pos


func _check_end() -> void:
	if practice: return
	if hero.hp <= 0.0 and hero.state == State.DOWN and hero.t > 34:
		over = true
		won = false
		say("lost", hero.pos)
		finished.emit()
		return
	if hero.hp <= 0.0 or not _wave_clear(): return
	if wave < waves.size():
		wave_pause += 1
		if wave_pause > 30 and hero.state != State.FINISH: _open_wave(false)
	elif hero.state != State.FINISH:
		wave_pause += 1
		if wave_pause > 40:
			over = true
			won = true
			say("won", hero.pos)
			finished.emit()


func _wave_clear() -> bool:
	for foe in foes:
		if not foe.fake: return false
	return true


func _open_wave(first: bool) -> void:
	wave_pause = 0
	if wave >= waves.size(): return
	var kinds: Array = waves[wave]
	wave += 1
	for index in range(kinds.size()):
		var side := 1 if index % 2 == 0 else -1
		if first: side = 1
		var foe := add_foe(str(kinds[index]), Vector3((3.0 + index * 1.35) * side + (0.0 if first else hero.pos.x * 0.3), 0, _lane(index, kinds.size())))
		foe.rest = 22 + index * 22
	if not first: say("wave", hero.pos, {"wave": wave})


func _lane(index: int, count: int) -> float:
	return 0.0 if count <= 1 else lerpf(-1.3, 1.3, float(index) / float(count - 1))


func _actor(kind: String) -> Actor:
	var actor := Actor.new()
	actor.setup(kind)
	actor.id = _next_id
	_next_id += 1
	return actor


func add_foe(kind: String, at: Vector3, fake := false) -> Actor:
	var foe := _actor(kind)
	var tough := foe_strength * (0.62 if twists.has("glass") else 1.0)
	foe.hp_max *= tough
	foe.hp = foe.hp_max
	if not foe.boss() and not practice: foe.poise_max *= 1.12 * sqrt(foe_strength)
	foe.poise = foe.poise_max
	if twists.has("armoured") and not foe.boss():
		foe.poise_max *= 1.5
		foe.poise = foe.poise_max
	foe.pos = Vector3(clampf(at.x, -half.x + 0.4, half.x - 0.4), foe.hover(), clampf(at.z, -half.y, half.y))
	foe.last = foe.pos
	foe.facing = -1 if foe.pos.x > hero.pos.x else 1
	foe.side = 1 if foe.pos.x > hero.pos.x else -1
	foe.sway = rand() * TAU
	foe.fake = fake
	foe.set_state(State.FREE if fake or practice else State.SPAWN)
	foes.append(foe)
	if not fake: say("spawn", foe.pos, {"id": foe.id, "foe": foe.kind})
	return foe


# --- hero ---------------------------------------------------------------------------

func _step_hero() -> void:
	if hero.stop > 0:
		hero.stop -= 1
		return
	_buffer_age += 1
	hero.t += 1
	if hero.iframes > 0: hero.iframes -= 1
	if hero.slowed > 0: hero.slowed -= 1
	if _dodge_wait > 0:
		_dodge_wait -= 1
		if _dodge_wait == 0: _dodges = 2 if has("twostep") else 1
	match hero.state:
		State.FREE: _hero_free()
		State.CHARGE: _hero_charge()
		State.MOVE: _hero_move()
		State.DODGE: _hero_dodge()
		State.HURT:
			_drift(hero, 0.86)
			if hero.t > 8 and _wants("dodge") and _can_dodge():
				_use_buffer()
				_start_dodge()
			elif hero.t >= 19: hero.set_state(State.FREE)
		State.AIR:
			_fall(hero)
			if hero.pos.y <= 0.0:
				if hero.hp <= 0.0 or not _air_used:
					hero.set_state(State.DOWN)
					say("fall", hero.pos, {"hero": true})
				else:
					hero.set_state(State.FREE)
			elif _air_used: _hero_air_actions()
		State.DOWN:
			_drift(hero, 0.8)
			if hero.hp > 0.0 and (hero.t >= 24 or (hero.t > 9 and _buffer_age < BUFFER_TICKS)):
				hero.set_state(State.RISE)
				hero.iframes = 34
		State.RISE:
			if hero.t >= 13: hero.set_state(State.FREE)
		State.HELD:
			if not _is_held():
				# Whoever had him was broken by something else.
				hero.hold = 0
				hero.iframes = 24
				hero.set_state(State.FREE)
			elif _mash >= BREAK_FREE_PRESSES and hero.hold > 6:
				hero.hold = 0
				hero.iframes = 24
				hero.set_state(State.FREE)
				say("broke_free", hero.pos)
				for foe in foes:
					if foe.attack.get("kind", "") == "grab" and foe.state == State.ATTACK: _flinch(foe, 40, 5.0, -foe.facing)
		State.FINISH: _hero_finisher()
	if hero.state not in [State.AIR, State.MOVE, State.DOWN, State.HURT] and hero.pos.y > 0.0: hero.pos.y = maxf(0.0, hero.pos.y - 0.4)
	_bound(hero)


func _hero_free() -> void:
	var pace := HERO_SPEED * (0.55 if hero.slowed > 0 else 1.0) * rule.hero_pace()
	var goal := Vector2(stick.x * pace.x, stick.y * pace.y)
	var now := Vector2(hero.vel.x, hero.vel.z).move_toward(goal, 62.0 * STEP if goal != Vector2.ZERO else 80.0 * STEP)
	hero.vel = Vector3(now.x, 0, now.y)
	hero.pos += hero.vel * STEP
	if absf(stick.x) > 0.25: hero.facing = 1 if stick.x > 0.0 else -1
	if not _try_late(): _try_action("")


## A press that comes just after the move has ended still continues its string.
func _try_late() -> bool:
	if _late_left <= 0: return false
	_late_left -= 1
	return _try_action(_late_from)


func _is_held() -> bool:
	for foe in foes:
		if foe.state == State.ATTACK and foe.hold > 0 and foe.attack.get("kind", "") == "grab": return true
	return false


## Runs the buffered press if the current situation allows it. `after` is the
## move being cancelled ("" when standing free).
func _try_action(after: String) -> bool:
	if not _fresh(): return false
	var verb := _buffer
	var chain: Dictionary = HeroMoves.MOVES[after].chain if HeroMoves.MOVES.has(after) else {}
	match verb:
		"ultimate":
			if not ultimate_ready():
				_buffer = "heavy"
				return _try_action(after)
			_use_buffer()
			_fire_ultimate()
			return true
		"dodge":
			if not _can_dodge(): return false
			_use_buffer()
			_start_dodge()
			return true
		"shutter":
			var witness := _finisher_target()
			_use_buffer()
			if witness != null: _start_finisher("evidence", witness)
			else: start_move("shutter")
			return true
		"heavy":
			var wreck := _finisher_target()
			if wreck != null:
				_use_buffer()
				_start_finisher("dismantle", wreck)
				return true
			if chain.has("heavy"):
				_use_buffer()
				start_move(str(chain.heavy))
				return true
			if not after.is_empty(): return false
			_use_buffer()
			_aim_hero()
			hero.set_state(State.CHARGE)
			hero.charge = 0
			return true
		"light":
			if auto_combo:
				var easy := _finisher_target()
				if easy != null:
					_use_buffer()
					_start_finisher("dismantle", easy)
					return true
			if chain.has("light"):
				_use_buffer()
				var next := str(chain.light)
				if next == "chase":
					_chase()
					return true
				start_move(next)
				return true
			if not after.is_empty(): return false
			_use_buffer()
			start_move("light1")
			return true
	return false


func _use_buffer() -> void:
	_buffer = ""
	_buffer_age = 99


func _fresh() -> bool:
	return not _buffer.is_empty() and _buffer_age <= (DODGE_BUFFER_TICKS if _buffer in ["dodge", "ultimate"] else BUFFER_TICKS)


func _wants(verb: String) -> bool:
	return _buffer == verb and _fresh()


## Holding light with the auto combo assist plays a varied string by itself.
func _auto_press() -> void:
	const SCRIPT := ["light", "light", "heavy", "light", "light", "heavy", "light", "light", "light"]
	if hero.state in [State.FREE, State.MOVE, State.AIR]:
		if hero.state == State.FREE: _auto_step = 0
		var verb: String = SCRIPT[_auto_step % SCRIPT.size()]
		press(verb)
		_buffer_age = 0
	else:
		_auto_step = 0


## The soft lock-on: the best foe near the way the stick points, else nearest.
func _lock_target(reach := LOCK_RANGE) -> Actor:
	var best: Actor = null
	var best_score := INF
	for foe in foes:
		if foe.state in [State.GONE, State.HELD]: continue
		var rel := foe.pos - hero.pos
		if absf(rel.x) > reach.x or absf(rel.z) > reach.y: continue
		var score := absf(rel.x) + absf(rel.z) * 1.4 + (1.5 if foe.fake else 0.0)
		if absf(stick.x) > 0.25 and signf(rel.x) != signf(stick.x) and absf(rel.x) > 0.3: score += 6.0
		elif signf(rel.x) != float(hero.facing) and absf(rel.x) > 0.3: score += 1.2
		if foe.state in [State.DOWN, State.RISE]: score += 2.5
		if score < best_score:
			best_score = score
			best = foe
	return best


func _aim_hero() -> Actor:
	var target := _lock_target()
	if target != null and absf(target.pos.x - hero.pos.x) > 0.12: hero.facing = 1 if target.pos.x > hero.pos.x else -1
	elif absf(stick.x) > 0.25: hero.facing = 1 if stick.x > 0.0 else -1
	return target


func start_move(id: String) -> void:
	var move: Dictionary = HeroMoves.MOVES[id]
	var target := _aim_hero()
	hero.move_id = id
	hero.move = move
	hero.struck.clear()
	hero.landed = false
	_late_left = 0
	_habit_new = true
	hero.set_state(State.MOVE)
	if auto_combo: _auto_step += 1
	if not practice: verbs[id] = int(verbs.get(id, 0)) + 1
	var window: Array = move.step
	var span := maxf(1.0, float(int(window[1]) - int(window[0])))
	hero.step_speed = 0.0
	hero.step_z = 0.0
	if bool(move.get("pierces", false)):
		hero.step_speed = float(window[2])
		if target != null: hero.step_z = clampf(target.pos.z - hero.pos.z, -0.9, 0.9) / (span * STEP)
	elif float(window[2]) > 0.0:
		if target != null:
			var gap := absf(target.pos.x - hero.pos.x) - float(move.ideal) - target.radius * 0.5
			hero.step_speed = clampf(gap / (span * STEP), -1.5, float(window[2]))
			hero.step_z = clampf(target.pos.z - hero.pos.z, -0.75, 0.75) / (span * STEP)
		else:
			hero.step_speed = float(window[2]) * 0.34
	hero.vel.x = 0.0
	hero.vel.z = 0.0
	if bool(move.get("air", false)):
		_air_used = true
		hero.vel.y = maxf(float(move.get("float", 2.0)), 0.0) if id != "slam" else 5.5
	if id == "shutter": say("shutter_open", hero.pos)
	say("swing", hero.pos, {"move": id, "facing": hero.facing})


func _move_speed_scale() -> int:
	return 2 if has("tempo") and combo >= TEMPO_COMBO and (hero.move_id.begins_with("light") or hero.move_id.begins_with("air_light")) else 1


func _hero_move() -> void:
	var move := hero.move
	# Refit 超轉: two clock ticks in one step for every other step.
	var paces := 1.0
	if _move_speed_scale() == 2 and tick % 2 == 0:
		hero.t += 1
		paces = 2.0
	var id := hero.move_id
	var window: Array = move.step
	if hero.t >= int(window[0]) and hero.t <= int(window[1]):
		# A quicker step still covers the whole distance.
		hero.pos.x += hero.step_speed * float(hero.facing) * STEP * paces
		hero.pos.z += hero.step_z * STEP * paces
	var in_air := bool(move.get("air", false))
	if in_air and id != "slam": _fall(hero)
	elif not in_air and hero.pos.y > 0.0: _fall(hero)
	var first := int(move.startup) + 1
	var last := int(move.startup) + int(move.active)
	if id == "slam":
		_hero_slam()
		return
	if id == "shutter":
		if hero.t == first: _flash()
	elif hero.t >= first and hero.t <= last: _hero_strike()
	if hero.state != State.MOVE or hero.move_id != id: return
	if hero.t >= 2 and _wants("ultimate") and ultimate_ready() and _try_action(id): return
	if hero.landed or hero.t > last:
		if hero.t >= int(move.link) and _try_action(id): return
	if hero.t >= int(move.dodge) and _wants("dodge") and _try_action(id): return
	if in_air and hero.pos.y <= 0.0 and hero.t > 6:
		_land()
		return
	if hero.t >= HeroMoves.total(move):
		if LATE_LINKS.has(id):
			_late_from = id
			_late_left = LATE_LINK_TICKS
		if hero.pos.y > 0.0: hero.set_state(State.AIR)
		else: hero.set_state(State.FREE)


func _hero_air_actions() -> void:
	if _try_late(): return
	if _wants("heavy"):
		_use_buffer()
		start_move("slam")
	elif _wants("light") and _relaunch > 0:
		_relaunch -= 1
		_use_buffer()
		start_move("air_light1")
	elif _wants("dodge") and _can_dodge():
		_use_buffer()
		_start_dodge()


func _land() -> void:
	hero.pos.y = 0.0
	hero.vel = Vector3.ZERO
	_air_used = false
	say("land", hero.pos)
	hero.set_state(State.FREE)
	_try_action("")


## Launcher into light: jump after the launched foe and carry on up there.
func _chase() -> void:
	var target: Actor = null
	for foe in foes:
		if foe.state == State.AIR and absf(foe.pos.x - hero.pos.x) < 3.4 and absf(foe.pos.z - hero.pos.z) < 1.6:
			if target == null or foe.pos.y > target.pos.y: target = foe
	if target == null:
		start_move("light1")
		return
	hero.facing = 1 if target.pos.x >= hero.pos.x else -1
	start_move("air_light1")
	hero.pos.y = maxf(hero.pos.y, 0.35)
	hero.vel.y = clampf((target.pos.y + target.vel.y * 0.12 - hero.pos.y) / 0.13, 5.0, 11.0)
	hero.step_z = clampf(target.pos.z - hero.pos.z, -1.4, 1.4) / 0.1
	hero.step_speed = clampf((absf(target.pos.x - hero.pos.x) - 0.85) / 0.1, -2.0, 14.0)
	say("chase", hero.pos)


func _hero_slam() -> void:
	var move := hero.move
	if hero.t <= int(move.startup):
		hero.vel.y = 1.4
		hero.pos.y += hero.vel.y * STEP
		return
	if not hero.landed:
		hero.vel.y = -24.0
		hero.pos.y += hero.vel.y * STEP
		# Whoever is in the air under the blade comes down with it.
		for foe in foes:
			if foe.state == State.AIR and absf(foe.pos.x - hero.pos.x) < 1.7 and absf(foe.pos.z - hero.pos.z) < 1.1:
				foe.vel = Vector3(0, -24.0, 0)
		if hero.pos.y <= 0.0:
			hero.pos.y = 0.0
			hero.landed = true
			hero.t = int(move.startup) + 1
			_air_used = false
			say("slam", hero.pos)
			_hero_strike()
		return
	# Refit 再追: the bounce can be followed a second time.
	if hero.t > int(move.startup) + 3 and _relaunch > 0 and _wants("light") and _bounced() != null:
		_relaunch -= 1
		_use_buffer()
		_chase()
		return
	if hero.t >= int(move.startup) + int(move.link) and _try_action("slam"): return
	if hero.t >= int(move.startup) + int(move.recovery): hero.set_state(State.FREE)


func _bounced() -> Actor:
	for foe in foes:
		if foe.state == State.AIR and foe.pos.y > 0.2 and absf(foe.pos.x - hero.pos.x) < 3.0: return foe
	return null


func _hero_charge() -> void:
	hero.charge += 1
	_drift(hero, 0.8)
	if absf(stick.x) > 0.4: hero.facing = 1 if stick.x > 0.0 else -1
	if hero.charge == CHARGE_READY: say("charged", hero.pos)
	# Both buttons together often arrive heavy first.
	if _wants("ultimate") and ultimate_ready() and _try_action(""): return
	if _wants("dodge") and _can_dodge():
		_use_buffer()
		_start_dodge()
		return
	if heavy_held and hero.charge < 150: return
	var strength := hero.charge
	if strength >= CHARGE_READY:
		start_move("charge")
	else:
		start_move("heavy")
		# A tap keeps the raw startup: the wind-up already counts.
		hero.t = clampi(strength, 0, 5)


# --- dodge --------------------------------------------------------------------------

func _can_dodge() -> bool:
	return _dodges > 0 and hero.state not in [State.HELD, State.FINISH, State.DOWN]


func _start_dodge() -> void:
	_dodges -= 1
	_dodge_wait = DODGE_COOLDOWN + DODGE_TICKS + DODGE_REST if not has("twostep") else 58
	_perfect_given = false
	_dodge_paid = false
	_late_left = 0
	if not _after_dodge.is_empty():
		_buffer = _after_dodge
		_buffer_age = 0
		_after_dodge = ""
	hero.struck.clear()
	var way := stick
	if way.length() < 0.25: way = Vector2(-hero.facing, 0)
	hero.dodge_dir = way.normalized()
	# A dodge is always a full step, but depth is foreshortened like walking.
	hero.dodge_dir.y *= 0.72
	if has("wallkick") and absf(hero.dodge_dir.x) > 0.5:
		var ahead := hero.pos.x + signf(hero.dodge_dir.x) * 0.9
		if absf(ahead) >= half.x - 0.35:
			hero.facing = -int(signf(hero.dodge_dir.x))
			start_move("wall_kick")
			# Always off the wall, even when the nearest foe stands against it.
			hero.facing = -int(signf(hero.dodge_dir.x))
			hero.iframes = 14
			hero.pos.y = maxf(hero.pos.y, 0.3)
			hero.vel.y = 6.4
			say("wall_kick", hero.pos)
			return
	if hero.pos.y > 0.0:
		hero.vel.y = 1.5
	hero.iframes = DODGE_INVULNERABLE
	hero.set_state(State.DODGE)
	if not practice: verbs["dodge"] = int(verbs.get("dodge", 0)) + 1
	say("dodge", hero.pos, {"dir": hero.dodge_dir})


func _hero_dodge() -> void:
	var ease := 1.0 if hero.t <= 9 else clampf(1.0 - float(hero.t - 9) / 8.0, 0.0, 1.0)
	hero.pos.x += hero.dodge_dir.x * DODGE_SPEED * ease * STEP
	hero.pos.z += hero.dodge_dir.y * DODGE_SPEED * ease * STEP
	if hero.pos.y > 0.0: _fall(hero)
	if has("afterimage") and decoy == null and not _dodge_paid:
		for foe in foes:
			if foe.threatening() and Vector2(foe.pos.x - hero.pos.x, foe.pos.z - hero.pos.z).length() < foe.radius + 0.55:
				_dodge_paid = true
				decoy = Marks.Decoy.new()
				decoy.pos = Vector3(hero.pos.x, 0, hero.pos.z)
				decoy.facing = hero.facing
				say("decoy", hero.pos)
				break
	if hero.t >= 4 and _wants("light"):
		_use_buffer()
		if absf(hero.dodge_dir.x) > 0.2: hero.facing = 1 if hero.dodge_dir.x > 0.0 else -1
		var target := _lock_target(Vector2(4.6, 1.8))
		if target != null: hero.facing = 1 if target.pos.x > hero.pos.x else -1
		start_move("dash_slash")
		return
	if hero.t >= 8 and _fresh() and _buffer in ["heavy", "shutter", "ultimate", "dodge"]:
		if _buffer != "dodge" or _dodges > 0:
			hero.pos.y = maxf(0.0, hero.pos.y)
			if _try_action(""): return
	if hero.t >= DODGE_TICKS + DODGE_REST:
		if hero.pos.y > 0.0: hero.set_state(State.AIR)
		else: hero.set_state(State.FREE)


## The blow would have landed: pay the timing once per dodge.
func _perfect_dodge() -> void:
	if _perfect_given or hero.state != State.DODGE or hero.t > PERFECT_DODGE_WINDOW: return
	_perfect_given = true
	perfects += 1
	bullet_time = maxi(bullet_time, 42)
	_gain_power(14.0)
	if has("counter"): _sure_break = true
	say("perfect_dodge", hero.pos)


# --- hero blows ---------------------------------------------------------------------

func _hero_strike() -> void:
	var move := hero.move
	var sweep := hero.move_id == "light3" and has("sweep")
	for foe in foes:
		if hero.struck.has(foe.id) or not _hittable(foe): continue
		if not _in_reach(foe, move, sweep): continue
		if foe.state == State.DOWN and not bool(move.get("grounded_ok", false)): continue
		hero.struck.append(foe.id)
		_hit_foe(foe, move, hero.move_id)
	if bool(move.get("breaks", false)) or bool(move.get("slams", false)) or hero.move_id in ["light3", "dash_slash"]:
		rule.hero_blow(hero.pos + Vector3(hero.facing * 1.0, 0, 0), 1.3)
	if has("batter") and hero.move_id == "charge":
		for shot in shots:
			if not shot.turned and absf(shot.pos.x - hero.pos.x) < 3.0 and absf(shot.pos.z - hero.pos.z) < 1.4: _turn_shot(shot, 1.8)
	else:
		# Any clean swing at a light shot knocks it out of the air.
		for shot in shots:
			if shot.turned or shot.heavy or shot.dead: continue
			if absf(shot.pos.x - hero.pos.x - hero.facing * 0.8) < 1.0 and absf(shot.pos.z - hero.pos.z) < 0.7:
				shot.dead = true
				say("shot_cut", shot.pos)


func _hittable(foe: Actor) -> bool:
	return foe.state not in [State.GONE, State.HELD, State.SPAWN] and (foe.iframes <= 0 or foe.breakable())


func _in_reach(foe: Actor, move: Dictionary, sweep: bool) -> bool:
	var rel := foe.pos - hero.pos
	var along := rel.x * float(hero.facing)
	var reach: Array = move.reach
	var near := float(reach[0]) if not sweep else -2.3
	var far := float(reach[1]) + (0.4 if sweep else 0.0)
	if along < near - foe.radius or along > far + foe.radius: return false
	if absf(rel.z) > float(move.depth) * (1.35 if sweep else 1.0) + foe.radius * 0.5: return false
	var span: Array = move.height
	return foe.pos.y + foe.height > hero.pos.y + float(span[0]) and foe.pos.y < hero.pos.y + float(span[1])


func _hit_foe(foe: Actor, move: Dictionary, id: String) -> void:
	hero.landed = true
	var weight := str(move.weight)
	var breaks := bool(move.get("breaks", false))
	if foe.fake:
		_break_double(foe)
		return
	var front := (hero.pos.x - foe.pos.x) * float(foe.facing) > 0.0
	var guarding := bool(foe.body.get("guard", false)) and front and foe.guard_down <= 0 and foe.state in [State.FREE, State.WARN] and not bool(move.get("slams", false))
	if guarding and not breaks and not _sure_break:
		foe.poise -= float(move.poise) * 0.35
		_stop_both(foe, 2)
		hero.vel.x = -float(hero.facing) * 2.0
		say("block", _contact(foe), {"id": foe.id, "dir": hero.facing})
		if foe.poise <= 0.0: _break_poise(foe)
		return
	if guarding:
		foe.guard_down = 260
		say("guard_open", _contact(foe), {"id": foe.id, "dir": hero.facing})
	var damage := float(move.damage) * rule.hero_damage(foe)
	var poise := float(move.poise) * (1.35 if guarding else 1.0)
	if foe.buffed > 0:
		damage *= 0.5
		poise *= 0.5
	if foe.state == State.FROZEN:
		if has("latent"):
			foe.frozen_store += damage * 1.35
			damage = 0.0
		else: damage *= 1.25
	var lift := float(move.lift)
	if _reads(foe, id, weight):
		# He has seen this one: it still hurts, but he keeps his feet and swings back.
		damage *= 0.75
		poise *= 0.4
		lift = 0.0
		foe.armour_ticks = maxi(foe.armour_ticks, 50)
		foe.rest = 0
	if _sure_break:
		_sure_break = false
		poise = 9999.0
	var stop := int(move.stop)
	_count_hit(weight)
	_gain_power(4.0 if weight == "light" else 7.0)
	_stop_both(foe, stop)
	say("hit", _contact(foe), {"id": foe.id, "weight": weight, "dir": hero.facing, "move": id, "damage": damage, "critical": foe.breakable()})
	if has("slipstream") and id == "dash_slash":
		_dodges = maxi(_dodges, 1)
		_dodge_wait = maxi(_dodge_wait, 1)
	var way := float(hero.facing)
	# The full sweep throws those behind the hero backwards, not through him.
	if id == "light3" and has("sweep") and (foe.pos.x - hero.pos.x) * way < -0.3: way = -way
	_apply_blow(foe, damage, poise, float(move.push) * way, lift, int(move.stun), move)


## The same big blow again and again, on one foe or on the next: from the third
## swing on they expect it. Any other big blow makes them forget.
func _reads(foe: Actor, id: String, weight: String) -> bool:
	if practice or weight == "light" or foe.breakable() or foe.state == State.FROZEN: return false
	if _habit_new:
		_habit_new = false
		if _habit != id or tick - _habit_tick > READ_MEMORY: _habit_count = 0
		_habit = id
		_habit_tick = tick
		_habit_count += 1
		if _habit_count == READ_AFTER: say("read", _contact(foe), {"id": foe.id})
	return _habit_count >= READ_AFTER


func _contact(foe: Actor) -> Vector3:
	return Vector3(foe.pos.x - signf(foe.pos.x - hero.pos.x) * foe.radius * 0.5, foe.pos.y + foe.height * 0.55, foe.pos.z + 0.05)


func _stop_both(foe: Actor, stop: int) -> void:
	hero.stop = maxi(hero.stop, stop)
	foe.stop = maxi(foe.stop, stop + 1)


func _count_hit(weight: String) -> void:
	combo += 1
	max_combo = maxi(max_combo, combo)
	combo_ticks = COMBO_TICKS + (20 if weight != "light" else 0)
	if has("tempo") and combo == TEMPO_COMBO: say("tempo", hero.pos)
	if combo % 12 == 0 and not twists.has("no_film"): _gain_exposure(1)


func _gain_power(amount: float) -> void:
	if ultimate().is_empty(): return
	var before := power
	power = minf(POWER_FULL, power + amount)
	if before < POWER_FULL and power >= POWER_FULL: say("power_full", hero.pos)


func _gain_exposure(count: int) -> void:
	exposures = mini(exposure_cap, exposures + count)


## Damage, balance, flinch and launch for a foe, from any source.
func _apply_blow(foe: Actor, damage: float, poise: float, push: float, lift: float, stun: int, move: Dictionary = {}) -> void:
	foe.since_hit = 0
	if practice: foe.hp = foe.hp_max
	foe.hp -= damage
	if foe.breakable():
		foe.vel.x = push * 0.25
		return
	foe.poise -= poise * (1.0 if not foe.sturdy() or float(lift) < 8.0 else 1.4)
	if foe.hp <= 0.0:
		_kill_or_critical(foe, push, lift)
		return
	if foe.poise <= 0.0 and foe.state != State.AIR and (not foe.airborne() or foe.hover() > 0.0):
		_break_poise(foe)
		foe.vel.x = push * 0.3
		return
	if foe.state == State.FROZEN: return
	var launch := lift > 0.0 and not foe.sturdy() and foe.buffed <= 0
	if foe.state == State.AIR or launch:
		if not launch and foe.state != State.AIR: return
		_release(foe)
		foe.juggle += 1
		var weightless := lift if lift > 0.0 else 3.6
		foe.vel = Vector3(push / maxf(0.8, foe.mass), weightless / sqrt(maxf(0.8, foe.mass)) * maxf(0.55, 1.0 - 0.045 * foe.juggle), 0)
		if foe.state != State.AIR: foe.set_state(State.AIR)
		else: foe.t = 0
		return
	if _shrugs(foe):
		foe.vel.x += push * 0.12
		return
	foe.grounded_hits += 1
	if foe.grounded_hits >= 6:
		# Nobody stays pinned for ever: he steps out of the string swinging.
		foe.grounded_hits = 0
		foe.armour_ticks = 50
		foe.rest = 0
	_flinch(foe, stun, absf(push) / maxf(0.8, foe.mass), 1 if push >= 0.0 else -1)
	if bool(move.get("breaks", false)): foe.guard_down = maxi(foe.guard_down, 200)


func _shrugs(foe: Actor) -> bool:
	if foe.sturdy() or foe.buffed > 0 or foe.armour_ticks > 0 or foe.hover() > 0.0 and foe.state == State.WARN and foe.warn_left() < 8: return true
	return bool(foe.attack.get("armour", false)) and foe.state in [State.WARN, State.ATTACK]


func _flinch(foe: Actor, stun: int, push: float, way: int) -> void:
	_release(foe)
	foe.vel = Vector3(push * way, 0, 0)
	foe.hold = stun
	foe.set_state(State.HURT)


func _break_poise(foe: Actor, first := 0) -> void:
	if foe.state == State.FROZEN and foe.frozen_store > 0.0:
		# Losing balance ends the still: what the picture owes is paid now.
		var owed := foe.frozen_store
		foe.frozen_store = 0.0
		say("latent_burst", foe.pos + Vector3(0, foe.height * 0.5, 0), {"id": foe.id, "damage": owed})
		if not practice: foe.hp = maxf(0.0, foe.hp - owed)
		if foe.hp <= 0.0:
			_go_critical(foe)
			return
	_release(foe)
	if foe.hover() > 0.0 and foe.pos.y > 0.3 and foe.state != State.AIR:
		# A flying one drops first and kneels where it lands.
		foe.poise = 0.0
		foe.since_hit = 0
		foe.vel = Vector3(0, 1.5, 0)
		foe.set_state(State.AIR)
		return
	foe.poise = foe.poise_max
	foe.vel = Vector3.ZERO
	foe.pos.y = 0.0
	foe.stagger_ticks = STAGGER_TICKS + first * 40
	foe.set_state(State.STAGGER)
	_drop_zones(foe)
	say("stagger", foe.pos, {"id": foe.id})


## Out of health: he kneels with the lens open, and the hero chooses.
func _kill_or_critical(foe: Actor, push: float, lift: float) -> void:
	if practice:
		foe.hp = foe.hp_max
		return
	foe.hp = 0.0
	if foe.state == State.AIR or (lift > 2.0 and not foe.sturdy()):
		_release(foe)
		foe.vel = Vector3(push * 0.7, maxf(4.0, lift * 0.7), 0)
		foe.set_state(State.AIR)
		return
	_go_critical(foe)


func _go_critical(foe: Actor) -> void:
	_release(foe)
	foe.pos.y = 0.0
	foe.vel = Vector3.ZERO
	foe.set_state(State.CRITICAL)
	_drop_zones(foe)
	say("critical", foe.pos, {"id": foe.id})
	if foe.boss():
		for other in foes:
			if other != foe and other.alive() and other.state != State.CRITICAL:
				if other.fake: other.set_state(State.GONE)
				else: _collapse(other)


## Gives the attack token back and forgets the attack, floor marks included: a
## blow that was interrupted never goes off on its own.
func _release(foe: Actor) -> void:
	_drop_zones(foe)
	foe.token = false
	foe.token_age = 0
	foe.attack = {}
	foe.attack_id = ""


func _drop_zones(foe: Actor) -> void:
	for zone in zones:
		if zone.owner == foe.id and not zone.live(): zone.dead = true


func _break_double(foe: Actor) -> void:
	foe.set_state(State.GONE)
	say("double_shatter", foe.pos, {"id": foe.id})
	# Shards go off where the wrong one stood.
	add_zone({"shape": "circle", "radius": 1.7, "active": 5, "damage": 12, "push": 6.0}, foe.pos, Vector2.RIGHT, Enemies.MIN_WARN, foe.id)


## A foe nobody finished: it shuts down by itself and leaves scrap.
func _collapse(foe: Actor) -> void:
	foe.set_state(State.GONE)
	parts += 1
	say("collapse", foe.pos, {"id": foe.id})


# --- shutter -------------------------------------------------------------------------

func _flash() -> void:
	var caught := false
	for foe in foes:
		if not _hittable(foe) or foe.fake: continue
		if not _in_reach(foe, hero.move, false): continue
		if _snappable(foe):
			caught = true
			_freeze(foe)
			if has("spread"):
				for other in foes:
					if other != foe and other.threatening() and not other.fake and other.state != State.STAGGER and Vector2(other.pos.x - foe.pos.x, other.pos.z - foe.pos.z).length() < 3.6: _freeze(other)
	if caught:
		perfects += 1
		_gain_power(16.0)
		verbs["perfect"] = int(verbs.get("perfect", 0)) + 1
		say("shutter_perfect", hero.pos + Vector3(hero.facing * 1.2, 1.2, 0), {"facing": hero.facing})
	elif exposures <= 0:
		say("shutter_empty", hero.pos)
		return
	else:
		exposures -= 1
		say("shutter", hero.pos + Vector3(hero.facing * 1.2, 1.2, 0), {"facing": hero.facing})
		for foe in foes:
			if not _hittable(foe) or not _in_reach(foe, hero.move, false): continue
			if foe.fake:
				_break_double(foe)
				continue
			_count_hit("light")
			_apply_blow(foe, float(hero.move.damage), float(hero.move.poise), 7.5 * hero.facing, 0.0, int(hero.move.stun))
	rule.flashed(hero.pos, hero.facing)
	for shot in shots:
		if shot.turned or shot.dead: continue
		var rel := shot.pos - hero.pos
		if rel.x * hero.facing < -0.6 or rel.x * hero.facing > 5.6 or absf(rel.z) > 1.9: continue
		if has("return"): _turn_shot(shot, 2.2)
		else:
			shot.dead = true
			say("shot_cut", shot.pos)


## How long before the blow the camera can catch it; the white frame opens a little earlier.
func shutter_window() -> int:
	return PERFECT_SHUTTER + (8 if long_warning else 0)


func _snappable(foe: Actor) -> bool:
	if foe.attack.get("kind", "feint") == "feint": return false
	return foe.state == State.WARN and foe.warn_left() <= shutter_window() or foe.state == State.ATTACK and foe.t <= LATE_SHUTTER


func _freeze(foe: Actor) -> void:
	_release(foe)
	_drop_zones(foe)
	for zone in zones:
		if zone.owner == foe.id: zone.dead = true
	foe.frozen_store = 0.0
	foe.vel = Vector3.ZERO
	foe.set_state(State.FROZEN)
	say("frozen", foe.pos, {"id": foe.id})


func _thaw(foe: Actor) -> void:
	var owed := foe.frozen_store
	foe.frozen_store = 0.0
	foe.set_state(State.HURT)
	foe.hold = 16
	if owed > 0.0:
		say("latent_burst", foe.pos + Vector3(0, foe.height * 0.5, 0), {"id": foe.id, "damage": owed})
		_apply_blow(foe, owed, owed * 0.8, 2.0 * hero.facing, 0.0, 30)
	elif foe.sturdy(): foe.set_state(State.FREE)


func _turn_shot(shot: Marks.Shot, boost: float) -> void:
	var target: Actor = null
	for foe in foes:
		if foe.threatening() and (target == null or hero.pos.distance_to(foe.pos) < hero.pos.distance_to(target.pos)): target = foe
	var way := Vector3(hero.facing, 0, 0)
	if target != null: way = Vector3(target.pos.x - shot.pos.x, target.pos.y + target.height * 0.5 - shot.pos.y, target.pos.z - shot.pos.z).normalized()
	shot.turned = true
	shot.life = 120
	shot.vel = way * maxf(9.0, shot.vel.length() * boost)
	shot.damage *= 2.4
	say("shot_turned", shot.pos)


func _fire_ultimate() -> void:
	power = 0.0
	var id := ultimate()
	hero.iframes = 40
	say("ultimate", hero.pos, {"id": id})
	verbs["ultimate"] = int(verbs.get("ultimate", 0)) + 1
	match id:
		"powercut":
			for foe in foes:
				if not foe.threatening() or foe.fake: continue
				if foe.boss():
					foe.poise -= foe.poise_max * 0.7
					if foe.poise <= 0.0: _break_poise(foe)
				else: _break_poise(foe)
		"allflash":
			for foe in foes:
				if foe.threatening() and not foe.fake:
					_freeze(foe)
					foe.t = -40
		"lightless":
			lightless = LIGHTLESS_TICKS
			for foe in foes:
				if foe.state in [State.WARN, State.ATTACK]: _flinch(foe, 24, 0.0, 1)
	for shot in shots: shot.dead = true
	start_move("shutter" if id == "allflash" else "charge")
	hero.t = int(hero.move.startup) + int(hero.move.active)


# --- finishers ------------------------------------------------------------------------

func _finisher_target() -> Actor:
	if hero.pos.y > 0.1: return null
	var best: Actor = null
	for foe in foes:
		if not foe.breakable() or foe.pos.y > 0.1: continue
		var rel := foe.pos - hero.pos
		if absf(rel.x) > FINISHER_RANGE.x + foe.radius or absf(rel.z) > FINISHER_RANGE.y: continue
		if best == null or hero.pos.distance_squared_to(foe.pos) < hero.pos.distance_squared_to(best.pos): best = foe
	return best


## The nearest foe waiting for the hero's choice, for the HUD's prompt.
func finisher_prompt() -> Actor:
	return _finisher_target() if hero.state in [State.FREE, State.MOVE] else null


func _start_finisher(kind: String, target: Actor) -> void:
	_finish_kind = kind
	_finish_target = target
	_late_left = 0
	hero.facing = 1 if target.pos.x >= hero.pos.x else -1
	hero.move_id = "dismantle" if kind == "dismantle" else "evidence"
	hero.set_state(State.FINISH)
	hero.vel = Vector3.ZERO
	hero.iframes = 90
	if target.state == State.STAGGER: target.stagger_ticks += 90
	bullet_time = maxi(bullet_time, DISMANTLE_TICKS + 8)
	verbs[kind] = int(verbs.get(kind, 0)) + 1
	say("finisher", target.pos, {"id": target.id, "finisher": kind, "last": _last_one(target)})


func _last_one(target: Actor) -> bool:
	if wave < waves.size(): return false
	for foe in foes:
		if foe != target and not foe.fake: return false
	return not target.boss() or target.state == State.CRITICAL


func _hero_finisher() -> void:
	var target := _finish_target
	if target == null or not target.alive():
		_end_finisher()
		return
	var stand := target.pos.x - hero.facing * (target.radius + (0.62 if _finish_kind == "dismantle" else 1.35))
	hero.pos.x = move_toward(hero.pos.x, stand, 0.34)
	hero.pos.z = move_toward(hero.pos.z, target.pos.z + 0.04, 0.2)
	target.t = mini(target.t, 60)
	if _finish_kind == "dismantle":
		if hero.t in [13, 23]:
			hero.stop = 4
			_count_hit("heavy")
			say("dismantle_hit", _contact(target), {"id": target.id, "dir": hero.facing, "weight": "heavy"})
		elif hero.t == 36:
			hero.stop = 9
			_count_hit("finisher")
			_resolve_finisher(target)
		elif hero.t >= DISMANTLE_TICKS: _end_finisher()
	else:
		if hero.t == 20:
			hero.stop = 6
			_count_hit("finisher")
			_resolve_finisher(target)
		elif hero.t >= EVIDENCE_TICKS: _end_finisher()


func _end_finisher() -> void:
	_finish_target = null
	hero.iframes = maxi(hero.iframes, 18)
	hero.set_state(State.FREE)
	_try_action("")


func _resolve_finisher(target: Actor) -> void:
	var kind := _finish_kind
	if practice:
		say(kind, target.pos, {"id": target.id, "dir": hero.facing, "practice": true})
		target.set_state(State.HURT)
		target.hold = 20
	elif target.boss() and target.state == State.STAGGER:
		# A boss survives his stagger: it costs him a slab of health instead.
		target.hp = maxf(1.0, target.hp - target.hp_max * (0.13 if kind == "dismantle" else 0.1))
		if kind == "dismantle": parts += 1
		else: _bank_evidence(1, false)
		say(kind, target.pos, {"id": target.id, "dir": hero.facing, "survives": true})
		target.iframes = 20
		target.set_state(State.FREE)
		target.rest = 30
		_flinch(target, 20, 5.0, hero.facing)
	else:
		if kind == "dismantle":
			parts += int(target.body.get("parts", 1))
			dismantled += 1
		else: _bank_evidence(3 if target.boss() else 1, true)
		say(kind, target.pos, {"id": target.id, "dir": hero.facing, "foe": target.kind})
		target.set_state(State.GONE)
		_grant_side_parts(target, kind)
	if kind == "dismantle" and has("scrapburst"):
		say("scrapburst", target.pos)
		for foe in foes:
			if foe == target or foe.fake or not foe.threatening(): continue
			var gap := Vector2(foe.pos.x - target.pos.x, foe.pos.z - target.pos.z).length()
			if gap < 3.2: _apply_blow(foe, 24.0, 60.0, 6.0 * signf(foe.pos.x - target.pos.x + 0.001), 4.5, 34)
	if kind == "evidence" and has("fixative"):
		hero.hp = minf(hero.hp_max, hero.hp + 22.0)
		say("heal", hero.pos)


func _grant_side_parts(target: Actor, kind: String) -> void:
	# A boss pays both ways; the choice only decides which pays more.
	if not target.boss(): return
	if kind == "dismantle": film += 2
	else: parts += int(int(target.body.parts) / 2.0)


func _bank_evidence(count: int, named: bool) -> void:
	film += count
	if named: evidence += 1
	if not twists.has("no_film"): _gain_exposure(1)


# --- the hero gets hit ------------------------------------------------------------------

## Nothing touches him here. Knocked off his feet he cannot act, so nothing may
## follow him down either; a jump of his own is no shelter.
func hero_safe() -> bool:
	return over or hero.iframes > 0 or hero.state in [State.DOWN, State.RISE, State.FINISH, State.HELD] or hero.state == State.AIR and not _air_used


## Every blow against the hero comes through here. True when it landed.
func strike_hero(damage: float, push: float, way: int, heavy: bool, from: Actor = null, slow := 0) -> bool:
	if hero.state == State.DODGE and hero.iframes > 0:
		_perfect_dodge()
		return false
	if hero_safe(): return false
	if hero.pos.y > 1.2 and not heavy: return false
	var dealt := damage * (0.5 if half_damage else 1.0) * (1.6 if twists.has("glass") else 1.0)
	if practice: dealt = 0.0
	hero.hp = maxf(0.0, hero.hp - dealt)
	damage_taken += dealt
	hits_taken += 1
	if combo >= 5: say("combo_end", hero.pos, {"count": combo, "broken": true})
	combo = 0
	combo_ticks = 0
	hero.slowed = maxi(hero.slowed, slow)
	hero.stop = 7 if heavy else 4
	if from != null: from.stop = maxi(from.stop, 4)
	_relaunch = 0
	_late_left = 0
	rule.hero_hurt()
	say("hurt", hero.pos + Vector3(0, 1.1, 0), {"dir": way, "heavy": heavy, "damage": dealt})
	if heavy or hero.hp <= 0.0 or hero.pos.y > 0.0:
		hero.vel = Vector3(push * way, 5.4, 0)
		hero.pos.y = maxf(hero.pos.y, 0.05)
		_air_used = false
		hero.iframes = 10
		hero.set_state(State.AIR)
	else:
		hero.vel = Vector3(push * way, 0, 0)
		hero.iframes = 30
		hero.set_state(State.HURT)
	return true


## Where foes aim: the after-image while it lasts.
func bait() -> Vector3:
	return decoy.pos if decoy != null else hero.pos


func hold_hero(foe: Actor, ticks: int) -> void:
	hero.set_state(State.HELD)
	hero.hold = ticks
	hero.vel = Vector3.ZERO
	_mash = 0
	combo = 0
	say("grabbed", hero.pos, {"id": foe.id})


# --- foes --------------------------------------------------------------------------------

func _step_foe(foe: Actor) -> void:
	if foe.stop > 0:
		foe.stop -= 1
		return
	foe.t += 1
	foe.since_hit += 1
	if foe.iframes > 0: foe.iframes -= 1
	if foe.armour_ticks > 0: foe.armour_ticks -= 1
	if foe.guard_down > 0: foe.guard_down -= 1
	if foe.buffed > 0: foe.buffed -= 1
	if foe.slowed > 0: foe.slowed -= 1
	if foe.fake:
		foe.fake_life -= 1
		if foe.fake_life <= 0:
			foe.set_state(State.GONE)
			return
	if foe.since_hit > 200 and foe.poise < foe.poise_max: foe.poise = minf(foe.poise_max, foe.poise + 0.25)
	if foe.since_hit > 50: foe.grounded_hits = 0
	match foe.state:
		State.SPAWN:
			if foe.t >= 26: foe.set_state(State.FREE)
		State.HURT:
			_drift(foe, 0.88)
			foe.pos.y = move_toward(foe.pos.y, foe.hover(), 0.05)
			if foe.t >= foe.hold:
				foe.set_state(State.FREE)
				foe.rest = maxi(foe.rest, 14)
		State.AIR:
			_fall(foe, 1.0 + 0.075 * foe.juggle)
			if foe.pos.y <= 0.0: _foe_landed(foe)
		State.DOWN:
			_drift(foe, 0.8)
			if foe.t >= 30:
				foe.set_state(State.RISE)
				foe.iframes = 18
		State.RISE:
			if foe.t >= 18:
				foe.juggle = 0
				foe.set_state(State.FREE)
				foe.rest = maxi(foe.rest, 22)
		State.STAGGER:
			_drift(foe, 0.8)
			if foe.t >= foe.stagger_ticks:
				foe.set_state(State.FREE)
				foe.rest = 20
				foe.poise = foe.poise_max
		State.CRITICAL:
			_drift(foe, 0.8)
			# A boss waits for the choice; so does the very last one.
			if foe.t >= CRITICAL_TICKS * (3 if _last_one(foe) else 1) and not foe.boss(): _collapse(foe)
		State.FROZEN:
			if foe.t >= FREEZE_TICKS: _thaw(foe)
		State.FREE, State.WARN, State.ATTACK, State.RECOVER: _brain.step(foe)
	_bound(foe)
	if foe.boss(): _brain.phase_check(foe)


func _foe_landed(foe: Actor) -> void:
	foe.pos.y = 0.0
	if foe.vel.y < -15.0:
		# Slammed: one bounce, high enough to be followed.
		foe.vel = Vector3(foe.vel.x * 0.4 + hero.facing * 1.2, 6.6, 0)
		foe.pos.y = 0.03
		foe.juggle += 1
		if has("rechase") and _relaunch == 0 and foe.juggle < 14: _relaunch = 1
		say("bounce", foe.pos, {"id": foe.id})
		return
	foe.vel = Vector3(foe.vel.x * 0.5, 0, 0)
	say("fall", foe.pos, {"id": foe.id})
	if not foes.any(func(other: Actor) -> bool: return other != foe and other.state == State.AIR): _relaunch = 0
	if foe.hp <= 0.0: _go_critical(foe)
	elif foe.poise <= 0.0: _break_poise(foe)
	else: foe.set_state(State.DOWN)


func attack_open() -> bool:
	return _attack_gap <= 0


func note_attack() -> void:
	_attack_gap = 26


func attackers() -> int:
	var count := 0
	for foe in foes:
		if foe.token: count += 1
	return count


# --- marks ---------------------------------------------------------------------------------

func add_zone(data: Dictionary, at: Vector3, way: Vector2, warn: int, owner: int, heavy := false) -> Marks.Zone:
	var zone := Marks.Zone.new()
	zone.shape = str(data.shape)
	zone.pos = Vector3(at.x, 0, at.z)
	zone.aim = way
	zone.radius = float(data.get("radius", 1.0))
	zone.inner = float(data.get("inner", 0.0))
	zone.length = float(data.get("length", 1.0))
	zone.width = float(data.get("width", 0.6))
	if zone.shape == "row":
		zone.width = half.y / 3.0 + 0.12
		zone.pos = Vector3(0, 0, lerpf(-half.y * 0.67, half.y * 0.67, float(data.get("row", 1)) / 2.0))
	zone.warn = maxi(warn, Enemies.MIN_WARN)
	zone.active = int(data.get("active", 6))
	zone.damage = float(data.get("damage", 10.0))
	zone.push = float(data.get("push", 4.0))
	zone.heavy = heavy
	zone.owner = owner
	zone.hits_all = bool(data.get("hits_all", false))
	zone.kind = str(data.get("kind", ""))
	zones.append(zone)
	return zone


func _step_zones() -> void:
	for index in range(zones.size() - 1, -1, -1):
		var zone := zones[index]
		if zone.dead:
			zones.remove_at(index)
			continue
		zone.t += 1
		if zone.t == zone.warn: say("zone", zone.pos, {"shape": zone.shape, "radius": zone.radius, "element": zone.kind, "aim": zone.aim, "length": zone.length})
		if zone.live():
			if not zone.struck.has(hero.id) and zone.holds(hero.pos, hero.radius) and hero.pos.y < 0.9:
				var way := 1 if hero.pos.x >= zone.pos.x else -1
				if zone.shape == "lane": way = 1 if zone.aim.x >= 0.0 else -1
				if strike_hero(zone.damage, zone.push, way, zone.heavy): zone.struck.append(hero.id)
			if zone.hits_all:
				for foe in foes:
					if zone.struck.has(foe.id) or not _hittable(foe) or foe.fake or not zone.holds(foe.pos, foe.radius): continue
					zone.struck.append(foe.id)
					say("hit", _contact(foe), {"id": foe.id, "weight": "finisher", "dir": 1, "move": "zone", "damage": zone.damage * 2.0})
					# The bear's own press is the best thing that can happen to it.
					_apply_blow(foe, zone.damage * (2.0 if not foe.boss() else 1.2), 70.0, 3.0 * signf(foe.pos.x - zone.pos.x + 0.001), 4.0, 40)
		if zone.t >= zone.warn + zone.active: zone.dead = true


func add_shot(data: Dictionary, from: Vector3, way: Vector2, owner: int) -> Marks.Shot:
	var shot := Marks.Shot.new()
	shot.kind = str(data.get("shot", "flash"))
	shot.pos = from
	shot.last = from
	shot.vel = Vector3(way.x, 0, way.y) * float(data.get("speed", 6.0)) * (1.2 if twists.has("fast_foes") else 1.0)
	shot.radius = float(data.get("radius", 0.25))
	shot.damage = float(data.get("damage", 8.0))
	shot.push = float(data.get("push", 3.0))
	shot.heavy = bool(data.get("heavy", false))
	shot.slow = int(data.get("slow", 0))
	shot.owner = owner
	shots.append(shot)
	say("shot", from, {"shot": shot.kind})
	return shot


func _step_shots(others: bool) -> void:
	for index in range(shots.size() - 1, -1, -1):
		var shot := shots[index]
		if shot.dead:
			shots.remove_at(index)
			continue
		if not others and not shot.turned: continue
		shot.vel += rule.wind() * STEP
		shot.pos += shot.vel * STEP
		if not shot.turned: shot.pos.y = maxf(0.85, shot.pos.y - 0.004)
		shot.life -= 1
		if shot.life <= 0 or absf(shot.pos.x) > half.x + 1.5 or absf(shot.pos.z) > half.y + 1.5:
			shot.dead = true
			continue
		if shot.turned:
			for foe in foes:
				if foe.fake or not _hittable(foe): continue
				var rel := foe.pos - shot.pos
				if absf(rel.x) < foe.radius + shot.radius and absf(rel.z) < 0.9 and shot.pos.y > foe.pos.y - 0.2 and shot.pos.y < foe.pos.y + foe.height + 0.2:
					shot.dead = true
					_count_hit("heavy")
					say("hit", shot.pos, {"id": foe.id, "weight": "heavy", "dir": 1 if shot.vel.x > 0.0 else -1, "move": "shot", "damage": shot.damage})
					_apply_blow(foe, shot.damage, 34.0, 6.0 * signf(shot.vel.x), 0.0, 30)
					break
		elif absf(shot.pos.x - hero.pos.x) < hero.radius + shot.radius and absf(shot.pos.z - hero.pos.z) < 0.42 + shot.radius * 0.5 and hero.pos.y < 1.3:
			if strike_hero(shot.damage, shot.push, 1 if shot.vel.x > 0.0 else -1, shot.heavy, null, shot.slow): shot.dead = true


# --- bodies -----------------------------------------------------------------------------------

func _drift(actor: Actor, keep: float) -> void:
	actor.pos.x += actor.vel.x * STEP
	actor.pos.z += actor.vel.z * STEP
	actor.vel.x *= keep
	actor.vel.z *= keep


func _fall(actor: Actor, weight := 1.0) -> void:
	actor.vel.y -= GRAVITY * weight * STEP
	if actor.vel.y > 0.0 or actor.pos.y > 0.6: actor.vel += rule.wind() * STEP * 0.8
	actor.pos += Vector3(actor.vel.x, actor.vel.y, 0) * STEP
	if actor.hero: actor.vel.x *= 0.96
	if actor.hero and actor.pos.y < 0.0: actor.pos.y = 0.0


## Keeps everybody in the arena; a body thrown at the wall hits it.
func _bound(actor: Actor) -> void:
	var edge := half.x - actor.radius * 0.6
	if absf(actor.pos.x) > edge:
		var way := signf(actor.pos.x)
		if not actor.hero and absf(actor.vel.x) > 4.5 and actor.state in [State.AIR, State.HURT]:
			say("wall", Vector3(way * half.x, actor.pos.y + 1.0, actor.pos.z), {"id": actor.id})
			actor.poise -= 14.0
			actor.vel.x *= -0.35
			if actor.state == State.AIR: actor.vel.y = maxf(actor.vel.y, 3.0)
			elif actor.poise <= 0.0 and actor.hp > 0.0: _break_poise(actor)
		actor.pos.x = way * edge
	actor.pos.z = clampf(actor.pos.z, -half.y, half.y)


## Bodies push apart so a crowd reads as a crowd, not a stack.
func _separate() -> void:
	for a in range(foes.size()):
		var one := foes[a]
		if one.state in [State.AIR, State.GONE, State.HELD]: continue
		for b in range(a + 1, foes.size()):
			var two := foes[b]
			if two.state in [State.AIR, State.GONE, State.HELD]: continue
			var rel := Vector2(two.pos.x - one.pos.x, (two.pos.z - one.pos.z) * 1.6)
			var want := one.radius + two.radius + 0.25
			var gap := rel.length()
			if gap >= want: continue
			var way := rel / gap if gap > 0.001 else Vector2(0, 1)
			var shift := (want - gap) * 0.12
			one.pos.x -= way.x * shift
			one.pos.z -= way.y * shift
			two.pos.x += way.x * shift
			two.pos.z += way.y * shift
		if hero.state in [State.FREE, State.CHARGE] and hero.pos.y <= 0.01:
			var near := Vector2(hero.pos.x - one.pos.x, (hero.pos.z - one.pos.z) * 1.5)
			var room := one.radius + 0.3
			if near.length() < room:
				var out := near.normalized() if near.length() > 0.001 else Vector2(-hero.facing, 0)
				hero.pos.x += out.x * (room - near.length()) * 0.3
				hero.pos.z += out.y * (room - near.length()) * 0.2


# --- the bill -----------------------------------------------------------------------------------

## How well it went, 0..100, and the letter the photo gets stamped with.
func score() -> int:
	var pace := clampf(1.0 - (seconds() - par_seconds) / (par_seconds * 1.2), 0.0, 1.0)
	var clean := clampf(1.0 - damage_taken / 60.0, 0.0, 1.0)
	var flow := clampf(float(max_combo) / 24.0, 0.0, 1.0)
	var range_used := clampf(float(verbs.size()) / 8.0, 0.0, 1.0)
	return roundi(30.0 * pace + 32.0 * clean + 20.0 * flow + 18.0 * range_used)


static func letter(points: int) -> String:
	return "S" if points >= 88 else ("A" if points >= 70 else ("B" if points >= 48 else "C"))


func result() -> Dictionary:
	var points := score() if won else 0
	var rank := letter(points) if won else ""
	var bonus: int = {"S": 3, "A": 2, "B": 1}.get(rank, 0) if won else 0
	# The parts stay on the floor of a lost fight; the camera always comes home.
	return {
		"cleared": won, "seconds": seconds(), "max_combo": max_combo, "no_hit": hits_taken == 0,
		"hits_taken": hits_taken, "parts": int(roundf(parts * rule.reward_scale())) if won else 0, "bonus_parts": bonus,
		"dropped_parts": 0 if won else parts, "film": film, "evidence": evidence,
		"dismantled": dismantled, "perfects": perfects, "score": points, "rank": rank, "verbs": verbs.keys(),
		"boss": _boss_standing(),
	}


## How the boss of this fight stands now, or {} when there is none. On his knees
## he has nothing left, whatever the last blow left on the bar.
func _boss_standing() -> Dictionary:
	for foe in foes:
		if foe.boss() and not foe.fake: return {"boss": foe.kind, "left": 0.0 if foe.state == State.CRITICAL else clampf(foe.hp / foe.hp_max, 0.0, 1.0), "phase": foe.phase}
	return {}
