class_name CombatAudio
extends Node
## Pooled, voice-limited player for melee, camera, machine and terminal sounds.
##
##   var sounds := CombatAudio.of(self)              # the director's shared instance
##   sounds.warm()                                   # optional, off-thread, before a fight
##   sounds.play(&"hit_heavy", enemy.global_position, 0.8)
##   sounds.play(&"swing_light", -0.3)               # or a plain pan, -1 left to 1 right
##   sounds.set_loop(&"charge_loop", charge)         # 0 stops it
##
## Nothing is loaded until it is asked for, no node is created after _ready, and
## a full pool gives its quietest-ranked, oldest voice to a more important sound.
signal duck_requested(floor_gain: float, hold: float, release: float)

const Bank = preload("res://game/audio/sound_bank.gd")
const GROUP := &"combat_audio"
const VOICES := 12
const TERMINAL_VOICES := 2
const PAN_STEPS := 5
const PAN_WIDTH := 0.62
## Intensity 0 is still audible: a grazing hit, not silence.
const SOFTEST_DB := -9.0

class Voice:
	var player: AudioStreamPlayer
	var id: StringName
	var rank := 0
	var started := 0

## The camera that turns world positions into left and right. Combat stages inside
## a SubViewport should set theirs; otherwise the viewport's current camera is used.
var listener: Camera3D
var _voices: Array[Voice] = []
var _terminal: Array[Voice] = []
var _loops: Dictionary = {}
var _streams: Dictionary = {}
var _pending: Dictionary = {}
var _last_take: Dictionary = {}
var _last_msec: Dictionary = {}
var _gain_db := 0.0
var _paused := false
var _order := 0
var _random := RandomNumberGenerator.new()


## The instance owned by the audio director, or null in a bare test scene.
static func of(node: Node) -> CombatAudio:
	if node == null or not node.is_inside_tree(): return null
	return node.get_tree().get_first_node_in_group(GROUP) as CombatAudio


func _ready() -> void:
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_pan_buses()
	if _voices.is_empty():
		for index in VOICES: _voices.append(_voice("Voice%d" % index))
		for index in TERMINAL_VOICES: _terminal.append(_voice("Terminal%d" % index))


func _exit_tree() -> void:
	stop_all()


## Returns false when the sound was dropped (muted, repeated too fast, or outranked).
func play(id: StringName, where: Variant = 0.0, intensity := 1.0) -> bool:
	var rule := Bank.rule(id)
	if rule.is_empty() or Bank.LOOPS.has(id):
		push_warning("Unknown one-shot sound: %s" % id)
		return false
	var terminal := Bank.TERMINAL.has(id)
	if _gain_db == -INF or (_paused and not terminal) or _voices.is_empty(): return false
	var now := Time.get_ticks_msec()
	if now - int(_last_msec.get(id, -100000)) < int(rule.gate): return false
	var voice := _claim(_terminal if terminal else _voices, id, rule)
	if voice == null: return false
	var stream := _take(id, int(rule.takes))
	if stream == null: return false
	_last_msec[id] = now
	_order += 1
	voice.id = id
	voice.rank = int(rule.rank)
	voice.started = _order
	var strength := clampf(intensity, 0.0, 1.5)
	var bend := float(rule.bend)
	var player := voice.player
	player.stream = stream
	player.bus = bus_for(_pan_of(where))
	# Harder hits are louder and a little lower; the jitter keeps equal hits from phasing.
	player.volume_db = _gain_db + lerpf(SOFTEST_DB, 0.0, strength) * (1.0 if strength <= 1.0 else 0.4) + _random.randf_range(-0.8, 0.4)
	player.pitch_scale = pow(2.0, (_random.randf_range(-bend, bend) + (1.0 - strength) * bend) / 12.0)
	player.stream_paused = false
	player.play()
	if rule.has("duck"):
		var duck: Array = rule.duck
		duck_requested.emit(float(duck[0]), float(duck[1]), float(duck[2]))
	return true


## Holds a looped sound at `level` 0..1; pitch climbs with it. Zero releases the voice.
func set_loop(id: StringName, level: float, where: Variant = 0.0) -> void:
	if not Bank.LOOPS.has(id):
		push_warning("Unknown looped sound: %s" % id)
		return
	var player: AudioStreamPlayer = _loops.get(id)
	if level <= 0.0 or _gain_db == -INF:
		if player != null: player.stop()
		return
	if player == null:
		var stream := _take(id, 1)
		if stream == null: return
		stream.loop_begin = 0
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		player = AudioStreamPlayer.new()
		player.name = str(id).to_pascal_case()
		player.stream = stream
		add_child(player)
		_loops[id] = player
	level = minf(level, 1.0)
	player.bus = bus_for(_pan_of(where))
	player.set_meta(&"level", level)
	player.volume_db = _gain_db + linear_to_db(lerpf(0.35, 1.0, level))
	player.pitch_scale = lerpf(0.8, 1.5, level)
	if not player.playing:
		player.play()
		player.stream_paused = _paused


