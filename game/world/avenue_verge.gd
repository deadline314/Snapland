extends RefCounted
## What grows and stands beside the walks the park still looks after: tufts and
## flowers in batches (one draw per kind, they lean away from the walker like the
## trees do), a bench, and three painted boards to have a picture taken with.
const IslandLayout := preload("res://game/world/island_layout.gd")
const IslandShape := preload("res://game/world/island_shape.gd")
const IslandScenery := preload("res://game/world/island_scenery.gd")
const ATLAS := "res://assets/world/avenue-verge.webp"
const REGIONS := "res://assets/world/avenue-verge-regions.json"
## Metres tall, and how much of the picture's width touches the ground.
const PLANTS := {"grass_tall": [0.62, 0.7], "clover": [0.36, 0.9], "daisies": [0.62, 0.8], "lavender": [0.78, 0.7]}
## Where the walks stop being looked after, a little inside the line.
const REACH := 45.0
## id: [x, z, metres tall, what the hint line calls it]
const BOARDS := {
	"board_wings": [Vector2(5.6, -26.4), 2.35, "站到翅膀前面拍照"],
	"board_moon": [Vector2(-10.6, -35.0), 2.5, "跟大月亮拍照"],
	"board_shark": [Vector2(1.6, -42.6), 2.3, "讓鯊魚咬著拍照"],
}
## Metres in front of a board where the player stands for the picture.
const MARK := 1.5
## Height of the little boarded stage each board stands on.
const DECK := 0.12
const BENCH := Vector2(-0.4, -37.4)


static func build(world: Node3D) -> void:
	world._load_foliage_file(ATLAS, REGIONS)
	if not world.foliage_textures.has("grass_tall"): return
	for id: String in BOARDS:
		var spot: Vector2 = BOARDS[id][0]
		_deck(world, spot)
		world._foliage_sprite(id, Vector3(spot.x, IslandLayout.LAWN_Y + DECK, spot.y), BOARDS[id][1])
		keep_out(world, spot + Vector2(0, 0.35), Vector3(1.7, 1.6, 0.3))
		world._point("stand:" + id, BOARDS[id][2], mark(id) + Vector3(0, 0.02, 0))
	world._foliage_sprite("bench_painted", Vector3(BENCH.x, world._ground_surface_y(Vector3(BENCH.x, 0, BENCH.y)), BENCH.y), 1.05)
	keep_out(world, BENCH + Vector2(0, 0.3), Vector3(1.7, 0.7, 0.5))
	_plant(world)


## A board needs something to stand on: a low stage with a stone edge, so it reads
## as put there on purpose and not as a cut-out stuck in the grass.
static func _deck(world: Node3D, spot: Vector2) -> void:
	var middle := Vector3(spot.x, IslandLayout.LAWN_Y, spot.y + 0.35)
	world._box(middle + Vector3(0, DECK * 0.5 - 0.03, 0), Vector3(3.0, DECK, 1.9), Color.WHITE).material_override = world._coastal_surface(4, 1.3, Color("#dccdb0"))
	world._box(middle + Vector3(0, DECK * 0.5, 0), Vector3(2.76, DECK, 1.66), Color.WHITE).material_override = world._coastal_surface(1, 1.2, Color("#d8b184"))


static func mark(id: String) -> Vector3:
	var spot: Vector2 = BOARDS[id][0]
	return Vector3(spot.x, IslandLayout.LAWN_Y, spot.y + MARK)


