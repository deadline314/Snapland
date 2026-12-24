extends RefCounted
## What the enemies decide. They circle, take turns through two attack tokens,
## telegraph every blow and get punished in their recovery. Attack behaviour is
## picked by the `kind` column of data/enemies.gd, never by enemy name.

const Actor = preload("res://game/combat/combat_actor.gd")
const Enemies = preload("res://game/combat/data/enemies.gd")
const State = Actor.State
const STEP := 1.0 / 60.0
const TOKEN_PATIENCE := 170
const DEPTH_TOLERANCE := 0.42
## Two foes' blows land either close enough for one dodge or far enough apart
## for a second one. In between lies the moment when nobody could get away.
const SAME_BLOW := 8
const NEXT_BLOW := 40
const HARMFUL := ["strike", "lunge", "grab", "charge", "shot", "zones"]
const CUES := ["dodge", "shutter", "launch"]
const CUE_WORDS := {"dodge": "閃開", "shutter": "拍下來", "launch": "把人挑起來"}

var model: Object
## The director's running demand: {"want", "left", "owner"}, or empty.
var cue: Dictionary = {}


func _init(owner: Object) -> void:
	model = owner


# --- turns ----------------------------------------------------------------------

func assign_tokens() -> void:
	var limit: int = 1 if _boss_present() else model.MAX_ATTACKERS
	if model.hero.state in [State.DOWN, State.RISE, State.HELD, State.FINISH] or model.over: return
	if model.practice and not model.spar or model.attackers() >= limit or not model.attack_open(): return
	var pick: Actor = null
	var best := INF
	for foe: Actor in model.foes:
		if foe.token or foe.state != State.FREE or foe.rest > 0 or foe.fake or foe.body.attacks.is_empty(): continue
		var gap := Vector2(foe.pos.x - model.bait().x, foe.pos.z - model.bait().z).length()
		var score: float = gap - (8.0 if foe.boss() else 0.0) + model.rand() * 2.0
		if score < best:
			best = score
			pick = foe
	if pick != null:
		pick.token = true
		pick.token_age = 0


func _boss_present() -> bool:
	for foe: Actor in model.foes:
		if foe.boss() and foe.state != State.CRITICAL: return true
	return false


# --- one foe ----------------------------------------------------------------------

func step(foe: Actor) -> void:
	for id: String in foe.cools:
		if int(foe.cools[id]) > 0: foe.cools[id] = int(foe.cools[id]) - 1
	match foe.state:
		State.FREE: _free(foe)
		State.WARN: _warn(foe)
		State.ATTACK: _attack(foe)
		State.RECOVER:
			foe.vel *= 0.85
			foe.pos.x += foe.vel.x * STEP
			if foe.t >= foe.hold:
				var follow := str(foe.attack.get("follow", ""))
				foe.attack = {}
				foe.attack_id = ""
				foe.set_state(State.FREE)
				if not follow.is_empty() and model.rand() < 0.7 and foe.token: begin(foe, follow)
				else: _done(foe)


func _done(foe: Actor) -> void:
	foe.token = false
	foe.token_age = 0
	var pace := 0.7 if model.twists.has("fast_foes") else 1.0
	foe.rest = int(float(foe.body.rest) * pace * (0.75 + model.rand() * 0.6))


