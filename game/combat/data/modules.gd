extends RefCounted
## The eighteen refits. Each changes what a button does; none is a bare number.
## parts/film: price. need: the refit before it on the same line.
## with: refits that make it better, shown at the bench.
## demo: the looping script the bench plays (see combat_demo.gd).

const SLOTS := 3
const LINES := [
	{"id": "blade", "name": "刃", "hint": "近戰"},
	{"id": "shadow", "name": "影", "hint": "移動"},
	{"id": "lens", "name": "鏡", "hint": "相機"},
]
const ORDER := {
	"blade": ["sweep", "rechase", "batter", "scrapburst", "tempo", "powercut"],
	"shadow": ["twostep", "afterimage", "counter", "slipstream", "wallkick", "lightless"],
	"lens": ["spread", "latent", "return", "fixative", "longroll", "allflash"],
}
const TABLE := {
	"sweep": {"name": "橫掃", "line": "blade", "parts": 3, "film": 0, "verb": "輕三", "text": "第三下會掃一整圈，連背後的也打得到。", "with": ["tempo", "scrapburst"]},
	"rechase": {"name": "再追", "line": "blade", "parts": 5, "film": 0, "verb": "空中 重", "text": "砸地之後對方會彈起來，這時候按輕攻擊，可以追上去再打一下。", "with": ["tempo", "slipstream"]},
	"batter": {"name": "回擊棒", "line": "blade", "parts": 8, "film": 0, "verb": "蓄力", "text": "蓄力重擊可以把飛過來的東西打回去。", "with": ["counter", "return"]},
	"scrapburst": {"name": "拆解炸開", "line": "blade", "parts": 11, "film": 0, "verb": "拆成零件", "text": "拆完之後會炸開，旁邊的也會被炸到。", "with": ["counter", "sweep"]},
	"tempo": {"name": "超轉", "line": "blade", "parts": 14, "film": 0, "verb": "輕", "text": "連段到 15 之後輕攻擊會變快，斷掉才會停。", "with": ["sweep", "rechase"]},
	"powercut": {"name": "斷電", "line": "blade", "parts": 18, "film": 2, "verb": "輕＋重", "text": "電量滿的時候按輕＋重，全場都會失衡，頭目會失去大半的平衡。", "with": ["scrapburst", "tempo"], "ultimate": true},
	"twostep": {"name": "兩步", "line": "shadow", "parts": 2, "film": 1, "verb": "閃避", "text": "閃避可以連按兩次。", "with": ["afterimage", "slipstream"]},
	"afterimage": {"name": "殘影", "line": "shadow", "parts": 3, "film": 2, "verb": "閃避", "text": "從敵人身上閃過去會留下殘影，他們會去打它。", "with": ["twostep", "latent"]},
	"counter": {"name": "還手", "line": "shadow", "parts": 5, "film": 2, "verb": "完美閃避", "text": "剛好閃過的話，下一擊一定會讓對方失衡。", "with": ["scrapburst", "fixative"]},
	"slipstream": {"name": "不落地", "line": "shadow", "parts": 7, "film": 3, "verb": "衝刺斬", "text": "衝刺斬打中之後，馬上又可以閃避。", "with": ["twostep", "tempo"]},
	"wallkick": {"name": "蹬牆", "line": "shadow", "parts": 8, "film": 3, "verb": "牆邊 閃避", "text": "往牆上閃會蹬回來，把路上的人踢飛。", "with": ["rechase", "sweep"]},
	"lightless": {"name": "無光", "line": "shadow", "parts": 11, "film": 5, "verb": "輕＋重", "text": "電量滿的時候按輕＋重，會關燈四秒，只有你看得見。", "with": ["slipstream", "counter"], "ultimate": true},
	"spread": {"name": "廣角", "line": "lens", "parts": 0, "film": 2, "verb": "完美曝光", "text": "旁邊的敵人也會跟著定格。", "with": ["latent", "sweep"]},
	"latent": {"name": "潛影", "line": "lens", "parts": 0, "film": 3, "verb": "完美曝光", "text": "定格的時候受的傷會先記著，解除時一次算。", "with": ["spread", "batter"]},
	"return": {"name": "翻拍", "line": "lens", "parts": 0, "film": 5, "verb": "快門", "text": "拍到飛過來的東西會收進相機，再直接丟回去。", "with": ["longroll", "batter"]},
	"fixative": {"name": "定影", "line": "lens", "parts": 1, "film": 6, "verb": "拍照救人", "text": "每次拍照救人都會補一點體力。", "with": ["counter", "longroll"]},
	"longroll": {"name": "長捲", "line": "lens", "parts": 2, "film": 8, "verb": "快門", "text": "底片會多兩格，一進場就是滿的。", "with": ["return", "spread"]},
	"allflash": {"name": "全島快門", "line": "lens", "parts": 3, "film": 11, "verb": "輕＋重", "text": "電量滿的時候按輕＋重，全場都會定格。", "with": ["latent", "longroll"], "ultimate": true},
}


static func has(id: String) -> bool:
	return TABLE.has(id)


## The refit that has to be owned first, or "" for the first of a line.
static func need(id: String) -> String:
	var row: Array = ORDER[TABLE[id].line]
	var index := row.find(id)
	return str(row[index - 1]) if index > 0 else ""


static func total_cost() -> Vector2i:
	var sum := Vector2i.ZERO
	for id: String in TABLE:
		sum += Vector2i(int(TABLE[id].parts), int(TABLE[id].film))
	return sum
