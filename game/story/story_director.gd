extends RefCounted

const TimeOfDay = preload("res://game/core/time_of_day.gd")
const STORY_DATA_PATH := "res://game/data/first_park_story.json"
const REQUIRED_CHARACTER_IDS := ["ticket", "imp", "announcer"]
const ALLOWED_SPEAKERS := ["票票", "小角", "阿浪", "主角"]
## Conversation conditions. Each listed atom adds one point of salience.
const CONVERSATION_CONDITIONS := ["story_photo", "steps", "complete", "incomplete", "started_any", "time_phase", "cards", "photos", "answer", "once"]
## Later turns of the main story outrank small talk about the opening errands:
## a promotion ("cards": [from, to] ordinary stickers), a kept group photograph
## ("photos": [ids]) and the finale's last frame ("answer": "signed" or "blank").
const LATE_STORY_WEIGHT := {"cards": 3, "photos": 5, "answer": 2}
const FINALE_ANSWERS := ["signed", "blank"]
const QUEST_IDS := ["quest-001", "quest-002"]
const QUEST_STEP_COUNT := 3

# Keep the original three-step quiz data available to existing main.gd callers.
const QUESTS: Dictionary = {
	"quest-001": {
		"id": "quest-001", "title": "替小角作保", "photo_id": "photo-welcome-quest-1",
		"steps": [
			{"prompt": "門第二次退件了，是缺什麼？", "options": ["保人", "尾巴", "停車證"], "correct": 0, "feedback": "小角認識的人裡面，只有你有臉。"},
			{"prompt": "保人的全身照要拍誰？", "options": ["拍你自己", "拍鞋子就好", "拍票票"], "correct": 0, "feedback": "鞋子也要拍進去，以後找人比較好認。"},
			{"prompt": "拱門上的鏡頭要怎麼辦？", "options": ["用彩帶擋住", "跟它講道理", "請它吃飯"], "correct": 0, "feedback": "那只是裝飾。不管誰來問都這樣講。"}
		]
	},
	"quest-002": {
		"id": "quest-002", "title": "被轉過的入口牌", "photo_id": "photo-welcome-quest-2",
		"steps": [
			{"prompt": "牌子昨天晚上被轉去哪邊？", "options": ["維護線外", "餐廳", "天上"], "correct": 0, "feedback": "照著牌子走的那團，今天少了兩個人。"},
			{"prompt": "入口的箭頭應該指哪裡？", "options": ["園區裡面", "碼頭", "維護線"], "correct": 0, "feedback": "阿浪把焊槍拿出來了。"},
			{"prompt": "今天的稿子要怎麼唸？", "options": ["照牌子唸", "照稿子唸", "不唸"], "correct": 0, "feedback": "被扣八百。他說就當作是買門票。"}
		]
	}
}

const EXPLORATIONS: Array[Dictionary] = [
	{"id": "explore-001", "zone": "welcome", "title": "花壇裡的眼睛", "interaction": "花壇的感應器會跟著人轉。站到腳印上擺個表情，等它眨眼的時候拍照。", "hint": "花壇旁邊的地上有畫腳印。", "photo_id": "photo-welcome-explore-1"},
	{"id": "explore-002", "zone": "welcome", "title": "歡迎牌的影子", "interaction": "轉動展示燈，讓歡迎字樣的影子落進牆上的框，再按快門。", "hint": "牆上有一個框，燈座可以轉。", "photo_id": "photo-welcome-explore-2"},
	{"id": "explore-003", "zone": "welcome", "title": "保人合照", "interaction": "借一塊小角的立牌放到長椅上。坐在它旁邊，再按扶手上的快門。", "hint": "立牌放在長椅旁邊的借用架上。", "photo_id": "photo-welcome-explore-3"}
]

const PROLOGUE_ENTRY: Dictionary = {
	"id": "prologue-boat", "title": "晚風號，末班", "status": "available", "replayable": true,
	"description": "重看靠岸前的那一分鐘，看完會回到原地。"
}