func _free(foe: Actor) -> void:
	if foe.rest > 0: foe.rest -= 1
	foe.pos.y = move_toward(foe.pos.y, foe.hover(), 0.04)
	var goal: Vector3 = model.bait()
	var rel: Vector3 = goal - foe.pos
	if absf(rel.x) > 0.15: foe.facing = 1 if rel.x > 0.0 else -1
	if model.practice and not model.spar or foe.body.attacks.is_empty(): return
	if foe.fake:
		_walk(foe, Vector3(goal.x + foe.side * 2.6, 0, goal.z + sin(foe.t * 0.03 + foe.sway) * 0.9), 0.8)
		if foe.t > 90 and foe.t % 130 == int(foe.sway * 20.0) % 130: begin(foe, str(foe.body.attacks[0]))
		return
	var band: Array = foe.body.range
	if foe.token:
		foe.token_age += 1
		var id := _choose(foe, absf(rel.x))
		if not id.is_empty() and (absf(rel.z) < DEPTH_TOLERANCE + 0.2 or _ignores_depth(id)):
			begin(foe, id)
			return
		# Not in range yet: walk to where the first usable attack reaches.
		var first: Dictionary = Enemies.ATTACKS[foe.body.attacks[0]]
		var want := clampf((float(first.use[0]) + minf(float(first.use[1]), 5.0)) * 0.5, 1.0, 5.0)
		_walk(foe, Vector3(goal.x - signf(rel.x) * want, 0, goal.z), 1.25)
		if foe.token_age > TOKEN_PATIENCE: _done(foe)
		return
	# Waiting: hold a flank just outside reach and drift, so the ring never freezes.
	foe.wander += STEP
	var sway := sin(foe.wander * 0.9 + foe.sway)
	var distance := lerpf(float(band[0]), float(band[1]), 0.5 + sway * 0.5) + 0.8
	_choose_flank(foe)
	var spot := Vector3(goal.x + foe.side * distance, 0, clampf(goal.z + cos(foe.wander * 0.7 + foe.sway) * 1.3, -model.half.y, model.half.y))
	if absf(spot.x) > model.half.x - 0.5: foe.side = -foe.side
	_walk(foe, spot, 0.75)


## Two waiting foes on the same side: the farther one goes round.
func _choose_flank(foe: Actor) -> void:
	if (model.tick + foe.id * 17) % 90 != 0: return
	for other: Actor in model.foes:
		if other != foe and other.side == foe.side and other.threatening() and absf(other.pos.x - model.hero.pos.x) < absf(foe.pos.x - model.hero.pos.x):
			foe.side = -foe.side
			return


func _walk(foe: Actor, spot: Vector3, pace: float) -> void:
	var speed: float = float(foe.body.speed) * pace * (1.35 if foe.buffed > 0 else 1.0) * (1.25 if model.twists.has("fast_foes") else 1.0) * model.rule.foe_pace(foe)
	if model.lightless > 0: speed *= 0.4
	var way := Vector2(spot.x - foe.pos.x, spot.z - foe.pos.z)
	var goal := way.limit_length(1.0) * speed if way.length() > 0.12 else Vector2.ZERO
	var now := Vector2(foe.vel.x, foe.vel.z).move_toward(goal, 14.0 * STEP)
	foe.vel = Vector3(now.x, 0, now.y)
	foe.pos.x += now.x * STEP
	foe.pos.z += now.y * STEP


func _ignores_depth(id: String) -> bool:
	return str(Enemies.ATTACKS[id].kind) in ["zones", "buff", "heal", "summon", "doubles", "vanish", "cue"]


func attacks_of(foe: Actor) -> Array:
	var list: Array = (foe.body.attacks as Array).duplicate()
	var later: Dictionary = foe.body.get("later", {})
	for stage in range(1, foe.phase + 1): list.append_array(later.get(str(stage), []))
	return list


func _choose(foe: Actor, gap: float) -> String:
	var options: Array[String] = []
	for id: String in attacks_of(foe):
		var data: Dictionary = Enemies.ATTACKS[id]
		if int(foe.cools.get(id, 0)) > 0: continue
		if gap < float(data.use[0]) or gap > float(data.use[1]): continue
		if bool(data.get("needs_ally", false)) and _ally_for(foe, str(data.kind)) == null: continue
		if data.kind == "summon" and _company(foe) >= int(data.cap): continue
		if data.kind == "doubles" and _company(foe, true) > 0: continue
		options.append(id)
	if options.size() > 1: options.erase(foe.last_attack)
	return options[int(model.rand() * options.size()) % options.size()] if not options.is_empty() else ""


func _ally_for(foe: Actor, kind: String) -> Actor:
	for other: Actor in model.foes:
		if other == foe or not other.threatening() or other.fake: continue
		if kind == "heal" and other.hp < other.hp_max * 0.75: return other
		if kind == "buff" and other.buffed <= 0: return other
	return null


