extends Control
## One context label, shared by all districts. The direction shown for a pinned
## card is projected through the actual camera, not an assumed world compass.
signal requested
const Paper = preload("res://game/ui/paper_ui.gd")
const Stops = preload("res://game/story/postcard_stops.gd")
const Routes = preload("res://game/core/region_routes.gd")
const ARROWS := ["→", "↘", "↓", "↙", "←", "↖", "↑", "↗"]
var action: Button
var tracker: Button
var active := {}
var pinned := {}
var _spot := {}
var _elapsed := 0.0
var _kept := false


func _ready() -> void:
	name = "PostcardGuide"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	action = Paper.button("", _open, self)
	action.name = "NearbyPostcard"
	action.hide()
	action.focus_mode = FOCUS_NONE
	tracker = Paper.button("", clear_pin, self)
	tracker.name = "PinnedPostcard"
	tracker.focus_mode = FOCUS_NONE
	tracker.tooltip_text = "取消指引"
	tracker.hide()
	resized.connect(_layout)


func _open() -> void:
	requested.emit()


func _layout() -> void:
	if not is_instance_valid(action):
		return
	var factor := Paper.physical_scale(self)
	var margin := 24.0 / factor
	var center := size.x * 0.5
	action.size = action.get_combined_minimum_size().max(Vector2(270, 44) / factor)
	action.position = Vector2(center - action.size.x * 0.5, size.y - 86 / factor - action.size.y).round()
	tracker.size = tracker.get_combined_minimum_size().max(Vector2(226, 44) / factor)
	tracker.position = Vector2(size.x - margin - tracker.size.x, 92 / factor).round()


static func nearby(world: Node3D, region: String) -> Dictionary:
	if world.nearest.is_empty() or world.is_riding():
		return {}
	if is_instance_valid(world.field_games) and world.field_games.is_busy():
		return {}
	var stop := Stops.at(str(world.nearest.id))
	return stop if stop.get("region", "") == region else {}


func pin(stop: Dictionary) -> void:
	pinned = stop
	_spot = {}
	_elapsed = 1


func clear_pin() -> void:
	pinned = {}
	_spot = {}
	tracker.hide()


func update_nearby(world: Node3D, region: String, delta: float) -> void:
	var stop := nearby(world, region)
	var kept := not stop.is_empty() and Progress.photos.has(stop.id)
	if active.get("id", "") != stop.get("id", "") or kept != _kept:
		active = stop
		_kept = kept
		action.visible = not active.is_empty()
		if action.visible:
			action.text = "R   %s · %s" % ["重拍" if kept else Stops.TYPES[stop.kind], stop.title]
			action.tooltip_text = "手把 X · 保留原照" if kept else "手把 X · 免費拍貼"
			_layout()
	if pinned.is_empty():
		return
	if active == pinned or (pinned.get("anchor", "") == world.nearest.get("id", "") and pinned.region == region):
		clear_pin()
		return
	_elapsed += delta
	if _elapsed < 0.14:
		return
	_elapsed = 0.0
	tracker.visible = true
	var label := "M   " + Routes.title(pinned.region)
	if region == pinned.region:
		if _spot.is_empty() or not is_instance_valid(_spot.get("marker")):
			_spot = world._point_by_id(pinned.anchor)
		if not _spot.is_empty():
			var camera: Camera3D = world.get_viewport().get_camera_3d()
			if camera != null:
				var gap := camera.unproject_position(_spot.position) - camera.unproject_position(world.player.global_position)
				var direction := "R" if active == pinned else str(ARROWS[posmod(roundi(gap.angle() * 4.0 / PI), 8)])
				label = direction + "   " + str(pinned.spot)
	else:
		_spot = {}
	if tracker.text != label:
		tracker.text = label
		_layout()
