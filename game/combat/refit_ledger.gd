extends RefCounted
## Everything the fights leave in the save: parts, film, refits, best runs,
## recovered names. One plain versioned dictionary; every read goes through
## `validated`, so an old or damaged save falls back field by field.

const Modules = preload("res://game/combat/data/modules.gd")
const Encounters = preload("res://game/combat/data/encounters.gd")
const Contracts = preload("res://game/combat/data/contracts.gd")
const Names = preload("res://game/combat/data/missing_names.gd")
const VERSION := 1
const MOST := 9999
## A save from before the fights existed starts with at most this much.
const WELCOME_BACK := 6
## Sticker stamps film can develop early: how many there are, and the price.
const STAMP_IDS := 64
const STAMP_FILM := 3
const RANKS := ["", "C", "B", "A", "S"]
const EMPTY := {
	"version": VERSION, "parts": 0, "film": 0, "stamps": [], "owned": [], "worn": [], "names": 0, "fights": 0,
	"best": {}, "contracts": {}, "claimed": [-1, -1, -1, -1], "dropped": 0, "dropped_at": [], "met": [], "refunds": 0,
	"closest": {},
}
## A smaller share of a boss's health than this is not worth calling progress.
const FARTHER := 0.03


static func fresh() -> Dictionary:
	return EMPTY.duplicate(true)


static func validated(value: Variant) -> Dictionary:
	var ledger := fresh()
	if value == null: return ledger
	if not value is Dictionary:
		push_warning("The refit ledger in the save is damaged; starting a new one.")
		return ledger
	var raw: Dictionary = value
	for key: String in ["parts", "film", "names", "fights", "dropped", "refunds"]: ledger[key] = clampi(_whole(raw.get(key, 0)), 0, MOST)
	for id: Variant in (raw.stamps if raw.get("stamps") is Array else []):
		if (id is int or id is float) and _whole(id) >= 0 and _whole(id) < STAMP_IDS and _whole(id) not in ledger.stamps: ledger.stamps.append(_whole(id))
	ledger.names = mini(ledger.names, Names.TOTAL)
	# A refit without the one before it cannot happen; drop what does not chain.
	var owned: Array = raw.owned if raw.get("owned") is Array else []
	for line: Dictionary in Modules.LINES:
		for id: String in Modules.ORDER[line.id]:
			if not owned.has(id): break
			ledger.owned.append(id)
	for id: Variant in (raw.worn if raw.get("worn") is Array else []):
		if id is String and ledger.owned.has(id) and not ledger.worn.has(id) and ledger.worn.size() < Modules.SLOTS and _fits(ledger.worn, id): ledger.worn.append(id)
	for id: Variant in (raw.met if raw.get("met") is Array else []):
		if id is String and not ledger.met.has(id) and ledger.met.size() < 32: ledger.met.append(id)
	var best: Dictionary = raw.best if raw.get("best") is Dictionary else {}
	for id: Variant in best:
		if not Encounters.TABLE.has(id) or not best[id] is Dictionary: continue
		var row: Dictionary = best[id]
		var rank := str(row.get("rank", ""))
		ledger.best[id] = {"rank": rank if RANKS.has(rank) else "C", "seconds": clampf(_number(row.get("seconds", 0.0)), 0.0, 3600.0), "combo": clampi(_whole(row.get("combo", 0)), 0, MOST), "clears": clampi(_whole(row.get("clears", 1)), 1, MOST)}
	var closest: Dictionary = raw.closest if raw.get("closest") is Dictionary else {}
	for id: Variant in closest:
		if Encounters.TABLE.has(id) and Encounters.TABLE[id].has("boss") and (closest[id] is float or closest[id] is int) and is_finite(float(closest[id])): ledger.closest[id] = clampf(float(closest[id]), 0.0, 1.0)
	var contracts: Dictionary = raw.contracts if raw.get("contracts") is Dictionary else {}
	for id: Variant in contracts:
		if Contracts.TABLE.has(id): ledger.contracts[id] = clampi(_whole(contracts[id]), 0, MOST)
	var claimed: Array = raw.claimed if raw.get("claimed") is Array else []
	if claimed.size() == 4:
		for index in range(4): ledger.claimed[index] = clampi(_whole(claimed[index]), -1, MOST)
	var at: Array = raw.dropped_at if raw.get("dropped_at") is Array else []
	if at.size() == 3 and at.all(func(value: Variant) -> bool: return (value is float or value is int) and is_finite(float(value))): ledger.dropped_at = [_number(at[0]), _number(at[1]), _number(at[2])]
	else: ledger.dropped = 0
	return ledger


