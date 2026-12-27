extends RefCounted
## Resident errands: after the district greeting, each host has a small three
## step favour. Steps name interaction points, so the same runner works for
## every district: "reach" (the walker comes near a point), "field_game" (a
## round of that instant game ends), "toy" (that toy is played with) and
## "talk" (back to the host, whose photo finishes the errand).
##
## Saved progress per region (Progress.errands): absent = not offered yet,
## 0..2 = working on that step, DONE = the errand photo is in the album.

const RegionalVisit = preload("res://game/story/regional_visit.gd")
const StoryDirector = preload("res://game/story/story_director.gd")
const STEP_KINDS := ["reach", "field_game", "toy", "talk"]
const PHOTO_STEP := 2
const DONE := 3
const MAX_GOAL_CHARS := 20
const REGIONS := [RegionalVisit.CIRCUS, RegionalVisit.TOY, RegionalVisit.GARDEN]

const ERRANDS := {
	RegionalVisit.CIRCUS: {
		"id": "photo-circus-quest-1",
		"title": "逾期未還的領結",
		"instructions": "先去鏡廊把領結追回來，再找小角合照。",
		"saved_notice": "領結拿回來了，合照也收進拍貼本了。",
		# The reflection bows, holds up 小角's bowtie and slips away with it.
		"intro": [
			{"speaker": "小角", "text": "", "pantomime": true, "cue": {"frame": "imp", "zoom": 0.55, "action": "greet", "action_on": "imp_mirror", "prop": "bowtie", "prop_on": "imp_mirror", "hold": 1.4}},
			{"speaker": "小角", "text": "", "pantomime": true, "cue": {"exit": "imp_mirror", "emote": "!?", "hold": 0.9}},
			{"speaker": "小角", "text": "……我的倒影把領結收走了。它說那是公司財產，我逾期沒有還。", "cue": {"emote": "sweat"}},
			{"speaker": "主角", "text": "你拿公司的東西喔？", "cue": {"frame": "two", "zoom": 0.7}},
			{"speaker": "小角", "text": "那是團長送我的！他出差之前送的。你先去鏡廊啦，它往那邊跑了。"},
		],
		"finale": [
			{"speaker": "小角", "text": "拿到了。是燕子從三樓跳下來搶的，她還沒有掛網。", "cue": {"frame": "imp", "zoom": 0.6, "prop": "bowtie", "emote": "♪"}},
			{"speaker": "主角", "text": "她為什麼不掛網？"},
			{"speaker": "小角", "text": "網子租一次要三千二，她說骨折還比較便宜。你快點拍啦，她在瞪我。"},
		],
		"steps": [
			{"goal": "到鏡廊找領結", "kind": "reach", "point": "circus:mirrors", "done": "領結在鏡子裡閃了一下，往聚光燈那邊跑了。"},
			{"goal": "玩一場追聚光燈", "kind": "field_game", "point": "field:circus-spotlight", "done": "燈跟丟了。領結掉在地上，標籤上寫著『團長』。"},
			{"goal": "回入口找小角合照", "kind": "talk", "point": RegionalVisit.CIRCUS_POINT},
		],
	},
	RegionalVisit.TOY: {
		"id": "photo-toy-quest-1",
		"title": "兵兵卡在立正",
		"instructions": "先陪兵兵玩木頭人，再把螺絲送到維修台，最後找阿浪合照。",
		"saved_notice": "兵兵終於稍息了，合照也收進拍貼本了。",
		"intro": [
			{"speaker": "阿浪", "text": "兵兵卡在立正的姿勢，已經站三天了。順子都不敢開車。"},
			{"speaker": "主角", "text": "他是在跟誰敬禮？"},
			{"speaker": "阿浪", "text": "他只會跟值班的敬禮……沒有啦，他只是卡住而已，你去陪他玩一場木頭人。"},
		],
		"finale": [
			{"speaker": "阿浪", "text": "阿鎚把自己膝蓋的螺絲拆給他了。現在換阿鎚站不起來。"},
			{"speaker": "主角", "text": "那一顆要多少錢？"},
			{"speaker": "阿浪", "text": "四百八，從他薪水扣。他上個月的薪水就已經是負的了。好了，看鏡頭。"},
		],
		"steps": [
			{"goal": "陪兵兵玩木頭人", "kind": "field_game", "point": "field:toy-statue", "done": "兵兵把手放下來，掉出一顆崩牙的螺絲。"},
			{"goal": "把螺絲送到維修台", "kind": "reach", "point": "toy:repair", "done": "阿鎚看了一眼說：『這個缺貨。我身上有一顆。』"},
			{"goal": "回車站找阿浪合照", "kind": "talk", "point": RegionalVisit.TOY_POINT},
		],
	},
	RegionalVisit.GARDEN: {
		"id": "photo-garden-quest-1",
		"title": "第三十九顆濾芯",
		"instructions": "先去濕地看粉從哪裡來，再吹散蒲公英，最後找票票合照。",
		"saved_notice": "紅燈熄了，合照也收進拍貼本了。",
		"intro": [
			{"speaker": "票票", "text": "溫室裡面在飄粉。濾芯應該一個月換一次，阿苔一顆用三個月。"},
			{"speaker": "主角", "text": "換一顆要多少錢？"},
			{"speaker": "票票", "text": "他已經欠到第三十九顆了。你先去濕地看看，粉是從哪裡來的。"},
		],
		"finale": [
			{"speaker": "票票", "text": "粉沒有再飄了。阿苔睡了十一個小時，我去摸了三次，他有在呼吸。"},
			{"speaker": "主角", "text": "那濾芯怎麼辦？"},
			{"speaker": "票票", "text": "糖姨拿飯票去換了一顆。這句話你就當作沒聽到。看鏡頭。"},
		],
		"steps": [
			{"goal": "到濕地看粉從哪裡來", "kind": "reach", "point": "garden:wetland", "done": "濕地沒有問題。粉是從外面那片蒲公英飄進來的。"},
			{"goal": "到溫室外面吹散蒲公英", "kind": "toy", "point": "toy:garden-dandelion", "done": "絨毛都吹散了。通風口的紅燈熄了一格。"},
			{"goal": "回日照窗找票票合照", "kind": "talk", "point": RegionalVisit.GARDEN_POINT},
		],
	},
}

