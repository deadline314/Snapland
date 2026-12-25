extends RefCounted
## Pictures from files, read a few at a time by other threads: whoever shows them
## says what comes next, asks for what is there, and says what is over. At most one
## picture a frame goes to the graphics card.
const AT_ONCE := 2
const LONGEST := 1600

var _jobs: Dictionary[String, Dictionary] = {}
var _done: Dictionary[String, Texture2D] = {}


## Only these files are kept and read, the first ones first.
func want(files: PackedStringArray) -> void:
	for file: String in _done.keys():
		if file not in files: _done.erase(file)
	for file in files:
		if _jobs.size() >= AT_ONCE: break
		if file.is_empty() or _done.has(file) or _jobs.has(file): continue
		var box := {"image": null}
		_jobs[file] = {"box": box, "task": WorkerThreadPool.add_task(_read.bind(file, box), false, "Reads a sticker")}
	for file: String in _jobs:
		if not WorkerThreadPool.is_task_completed(_jobs[file].task): continue
		WorkerThreadPool.wait_for_task_completion(_jobs[file].task)
		var image: Image = _jobs[file].box.image
		_jobs.erase(file)
		if file in files: _done[file] = ImageTexture.create_from_image(image) if image != null else null
		break


## Read already, though it may turn out to be unreadable.
func has(file: String) -> bool:
	return file.is_empty() or _done.has(file)


func picture(file: String) -> Texture2D:
	return _done.get(file)


func held() -> int:
	return _done.size() + _jobs.size()


func close() -> void:
	for file: String in _jobs: WorkerThreadPool.wait_for_task_completion(_jobs[file].task)
	_jobs.clear()
	_done.clear()


static func _read(file: String, box: Dictionary) -> void:
	var image := decode(file)
	if image == null: return
	image.generate_mipmaps()
	box.image = image


## The picture in a file, no bigger than LONGEST; null when it is none.
static func decode(file: String) -> Image:
	var bytes := FileAccess.get_file_as_bytes(file)
	if bytes.size() < 32: return null
	var image := Image.new()
	var error := ERR_FILE_UNRECOGNIZED
	if bytes.slice(0, 4).get_string_from_ascii() == "RIFF": error = image.load_webp_from_buffer(bytes)
	elif bytes[0] == 0x89 and bytes[1] == 0x50: error = image.load_png_from_buffer(bytes)
	elif bytes[0] == 0xff and bytes[1] == 0xd8: error = image.load_jpg_from_buffer(bytes)
	if error != OK or image.is_empty(): return null
	var longest := maxi(image.get_width(), image.get_height())
	if longest > LONGEST: image.resize(maxi(1, image.get_width() * LONGEST / longest), maxi(1, image.get_height() * LONGEST / longest), Image.INTERPOLATE_LANCZOS)
	return image