func _company(foe: Actor, fakes := false) -> int:
	var count := 0
	for other: Actor in model.foes:
		if other != foe and other.alive() and other.fake == fakes: count += 1
	return count


# --- the blow -----------------------------------------------------------------------

func begin(foe: Actor, id: String, extra := 0) -> void:
	var data: Dictionary = Enemies.ATTACKS[id]
	foe.attack_id = id
	foe.attack = data
	foe.last_attack = id
	foe.warn_total = maxi(Enemies.MIN_WARN, int(roundf(float(data.warn) * (1.45 if model.long_warning else 1.0) * (0.88 if foe.phase >= 2 else 1.0)))) + extra
	foe.struck.clear()
	foe.vel = Vector3.ZERO
	foe.hold = 0
	foe.shots_left = int(data.get("shots", 0))
	if data.has("cool"): foe.cools[id] = int(data.cool)
	_aim(foe)
	foe.set_state(State.WARN)
	if not model.practice or model.spar: _space_out(foe)
	if not foe.fake: model.note_attack()
	model.say("telegraph", foe.pos, {"id": foe.id, "attack": id, "attack_kind": data.kind})
	if data.kind == "zones": _place_zones(foe, data)
	elif data.kind == "cue": _call_cue(foe)


## Waits a little longer when the blow would land just after somebody else's.
func _space_out(foe: Actor) -> void:
	if _arrival(foe) < 0: return
	var taken: Array[int] = []
	for other: Actor in model.foes:
		if other != foe and _arrival(other) >= 0: taken.append(_arrival(other))
	for shot: Object in model.shots:
		var ahead: float = (model.hero.pos.x - shot.pos.x) * signf(shot.vel.x)
		if not shot.turned and not shot.dead and ahead > 0.0: taken.append(int(ahead / maxf(1.0, absf(shot.vel.x)) / STEP))
	for attempt in range(4):
		var push := 0
		for at in taken:
			var gap := _arrival(foe) - at
			if gap > SAME_BLOW and gap < NEXT_BLOW: push = maxi(push, NEXT_BLOW - gap)
			elif gap < -SAME_BLOW and gap > -NEXT_BLOW: push = maxi(push, -gap)
		if push == 0: return
		foe.warn_total += push


## Ticks until this foe's blow reaches the hero; -1 when nothing is on its way.
func _arrival(foe: Actor) -> int:
	if not HARMFUL.has(str(foe.attack.get("kind", ""))): return -1
	var speed := float(foe.attack.get("speed", 0.0))
	var flight := int(absf(model.hero.pos.x - foe.pos.x) / speed / STEP) if speed > 0.0 else 0
	if foe.state == State.WARN: return foe.warn_left() + flight
	return flight if foe.state == State.ATTACK and foe.attack.kind == "charge" and not foe.struck.has(model.hero.id) else -1


func _aim(foe: Actor) -> void:
	var goal: Vector3 = model.bait()
	var way := Vector2(goal.x - foe.pos.x, goal.z - foe.pos.z)
	if absf(way.x) > 0.1: foe.facing = 1 if way.x > 0.0 else -1
	# Blows lean toward the hero's lane but never turn into a sideways stab.
	var lean := clampf(way.y / maxf(absf(way.x), 0.8), -0.45, 0.45)
	foe.aim = Vector2(float(foe.facing), lean).normalized()


func _place_zones(foe: Actor, data: Dictionary) -> void:
	for row: Dictionary in data.zones:
		var at := foe.pos
		if row.at == "hero": at = model.bait()
		elif row.at == "ahead": at = model.bait() + Vector3(model.hero.vel.x, 0, model.hero.vel.z) * 0.5
		at.x = clampf(at.x, -model.half.x, model.half.x)
		var zone: Object = model.add_zone(row, at, foe.aim, foe.warn_total + int(row.get("delay", 0)), foe.id, bool(data.get("heavy", false)))
		if row.at in ["self", "hero", "ahead"]: zone.follow = foe.warn_total + int(row.get("delay", 0)) - 16
		zone.kind = "press" if bool(data.get("press", false)) else ""
		zone.set_meta(&"at", row.at)