static func _whole(value: Variant) -> int:
	return int(value) if (value is int or value is float) and is_finite(float(value)) else 0


static func _number(value: Variant) -> float:
	return float(value) if (value is int or value is float) and is_finite(float(value)) else 0.0


# --- refits ---------------------------------------------------------------------

static func owns(ledger: Dictionary, id: String) -> bool:
	return ledger.owned.has(id)


## "" when it can be bought, else why not: "owned", "need", "price".
static func refusal(ledger: Dictionary, id: String) -> String:
	if not Modules.has(id): return "need"
	if ledger.owned.has(id): return "owned"
	var before := Modules.need(id)
	if not before.is_empty() and not ledger.owned.has(before): return "need"
	if int(ledger.parts) < int(Modules.TABLE[id].parts) or int(ledger.film) < int(Modules.TABLE[id].film): return "price"
	return ""


static func buy(ledger: Dictionary, id: String) -> bool:
	if not refusal(ledger, id).is_empty(): return false
	ledger.parts -= int(Modules.TABLE[id].parts)
	ledger.film -= int(Modules.TABLE[id].film)
	ledger.owned.append(id)
	# A new refit goes straight into a free slot: the next fight should show it.
	if ledger.worn.size() < Modules.SLOTS and _fits(ledger.worn, id): ledger.worn.append(id)
	return true


## Only one power move at a time; they share the same buttons.
static func _fits(worn: Array, id: String) -> bool:
	if not Modules.TABLE[id].get("ultimate", false): return true
	return not worn.any(func(other: Variant) -> bool: return Modules.TABLE[other].get("ultimate", false))


## Puts a refit on or takes it off. The oldest one makes room when all slots are full.
static func toggle(ledger: Dictionary, id: String) -> bool:
	if ledger.worn.has(id):
		ledger.worn.erase(id)
		return true
	if not ledger.owned.has(id): return false
	if not _fits(ledger.worn, id):
		for other: String in ledger.worn.duplicate():
			if Modules.TABLE[other].get("ultimate", false): ledger.worn.erase(other)
	while ledger.worn.size() >= Modules.SLOTS: ledger.worn.pop_front()
	ledger.worn.append(id)
	return true


## Film also develops a sticker stamp before its zone has given it away.
static func buy_stamp(ledger: Dictionary, id: int) -> bool:
	if id < 0 or id >= STAMP_IDS or id in ledger.stamps or int(ledger.film) < STAMP_FILM: return false
	ledger.film -= STAMP_FILM
	ledger.stamps.append(id)
	return true


## The refit closest to being affordable: {"id", "parts", "film"} still missing.
static func next_goal(ledger: Dictionary) -> Dictionary:
	var best := {}
	for line: Dictionary in Modules.LINES:
		for id: String in Modules.ORDER[line.id]:
			if ledger.owned.has(id): continue
			var row: Dictionary = Modules.TABLE[id]
			var parts := maxi(0, int(row.parts) - int(ledger.parts))
			var film := maxi(0, int(row.film) - int(ledger.film))
			if best.is_empty() or parts + film < int(best.parts) + int(best.film): best = {"id": id, "parts": parts, "film": film}
			break
	return best


# --- income ----------------------------------------------------------------------

## Pays for what the island recorded since last time: a first medal is film, a
## gold or a devil shot is parts. Counting records means no game needs to know.
## counts: ordinary shots, devil shots, field medals, field golds.
static func claim(ledger: Dictionary, counts: Array) -> Vector2i:
	var old: Array = ledger.claimed
	var gain := Vector2i.ZERO
	var first := int(old[0]) < 0
	for index in range(4):
		var fresh_ones := maxi(0, int(counts[index]) - maxi(0, int(old[index])))
		if index in [1, 3]: gain.x += fresh_ones * 2
		else: gain.y += fresh_ones
		old[index] = maxi(int(old[index]), int(counts[index]))
	if first: gain = Vector2i(mini(gain.x, WELCOME_BACK), mini(gain.y, WELCOME_BACK))
	ledger.parts = mini(MOST, int(ledger.parts) + gain.x)
	ledger.film = mini(MOST, int(ledger.film) + gain.y)
	return gain


