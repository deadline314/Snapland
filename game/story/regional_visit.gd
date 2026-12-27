extends RefCounted
## Authored visits register through stable story, interaction and collection IDs.

const NIGHTMARKET := "nightmarket"
const NIGHTMARKET_POINT := "nightmarket:story"
const NIGHTMARKET_PHOTO := "photo-nightmarket-story-1"
const CIRCUS := "circus"
const CIRCUS_POINT := "circus:story"
const CIRCUS_PHOTO := "photo-circus-story-1"
const TOY := "toy"
const TOY_POINT := "toy:story"
const TOY_PHOTO := "photo-toy-story-1"
const GARDEN := "garden"
const GARDEN_POINT := "garden:story"
const GARDEN_PHOTO := "photo-garden-story-1"
const VISITS := {
	"harbor": {
		"id": "photo-harbor-story-1", "point": "harbor:story", "host": "阿浪",
		"anchor": "harbor:ferry:shore", "spot": "岸邊渡船", "art": 1,
		"title": "第二聲汽笛", "instructions": "到潮汐碼頭岸邊的渡船旁邊，按 R 找阿浪。",
		"saved_notice": "潮汐碼頭報到完成，合照收進拍貼本了。",
		"lines": [
			{"speaker": "阿浪", "text": "噓，我在錄汽笛，廣播要用的。"},
			{"speaker": "主角", "text": "剛剛有響兩聲。"},
			{"speaker": "阿浪", "text": "第一聲是老鍾的船。第二聲每天都有，可是沒有人去拉。"},
			{"speaker": "阿浪", "text": "停電那天晚上我問總控，船要不要開。總控回我，等一下。"},
			{"speaker": "主角", "text": "然後呢？"},
			{"speaker": "阿浪", "text": "然後我就等到天亮啊……好了，來拍照，右邊那顆鏡頭你不要看。"},
		],
	},
	"candy": {
		"id": "photo-candy-story-1", "point": "candy:story", "host": "小角",
		"anchor": "candy:info:workbench", "spot": "材料工作台", "art": 8,
		"title": "多泡的那一杯", "instructions": "到糖果工廠的材料工作台，按 R 找小角。",
		"saved_notice": "糖果工廠報到完成，合照收進拍貼本了。",
		"lines": [
			{"speaker": "小角", "text": "那杯不要碰。糖姨每天晚上都多泡一杯，說是要給值班的。"},
			{"speaker": "主角", "text": "值班的人是誰？"},
			{"speaker": "小角", "text": "不知道，停電那晚之後就沒有來拿過。黑咖啡加三顆糖，噁心死了。"},
			{"speaker": "主角", "text": "加三顆剛剛好啊。"},
			{"speaker": "小角", "text": "……你喝了。你怎麼就喝下去了？"},
			{"speaker": "小角", "text": "快點拍照。拍完就當我們兩個都沒有來過。"},
		],
	},
	"hotel": {
		"id": "photo-hotel-story-1", "point": "hotel:story", "host": "票票",
		"anchor": "hotel:bell", "spot": "櫃檯服務鈴", "art": 18,
		"title": "907 的手", "instructions": "到幽幽旅館櫃檯的服務鈴，按 R 找票票。",
		"saved_notice": "幽幽旅館報到完成，合照收進拍貼本了。",
		"lines": [
			{"speaker": "票票", "text": "春姨要打掃 907。阿福說那間門已經七年打不開了。"},
			{"speaker": "主角", "text": "是用這塊板子開嗎？"},
			{"speaker": "票票", "text": "那間是值班宿舍，只認值班的人的手。你不要——"},
			{"speaker": "主角", "text": "它亮了。"},
			{"speaker": "票票", "text": "……你手上是沾到什麼東西？"},
			{"speaker": "票票", "text": "先拍照。有人問，你就說門是春姨打掃到一半自己開的。"},
		],
	},
	"sky": {
		"id": "photo-sky-story-1", "point": "sky:story", "host": "阿浪",
		"anchor": "sky:wheel", "spot": "摩天輪", "art": 22,
		"title": "沒關燈的窗", "instructions": "到雲端遊樂場的摩天輪，按 R 找阿浪。",
		"saved_notice": "雲端遊樂場報到完成，合照收進拍貼本了。",
		"lines": [
			{"speaker": "阿浪", "text": "最高那節車廂你不要看。那個燈七年沒有熄過，高仔去修車都不敢敲門。"},
			{"speaker": "阿浪", "text": "你看塔那邊好了。總控的窗戶也亮著，可是位子上沒有人。"},
			{"speaker": "主角", "text": "有綠色窗簾的那間嗎？"},
			{"speaker": "阿浪", "text": "……從這裡看過去，那就只是一個白點。"},
			{"speaker": "阿浪", "text": "是誰跟你說窗簾是綠色的？"},
			{"speaker": "主角", "text": "先拍照吧，這裡風好大。"},
		],
	},
	"cinema": {
		"id": "photo-cinema-story-1", "point": "cinema:story", "host": "小角",
		"anchor": "cinema:carpet", "spot": "紅毯", "art": 26,
		"title": "少一張臉", "instructions": "到星光影城的紅毯，按 R 找小角。",
		"saved_notice": "星光影城報到完成，合照收進拍貼本了。",
		"lines": [
			{"speaker": "小角", "text": "這張是開幕那天的合照，露露把它壓在抽屜最底下。說是有十個人，你數一下有幾張臉。"},
			{"speaker": "主角", "text": "只有九張。"},
			{"speaker": "小角", "text": "少的那個人在幫大家拍照。他的影子有拍到，你看他手上那台相機。"},
			{"speaker": "主角", "text": "鏡頭旁邊有一道刮痕。"},
			{"speaker": "小角", "text": "你那台也有耶……你那台是二手的齁？一定是二手的。"},
			{"speaker": "小角", "text": "你過來站好。這次不准再躲在鏡頭後面了。"},
		],
	},
	NIGHTMARKET: {
		"id": NIGHTMARKET_PHOTO,
		"point": NIGHTMARKET_POINT,
		"host": "阿浪",
		"saved_notice": "霓虹夜市報到完成，合照收進拍貼本了。",
		"title": "七年前寄的包裹",
		"instructions": "到夜市入口找阿浪，在燈牌下面合照。",
		# 阿浪 shouts for a parcel, the whole street hears a debt collector and ducks;
		# the slip he then reads out is the player's own, posted seven years ago.
		"lines": [
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"frame": "announcer", "zoom": 0.55, "action": "greet", "emote": "!", "hold": 1.0}},
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"emote": "…", "hold": 1.0}},
			{"speaker": "阿浪", "text": "我喊『來收件』，他們聽成『來收帳』，整條街的人都趴下去了。", "cue": {"emote": "sweat"}},
			{"speaker": "主角", "text": "阿龍到現在還蹲在烤台底下。", "cue": {"frame": "two", "zoom": 0.7, "emote": "♪", "emote_on": "player"}},
			{"speaker": "阿浪", "text": "小安有一張單子送不出去。是一台相機，七年前寄的，指定今年才能送到。", "cue": {"frame": "announcer", "zoom": 0.6, "prop": "note"}},
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"prop": "none", "emote": "!?", "hold": 1.0}},
			{"speaker": "阿浪", "text": "簽名的『7』中間有畫一槓，跟你的報到單一模一樣……算了，看鏡頭啦。", "cue": {"frame": "two", "zoom": 0.75, "action": "greet"}},
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"frame": "two", "zoom": 0.8, "emote": "♪", "hold": 0.9}},
		],
	},
	CIRCUS: {
		"id": CIRCUS_PHOTO,
		"point": CIRCUS_POINT,
		"host": "小角",
		"saved_notice": "馬戲團報到完成，合照收進拍貼本了。",
		"title": "倒影多戴了臂章",
		"instructions": "到馬戲團入口找小角，在帳篷裡面合照。",
		# The reflection bows first; 小角, who never had one, notices a beat late.
		"lines": [
			{"speaker": "小角", "text": "", "pantomime": true, "cue": {"frame": "imp", "zoom": 0.55, "action": "greet", "action_on": "imp_mirror", "hold": 1.3}},
			{"speaker": "小角", "text": "", "pantomime": true, "cue": {"emote": "!?", "hold": 0.9}},
			{"speaker": "小角", "text": "……有照出來耶。我以前站在這裡，鏡子裡面什麼都沒有。", "cue": {"action": "greet", "emote": "sweat"}},
			{"speaker": "主角", "text": "你的倒影比你還有禮貌。", "cue": {"frame": "two", "zoom": 0.7}},
			{"speaker": "小角", "text": "笑屁喔。你的倒影左手有戴臂章，你又沒有戴……欸，你幹嘛遮起來？", "cue": {"frame": "imp", "zoom": 0.6, "exit": "imp_mirror"}},
			{"speaker": "小角", "text": "", "pantomime": true, "cue": {"frame": "two", "zoom": 0.8, "emote": "♪", "hold": 0.9}},
		],
	},
	TOY: {
		"id": TOY_PHOTO,
		"point": TOY_POINT,
		"host": "阿浪",
		"saved_notice": "玩具城報到完成，合照收進拍貼本了。",
		"title": "不報的第四站",
		"instructions": "到玩具城入口東側找阿浪，在車站前面合照。",
		# 阿浪 faces the wrong way, notices a beat late, and turns back.
		"lines": [
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"frame": "announcer", "zoom": 0.55, "turn": "announcer", "emote": "?", "hold": 1.1}},
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"emote": "!", "hold": 0.7}},
			{"speaker": "阿浪", "text": "欸，它剛剛報完第三站就報第五站。那第四站咧？", "cue": {"emote": "sweat"}},
			{"speaker": "主角", "text": "你怎麼一直看後面？", "cue": {"frame": "two", "zoom": 0.7}},
			{"speaker": "阿浪", "text": "停電那天晚上，車就停在第四站，上面有 47 個人……咦，兵兵幹嘛對你敬禮？", "cue": {"frame": "announcer", "zoom": 0.6, "prop": "bell", "emote": "!?"}},
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"frame": "two", "zoom": 0.8, "emote": "♪", "hold": 0.9}},
		],
	},
	GARDEN: {
		"id": GARDEN_PHOTO,
		"point": GARDEN_POINT,
		"host": "票票",
		"saved_notice": "溫室報到完成，合照收進拍貼本了。",
		"title": "312 個花盆",
		"instructions": "到日照窗東南側找票票，在植床前面合照。",
		# 票票 holds up a numbered leaf tag, then has nowhere to put it; the count of
		# air rations gets a held pause before it.
		"lines": [
			{"speaker": "票票", "text": "", "pantomime": true, "cue": {"frame": "ticket", "zoom": 0.55, "action": "greet", "prop": "leaf_seat", "emote": "♪", "hold": 1.1}},
			{"speaker": "票票", "text": "", "pantomime": true, "cue": {"emote": "…", "hold": 0.9}},
			{"speaker": "票票", "text": "阿苔叫我來數花盆。總共 312 個，沒有一個有寫名字。", "cue": {"emote": "sweat"}},
			{"speaker": "主角", "text": "那是誰澆的水？", "cue": {"frame": "two", "zoom": 0.7, "emote": "?", "emote_on": "player"}},
			{"speaker": "票票", "text": "大家都有來澆，可是問誰都說沒有。停電那晚的空氣只夠 892 個人用。", "cue": {"frame": "ticket", "zoom": 0.6, "prop": "none", "hold": 0.5}},
			{"speaker": "票票", "text": "", "pantomime": true, "cue": {"frame": "two", "zoom": 0.8, "emote": "♪", "hold": 0.9}},
		],
	},
}

static func point_id(region: String) -> String:
	return str(VISITS.get(region, {}).get("point", ""))

static func host_name(region: String) -> String:
	return str(VISITS.get(region, {}).get("host", ""))

static func saved_notice(region: String) -> String:
	return str(VISITS.get(region, {}).get("saved_notice", ""))

static func photo_id(region: String) -> String:
	return str(VISITS.get(region, {}).get("id", ""))

static func title(region: String) -> String:
	return str(VISITS.get(region, {}).get("title", ""))

static func lines(region: String) -> Array:
	return VISITS.get(region, {}).get("lines", [])

static func entry(region: String) -> Dictionary:
	var visit: Dictionary = VISITS.get(region, {})
	if visit.is_empty():
		return {}
	return {"id": visit.id, "title": visit.title, "instructions": visit.instructions, "story_region": region}
