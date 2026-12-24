extends "res://game/minigames/harbor/harbor_driver.gd"
## 壓艙: the crane loads a barge that has no ballast, so the player is it. Run
## to the high side as each piece lands. Every horn the captain counts what is
## still on deck and pays more for a full one. A kick sends a piece overboard:
## money gone, barge saved.
##
## Drums roll, crates slide late, safes hardly move. After half time a sea lion
## comes aboard. It counts as cargo, and it walks to whichever side is lower.

const DECK := 430.0
const LIFT := 9.0
const DAMP := 2.1
const LEVER := 0.0034
const OVER := 0.46
const WALK := 350.0
const HEFT := 1.6
const KICK := 520.0
const KICK_REACH := 84.0
const KICK_REST := 0.32
const AIR := 1.15
const COUNT := 11.0
const FLIPPED := 2.1
const TIP_FINE := 50
const FLAT := 1.0
const EFFORT := 300.0
const GRAVITY := 980.0
## weight, slope it starts to slide at, price
const GOODS := {
	"crate": [0.55, 0.17, 20], "drum": [0.8, 0.1, 30], "safe": [1.7, 0.27, 60], "sealion": [1.4, 0.5, 90],
}

var tilt := 0.0
var roll := 0.0
var sailor := 0.0
var facing := 1
var walked := 0.0
## {"kind", "x", "v", "landed_at"}
var cargo: Array[Dictionary] = []
## {"kind", "x", "from_at"}, still on the hook.
var hanging: Dictionary = {}
var falling: Array[Dictionary] = []
var count_at := COUNT
var counted_at := -99.0
var counted := 0
var paid := 0
var kick_at := -99.0
var flat_at := -99.0
var lost := 0
var _next := 0.6
var _guest := false
var _walked_before := 0.0


func _init() -> void:
	verb = "船要靠你壓住，跑去比較高的那邊"
	hint = [["← →", "跑"], ["空白鍵", "踢下海"]]
	round_seconds = 55.0
	thresholds = [500, 720, 900]
	verdicts = ["船翻得很慢，大家都有看到。", "有開到港口，只是有點斜。", "水線從頭到尾都沒有動過。", "船長想把你焊在甲板上。"]
	variants = [
		{"id": "heavy", "label": "今天保險箱很多", "mix": ["crate", "safe", "crate", "drum", "safe"], "swell": 0.0},
		{"id": "swell", "label": "海上有湧浪", "mix": ["crate", "drum", "crate", "drum", "safe"], "swell": 1.5},
	]
	participation_buttons = [&"left", &"right", &"action"]
	score_label = "貨款"
	view_script = load("res://game/minigames/arcade/cargo_balance_view.gd")


func _start() -> void:
	tilt = 0.0
	roll = 0.0
	sailor = 0.0
	facing = 1
	walked = 0.0
	cargo.clear()
	falling.clear()
	hanging = {}
	count_at = COUNT
	counted_at = -99.0
	kick_at = -99.0
	flat_at = -99.0
	lost = 0
	_next = 0.5
	_guest = false
	_walked_before = 0.0


func flat() -> bool:
	return clock - flat_at < FLAT


func weight_of(kind: String) -> float:
	return GOODS[kind][0]


## Sum of weight times distance, the player included.
func moment() -> float:
	var total := sailor * HEFT
	for piece in cargo: total += float(piece.x) * weight_of(piece.kind)
	return total


func worth() -> int:
	var total := 0.0
	for piece in cargo: total += float(GOODS[piece.kind][2])
	return roundi(total * (0.35 + 0.25 * cargo.size()))


func _advance(delta: float) -> void:
	if down():
		_go_over(delta)
		return
	_crane(delta)
	var swell := sin(play_time * 1.35) * float(variant.swell) * lerpf(0.4, 1.0, heat())
	roll += (moment() * LEVER * (0.72 if assisted else 1.0) + swell - tilt * LIFT * 1.05 - roll * DAMP) * delta
	tilt += roll * delta
	_move(delta)
	_slide(delta)
	count_at -= delta
	if count_at <= 0.0: _count()
	elif count_at < 3.0 and ceili(count_at) != ceili(count_at + delta): sound(45)
	if absf(tilt) > OVER: _capsize()


func _move(delta: float) -> void:
	if flat(): return
	var way := axis()
	if way != 0: facing = way
	var from := sailor
	sailor = clampf(sailor + (way * WALK + sin(tilt) * 320.0) * delta, -DECK + 14.0, DECK - 14.0)
	if way != 0: walked += absf(sailor - from)