## Loads the whole fight set off-thread so the first hit of a fight cannot hitch.
func warm(ids: Array = Bank.COMBAT.keys() + Bank.LOOPS.keys()) -> void:
	for path: String in Bank.paths(ids):
		if not _streams.has(path) and not _pending.has(path) and ResourceLoader.exists(path):
			if ResourceLoader.load_threaded_request(path) == OK: _pending[path] = true


func set_gain(db: float) -> void:
	_gain_db = db
	if db == -INF:
		stop_all()
		return
	for player: AudioStreamPlayer in _loops.values():
		player.volume_db = db + linear_to_db(lerpf(0.35, 1.0, float(player.get_meta(&"level", 1.0))))


func set_paused(paused: bool) -> void:
	_paused = paused
	for voice in _voices: voice.player.stream_paused = paused
	for player: AudioStreamPlayer in _loops.values(): player.stream_paused = paused


func stop_all() -> void:
	for voice: Voice in _voices + _terminal:
		voice.player.stop()
		voice.player.stream = null
	for player: AudioStreamPlayer in _loops.values(): player.stop()


## Stops everything and lets go of the samples.
func shutdown() -> void:
	stop_all()
	for path: String in _pending: ResourceLoader.load_threaded_get(path)
	for player: AudioStreamPlayer in _loops.values():
		player.stream = null
		player.queue_free()
	_loops.clear()
	_pending.clear()
	_streams.clear()
	_last_msec.clear()
	_last_take.clear()
	_paused = false


func active_voices() -> int:
	var count := 0
	for voice: Voice in _voices + _terminal: count += int(voice.player.playing)
	return count


func _voice(label: String) -> Voice:
	var voice := Voice.new()
	voice.player = AudioStreamPlayer.new()
	voice.player.name = label
	add_child(voice.player)
	return voice


## Same-id copies recycle their own oldest voice first, so a flurry of light hits
## can never push out the telegraph the player is listening for.
func _claim(pool: Array[Voice], id: StringName, rule: Dictionary) -> Voice:
	var idle: Voice
	var weakest: Voice
	var twin: Voice
	var twins := 0
	for voice in pool:
		if not voice.player.playing:
			if idle == null: idle = voice
			continue
		if voice.id == id:
			twins += 1
			if twin == null or voice.started < twin.started: twin = voice
		if weakest == null or voice.rank < weakest.rank or (voice.rank == weakest.rank and voice.started < weakest.started): weakest = voice
	if twins >= int(rule.twin): return twin
	if idle != null: return idle
	return weakest if weakest != null and weakest.rank <= int(rule.rank) else null


func _take(id: StringName, takes: int) -> AudioStreamWAV:
	var take := 0
	if takes > 1:
		# Drawing from the other takes and skipping past the last one rules out repeats.
		take = _random.randi_range(0, takes - 2)
		if take >= int(_last_take.get(id, takes)): take += 1
	_last_take[id] = take
	return _stream(Bank.path(id, take))


func _stream(path: String) -> AudioStreamWAV:
	if _streams.has(path): return _streams[path]
	var stream: AudioStreamWAV
	if _pending.erase(path): stream = ResourceLoader.load_threaded_get(path) as AudioStreamWAV
	elif ResourceLoader.exists(path): stream = load(path) as AudioStreamWAV
	if stream == null: push_warning("Unable to load sound effect at %s" % path)
	_streams[path] = stream
	return stream


func _pan_of(where: Variant) -> float:
	if where is float or where is int: return clampf(float(where), -1.0, 1.0)
	if not where is Vector3: return 0.0
	var camera := listener
	if not is_instance_valid(camera) and is_inside_tree(): camera = get_viewport().get_camera_3d()
	if not is_instance_valid(camera) or not camera.is_inside_tree(): return 0.0
	var seen: Vector3 = camera.global_transform.affine_inverse() * (where as Vector3)
	var size := camera.get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(size.y, 1.0)
	var half := camera.size * 0.5 * aspect if camera.projection == Camera3D.PROJECTION_ORTHOGONAL else maxf(-seen.z, 0.5) * tan(deg_to_rad(camera.fov) * 0.5) * aspect
	return clampf(seen.x / maxf(half, 0.01), -1.0, 1.0)


## Mixer bus for a position from -1 (left) to 1 (right). Buses exist once a CombatAudio is ready.
static func bus_for(pan: float) -> StringName:
	return StringName("SfxPan%d" % roundi((pan * 0.5 + 0.5) * (PAN_STEPS - 1)))


## Five fixed panner buses instead of a panner per voice: plain players have no pan
## property, and 2D players would depend on whichever viewport is listening.
static func _ensure_pan_buses() -> void:
	for step in PAN_STEPS:
		var label := "SfxPan%d" % step
		if AudioServer.get_bus_index(label) >= 0: continue
		var index := AudioServer.bus_count
		AudioServer.add_bus(index)
		AudioServer.set_bus_name(index, label)
		AudioServer.set_bus_send(index, &"Master")
		if step * 2 != PAN_STEPS - 1:
			var panner := AudioEffectPanner.new()
			panner.pan = (float(step) / (PAN_STEPS - 1) * 2.0 - 1.0) * PAN_WIDTH
			AudioServer.add_bus_effect(index, panner)
