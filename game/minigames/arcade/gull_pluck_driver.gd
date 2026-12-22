extends "res://game/minigames/harbor/harbor_driver.gd"
## 偷三根羽毛: gulls sleep along the ledge with their feathers out. Walk up and
## hold down to work one loose. When an eye opens, hold up and be a gull: a
## cardboard beak, and stand still.
##
## Feathers only sell at the crate, three at a time or not at all, so a longer
## night on the ledge is a bigger loss. A gull that is taken in comes over with
## a fish. The king's feather is gold and he sleeps badly.

const View = preload("res://game/minigames/arcade/gull_pluck_view.gd")
const LEFT := 90.0
const RIGHT := 1190.0
const CRATE := 118.0
const WALK := 270.0
const REACH := 66.0
const SEEN := 330.0
const PLUCK := 0.85
const KING_PLUCK := 1.5
const DRESS := 0.16
const STIR := 0.85
const LOOK := 1.5
const PAY := 25
const KING_PAY := 80
const FISH := 25
const MOBBED := 1.7
const TRIO := 3
const NOISE_WALK := 0.42
const NOISE_PLUCK := 0.55

var thief := CRATE
var facing := 1
var walked := 0.0
var disguised := 0.0
var bagged := 0
var golden := 0
## {"x", "king", "state", "at", "wake", "bald", "grow", "turn"}
var gulls: Array[Dictionary] = []
var pull := 0.0
var pulling := -1
var plucked_at := -99.0
var plucked_spot := 0.0
var plucked_gold := false
var sold_at := -99.0
var sold := 0
var fish_at := -99.0
var fish_from := 0.0


func _init() -> void:
	verb = "拔羽毛，牠睜眼就裝海鷗"
	hint = [["← →", "走"], ["按住 ↓", "拔毛"], ["按住 ↑", "裝海鷗"]]
	round_seconds = 60.0
	thresholds = [150, 420, 760]
	verdicts = ["你被叼到燈塔上面去了。", "牠們覺得你像親戚。", "回來時口袋很滿，牠們有點冷。", "海鷗開會，主席是你。"]
	variants = [
		{"id": "light", "label": "睡得淺", "nerve": 1.0, "count": 5},
		{"id": "crowded", "label": "今晚位子很擠", "nerve": 0.82, "count": 6},
	]
	participation_buttons = STEER_INPUT
	score_label = "羽毛錢"
	view_script = View


func _start() -> void:
	thief = CRATE
	facing = 1
	walked = 0.0
	disguised = 0.0
	bagged = 0
	golden = 0
	pull = 0.0
	pulling = -1
	plucked_at = -99.0
	sold_at = -99.0
	fish_at = -99.0
	gulls.clear()
	var count := int(variant.count)
	for index in count:
		var king := index == count - 1
		gulls.append({"x": lerpf(300.0, 1090.0, float(index) / (count - 1)) + rng.randf_range(-22, 22), "king": king,
			"state": "sleep", "at": rng.randf_range(-1.0, 0.0), "wake": rng.randf_range(0.0, 0.35), "bald": 0, "turn": 1.0, "fed": false})


func hidden() -> bool:
	return disguised >= DRESS


func _advance(delta: float) -> void:
	_birds(delta)
	if down():
		thief = move_toward(thief, CRATE, delta * 900.0) if clock - down_at > MOBBED * 0.55 else thief
		pulling = -1
		pull = 0.0
		return
	if held(&"up"):
		disguised = minf(DRESS * 1.5, disguised + delta)
		pulling = -1
		pull = 0.0
		return
	disguised = maxf(0.0, disguised - delta * 2.0)
	if disguised > 0.0: return
	if held(&"down"):
		_work(delta)
		return
	pulling = -1
	pull = 0.0
	var way := axis()
	if way == 0: return
	facing = way
	thief = clampf(thief + way * WALK * delta, LEFT, RIGHT)
	walked += WALK * delta
	if thief < CRATE + 26.0 and bagged > 0: _sell()


