extends RefCounted
## Where each arcade game of the circus, the toy town, the greenhouse, the hotel
## and the sky park takes place (ART-136): a painted view of that zone, so twelve
## games in a row do not share one wall. The view names itself by its script; a
## view without a row here keeps the backdrop it draws itself.
## Pictures: assets/minigames/backdrops/sets/, packed by tools/art/pack_sets.py.

const ART := "res://assets/minigames/backdrops/sets/%s.webp"
const PLACES := {
	"funhouse_booth": "circus-dressing", "fake_reflection": "circus-dressing", "mirror_beam": "circus-dressing", "hat_trick": "circus-dressing",
	"scenery_drop": "circus-loft", "tightrope": "circus-loft", "spot_dance": "circus-loft",
	"human_cannon": "circus-yard", "shadow_puppet": "circus-yard",
	"plate_catch": "circus-ring", "crowd_wave": "circus-ring", "ribbon_spin": "circus-ring",
	"windup_dash": "toy-street", "block_bridge": "toy-street", "track_switch": "toy-street", "box_kart": "toy-street",
	"cuckoo_cue": "toy-tower", "soldier_bonk": "toy-tower", "music_box": "toy-tower",
	"magnet_move": "toy-hall", "spring_frog": "toy-hall", "dice_tower": "toy-hall",
	"puppet_strings": "toy-shelves", "top_sumo": "toy-shelves",
	"dew_bridge": "garden-glass", "vine_weave": "garden-glass", "leaf_blower": "garden-glass",
	"dandelion_post": "garden-pond", "bee_herd": "garden-pond",
	"root_water": "garden-cellar", "pollen_print": "garden-shed",
	"page_corridor": "hotel-corridor", "slipper_seek": "hotel-corridor", "echo_key": "hotel-corridor",
	"ghost_window": "hotel-lobby", "lift_brake": "hotel-lobby", "teacup_waltz": "hotel-lobby",
	"dream_bubble": "hotel-dorm", "quiet_steps": "hotel-dorm", "sheep_count": "hotel-dorm", "pillow_toss": "hotel-dorm",
	"lost_drawers": "hotel-laundry", "sheet_slide": "hotel-laundry",
	"cloud_hop": "sky-dusk", "kite_wind": "sky-dusk", "star_net": "sky-dusk", "soft_landing": "sky-dusk",
	"pump_launch": "sky-dock", "shuttle_updraft": "sky-dock", "cloud_shutter": "sky-dock", "wheel_boarding": "sky-dock",
	"paper_wing": "sky-isles", "rope_bridge": "sky-isles", "wind_chimes": "sky-isles", "cloud_carpet": "sky-isles",
}
## What drifts in the air there: colour, how many, pixels a second across and up.
const AIR := {
	"circus": [Color(0.93, 0.95, 1.0, 0.3), 22, 5.0, -3.0],
	"toy": [Color(1.0, 0.8, 0.45, 0.34), 20, 4.0, 9.0],
	"garden": [Color(0.5, 1.0, 0.8, 0.5), 24, 6.0, 5.0],
	"hotel": [Color(0.8, 1.0, 0.95, 0.24), 18, 3.0, -4.0],
	"sky": [Color(1.0, 0.92, 0.8, 0.3), 16, 26.0, 2.0],
}

## A drawn picture must outlive the frame that shows it: the canvas keeps no hold.
static var _held: Dictionary = {}


## Under the open sky or behind big windows: bright paint and pale boards. The
## hotel keeps its gloom.
static func sunny(view: CanvasItem) -> bool:
	var place := place_of(view)
	return not place.is_empty() and not place.begins_with("hotel")


## The painted place of this view, or null.
static func of(view: CanvasItem) -> Texture2D:
	var place := place_of(view)
	if place.is_empty(): return null
	if _held.has(place): return _held[place]
	var path := ART % place
	if not ResourceLoader.exists(path):
		push_warning("Stage sets: %s is missing; the game draws its own backdrop." % path)
		return null
	_held[place] = load(path)
	return _held[place]


static func place_of(view: CanvasItem) -> String:
	var script := view.get_script() as Script
	return "" if script == null else str(PLACES.get(script.resource_path.get_file().trim_suffix("_view.gd"), ""))


## Lays the place down with specks turning in its light; false when it has none.
static func draw(view: CanvasItem, now: float, reduced_motion: bool) -> bool:
	var picture := of(view)
	if picture == null: return false
	view.draw_texture_rect(picture, Rect2(0, 0, 1280, 720), false)
	air(view, now, reduced_motion)
	return true


static func air(view: CanvasItem, now: float, reduced_motion: bool) -> void:
	var row: Array = AIR.get(place_of(view).get_slice("-", 0), [])
	if row.is_empty(): return
	var time := 0.0 if reduced_motion else now
	for speck in int(row[1]):
		var seed_x := fposmod(speck * 211.7, 1320.0)
		var seed_y := fposmod(speck * 97.3, 520.0)
		var pace := 0.6 + 0.8 * fposmod(speck * 0.37, 1.0)
		var at := Vector2(fposmod(seed_x + time * float(row[2]) * pace, 1320.0) - 20.0, 110.0 + fposmod(seed_y - time * float(row[3]) * pace, 520.0))
		at.x += 10.0 * sin(time * 0.7 * pace + speck)
		var shine := 0.55 + 0.45 * sin(time * 1.3 * pace + speck * 2.1)
		var side := 2.0 if speck % 3 else 4.0
		view.draw_rect(Rect2(at.snapped(Vector2(2, 2)), Vector2(side, side)), Color(row[0], (row[0] as Color).a * shine))