func _warn(foe: Actor) -> void:
	foe.vel *= 0.8
	foe.pos.x += foe.vel.x * STEP
	var lock := int(foe.attack.get("lock", 10))
	if foe.warn_left() > lock: _aim(foe)
	if foe.attack.kind == "zones": _lead_zones(foe)
	if foe.t >= foe.warn_total:
		foe.set_state(State.ATTACK)
		if bool(foe.attack.get("dark", false)): model.say("blink", foe.pos)
		model.say("attack", foe.pos, {"id": foe.id, "attack": foe.attack_id, "attack_kind": foe.attack.kind})


## Marks chase their target until shortly before they strike.
func _lead_zones(foe: Actor) -> void:
	for zone: Object in model.zones:
		if zone.owner != foe.id or zone.dead or zone.t >= zone.follow: continue
		var mode := str(zone.get_meta(&"at", "self"))
		if mode == "self":
			zone.pos = Vector3(foe.pos.x, 0, foe.pos.z)
			zone.aim = foe.aim
		else:
			var goal: Vector3 = model.bait()
			if mode == "ahead": goal += Vector3(model.hero.vel.x, 0, model.hero.vel.z) * 0.45
			zone.pos.x = clampf(lerpf(zone.pos.x, goal.x, 0.14), -model.half.x, model.half.x)
			zone.pos.z = lerpf(zone.pos.z, goal.z, 0.14)


func _attack(foe: Actor) -> void:
	var data := foe.attack
	var active := int(data.active)
	match str(data.kind):
		"strike", "lunge":
			_travel(foe, float(data.get("travel", 0.0)) / (active * STEP))
			_body_hit(foe)
			if foe.t >= active: _recover(foe)
		"grab":
			if foe.hold > 0 and model.hero.state == State.HELD:
				_carry(foe)
				return
			_travel(foe, float(data.travel) / (active * STEP))
			if foe.t < active and _touches(foe) and model.hero.pos.y < 0.7:
				if model.hero.state == State.DODGE and model.hero.iframes > 0: model.strike_hero(0.0, 0.0, foe.facing, false)
				elif not model.hero_safe():
					foe.hold = int(data.hold)
					foe.t = 0
					model.hold_hero(foe, foe.hold)
					return
			if foe.t >= active: _recover(foe)
		"charge":
			_travel(foe, float(data.speed))
			_body_hit(foe)
			_trample(foe)
			if absf(foe.pos.x) >= model.half.x - foe.radius * 0.6 - 0.05 or absf(foe.pos.z) >= model.half.y - 0.02 and foe.t > 20:
				model.say("wall", foe.pos + Vector3(foe.facing * foe.radius, 1.0, 0), {"id": foe.id, "crash": true})
				_recover(foe)
				foe.hold = int(data.wall_stun)
				foe.armour_ticks = 0
				foe.poise -= foe.poise_max * 0.45
				if foe.poise <= 0.0: model._break_poise(foe)
			elif foe.t >= active: _recover(foe)
		"shot":
			var gap := maxi(1, int(data.gap))
			if foe.shots_left > 0 and (foe.t - 1) % gap == 0:
				_fire(foe, data)
				foe.shots_left -= 1
			if foe.t >= active and foe.shots_left <= 0: _recover(foe)
		"zones":
			if foe.t >= active: _recover(foe)
		"feint":
			# Nothing comes. The real one follows right after he relaxes.
			var next := str(data.then)
			foe.attack = {}
			foe.set_state(State.FREE)
			foe.rest = 0
			model.say("feint", foe.pos, {"id": foe.id})
			begin(foe, next, 12)
		"buff":
			if foe.t == 2:
				for other: Actor in model.foes:
					if other != foe and other.threatening() and other.hp > 0.0: other.buffed = int(data.ticks)
				model.say("buff", foe.pos, {"id": foe.id})
			if foe.t >= active: _recover(foe)
		"heal":
			if foe.t == 2:
				var patient := _ally_for(foe, "heal")
				if patient != null:
					patient.hp = minf(patient.hp_max, patient.hp + float(data.amount))
					model.say("heal", patient.pos, {"id": patient.id})
			if foe.t >= active: _recover(foe)
		"summon":
			if foe.t == 1:
				for index in range(int(data.cap)):
					var kinds: Array = data.who
					var who := str(kinds[int(model.rand() * kinds.size()) % kinds.size()])
					model.add_foe(who, Vector3((model.half.x - 1.0) * (1 if index % 2 == 0 else -1), 0, 0))
			if foe.t >= active: _recover(foe)
		"doubles":
			if foe.t == 1:
				for index in range(int(data.copies) + (1 if foe.phase >= 2 else 0)):
					var copy: Actor = model.add_foe(foe.kind, model.hero.pos + Vector3([2.8, -2.8, 4.4][index], 0, [-1.1, 1.1, 0.3][index]), true)
					copy.hp = 1.0
					copy.fake_life = 540
				# He changes places while the glass is still falling.
				foe.pos.x = clampf(model.hero.pos.x + (3.4 if model.rand() < 0.5 else -3.4), -model.half.x + 0.6, model.half.x - 0.6)
				foe.pos.z = 1.4 if model.rand() < 0.5 else -1.4
				foe.last = foe.pos
				model.say("doubles", foe.pos, {"id": foe.id})
			if foe.t >= active: _recover(foe)
		"vanish":
			if foe.t == 1:
				model.say("vanish", foe.pos, {"id": foe.id})
				var behind: float = model.hero.pos.x - model.hero.facing * 2.4
				if absf(behind) > model.half.x - 0.6: behind = model.hero.pos.x + model.hero.facing * 2.4
				foe.pos.x = behind
				foe.pos.z = model.hero.pos.z
				foe.last = foe.pos
				var next := str(data.then)
				foe.attack = {}
				foe.set_state(State.FREE)
				begin(foe, next)
		"cue": _run_cue(foe)


