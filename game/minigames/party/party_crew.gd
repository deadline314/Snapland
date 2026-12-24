extends RefCounted
## Who is playing on this computer: four seats, each empty, held by a person or
## played by the computer. A seat belongs to a device ("left" and "right" half of
## the keyboard, "pad:3"), never to a pad number alone, and it keeps its colour and
## its points when the person leaves: the computer plays on until somebody presses
## a key to take over. Knows nothing about the save or the screen.

## What happened to a seat: joined, back (took over from the computer), left, lost.
signal changed(seat: int, what: String)

const SEATS := 4
const LEAST := 2
const EMPTY := 0
const HUMAN := 1
const CPU := 2

var rows: Array[Dictionary] = []
## How many play once the round starts; the computer fills up to here.
var wanted := SEATS
var playing := false


func _init() -> void:
	for seat in SEATS: rows.append(_blank())


static func _blank() -> Dictionary:
	return {"kind": EMPTY, "device": "", "ready": false, "owner": "", "away": false}


func seat_of(device: String) -> int:
	for seat in SEATS:
		if rows[seat].kind == HUMAN and rows[seat].device == device: return seat
	return -1


func is_human(seat: int) -> bool: return rows[seat].kind == HUMAN
func is_cpu(seat: int) -> bool: return rows[seat].kind == CPU
func device(seat: int) -> String: return str(rows[seat].device)


func humans() -> Array[int]:
	var found: Array[int] = []
	for seat in SEATS:
		if is_human(seat): found.append(seat)
	return found


## Everybody in the running game, people and computer.
func players() -> Array[int]:
	var found: Array[int] = []
	for seat in SEATS:
		if rows[seat].kind != EMPTY: found.append(seat)
	return found


## Sits a device down and returns its seat, or -1 when nothing is free. While a
## game runs only seats of the computer can be taken: first the one this device
## left, then any other that was left, then the rest.
func join(from: String) -> int:
	var seat := seat_of(from)
	if seat >= 0: return seat
	seat = _free_for(from)
	if seat < 0: return -1
	rows[seat] = {"kind": HUMAN, "device": from, "ready": false, "owner": from, "away": false}
	wanted = maxi(wanted, humans().size())
	changed.emit(seat, "back" if playing else "joined")
	return seat


func _free_for(from: String) -> int:
	if not playing:
		for seat in SEATS:
			if rows[seat].kind == EMPTY: return seat
		return -1
	var best := -1
	var rank := 0
	for seat in SEATS:
		if not is_cpu(seat): continue
		var here := 3 if rows[seat].owner == from else 2 if rows[seat].away else 1
		if here > rank:
			best = seat
			rank = here
	return best


## `why` is "left" for somebody who chose to go and "lost" for a pad that did.
func leave(from: String, why := "left") -> int:
	var seat := seat_of(from)
	if seat < 0: return -1
	if playing: rows[seat] = {"kind": CPU, "device": "", "ready": false, "owner": from, "away": true}
	else: rows[seat] = _blank()
	changed.emit(seat, why)
	return seat


func set_ready(seat: int, yes := true) -> void:
	if is_human(seat): rows[seat].ready = yes


func all_ready() -> bool:
	var here := humans()
	return not here.is_empty() and here.all(func(seat: int) -> bool: return rows[seat].ready)


## More or fewer players in total; never fewer than the people who are here.
func change_wanted(by: int) -> void:
	wanted = clampi(wanted + by, maxi(LEAST, humans().size()), SEATS)


## The game starts: the computer takes empty seats, first to last.
func start() -> void:
	wanted = clampi(wanted, maxi(LEAST, humans().size()), SEATS)
	for seat in SEATS:
		if players().size() >= wanted: break
		if rows[seat].kind == EMPTY: rows[seat].kind = CPU
	playing = true


## Back in the lobby: the computer gets up, the people stay where they are.
func gather() -> void:
	playing = false
	for seat in SEATS:
		if is_human(seat): rows[seat].ready = false
		else: rows[seat] = _blank()
