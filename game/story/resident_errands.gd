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
		"instructions": "去鏡廊追回領結，再找小角合照。",
		"saved_notice": "領結到手，合照入冊。",
		# The reflection bows, holds up 小角's bowtie and slips away with it.
		"intro": [
			{"speaker": "小角", "text": "", "pantomime": true, "cue": {"frame": "imp", "zoom": 0.55, "action": "greet", "action_on": "imp_mirror", "prop": "bowtie", "prop_on": "imp_mirror", "hold": 1.4}},
			{"speaker": "小角", "text": "", "pantomime": true, "cue": {"exit": "imp_mirror", "emote": "!?", "hold": 0.9}},
			{"speaker": "小角", "text": "……我倒影把領結收走了。說是公司財產，逾期沒還。", "cue": {"emote": "sweat"}},
			{"speaker": "主角", "text": "你拿公司的？", "cue": {"frame": "two", "zoom": 0.7}},
			{"speaker": "小角", "text": "團長送的！他出差之前。你先去鏡廊啦，它往那邊跑。"},
		],
		"finale": [
			{"speaker": "小角", "text": "到手。燕子從三樓跳下來搶的，沒掛網。", "cue": {"frame": "imp", "zoom": 0.6, "prop": "bowtie", "emote": "♪"}},
			{"speaker": "主角", "text": "為什麼不掛？"},
			{"speaker": "小角", "text": "租一次三千二。她說骨折比較便宜。……快拍，她在瞪我。"},
		],
		"steps": [
			{"goal": "到鏡廊找領結", "kind": "reach", "point": "circus:mirrors", "done": "領結在鏡子裡一閃，往聚光燈跑了。"},
			{"goal": "玩一場追聚光燈", "kind": "field_game", "point": "field:circus-spotlight", "done": "燈跟丟了。領結掉在地上，標籤寫著『團長』。"},
			{"goal": "回入口找小角合照", "kind": "talk", "point": RegionalVisit.CIRCUS_POINT},
		],
	},
	RegionalVisit.TOY: {
		"id": "photo-toy-quest-1",
		"title": "兵兵卡在立正",
		"instructions": "陪兵兵玩木頭人，送螺絲到維修台，再找阿浪合照。",
		"saved_notice": "兵兵稍息了，合照入冊。",
		"intro": [
			{"speaker": "阿浪", "text": "兵兵卡在立正。站三天了，順子的車都不敢開。"},
			{"speaker": "主角", "text": "他在對誰敬禮？"},
			{"speaker": "阿浪", "text": "他只敬值班的。……卡住而已啦，陪他玩一場木頭人。"},
		],
		"finale": [
			{"speaker": "阿浪", "text": "阿鎚把自己膝蓋那顆拆給他了。現在換阿鎚站不起來。"},
			{"speaker": "主角", "text": "一顆多少？"},
			{"speaker": "阿浪", "text": "四百八，從薪水扣。他上個月薪水是負的。……看鏡頭。"},
		],
		"steps": [
			{"goal": "陪兵兵玩木頭人", "kind": "field_game", "point": "field:toy-statue", "done": "兵兵放下手，掉出一顆崩牙的螺絲。"},
			{"goal": "把螺絲送到維修台", "kind": "reach", "point": "toy:repair", "done": "阿鎚看了一眼：『缺貨。我身上有。』"},
			{"goal": "回車站找阿浪合照", "kind": "talk", "point": RegionalVisit.TOY_POINT},
		],
	},
	RegionalVisit.GARDEN: {
		"id": "photo-garden-quest-1",
		"title": "第三十九顆濾芯",
		"instructions": "去濕地查粉、吹散蒲公英，再找票票合照。",
		"saved_notice": "紅燈滅了，合照入冊。",
		"intro": [
			{"speaker": "票票", "text": "溫室在飄粉。阿苔一顆濾芯用三個月，該一個月換。"},
			{"speaker": "主角", "text": "換一顆多少？"},
			{"speaker": "票票", "text": "他欠到第三十九顆了。先去濕地看，粉從哪裡來。"},
		],
		"finale": [
			{"speaker": "票票", "text": "粉停了。阿苔睡了十一個鐘頭，我去摸了三次，有在喘。"},
			{"speaker": "主角", "text": "濾芯呢？"},
			{"speaker": "票票", "text": "糖姨拿飯票換的。這句你沒聽到。看鏡頭。"},
		],
		"steps": [
			{"goal": "到濕地找粉從哪來", "kind": "reach", "point": "garden:wetland", "done": "濕地沒事。粉是外面那片蒲公英飄進來的。"},
			{"goal": "到溫室外吹散蒲公英", "kind": "toy", "point": "toy:garden-dandelion", "done": "絨毛散了。通風口的紅燈滅了一格。"},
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
const REMINDERS := {"票票": "人先別回來。%s。", "小角": "還沒去喔？%s啊，我又不會跑。", "阿浪": "我這邊走不開。%s，拜託。"}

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
