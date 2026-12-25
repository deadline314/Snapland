extends RefCounted
## One short line for every control a player can press: what happens, in at most
## 16 characters. A control's own `tooltip_text` wins when it is short enough;
## otherwise its name or its caption is looked up here.
##
## Screens that are built by other code (fights, new panels) only need to set
## `tooltip_text` on their buttons; the hint line picks it up.

const LONGEST := 16

## By node name.
const BY_NAME := {
	"MenuBackButton": "回到上一個畫面",
	"PauseResumeButton": "蓋上拍貼本，回去玩",
	"PauseMapButton": "看你在哪裡、各區要幾張",
	"PauseAlbumButton": "看已經拍到的照片",
	"PauseWardrobeButton": "換外觀、用代幣買衣服",
	"PauseTasksButton": "看目前的工作和進度",
	"PauseTicketButton": "看今天推薦哪三攤",
	"PauseAchievementsButton": "看你拿到的成就",
	"PauseControlsButton": "查鍵盤與手把按鍵",
	"PauseTimeButton": "從清晨到晚上都可以換",
	"PauseSettingsButton": "聲音、畫面和輔助",
	"PauseBoatPrologueButton": "再看一次上島那段路",
	"PauseTutorialButton": "看這一局怎麼玩",
	"PauseQuitButton": "先存檔，再關掉遊戲",
	"VoyageTicket": "把員工證拿出來",
	"ContextAction": "使用眼前的東西",
	"TheatreProgramme": "看終場照片拍到哪裡了",
	"NearbyPostcard": "拍下這裡，不花錢",
	"MarathonStartButton": "連續玩五款，比總分",
	"ResumeButton": "回到這一局",
	"DetailsFromPauseButton": "看這一局怎麼算分",
	"HelpFromPauseButton": "重看操作教學",
	"PracticeButton": "練習的時候不會存照片",
	"RetryButton": "這一局從頭開始",
	"LeaveButton": "放棄這一局，回到園區",
	"ScoreDetailsBackButton": "關掉分數，回到暫停",
	"ConfirmAction": "確定要這樣做",
}

## By the start of the node name, for rows built in a loop.
const BY_PREFIX := {
	"PageContentPrevious": "上一頁", "PageContentNext": "下一頁",
	"TicketAction": "開啟這項功能",
	"AlbumRegion": "切換到這一區",
	"AlbumPhoto_": "看這張要怎麼拿",
}

## By caption, for buttons whose words already say most of it.
const BY_TEXT := {
	"‹": "上一頁", "›": "下一頁", "×": "關閉",
	"確定": "確定要這樣做", "返回": "回到上一個畫面", "關閉": "關掉這個畫面",
	"返回暫停選單": "取消，回到選單",
	"重新開始": "這一局從頭開始", "離開小遊戲": "放棄這一局，回到園區",
	"再來一次": "同一款再玩一局", "再走一次": "再走一次最後那段路",
	"再練一次": "再練一局，不會存照片", "再挑戰一次": "再連續玩五款",
	"再打一次": "同一場從頭再打", "回到島上": "離開這場戰鬥",
	"開始遊玩": "進入這款遊戲", "練習操作": "練習的時候不會存照片",
	"圖解教學": "看圖學怎麼玩", "輔助挑戰": "把判定放寬再玩",
	"輔助重試": "把判定放寬再玩一局", "重試": "把紀錄再存一次",
	"上一步": "上一個步驟", "下一步": "下一個步驟",
	"從頭看": "回到第一步", "略過": "跳過教學，直接開始",
	"開始挑戰": "關掉教學，正式開始", "返回教學": "關掉放大的畫面",
	"返回地圖": "回到島嶼地圖", "繼續工作": "看下一步要做什麼",
	"開始工作": "接下這個工作", "連玩挑戰": "連續玩五款，比總分",
	"套用外觀": "把這身外觀存起來", "取消試穿": "換回原本的外觀",
	"先練再補拍小惡魔": "先練一次就可以補拍", "先練再補拍普通卡": "先練一次就可以補拍",
	"補拍小惡魔": "不玩也可以補這張", "補拍普通卡": "不玩也可以補這張",
	"進入練習": "練習的時候不會存照片", "放棄挑戰": "結束連玩，回到園區",
	"回迎賓大道": "走回大道，不花錢", "打開拍貼本": "看已經拍到的照片",
	"回去補拍那張": "回去拍剛剛那張", "跟主機對帳": "開始最後那段路",
}


static func short(text: String) -> bool:
	return not text.is_empty() and text.length() <= LONGEST and not text.contains("\n")


## The hint for `control`, or "" when it has nothing to say.
static func of(control: Control) -> String:
	if control == null: return ""
	var own := control.tooltip_text.strip_edges()
	if short(own): return own
	var node_name := str(control.name)
	if BY_NAME.has(node_name): return BY_NAME[node_name]
	for prefix: String in BY_PREFIX:
		if node_name.begins_with(prefix): return BY_PREFIX[prefix]
	var caption := str(control.get("text")).strip_edges() if control is BaseButton and "text" in control else ""
	if BY_TEXT.has(caption): return BY_TEXT[caption]
	if control is OptionButton: return "按左右或確定鍵切換"
	if control is CheckButton: return "切換打開或關掉"
	if control is Slider: return "按左右調整"
	if control is LineEdit: return "輸入文字"
	if control is BaseButton and not caption.is_empty():
		# The caption is a name (a district, a game, a person): say it back whole
		# in case the button had to trim it.
		return caption.left(LONGEST)
	return ""
