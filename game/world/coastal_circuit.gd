extends RefCounted
## The coastal loop: its six stops, rock ridges and offshore islets. What stands at
## a stop is coastal_landmarks.gd; the trail itself is an IslandLayout path.

const IslandLayout = preload("res://game/world/island_layout.gd")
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
const RIDGE_VARIANTS := 2
## The faceted meshes are costly to generate; every Welcome world shares them.
static var _ridge_shapes: Array[ArrayMesh] = []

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
	# Separate ridges interrupt long views across the lawns without sealing a path.
	# A few shared shapes, turned and stretched per site, stand in for unique meshes.
	for variant in RIDGE_VARIANTS:
		var height := 3.2 + float(variant) * 1.5
		if _ridge_shapes.size() > variant: continue
		var profile: Array[Vector2] = [Vector2(0,0),Vector2(3.1,0),Vector2(3.4,0.35),Vector2(2.8,height*0.45),Vector2(3.1,height*0.57),Vector2(1.7,height),Vector2(0,height+0.12)]
		_ridge_shapes.append(_profile_mesh(profile,9,variant,true,height))
	var shapes := _ridge_shapes
	for index in IslandLayout.RIDGES.size():
		var site: Vector2 = IslandLayout.RIDGES[index]
		var p := Vector3(site.x,0,site.y)
		var variant := index % RIDGE_VARIANTS
		world.occlusion_controller.begin_building()
		var rock: MeshInstance3D = world._mesh(shapes[variant],p,world._vertex_color_material("coastal-mineral"))
		rock.scale = Vector3(1.0,1.0,1.2+fposmod(float(index)*0.33,0.6))
		rock.rotation.y = float(index)*0.9
		rock.name = "CoastalRidge%02d" % index
		rock.create_convex_collision()
		world.occlusion_controller.finish_building(rock.get_child(0) as StaticBody3D)
	# Far islets create a horizon beyond the playable shoreline.
	for index in ISLETS.size():
		var p := Vector3(ISLETS[index].x, -0.3, ISLETS[index].y)
		var profile: Array[Vector2] = [Vector2(0,0),Vector2(5.0,0),Vector2(4.0,1.4),Vector2(1.8,3.6),Vector2(0,3.9)]
		world._mesh(_profile_mesh(profile,7,index+31),p,world._mat(Color("#6f8b83")))

## `mineral` lathes weathered stone: an uneven outline, a damp dark foot and
## lighter shoulders under a mossy top. A `cap_height` of zero or more adds a
## low grass cap at that height in the same mesh, so a ridge is one draw (ART-71).
static func _profile_mesh(profile: Array[Vector2], sides: int, seed_value := 0, mineral := false, cap_height := -1.0) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lathe_into(tool, profile, sides, seed_value, mineral)
	if cap_height >= 0.0:
		var cap: Array[Vector2] = [Vector2(0,cap_height),Vector2(1.95,cap_height),Vector2(1.7,cap_height+0.24),Vector2(0,cap_height+0.26)]
		_lathe_into(tool, cap, sides, seed_value + 5, false, Color("#4b5148"))
	tool.generate_normals()
	return tool.commit()

static func _lathe_into(tool: SurfaceTool, profile: Array[Vector2], sides: int, seed_value: int, mineral: bool, tint := Color.WHITE) -> void:
	var top := profile[profile.size()-1].y
	for row in range(profile.size()-1):
		for side in sides:
			var points: Array[Vector3] = []
			for pair in [Vector2i(row,side),Vector2i(row,side+1),Vector2i(row+1,side),Vector2i(row+1,side+1)]:
				var angle := TAU*float(pair.y)/float(sides)
				var shape := 1.0 + sin(float(pair.y%sides)*2.7+float(seed_value))*0.055
				if mineral and pair.x > 0 and pair.x < profile.size()-1:
					# Bulges and notches per ring, so the outline reads as rock, not a prism.
					shape += (fposmod(sin(float(pair.x*13+(pair.y%sides)*7+seed_value*3))*43758.5453,1.0)-0.5)*0.34
				points.append(Vector3(cos(angle)*profile[pair.x].x*shape,profile[pair.x].y,sin(angle)*profile[pair.x].x*shape))
			var divisions := 8 if mineral else 1
			for x in divisions:
				for y in divisions:
					var patch: Array[Vector3] = []
					for uv in [Vector2(x,y),Vector2(x+1,y),Vector2(x,y+1),Vector2(x+1,y+1)]:
						var across: float = float(uv.x)/float(divisions)
						patch.append(points[0].lerp(points[1],across).lerp(points[2].lerp(points[3],across),uv.y/float(divisions)))
					var center := (patch[0]+patch[3])*0.5
					var pigment := tint
					if mineral:
						var grain := sin(float(x*73+y*179+side*31+seed_value*17))*0.035
						var stratum := sin(center.y*8.5+sin(center.x*1.9)*0.6)*0.045
						var facet := (fposmod(sin(float(row*29+side*11+seed_value))*43758.5453,1.0)-0.5)*0.14
						var rise := clampf(center.y/maxf(top,0.01),0.0,1.0)
						pigment = Color("#4a5a4f").lerp(Color("#8a9580"),rise)*(0.9+grain+stratum+facet)
						if rise > 0.82: pigment = pigment.lerp(Color("#565c4d"),(rise-0.82)*3.0)
					for triangle in [Vector3i(0,1,2),Vector3i(1,3,2)]:
						for vertex in [triangle.x,triangle.y,triangle.z]:
							# The vertex-colour materials read colours as linear.
							tool.set_color(pigment.srgb_to_linear())
							tool.set_uv(Vector2(atan2(patch[vertex].z,patch[vertex].x)/TAU,patch[vertex].y*0.35))
							tool.add_vertex(patch[vertex])
