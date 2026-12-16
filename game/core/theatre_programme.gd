extends RefCounted
## The premiere has its own album. A retake fills its slot like the original.
## Never use these keys to qualify a player for the park's 180-card gate.
const ACTS := 8
const REGION := "theatre"
const HINT := "每幕一張，銅牌或補拍皆可收錄。"
const ENCORE_HINT := "無輔助拿金牌，或完成小惡魔補拍。"


static func count(photos: Dictionary, devil := false) -> int:
	var prefix := "photo-theatre-devil-" if devil else "photo-theatre-game-"
	var amount := 0
	for i in range(1, ACTS + 1):
		if photos.has(prefix + str(i)):
			amount += 1
	return amount


static func number(photos: Dictionary, devil := false) -> String:
	return "%d / %d" % [count(photos, devil), ACTS]
