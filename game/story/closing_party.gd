extends RefCounted
## The director finally comes out from behind the camera. This memento
## belongs to the current save and never contributes to a district total.
const Routes = preload("res://game/core/region_routes.gd")
const Visit = preload("res://game/story/regional_visit.gd")
const ID := "photo-welcome-closing-party"
const POINT := "party:tripod"
const REQUIRED := 60
const TITLE := "六十張就有六十種笑法"
const WELCOME := "photo-welcome-story-1"
const SEATS := ["靠燈塔", "正中間", "靠摩天輪"]
const CHOICES := [
	"燈塔旁邊，替夜班留一塊。",
	"放正中間，每個人都伸得到。",
	"靠摩天輪，等最上面那一車下來。",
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
		return "再收集 %d 張普通拍貼。相簿裡的空格會告訴你去哪裡拍。" % (REQUIRED - count)
	if not left.is_empty():
		var district := left.front() as String
		if district == "welcome": return "回迎賓大道找票票，先拍第一張合照。"
		return "還有 %d 區沒合照。先到%s找%s。" % [left.size(), Routes.title(district), Visit.host_name(district)]
	return "十盞燈都亮了。月影劇台還留著你的位子。"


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
		Beat.INVITE: return ["票票", "我們把十區的燈都借來了。最後一張，想在哪裡拍？", "選照片"]
		Beat.PRINT: return ["露露", "挑一張相簿裡的照片，掛在大家身後。", "就這張"]
		Beat.CAKE: return ["糖姨", "點心賣完了。這個嘛……這個算我的座位。", "放這裡"]
		Beat.COUNT: return ["阿浪", "一、二、三、四、五、六……怎麼連蛋糕都數了，還少一個？", "看看右邊"]
		Beat.CALL: return ["小角", "那截披風我認得。搖一下鈴，我去把他拉進來！", "搖鈴"]
		Beat.JOIN: return ["幕幕", "我、我本來只打算站在照片旁邊。旁邊的旁邊。", "往這邊站"]
		Beat.SHUTTER: return ["露露", "這次用定時快門。掌鏡的也要入鏡！", "拍下合照"]
		Beat.SIGNED: return ["幕幕", "原來站在裡面，看得見大家在等我。", "翻到背面"]
	return ["閉園派對", "「第十一幕，全員到齊。」明天，園區照常開門。", "繼續遊園"]


func tip() -> String:
	match beat:
		Beat.INVITE: return TITLE
		Beat.PRINT: return "%s   %d / %d　·　左右翻相片，上下換區" % [Routes.title(region()), index + 1, prints.size()]
		Beat.CAKE: return SEATS[seat] + "　·　" + CHOICES[seat]
		Beat.COUNT: return "剛才有一角紅色的布，從帳幔後面露出來。"
		Beat.CALL: return "拿起小角身邊的鈴"
		Beat.JOIN: return "原來每一張照片的邊邊，都有他。"
		Beat.SHUTTER: return "重拍會保留第一張合照" if old_print else "合照會收進「迎賓大道・四時與事件」"
		Beat.SIGNED: return "原照已保留" if old_print else "合照已收進相簿"
	return "普通結局　·　收齊十區 180 張普通拍貼，前往地底惡魔劇場。"
