extends RefCounted
## Supplementary actions on existing walkable landmarks. An anchor's normal
## interaction always stays on E. Neither its label nor its coordinates identify
## a reward. These IDs must survive moving an attraction or renaming a district.
const Visit = preload("res://game/story/regional_visit.gd")
const Routes = preload("res://game/core/region_routes.gd")
const TYPES := {"explore":"探索", "quest":"差事", "story":"合照"}

static var _sources := {}
static var _anchors := {}
static var _districts := {}


static func lookup(photo_id: String) -> Dictionary:
	_build()
	return _sources.get(photo_id, {})


static func at(anchor: String) -> Dictionary:
	_build()
	return _anchors.get(anchor, {})


static func for_region(region: String) -> Array:
	_build()
	return _districts.get(region, [])


static func _add(region: String, suffix: String, anchor: String, spot: String, title: String, art: int, steps: Array) -> void:
	var id := "photo-%s-%s" % [region, suffix]
	assert(not _sources.has(id) and not _anchors.has(anchor))
	var kind := suffix.get_slice("-", 0)
	var entry := {
		"id": id, "region": region, "anchor": anchor, "spot": spot,
		"title": title, "art": art, "kind": kind, "steps": steps,
		"instructions": "%s · %s 按 R，%s。" % [Routes.title(region), spot, steps[0].prompt],
	}
	_sources[id] = entry
	_anchors[anchor] = entry
	if not _districts.has(region):
		_districts[region] = []
	_districts[region].append(entry)


