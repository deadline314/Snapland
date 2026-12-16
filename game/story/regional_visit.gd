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
		"title": "給海鷗留一個音", "instructions": "到潮汐碼頭的岸邊渡船按 R，和阿浪合照。",
		"saved_notice": "潮汐碼頭造訪已登記，合照收進本子裡。",
		"lines": [
			{"speaker": "阿浪", "text": "抓住汽笛聲！"},
			{"speaker": "阿浪", "text": "我答應幕幕，開演前只鳴一聲。"},
			{"speaker": "主角", "text": "剛才明明有兩聲。"},
			{"speaker": "阿浪", "text": "第二聲是海鷗回的。牠連試音都到了。"},
			{"speaker": "阿浪", "text": "拍吧！把右邊空給牠，免得牠又抗議。"},
		],
	},
	"candy": {
		"id": "photo-candy-story-1", "point": "candy:story", "host": "小角",
		"anchor": "candy:info:workbench", "spot": "材料工作台", "art": 8,
		"title": "請勿食用的台詞", "instructions": "到糖果工廠的材料工作台按 R，和小角合照。",
		"saved_notice": "糖果工廠造訪已登記，合照收進本子裡。",
		"lines": [
			{"speaker": "小角", "text": "翻過餅乾看看。"},
			{"speaker": "小角", "text": "幕幕把怕忘的台詞，印在餅乾背面。"},
			{"speaker": "主角", "text": "上面怎麼只剩一個『好』？"},
			{"speaker": "小角", "text": "他念一句，我就吃一片。剛才我們排練得很順。"},
			{"speaker": "小角", "text": "快拍下來！這是最後一片了。"},
		],
	},
	"hotel": {
		"id": "photo-hotel-story-1", "point": "hotel:story", "host": "票票",
		"anchor": "hotel:bell", "spot": "櫃檯服務鈴", "art": 18,
		"title": "給空房的早安", "instructions": "到幽幽旅館的櫃檯服務鈴按 R，和票票合照。",
		"saved_notice": "幽幽旅館造訪已登記，合照收進本子裡。",
		"lines": [
			{"speaker": "票票", "text": "樓上有人在打呵欠。"},
			{"speaker": "票票", "text": "幕幕訂了十間房，睡前卻挨個跟門說晚安。"},
			{"speaker": "主角", "text": "房客呢？"},
			{"speaker": "票票", "text": "都還在路上。門先睡了，明天才有精神為他們打開。"},
			{"speaker": "票票", "text": "輕輕地，跟我拍一張早安照。"},
		],
	},
	"sky": {
		"id": "photo-sky-story-1", "point": "sky:story", "host": "阿浪",
		"anchor": "sky:wheel", "spot": "摩天輪", "art": 22,
		"title": "開場白的回音", "instructions": "到雲端遊樂場的摩天輪按 R，和阿浪合照。",
		"saved_notice": "雲端遊樂場造訪已登記，合照收進本子裡。",
		"lines": [
			{"speaker": "阿浪", "text": "聽，上面那一座車廂。"},
			{"speaker": "阿浪", "text": "幕幕搭到最高點才敢試開場白，說這樣誰都聽不見。"},
			{"speaker": "主角", "text": "那我們剛剛聽見的……"},
			{"speaker": "阿浪", "text": "是風幫他再說了一遍，連結巴都學得很像。"},
			{"speaker": "阿浪", "text": "朝風笑一下。這張是寄給他的回信。"},
		],
	},
	"cinema": {
		"id": "photo-cinema-story-1", "point": "cinema:story", "host": "小角",
		"anchor": "cinema:carpet", "spot": "紅毯", "art": 26,
		"title": "鏡頭後的空位", "instructions": "到星光影城的紅毯按 R，和小角合照。",
		"saved_notice": "星光影城造訪已登記，合照收進本子裡。",
		"lines": [
			{"speaker": "小角", "text": "等一下，先別收腳架！"},
			{"speaker": "小角", "text": "第一次開園的照片，十個人，九張臉。"},
			{"speaker": "主角", "text": "剩下的那個人呢？"},
			{"speaker": "小角", "text": "幕幕在按快門。每次說好輪流，他都跑去掌鏡。"},
			{"speaker": "小角", "text": "這回按定時。還有個空位，等他自己走進來。"},
		],
	},
	NIGHTMARKET: {
		"id": NIGHTMARKET_PHOTO,
		"point": NIGHTMARKET_POINT,
		"host": "阿浪",
		"saved_notice": "夜市造訪已登記，合照收進本子裡。",
		"title": "倒數先吃宵夜",
		"instructions": "到夜市入口找阿浪，在燈牌下合照。",
		# 阿浪 shouts the wrong word, then the market's silence lands on him; the
		# opening lines he is holding vanish with the delivery a beat later.
		"lines": [
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"frame": "announcer", "zoom": 0.55, "action": "greet", "emote": "!", "hold": 1.0}},
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"emote": "…", "hold": 1.0}},
			{"speaker": "阿浪", "text": "我把『最後一份宵夜』喊成『最後一場宵夜』，全攤都抬頭等開演。", "cue": {"emote": "sweat"}},
			{"speaker": "主角", "text": "那我先吃完，再鼓掌。", "cue": {"frame": "two", "zoom": 0.7, "emote": "♪", "emote_on": "player"}},
			{"speaker": "阿浪", "text": "幕幕倒是真的在籌備首演。他把開場白寫在點心紙上，差點跟著外送走。", "cue": {"frame": "announcer", "zoom": 0.6, "prop": "note"}},
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"prop": "none", "emote": "!?", "hold": 1.0}},
			{"speaker": "阿浪", "text": "來燈牌下合張照。等他開演，就拿這張當我們的報到照！", "cue": {"frame": "two", "zoom": 0.75, "action": "greet"}},
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"frame": "two", "zoom": 0.8, "emote": "♪", "hold": 0.9}},
		],
	},
	CIRCUS: {
		"id": CIRCUS_PHOTO,
		"point": CIRCUS_POINT,
		"host": "小角",
		"saved_notice": "馬戲團造訪已登記，合照收進本子裡。",
		"title": "尾巴先報幕",
		"instructions": "到鏡之馬戲團入口找小角，在帳篷裡合照。",
		# The reflection bows first; 小角 notices a beat late, then bows too.
		"lines": [
			{"speaker": "小角", "text": "", "pantomime": true, "cue": {"frame": "imp", "zoom": 0.55, "action": "greet", "action_on": "imp_mirror", "hold": 1.3}},
			{"speaker": "小角", "text": "", "pantomime": true, "cue": {"emote": "!?", "hold": 0.9}},
			{"speaker": "小角", "text": "我剛練習報幕，鏡子裡的小角比我先鞠躬。", "cue": {"action": "greet", "emote": "sweat"}},
			{"speaker": "主角", "text": "你們分工真好。誰負責藏尾巴？", "cue": {"frame": "two", "zoom": 0.7}},
			{"speaker": "小角", "text": "尾巴才不肯排練。幕幕還在改首演的開場白，先合張照幫他試試燈吧。", "cue": {"frame": "imp", "zoom": 0.6, "exit": "imp_mirror"}},
			{"speaker": "小角", "text": "", "pantomime": true, "cue": {"frame": "two", "zoom": 0.8, "emote": "♪", "hold": 0.9}},
		],
	},
	TOY: {
		"id": TOY_PHOTO,
		"point": TOY_POINT,
		"host": "阿浪",
		"saved_notice": "玩具城造訪已登記，合照收進本子裡。",
		"title": "列車倒著報到",
		"instructions": "往玩具城入口東側找阿浪，在車站前合照。",
		# 阿浪 faces the wrong way, notices a beat late, and turns back.
		"lines": [
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"frame": "announcer", "zoom": 0.55, "turn": "announcer", "emote": "?", "hold": 1.1}},
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"emote": "!", "hold": 0.7}},
			{"speaker": "阿浪", "text": "我在車頭貼了『請向前看』。列車倒回來時，只有我在倒著看。", "cue": {"emote": "sweat"}},
			{"speaker": "主角", "text": "難怪車長的帽子要兩面都能戴。", "cue": {"frame": "two", "zoom": 0.7}},
			{"speaker": "阿浪", "text": "幕幕想借車站的鈴當首演提示。來合張照，幫他認認是哪一站！", "cue": {"frame": "announcer", "zoom": 0.6, "prop": "bell", "emote": "♪"}},
			{"speaker": "阿浪", "text": "", "pantomime": true, "cue": {"frame": "two", "zoom": 0.8, "emote": "♪", "hold": 0.9}},
		],
	},
	GARDEN: {
		"id": GARDEN_PHOTO,
		"point": GARDEN_POINT,
		"host": "票票",
		"saved_notice": "溫室造訪已登記，合照收進本子裡。",
		"title": "盆栽先坐頭排",
		"instructions": "到日照窗東南側找票票，和亮著的植床合照。",
		# 票票 proudly shows the leaf seat card, then deflates; the line about the
		# lit seat for latecomers gets a held pause before it.
		"lines": [
			{"speaker": "票票", "text": "", "pantomime": true, "cue": {"frame": "ticket", "zoom": 0.55, "action": "greet", "prop": "leaf_seat", "emote": "♪", "hold": 1.1}},
			{"speaker": "票票", "text": "", "pantomime": true, "cue": {"emote": "…", "hold": 0.9}},
			{"speaker": "票票", "text": "幕幕借了三張葉形座位牌。我照順序排好，光一轉，盆栽先坐到頭排。", "cue": {"emote": "sweat"}},
			{"speaker": "主角", "text": "那三盆要各買一張票嗎？", "cue": {"frame": "two", "zoom": 0.7, "emote": "?", "emote_on": "player"}},
			{"speaker": "票票", "text": "它們算布景。幕幕說，首演要留一個亮著的座位給晚到的人。來，把今天亮著的那一床拍進去。", "cue": {"frame": "ticket", "zoom": 0.6, "prop": "none", "hold": 0.5}},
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
