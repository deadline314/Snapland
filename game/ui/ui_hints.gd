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
	"PauseResumeButton": "關閉終端，回到園區",
	"PauseMapButton": "看位置與各區門檻",
	"PauseAlbumButton": "名冊裡已拍的相片",
	"PauseWardrobeButton": "換外觀，花代幣",
	"PauseTasksButton": "目前的工作與進度",
	"PauseTicketButton": "各項功能與連玩挑戰",
	"PauseAchievementsButton": "看拿到的成就",
	"PauseControlsButton": "查鍵盤與手把按鍵",
	"PauseTimeButton": "切換清晨到深夜",
	"PauseSettingsButton": "聲音、畫面、輔助",
	"PauseBoatPrologueButton": "重看上島那段路",
	"PauseTutorialButton": "看本局怎麼玩",
	"PauseQuitButton": "存檔後關閉遊戲",
	"VoyageTicket": "拿出員工證",
	"ContextAction": "使用眼前的東西",
	"TheatreProgramme": "看終場相片進度",
	"NearbyPostcard": "拍下這裡，不花錢",
	"MarathonStartButton": "五款連玩，比總分",
	"ResumeButton": "回到本局",
	"HelpFromPauseButton": "重看操作教學",
	"PracticeButton": "練習不會存相片",
	"RetryButton": "本局從頭開始",
	"LeaveButton": "放棄本局，回園區",
	"ScoreDetailsBackButton": "關閉計分，繼續玩",
	"ConfirmAction": "確定執行",
}

## By the start of the node name, for rows built in a loop.
const BY_PREFIX := {
	"PageContentPrevious": "上一頁", "PageContentNext": "下一頁",
	"TicketAction": "開啟這項功能",
	"AlbumRegion": "切換到這一區",
	"AlbumPhoto_": "看這張怎麼取得",
}

## By caption, for buttons whose words already say most of it.
const BY_TEXT := {
	"‹": "上一頁", "›": "下一頁", "×": "關閉",
	"確定": "確定執行", "返回": "回到上一個畫面", "關閉": "關閉這個畫面",
	"返回暫停選單": "取消，回到選單",
	"重新開始": "本局從頭開始", "離開小遊戲": "放棄本局，回園區",
	"再來一次": "同一款再來一局", "再走一次": "重走最後那段路",
	"再練一次": "再練一局，不存相片", "再挑戰一趟": "再連玩五款",
	"再打一次": "同一場從頭來", "回到島上": "離開這場戰鬥",
	"開始遊玩": "進入這款遊戲", "練習操作": "練習不會存相片",
	"圖解教學": "看圖解步驟", "輔助挑戰": "放寬判定再玩",
	"輔助重試": "放寬判定再來一局", "重試": "再存一次紀錄",
	"上一步": "上一個步驟", "下一步": "下一個步驟",
	"從頭看": "回到第一步", "略過": "跳過教學，直接開始",
	"開始挑戰": "關閉教學，正式開始", "返回教學": "關閉放大畫面",
	"返回地圖": "回到島嶼地圖", "接續差事": "看下一步要做什麼",
	"開始差事": "接下這件差事", "連玩挑戰": "五款連玩，比總分",
	"套用外觀": "保存這身外觀", "取消試穿": "換回原本外觀",
	"先練再補拍小惡魔": "先練一次就能補拍", "先練再補拍普通卡": "先練一次就能補拍",
	"補拍小惡魔": "不玩也能補這張", "補拍普通卡": "不玩也能補這張",
	"進入練習": "練習不會存相片", "放棄挑戰": "結束連玩，回園區",
	"回迎賓大道": "走回大道，不花錢", "翻相簿": "看已拍的相片",
	"返回所選補拍": "回去拍剛才那張", "跟主機對帳": "開始最後那段路",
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
	if control is OptionButton: return "左右或確定鍵切換"
	if control is CheckButton: return "切換開或關"
	if control is Slider: return "左右調整"
	if control is LineEdit: return "輸入文字"
	if control is BaseButton and not caption.is_empty():
		# The caption is a name (a district, a game, a person): say it back whole
		# in case the button had to trim it.
		return caption.left(LONGEST)
	return ""