static func _build() -> void:
	if not _sources.is_empty():
		return
	for region in Visit.VISITS:
		var visit: Dictionary = Visit.VISITS[region]
		if not visit.has("anchor"):
			continue
		var dialogue: Array = []
		for line in visit.lines:
			dialogue.append({"mode":"talk", "prompt":line.text, "speaker":line.speaker, "action":"繼續"})
		dialogue.append(_press("靠近一點。三、二、一。", "合照"))
		_add(region, "story-1", visit.anchor, visit.spot, visit.title, visit.art, dialogue)

	_add("harbor", "explore-1", "harbor:tide", "潮汐鐘", "沖不掉的臉", 0, [
		_pump("拉把手，把水放到底", "拉一下", 3),
		_press("沙上有張臉。阿湧畫的，七年沒沖掉", "按快門"),
	])
	_add("harbor", "explore-2", "game-021", "貝殼聽潮", "老鍾報平安", 1, [
		_notes("三支船笛，低、中、高吹一輪", ["低", "中", "高"], [0, 1, 2]),
		_notes("老鍾報平安吹低、高、低。照著吹", ["低", "中", "高"], [0, 2, 0]),
	])
	_add("harbor", "explore-3", "harbor:info:lighthouse", "燈塔水路", "水裡那盞燈", 2, [
		_align("轉反光板，塔尖對準水面的記號", 2),
		_press("余伯說別抖。玻璃他一個月才擦一次", "拍倒影"),
	])
	_add("harbor", "quest-1", "game-023", "海鳥借風", "阿湧的傘", 30, [
		_press("阿浪說，這隻只認阿湧那把傘", "撐傘"),
		_align("移傘影，把海鷗引到空欄杆", -2),
		_catch("牠在找人。頭進黃框就拍", "拍海鷗"),
	])
	_add("harbor", "quest-2", "game-013", "浪間小艇", "便當船靠岸", 31, [
		_pick("水往右推，閘門該往哪扳？", ["順流", "往左", "關緊"], 1),
		_align("慢慢來。撞到要賠老鍾三萬", 1),
		_press("票票筷子拿好了。她說她不餓", "放下小橋"),
	])

	_add("candy", "explore-1", "game-029", "巧克力蝕刻", "巧克力鬍子", 3, [
		_pick("挑一副，看系統還認不認得你", ["牛奶", "覆盆莓", "薄荷"]),
		_pump("壓兩下，等它硬", "壓印", 2),
		_press("別舔。舔了算試吃，扣十五塊", "拍鬍子"),
	])
	_add("candy", "explore-2", "game-034", "糖紙滑翔", "沒鏡頭的角落", 4, [
		_align("轉糖紙，把兩道光疊起來", -2),
		_press("全廠就這一角沒裝鏡頭", "踩拍照墊"),
	])
	_add("candy", "explore-3", "game-035", "汽泡升降梯", "阿豆要一顆心", 5, [
		_pick("阿豆要心形的，挑對模具", ["月牙", "圓圈", "愛心"], 2),
		_pump("慢慢吹。他說沒有要送誰", "吹氣", 3),
	])
	_add("candy", "quest-1", "game-026", "餅乾翻模", "糖跟鹽貼反了", 32, [
		_press("糖姨嚐過，左邊是糖。標籤寫鹽", "檢查兩罐"),
		_pick("貼回去，趁品管還沒來", ["左鹽右糖", "左糖右鹽"], 1),
		_pick("這批已經鹹了。叫什麼賣？", ["海味限定", "瑕疵特價", "甜得正鹹"]),
	])
	_add("candy", "quest-2", "candy:info:pipes", "糖漿管道", "這箱不能出貨", 33, [
		_catch("有一箱在打呼。到檢查燈就停帶", "暫停"),
		_pick("箱子露出一條尾巴。送去哪？", ["出貨口", "休息區", "糖漿槽"], 1),
		_pump("敲兩下。裡面說他沒在睡", "輕敲", 2),
	])

	_add("nightmarket", "explore-1", "nightmarket:shelter", "雨棚巷", "水裡比較亮", 6, [
		_pump("水盤倒滿，影子才清楚", "加水", 3),
		_align("移鏡子，接住燈籠的影子", 2),
		_press("水裡那盞比上面亮。上面在省電", "拍水光"),
	])
	_add("nightmarket", "explore-2", "nightmarket:trade", "攤街燈牌", "金伯的籤筒", 7, [
		_pick("抽一支。不準也不退錢", ["紅籤", "青籤", "金籤"]),
		_press("籤上寫：哪種麵最怕拍照？", "翻到背面"),
		_press("「不見麵。」金伯自己笑到咳嗽", "按笑臉鈕"),
	])
	_add("nightmarket", "explore-3", "game-038", "烤串翻面", "影子也要付錢", 8, [
		_align("移紙偶，讓影子咬到鯛魚燒", -1),
		_press("影子咬了一口。阿龍照算四十", "按燈座快門"),
	])
	_add("nightmarket", "quest-1", "nightmarket:signs", "招牌維修台", "章魚少一條腿", 34, [
		_press("阿浪數了兩次，章魚剩七條腿", "對照招牌"),
		_align("燈管轉到缺的那條腿", -2),
		_pick("挑個顏色，試亮", ["橘子汽水", "莓果冰沙", "薄荷蘇打"]),
	])
	_add("nightmarket", "quest-2", "nightmarket:rooftop", "屋頂餐桌", "票票的公務餐", 35, [
		_press("票票站了十分鐘，還沒點", "問票票"),
		_pick("「有聲音的。吵到聽不見廣播那種。」", ["豆花", "蒸蛋", "炸蝦"], 2),
		_pick("要報帳。品名怎麼寫？", ["文具", "電池", "就寫炸蝦"]),
	])

	_add("circus", "explore-1", "circus:mirrors", "鏡廊", "照出來不像你", 9, [
		_pick("老霍說，調到跨得過三張椅子", ["大頭", "長腿", "寬肩"], 1),
		_press("踩腳印。照出來不像，才安全", "拍長腿照"),
	])
	_add("circus", "explore-2", "game-053", "帽中套物", "阿土的帽子", 10, [
		_notes("照阿土的順序：升、轉、落", ["轉帽", "落帽", "升帽"], [2, 0, 1]),
	])
	_add("circus", "explore-3", "circus:auditorium", "觀眾席", "紙的也算人頭", 11, [
		_press("椅背後面有人。……紙做的", "翻起紙偶"),
		_pick("團長的規矩，客滿才開演。挑最吵的", ["打盹", "吹氣", "鼓掌"], 2),
		_press("算一個。敲鈴", "敲座位鈴"),
	])
	_add("circus", "quest-2", "game-060", "謝幕回旋", "花又噴反了", 36, [
		_press("上次全噴在票票頭上，她掃三小時", "試放紙花"),
		_align("噴口對準台上的星號", 2),
		_catch("她走到星號就敲。別讓她看見你", "敲鈴撒花"),
	])

	_add("toy", "explore-1", "toy:tower", "發條鐘樓", "提早五分鐘下班", 12, [
		_pick("把鐘轉到太陽下山", ["清晨", "正午", "日落"], 2),
		_press("停住了。順子可以早走五分鐘", "拍落日"),
	])
	_add("toy", "explore-2", "toy:blocks", "積木街", "缺一隻腳", 13, [
		_stack("接三塊，選下一塊往哪放"),
		_press("還是缺一隻腳。阿鎚說像他", "點亮展示桌"),
	])
	_add("toy", "explore-3", "game-072", "音盒補拍", "轉兩圈就好", 14, [
		_pump("轉兩圈。第三圈會斷", "上發條", 2),
		_align("轉底座，讓她看鏡頭", -2),
		_press("剩最後一拍，快按", "按底座快門"),
	])
	_add("toy", "quest-2", "game-067", "木偶牽線", "巨熊的空位", 37, [
		_press("巨熊畫了一隻小的，繫藍緞帶", "查看輪廓"),
		_pick("架上三隻，牠要找哪隻？", ["紅蝴蝶結", "藍緞帶", "綠圍巾"], 1),
		_pick("怎麼擺？牠等七年了", ["靠肩", "抱高", "碰碰鼻子"]),
	])

	_add("garden", "explore-1", "garden:louvers", "日照窗", "葉子背面有張臉", 15, [
		_press("葉背有兩個洞，看起來像臉", "翻開葉片"),
		_pick("跟它擺一樣的臉", ["微笑", "眨眼", "驚喜"]),
		_press("小竹說這片明天要剪", "按鏡前快門"),
	])
	_add("garden", "explore-2", "garden:wetland", "濕地床", "哪種光比較不像病人", 16, [
		_pump("推三下，菇燈才亮", "推亮度桿", 3),
		_pick("哪種光照起來臉色好一點？", ["螢光", "月光", "晚霞"]),
	])
	_add("garden", "explore-3", "garden:vine", "藤蔓層", "霧底下的字", 17, [
		_trail("玻璃起霧了，畫一筆。方向鍵也行"),
		_press("底下還有舊字。快拍，要散了", "保存筆跡"),
	])
	_add("garden", "quest-2", "garden:buds", "夜芽庭", "晚安還是晚飯", 38, [
		_press("螢火蟲排成「晚飯」。蜜姊三天沒吃了", "關上遮光簾"),
		_align("挪一盞燈，把「飯」改成「安」", 2),
		_press("好了。她看到這個才肯去睡", "預覽夜色"),
	])

	_add("hotel", "explore-1", "game-087", "回聲鑰匙", "門牌背面", 18, [
		_press("翻門牌，背面有人畫記號", "翻門牌"),
		_pick("阿福要掛哪一面？", ["請勿打擾", "歡迎敲門"]),
		_press("按一下。裡面七年沒應過門", "按門鈴"),
	])
	_add("hotel", "explore-2", "hotel:corridor", "折頁走廊", "肖像裡有鏡頭", 19, [
		_align("把眼珠轉向樓梯那塊墊子", -2),
		_catch("它看過來再踩。鏡頭在眼睛裡", "眨眼合拍"),
	])
	_add("hotel", "explore-3", "hotel:dream", "夢境客房", "清場機不抓床單", 20, [
		_press("春姨剛晾的床單。借一下", "披上床單"),
		_pick("挑一張臉，別讓機器認出來", ["睡眼惺忪", "吐舌頭", "好驚訝"]),
		_press("鞋子露出來了。算了，拍", "拍變裝照"),
	])
	_add("hotel", "quest-1", "game-096", "晚安拍枕", "右房請小聲", 39, [
		_press("左房別吵。右房寫：小聲叫我", "讀服務牌"),
		_pick("挑一個不會嚇到他的", ["大鼓", "小風鈴", "銅鑼"], 1),
		_pump("敲兩下，掛早餐牌，快走", "敲門", 2),
	])
	_add("hotel", "quest-2", "hotel:lost", "失物室", "海砂的行李", 40, [
		_press("箱子寫『海砂』，圍巾也是『海砂』", "核對姓名"),
		_align("同一個人的，放回同一格", 1),
		_press("春姨說，人沒來領不准丟", "掛等候牌"),
	])

	_add("sky", "explore-1", "sky:photo", "雲霄攝影點", "小米說像狗", 21, [
		_pick("挑一片鏡片", ["奶油", "粉紅棉花", "藍莓冰"]),
		_align("移鏡頭，把那隻貓套進框", 2),
		_press("小米說像狗。別理她", "拍雲貓"),
	])
	_add("sky", "explore-2", "game-104", "繩橋共振", "橋記得體重", 22, [
		_pick("踩一塊，橋會量體重", ["日落紅", "薄荷綠", "晴空藍"]),
		_press("它說你比上次輕兩公斤", "按橋端開關"),
	])
	_add("sky", "explore-3", "sky:balloon", "浮島步道", "高仔聽風", 23, [
		_align("轉開風罩，留一條縫", -1),
		_pick("高仔靠這個聽風。選一個音", ["低音", "中音", "高音"]),
		_press("還在響，今天能上工", "拍風鈴"),
	])
	_add("sky", "quest-1", "sky:kites", "風箏台", "那頂帽子要賠", 41, [
		_press("風往上灌，票票的帽子下不來", "查看風旗"),
		_pick("台子在下面，風扇轉哪邊？", ["往上", "往下", "往左"], 1),
		_catch("到台子就撒網。那頂公司要賠", "替票票接帽"),
	])
	_add("sky", "quest-2", "game-106", "落星接網", "糖姨坐五分鐘", 42, [
		_press("糖姨放下餐籃，椅子另一頭飛了", "試放餐籃"),
		_align("移配重，把橫桿弄平", -2),
		_press("平了。糖姨說只坐五分鐘", "請糖姨入座"),
	])

	_add("cinema", "explore-1", "game-120", "紅毯即興", "手印歸公司", 24, [
		_pick("挑一個顏色，合約要蓋", ["金箔", "玫瑰", "青瓷"]),
		_pump("整個手掌，壓三下", "壓印", 3),
		_press("指紋歸公司。拍一張自己留底", "拍紀念照"),
	])
	_add("cinema", "explore-2", "cinema:flats", "布景街", "哪部片缺人", 25, [
		_press("把主角的臉轉開", "轉動面板"),
		_pick("哪部缺主角？", ["喜劇", "災難"]),
		_press("臉湊進去。別笑，他們會用", "拍海報"),
	])
	_add("cinema", "explore-3", "cinema:projector", "放映館", "字最小的那行", 26, [
		_credit("寫個名字。不寫就印「臨時工」"),
		_press("排最後一行，字最小", "播放片尾"),
		_press("沒人看片尾。你等它跑完", "保存片尾"),
	])
	_add("cinema", "quest-1", "cinema:crane", "攝影台", "替身請假", 43, [
		_press("阿摔請假，小角代打：跌、爬、鞠躬", "喊開拍"),
		_notes("照順序：跌倒、爬起、鞠躬", ["爬起", "跌倒", "鞠躬"], [1, 0, 2]),
		_pick("獎座要刻片名，快想", ["尾巴先著地", "我與地板", "滑倒三次"]),
	])
	_add("cinema", "quest-2", "game-113", "定格小怪", "開幕那天，誰被擋住", 44, [
		_press("開幕的底片，有個人被布景擋住", "打開老底片"),
		_align("移遮板，看是誰的臉", 2),
		_press("團長。門口那個，借的是他的臉", "定時重拍"),
	])


