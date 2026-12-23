extends Node3D
## The people who live in one part of the park, each beside the spot where they
## talk. Who stands where, what they do and which part of their sheet shows it is
## data (game/data/residents.json); this script only places them and lets them work.
## A group belongs to the district (or the island's coast) that built it and
## sleeps with it. Someone off screen costs nothing.

const TABLE := "res://game/data/residents.json"
const ART := "res://assets/characters/residents/%s.webp"
const Silhouette := preload("res://game/world/actor_shadow_silhouette.gd")
## The cell every person has: standing still, looking up.
const LOOK := "look"
## Metres at which someone notices the walker, and at which they forget them again.
const NOTICE := 3.0
const FORGET := 4.2
## How long a glance lasts before the work goes on, in seconds.
const GLANCE := 2.4
const TURN_SECONDS := 0.16
const BODY := Vector2(0.86, 0.42)

static var _table: Dictionary = {}
static var _warned: Dictionary = {}

var figures: Array[Figure] = []
var world: Node3D


static func table() -> Dictionary:
	if _table.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
		if parsed is Dictionary and parsed.get("people") is Dictionary and parsed.get("posts") is Array:
			_table = parsed
		else:
			_warn(TABLE, "Residents: %s is missing or invalid; nobody stands in the park." % TABLE)
			_table = {"people": {}, "posts": [], "pixels_per_metre": 112.0}
	return _table


static func _warn(key: String, message: String) -> void:
	if _warned.has(key): return
	_warned[key] = true
	push_warning(message)


static func art(person: String) -> Texture2D:
	var path := ART % person
	var sheet := load(path) as Texture2D if ResourceLoader.exists(path) else null
	if sheet == null: _warn(path, "Residents: %s is missing; %s stays unseen." % [path, person])
	return sheet


## Stands everyone posted to `region` in `owner_world`; "coast" is the island's own.
func settle(owner_world: Node3D, region: String) -> void:
	name = "Residents"
	world = owner_world
	for post: Dictionary in table().posts:
		if str(post.region) == region: _stand(post)
	set_reduced_motion(bool(world.reduced_motion))
	world._actor_light_changed.connect(_on_light_changed)
	_face_sun()


## Someone who moves in later, such as a rider who has come back.
func add_post(post: Dictionary) -> void:
	var figure := _stand(post)
	if figure == null: return
	figure.set_still(bool(world.reduced_motion))
	_face_sun()


func _stand(post: Dictionary) -> Figure:
	var person: Dictionary = table().people.get(str(post.who), {})
	var sheet := art(str(post.who)) if not person.is_empty() else null
	if sheet == null: return null
	var figure := Figure.new()
	add_child(figure)
	figure.stand(self, person, post, sheet)
	figure.set_meta("person", str(post.who))
	figures.append(figure)
	# Their corner knows the photo they would like. Looked up late: it reads this table.
	load("res://game/photo/wish_corner.gd").attach(figure, str(post.who), figures.size())
	return figure


## Someone who is on a ride is not also standing beside it.
func set_away(person: String, away: bool) -> void:
	for figure in figures:
		if figure.has_meta("person") and figure.get_meta("person") == person: figure.visible = not away


## The world sends this before it turns the sun, so the shadows follow a moment later.
func _on_light_changed(_parameter: StringName, _value: Vector4) -> void:
	_face_sun.call_deferred()


func _face_sun() -> void:
	# The world can leave the tree before a deferred turn comes round.
	if not world.is_inside_tree(): return
	var sun: DirectionalLight3D = world._host().sun
	for figure in figures:
		if is_instance_valid(sun): figure.shadow.face_light(-sun.global_basis.z, world._view_basis.x)


func set_reduced_motion(still: bool) -> void:
	for figure in figures: figure.set_still(still)


## Names of everyone in the running conversation; an empty list ends it.
func listen(names: Array) -> void:
	for figure in figures: figure.set_listening(figure.shown_name in names)


## The figure of a named resident here, or null.
func figure_of(shown_name: String) -> Figure:
	for figure in figures:
		if figure.shown_name == shown_name: return figure
	return null


