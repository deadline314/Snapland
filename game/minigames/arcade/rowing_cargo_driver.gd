extends "res://game/minigames/harbor/harbor_driver.gd"
## 浪縫運貨: row contraband to the pier while a searchlight skims the crests.
## Whoever sits in the trough between two waves is out of the light. The crates
## float on the crests, so every bit of pay means climbing up to be seen.
##
## The swell carries a patient boat along by itself. Rowing over the top is
## three times faster. From half time the lamp comes back for a second look.

const START := 96.0
const PIER := 1136.0
const SHELTER := 170.0
const LONG := 336.0
const TALL := 92.0
## Wave height above which the light reaches a boat.
const SKIM := 0.4
const OAR := 520.0
const DRAG := 2.3
const SLOPE := 330.0
const HOLD := 4
const REACH := 46.0
const WARN := 0.9
const SWEEP := 1.45
const HALF := 92.0
const SEEN := 0.13
const PAY: Array[int] = [30, 90, 170, 270, 390]
const DODGE := 12
const BUSTED := 1.7
const FINE := 40
const TURNAROUND := 0.75

var boat := START
var push := 0.0
var cargo := 0
var drift := 0.0
## Crest number -> true while a crate still rides on it.
var crates: Dictionary[int, bool] = {}
var warned_at := -99.0
var sweep_at := -99.0
var back := false
var lamp_gap := 3.0
var exposed := 0.0
var landed_at := -99.0
var landed := 0
var ashore := 0
var grab_at := -99.0
var row_at := 0.0
var lost := 0
var _next := 3.0
var _passed := false
var _seeded := -99


func _init() -> void:
	verb = "躲在兩道浪的中間，不要被燈照到"
	hint = [["← →", "划船"], ["浪峰上", "會被照到"]]
	round_seconds = 50.0
	thresholds = [440, 550, 610]
	verdicts = ["箱子沉下去了，浮上來的是鴨子。", "貨有送到，濕了一箱。", "碼頭的人多塞了一根菸給你。", "顧探照燈的說今晚沒有船。"]
	variants = [
		{"id": "long", "label": "浪很長，燈比較慢", "speed": 58.0, "gap": 3.3, "crates": 0.95},
		{"id": "chop", "label": "浪很急，燈比較勤", "speed": 78.0, "gap": 2.7, "crates": 1.0},
	]
	participation_buttons = HORIZONTAL_INPUT
	score_label = "運費"
	view_script = load("res://game/minigames/arcade/rowing_cargo_view.gd")


func _start() -> void:
	boat = START
	push = 0.0
	cargo = 0
	drift = 0.0
	crates.clear()
	_seeded = 0
	for crest in range(1, 4): crates[crest] = true
	warned_at = -99.0
	sweep_at = -99.0
	back = false
	exposed = 0.0
	landed_at = -99.0
	ashore = 0
	grab_at = -99.0
	row_at = 0.0
	lost = 0
	_next = 2.4
	_passed = false


## 0 in the trough, 1 on the crest.
func height(x: float) -> float:
	return pow(0.5 + 0.5 * cos(TAU * (x - drift) / LONG), 1.35)


func slope(x: float) -> float:
	return (height(x + 5.0) - height(x - 5.0)) * TALL / 10.0


func crest_x(crest: int) -> float:
	return drift + crest * LONG


## Where the lamp points on the water; far off when it is dark.
func light() -> float:
	var part := (clock - sweep_at) / SWEEP
	if part < 0.0 or part > 1.0: return -9999.0
	return lerpf(1400.0, -120.0, part) if back else lerpf(-120.0, 1400.0, part)


func warned() -> bool:
	return clock - warned_at < WARN


func lit(x: float) -> bool:
	return x > SHELTER and x < PIER - 30.0 and absf(x - light()) < HALF and height(x) > SKIM


func busy() -> bool:
	return down() or clock - landed_at < TURNAROUND