func _work(delta: float) -> void:
	var near := -1
	for index in gulls.size():
		if absf(gulls[index].x - thief) < REACH and (near < 0 or absf(gulls[index].x - thief) < absf(gulls[near].x - thief)): near = index
	if near < 0 or gulls[near].state == "mad":
		pull = 0.0
		pulling = -1
		return
	if near != pulling:
		pulling = near
		pull = 0.0
	var bird := gulls[near]
	facing = 1 if bird.x > thief else -1
	pull += delta / (window(KING_PLUCK if bird.king else PLUCK) if not assisted else (KING_PLUCK if bird.king else PLUCK) * 0.8)
	if pull < 1.0: return
	pull = 0.0
	bird.bald = int(bird.bald) + 1
	bird.wake += 0.3
	bagged += 1
	if bird.king: golden += 1
	plucked_at = clock
	plucked_spot = bird.x
	plucked_gold = bird.king
	sound(60 + bagged * 4)
	if bagged % TRIO == 0: say("三根了", true)


## Sleep has a level. Steps and tugging near a bird raise it, and so does the
## night. At the top it stirs, which is the only warning there is.
func _birds(delta: float) -> void:
	for bird in gulls:
		var gone: float = clock - bird.at
		match bird.state:
			"sleep":
				var close := clampf(1.0 - absf(bird.x - thief) / 230.0, 0.0, 1.0)
				var noise := 0.0
				if not down() and not hidden():
					if pulling >= 0: noise = NOISE_PLUCK * close
					elif axis() != 0: noise = NOISE_WALK * close
				bird.wake += (0.03 + noise * float(variant.nerve) * lerpf(0.75, 1.5, heat()) * (1.35 if bird.king else 1.0)) * delta * rng.randf_range(0.5, 1.5)
				if bird.wake >= 1.0: _stir(bird, "stir")
			"stir":
				bird.turn = signf(thief - bird.x)
				if gone >= window(lerpf(STIR, STIR * 0.68, heat())): _stir(bird, "look")
			"look":
				bird.turn = signf(thief - bird.x)
				var near: bool = absf(bird.x - thief) < SEEN
				if near and not hidden() and not down() and gone > 0.06:
					_mob(bird)
					return
				if gone >= LOOK:
					if near and hidden() and absf(bird.x - thief) < 150.0: _feed(bird)
					bird.wake = 0.0
					_stir(bird, "sleep")
			"mad":
				if gone >= MOBBED:
					bird.wake = 0.0
					_stir(bird, "sleep")


func _stir(bird: Dictionary, state: String) -> void:
	bird.state = state
	bird.at = clock
	if state == "stir" and absf(bird.x - thief) < SEEN + 80.0: sound(33)


func _feed(bird: Dictionary) -> void:
	fish_at = clock
	fish_from = bird.x
	if earns(): add_score(FISH, "牠請你吃魚")
	sound(GULL)


func _mob(bird: Dictionary) -> void:
	bagged = 0
	golden = 0
	disguised = 0.0
	sound(GULL)
	for other in gulls:
		if absf(other.x - bird.x) < 420.0:
			other.state = "mad"
			other.at = clock
	if touched: fall("被整排追", MOBBED)


func worth() -> int:
	var plain := bagged - golden
	var pairs := bagged / TRIO
	return plain * PAY + golden * KING_PAY + pairs * 30


func _sell() -> void:
	if bagged < TRIO: return
	sold = bagged
	sold_at = clock
	add_score(worth(), "賣掉 %d 根" % bagged)
	if golden > 0 or bagged >= 6: feel(&"big", 1.0, Vector2(CRATE, 480))
	sound(80)
	bagged = 0
	golden = 0


func _picture(into: Dictionary) -> void:
	into.thief = thief
	into.facing = facing
	into.walked = walked
	into.moving = axis() != 0 and not held(&"up") and not held(&"down") and not down()
	into.disguise = clampf(disguised / DRESS, 0.0, 1.0)
	into.gulls = gulls
	into.pull = pull
	into.pulling = pulling
	into.bagged = bagged
	into.golden = golden
	into.worth = worth() if bagged >= TRIO else 0
	into.trio = TRIO
	into.crate = CRATE
	into.plucked_at = plucked_at
	into.plucked_spot = plucked_spot
	into.plucked_gold = plucked_gold
	into.sold_at = sold_at
	into.sold = sold
	into.fish_at = fish_at
	into.fish_from = fish_from
	into.stir = STIR
	into.look = LOOK
