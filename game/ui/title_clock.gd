extends RefCounted
## What the title looks like at the player's own time of day. Everything between
## two rows of SKY is blended, so the sky never jumps. The park starts at the same
## time of day; whoever picks another one inside keeps it until the title comes up again.

## Hours to show instead of the computer's clock; below 0 means the real one.
static var pretend := -1.0

const SKY := [
	{"at": 0.0, "top": Color("#0d1430"), "low": Color("#2c3563"), "glow": Color("#4a4a86"), "cloud": Color("#39427a"), "sea": Color("#0c2440"), "ambient": Color("#7a86c4"), "ambient_energy": 0.62, "key": Color("#a9bcff"), "key_energy": 0.42, "pitch": -38.0, "yaw": 28.0, "lamps": 1.0, "stars": 1.0},
	{"at": 4.2, "top": Color("#141c40"), "low": Color("#3f4478"), "glow": Color("#6a5a92"), "cloud": Color("#474f88"), "sea": Color("#10294a"), "ambient": Color("#7f89c2"), "ambient_energy": 0.6, "key": Color("#a9bcff"), "key_energy": 0.4, "pitch": -34.0, "yaw": 20.0, "lamps": 1.0, "stars": 0.9},
	{"at": 5.6, "top": Color("#5f7fb8"), "low": Color("#ffc6a0"), "glow": Color("#ffe3b0"), "cloud": Color("#ffb9a8"), "sea": Color("#3f7f97"), "ambient": Color("#d9b7bd"), "ambient_energy": 0.72, "key": Color("#ffd0a1"), "key_energy": 0.85, "pitch": -18.0, "yaw": 58.0, "lamps": 0.55, "stars": 0.15},
	{"at": 7.4, "top": Color("#69a9dc"), "low": Color("#ffe7c4"), "glow": Color("#fff3cf"), "cloud": Color("#fff4e6"), "sea": Color("#3f9dac"), "ambient": Color("#eadfce"), "ambient_energy": 0.8, "key": Color("#ffe6bd"), "key_energy": 1.1, "pitch": -32.0, "yaw": 48.0, "lamps": 0.12, "stars": 0.0},
	{"at": 10.0, "top": Color("#3f94dc"), "low": Color("#bfe6ee"), "glow": Color("#f4fbf2"), "cloud": Color("#ffffff"), "sea": Color("#2c96ab"), "ambient": Color("#e6e6da"), "ambient_energy": 0.82, "key": Color("#fff1cf"), "key_energy": 1.3, "pitch": -48.0, "yaw": 30.0, "lamps": 0.0, "stars": 0.0},
	{"at": 15.2, "top": Color("#4a97d8"), "low": Color("#d4e8dd"), "glow": Color("#fdf3d2"), "cloud": Color("#fffaf0"), "sea": Color("#2f93a6"), "ambient": Color("#ebe3d0"), "ambient_energy": 0.8, "key": Color("#ffeabf"), "key_energy": 1.25, "pitch": -40.0, "yaw": -30.0, "lamps": 0.0, "stars": 0.0},
	{"at": 17.0, "top": Color("#6a86c0"), "low": Color("#ffc487"), "glow": Color("#ffe39a"), "cloud": Color("#ffc4a0"), "sea": Color("#4a7f93"), "ambient": Color("#e3b9a0"), "ambient_energy": 0.72, "key": Color("#ffbf7d"), "key_energy": 1.05, "pitch": -20.0, "yaw": -52.0, "lamps": 0.35, "stars": 0.0},
	{"at": 18.3, "top": Color("#4a3f7c"), "low": Color("#ff8f6b"), "glow": Color("#ffc06a"), "cloud": Color("#e0708a"), "sea": Color("#40466f"), "ambient": Color("#c08a9f"), "ambient_energy": 0.66, "key": Color("#ff9d78"), "key_energy": 0.72, "pitch": -14.0, "yaw": -50.0, "lamps": 0.9, "stars": 0.2},
	{"at": 19.6, "top": Color("#151a42"), "low": Color("#5a3f78"), "glow": Color("#8a4f86"), "cloud": Color("#4f427e"), "sea": Color("#14264c"), "ambient": Color("#8480be"), "ambient_energy": 0.6, "key": Color("#b0b6ff"), "key_energy": 0.42, "pitch": -30.0, "yaw": 10.0, "lamps": 1.0, "stars": 0.8},
	{"at": 22.0, "top": Color("#0d1430"), "low": Color("#2c3563"), "glow": Color("#4a4a86"), "cloud": Color("#39427a"), "sea": Color("#0c2440"), "ambient": Color("#7a86c4"), "ambient_energy": 0.62, "key": Color("#a9bcff"), "key_energy": 0.42, "pitch": -38.0, "yaw": 28.0, "lamps": 1.0, "stars": 1.0},
]
## Where each part of the day begins, and what the title says then.
const PARTS := [
	[0.0, "night", "晚安"], [4.4, "dawn", "天快亮了"], [7.0, "noon", "早安"], [11.0, "noon", "午安"],
	[16.4, "dusk", "傍晚了"], [19.0, "night", "晚安"],
]
const SUN_UP := 5.2
const SUN_DOWN := 18.7


static func hour() -> float:
	if pretend >= 0.0: return fposmod(pretend, 24.0)
	var now := Time.get_time_dict_from_system()
	return float(now.hour) + float(now.minute) / 60.0 + float(now.second) / 3600.0


static func sky(at: float) -> Dictionary:
	var clock := fposmod(at, 24.0)
	var from: Dictionary = SKY[-1]
	var to: Dictionary = SKY[0]
	var span := 24.0 - float(from.at)
	for index in range(1, SKY.size()):
		if clock < float(SKY[index].at):
			from = SKY[index - 1]
			to = SKY[index]
			span = float(to.at) - float(from.at)
			break
	var share := smoothstep(0.0, 1.0, clampf((clock - float(from.at)) / span, 0.0, 1.0))
	var made := {}
	for key: String in from:
		if key != "at": made[key] = lerp(from[key], to[key], share)
	made["sun"] = sun(clock)
	return made


## x -1 (right, rising) .. 1 (left, setting), y height 0..1, z 1 for the sun and 0 for the moon.
static func sun(at: float) -> Vector3:
	var clock := fposmod(at, 24.0)
	var day := clock >= SUN_UP and clock < SUN_DOWN
	var share := (clock - SUN_UP) / (SUN_DOWN - SUN_UP) if day else fposmod(clock - SUN_DOWN, 24.0) / (24.0 - SUN_DOWN + SUN_UP)
	return Vector3(share * 2.0 - 1.0, sin(PI * share), 1.0 if day else 0.0)


static func _part(at: float) -> Array:
	var found: Array = PARTS[0]
	for row: Array in PARTS:
		if fposmod(at, 24.0) >= float(row[0]): found = row
	return found


## One of TimeOfDay's phases.
static func phase(at: float) -> String:
	return _part(at)[1]


static func greeting(at: float) -> String:
	return _part(at)[2]


## The orange date a camera burns into the corner of a picture.
static func stamp(at: float) -> String:
	var day := Time.get_date_dict_from_system()
	var minutes := int(fposmod(at, 24.0) * 60.0 + 0.001)
	return "%d.%02d.%02d  %02d:%02d" % [day.year, day.month, day.day, minutes / 60, minutes % 60]
