extends RefCounted
## The coastal loop: its six stops, rock outcrops and offshore islets. What stands at
## a stop is coastal_landmarks.gd; the trail itself is an IslandLayout path.

const IslandLayout = preload("res://game/world/island_layout.gd")
const SceneryKit = preload("res://game/world/scenery_kit.gd")
const ColdKit = preload("res://game/world/cold_kit.gd")
const Landmarks = preload("res://game/world/coastal_landmarks.gd")
## Six landmarks on the coastal loop. Where each plaque and landmark stands is
## IslandLayout.COAST_STOPS; this table holds what the visitor reads.
const STOPS := [
	{"id":"sail-loft", "name":"風帆修繕所", "text":"這裡有四十一張帆，一次都沒有出過海。老鍾還在補。"},
	{"id":"storm-bell", "name":"聽潮鐘亭", "text":"起霧的時候要敲三下。牌子下面有人刻了字：已經沒有船了。"},
	{"id":"lighthouse", "name":"回聲燈塔", "text":"牆上有三條水線。最高的那條寫著 23:58，沒有寫年份。"},
	{"id":"star-court", "name":"北岸觀星庭", "text":"銅環是指北邊的。指針被人撬走，拿去抵了兩百塊。"},
	{"id":"glass-garden", "name":"海玻璃溫室", "text":"這間是違建，已經被罰三次。罰單都拿來糊窗戶的縫。"},
	{"id":"tide-wheel", "name":"潮汐水車", "text":"全島有三成的電靠它發，它自己那盞燈卻沒有接電。沿著石頭路走可以回碼頭。"},
]
## Offshore rocks that give the open sea a horizon: x, z.
const ISLETS := [Vector2(-74,-216), Vector2(-38,-176), Vector2(-14,-240), Vector2(40,-240), Vector2(98,-234), Vector2(128,-160), Vector2(-100,-98)]
const HEAP_VARIANTS := 2
## The heaps are costly to generate; every Welcome world shares them.
static var _heaps: Array[ArrayMesh] = []

## The stop behind an interaction id, with its plaque "position" filled in.
static func description(id: String) -> Dictionary:
	return stop(id.trim_prefix("coast:")) if id.begins_with("coast:") else {}

static func stop(id: String) -> Dictionary:
	for record: Dictionary in STOPS:
		if id == str(record.id):
			var placed := record.duplicate()
			placed["position"] = IslandLayout.COAST_STOPS[id].position
			return placed
	return {}

## Where a stop's landmark stands: beside its plaque, clear of the trail.
static func landmark(id: String) -> Vector3:
	return IslandLayout.stop_landmark(id)

static func build(world: Node3D) -> void:
	_build_rocks(world)
	for record: Dictionary in STOPS:
		var id := str(record.id)
		var p: Vector3 = stop(id).position
		Landmarks.build(world, id, p, landmark(id))
		world._point("coast:" + id, str(record.name), p)
		world._local_label(str(record.name), p + Vector3(0, 1.2, -1.9), 20)

static func _build_rocks(world: Node3D) -> void:
	# Outcrops of weathered boulders interrupt long views without sealing a path. A
	# few shared heaps, turned per site, stand in for unique meshes; every second
	# one has a bush at its foot.
	while _heaps.size() < HEAP_VARIANTS: _heaps.append(_heap_mesh(_heaps.size()))
	var concrete := ColdKit.new(SceneryKit.new(world)).material("concrete")
	for index in IslandLayout.RIDGES.size():
		var site: Vector2 = IslandLayout.RIDGES[index]
		world.occlusion_controller.begin_building()
		var heap: MeshInstance3D = world._mesh(_heaps[index % HEAP_VARIANTS],Vector3(site.x,0,site.y),concrete)
		heap.rotation.y = float(index)*0.9
		heap.name = "CoastalRidge%02d" % index
		heap.create_convex_collision()
		world.occlusion_controller.finish_building(heap.get_child(0) as StaticBody3D)
		var turn := Basis(Vector3.UP, heap.rotation.y)
		if index % 2 == 0 and world._foliage_has("shrub"): world._foliage_sprite("shrub", Vector3(site.x, IslandLayout.LAWN_Y, site.y) + turn * Vector3(-2.9, 0, 2.3), 1.25)
	# Far islets create a horizon beyond the playable shoreline.
	for index in ISLETS.size():
		var p := Vector3(ISLETS[index].x, -0.3, ISLETS[index].y)
		var profile: Array[Vector2] = [Vector2(0,0),Vector2(5.0,0),Vector2(4.0,1.4),Vector2(1.8,3.6),Vector2(0,3.9)]
		world._mesh(_profile_mesh(profile,7,index+31),p,world._finish(Color("#5d6a6c"), Vector3(9, 4, 9)))

