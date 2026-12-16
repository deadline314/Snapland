extends RefCounted
## A validation pass visits source sheets in order. Reuse the current
## sheet between adjacent rows without evicting the player's live frames.
## The caller checks its own live cache first. No global cache or renderer link.
var _path := ""
var _sheet: Image


func find(path: String) -> Image:
	return _sheet if path == _path else null


func keep(path: String, sheet: Image) -> Image:
	_path = path
	_sheet = sheet
	return sheet


func release() -> void:
	_path = ""
	_sheet = null