## One person at one post. The node stands on the ground between their soles.
class Figure extends Node3D:
	var shown_name := ""
	var sprite: Sprite3D
	var shadow: Silhouette
	var cell := ""
	var listening := false
	var still := false
	var on_screen := false
	var _group: Node3D
	var _cells: Dictionary
	var _script: Array
	var _step := -1
	var _left := 0.0
	var _beat := 0.0
	var _clock := 0.0
	var _glance := 0.0
	var _greeted := false
	## Which way they work, and which way they face now (true = left).
	var _works_left := false
	var _faces_left := false
	var _turn := 0.0
	var _next_cell := ""
	var _material: ShaderMaterial

	func stand(group: Node3D, person: Dictionary, post: Dictionary, sheet: Texture2D) -> void:
		_group = group
		shown_name = str(person.name)
		name = "Resident_%s_%d" % [post.who, _group.figures.size()]
		_cells = person.cells
		_script = post.get("script", person.script)
		_works_left = str(post.get("facing", "right")) == "left"
		_faces_left = _works_left
		var place: Node3D = group.world
		position = Vector3(post.at[0], 0.0, post.at[1])
		position.y = float(post.at[2]) if post.at.size() > 2 else place.ground_surface_y(place.to_global(position)) if place.embedded_in == null else place.district_ground_y(position)
		sprite = Sprite3D.new()
		sprite.texture = sheet
		sprite.region_enabled = true
		sprite.pixel_size = 1.0 / float(_group.table().pixels_per_metre)
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_material = place._set_living_sprite_material(sprite, 1, position.x, 0.5, 0, false)
		add_child(sprite)
		shadow = Silhouette.new()
		add_child(shadow)
		_ground_mark(place)
		var watch := VisibleOnScreenNotifier3D.new()
		watch.aabb = AABB(Vector3(-1.4, -0.2, -1.4), Vector3(2.8, 2.9, 2.8))
		watch.screen_entered.connect(_set_on_screen.bind(true))
		watch.screen_exited.connect(_set_on_screen.bind(false))
		add_child(watch)
		_next_step()
		# Neighbours never start on the same beat.
		_left *= fposmod(position.x * 0.37 + position.z * 0.61, 1.0)
		set_process(false)

	func _ground_mark(place: Node3D) -> void:
		var materials: Dictionary = place.material_cache
		if not materials.has("actor_contact"): place._make_contact_shadow_material(true)
		var mark := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = BODY
		mark.mesh = plane
		mark.material_override = materials.actor_contact
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.position.y = 0.03
		add_child(mark)

	func _set_on_screen(seen: bool) -> void:
		on_screen = seen
		set_process(seen and not still)

	func set_still(value: bool) -> void:
		still = value
		set_process(on_screen and not still)
		if still:
			sprite.scale.x = 1.0
			_turn = 0.0
			_lean(0.0)
			_show(LOOK if listening else str(_script[0][0]), _works_left)

	func set_listening(value: bool) -> void:
		if value == listening: return
		listening = value
		if still:
			_show(LOOK if listening else str(_script[0][0]), _wants_left() if listening else _works_left)
		elif listening: _look_up()
		else: _glance = 0.9

	## True when the walker stands on the camera's left of them.
	func _wants_left() -> bool:
		var across: float = (_walker() - global_position).dot(_group.world._view_basis.x)
		return _faces_left if absf(across) < 0.3 else across < 0.0

	func _walker() -> Vector3:
		return _group.world._host().player.global_position

	func _process(delta: float) -> void:
		work(delta)

	## One slice of their day; tests call it directly.
	func work(delta: float) -> void:
		_clock += delta
		if _turn > 0.0:
			_turn = maxf(0.0, _turn - delta)
			var side := absf(_turn / TURN_SECONDS * 2.0 - 1.0)
			if _turn <= TURN_SECONDS * 0.5 and not _next_cell.is_empty():
				_show(_next_cell, _faces_left)
				_next_cell = ""
			sprite.scale.x = maxf(0.12, side)
		var gap := Vector2(_walker().x - global_position.x, _walker().z - global_position.z).length()
		if gap > FORGET: _greeted = false
		elif gap < NOTICE and not _greeted:
			_greeted = true
			_look_up()
		if listening or _glance > 0.0:
			_glance -= delta
			if _wants_left() != _faces_left: _turn_to(LOOK, not _faces_left)
			if not listening and _glance <= 0.0:
				_step -= 1
				_next_step()
			return
		_left -= delta
		if _left <= 0.0: _next_step()
		elif _beat > 0.0: _lean(0.035 if fposmod(_clock, _beat) < _beat * 0.4 else 0.0)

	func _look_up() -> void:
		_glance = GLANCE
		_lean(0.0)
		_turn_to(LOOK, _wants_left())

	## A step is [cell, seconds, beat]; the beat is the rhythm the body rocks to.
	func _next_step() -> void:
		_step = (_step + 1) % _script.size()
		var step: Array = _script[_step]
		_left = float(step[1])
		_beat = float(step[2]) if step.size() > 2 else 0.0
		_lean(0.0)
		if cell.is_empty(): _show(str(step[0]), _works_left)
		elif _faces_left != _works_left or cell == LOOK: _turn_to(str(step[0]), _works_left)
		else: _show(str(step[0]), _works_left)

	func _turn_to(next: String, left: bool) -> void:
		if next == cell and left == _faces_left and _next_cell.is_empty(): return
		_next_cell = next
		_faces_left = left
		if _turn <= 0.0: _turn = TURN_SECONDS

	func _lean(amount: float) -> void:
		_material.set_shader_parameter("lean", -amount if _faces_left else amount)

	func _show(next: String, left: bool) -> void:
		cell = next
		_faces_left = left
		var area: Array = _cells.get(next, _cells[LOOK])
		var size := Vector2(area[2], area[3])
		var sole := float(area[4]) if area.size() > 4 else size.x * 0.5
		sprite.flip_h = left
		sprite.region_rect = Rect2(Vector2(area[0], area[1]), size)
		# The node is the ground between the soles, whatever the arms are doing.
		var across := (size.x * 0.5 - sole) * (-1.0 if left else 1.0)
		sprite.offset = Vector2(across, size.y * 0.5)
		var sheet := sprite.texture.get_size()
		_material.set_shader_parameter("uv_rect", Vector4(area[0] / sheet.x, area[1] / sheet.y, size.x / sheet.x, size.y / sheet.y))
		var view: Basis = _group.world._view_basis
		shadow.configure_static(sprite, view.x * across * sprite.pixel_size, size.y * sprite.pixel_size / view.y.y)
