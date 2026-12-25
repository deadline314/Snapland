extends RefCounted
## Bounties on the wall of the staff dorm: a known fight with one thing changed
## and one thing asked for. Paid in full once, then half price for a rerun.
## twists: glass (they break fast, you do too), armoured (guards hold longer),
## fast_foes, no_film (the camera never refills).
## ask: no_hit / rank / combo / evidence / dismantle / seconds, with a number.

const ORDER := ["late", "quiet", "dry", "glass", "names", "plates", "string", "rush", "closing", "inventory"]
const TABLE := {
	"late": {"name": "逾時旅客", "encounter": "road_2", "twists": ["fast_foes"], "ask": "seconds", "value": 25, "parts": 4, "film": 0, "text": "有兩隻，跑得比平常快，要在二十五秒內打完。"},
	"quiet": {"name": "不要弄髒", "encounter": "harbor_1", "twists": [], "ask": "no_hit", "value": 0, "parts": 5, "film": 0, "text": "碼頭才剛洗過，你一下都不能被打到。"},
	"dry": {"name": "沒有底片", "encounter": "candy_1", "twists": ["no_film"], "ask": "dismantle", "value": 2, "parts": 7, "film": 0, "text": "相機只有一開始那兩格底片，要拆兩台回來。"},
	"glass": {"name": "玻璃貨", "encounter": "circus_2", "twists": ["glass"], "ask": "rank", "value": "A", "parts": 6, "film": 1, "text": "他們一碰就碎，你也一樣。評價要拿到 A。"},
	"names": {"name": "點名", "encounter": "hotel_2", "twists": [], "ask": "evidence", "value": 3, "parts": 2, "film": 3, "text": "有四個人，你至少要帶三個名字回來。"},
	"plates": {"name": "加厚鐵皮", "encounter": "toy_2", "twists": ["armoured"], "ask": "rank", "value": "B", "parts": 9, "film": 0, "text": "外殼多焊了一層，要打比較久才會破防。"},
	"string": {"name": "不要停", "encounter": "garden_2", "twists": [], "ask": "combo", "value": 40, "parts": 6, "film": 1, "text": "一口氣打四十下，中間斷掉就要重來。"},
	"rush": {"name": "趕末班車", "encounter": "sky_2", "twists": ["fast_foes"], "ask": "seconds", "value": 60, "parts": 9, "film": 1, "text": "你有一分鐘，超過就沒有船可以搭了。"},
	"closing": {"name": "拉下鐵門", "encounter": "cinema_2", "twists": ["armoured", "fast_foes"], "ask": "rank", "value": "B", "parts": 11, "film": 1, "text": "影城那群換了新的外殼，還加了油。"},
	"inventory": {"name": "全數盤點", "encounter": "theatre_2", "twists": ["glass", "fast_foes"], "ask": "evidence", "value": 5, "parts": 6, "film": 6, "text": "劇場底下有七個人，要帶五個名字上來。"},
}
const ASKS := {"no_hit": "不能受傷", "rank": "評價 %s 以上", "combo": "%d 連段", "evidence": "拍照救 %d 個人", "dismantle": "拆成零件 %d 次", "seconds": "%d 秒內"}
const RANKS := ["C", "B", "A", "S"]


static func ask_text(id: String) -> String:
	var row: Dictionary = TABLE[id]
	var text: String = ASKS[row.ask]
	return text % row.value if text.contains("%") else text


static func met(id: String, result: Dictionary) -> bool:
	if not TABLE.has(id) or not bool(result.get("cleared", false)): return false
	var row: Dictionary = TABLE[id]
	match str(row.ask):
		"no_hit": return bool(result.get("no_hit", false))
		"rank": return RANKS.find(str(result.get("rank", ""))) >= RANKS.find(str(row.value))
		"combo": return int(result.get("max_combo", 0)) >= int(row.value)
		"evidence": return int(result.get("evidence", 0)) >= int(row.value)
		"dismantle": return int(result.get("dismantled", 0)) >= int(row.value)
		"seconds": return float(result.get("seconds", 9999.0)) <= float(row.value)
	return false