var _story_data: Dictionary = {}
var _diagnostics: Array[String] = []
# Session-only memory: which conversation each line came from and which time
# aside a character last mentioned. Nothing here is saved, so it cannot affect
# rewards or progress; it only avoids repeating the same visit text.
var _conversation_views: Dictionary = {}
var _conversation_view_serial := 0
var _last_aside_phase: Dictionary = {}

## report_errors=false is for validator self-tests that load deliberately broken
## data and read validation_report() instead of failing the engine log.
func _init(path: String = STORY_DATA_PATH, report_errors := true) -> void:
	_load_story_data(path, report_errors)

func _load_story_data(path: String, report_errors := true) -> void:
	_story_data.clear()
	_diagnostics.clear()
	if not FileAccess.file_exists(path):
		_diagnostics.append("missing story data: %s" % path)
	else:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Dictionary or int(parsed.get("schema_version", 0)) != 1:
			_diagnostics.append("expected story JSON object with schema_version 1")
		else:
			_story_data = parsed
			_diagnostics = _validate_story_data()
	if report_errors:
		for diagnostic in _diagnostics:
			push_error("StoryDirector: " + diagnostic)

func validation_report() -> Dictionary:
	var diagnostics := _diagnostics.duplicate()
	return {
		"ok": not _story_data.is_empty() and diagnostics.is_empty(),
		"diagnostics": diagnostics,
		"character_ids": REQUIRED_CHARACTER_IDS.duplicate(),
		"quest_ids": ["quest-001", "quest-002"],
		"legacy_step_count": 3
	}

func _validate_story_data() -> Array[String]:
	var errors: Array[String] = []
	var characters: Variant = _story_data.get("characters", {})
	if not characters is Dictionary:
		errors.append("characters must be an object")
	else:
		for character_id in REQUIRED_CHARACTER_IDS:
			var profile: Variant = characters.get(character_id, {})
			if not profile is Dictionary or str(profile.get("name", "")).is_empty() or str(profile.get("motivation", "")).is_empty() or str(profile.get("voice", "")).is_empty():
				errors.append("character '%s' requires name, motivation and voice" % character_id)
	for field in ["intro_lines", "main_lines"]:
		var lines: Variant = _story_data.get(field, [])
		if not lines is Array or lines.is_empty():
			errors.append("%s must be a non-empty array" % field)
			continue
		for index in range(lines.size()):
			var line: Variant = lines[index]
			if not line is Dictionary or not ALLOWED_SPEAKERS.has(str(line.get("speaker", ""))) or (str(line.get("text", "")).strip_edges().is_empty() and not bool(line.get("pantomime", false))):
				errors.append("%s[%d] has unknown speaker or empty text" % [field, index])
			elif str(line.get("speaker", "")) == "露露":
				errors.append("%s[%d] uses unavailable character 露露" % [field, index])
			elif not cue_valid(line):
				errors.append("%s[%d] has an invalid staging cue" % [field, index])
	errors.append_array(_validate_prologue_lines())
	errors.append_array(_validate_conversations())
	var missions: Variant = _story_data.get("quest_missions", {})
	if not missions is Dictionary:
		errors.append("quest_missions must be an object")
	else:
		for quest_id in QUESTS:
			var mission: Variant = missions.get(quest_id, {})
			if not mission is Dictionary:
				errors.append("missing mission '%s'" % quest_id)
				continue
			var expected_photo_id := str(QUESTS[quest_id].photo_id)
			if str(mission.get("completion_photo_id", "")) != expected_photo_id:
				errors.append("mission '%s' must preserve completion photo id %s" % [quest_id, expected_photo_id])
			var steps: Variant = mission.get("steps", [])
			if not steps is Array or steps.size() != 3 or int(mission.get("legacy_progress_max", -1)) != 3:
				errors.append("mission '%s' must preserve three progress steps" % quest_id)
				continue
			var seen_steps: Dictionary = {}
			for index in range(steps.size()):
				var step: Variant = steps[index]
				if not step is Dictionary:
					errors.append("mission '%s' step %d must be an object" % [quest_id, index])
					continue
				var step_id := str(step.get("step_id", ""))
				if step_id.is_empty() or seen_steps.has(step_id):
					errors.append("mission '%s' step %d has missing or duplicate step_id" % [quest_id, index])
				else:
					seen_steps[step_id] = true
				if not ["interaction", "photo", "observation", "minigame_result", "time_phase"].has(str(step.get("kind", ""))) or str(step.get("target_id", "")).is_empty() or str(step.get("goal", "")).is_empty():
					errors.append("mission '%s' step %d has invalid kind, target_id or goal" % [quest_id, index])
	return errors

