extends RefCounted
## Everything in the black market that moves by hand rather than by shader: the
## rotisserie, the extractor fans, the dead umbrella on its stand, the odds board
## and the shop dummy that waves harder when the player comes near. Nothing here
## is saved or scored, and the reduced-motion pose is still.

const Scenery := preload("res://game/world/nightmarket_scenery.gd")
## The dummy notices a visitor this close (metres on the ground).
const TOUT_NOTICE := 3.4
const TOUT_REST := 0.12
const TOUT_CALLING := 0.75
## Seconds a sheet of odds stays up.
const ODDS_SECONDS := 6.0
## What the house pays tonight. Four bets to a sheet.
const ODDS := [
	"新來的撐到天亮　　１：４０\n名冊今晚再少一人　１：１\n剪票兔先動手　　　１：２\n阿浪還清債　　　　１：９０",
	"渡船沉在港內　　　１：６\n有人游出去　　　　１：３１２\n探照燈壞掉　　　　１：１８\n清場提早　　　　　１：３",
	"園長露面　　　　　１：５００\n濾芯再漲　　　　　１：１\n新來的回頭　　　　１：４\n新來的不回頭　　　１：７",
]
const CLOCKS := ["清場前 41 分", "已下注 1,208", "停止退款"]

var world: Node3D
var scenery: Scenery
## True while the dummy is calling the player over.
var tout_calling := false
var _tout_phase := 0.0
var _sheet := -1
var _sheet_left := 0.0

func _init(owner: Node3D, market_scenery: Scenery) -> void:
	world = owner
	scenery = market_scenery
	turn_odds()

func animate(delta: float) -> void:
	scenery.spit.rotate_object_local(Vector3.BACK, delta * 1.4)
	for fan in scenery.fans:
		fan.rotate_object_local(Vector3.BACK, delta * 9.0)
	scenery.parasol_spinner.rotate_y(delta * 0.5)
	_sheet_left -= delta
	if _sheet_left <= 0.0: turn_odds()
	_notice_player()
	# A slow wave for nobody in particular; a quick one for a customer.
	_tout_phase = fposmod(_tout_phase + delta * (10.0 if tout_calling else 2.4), TAU)
	scenery.tout_arm.rotation.z = -((TOUT_CALLING if tout_calling else TOUT_REST) * 0.5 + sin(_tout_phase) * (0.42 if tout_calling else 0.16))

## Reduced motion: nothing turns, and the dummy simply holds its arm up for a visitor.
func hold_still() -> void:
	_notice_player()
	scenery.tout_arm.rotation.z = -(TOUT_CALLING if tout_calling else TOUT_REST)

## Puts the next sheet on the board.
func turn_odds() -> void:
	_sheet = (_sheet + 1) % ODDS.size()
	_sheet_left = ODDS_SECONDS
	(scenery.odds.rows as Label3D).text = ODDS[_sheet]
	(scenery.odds.clock as Label3D).text = CLOCKS[_sheet]

func _notice_player() -> void:
	var player: Node3D = world.player
	if not is_instance_valid(player):
		tout_calling = false
		return
	var away: Vector3 = world.player_spot() - scenery.tout_arm.position
	tout_calling = away.x * away.x + away.z * away.z < TOUT_NOTICE * TOUT_NOTICE