func _warm_up(delta: float) -> void:
	_sea(delta)


func _sea(delta: float) -> void:
	drift += float(variant.speed) * delta
	# New crests roll in from the open sea with fresh crates on them.
	while crest_x(-_seeded) > -LONG:
		crates[-_seeded] = rng.randf() < float(variant.crates)
		_seeded += 1
	for crest: int in crates.keys():
		if crest_x(crest) > 1400.0: crates.erase(crest)


func _advance(delta: float) -> void:
	_sea(delta)
	_lamp(delta)
	if busy():
		if down() and clock - down_at > BUSTED * 0.8: boat = START
		return
	if not touched: return
	var way := axis()
	if way != 0: row_at += delta * 1.7
	var strength := OAR / (1.0 + 0.13 * cargo)
	var stream := float(variant.speed) * 0.55
	push += (way * strength - (push - stream) * DRAG - slope(boat) * SLOPE) * delta
	boat = clampf(boat + push * delta, START - 20.0, PIER + 10.0)
	if boat <= START - 20.0: push = maxf(0.0, push)
	_pick_up()
	if boat >= PIER: _land()


func _pick_up() -> void:
	if not touched or cargo >= HOLD: return
	for crest: int in crates:
		if crates[crest] and absf(crest_x(crest) - boat) < REACH and crest_x(crest) > SHELTER:
			crates[crest] = false
			cargo += 1
			grab_at = clock
			sound(60 + cargo * 4)
			say("第 %d 箱" % cargo, true)


func _land() -> void:
	landed = cargo
	ashore += cargo
	landed_at = clock
	cargo = 0
	boat = START
	push = 0.0
	if not touched: return
	add_score(PAY[landed], "收 %d 箱" % landed if landed > 0 else "空船也有算")
	sound(76)
	if landed >= 3: feel(&"big", 1.0, Vector2(1080, 420))


func _lamp(delta: float) -> void:
	if clock - sweep_at <= SWEEP:
		_look(delta)
		return
	if warned(): return
	if warned_at > sweep_at:
		_sweep(false)
		return
	_next -= delta
	if _next > 0.0: return
	warned_at = clock
	sound(LATCH)


func _sweep(returning: bool) -> void:
	sweep_at = clock
	back = returning
	_passed = false
	exposed = 0.0
	_next = float(variant.gap) * lerpf(1.0, 0.62, heat()) * rng.randf_range(0.8, 1.2) * (ASSIST_WINDOW if assisted else 1.0)


func _look(delta: float) -> void:
	var spot := light()
	if clock - sweep_at > SWEEP - 0.03 and not back and heat() > 0.5:
		_sweep(true)
		return
	if busy(): return
	if lit(boat):
		exposed += delta
		if exposed >= window(SEEN): _caught()
		return
	exposed = maxf(0.0, exposed - delta * 0.25)
	if not _passed and absf(boat - spot) < 20.0 and boat > SHELTER:
		_passed = true
		if cargo > 0 and touched:
			add_score(DODGE * cargo)
			feel(&"near", 0.7, Vector2(boat, 330))


func _caught() -> void:
	lost = cargo
	cargo = 0
	exposed = 0.0
	push = 0.0
	sound(CROWD)
	fine(FINE)
	fall(("待在船上不要動，罰 %d" if lost > 0 else "空船他也抓，罰 %d") % FINE, BUSTED)


func _picture(into: Dictionary) -> void:
	into.boat = boat
	into.push = push
	into.cargo = cargo
	into.drift = drift
	into.crates = crates
	into.lost = lost
	into.light = light()
	into.warned = warned()
	into.warned_at = warned_at
	into.back = back
	into.landed_at = landed_at
	into.landed = landed
	into.ashore = ashore
	into.turnaround = TURNAROUND
	into.grab_at = grab_at
	into.row_at = row_at
	into.exposed = clampf(exposed / SEEN, 0.0, 1.0)
	into.rowing = axis()