func _slide(delta: float) -> void:
	for index in range(cargo.size() - 1, -1, -1):
		var piece := cargo[index]
		var grip: float = GOODS[piece.kind][1]
		if piece.kind == "sealion": piece.v = move_toward(piece.v, signf(tilt) * (70.0 if absf(tilt) > 0.03 else 0.0), 240.0 * delta)
		elif absf(tilt) > grip: piece.v += GRAVITY * (sin(tilt) - signf(tilt) * grip * 0.7) * delta
		else: piece.v *= exp(-5.0 * delta)
		piece.x += piece.v * delta
		if absf(piece.x) > DECK + 12.0:
			cargo.remove_at(index)
			lost += 1
			falling.append({"kind": piece.kind, "x": piece.x, "v": piece.v, "at": clock})
			sound(SPLASH)
	while not falling.is_empty() and clock - falling[0].at > 1.4: falling.pop_front()


func _crane(delta: float) -> void:
	if hanging.is_empty():
		_next -= delta
		if _next > 0.0: return
		var mix: Array = variant.mix
		var kind := str(mix[rng.randi() % mix.size()])
		if heat() > 0.5 and not _guest:
			kind = "sealion"
			_guest = true
			say("這箱會自己動", false)
		hanging = {"kind": kind, "x": rng.randf_range(-DECK + 70.0, DECK - 70.0), "from_at": clock}
		return
	if clock - float(hanging.from_at) < AIR: return
	var weight := weight_of(hanging.kind)
	cargo.append({"kind": hanging.kind, "x": hanging.x, "v": 0.0, "landed_at": clock})
	roll += float(hanging.x) / DECK * weight * 0.55
	sound(GULL if hanging.kind == "sealion" else (40 if weight > 1.0 else 47))
	if absf(sailor - float(hanging.x)) < 42.0 and touched:
		flat_at = clock
		feel(&"big", 1.0)
		funny_fail("被貨壓扁了")
	hanging = {}
	_next = lerpf(1.55, 0.7, heat())


func _count() -> void:
	count_at = COUNT
	counted = cargo.size()
	paid = worth()
	counted_at = clock
	# He pays for work, and somebody asleep at the rail is not working.
	var worked := walked - _walked_before >= EFFORT
	_walked_before = walked
	if touched and counted > 0 and not worked:
		counted = 0
		say("沒有跑就沒有錢", false)
	elif touched and counted > 0:
		add_score(paid, "點貨 %d 件" % counted)
		sound(80)
		if counted >= 5: feel(&"big", 1.0, Vector2(640, 420))
	cargo.clear()
	_guest = false


func _push(button: StringName) -> void:
	if button != &"action" or down() or flat() or clock - kick_at < KICK_REST: return
	kick_at = clock
	var best := -1
	for index in cargo.size():
		var gap: float = (float(cargo[index].x) - sailor) * facing
		if gap < -20.0 or gap > KICK_REACH: continue
		if best < 0 or gap < (float(cargo[best].x) - sailor) * facing: best = index
	if best < 0: return
	cargo[best].v = facing * KICK / lerpf(1.0, 1.35, clampf(weight_of(cargo[best].kind) - 0.5, 0.0, 1.0))
	sound(52)


func _capsize() -> void:
	sound(THUNDER)
	hanging = {}
	if touched: fine(TIP_FINE)
	fall("船翻了，扣 %d 分" % TIP_FINE if touched else "船翻了", FLIPPED)


## She goes over slowly; everybody has time to watch.
func _go_over(delta: float) -> void:
	var part := (clock - down_at) / FLIPPED
	if part < 0.62:
		tilt = move_toward(tilt, signf(tilt) * 1.25, delta * 0.7)
		for index in range(cargo.size() - 1, -1, -1):
			cargo[index].v += GRAVITY * sin(tilt) * delta
			cargo[index].x += cargo[index].v * delta
			if absf(cargo[index].x) > DECK:
				falling.append({"kind": cargo[index].kind, "x": cargo[index].x, "v": cargo[index].v, "at": clock})
				cargo.remove_at(index)
		sailor = clampf(sailor + sin(tilt) * 420.0 * delta, -DECK, DECK)
	else:
		cargo.clear()
		roll = 0.0
		tilt = move_toward(tilt, 0.0, delta * 2.6)
		sailor = 0.0
		_next = 0.6
		count_at = COUNT


func _picture(into: Dictionary) -> void:
	into.tilt = tilt
	into.sailor = sailor
	into.facing = facing
	into.walked = walked
	into.moving = axis() != 0 and not flat()
	into.cargo = cargo
	into.hanging = hanging
	into.air = AIR
	into.falling = falling
	into.count_at = count_at
	into.count = COUNT
	into.counted_at = counted_at
	into.counted = counted
	into.paid = paid
	into.worth = worth()
	into.kick_at = kick_at
	into.flat_at = flat_at
	into.flat = flat()
	into.deck = DECK
	into.over = OVER
