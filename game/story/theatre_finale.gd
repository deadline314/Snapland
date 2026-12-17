extends RefCounted
## An optional last page. The island gate, premiere programme and the
## two group photos have separate identities and never count each other.
const Party = preload("res://game/story/closing_party.gd")
const Programme = preload("res://game/core/theatre_programme.gd")
const Routes = preload("res://game/core/region_routes.gd")
const ID := "photo-theatre-curtain-call"
const POINT := "theatre:bow"
const PAGE := {"page":11, "clue":"", "text":"謝幕\n最後一頁空著，留給你。\n\n——幕幕"}
const LOANS := ["拍貼機", "救生圈", "糖果", "燈籠", "魔術帽", "齒輪", "嫩芽", "床頭燈", "風箏", "膠卷"]
enum Beat { INVITE, SCENERY, LENS, CALL, JOIN, SHUTTER, SIGNED, END }
var beat := Beat.INVITE
var index := 0
var old_print := false


static func ready(progress: Node) -> bool:
	return progress.photos.has(Party.ID) and Programme.count(progress.photos) == Programme.ACTS \
			and progress.normal_count() >= Routes.threshold(Programme.REGION)


static func hint(progress: Node) -> String:
	if not progress.photos.has(Party.ID): return "先回迎賓大道的月影劇台，拍閉園合照。"
	var missing := Programme.ACTS - Programme.count(progress.photos)
	if missing > 0: return "首演還少 %d 幕，可從劇場相簿補拍。" % missing
	if progress.normal_count() < Routes.threshold(Programme.REGION): return "先收齊十區普通拍貼。"
	if progress.photos.has(ID): return "金星上可重演，第一張合照會保留。"
	return "去謝幕台的金星拍合照。"


static func validate(progress: Node, details: Dictionary) -> bool:
	var zone: Variant = details.get("scenery")
	return progress.current_region == Programme.REGION and ready(progress) and zone is String \
			and zone != Programme.REGION and Routes.ORDER.has(zone)


func begin(progress: Node) -> void:
	beat = Beat.INVITE
	old_print = progress.photos.has(ID)
	var zone: Variant = progress.photos.get(ID, {}).get("scenery", "")
	index = clampi(Routes.ORDER.find(zone), 0, LOANS.size() - 1)


func details() -> Dictionary:
	return {"scenery": Routes.ORDER[index]}


func choose(direction: int, jump := false) -> void:
	if beat == Beat.SCENERY:
		index = posmod(index + direction * (5 if jump else 1), LOANS.size())


func skip_lines() -> void:
	match beat:
		Beat.INVITE: beat = Beat.SCENERY
		Beat.JOIN: beat = Beat.SHUTTER
		Beat.SIGNED: beat = Beat.END


func line() -> Array:
	match beat:
		Beat.INVITE: return ["票票", "首演的票全撕完了。奇怪，台下怎麼一個人都沒有？", "拉起布景"]
		Beat.SCENERY: return ["糖姨", "十區都借了東西給我們。你想把哪一站留在最後？", "就這一站"]
		Beat.LENS: return ["露露", "剛才有人在鼓掌喔。你用我的相機看看。", "看觀眾席"]
		Beat.CALL: return ["小角", "連最後一排都坐滿了！咦，左邊那件披風……", "幕幕，這裡！"]
		Beat.JOIN: return ["幕幕", "我想說，站在照片外面，就能看見你們全部。", "一起往前看"]
		Beat.SHUTTER: return ["露露", "那你來站中間，讓大家也看見你呀。", "拍謝幕照"]
		Beat.SIGNED: return ["小角", "每張照片都躲在邊邊的人，這次終於肯簽名了。", "讀最後一頁"]
	return ["幕幕", "謝幕　最後一頁空著，留給你。　——幕幕", "繼續遊園"]


func tip() -> String:
	match beat:
		Beat.INVITE: return "一本相冊，一整晚的故事"
		Beat.SCENERY: return "%s的%s　·　左右換景，上下跳五站" % [Routes.title(Routes.ORDER[index]), LOANS[index]]
		Beat.LENS: return "劇本第五頁　·　留一個亮著的座位給晚到的人。"
		Beat.CALL: return "和小角一起叫他回來"
		Beat.JOIN: return "曾經露出一角的披風、手套和帽子，都在這裡。"
		Beat.SHUTTER: return "重演會保留第一張合照" if old_print else "合照將收進劇場首演另冊"
		Beat.SIGNED: return "原照已保留" if old_print else "謝幕合照已收進劇場另冊"
	return "在首演另冊翻到照片背面，隨時都能再讀一次。"