const CUE_KEYS := ["frame", "zoom", "emote", "emote_on", "action", "action_on", "hold", "prop", "prop_on", "exit", "turn"]
const StageCues = preload("res://game/story/stage_cues.gd")

## A staging cue only names known keys and emotes; a pantomime line must carry one.
static func cue_valid(line: Dictionary) -> bool:
	var cue: Variant = line.get("cue", {})
	if not cue is Dictionary: return false
	if bool(line.get("pantomime", false)) and (cue as Dictionary).is_empty(): return false
	for key in cue:
		if not CUE_KEYS.has(str(key)): return false
	if cue.has("emote") and not StageCues.MARKS.has(str(cue.emote)): return false
	if cue.has("prop") and not (StageCues.PROPS.has(str(cue.prop)) or str(cue.prop) == "none"): return false
	if cue.has("hold") and not (float(cue.hold) >= 0.0 and float(cue.hold) <= 2.5): return false
	return true

func _validate_conversations() -> Array[String]:
	var errors: Array[String] = []
	var conversations: Variant = _story_data.get("conversations", {})
	var asides: Variant = _story_data.get("time_asides", {})
	if not conversations is Dictionary or not asides is Dictionary:
		errors.append("conversations and time_asides must be objects")
		return errors
	var seen_ids: Dictionary = {}
	for character_id in REQUIRED_CHARACTER_IDS:
		var entries: Variant = conversations.get(character_id, [])
		if not entries is Array or entries.is_empty():
			errors.append("character '%s' requires conversations" % character_id)
			continue
		var has_fallback := false
		for index in range(entries.size()):
			var entry: Variant = entries[index]
			var label := "%s conversation %d" % [character_id, index]
			if not entry is Dictionary or not entry.get("when", null) is Dictionary or not entry.get("lines", null) is Array or (entry.lines as Array).is_empty():
				errors.append("%s requires when and non-empty lines" % label)
				continue
			var entry_id := str(entry.get("id", ""))
			if entry_id.is_empty() or seen_ids.has(entry_id):
				errors.append("%s has a missing or duplicate id" % label)
			seen_ids[entry_id] = true
			var when: Dictionary = entry.when
			has_fallback = has_fallback or when.is_empty()
			for key in when:
				if not CONVERSATION_CONDITIONS.has(str(key)):
					errors.append("%s uses unknown condition '%s'" % [label, str(key)])
			for quest_id in (when.get("steps", {}) as Dictionary).keys() + Array(when.get("complete", [])) + Array(when.get("incomplete", [])):
				if not QUEST_IDS.has(str(quest_id)):
					errors.append("%s names unknown quest '%s'" % [label, str(quest_id)])
			if when.has("time_phase") and not TimeOfDay.phase_ids().has(str(when.time_phase)):
				errors.append("%s names unknown time phase" % label)
			if when.has("cards") and not (when.cards is Array and (when.cards as Array).size() == 2):
				errors.append("%s needs a [from, to] sticker range" % label)
			if when.has("once") and not when.once is bool:
				errors.append("%s says once with something other than true or false" % label)
			if when.has("answer") and not FINALE_ANSWERS.has(str(when.answer)):
				errors.append("%s names an unknown finale answer" % label)
			for line in entry.lines:
				if not line is Dictionary or not ALLOWED_SPEAKERS.has(str(line.get("speaker", ""))) or str(line.get("text", "")).strip_edges().is_empty():
					errors.append("%s has unknown speaker or empty text" % label)
		if not has_fallback:
			errors.append("character '%s' requires an unconditional fallback conversation" % character_id)
		var character_asides: Variant = asides.get(character_id, {})
		for phase_id in TimeOfDay.phase_ids():
			if not character_asides is Dictionary or str(character_asides.get(phase_id, "")).strip_edges().is_empty():
				errors.append("character '%s' requires a %s time aside" % [character_id, phase_id])
	return errors

