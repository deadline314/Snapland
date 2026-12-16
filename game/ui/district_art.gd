extends RefCounted
## Pack the ten districts in park order. A view owns its one sheet reference
## and releases it on exit. Cells are sampled in-place from the atlas.
const FLATS := "res://assets/minigames/backdrops/district-flats.webp"
const PARKS := ["迎賓", "碼頭", "糖果", "夜市", "馬戲", "玩具", "溫室", "旅館", "雲端", "影城"]


static func open(path: String) -> Texture2D:
	return (load(path) as Texture2D) if ResourceLoader.exists(path) else null


static func cell(sheet: Texture2D, index: int, inset := 0.0) -> Rect2:
	if sheet == null or index < 0 or index >= PARKS.size():
		return Rect2()
	var unit := sheet.get_size() / Vector2(5, 2)
	var offset := Vector2(index % 5, int(index / 5.0))
	return Rect2((offset * unit).round(), unit.floor()).grow(-inset)
