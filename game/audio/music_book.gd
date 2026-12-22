extends RefCounted
## Which recordings make up each cue. A cue may be several stems on one clock; its dial
## (wear of the ground, heat of a fight) decides how much of each stem is heard.
const ROOT := "res://assets/audio/music/"
const FADE_SECONDS := 0.85
## Below this a stem is out of the mix.
const SILENT_DB := -80.0
## stems: file, then the stretch of the dial where it arrives ("in") or leaves ("out").
## rise and fall: how fast the dial may move, in units per second.
const CUES := {
	"menu": {"stems": [{"file": "menu"}]},
	"welcome": {"stems": [{"file": "welcome_clean", "out": [0.15, 0.85]}, {"file": "welcome_worn", "in": [0.0, 0.7]}], "rise": 0.7, "fall": 0.7},
	"harbor": {"stems": [{"file": "harbor"}]},
	"candy": {"stems": [{"file": "candy"}]},
	"nightmarket": {"stems": [{"file": "nightmarket"}]},
	"circus": {"stems": [{"file": "circus"}]},
	"toy": {"stems": [{"file": "toy"}]},
	"garden": {"stems": [{"file": "garden"}]},
	"hotel": {"stems": [{"file": "hotel"}]},
	"sky": {"stems": [{"file": "sky"}]},
	"cinema": {"stems": [{"file": "cinema"}]},
	"theatre": {"stems": [{"file": "theatre"}]},
	"combat": {"stems": [{"file": "combat_pulse"}, {"file": "combat_drive", "in": [0.0, 1.0]}, {"file": "combat_edge", "in": [1.0, 2.0]}], "rise": 2.5, "fall": 0.45, "fade": 0.35},
	"boss": {"stems": [{"file": "boss_base"}, {"file": "boss_rage", "in": [1.0, 2.0]}], "rise": 2.5, "fall": 0.45, "fade": 0.35},
	## Rounds in the first district that have no bed of their own.
	"shift": {"stems": [{"file": "games/shift"}]},
}
## Highest game number of each district, in order. A round without its own bed keeps the
## music of the place it stands in.
const LAST_GAME := {"harbor": 24, "candy": 36, "nightmarket": 48, "circus": 60, "toy": 72, "garden": 84, "hotel": 96, "sky": 108, "cinema": 120, "theatre": 128}


static func round_cue(game_id: String) -> String:
	var number := game_id.trim_prefix("game-").to_int()
	if number <= 12: return "shift"
	for place: String in LAST_GAME:
		if number <= int(LAST_GAME[place]): return place
	return "shift"


static func paths(cue: String) -> PackedStringArray:
	var found := PackedStringArray()
	for stem: Dictionary in CUES.get(cue, {}).get("stems", []): found.append(ROOT + str(stem.file) + ".ogg")
	return found


static func fade(cue: String) -> float:
	return float(CUES.get(cue, {}).get("fade", FADE_SECONDS))


## A plain loop for one stem, a synchronised stack for several. Null when a file is missing.
static func open(cue: String) -> AudioStream:
	var loops: Array[AudioStreamOggVorbis] = []
	for path in paths(cue):
		var loop := open_loop(path)
		if loop == null: return null
		loops.append(loop)
	if loops.is_empty(): return null
	if loops.size() == 1: return loops[0]
	var stack := AudioStreamSynchronized.new()
	stack.stream_count = loops.size()
	for index in loops.size(): stack.set_sync_stream(index, loops[index])
	return stack


static func open_loop(path: String) -> AudioStreamOggVorbis:
	if not ResourceLoader.exists(path):
		push_warning("Unable to load music stream at %s" % path)
		return null
	var loop := load(path) as AudioStreamOggVorbis
	if loop == null:
		push_warning("Music stream is not Ogg Vorbis at %s" % path)
		return null
	loop.loop = true
	return loop


static func stem_gain(stem: Dictionary, dial: float) -> float:
	if stem.has("in"): return sin(_along(stem["in"], dial) * PI * 0.5)
	if stem.has("out"): return cos(_along(stem["out"], dial) * PI * 0.5)
	return 1.0


static func _along(stretch: Array, dial: float) -> float:
	return clampf(inverse_lerp(float(stretch[0]), float(stretch[1]), dial), 0.0, 1.0)
