extends RefCounted
## Optional native review only. Save one MJPEG stream beside the raw Master
## recording, timestamped from the same mix clock, independent of render FPS.
const FPS := 6
const MAX_WIDTH := 800
const MAX_SECONDS := 240
var _viewport: Viewport
var _clock: AudioEffectCapture
var _master := -1
var _movie: FileAccess
var _last: PackedByteArray
var _frames := 0
var _start_sample := 0
var _rate := 0.0
var failed := false


func start(viewport: Viewport, path: String) -> bool:
	if _clock != null or not path.is_absolute_path() or FileAccess.file_exists(path): return false
	if DisplayServer.get_name() == "headless" or not is_instance_valid(viewport): return false
	_master = AudioServer.get_bus_index("Master")
	if _master < 0: return false
	_movie = FileAccess.open(path, FileAccess.WRITE)
	if _movie == null: return false
	_viewport = viewport
	_frames = 0
	failed = false
	_clock = AudioEffectCapture.new()
	_clock.buffer_length = 0.1
	_rate = AudioServer.get_mix_rate()
	AudioServer.add_bus_effect(_master, _clock)
	_start_sample = _sample()
	RenderingServer.frame_post_draw.connect(_frame)
	return true


func _sample() -> int:
	# The ring is a clock, not the audio source. AudioEffectRecord takes the
	# PCM independently, so include both accepted and dropped blocks here.
	return _clock.get_pushed_frames() + _clock.get_discarded_frames()


func seconds() -> float:
	return (_sample() - _start_sample) / _rate if _clock != null and _rate > 0 else 0.0


func _frame() -> void:
	if failed: return
	var due := floori(seconds() * FPS)
	if due < _frames: return
	if due >= MAX_SECONDS * FPS or not is_instance_valid(_viewport):
		failed = true
		return
	var photo := _viewport.get_texture().get_image()
	if photo == null or photo.is_empty():
		failed = true
		return
	if photo.get_width() > MAX_WIDTH:
		photo.resize(MAX_WIDTH, 2 * roundi(0.5 * MAX_WIDTH * photo.get_height() / photo.get_width()), Image.INTERPOLATE_BILINEAR)
	var encoded := photo.save_jpg_to_buffer(0.84)
	if encoded.is_empty():
		failed = true
		return
	# A synchronous scene load can occupy several picture intervals.
	if _last.is_empty(): _last = encoded
	while _frames < due:
		_movie.store_buffer(_last)
		_frames += 1
	_movie.store_buffer(encoded)
	_frames += 1
	_last = encoded
	if _movie.get_error() != OK: failed = true


func finish() -> int:
	if RenderingServer.frame_post_draw.is_connected(_frame): RenderingServer.frame_post_draw.disconnect(_frame)
	if _clock != null:
		for index in AudioServer.get_bus_effect_count(_master):
			if AudioServer.get_bus_effect(_master, index) == _clock:
				AudioServer.remove_bus_effect(_master, index)
				break
	if _movie != null:
		_movie.flush()
		if _movie.get_error() != OK: failed = true
		_movie.close()
	_movie = null
	_clock = null
	_last.clear()
	_viewport = null
	return 0 if failed else _frames
