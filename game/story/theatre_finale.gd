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
const COSTS := ["名字會還給你。那天晚上的紀錄也會掛你的名字。", "門不會認得你。也沒有人查得到是誰按的。"]
const PAGE := {"page": 11, "clue": "", "text": "03:12　確認者：\n\n（這一欄空著。）"}
const PAGE_BY_ANSWER := {
	"signed": "03:12　確認者：\n\n是我。",
	"blank": "03:12　確認者：\n\n（空著。旁邊是票票的字：）\n他人就在這裡，不要再問了。",
}
const LOANS := ["拍貼機", "救生圈", "糖果", "燈籠", "魔術帽", "齒輪", "嫩芽", "床頭燈", "風箏", "膠捲"]
## ORDERED to SWAPPED are the log, read one entry at a time over the stage. At
## PRESSED the player confirms the 311 names once more (confirm_run.gd); nothing
## of that is kept, and whoever does not want to goes on to SLIP.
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
	if missing > 0: return "主機還有 %d 道鎖。去玩劇場的攤子，拿到銅牌就會解鎖。" % missing
	if progress.normal_count() < Routes.threshold(Programme.REGION): return "名冊還沒有補完。你先把十區的拍貼收齊。"
	if progress.photos.has(ID): return "可以再重來一次。第一張照片不會被蓋掉。"
	return "去舞台後面的金色星星那裡，主機在等你。"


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
		Beat.INVITE: return ["票票", "門口貼著今晚客滿。我在島上十一年，這一場從來沒有賣出過一張票。", "拉起布景"]
		Beat.SCENERY: return ["糖姨", "這台機器要一張底圖才肯動，你挑一區。不要挑我那區，我還沒有拖地。", "就這區"]
		Beat.LENS: return ["露露", "觀眾席沒有人。……你從觀景窗看看，先不要出聲。", "看觀眾席"]
		Beat.CALL: return ["小角", "我數了兩遍，都是 311 個。公司說少了 312 個，那還有一個在哪裡？", "叫主機出來"]
		Beat.JOIN: return ["幕幕", "歡迎回來。您上次離開座位，是七年前的 03:12。", "你認錯人了"]
		Beat.ORDERED: return ["幕幕", "03:08，總部要求刪除 312 筆資料。您當時的回覆是：『等一下』。", "然後呢"]
		Beat.PRESSED: return ["幕幕", "之後四分鐘，沒有人回電給您。03:12 您按下確認，總共按了 311 次。", "確認"]
		Beat.SLIP: return ["票票", "312 號就是我。號碼牌我還留著，那天晚上沒有叫到我。", "最後一筆"]
		Beat.SWAPPED: return ["幕幕", "是的。您把那一格改成了您自己，所以她留下來，您離職。", "看那一格"]
		Beat.CHOICE: return ["幕幕", "這一格到今天還是空的。請問要補上嗎？補或不補都不會另外收費。", CHOICES[answer]]
		Beat.SHUTTER:
			if signed(): return ["露露", "你站中間。……頭抬起來，那天晚上的事不在地上。", "按快門"]
			return ["露露", "中間留一個人的寬度。對，就是留你的那一格。……大家不要動。", "按快門"]
		Beat.SIGNED:
			if signed(): return ["小角", "門叫你的名字了耶。它還唸錯一個字，難聽死了。", "翻到背面"]
			return ["小角", "你走我後面，門現在認得我了。……看屁喔，快點跟上啦。", "翻到背面"]
	if signed(): return ["幕幕", "名冊共 312 筆，已經全部補齊。本介面沒有下一個步驟了。", "上去吧"]
	return ["幕幕", "那麼本介面會繼續等候您補件。您慢走，請小心階梯。", "上去吧"]


func tip() -> String:
	match beat:
		Beat.INVITE: return "名冊主機 · 地底劇場"
		Beat.SCENERY: return "%s的%s　·　左右換區，上下跳五區" % [Routes.title(Routes.ORDER[index]), LOANS[index]]
		Beat.LENS: return "這台相機沒有連線，所以拍得到系統刪掉的東西。"
		Beat.CALL: return "左邊有個人站很久了，他穿著披風。"
		Beat.JOIN: return "是團長的臉，可是聲音不是團長。"
		Beat.ORDERED: return "停電那晚碼頭等到的，也是這三個字。"
		Beat.PRESSED: return "三顆糖的咖啡、左手的臂章、907 的門。"
		Beat.SLIP: return "叫到 311 號，燈就亮了。"
		Beat.SWAPPED: return "那天晚上寄出了一台相機，指定七年後送達。"
		Beat.CHOICE: return COSTS[answer]
		Beat.SHUTTER: return "這次重拍不會蓋掉第一張" if old_print else "照片和選擇都會留下來，之後不能改"
		Beat.SIGNED: return "第一張還在" if old_print else "合照會收進劇場那一冊"
	return "背面是日誌的最後一頁。翻到拍貼本的劇場那幾頁，就看得到。"
