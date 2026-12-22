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
		"title": "第二聲汽笛", "instructions": "潮汐碼頭岸邊渡船，按 R 找阿浪。",
		"saved_notice": "潮汐碼頭報到完成，合照入冊。",
		"lines": [
			{"speaker": "阿浪", "text": "噓。在錄汽笛，廣播要用的。"},
			{"speaker": "主角", "text": "剛剛響了兩聲。"},
			{"speaker": "阿浪", "text": "一聲是老鍾的船。第二聲每天都有，沒人拉。"},
			{"speaker": "阿浪", "text": "那晚我問總控，船開不開。總控回我，等一下。"},
			{"speaker": "主角", "text": "然後呢？"},
			{"speaker": "阿浪", "text": "然後我等到天亮啊。……拍照，右邊那顆鏡頭別看。"},
		],
	},
	"candy": {
		"id": "photo-candy-story-1", "point": "candy:story", "host": "小角",
		"anchor": "candy:info:workbench", "spot": "材料工作台", "art": 8,
		"title": "多泡的那一杯", "instructions": "糖果工廠材料工作台，按 R 找小角。",
		"saved_notice": "糖果工廠報到完成，合照入冊。",
		"lines": [
			{"speaker": "小角", "text": "那杯別碰。糖姨每晚多泡一杯，說給值班的。"},
			{"speaker": "主角", "text": "值班的是誰？"},
			{"speaker": "小角", "text": "不知道，那晚之後沒來拿過。黑的，三顆糖，噁心死了。"},
			{"speaker": "主角", "text": "三顆剛好。"},
			{"speaker": "小角", "text": "……你喝了。你怎麼喝了？"},
			{"speaker": "小角", "text": "快拍。拍完我們兩個都沒來過。"},
		],
	},
	"hotel": {
		"id": "photo-hotel-story-1", "point": "hotel:story", "host": "票票",
		"anchor": "hotel:bell", "spot": "櫃檯服務鈴", "art": 18,
		"title": "907 的手", "instructions": "幽幽旅館櫃檯服務鈴，按 R 找票票。",
		"saved_notice": "幽幽旅館報到完成，合照入冊。",
		"lines": [
			{"speaker": "票票", "text": "春姨要打掃 907。阿福說那間打不開，七年了。"},
			{"speaker": "主角", "text": "用這塊板子開？"},
			{"speaker": "票票", "text": "值班宿舍，只認值班的手。你別——"},
			{"speaker": "主角", "text": "亮了。"},
			{"speaker": "票票", "text": "……你手上沾了什麼？"},
			{"speaker": "票票", "text": "拍照。門是春姨打掃到一半自己開的，記住了。"},
		],
	},
	"sky": {
		"id": "photo-sky-story-1", "point": "sky:story", "host": "阿浪",
		"anchor": "sky:wheel", "spot": "摩天輪", "art": 22,
		"title": "沒關燈的窗", "instructions": "雲端遊樂場摩天輪，按 R 找阿浪。",
		"saved_notice": "雲端遊樂場報到完成，合照入冊。",
		"lines": [
			{"speaker": "阿浪", "text": "最高那節別看。燈七年沒熄，高仔修車都不敢敲門。"},
			{"speaker": "阿浪", "text": "看塔那邊好了。總控的窗也亮著，位子沒人坐。"},
			{"speaker": "主角", "text": "綠色窗簾那間？"},
			{"speaker": "阿浪", "text": "……從這裡看，那是一個白點。"},
			{"speaker": "阿浪", "text": "誰跟你說綠的？"},
			{"speaker": "主角", "text": "拍照吧。風大。"},
		],
	},
	"cinema": {
		"id": "photo-cinema-story-1", "point": "cinema:story", "host": "小角",
		"anchor": "cinema:carpet", "spot": "紅毯", "art": 26,
		"title": "少一張臉", "instructions": "星光影城紅毯，按 R 找小角。",
		"saved_notice": "星光影城報到完成，合照入冊。",
		"lines": [
			{"speaker": "小角", "text": "開幕合照，露露壓在抽屜最底下。十個人，你數臉。"},
			{"speaker": "主角", "text": "九張。"},
			{"speaker": "小角", "text": "少的那個在拍照。影子有進來，你看他手上那台。"},
			{"speaker": "主角", "text": "鏡頭邊有一道刮痕。"},
			{"speaker": "小角", "text": "你那台也有。……二手的齁？一定是二手的。"},
			{"speaker": "小角", "text": "過來站好。這次不准躲在鏡頭後面。"},
		],
	},
	NIGHTMARKET: {
		"id": NIGHTMARKET_PHOTO,
		"point": NIGHTMARKET_POINT,
		"host": "阿浪",
		"saved_notice": "霓虹夜市報到完成，合照入冊。",
		"title": "七年前寄的包裹",
		"instructions": "到夜市入口找阿浪，燈牌下合照。",
		# 阿浪 shouts for a parcel, the whole street hears a debt collector and ducks;
		# the slip he then reads out is the player's own, posted seven years ago.
		"lines": [
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"frame": "announcer", "zoom": 0.55, "action": "greet", "emote": "!", "hold": 1.0}},
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"emote": "…", "hold": 1.0}},
			{"speaker": "阿浪", "text": "我喊『來收件』，他們聽成『來收帳』。整條街趴下去。", "cue": {"emote": "sweat"}},
			{"speaker": "主角", "text": "阿龍還蹲在烤台底下。", "cue": {"frame": "two", "zoom": 0.7, "emote": "♪", "emote_on": "player"}},
			{"speaker": "阿浪", "text": "小安這張單子送不出去。相機一台，七年前寄，指定今年到。", "cue": {"frame": "announcer", "zoom": 0.6, "prop": "note"}},
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"prop": "none", "emote": "!?", "hold": 1.0}},
			{"speaker": "阿浪", "text": "簽名的『7』中間有一槓，跟你報到單一樣。……看鏡頭啦。", "cue": {"frame": "two", "zoom": 0.75, "action": "greet"}},
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"frame": "two", "zoom": 0.8, "emote": "♪", "hold": 0.9}},
		],
	},
	CIRCUS: {
		"id": CIRCUS_PHOTO,
		"point": CIRCUS_POINT,
		"host": "小角",
		"saved_notice": "馬戲團報到完成，合照入冊。",
		"title": "倒影多戴了臂章",
		"instructions": "到馬戲團入口找小角，帳篷裡合照。",
		# The reflection bows first; 小角, who never had one, notices a beat late.
		"lines": [
			{"speaker": "小角", "text": "", "pantomime": true, "cue": {"frame": "imp", "zoom": 0.55, "action": "greet", "action_on": "imp_mirror", "hold": 1.3}},
			{"speaker": "小角", "text": "", "pantomime": true, "cue": {"emote": "!?", "hold": 0.9}},
			{"speaker": "小角", "text": "……有照出來。我以前站這裡，鏡子是空的。", "cue": {"action": "greet", "emote": "sweat"}},
			{"speaker": "主角", "text": "你倒影比你有禮貌。", "cue": {"frame": "two", "zoom": 0.7}},
			{"speaker": "小角", "text": "笑屁。你的倒影左手戴臂章，你又沒戴。……欸，幹嘛遮？", "cue": {"frame": "imp", "zoom": 0.6, "exit": "imp_mirror"}},
			{"speaker": "小角", "text": "", "pantomime": true, "cue": {"frame": "two", "zoom": 0.8, "emote": "♪", "hold": 0.9}},
		],
	},
	TOY: {
		"id": TOY_PHOTO,
		"point": TOY_POINT,
		"host": "阿浪",
		"saved_notice": "玩具城報到完成，合照入冊。",
		"title": "不報的第四站",
		"instructions": "玩具城入口東側找阿浪，車站前合照。",
		# 阿浪 faces the wrong way, notices a beat late, and turns back.
		"lines": [
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"frame": "announcer", "zoom": 0.55, "turn": "announcer", "emote": "?", "hold": 1.1}},
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"emote": "!", "hold": 0.7}},
			{"speaker": "阿浪", "text": "欸，它剛剛報完三就報五。四呢？", "cue": {"emote": "sweat"}},
			{"speaker": "主角", "text": "你怎麼一直看後面？", "cue": {"frame": "two", "zoom": 0.7}},
			{"speaker": "阿浪", "text": "停電那晚車停在四，載 47 人。……兵兵幹嘛對你敬禮？", "cue": {"frame": "announcer", "zoom": 0.6, "prop": "bell", "emote": "!?"}},
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"frame": "two", "zoom": 0.8, "emote": "♪", "hold": 0.9}},
		],
	},
	GARDEN: {
		"id": GARDEN_PHOTO,
		"point": GARDEN_POINT,
		"host": "票票",
		"saved_notice": "溫室報到完成，合照入冊。",
		"title": "312 個花盆",
		"instructions": "日照窗東南側找票票，植床前合照。",
		# 票票 holds up a numbered leaf tag, then has nowhere to put it; the count of
		# air rations gets a held pause before it.
		"lines": [
			{"speaker": "票票", "text": "", "pantomime": true, "cue": {"frame": "ticket", "zoom": 0.55, "action": "greet", "prop": "leaf_seat", "emote": "♪", "hold": 1.1}},
			{"speaker": "票票", "text": "", "pantomime": true, "cue": {"emote": "…", "hold": 0.9}},
			{"speaker": "票票", "text": "阿苔叫我來點花盆。312 個，沒有一個寫名字。", "cue": {"emote": "sweat"}},
			{"speaker": "主角", "text": "誰澆的水？", "cue": {"frame": "two", "zoom": 0.7, "emote": "?", "emote_on": "player"}},
			{"speaker": "票票", "text": "每個人都澆，每個人都說不是他。那晚的空氣只夠 892 人。", "cue": {"frame": "ticket", "zoom": 0.6, "prop": "none", "hold": 0.5}},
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
