extends RefCounted
## The coastal loop: its six stops, breaker heaps and offshore islets. What stands at
## a stop is coastal_landmarks.gd; the trail itself is an IslandLayout path.

const IslandLayout = preload("res://game/world/island_layout.gd")
const SceneryKit = preload("res://game/world/scenery_kit.gd")
const ColdKit = preload("res://game/world/cold_kit.gd")
const Landmarks = preload("res://game/world/coastal_landmarks.gd")
## Six landmarks on the coastal loop. Where each plaque and landmark stands is
## IslandLayout.COAST_STOPS; this table holds what the visitor reads.
const STOPS := [
	{"id":"sail-loft", "name":"風帆修繕所", "text":"帆布上每一道補線，都記著晚風號走過的海路。屋架朝海的一邊特意留空，讓剛上岸的帆慢慢吹乾。"},
	{"id":"storm-bell", "name":"聽潮鐘亭", "text":"舊鐘不報時，只在海霧來時替船指路。往北看，燈塔的銅頂正從岩脊後露出來。"},
	{"id":"lighthouse", "name":"回聲燈塔", "text":"燈塔的三道環廊分別記錄低潮、滿潮和最遠的一次浪。沿著石路繞過岩脊，還能從北岸看見園區的另一面。"},
	{"id":"star-court", "name":"北岸觀星庭", "text":"銅環把海風和星軌收在同一個圓裡。這裡遠離大道的熱鬧，坐下來時，只剩潮聲替旅程留白。"},
	{"id":"glass-garden", "name":"海玻璃溫室", "text":"被海水磨圓的玻璃，成了溫室一格格青綠的窗。花匠把耐鹽的植物留在外側，替裡面的小苗擋風。"},
	{"id":"tide-wheel", "name":"潮汐水車", "text":"水車把潮水帶進高處的木槽，再緩緩送回海裡。沿著岸邊的石路再走一段，就會回到碼頭；不必原路折返。"},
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
	# Heaps of cast wave breakers interrupt long views without sealing a path. They
	# were poured for a sea wall that was never finished. A few shared heaps, turned
	# per site, stand in for unique meshes.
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
	# Far islets create a horizon beyond the playable shoreline.
	for index in ISLETS.size():
		var p := Vector3(ISLETS[index].x, -0.3, ISLETS[index].y)
		var profile: Array[Vector2] = [Vector2(0,0),Vector2(5.0,0),Vector2(4.0,1.4),Vector2(1.8,3.6),Vector2(0,3.9)]
		world._mesh(_profile_mesh(profile,7,index+31),p,world._finish(Color("#5d6a6c"), Vector3(9, 4, 9)))

## Four-legged breakers in three layers, each resting on the ones below.
static func _heap_mesh(variant: int) -> ArrayMesh:
	var sculpt := SceneryKit.Sculpt.new()
	for layer: Array in [[7, 2.35, 0.75], [4, 1.35, 1.95], [1 + variant, 0.35, 3.1]]:
		var count: int = layer[0]
		for index in count:
			var seed_value := fposmod(sin(float(index * 17 + count * 31 + variant * 57)) * 43758.5453, 1.0)
			var around := TAU * (float(index) + seed_value * 0.35) / float(count)
			var center := Vector3(cos(around) * float(layer[1]), float(layer[2]) + (seed_value - 0.5) * 0.3, sin(around) * float(layer[1]) * 1.25)
			var lean := Basis.from_euler(Vector3(seed_value * 2.4, float(index) * 1.7 + variant, seed_value * 1.3))
			var shade := Color("#8d918d").darkened(seed_value * 0.28)
			for leg: Vector3 in [Vector3(0, 1, 0), Vector3(0.943, -0.333, 0), Vector3(-0.471, -0.333, 0.816), Vector3(-0.471, -0.333, -0.816)]:
				var way := lean * leg
				sculpt.tube(center + way * 0.48, 0.44, 0.29, 0.96, shade, 9, ColdKit._along(way))
	return sculpt.mesh()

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
