extends "res://game/rides/rigs/coaster.gd"
## The studio's tram: a slow train through four painted sets. The last flat is
## the plaza, and it was painted before the plaza looked like that.
var sets: Texture2D


func _shape() -> void:
	super._shape()
	seconds = maxf(seconds, 18.0)
	if sets == null: return
	for index in (course.sets as Array).size():
		var row: Vector3 = course.sets[index]
		_flat(index, Vector3(row.x, 0, row.y), deg_to_rad(row.z))


## A canvas flat on a timber frame, with its own trough of lamps.
func _flat(index: int, at: Vector3, yaw: float) -> void:
	const SIZE := Vector2(4.6, 3.4)
	var stand := pivot("Set%d" % index, at + Vector3(0, float(course.get("floor", 0.0)), 0))
	stand.rotation.y = yaw
	var cell := Rect2((index % 2) * 0.5, (index / 2) * 0.5, 0.5, 0.5).grow(-0.004)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := [Vector3(-SIZE.x * 0.5, 0.35 + SIZE.y, 0), Vector3(SIZE.x * 0.5, 0.35 + SIZE.y, 0), Vector3(SIZE.x * 0.5, 0.35, 0), Vector3(-SIZE.x * 0.5, 0.35, 0)]
	var marks := [cell.position, Vector2(cell.end.x, cell.position.y), cell.end, Vector2(cell.position.x, cell.end.y)]
	for corner: int in [0, 1, 2, 0, 2, 3]:
		tool.set_normal(Vector3.BACK)
		tool.set_color(Color.WHITE)
		tool.set_uv(marks[corner])
		tool.add_vertex(ring[corner])
	var canvas := MeshInstance3D.new()
	canvas.name = "Canvas"
	canvas.mesh = tool.commit()
	canvas.material_override = board(sets)
	stand.add_child(canvas)
	var s := Kit.Sculpt.new()
	var wood := Color("#7d6246")
	for x: float in [-SIZE.x * 0.5, 0.0, SIZE.x * 0.5]:
		s.box(Vector3(x, SIZE.y * 0.5 + 0.2, -0.09), Vector3(0.1, SIZE.y + 0.5, 0.1), wood)
		strut(s, Vector3(x, SIZE.y * 0.7, -0.12), Vector3(x, 0.05, -1.1), 0.08, wood.darkened(0.15))
	for y: float in [0.35, 0.35 + SIZE.y]: s.box(Vector3(0, y, -0.07), Vector3(SIZE.x + 0.14, 0.12, 0.12), wood.lightened(0.05))
	s.box(Vector3(0, 0.14, 0.55), Vector3(SIZE.x * 0.9, 0.2, 0.26), DARK)
	part("Frame", s, body(0.7, 0.0, 0.5, "planks"), stand)
	bulb_line(stand, Vector3(-SIZE.x * 0.42, 0.3, 0.56), Vector3(SIZE.x * 0.42, 0.3, 0.56), 7, glow, 0.36)
	bulb_line(stand, Vector3(-SIZE.x * 0.5, 0.45 + SIZE.y, 0.05), Vector3(SIZE.x * 0.5, 0.45 + SIZE.y, 0.05), 11, WARM, 0.28)