## Picks what a character says for the current saved state. The most specific
## matching entry wins; equally specific entries rotate by least recent view.
## state: {"story_photo": bool, "steps": {quest_id: int}, "time_phase": String,
## "cards": int, "photos": Dictionary, "answer": String, "heard": Array of ids}.
## An entry marked "once" is skipped after its id turns up in "heard".
func conversation_for(character_id: String, state: Dictionary) -> Dictionary:
	var conversations: Dictionary = _story_data.get("conversations", {})
	var entries: Array = conversations.get(character_id, [])
	var best: Dictionary = {}
	var best_salience := -1
	var best_view := 0
	for entry: Dictionary in entries:
		var when: Dictionary = entry.get("when", {})
		if not _conversation_matches(when, state) or (bool(when.get("once", false)) and (state.get("heard", []) as Array).has(str(entry.get("id", "")))):
			continue
		var salience := _conversation_salience(when)
		var view := int(_conversation_views.get(str(entry.get("id", "")), 0))
		if salience > best_salience or (salience == best_salience and view < best_view):
			best = entry
			best_salience = salience
			best_view = view
	if best.is_empty():
		return {}
	_conversation_view_serial += 1
	_conversation_views[str(best.get("id", ""))] = _conversation_view_serial
	var lines: Array = (best.get("lines", []) as Array).duplicate(true)
	var aside := time_aside(character_id, str(state.get("time_phase", "")))
	var aside_added := false
	if not aside.is_empty() and str(_last_aside_phase.get(character_id, "")) != str(state.get("time_phase", "")):
		lines.append({"speaker": str(character_profile(character_id).get("name", "")), "text": aside})
		_last_aside_phase[character_id] = str(state.get("time_phase", ""))
		aside_added = true
	return {"id": str(best.get("id", "")), "lines": lines, "time_aside": aside_added, "salience": best_salience, "once": bool(best.get("when", {}).get("once", false))}

func time_aside(character_id: String, phase_id: String) -> String:
	var asides: Dictionary = _story_data.get("time_asides", {})
	return str((asides.get(character_id, {}) as Dictionary).get(phase_id, ""))

func _conversation_salience(when: Dictionary) -> int:
	var salience := 0
	for key in when:
		match str(key):
			"steps": salience += (when.steps as Dictionary).size()
			"complete", "incomplete": salience += (when[key] as Array).size()
			"cards", "photos", "answer": salience += int(LATE_STORY_WEIGHT[key])
			_: salience += 1
	return salience

func _conversation_matches(when: Dictionary, state: Dictionary) -> bool:
	var steps: Dictionary = state.get("steps", {})
	if when.has("story_photo") and bool(when.story_photo) != bool(state.get("story_photo", false)):
		return false
	for quest_id in (when.get("steps", {}) as Dictionary):
		if int(steps.get(quest_id, 0)) != int(when.steps[quest_id]):
			return false
	for quest_id in when.get("complete", []):
		if int(steps.get(quest_id, 0)) < QUEST_STEP_COUNT:
			return false
	for quest_id in when.get("incomplete", []):
		if int(steps.get(quest_id, 0)) >= QUEST_STEP_COUNT:
			return false
	if when.has("started_any"):
		var underway := false
		for quest_id in QUEST_IDS:
			var step := int(steps.get(quest_id, 0))
			underway = underway or (step > 0 and step < QUEST_STEP_COUNT)
		if underway != bool(when.started_any):
			return false
	if when.has("time_phase") and str(when.time_phase) != str(state.get("time_phase", "")):
		return false
	if when.has("cards"):
		var cards := int(state.get("cards", 0))
		if cards < int(when.cards[0]) or cards > int(when.cards[1]):
			return false
	for photo_id in when.get("photos", []):
		if not (state.get("photos", {}) as Dictionary).has(photo_id):
			return false
	if when.has("answer") and str(when.answer) != str(state.get("answer", "")):
		return false
	return true

