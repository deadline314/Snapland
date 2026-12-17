extends RefCounted
## Record a bounded, opt-in native review in an isolated output directory.
## The Master mix is the audio under examination. No microphone is opened.
const Reel := preload("res://game/review/mix_reel.gd")
var reel := Reel.new()
var events: Array[Dictionary] = []
var _master := -1
var _record: AudioEffectRecord
var _path := ""
var _viewport: Viewport


func start(viewport: Viewport, name: String) -> bool:
	if DisplayServer.get_name() == "headless": return true
	var dir := OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if _record != null or not dir.is_absolute_path() or not DirAccess.dir_exists_absolute(dir): return false
	_path = dir.path_join(name)
	if FileAccess.file_exists(_path + ".wav") or FileAccess.file_exists(_path + ".json"): return false
	_master = AudioServer.get_bus_index("Master")
	if _master < 0: return false
	_viewport = viewport
	_record = AudioEffectRecord.new()
	AudioServer.add_bus_effect(_master, _record)
	if not reel.start(viewport, _path + ".mjpg"):
		_detach()
		return false
	_record.set_recording_active(true)
	if not _record.is_recording_active():
		_detach()
		return false
	return true


func mark(event: String, screenshot := false) -> void:
	if _record == null: return
	events.append({"event":event, "seconds":reel.seconds()})
	if screenshot:
		var image := _viewport.get_texture().get_image()
		if image == null or image.save_png(_path + "-" + event + ".png") != OK:
			reel.failed = true


func finish() -> bool:
	if _record == null: return DisplayServer.get_name() == "headless"
	_record.set_recording_active(false)
	var wave := _record.get_recording()
	var frames := reel.finish()
	_detach()
	if wave == null or wave.data.is_empty() or frames == 0: return false
	var seconds := wave.get_length()
	print("Review Master ", snappedf(seconds, 0.001), "s, ", frames, " frames at ", Reel.FPS, " fps")
	if wave.save_to_wav(_path + ".wav") != OK: return false
	var log_file := FileAccess.open(_path + ".json", FileAccess.WRITE)
	if log_file == null: return false
	log_file.store_string(JSON.stringify({"driver": AudioServer.get_driver_name(), "output_bus_muted": AudioServer.is_bus_mute(_master), "events":events, "frames":frames,
			"fps":Reel.FPS, "duration":seconds, "mix_rate":AudioServer.get_mix_rate()}, "\t"))
	log_file.close()
	return absf(seconds - frames / float(Reel.FPS)) < 0.33


func _detach() -> void:
	reel.finish()
	if _record != null:
		_record.set_recording_active(false)
		for index in AudioServer.get_bus_effect_count(_master):
			if AudioServer.get_bus_effect(_master, index) == _record:
				AudioServer.remove_bus_effect(_master, index)
				break
	_record = null
	_viewport = null
