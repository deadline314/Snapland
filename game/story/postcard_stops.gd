extends RefCounted
## Supplementary actions on existing walkable landmarks. An anchor's normal
## interaction always stays on E. Neither its label nor its coordinates identify
## a reward. These IDs must survive moving an attraction or renaming a district.
const Visit = preload("res://game/story/regional_visit.gd")
const Routes = preload("res://game/core/region_routes.gd")
const TYPES := {"explore":"探索", "quest":"工作", "story":"合照"}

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
		"instructions": "%s · %s 按 R，%s。" % [Routes.title(region), spot, str(steps[0].prompt).trim_suffix("。")],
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
		dialogue.append(_press("靠過來一點。三、二、一。", "合照"))
		_add(region, "story-1", visit.anchor, visit.spot, visit.title, visit.art, dialogue)

	_add("harbor", "explore-1", "harbor:tide", "潮汐鐘", "沖不掉的臉", 0, [
		_pump("拉把手，把水全部放掉", "拉一下", 3),
		_press("沙子上有一張臉。是阿湧畫的，七年都沒有被沖掉", "按快門"),
	])
	_add("harbor", "explore-2", "game-021", "敲殼對暗號", "老鍾報平安", 1, [
		_notes("三支船笛，低、中、高各吹一次", ["低", "中", "高"], [0, 1, 2]),
		_notes("老鍾報平安都是吹低、高、低。你照著吹", ["低", "中", "高"], [0, 2, 0]),
	])
	_add("harbor", "explore-3", "harbor:info:lighthouse", "燈塔水路", "水裡那盞燈", 2, [
		_align("轉動反光板，讓塔尖對準水面上的記號", 2),
		_press("余伯叫你手不要抖。這片玻璃他一個月才擦一次", "拍倒影"),
	])
	_add("harbor", "quest-1", "game-023", "偷三根羽毛", "阿湧的傘", 30, [
		_press("阿浪說，這隻海鷗只認阿湧那把傘", "撐傘"),
		_align("移動傘的影子，把海鷗引到空的欄杆上", -2),
		_catch("牠在找人。等牠的頭進到黃框就拍", "拍海鷗"),
	])
	_add("harbor", "quest-2", "game-013", "浪縫運貨", "便當船靠岸", 31, [
		_pick("水一直往右邊推，選一下閘門要扳到哪邊", ["順流", "往左", "關緊"], 1),
		_align("慢慢來。撞到了要賠老鍾三萬", 1),
		_press("票票筷子都拿好了，還說她不餓", "放下小橋"),
	])

	_add("candy", "explore-1", "game-029", "刻一把齒輪", "巧克力鬍子", 3, [
		_pick("挑一副鬍子，看系統還認不認得你", ["牛奶", "覆盆莓", "薄荷"]),
		_pump("壓兩下，等巧克力變硬", "壓印", 2),
		_press("不要舔。舔了就算試吃，要扣十五塊", "拍鬍子"),
	])
	_add("candy", "explore-2", "game-034", "紙機偷渡", "沒鏡頭的角落", 4, [
		_align("轉動糖紙，把兩道光疊在同一個地方", -2),
		_press("整個工廠只有這個角落沒有裝鏡頭", "踩拍照墊"),
	])
	_add("candy", "explore-3", "game-035", "泵氣升降梯", "阿豆要一顆心", 5, [
		_pick("阿豆要愛心的，幫他挑對模具", ["月牙", "圓圈", "愛心"], 2),
		_pump("慢慢吹。阿豆說他沒有要送給誰", "吹氣", 3),
	])
	_add("candy", "quest-1", "game-026", "脫模計件", "糖跟鹽貼反了", 32, [
		_press("糖姨吃過，左邊那罐是糖，標籤卻寫鹽", "檢查兩罐"),
		_pick("趁品管還沒來，把標籤貼回去", ["左鹽右糖", "左糖右鹽"], 1),
		_pick("這一批已經是鹹的了，要取什麼名字來賣？", ["海味限定", "瑕疵特價", "甜得正鹹"]),
	])
	_add("candy", "quest-2", "candy:info:pipes", "糖漿管道", "這箱不能出貨", 33, [
		_catch("有一箱在打呼。等它到檢查燈下面，就把輸送帶停掉", "暫停"),
		_pick("箱子露出一條尾巴，要送去哪裡？", ["出貨口", "休息區", "糖漿槽"], 1),
		_pump("敲兩下。裡面的人說他沒有在睡覺", "輕敲", 2),
	])

	_add("nightmarket", "explore-1", "nightmarket:shelter", "雨棚巷", "水裡比較亮", 6, [
		_pump("把水盤倒滿，倒影才會清楚", "加水", 3),
		_align("移動鏡子，接住燈籠的倒影", 2),
		_press("水裡那盞比上面那盞還亮，因為上面在省電", "拍水光"),
	])
	_add("nightmarket", "explore-2", "nightmarket:trade", "攤街燈牌", "金伯的籤筒", 7, [
		_pick("抽一支籤。不準也不會退錢", ["紅籤", "青籤", "金籤"]),
		_press("籤上寫著：哪一種麵最怕拍照？", "翻到背面"),
		_press("「不見麵。」金伯自己笑到咳嗽", "按笑臉鈕"),
	])
	_add("nightmarket", "explore-3", "game-038", "顧三支串", "影子也要付錢", 8, [
		_align("移動紙偶，讓影子咬到鯛魚燒", -1),
		_press("影子咬了一口。阿龍還是要算你四十塊", "按燈座快門"),
	])
	_add("nightmarket", "quest-1", "nightmarket:signs", "招牌維修台", "章魚少一條腿", 34, [
		_press("阿浪數了兩次，這隻章魚只剩七條腿", "對照招牌"),
		_align("把燈管轉到缺腿的那個位置", -2),
		_pick("挑一個顏色，先亮亮看", ["橘子汽水", "莓果冰沙", "薄荷蘇打"]),
	])
	_add("nightmarket", "quest-2", "nightmarket:rooftop", "屋頂餐桌", "票票的公務餐", 35, [
		_press("票票站了十分鐘，還沒決定要點什麼", "問票票"),
		_pick("「我要咬起來很大聲的，大聲到聽不見廣播的那種。」", ["豆花", "蒸蛋", "炸蝦"], 2),
		_pick("這餐要報帳，品名要怎麼寫？", ["文具", "電池", "就寫炸蝦"]),
	])

	_add("circus", "explore-1", "circus:mirrors", "鏡廊", "照出來不像你", 9, [
		_pick("老霍說，調到腳可以跨過三張椅子", ["大頭", "長腿", "寬肩"], 1),
		_press("踩在腳印上。照出來不像你，這樣才安全", "拍長腿照"),
	])
	_add("circus", "explore-2", "game-053", "帽裡掏貨", "阿土的帽子", 10, [
		_notes("照阿土的順序來：升、轉、落", ["轉帽", "落帽", "升帽"], [2, 0, 1]),
	])
	_add("circus", "explore-3", "circus:auditorium", "觀眾席", "紙的也算人頭", 11, [
		_press("椅背後面有人。……喔，是紙做的", "翻起紙偶"),
		_pick("團長規定客滿才可以開演。挑一個最吵的", ["打盹", "吹氣", "鼓掌"], 2),
		_press("這樣也算一個人。可以敲鈴了", "敲座位鈴"),
	])
	_add("circus", "quest-2", "game-060", "絲帶轉圈", "花又噴反了", 36, [
		_press("上次花全部噴在票票頭上，她掃了三個小時", "試放紙花"),
		_align("把噴口對準台上的星號", 2),
		_catch("她走到星號就敲鈴。不要讓她看到你", "敲鈴撒花"),
	])

	_add("toy", "explore-1", "toy:tower", "發條鐘樓", "提早五分鐘下班", 12, [
		_pick("把時鐘轉到太陽下山", ["清晨", "正午", "日落"], 2),
		_press("鐘停住了。順子可以提早五分鐘下班", "拍落日"),
	])
	_add("toy", "explore-2", "toy:blocks", "積木街", "缺一隻腳", 13, [
		_stack("接三塊積木，選下一塊要放哪邊"),
		_press("還是缺一隻腳。阿鎚說這隻很像他", "點亮展示桌"),
	])
	_add("toy", "explore-3", "game-072", "補缺的音", "轉兩圈就好", 14, [
		_pump("轉兩圈就好，轉第三圈發條會斷", "上發條", 2),
		_align("轉動底座，讓她看著鏡頭", -2),
		_press("只剩最後一拍了，快按", "按底座快門"),
	])
	_add("toy", "quest-2", "game-067", "線控木偶", "巨熊的空位", 37, [
		_press("巨熊畫了一隻小熊，身上綁著藍緞帶", "查看輪廓"),
		_pick("架子上有三隻，牠要找的是哪一隻？", ["紅蝴蝶結", "藍緞帶", "綠圍巾"], 1),
		_pick("要怎麼擺？牠已經等七年了", ["靠肩", "抱高", "碰碰鼻子"]),
	])

	_add("garden", "explore-1", "garden:louvers", "日照窗", "葉子背面有張臉", 15, [
		_press("葉子背面有兩個洞，看起來很像一張臉", "翻開葉片"),
		_pick("跟它做一樣的表情", ["微笑", "眨眼", "驚喜"]),
		_press("小竹說這片葉子明天就要剪掉", "按鏡前快門"),
	])
	_add("garden", "explore-2", "garden:wetland", "濕地床", "哪種光比較不像病人", 16, [
		_pump("推三下，蘑菇燈才會亮", "推亮度桿", 3),
		_pick("哪一種光照起來臉色比較好？", ["螢光", "月光", "晚霞"]),
	])
	_add("garden", "explore-3", "garden:vine", "藤蔓層", "霧底下的字", 17, [
		_trail("玻璃起霧了，在上面畫一筆。用方向鍵也可以"),
		_press("底下還有以前寫的字。快點拍，霧要散掉了", "保存筆跡"),
	])
	_add("garden", "quest-2", "garden:buds", "夜芽庭", "晚安還是晚飯", 38, [
		_press("螢火蟲排成「晚飯」。蜜姊已經三天沒有吃飯了", "關上遮光簾"),
		_align("移動一盞燈，把「飯」改成「安」", 2),
		_press("好了。蜜姊要看到這個才肯去睡覺", "先看一下晚上"),
	])

	_add("hotel", "explore-1", "game-087", "轉圈門鎖", "門牌背面", 18, [
		_press("把門牌翻過來，背面有人畫了記號", "翻門牌"),
		_pick("阿福應該掛哪一面？", ["請勿打擾", "歡迎敲門"]),
		_press("按一下門鈴。裡面七年沒有人應門了", "按門鈴"),
	])
	_add("hotel", "explore-2", "hotel:corridor", "折頁走廊", "肖像裡有鏡頭", 19, [
		_align("把眼珠轉到樓梯那塊墊子的方向", -2),
		_catch("等它看過來再踩。鏡頭就藏在眼睛裡面", "眨眼合拍"),
	])
	_add("hotel", "explore-3", "hotel:dream", "夢境客房", "清場機不抓床單", 20, [
		_press("這是春姨剛晾好的床單，先借來用一下", "披上床單"),
		_pick("挑一張臉，不要讓清場機認出來", ["睡眼惺忪", "吐舌頭", "好驚訝"]),
		_press("鞋子露出來了。算了，直接拍吧", "拍變裝照"),
	])
	_add("hotel", "quest-1", "game-096", "枕頭點名", "右房請小聲", 39, [
		_press("左邊那間不要吵。右邊那間寫：小聲叫我", "讀服務牌"),
		_pick("挑一個不會嚇到他的", ["大鼓", "小風鈴", "銅鑼"], 1),
		_pump("敲兩下門，掛好早餐牌就快走", "敲門", 2),
	])
	_add("hotel", "quest-2", "hotel:lost", "失物室", "海砂的行李", 40, [
		_press("箱子上寫『海砂』，圍巾上也寫『海砂』", "核對姓名"),
		_align("都是同一個人的，放回同一格", 1),
		_press("春姨說，人還沒有來領就不准丟", "掛等候牌"),
	])

	_add("sky", "explore-1", "sky:photo", "雲霄攝影點", "小米說像狗", 21, [
		_pick("挑一片鏡片", ["奶油", "粉紅棉花", "藍莓冰"]),
		_align("移動鏡頭，把那朵像貓的雲套進框裡", 2),
		_press("小米說像狗。不要理她", "拍雲貓"),
	])
	_add("sky", "explore-2", "game-104", "踩穩吊橋", "橋記得體重", 22, [
		_pick("踩一塊看看，橋會量你的體重", ["日落紅", "薄荷綠", "晴空藍"]),
		_press("橋說你比上次輕了兩公斤", "按橋端開關"),
	])
	_add("sky", "explore-3", "sky:balloon", "浮島步道", "高仔聽風", 23, [
		_align("把擋風罩轉開，留一條縫", -1),
		_pick("高仔都靠這個聽風。幫他選一個音", ["低音", "中音", "高音"]),
		_press("還有在響，今天可以上工", "拍風鈴"),
	])
	_add("sky", "quest-1", "sky:kites", "風箏台", "那頂帽子要賠", 41, [
		_press("風一直往上吹，票票的帽子下不來", "查看風旗"),
		_pick("接帽子的台子在下面，風扇要轉哪邊？", ["往上", "往下", "往左"], 1),
		_catch("帽子到台子就撒網。那頂弄丟了要賠公司", "替票票接帽"),
	])
	_add("sky", "quest-2", "game-106", "接墜落物", "糖姨坐五分鐘", 42, [
		_press("糖姨把餐籃放下去，椅子另一頭就飛起來了", "試放餐籃"),
		_align("移動配重，把橫桿弄平", -2),
		_press("平了。糖姨說她只坐五分鐘", "請糖姨坐下"),
	])

	_add("cinema", "explore-1", "game-120", "紅毯替身", "手印歸公司", 24, [
		_pick("挑一個顏色，合約上要蓋手印", ["金箔", "玫瑰", "青瓷"]),
		_pump("整個手掌貼上去，壓三下", "壓印", 3),
		_press("指紋以後就是公司的了。拍一張自己留著", "拍紀念照"),
	])
	_add("cinema", "explore-2", "cinema:flats", "布景街", "哪部片缺人", 25, [
		_press("把海報上主角的臉轉開", "轉動面板"),
		_pick("哪一部片缺主角？", ["喜劇", "災難"]),
		_press("把臉湊進去。不要笑，他們真的會拿去用", "拍海報"),
	])
	_add("cinema", "explore-3", "cinema:projector", "放映館", "字最小的那行", 26, [
		_credit("寫下你的名字。不寫就會印「臨時工」"),
		_press("你的名字排在最後一行，字最小", "播放片尾"),
		_press("沒有人在看片尾。你等它跑完", "保存片尾"),
	])
	_add("cinema", "quest-1", "cinema:crane", "攝影台", "替身請假", 43, [
		_press("阿摔請假，小角來代班：跌倒、爬起、鞠躬", "喊開拍"),
		_notes("照順序來：跌倒、爬起、鞠躬", ["爬起", "跌倒", "鞠躬"], [1, 0, 2]),
		_pick("獎座上要刻片名，快想一個", ["尾巴先著地", "我與地板", "滑倒三次"]),
	])
	_add("cinema", "quest-2", "game-113", "擺弄替身", "開幕那天，誰被擋住", 44, [
		_press("開幕那天的底片，有一個人被布景擋住了", "打開老底片"),
		_align("移開遮板，看看是誰的臉", 2),
		_press("是團長。門口那個人，借的就是他的臉", "定時重拍"),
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
