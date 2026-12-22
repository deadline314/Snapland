extends RefCounted
## A plain, readable player for tests and demos: walks up, strings attacks,
## dodges when a telegraph is about to land and finishes what it staggers.
## It reacts with a human delay and never reads hidden state.

const Actor = preload("res://game/combat/combat_actor.gd")
const State = Actor.State

var model: Object
## 0 = button masher that never defends, 1 = attentive player.
var skill := 1.0
var _wait := 0
var _string := 0
var _rng := RandomNumberGenerator.new()


func _init(owner: Object, how_good := 1.0, seed_value := 5) -> void:
	model = owner
	skill = how_good
	_rng.seed = seed_value


func act() -> void:
	var hero: Actor = model.hero
	model.stick = Vector2.ZERO
	model.heavy_held = false
	if _wait > 0: _wait -= 1
	if _in_danger() and _rng.randf() < skill:
		model.stick = _way_out()
		if _wait <= 0:
			model.press("dodge")
			_wait = 14
		return
	var target := _target()
	if target == null: return
	var rel := target.pos - hero.pos
	if target.breakable():
		if absf(rel.x) < 2.2 and absf(rel.z) < 1.0:
			if _wait <= 0:
				model.press("heavy" if target.id % 2 == 0 else "shutter")
				_wait = 10
		else: model.stick = Vector2(signf(rel.x), clampf(rel.z * 2.0, -1, 1))
		return
	if skill > 0.5 and target.state == State.WARN and target.warn_left() < 12 and absf(rel.x) < 5.0 and model.exposures > 0 and _wait <= 0 and target.attack.get("kind", "") != "feint":
		model.press("shutter")
		_wait = 20
		return
	var reach := 1.5 + target.radius
	if absf(rel.x) > reach or absf(rel.z) > 0.7:
		model.stick = Vector2(signf(rel.x) if absf(rel.x) > reach * 0.7 else 0.0, clampf(rel.z * 2.0, -1, 1))
		return
	if _wait <= 0:
		const STRINGS := [["light", "light", "heavy", "light", "light", "light", "heavy"], ["light", "heavy", "light", "light", "light"], ["light", "light", "light"]]
		var string: Array = STRINGS[(target.id + int(model.tick / 400.0)) % STRINGS.size()]
		if bool(target.body.get("guard", false)) and target.guard_down <= 0: string = STRINGS[1]
		model.press(str(string[_string % string.size()]))
		_string += 1
		_wait = 9


func _target() -> Actor:
	var best: Actor = null
	var best_score := INF
	for foe: Actor in model.foes:
		if foe.fake or foe.state in [State.GONE, State.HELD, State.SPAWN]: continue
		var score: float = foe.pos.distance_to(model.hero.pos) - (4.0 if foe.breakable() else 0.0) + (3.0 if foe.state == State.DOWN else 0.0)
		if score < best_score:
			best_score = score
			best = foe
	return best


func _in_danger() -> bool:
	var hero: Actor = model.hero
	for foe: Actor in model.foes:
		var gap := foe.pos.distance_to(hero.pos)
		if foe.state == State.WARN and foe.warn_left() <= 4 and foe.attack.has("reach") and gap < 5.5: return true
		if foe.state == State.ATTACK and foe.attack.get("kind", "") == "charge" and absf(foe.pos.x - hero.pos.x) < 3.0 and absf(foe.pos.z - hero.pos.z) < 1.2: return true
	for zone: Object in model.zones:
		if zone.warn - zone.t < 9 and zone.t < zone.warn + zone.active and zone.holds(hero.pos, hero.radius + 0.2): return true
	for shot: Object in model.shots:
		if not shot.turned and absf(shot.pos.x - hero.pos.x) < 1.3 and absf(shot.pos.z - hero.pos.z) < 0.8: return true
	return false


func _way_out() -> Vector2:
	var hero: Actor = model.hero
	for zone: Object in model.zones:
		if zone.holds(hero.pos, hero.radius + 0.2):
			if zone.shape == "row" or zone.shape == "lane": return Vector2(0, 1.0 if hero.pos.z < zone.pos.z + 0.01 and hero.pos.z > -model.half.y + 1.0 or hero.pos.z < -model.half.y + 0.8 else -1.0)
			return Vector2(1.0 if hero.pos.x >= zone.pos.x and hero.pos.x < model.half.x - 1.5 or hero.pos.x < -model.half.x + 1.5 else -1.0, 0.3)
	return Vector2(0.35 * -hero.facing, 1.0 if hero.pos.z < 0.0 else -1.0)
