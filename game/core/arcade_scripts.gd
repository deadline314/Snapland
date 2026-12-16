extends RefCounted
## Both previews and playable rounds use the same lazily loaded script. Keep
## only class definitions, never driver instances, views, scores or audio.
static var _scripts: Dictionary = {}


static func resolve(mode: String) -> Script:
	if mode.is_empty() or not mode.is_valid_identifier(): return null
	if _scripts.has(mode): return _scripts[mode]
	var path := "res://game/minigames/arcade/%s_driver.gd" % mode
	if not ResourceLoader.exists(path): return null
	var script := load(path) as Script
	if script == null or not script.can_instantiate(): return null
	_scripts[mode] = script
	return script
