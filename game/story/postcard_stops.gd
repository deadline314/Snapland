extends RefCounted
## Supplementary actions on existing walkable landmarks. An anchor's normal
## interaction always stays on E. Neither its label nor its coordinates identify
## a reward. These IDs must survive moving an attraction or renaming a district.
const Visit = preload("res://game/story/regional_visit.gd")
const Routes = preload("res://game/core/region_routes.gd")
const TYPES := {"explore":"探索", "quest":"委託", "story":"合照"}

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
		dialogue.append(_press("靠近一點。三、二、一！", "合照"))
		_add(region, "story-1", visit.anchor, visit.spot, visit.title, visit.art, dialogue)

	_add("harbor", "explore-1", "harbor:tide", "潮汐鐘", "潮水留言", 0, [
		_pump("拉退潮把手，讓海水退到底", "拉一下", 3),
		_press("沙灘在笑！把笑臉留在觀潮鏡裡", "按快門"),
	])
	_add("harbor", "explore-2", "game-021", "貝殼聽潮", "船笛合奏", 1, [
		_notes("先試吹低、中、高三個船笛", ["低", "中", "高"], [0, 1, 2]),
		_notes("岸邊的回音是低、高、低", ["低", "中", "高"], [0, 2, 0]),
	])
	_add("harbor", "explore-3", "harbor:info:lighthouse", "燈塔水路", "倒影中的燈塔", 2, [
		_align("轉反光板，讓塔尖和水面的準星對齊", 2),
		_press("水面靜下來了", "拍倒影"),
	])
	_add("harbor", "quest-1", "game-023", "海鳥借風", "海鷗也要入鏡", 30, [
		_press("阿浪說牠只肯跟著傘影走", "撐傘"),
		_align("移動傘影，把海鷗引到空欄杆", -2),
		_catch("牠探頭到黃框裡時就拍", "拍海鷗"),
	])
	_add("harbor", "quest-2", "game-013", "浪間小艇", "便當船靠岸", 31, [
		_pick("浮標往右偏，閘門往哪邊扳才能抵消水流？", ["順流", "往左", "關緊"], 1),
		_align("微調閘門，讓船挨著餐桌", 1),
		_press("票票已經把筷子拿好了", "放下小橋"),
	])

	_add("candy", "explore-1", "game-029", "巧克力蝕刻", "巧克力鬍子", 3, [
		_pick("挑一副鬍子，試吃鏡還能兼差拍照", ["牛奶", "覆盆莓", "薄荷"]),
		_pump("壓下手柄，讓巧克力定形", "壓印", 2),
		_press("不要舔嘴唇喔", "拍鬍子"),
	])
	_add("candy", "explore-2", "game-034", "糖紙滑翔", "彩虹糖窗", 4, [
		_align("轉動糖紙色片，讓兩束光疊在一起", -2),
		_press("彩虹已經落到地板上了", "踩拍照墊"),
	])
	_add("candy", "explore-3", "game-035", "汽泡升降梯", "泡泡吹成心", 5, [
		_pick("替洗糖槽挑一個能吹出愛心的模具", ["月牙", "圓圈", "愛心"], 2),
		_pump("慢慢吹圓心形泡泡", "吹氣", 3),
	])
	_add("candy", "quest-1", "game-026", "餅乾翻模", "甜鹹標籤大逆轉", 32, [
		_press("糖姨說左罐結晶是方糖，標籤卻寫著鹽", "檢查兩罐"),
		_pick("把方糖和海鹽的標籤貼回正確的罐子", ["左鹽右糖", "左糖右鹽"], 1),
		_pick("幫糖姨的試吃餅乾起個名字", ["海風味的雲", "鹽巴迷路了", "甜得正鹹"]),
	])
	_add("candy", "quest-2", "candy:info:pipes", "糖漿管道", "紙箱不要寄走我", 33, [
		_catch("在打呼的箱子經過檢查燈時停下輸送帶", "暫停"),
		_pick("箱子裡露出小角的尾巴，把他送去哪？", ["出貨口", "休息區", "糖漿槽"], 1),
		_pump("輕敲紙箱兩下，幫他蓋好紙毯", "輕敲", 2),
	])

	_add("nightmarket", "explore-1", "nightmarket:shelter", "雨棚巷", "雨後霓虹", 6, [
		_pump("把展示水盤注滿", "加水", 3),
		_align("移動鏡面，接住燈籠的倒影", 2),
		_press("剛好一盞燈，兩重光", "拍水光"),
	])
	_add("nightmarket", "explore-2", "nightmarket:trade", "攤街燈牌", "籤筒講冷笑話", 7, [
		_pick("轉一轉，抽支開心籤", ["紅籤", "青籤", "金籤"]),
		_press("哪種麵最怕拍照？", "翻到背面"),
		_press("害羞麵，因為一看鏡頭就臉紅。", "按笑臉鈕"),
	])
	_add("nightmarket", "explore-3", "game-038", "烤串翻面", "影子吃點心", 8, [
		_align("挪動紙偶，讓影子的嘴巴咬到鯛魚燒", -1),
		_press("影子吃掉了魚尾巴", "按燈座快門"),
	])
	_add("nightmarket", "quest-1", "nightmarket:signs", "招牌維修台", "招牌少了一筆", 34, [
		_press("阿浪數了兩次，章魚還是只有七條腿", "對照招牌"),
		_align("把燈管旋到缺少的那一筆", -2),
		_pick("試亮完整的章魚招牌", ["橘子汽水", "莓果冰沙", "薄荷蘇打"]),
	])
	_add("nightmarket", "quest-2", "nightmarket:rooftop", "屋頂餐桌", "宵夜選擇障礙", 35, [
		_press("票票不知道吃什麼，先問問她想要的口感", "問票票"),
		_pick("「我想吃一咬就喀啦響的！」", ["豆花", "蒸蛋", "炸蝦"], 2),
		_pick("把餐盤端到屋頂，替今晚的菜命名", ["脆脆煙火", "深夜金尾巴", "咔嚓一口"]),
	])

	_add("circus", "explore-1", "circus:mirrors", "鏡廊", "哈哈鏡長腿", 9, [
		_pick("把哈哈鏡調到能一步跨過三張椅子的刻度", ["大頭", "長腿", "寬肩"], 1),
		_press("雙腳踩上鏡前的腳印", "拍長腿照"),
	])
	_add("circus", "explore-2", "game-053", "帽中套物", "空中帽子戲法", 10, [
		_notes("照著表演卡，升帽、轉帽、落帽", ["轉帽", "落帽", "升帽"], [2, 0, 1]),
	])
	_add("circus", "explore-3", "circus:auditorium", "觀眾席", "觀眾席紙偶", 11, [
		_press("椅背後藏了一位觀眾", "翻起紙偶"),
		_pick("為謝幕挑一個最響亮的表情", ["打盹", "吹氣", "鼓掌"], 2),
		_press("小觀眾準備好了", "敲座位鈴"),
	])
	_add("circus", "quest-2", "game-060", "謝幕回旋", "謝幕花束反著飛", 36, [
		_press("上次謝幕，花瓣全灑到後台的票票身上", "試放紙花"),
		_align("把噴口對準台口的星號", 2),
		_catch("票票走到星號鞠躬時撒花", "敲鈴撒花"),
	])

	_add("toy", "explore-1", "toy:tower", "發條鐘樓", "發條日落", 12, [
		_pick("轉動鐘面，讓夕陽停在屋頂上", ["清晨", "正午", "日落"], 2),
		_press("天色停住了，站進鐘前影框", "拍落日"),
	])
	_add("toy", "explore-2", "toy:blocks", "積木街", "積木怪獸", 13, [
		_stack("接起三塊積木，選擇下一塊的方向"),
		_press("小怪獸也想看成品", "點亮展示桌"),
	])
	_add("toy", "explore-3", "game-072", "音盒補拍", "音樂盒轉圈", 14, [
		_pump("替音樂盒轉兩圈發條", "上發條", 2),
		_align("轉動底座，讓舞者望向鏡頭", -2),
		_press("正好趕上最後一拍", "按底座快門"),
	])
	_add("toy", "quest-2", "game-067", "木偶牽線", "巨熊的空位", 37, [
		_press("巨熊在紙上畫了一隻繫藍緞帶的小熊", "查看輪廓"),
		_pick("向展示架借一位合照夥伴", ["紅蝴蝶結", "藍緞帶", "綠圍巾"], 1),
		_pick("把小熊安置在巨熊旁邊", ["靠肩", "抱高", "碰碰鼻子"]),
	])

	_add("garden", "explore-1", "garden:louvers", "日照窗", "葉背藏表情", 15, [
		_press("葉脈的背面好像有兩個小酒窩", "翻開葉片"),
		_pick("和葉子一起做個表情", ["微笑", "眨眼", "驚喜"]),
		_press("留住你們的表情", "按鏡前快門"),
	])
	_add("garden", "explore-2", "garden:wetland", "濕地床", "蘑菇路燈", 16, [
		_pump("推亮菇傘底下的小燈", "推亮度桿", 3),
		_pick("選一種喜歡的光線拍照", ["螢光", "月光", "晚霞"]),
	])
	_add("garden", "explore-3", "garden:vine", "藤蔓層", "玻璃上的留言", 17, [
		_trail("在霧玻璃上畫一筆，也能用方向鍵畫"),
		_press("霧還沒散，趕快把這一筆留下來", "保存筆跡"),
	])
	_add("garden", "quest-2", "garden:buds", "夜芽庭", "晚安還是晚飯", 38, [
		_press("螢火蟲排成了「晚飯」，難怪大家又餓了", "關上遮光簾"),
		_align("挪一盞燈，把「飯」的輪廓補成「安」", 2),
		_press("晚安，螢火蟲", "預覽夜色"),
	])

	_add("hotel", "explore-1", "game-087", "回聲鑰匙", "幽靈門牌", 18, [
		_press("翻開門牌，看看房客留下的符號", "翻門牌"),
		_pick("替房間選一面門牌", ["請勿打擾", "歡迎敲門"]),
		_press("門鈴只會響給相機聽", "按門鈴"),
	])
	_add("hotel", "explore-2", "hotel:corridor", "折頁走廊", "樓梯肖像眨眼", 19, [
		_align("轉動肖像的眼睛，讓它看向樓梯拍照墊", -2),
		_catch("肖像看過來時站上拍照墊", "眨眼合拍"),
	])
	_add("hotel", "explore-3", "hotel:dream", "夢境客房", "床單變裝", 20, [
		_press("試衣鏡旁的床單剛晾好", "披上床單"),
		_pick("挑一張嚇不到人的鬼臉", ["睡眼惺忪", "吐舌頭", "好驚訝"]),
		_press("床單底下的鞋子露出來了", "拍變裝照"),
	])
	_add("hotel", "quest-1", "game-096", "晚安拍枕", "鬼也會賴床", 39, [
		_press("左房請勿打擾，右房指定輕聲叫醒", "讀服務牌"),
		_pick("替右房的住客選一種柔和鈴聲", ["大鼓", "小風鈴", "銅鑼"], 1),
		_pump("輕敲兩下，掛回早餐牌", "敲門", 2),
	])
	_add("hotel", "quest-2", "hotel:lost", "失物室", "失物不想分開", 40, [
		_press("行李箱上寫著『海砂』，圍巾上也是", "核對姓名"),
		_align("把圍巾移到海砂的行李格", 1),
		_press("這下它們可以一起等了", "掛等候牌"),
	])

	_add("sky", "explore-1", "sky:photo", "雲霄攝影點", "雲朵像什麼", 21, [
		_pick("挑一片觀景鏡輪廓", ["奶油", "粉紅棉花", "藍莓冰"]),
		_align("挪動鏡頭，讓雲貓鑽進輪廓", 2),
		_press("尾巴也進來了", "拍雲貓"),
	])
	_add("sky", "explore-2", "game-104", "繩橋共振", "彩虹留言橋", 22, [
		_pick("在安全展示橋上踩亮一塊色板", ["日落紅", "薄荷綠", "晴空藍"]),
		_press("橋記住了你的腳印", "按橋端開關"),
	])
	_add("sky", "explore-3", "sky:balloon", "浮島步道", "風鈴慢慢唱", 23, [
		_align("轉開避風罩，給風留一道縫", -1),
		_pick("試試今天的風適合哪個音", ["低音", "中音", "高音"]),
		_press("最後一聲還在雲裡", "拍風鈴"),
	])
	_add("sky", "quest-1", "sky:kites", "風箏台", "帽子搭風便車", 41, [
		_press("風向旗朝上，票票的帽子一直飛過頭", "查看風旗"),
		_pick("接取台在下方，改變風扇方向", ["往上", "往下", "往左"], 1),
		_catch("帽子飄到接取台時放下網子", "替票票接帽"),
	])
	_add("sky", "quest-2", "game-106", "落星接網", "野餐座位會飄走", 42, [
		_press("糖姨的雲椅壓了餐籃，另一邊卻飛起來了", "試放餐籃"),
		_align("移動兩張雲椅的配重，讓橫桿保持水平", -2),
		_press("餐籃不會再滑走了", "請糖姨入座"),
	])

	_add("cinema", "explore-1", "game-120", "紅毯即興", "巨星手印", 24, [
		_pick("挑一種手印顏色", ["金箔", "玫瑰", "青瓷"]),
		_pump("指尖到掌心都要印進去", "壓印", 3),
		_press("手心的紋路也留住了", "拍紀念照"),
	])
	_add("cinema", "explore-2", "cinema:flats", "布景街", "海報裡的你", 25, [
		_press("轉開海報上的臉孔板", "轉動面板"),
		_pick("選一張主演海報", ["喜劇", "冒險"]),
		_press("站到腳印上，抬頭看鏡頭", "拍海報"),
	])
	_add("cinema", "explore-3", "cinema:projector", "放映館", "片尾自己的名字", 26, [
		_credit("留下暱稱，也能直接選用「島上旅人」"),
		_press("最後一行是你的名字", "播放片尾"),
		_press("等字幕走完，燈才亮起", "保存片尾"),
	])
	_add("cinema", "quest-1", "cinema:crane", "攝影台", "最佳跌倒獎", 43, [
		_press("小角的分鏡是跌倒、爬起、鞠躬", "喊開拍"),
		_notes("照分鏡演出，跌倒、爬起、鞠躬", ["爬起", "跌倒", "鞠躬"], [1, 0, 2]),
		_pick("挑一個片名，將獎頒給小角", ["尾巴先著地", "我與地板", "滑倒三次"]),
	])
	_add("cinema", "quest-2", "game-113", "定格小怪", "第一次開園的空位", 44, [
		_press("舊照片裡，幕幕的臉被一片布景擋住了", "打開老底片"),
		_align("拖動投影遮罩，讓幕幕露出臉", 2),
		_press("所有人往中間靠一點", "定時重拍"),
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
