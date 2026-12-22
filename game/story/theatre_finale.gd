extends RefCounted
## The last frame. The register reads the player's own shift log back to them
## and asks whether the one empty frame should carry their photograph. Both
## answers are kept, neither is scored. The island gate, the eight theatre
## shifts and the two group photos have separate identities and never count
## each other.
const Party = preload("res://game/story/closing_party.gd")
const Programme = preload("res://game/core/theatre_programme.gd")
const Routes = preload("res://game/core/region_routes.gd")
const ID := "photo-theatre-curtain-call"
const POINT := "theatre:bow"
## "signed" puts the player's photograph into the frame, "blank" leaves it open.
const ANSWERS := ["signed", "blank"]
const CHOICES := ["貼上我的照片", "讓它空著"]
const COSTS := ["名字回來。那晚的紀錄也掛你的名字。", "門不認你。也沒人查得到是誰按的。"]
const PAGE := {"page": 11, "clue": "", "text": "03:12　確認者：\n\n（這一欄空著。）"}
const PAGE_BY_ANSWER := {
	"signed": "03:12　確認者：\n\n是我。",
	"blank": "03:12　確認者：\n\n（空著。旁邊是票票的字：）\n他人在這裡，別問了。",
}
const LOANS := ["拍貼機", "救生圈", "糖果", "燈籠", "魔術帽", "齒輪", "嫩芽", "床頭燈", "風箏", "膠卷"]
## ORDERED to SWAPPED are the log, read one entry at a time over the stage.
enum Beat { INVITE, SCENERY, LENS, CALL, JOIN, ORDERED, PRESSED, SLIP, SWAPPED, CHOICE, SHUTTER, SIGNED, END }
const LOG := [Beat.ORDERED, Beat.PRESSED, Beat.SLIP, Beat.SWAPPED]
var beat := Beat.INVITE
var index := 0
var answer := 0
var old_print := false


static func ready(progress: Node) -> bool:
	return progress.photos.has(Party.ID) and Programme.count(progress.photos) == Programme.ACTS \
			and progress.normal_count() >= Routes.threshold(Programme.REGION)


static func hint(progress: Node) -> String:
	if not progress.photos.has(Party.ID): return "先回月影劇台，拍員工大合照。"
	var missing := Programme.ACTS - Programme.count(progress.photos)
	if missing > 0: return "主機還鎖著 %d 道。劇場的攤子拿銅牌解鎖。" % missing
	if progress.normal_count() < Routes.threshold(Programme.REGION): return "名冊還沒補完。先收齊十區拍貼。"
	if progress.photos.has(ID): return "可以再走一次。第一張不會被蓋掉。"
	return "去舞台後面的金星，主機在等你。"


static func validate(progress: Node, details: Dictionary) -> bool:
	var zone: Variant = details.get("scenery")
	return progress.current_region == Programme.REGION and ready(progress) and zone is String \
			and zone != Programme.REGION and Routes.ORDER.has(zone) and ANSWERS.has(details.get("answer"))


## The kept answer, "" before the last photo. Saves from before the choice
## existed show the player in the frame, so they read as "signed".
static func kept_answer(photos: Dictionary) -> String:
	if not photos.has(ID): return ""
	var record: Variant = photos[ID]
	var kept := str(record.get("answer", "")) if record is Dictionary else ""
	return kept if ANSWERS.has(kept) else ANSWERS[0]


func begin(progress: Node) -> void:
	beat = Beat.INVITE
	old_print = progress.photos.has(ID)
	answer = maxi(0, ANSWERS.find(kept_answer(progress.photos)))
	var zone: Variant = progress.photos.get(ID, {}).get("scenery", "")
	index = clampi(Routes.ORDER.find(zone), 0, LOANS.size() - 1)


func details() -> Dictionary:
	return {"scenery": Routes.ORDER[index], "answer": ANSWERS[answer]}


func signed() -> bool:
	return answer == 0


