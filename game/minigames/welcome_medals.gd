extends RefCounted
## One medal scale for the first twelve games, like every arcade booth: passing is
## bronze, gold is what the little devil's sticker asks for (with help it is still a
## gold, only without the sticker), and silver stands in between.

const SILVER := {
	"balloon_delivery": "失誤不超過兩次",
	"kite_rings": "至少三個環從正中間穿過",
	"fountain_timing": "至少兩次跳得完美",
	"crowd_traffic": "六隊過完有 380 分以上",
	"hat_catching": "至少四頂用正中間接到",
	"ribbon_rhythm": "踩中七拍以上",
	"flower_pipes": "三張工單總共轉 25 次以內",
	"sign_balance": "穩住六段以上",
	"shadow_alignment": "三輪都合格",
	"bubble_photo": "三張照片都合格",
	"bench_swap": "三桌都沒有重排",
	"melody_memory": "敲錯不超過一次",
}
const STILL: Array[String] = ["", "還能拿銅牌", "還能拿銀牌", "還能拿金牌"]
const CROWD_SILVER := 380
const PIPE_SILVER := 25


static func has(mode: String) -> bool:
	return SILVER.has(mode)


## Said wherever the rules are, before anybody starts.
static func rule(mode: String) -> String:
	return "過關就有銅牌，%s就有銀牌，做到小惡魔拍貼的條件就有金牌。" % SILVER[mode] if has(mode) else ""


## Stands beside the progress all through the round.
static func hope(session: Control) -> String:
	return STILL[reach(session)] if has(str(session.mode)) else ""


## The medal a finished round earned.
static func earned(session: Control, success: bool, devil: bool) -> int:
	if not success: return 0
	if devil: return 3
	# The sticker and the gold ask for the same thing; only help sets them apart.
	var tier := maxi(1, reach(session, true))
	return tier if session.assisted else mini(tier, 2)


## The best medal still possible (0 once the round cannot be passed), or with `over` the one the round comes to.
static func reach(session: Control, over := false) -> int:
	match str(session.mode):
		"balloon_delivery": return _tier(session.mistakes == 0, session.mistakes <= 2)
		"kite_rings":
			var kite: RefCounted = session.kite_model
			var off: int = (5 if over else kite.ring_index) - kite.center_hits
			return _tier(off == 0 and kite.rescues_used == 0, off <= 2)
		"fountain_timing":
			var off: int = (3 if over else session.fountain_attempts) - session.fountain_grades.count("完美")
			return _tier(off <= 0, off <= 1, session.mistakes == 0)
		"crowd_traffic":
			var crowd: RefCounted = session.crowd_model
			var best: int = crowd.score
			if not over:
				best += (6 - crowd.safe_count) * 70
				if not session.score_events.any(func(row: Dictionary) -> bool: return str(row.get("key", "")) == "crowd_group_%d" % crowd.RESCUE_INDEX): best += 50
			return _tier(best >= crowd.DEVIL_SCORE, best >= CROWD_SILVER, crowd.missed_count == 0)
		"hat_catching":
			var hats: RefCounted = session.hat_model
			var off: int = (6 if over else hats.caught + hats.misses) - hats.center_catches
			return _tier(off == 0, off <= 2, hats.misses <= 6 - hats.ORDINARY_CATCHES)
		"ribbon_rhythm":
			var ribbon: RefCounted = session.ribbon_model
			var beats: int = ribbon.GESTURES.size() if over else ribbon.gesture_index
			return _tier(ribbon.precise_count == beats and ribbon.error_count == 0, beats - ribbon.correct_count <= 1, beats - ribbon.correct_count <= ribbon.GESTURES.size() - ribbon.ORDINARY_SUCCESS_HITS)
		"flower_pipes":
			var pipes: RefCounted = session.pipe_model
			var tidy := true
			for index in pipes.orders.size():
				tidy = tidy and pipes.order_turns[index] <= int(pipes.orders[index].turn_par)
			return _tier(tidy, session.move_count <= PIPE_SILVER)
		"sign_balance":
			var board: RefCounted = session.sign_model
			var stages: int = board.STAGE_COUNT if over else board.stage
			return _tier(board.precise_stages == stages and board.impacts == 0, stages - board.safe_stages <= 1, stages - board.safe_stages <= 2)
		"shadow_alignment":
			var shadow: RefCounted = session.shadow_model
			var cast: int = 3 if over else shadow.qualified_count + shadow.misses
			return _tier(shadow.perfect_count == cast and shadow.misses == 0, shadow.qualified_count == cast, shadow.misses <= 1)
		"bubble_photo":
			var shots: Dictionary = session.bubble_model.snapshot()
			var taken: int = 3 if over else shots.photos.size()
			return _tier(int(shots.perfect_count) == taken, int(shots.qualified_count) == taken, taken - int(shots.qualified_count) <= 1)
		"bench_swap":
			var bench: RefCounted = session.bench_model
			var shortest: bool = over or bench.moves <= bench.optimal_moves
			for row: Dictionary in bench.snapshot().ledger:
				if bool(row.solved): shortest = shortest and int(row.moves) == int(row.optimal_moves)
			return _tier(shortest and not bench._had_retry, not bench._had_retry)
		"melody_memory":
			var melody: RefCounted = session.melody_model
			return _tier(melody.error_count == 0 and melody.close_notes == 0, melody.error_count <= 1)
	return 1


static func _tier(gold: bool, silver: bool, bronze := true) -> int:
	return 0 if not bronze else (3 if gold else (2 if silver else 1))
