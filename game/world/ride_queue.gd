extends RefCounted
## The people at a ride's gate. Nobody is added for it: whoever is out walking
## anyway lines up along the rail while the player is near, and one or two more stop
## to watch and wave while the player is on it. The gate itself always stays free.
const Catalog := preload("res://game/rides/ride_catalog.gd")
## Metres between the player and the gate: the line forms here, and breaks up there.
const NEAR := 24.0
const FAR := 29.0
const LINE := 3
const WATCHERS := 2
## Farther than this nobody comes over for it.
const COME := 13.0
const THINK := 0.4
## A car this near gets waved at.
const WAVE := 8.0
const APART := 1.05

## The ride they stand at, or "".
var id := ""
var line: Array[Vector3] = []
var watch: Array[Vector3] = []

var _park: Node3D
var _wait := 0.0
## Whoever has no straight way to a place of this ride.
var _tried := {}


func _init(park: Node3D) -> void:
	_park = park


func riding() -> bool:
	var host: Variant = _park.world.get("ride_host")
	return is_instance_valid(host) and host.is_riding()


## Where the player's car is during a run, else nowhere.
func car() -> Vector3:
	return _park.world.player.global_position if riding() else Vector3.INF


func clock() -> float:
	return _park.world.ride_host.clock


func gate() -> Vector3:
	return Catalog.gate_point(id)


func advance(delta: float, at: Vector3) -> void:
	_wait -= delta
	if _wait > 0.0: return
	_wait = THINK
	think(at)


func think(at: Vector3) -> void:
	var next := _nearest(at)
	if next != id: _move_to(next)
	if id.is_empty(): return
	var on := riding()
	if not on:
		for figure: Node3D in _park.figures:
			if figure.post.is_finite() and figure.post in watch: figure.leave_post()
	# Half of the park at most; the others go on walking.
	var room := mini(line.size(), ceili(_park.figures.size() * 0.5))
	for spot: Vector3 in line.slice(0, room): _fill(spot)
	if on:
		for spot in watch: _fill(spot)


## A place that nobody has taken and nobody can see from here, for somebody who is
## about to turn up anyway.
func vacancy(anywhere: bool) -> Vector3:
	if id.is_empty(): return Vector3.INF
	for spot: Vector3 in line.slice(0, mini(line.size(), ceili(_park.wanted() * 0.5))):
		if _taken(spot) or not anywhere and _park._in_view(spot): continue
		return Vector3(spot.x, _park.world.ground_surface_y(spot), spot.z)
	return Vector3.INF


## Kept free for the line: others stop somewhere else.
func holds(spot: Vector3) -> bool:
	return line.any(func(place: Vector3) -> bool: return _gap(place, spot) < _park.ELBOW)


## No way there after all.
func give_up(figure: Node3D) -> void:
	_tried[figure.get_instance_id()] = true
	figure.leave_post()


func _fill(spot: Vector3) -> void:
	for figure: Node3D in _park.figures:
		if figure.post.is_finite() and _gap(figure.post, spot) < 0.1: return
	var best: Node3D = null
	for figure: Node3D in _park.figures:
		if figure.post.is_finite() or figure.busy() or figure.id.begins_with(_park.SAVED) or _tried.has(figure.get_instance_id()): continue
		var far := _gap(figure.position, spot)
		# With reduced motion nobody walks: only who is there already.
		if far > (0.3 if _park._still else COME) or best != null and far >= _gap(best.position, spot): continue
		best = figure
	if best == null: return
	if _gap(best.position, spot) > 0.3 and not _park.way_clear(best.position, spot):
		_tried[best.get_instance_id()] = true
		return
	best.take_post(spot)


func _taken(spot: Vector3) -> bool:
	return _park.figures.any(func(figure: Node3D) -> bool: return _gap(figure.position, spot) < _park.ELBOW or figure.post.is_finite() and _gap(figure.post, spot) < 0.1)


func _nearest(at: Vector3) -> String:
	var host: Variant = _park.world.get("ride_host")
	if not is_instance_valid(host) or not host.live: return ""
	if host.is_riding(): return host.active
	var best := id if not id.is_empty() and _gap(gate(), at) < FAR else ""
	# Between two rides nobody runs back and forth.
	var reach := _gap(gate(), at) - 3.0 if not best.is_empty() else NEAR
	for other: String in Catalog.ROWS:
		var far := _gap(Catalog.gate_point(other), at)
		if far >= reach: continue
		reach = far
		best = other
	return best


func _move_to(next: String) -> void:
	for figure: Node3D in _park.figures:
		if figure.post.is_finite(): figure.leave_post()
	id = next
	_tried.clear()
	line.clear()
	watch.clear()
	if id.is_empty(): return
	# Along the front, away from the gate, on the side with more room. Where the
	# shore or a stall is in the way it bends, towards the lawn or beside the ride.
	for way: Vector2 in [Vector2(1, 0), Vector2(0.7, 0.72), Vector2(0.6, -0.8), Vector2(0.25, -0.97)]:
		for ahead: float in [0.45, 1.1, -0.1]:
			for side: float in [-1.0, 1.0]:
				var row: Array[Vector3] = []
				for place in LINE:
					var spot := _at(Vector3(side * (1.85 + way.x * place * APART), 0, ahead + way.y * place * APART))
					if not _usable(spot): break
					row.append(spot)
				if row.size() > line.size(): line = row
	for ahead: float in [2.5, 3.4, 1.7]:
		for aside: float in [2.3, -2.3, 3.4, -3.4]:
			var spot := _at(Vector3(aside, 0, ahead))
			if watch.size() >= WATCHERS or not _usable(spot): continue
			if (line + watch).all(func(other: Vector3) -> bool: return _gap(other, spot) >= APART): watch.append(spot)


func _at(offset: Vector3) -> Vector3:
	var row: Dictionary = Catalog.ROWS[id]
	return Catalog._placed(row, row.gate + offset)


func _usable(spot: Vector3) -> bool:
	if not _park.stand_ok(spot) or _park.in_front(spot): return false
	var ground := Vector3(spot.x, _park.world.ground_surface_y(spot) + 0.55, spot.z)
	return not _park._solid(ground, ground + Vector3(0, 0, 0.01))


static func _gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