func _travel(foe: Actor, speed: float) -> void:
	speed *= model.rule.foe_pace(foe)
	foe.pos.x += foe.aim.x * speed * STEP
	foe.pos.z = clampf(foe.pos.z + foe.aim.y * speed * STEP, -model.half.y, model.half.y)


func _touches(foe: Actor) -> bool:
	var data := foe.attack
	var rel := Vector2(model.hero.pos.x - foe.pos.x, model.hero.pos.z - foe.pos.z)
	var along := rel.dot(foe.aim)
	if along < float(data.reach[0]) or along > float(data.reach[1]) + model.hero.radius: return false
	if absf(rel.cross(foe.aim)) > float(data.depth) + model.hero.radius * 0.5: return false
	return model.hero.pos.y < foe.pos.y + float(data.height[1]) and model.hero.pos.y + model.hero.height > foe.pos.y + float(data.height[0])


func _body_hit(foe: Actor) -> void:
	if foe.struck.has(model.hero.id) or not _touches(foe): return
	if model.strike_hero(float(foe.attack.damage), float(foe.attack.push), foe.facing, bool(foe.attack.get("heavy", false)), foe, int(foe.attack.get("slow", 0))):
		foe.struck.append(model.hero.id)


## A charge does not care whose side you are on.
func _trample(foe: Actor) -> void:
	for other: Actor in model.foes:
		if other == foe or other.fake or foe.struck.has(other.id) or other.sturdy() or not other.threatening() or other.state == State.AIR: continue
		if absf(other.pos.x - foe.pos.x) < foe.radius + other.radius and absf(other.pos.z - foe.pos.z) < 0.7:
			foe.struck.append(other.id)
			model.say("hit", other.pos + Vector3(0, 1, 0), {"id": other.id, "weight": "heavy", "dir": foe.facing, "move": "trample", "damage": 12.0})
			model._apply_blow(other, 12.0, 30.0, 6.0 * foe.facing, 5.0, 30)