## Boulders in three layers, each bedded on the ones below, moss on the upper ones,
## and a few small ones that rolled off.
static func _heap_mesh(variant: int) -> ArrayMesh:
	var sculpt := SceneryKit.Sculpt.new()
	for layer: Array in [[7, 2.2, 0.35, 1.35], [4, 1.15, 1.35, 1.2], [1 + variant, 0.3, 2.3, 1.05], [3, 3.0, 0.12, 0.5]]:
		var count: int = layer[0]
		for index in count:
			var seed_value := fposmod(sin(float(index * 17 + count * 31 + variant * 57)) * 43758.5453, 1.0)
			var around := TAU * (float(index) + seed_value * 0.35) / float(count)
			var center := Vector3(cos(around) * float(layer[1]), float(layer[2]) + (seed_value - 0.5) * 0.3, sin(around) * float(layer[1]) * 1.25)
			var stone := Color("#aca08c").lerp(Color("#8d867b"), seed_value)
			var moss := Color("#6d8a4e").lerp(Color("#7f9657"), seed_value)
			_boulder(sculpt, center, float(layer[3]) * (0.86 + seed_value * 0.3), stone, moss if float(layer[2]) > 1.0 else stone, index * 7 + count + variant * 13)
	return sculpt.mesh()


## One uneven stone: a ball whose rings bulge and flatten by turns, flat-topped.
static func _boulder(sculpt: SceneryKit.Sculpt, center: Vector3, radius: float, stone: Color, top: Color, salt: int) -> void:
	const SIDES := 9
	const RINGS := 5
	var at := func(ring: int, side: int) -> Vector3:
		var latitude := lerpf(-PI * 0.5, PI * 0.5, float(ring) / RINGS)
		var angle := TAU * float(side % SIDES) / SIDES
		var bulge := 1.0
		if ring > 0 and ring < RINGS: bulge += sin(float(side % SIDES) * 2.3 + float(ring) * 1.9 + float(salt)) * 0.13
		return center + Vector3(cos(angle) * cos(latitude), minf(sin(latitude), 0.86) * 0.74, sin(angle) * cos(latitude) * 0.9) * radius * bulge
	for ring in RINGS:
		var tone := top if ring == RINGS - 1 else stone.darkened(0.16 if ring == 0 else 0.0)
		for side in SIDES:
			if ring == RINGS - 1: sculpt.tri(at.call(ring, side + 1), at.call(ring + 1, side + 1), at.call(ring, side), tone)
			elif ring == 0: sculpt.tri(at.call(ring, side + 1), at.call(ring + 1, side + 1), at.call(ring + 1, side), tone)
			else: sculpt.quad(at.call(ring, side + 1), at.call(ring + 1, side + 1), at.call(ring + 1, side), at.call(ring, side), tone)

## A faceted cone of rock with a slightly uneven outline, for the far islets.
static func _profile_mesh(profile: Array[Vector2], sides: int, seed_value: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(profile.size()-1):
		for side in sides:
			var points: Array[Vector3] = []
			for pair in [Vector2i(row,side),Vector2i(row,side+1),Vector2i(row+1,side),Vector2i(row+1,side+1)]:
				var angle := TAU*float(pair.y)/float(sides)
				var reach := profile[pair.x].x*(1.0 + sin(float(pair.y%sides)*2.7+float(seed_value))*0.055)
				points.append(Vector3(cos(angle)*reach,profile[pair.x].y,sin(angle)*reach))
			for vertex: int in [0,1,2,1,3,2]: tool.add_vertex(points[vertex])
	tool.generate_normals()
	return tool.commit()