static func has(region: String) -> bool:
	return ERRANDS.has(region)

## Read every frame by the walk check, so a constant, never a fresh array.
static func regions() -> Array:
	return REGIONS

static func photo_id(region: String) -> String:
	return str(ERRANDS.get(region, {}).get("id", ""))

static func title(region: String) -> String:
	return str(ERRANDS.get(region, {}).get("title", ""))

static func saved_notice(region: String) -> String:
	return str(ERRANDS.get(region, {}).get("saved_notice", ""))

static func intro(region: String) -> Array:
	return ERRANDS.get(region, {}).get("intro", [])

static func finale(region: String) -> Array:
	return ERRANDS.get(region, {}).get("finale", [])

## The step being worked on at a saved progress value, or {} when none is.
static func step(region: String, progress: int) -> Dictionary:
	var steps: Array = ERRANDS.get(region, {}).get("steps", [])
	return steps[progress] if progress >= 0 and progress < steps.size() else {}

## True when this evidence finishes the step the saved progress is on.
## The talk step is finished by the photo, never by evidence.
static func matches(region: String, progress: int, kind: String, point: String) -> bool:
	var current := step(region, progress)
	return progress < PHOTO_STEP and str(current.get("kind", "")) == kind and str(current.get("point", "")) == point

## One HUD line while an errand is under way, empty otherwise.
static func hud_line(region: String, progress: int) -> String:
	var current := step(region, progress)
	return "" if current.is_empty() else "%s  %d / 3｜%s" % [title(region), progress + 1, current.goal]

## What the host says when visited before the current step is done.
const REMINDERS := {"票票": "你先不要回來。你要%s。", "小角": "你還沒去喔？先%s啦，我又不會跑掉。", "阿浪": "我這邊走不開，拜託你%s。"}

static func reminder(region: String, progress: int) -> Array:
	var current := step(region, progress)
	var host := RegionalVisit.host_name(region)
	return [{"speaker": host, "text": str(REMINDERS.get(host, "%s。")) % str(current.get("goal", ""))}]

## The notice after a step is finished: what happened, then the next goal.
static func progress_notice(region: String, finished: int) -> String:
	return "%s　下一步：%s" % [str(step(region, finished).get("done", "")), str(step(region, finished + 1).get("goal", ""))]

## The album entry; "story_errand" asks the album for an errand replay.
static func entry(region: String) -> Dictionary:
	var errand: Dictionary = ERRANDS.get(region, {})
	if errand.is_empty():
		return {}
	return {"id": errand.id, "title": errand.title, "instructions": errand.instructions, "story_errand": region}

## Data problems; tests and the story validator read this.
static func problems() -> Array[String]:
	var found: Array[String] = []
	if REGIONS != ERRANDS.keys():
		found.append("REGIONS must list every errand region")
	for region: String in ERRANDS:
		var errand: Dictionary = ERRANDS[region]
		var steps: Array = errand.get("steps", [])
		if steps.size() != DONE or str(steps[PHOTO_STEP].get("kind", "")) != "talk" or str(steps[PHOTO_STEP].get("point", "")) != RegionalVisit.point_id(region):
			found.append("%s errand needs three steps ending with a talk at its host" % region)
			continue
		var kinds := steps.map(func(row: Dictionary) -> String: return str(row.get("kind", "")))
		if not kinds.has("reach") or not (kinds.has("field_game") or kinds.has("toy")):
			found.append("%s errand needs a reach step and an instant game or toy step" % region)
		for row: Dictionary in steps:
			if not STEP_KINDS.has(str(row.get("kind", ""))) or str(row.get("point", "")).is_empty():
				found.append("%s errand step has an unknown kind or no point" % region)
			var goal := str(row.get("goal", ""))
			if goal.is_empty() or goal.length() > MAX_GOAL_CHARS:
				found.append("%s errand goal '%s' must be 1 to %d characters" % [region, goal, MAX_GOAL_CHARS])
			if row.get("kind") != "talk" and str(row.get("done", "")).is_empty():
				found.append("%s errand step '%s' needs a done line" % [region, goal])
		for key in ["intro", "finale"]:
			for line: Dictionary in errand.get(key, []):
				if not [RegionalVisit.host_name(region), "主角"].has(str(line.get("speaker", ""))) or (str(line.get("text", "")).is_empty() and not bool(line.get("pantomime", false))) or not StoryDirector.cue_valid(line):
					found.append("%s errand %s line has an unknown speaker or no text" % [region, key])
		if not str(errand.get("id", "")).begins_with("photo-%s-quest-" % region):
			found.append("%s errand photo must use the region's quest sticker id" % region)
	return found