func _carry(foe: Actor) -> void:
	model.hero.pos = foe.pos + Vector3(foe.facing * 0.9, 0.55, 0.06)
	foe.hold -= 1
	model.hero.hold = foe.hold
	if foe.hold <= 0:
		model.hero.set_state(State.FREE)
		model.hero.iframes = 0
		model.strike_hero(float(foe.attack.damage), float(foe.attack.push), foe.facing, true, foe)
		_recover(foe)


func _recover(foe: Actor) -> void:
	foe.set_state(State.RECOVER)
	foe.hold = int(roundf(float(foe.attack.recovery) * (0.85 if foe.phase >= 2 else 1.0)))


func _fire(foe: Actor, data: Dictionary) -> void:
	var from := foe.pos + Vector3(foe.facing * (foe.radius + 0.2), foe.height * (0.45 if foe.hover() > 0.0 else 0.62), 0)
	var goal: Vector3 = model.bait()
	var way := Vector2(goal.x - from.x, goal.z - from.z)
	var spread := float(data.get("spread", 0.0))
	if spread > 0.0: way.y += (float(foe.shots_left) - float(data.shots) * 0.5) * spread
	# Three in a row lead the hero a little, one alone is honest.
	elif int(data.shots) > 1: way.y += model.hero.vel.z * 0.25
	var aim := Vector2(maxf(absf(way.x), 0.6) * float(foe.facing), clampf(way.y, -2.2, 2.2)).normalized()
	foe.aim = aim
	model.add_shot(data, from, aim, foe.id)


# --- bosses ------------------------------------------------------------------------------

func phase_check(foe: Actor) -> void:
	var gates: Array = foe.body.get("phases", [])
	if foe.phase >= gates.size() or foe.state in [State.CRITICAL, State.HELD, State.GONE, State.STAGGER]: return
	if foe.hp > foe.hp_max * float(gates[foe.phase]): return
	foe.phase += 1
	foe.attack = {}
	foe.token = false
	foe.poise = foe.poise_max
	foe.iframes = 46
	foe.rest = 40
	foe.hold = 46
	foe.vel = Vector3.ZERO
	foe.set_state(State.RECOVER)
	for zone: Object in model.zones:
		if zone.owner == foe.id: zone.dead = true
	cue = {}
	if absf(model.hero.pos.x - foe.pos.x) < 3.0 and model.hero.state in [State.FREE, State.MOVE, State.CHARGE]:
		# The change of act pushes the hero back without hurting him.
		model.hero.vel = Vector3(signf(model.hero.pos.x - foe.pos.x + 0.001) * 9.0, 0, 0)
		model.hero.iframes = maxi(model.hero.iframes, 40)
		model.hero.set_state(State.HURT)
	model.say("phase", foe.pos, {"id": foe.id, "phase": foe.phase})


func _call_cue(foe: Actor) -> void:
	var options: Array = CUES.duplicate()
	if _company(foe) == 0: options.erase("launch")
	var want: String = options[int(model.rand() * options.size()) % options.size()]
	cue = {"want": want, "owner": foe.id, "before": _cue_count(want)}
	model.say("cue", foe.pos, {"id": foe.id, "want": want, "text": CUE_WORDS[want]})


func _cue_count(want: String) -> int:
	var verbs: Dictionary = model.verbs
	match want:
		"dodge": return int(verbs.get("dodge", 0))
		"shutter": return int(verbs.get("shutter", 0))
	return int(verbs.get("launcher", 0))


func _run_cue(foe: Actor) -> void:
	if cue.is_empty():
		_recover(foe)
		return
	if _cue_count(str(cue.want)) > int(cue.before):
		cue = {}
		model.say("cue_done", foe.pos, {"id": foe.id})
		foe.poise -= foe.poise_max * 0.55
		if foe.poise <= 0.0: model._break_poise(foe)
		else:
			_recover(foe)
			foe.hold = 96
	elif foe.t >= int(foe.attack.active):
		cue = {}
		model.say("cue_missed", foe.pos, {"id": foe.id})
		model.add_zone({"shape": "circle", "radius": 1.6, "active": 7, "damage": foe.attack.damage, "push": 6.0, "kind": "lamp"}, model.hero.pos, Vector2.RIGHT, 40, foe.id, true)
		_recover(foe)
