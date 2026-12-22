extends RefCounted
## The camera's paper was cut from one night's duty log, so every main story
## sticker carries a torn page on its back. The pages are numbered in the order
## of that night, not in the order a player opens the districts, and only read
## as one account at the end (design/07-cold-park/script.md). Each greeting
## photo also catches a cape corner, a glove or a hat brim at its edge: the
## troupe leader, who has been walking around without a face of his own.

const Finale = preload("res://game/story/theatre_finale.gd")
const PAGES := {
	"photo-harbor-story-1": {"page": 6, "clue": "glove", "text": "00:41　碼頭來問，船可不可以開。\n總部說不准。\n我跟他說，等一下。"},
	"photo-candy-story-1": {"page": 7, "clue": "hat", "text": "01:15　糖廠送了三百份糖水上來。\n紙條上寫：先喝，喝完再決定。"},
	"photo-hotel-story-1": {"page": 8, "clue": "cape", "text": "01:50　旅館客滿，走廊也躺滿了人。\n907 讓給帶小孩的那一家。\n反正我也不會睡。"},
	"photo-sky-story-1": {"page": 9, "clue": "hat", "text": "02:34　摩天輪最高那節還有人在揮手。\n我把窗簾拉上了。"},
	"photo-cinema-story-1": {"page": 10, "clue": "glove", "text": "03:08　總部傳來一份名單，312 個人。\n附註：由值班員一人確認。"},
	"photo-welcome-story-1": {"page": 1, "clue": "cape", "text": "值班日誌\n22:40　末班船離港。島上 1,204 人。\n咖啡，三顆糖。"},
	"photo-nightmarket-story-1": {"page": 2, "clue": "glove", "text": "23:05　夜市跳電兩次。\n總部來電：照常營業，\n直播不能斷。"},
	"photo-circus-story-1": {"page": 3, "clue": "cape", "text": "23:31　觀眾困在鏡廊裡。\n團長說他留下來帶路。\n我准了。"},
	"photo-toy-story-1": {"page": 4, "clue": "hat", "text": "23:58　列車停在第四站，車上 47 人。\n站長問要不要開門。\n我說，等一下。"},
	"photo-garden-story-1": {"page": 5, "clue": "glove", "text": "00:20　溫室停機。\n空氣只剩 892 人份。\n我數了三次，還是 892。"},
}
const CLUES := ["cape", "glove", "hat"]

## `record` is the saved photo: the last page depends on what the player chose.
static func page(photo_id: String, record: Dictionary = {}) -> Dictionary:
	if photo_id == Finale.ID:
		var last := Finale.PAGE.duplicate()
		last.text = Finale.PAGE_BY_ANSWER.get(str(record.get("answer", "")), last.text)
		return last
	return (PAGES.get(photo_id, {}) as Dictionary).duplicate()

## The edge clue for a district's greeting photo ("" when it has none).
static func clue_for(photo_id: String) -> String:
	return str(PAGES.get(photo_id, {}).get("clue", ""))

static var _clue_textures: Dictionary = {}

## Small pixel art of the thing at the frame edge, drawn once per kind.
static func clue_texture(kind: String) -> Texture2D:
	if _clue_textures.has(kind): return _clue_textures[kind]
	var size := Vector2i(40, 56)
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var ink := Color("#2a1c33")
	var shape := func(x: int, y: int) -> int:
		# 0 empty, 1 main colour, 2 trim.
		var u := float(x) / size.x
		var v := float(y) / size.y
		match kind:
			"cape":
				# A velvet cape corner swinging in from the right with a gold hem.
				if u + v * 0.35 < 0.42 or v < 0.05: return 0
				return 2 if v > 0.88 or u + v * 0.35 < 0.5 else 1
			"glove":
				# A white glove with three fingers curled round the frame edge.
				var palm := Vector2(u - 0.62, v - 0.62).length() < 0.3
				var fingers := u > 0.28 and u < 0.86 and v > 0.12 and v < 0.48 and int(u * 10.0) % 2 == 1
				var cuff := v > 0.84 and u > 0.42
				return 2 if cuff else (1 if palm or fingers else 0)
			"hat":
				# The brim and crown of a two-way conductor's cap.
				var brim := v > 0.62 and v < 0.74 and u > 0.12
				var crown := v > 0.3 and v <= 0.62 and u > 0.3 and u < 0.94
				var band := v > 0.52 and v <= 0.62 and u > 0.3 and u < 0.94
				return 2 if band else (1 if brim or crown else 0)
		return 0
	# The cape and hat are the masked thief's own colours (thief_sprites.gd): a quiet match.
	var fill := {"cape": [Color("#9b3a58"), Color("#e3ae4a")], "glove": [Color("#f7f1e3"), Color("#c9584f")], "hat": [Color("#433c66"), Color("#e3ae4a")]}
	var tones: Array = fill.get(kind, [Color("#6b2a5e"), Color("#e0b04f")])
	for y in range(size.y):
		for x in range(size.x):
			var at: int = shape.call(x, y)
			if at == 0: continue
			var edge := false
			for offset: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx := x + offset.x
				var ny := y + offset.y
				if nx < 0 or ny < 0 or nx >= size.x or ny >= size.y or int(shape.call(nx, ny)) == 0:
					edge = true
			image.set_pixel(x, y, ink if edge else tones[at - 1])
	var texture := ImageTexture.create_from_image(image)
	_clue_textures[kind] = texture
	return texture