static func keep_out(world: Node3D, spot: Vector2, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = Vector3(spot.x, IslandLayout.LAWN_Y + size.y * 0.5, spot.y)
	world.add_child(body)


static func _roll(value: int) -> float:
	return fposmod(sin(float(value) * 12.9898) * 43758.5453, 1.0)


static func _free(world: Node3D, spot: Vector2) -> bool:
	if spot.distance_to(IslandScenery.UPKEEP_CENTER) > REACH or not IslandShape.on_lawn(spot, 0.8): return false
	if IslandLayout.on_path(spot, 0.42) or IslandLayout.in_pond(spot, 1.0) or IslandLayout.keeps_clear(spot, -1.4): return false
	if IslandLayout.district_surface_y(spot) >= 0.0: return false
	for point: Dictionary in world.points:
		if Vector2(point.position.x, point.position.z).distance_squared_to(spot) < 1.7: return false
	for id: String in BOARDS:
		if absf(spot.x - BOARDS[id][0].x) < 1.5 and spot.y > BOARDS[id][0].y - 0.1 and spot.y < BOARDS[id][0].y + 3.6: return false
	return true


## Beds, not polka dots: plants crowd round a middle, tallest there, and the grass
## between two beds stays open.
static func _plant(world: Node3D) -> void:
	var spots: Dictionary = {}
	for kind: String in PLANTS: spots[kind] = []
	var number := 0
	# Beds along both edges of every walk.
	for path: Dictionary in IslandLayout.paths():
		var line: PackedVector2Array = path.line
		var walked := 0.0
		var next := 1.5
		for index in range(1, line.size()):
			var along := line[index] - line[index - 1]
			walked += along.length()
			if walked < next: continue
			number += 1
			next = walked + 1.3 + _roll(number * 23) * 2.6
			for side: float in [-1.0, 1.0]:
				number += 1
				if _roll(number * 29) < 0.22: continue
				var out := float(path.width) * 0.5 + 0.9 + _roll(number * 31) * 1.1
				_bed(world, spots, line[index] + along.normalized().orthogonal() * side * out, 0.7 + _roll(number * 37) * 0.9, number)
	# And islands of them out on the lawn.
	for x in range(-44, 45, 6):
		for z in range(-44, 48, 6):
			number += 1
			if _roll(number * 11) > 0.6: continue
			_bed(world, spots, Vector2(x + _roll(number * 13) * 5.0, z + _roll(number * 17) * 5.0), 0.9 + _roll(number * 41) * 1.1, number)
	var shade: Array[Transform3D] = []
	for kind: String in PLANTS: _batch(world, kind, spots[kind], shade)
	world._contact_batch(shade, "VergeContactShadows")


## One bed: mostly one flower, grass through it, clover round the rim.
static func _bed(world: Node3D, spots: Dictionary, middle: Vector2, radius: float, seed_value: int) -> void:
	var pick := _roll(seed_value * 43)
	var bloom := "daisies" if pick < 0.36 else ("lavender" if pick < 0.66 else "grass_tall")
	var count := roundi(5.0 + radius * radius * 6.0)
	for index in count:
		var share := (float(index) + 0.4) / float(count)
		var spot := middle + Vector2.from_angle(float(index) * 2.39996 + pick * TAU) * radius * sqrt(share) * Vector2(1.35, 0.8)
		spot += Vector2(_roll(seed_value + index * 47) - 0.5, _roll(seed_value + index * 53) - 0.5) * 0.35
		if not _free(world, spot): continue
		var draw := _roll(seed_value * 3 + index * 59)
		var kind := bloom if draw < 0.62 else "grass_tall"
		if share > 0.66 and draw > 0.3: kind = "clover"
		spots[kind].append(Vector3(spot.x, spot.y, 1.25 - 0.55 * share + 0.2 * (draw - 0.5)))


static func _batch(world: Node3D, kind: String, spots: Array, shade: Array[Transform3D]) -> void:
	if spots.is_empty(): return
	var picture: AtlasTexture = world.foliage_textures[kind]
	var wide := picture.region.size.x / picture.region.size.y
	# The world's own sprite material wants a sprite to read the picture from.
	var model := Sprite3D.new()
	model.texture = picture
	var material: ShaderMaterial = world._set_living_sprite_material(model, 0, 0.7, 0.72)
	model.free()
	for setting: Array in [["outline_soften", world.FOLIAGE_OUTLINE_SOFTEN_DEFAULT], ["ground_blend", world.FOLIAGE_GROUND_BLEND], ["saturation", world.FOLIAGE_SATURATION]]:
		material.set_shader_parameter(setting[0], setting[1])
	world.foliage_materials.append(material)
	var places: Array[Transform3D] = []
	var whites: Array[Color] = []
	for index in spots.size():
		var spot := Vector2(spots[index].x, spots[index].y)
		var tall: float = PLANTS[kind][0] * spots[index].z
		places.append(Transform3D(Basis().scaled(Vector3.ONE * tall), Vector3(spot.x, IslandLayout.LAWN_Y + tall * 0.46, spot.y)))
		whites.append(Color.WHITE)
		var foot: float = tall * wide * PLANTS[kind][1]
		shade.append(Transform3D(Basis().scaled(Vector3(foot, 1.0, foot * 0.4)), Vector3(spot.x, IslandLayout.LAWN_Y + 0.012, spot.y + tall * 0.2)))
	var batch: MultiMeshInstance3D = world._multi_mesh(_card(picture, wide), Vector3.ZERO, places, whites, material)
	batch.name = "Verge" + kind.to_pascal_case()
	batch.layers = world.SCENERY_RENDER_LAYER
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## One upright card a metre tall with the picture's part of the atlas on it.
static func _card(picture: AtlasTexture, wide: float) -> ArrayMesh:
	var sheet := picture.atlas.get_size()
	var area := Rect2(picture.region.position / sheet, picture.region.size / sheet)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		tool.set_normal(Vector3.BACK)
		tool.set_uv(area.position + area.size * corner)
		tool.add_vertex(Vector3((corner.x - 0.5) * wide, 0.5 - corner.y, 0))
	return tool.commit()
