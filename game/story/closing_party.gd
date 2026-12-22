extends RefCounted
## The company wants one lively staff photograph. The man whose face it uses
## gets pulled into the live shot instead. This memento belongs to the current save and never contributes to a district total.
const Routes = preload("res://game/core/region_routes.gd")
const Visit = preload("res://game/story/regional_visit.gd")
const ID := "photo-welcome-closing-party"
const POINT := "party:tripod"
const REQUIRED := 60
const TITLE := "員工大合照，十點交"
const WELCOME := "photo-welcome-story-1"
const SEATS := ["靠燈塔", "正中間", "靠摩天輪"]
const CHOICES := [
	"燈塔旁。夜班下來就看得到。",
	"正中間。誰都別想裝沒看見。",
	"靠摩天輪。最上面那車還沒下來。",
]

enum Beat { INVITE, PRINT, CAKE, COUNT, CALL, JOIN, SHUTTER, SIGNED, END }
var beat := Beat.INVITE
var prints: Array[String] = []
var index := 0
var seat := 1
var old_print := false


static func registration(zone: String) -> String:
	return WELCOME if zone == "welcome" else Visit.photo_id(zone)


static func missing(progress: Node) -> Array[String]:
	var remaining: Array[String] = []
	# The very first ticket-desk conversation awards a story sticker
	# directly. The other nine stops also write a visit flag atomically.
	for zone: String in progress.ZONES:
		if not progress.photos.has(registration(zone)) or (zone != "welcome" and progress.visited.get(zone) != true):
			remaining.append(zone)
	return remaining


static func ready(progress: Node) -> bool:
	return progress.normal_count() >= REQUIRED and missing(progress).is_empty()


static func invitation(progress: Node) -> String:
	var left := missing(progress)
	var count := int(progress.normal_count())
	if count < REQUIRED:
		return "還差 %d 張拍貼。相簿的空格有寫去哪拍。" % (REQUIRED - count)
	if not left.is_empty():
		var district := left.front() as String
		if district == "welcome": return "先回迎賓大道找票票報到。"
		return "還有 %d 區沒報到。先去%s找%s。" % [left.size(), Routes.title(district), Visit.host_name(district)]
	return "十區都報到了。月影劇台，十點前要交。"


static func validate(progress: Node, details: Dictionary) -> bool:
	var source: Variant = details.get("print")
	var place: Variant = details.get("seat")
	return progress.current_region == "welcome" and ready(progress) \
			and source is String and progress.photos.has(source) and progress._is_canonical_normal_photo(source) \
			and place is int and place >= 0 and place < SEATS.size()


func begin(progress: Node) -> void:
	beat = Beat.INVITE
	seat = 1
	index = 0
	old_print = progress.photos.has(ID)
	# Start with the player's actual greeting photographs. Keep the rest
	# in stable region order, including legacy stickers without files.
	prints.clear()
	var first_choice := ""
	var groups := {}
	for zone: String in progress.ZONES:
		groups[zone] = []
	for key: String in progress.photos:
		if not progress._is_canonical_normal_photo(key): continue
		var district := key.get_slice("-", 1)
		if groups.has(district): groups[district].append(key)
	for zone: String in progress.ZONES:
		var cards: Array = groups[zone]
		cards.sort()
		var cover := registration(zone)
		if cards.has(cover):
			cards.erase(cover)
			prints.append(cover)
			if zone != "welcome" and first_choice.is_empty() and not frame_path(progress, cover).is_empty():
				first_choice = cover
		for id: String in cards: prints.append(id)
	if not first_choice.is_empty(): index = prints.find(first_choice)
	if old_print:
		var previous: Dictionary = progress.photos[ID]
		var selected := prints.find(str(previous.get("print", "")))
		if selected >= 0: index = selected
		var place: Variant = previous.get("seat")
		if typeof(place) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(place)) and place >= 0 and place < SEATS.size():
			seat = int(place)


static func frame_path(progress: Node, id: String) -> String:
	var item: Variant = progress.photos.get(id)
	if item is Dictionary:
		var frames: Variant = item.get("frames")
		if frames is Array and not frames.is_empty() and frames[0] is String:
			return frames[0]
	return ""


func source_id() -> String:
	return prints[index] if index >= 0 and index < prints.size() else ""


func region() -> String:
	return source_id().get_slice("-", 1)


func details() -> Dictionary:
	return {"print":source_id(), "seat":seat}


func choose(direction: int, jump := false) -> void:
	if beat == Beat.CAKE:
		seat = posmod(seat + direction, SEATS.size())
	elif beat == Beat.PRINT and prints.size() > 1:
		var current := region()
		for _i in prints.size():
			index = posmod(index + direction, prints.size())
			if not jump or region() != current: break
		if jump:
			var cover := prints.find(registration(region()))
			if cover >= 0: index = cover


func skip_lines() -> void:
	if beat == Beat.INVITE: beat = Beat.PRINT
	elif beat == Beat.COUNT: beat = Beat.CALL
	elif beat == Beat.JOIN: beat = Beat.SHUTTER
	elif beat == Beat.SIGNED: beat = Beat.END


func line() -> Array:
	match beat:
		Beat.INVITE: return ["票票", "公司要一張員工大合照，十點交。少一個，扣全體餐費。", "選背景"]
		Beat.PRINT: return ["露露", "挑一張掛後面。他們說要『有生氣的』。", "就這張"]
		Beat.CAKE: return ["糖姨", "過期十一天，還能吃。先擺著，給沒來的。", "放這裡"]
		Beat.COUNT: return ["阿浪", "名單六個，框裡六個，好。……右邊那個是誰？", "看右邊"]
		Beat.CALL: return ["小角", "他沒照片，上個月我也沒有。露露，直播不要關。", "搖鈴"]
		Beat.JOIN: return ["團長", "別拍我。我的臉有人在用。", "往中間站"]
		Beat.SHUTTER: return ["露露", "四萬人在線上。想說什麼用臉說，三秒。", "按快門"]
		Beat.SIGNED: return ["阿浪", "公司打來了。……我兩隻手都沒空，讓它響。", "看外面"]
	return ["旁白", "外面的人看到了。留言四萬則。船沒有來。", "回園區"]


func tip() -> String:
	match beat:
		Beat.INVITE: return TITLE
		Beat.PRINT: return "%s   %d / %d　·　左右換照片，上下換區" % [Routes.title(region()), index + 1, prints.size()]
		Beat.CAKE: return SEATS[seat] + "　·　" + CHOICES[seat]
		Beat.COUNT: return "名單上沒有他。員工編號是 001。"
		Beat.CALL: return "小角旁邊那顆鈴，搖了他就會過來"
		Beat.JOIN: return "馬戲團說他出差。出差七年。"
		Beat.SHUTTER: return "重拍不會蓋掉第一張" if old_print else "合照收進迎賓大道那一冊"
		Beat.SIGNED: return "第一張還在" if old_print else "合照已收進相簿"
	return "地底劇場還有一台機器。拍滿 180 張，它才開門。"