static func _press(prompt: String, action: String) -> Dictionary:
	return {"mode":"press", "prompt":prompt, "action":action}


static func _pump(prompt: String, action: String, presses: int) -> Dictionary:
	return {"mode":"pump", "prompt":prompt, "action":action, "presses":presses}


static func _pick(prompt: String, options: Array, target := -1) -> Dictionary:
	return {"mode":"pick", "prompt":prompt, "action":"選好", "options":options, "target":target}


static func _notes(prompt: String, options: Array, order: Array) -> Dictionary:
	return {"mode":"sequence", "prompt":prompt, "action":"試一次", "options":options, "order":order}


static func _align(prompt: String, offset: int) -> Dictionary:
	return {"mode":"align", "prompt":prompt, "action":"對準", "offset":offset}


static func _catch(prompt: String, action: String) -> Dictionary:
	return {"mode":"catch", "prompt":prompt, "action":action}


static func _stack(prompt: String) -> Dictionary:
	return {"mode":"stack", "prompt":prompt, "action":"拼上", "options":["往左", "往上", "往右"]}


static func _trail(prompt: String) -> Dictionary:
	return {"mode":"trail", "prompt":prompt, "action":"畫好了"}


static func _credit(prompt: String) -> Dictionary:
	return {"mode":"credit", "prompt":prompt, "action":"選用暱稱"}