func _validate_prologue_lines() -> Array[String]:
	var errors: Array[String] = []
	if not _story_data.has("prologue_lines"):
		return errors
	var lines: Variant = _story_data["prologue_lines"]
	if not lines is Array or lines.is_empty():
		errors.append("prologue_lines must be a non-empty array")
		return errors
	for index in range(lines.size()):
		var line: Variant = lines[index]
		if not line is Dictionary or not ALLOWED_SPEAKERS.has(line.get("speaker", null)) or not line.get("text", null) is String or (str(line.get("text", "")).strip_edges().is_empty() and not bool(line.get("pantomime", false))) or not ["idle", "interact", "photograph", "wave"].has(line.get("pose", null)) or not cue_valid(line):
			errors.append("prologue_lines[%d] requires an existing speaker, non-empty text and supported pose" % index)
	return errors

func prologue_lines() -> Array:
	if not _validate_prologue_lines().is_empty():
		return []
	return (_story_data.get("prologue_lines", []) as Array).duplicate(true)

func intro_lines() -> Array:
	return (_story_data.get("intro_lines", []) as Array).duplicate(true)

func main_lines() -> Array:
	return (_story_data.get("main_lines", []) as Array).duplicate(true)

func character_profiles() -> Dictionary:
	return (_story_data.get("characters", {}) as Dictionary).duplicate(true)

func character_profile(character_id: String) -> Dictionary:
	var profiles: Dictionary = _story_data.get("characters", {})
	return (profiles.get(character_id, {}) as Dictionary).duplicate(true)

func quest_data(id: String) -> Dictionary:
	if not QUESTS.has(id):
		return {}
	var result: Dictionary = QUESTS[id].duplicate(true)
	result["mission"] = quest_mission_data(id)
	return result

func quest_mission_data(id: String) -> Dictionary:
	var missions: Dictionary = _story_data.get("quest_missions", {})
	return (missions.get(id, {}) as Dictionary).duplicate(true)

func mission_progress_valid(id: String, progress: int) -> bool:
	return QUESTS.has(id) and progress >= 0 and progress <= 3

func mission_event_result(id: String, current_step: int, evidence: Dictionary) -> Dictionary:
	var mission := quest_mission_data(id)
	if mission.is_empty():
		return {"accepted": false, "error": "unknown_mission", "current_step": current_step}
	var steps: Array = mission.get("steps", [])
	if current_step < 0 or current_step > steps.size():
		return {"accepted": false, "error": "progress_out_of_range", "current_step": current_step, "max_step": steps.size()}
	if current_step == steps.size():
		return {"accepted": false, "complete": true, "current_step": current_step, "next_step": current_step, "reward_photo_id": ""}
	var step: Dictionary = steps[current_step]
	var accepted := _evidence_matches(step, evidence)
	var next_step := current_step + (1 if accepted else 0)
	var complete := accepted and next_step == steps.size()
	return {
		"accepted": accepted,
		"complete": complete,
		"current_step": current_step,
		"next_step": next_step,
		"step_id": str(step.get("step_id", "")),
		"expected_kind": str(step.get("kind", "")),
		"target_id": str(step.get("target_id", "")),
		"reward_photo_id": str(mission.get("completion_photo_id", "")) if complete else "",
		"idempotency_key": str(mission.get("completion_photo_id", "")) if complete else ""
	}

func _evidence_matches(step: Dictionary, evidence: Dictionary) -> bool:
	var kind := str(step.get("kind", ""))
	var target_id := str(step.get("target_id", ""))
	var event_type := str(evidence.get("type", ""))
	var event_id := str(evidence.get("id", ""))
	match kind:
		"interaction":
			return event_type == "interaction" and event_id == target_id
		"photo":
			return event_type == "photo_collected" and event_id == target_id
		"observation":
			if event_type == "observation_completed" and event_id == target_id:
				return true
			return event_type == "photo_collected" and event_id == str(step.get("proof_photo_id", ""))
		"minigame_result":
			return event_type == "minigame_result" and event_id == target_id and bool(evidence.get("success", false)) and not bool(evidence.get("practice", false))
		"time_phase":
			return event_type == "time_phase" and event_id == target_id
	return false

func exploration_data() -> Array:
	return EXPLORATIONS.duplicate(true)

func prologue_entry() -> Dictionary:
	return PROLOGUE_ENTRY.duplicate(true)