## Banks a finished fight. Returns what changed, for the result card.
static func bank(ledger: Dictionary, outcome: Dictionary, contract := "") -> Dictionary:
	var report := {"parts": 0, "film": int(outcome.get("film", 0)), "bonus": 0, "first": false, "new_best": false, "contract": "", "next": {}}
	ledger.film = mini(MOST, int(ledger.film) + int(report.film))
	ledger.names = clampi(maxi(int(ledger.names), int(outcome.get("names_known", 0))), 0, Names.TOTAL)
	if bool(outcome.get("cleared", false)):
		var id := str(outcome.get("encounter", ""))
		ledger.fights = mini(MOST, int(ledger.fights) + 1)
		report.bonus = int(outcome.get("bonus_parts", 0))
		report.parts = int(outcome.get("parts", 0)) + int(report.bonus)
		if Encounters.TABLE.has(id) and contract.is_empty():
			var old: Dictionary = ledger.best.get(id, {})
			var rank := str(outcome.get("rank", "C"))
			var seconds := float(outcome.get("seconds", 0.0))
			report.first = old.is_empty()
			if old.is_empty():
				ledger.best[id] = {"rank": rank, "seconds": seconds, "combo": int(outcome.get("max_combo", 0)), "clears": 1}
				if Encounters.TABLE[id].has("boss"): report.parts += 5
			else:
				report.new_best = RANKS.find(rank) > RANKS.find(str(old.rank)) or seconds < float(old.seconds)
				old.rank = rank if RANKS.find(rank) > RANKS.find(str(old.rank)) else old.rank
				old.seconds = minf(float(old.seconds), seconds)
				old.combo = maxi(int(old.combo), int(outcome.get("max_combo", 0)))
				old.clears = mini(MOST, int(old.clears) + 1)
		if not contract.is_empty() and Contracts.met(contract, outcome):
			var times := int(ledger.contracts.get(contract, 0))
			var row: Dictionary = Contracts.TABLE[contract]
			report.contract = contract
			report.parts += int(row.parts) if times == 0 else ceili(int(row.parts) / 2.0)
			if times == 0:
				report.film += int(row.film)
				ledger.film = mini(MOST, int(ledger.film) + int(row.film))
			ledger.contracts[contract] = mini(MOST, times + 1)
		ledger.parts = mini(MOST, int(ledger.parts) + int(report.parts))
	report.next = next_goal(ledger)
	return report


## Remembers how little health a boss had left after the best of the lost fights.
## Returns {before, farther} for the result page: farther only when there was a try
## before this one, it was clearly worse, and he has never been beaten.
static func come_closer(ledger: Dictionary, encounter: String, left: float) -> Dictionary:
	var known: bool = ledger.closest.has(encounter)
	var before := float(ledger.closest.get(encounter, 1.0))
	ledger.closest[encounter] = snappedf(minf(before, left), 0.001)
	return {"before": before, "farther": known and not ledger.best.has(encounter) and before - left >= FARTHER}


## A boss once faced can be fought again from the book, won or not.
static func meet(ledger: Dictionary, encounter: String) -> void:
	if Encounters.TABLE.has(encounter) and not ledger.met.has(encounter): ledger.met.append(encounter)


## The boss a district owes the player: all its machines beaten, he himself not
## yet. The registrar sits below everything and waits for the other three.
static func boss_due(ledger: Dictionary, region: String) -> String:
	var boss := ""
	for id: String in Encounters.TABLE:
		if Encounters.TABLE[id].region == region and Encounters.TABLE[id].has("boss"): boss = id
	if boss.is_empty() or ledger.best.has(boss): return ""
	for id in Encounters.patrols(region):
		if not ledger.best.has(id): return ""
	if boss == "boss_registrar":
		for id: String in Encounters.TABLE:
			if id != boss and Encounters.TABLE[id].has("boss") and not ledger.best.has(id): return ""
	return boss


## Parts lost with a fight wait where it happened, one bag at a time.
static func drop(ledger: Dictionary, parts: int, at: Vector3) -> void:
	if parts <= 0: return
	# Losing again on the same spot adds to the pile already lying there.
	var lying := int(ledger.dropped) if dropped_spot(ledger).distance_to(at) < 1.0 else 0
	ledger.dropped = mini(MOST, lying + parts)
	ledger.dropped_at = [at.x, at.y, at.z]


static func dropped_spot(ledger: Dictionary) -> Vector3:
	return Vector3(ledger.dropped_at[0], ledger.dropped_at[1], ledger.dropped_at[2]) if int(ledger.dropped) > 0 and ledger.dropped_at.size() == 3 else Vector3.INF


static func pick_up(ledger: Dictionary) -> int:
	var parts := int(ledger.dropped)
	ledger.parts = mini(MOST, int(ledger.parts) + parts)
	ledger.dropped = 0
	ledger.dropped_at = []
	return parts