func choose(direction: int, jump := false) -> void:
	if beat == Beat.SCENERY:
		index = posmod(index + direction * (5 if jump else 1), LOANS.size())
	elif beat == Beat.CHOICE:
		answer = posmod(answer + direction, ANSWERS.size())


func skip_lines() -> void:
	match beat:
		Beat.INVITE: beat = Beat.SCENERY
		Beat.JOIN, Beat.ORDERED, Beat.PRESSED, Beat.SLIP, Beat.SWAPPED: beat = Beat.CHOICE
		Beat.SIGNED: beat = Beat.END


func line() -> Array:
	match beat:
		Beat.INVITE: return ["票票", "門口貼今晚客滿。我在島上十一年，這場沒賣出過一張票。", "拉起布景"]
		Beat.SCENERY: return ["糖姨", "機器要一張底圖才肯動。挑一區。我那區別挑，沒拖地。", "就這區"]
		Beat.LENS: return ["露露", "觀眾席沒人。……你從觀景窗看。先別出聲。", "看觀眾席"]
		Beat.CALL: return ["小角", "我數了兩遍，311。公司說少 312 個，少的那個在哪？", "叫主機出來"]
		Beat.JOIN: return ["幕幕", "歡迎回來。您上次離開座位，是七年前的 03:12。", "認錯人了"]
		Beat.ORDERED: return ["幕幕", "03:08，總部要求刪除 312 筆。您回覆：『等一下』。", "然後呢"]
		Beat.PRESSED: return ["幕幕", "四分鐘沒有回電。03:12 您按了確認，共 311 次。", "……"]
		Beat.SLIP: return ["票票", "312 號是我。號碼牌我還留著，那晚沒叫到。", "最後一筆"]
		Beat.SWAPPED: return ["幕幕", "是的。您把那一格改成自己，她留下來，您離職。", "看那一格"]
		Beat.CHOICE: return ["幕幕", "這一格今天還空著。要補嗎？補與不補都不另外收費。", CHOICES[answer]]
		Beat.SHUTTER:
			if signed(): return ["露露", "站中間。……頭抬起來，那晚的事不在地上。", "按快門"]
			return ["露露", "中間留一個人的寬度。對，就是你那格。……大家別動。", "按快門"]
		Beat.SIGNED:
			if signed(): return ["小角", "門叫你名字了欸。唸錯一個字，難聽死了。", "翻到背面"]
			return ["小角", "走我後面。門現在認得我。……看屁看，跟上啦。", "翻到背面"]
	if signed(): return ["幕幕", "名冊共 312 筆，已補齊。本介面沒有下一個步驟了。", "上去吧"]
	return ["幕幕", "那麼本介面繼續等候補件。您慢走，小心階梯。", "上去吧"]


func tip() -> String:
	match beat:
		Beat.INVITE: return "名冊主機 · 地底劇場"
		Beat.SCENERY: return "%s的%s　·　左右換區，上下跳五區" % [Routes.title(Routes.ORDER[index]), LOANS[index]]
		Beat.LENS: return "這台相機沒連線，拍得到系統刪掉的東西。"
		Beat.CALL: return "左邊有人站很久了。穿披風。"
		Beat.JOIN: return "團長的臉。不是團長的聲音。"
		Beat.ORDERED: return "碼頭那晚等的，也是這三個字。"
		Beat.PRESSED: return "三顆糖的咖啡。左手的臂章。907 的門。"
		Beat.SLIP: return "叫到 311，燈就來了。"
		Beat.SWAPPED: return "當晚寄出相機一台，指定七年後送達。"
		Beat.CHOICE: return COSTS[answer]
		Beat.SHUTTER: return "這次重走不會蓋掉第一張" if old_print else "照片和選擇都會留下，改不掉"
		Beat.SIGNED: return "第一張還在" if old_print else "合照收進劇場那一冊"
	return "背面是日誌最後一頁。在劇場相簿裡翻得到。"
