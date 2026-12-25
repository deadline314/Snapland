extends Node
const RiftCatalog = preload("res://game/core/rift_catalog.gd")
const RenderQuality = preload("res://game/world/render_quality.gd")

signal changed
signal achievement_unlocked(id: String)
## The first save that did not reach the disk; quiet again until one succeeds.
signal save_failed

const SAVE_FILE := "user://progress.json"
const SAVE_VERSION := 1
## What a player would miss, and the type it has to have in the file. A copy where
## one of these is damaged borrows it from an older copy (load_progress).
const KEPT_TYPES := {
	"photos": TYPE_DICTIONARY, "achievements": TYPE_DICTIONARY, "quests": TYPE_DICTIONARY,
	"visited": TYPE_DICTIONARY, "field_records": TYPE_DICTIONARY, "rides": TYPE_DICTIONARY,
	"wishes": TYPE_DICTIONARY, "errands": TYPE_DICTIONARY, "refit": TYPE_DICTIONARY,
	"prints": TYPE_ARRAY, "owned_clothes": TYPE_ARRAY, "wardrobe_rewarded_games": TYPE_ARRAY,
}
const NEWS_RECOVERED := "上次的存檔壞掉了，所以幫你打開前一份存好的進度。"
const NEWS_REPAIRED := "存檔有一部分壞掉了，已經用前一份存好的進度補回來。"
const NEWS_PARTLY := "存檔有一部分壞掉了，備份裡也沒有，其他的進度都還在。"
const NEWS_LOST := "存檔壞掉了，也找不到能用的備份，只能從頭開始。壞掉的檔案還留著，沒有刪掉。"
const MAX_COINS := 1000000
## Coins for the first bronze, silver and gold medal in each instant map game.
const FIELD_MEDAL_COINS := [10, 20, 40]
## Today's recommended booths pay the medal coins at this multiple.
const DAILY_PICK_COIN_SCALE := 2
## Fail stickers: one per arcade game, kept apart from photos so they never
## count toward sticker totals or region thresholds. Storage is capped.
const MAX_FAIL_STICKERS := 48
const MAX_FAIL_REPLAY_CHARS := 24 * 1024
const MAX_FAIL_FRAME_BYTES := 512 * 1024
const MAX_FIELD_SCORE := 999999
## The roaming thief: catches that end his arc, coins per catch and the keepsake stamp.
const THIEF_CATCH_GOAL := 3
const THIEF_CATCH_COINS := 20
## An other-space curtain call pays more the first time (design/01-park/other-space.md §3).
const RIFT_FIRST_COINS := 80
const RIFT_REPEAT_COINS := 30
const THIEF_ACHIEVEMENT := "ACH_THIEF_MASK"
const MAX_GAME_PHOTO_FRAMES := 4
const MAX_GAME_PHOTO_FRAME_CANDIDATES := 12
const MAX_GAME_PHOTO_FILE_BYTES := 16 * 1024 * 1024
const MAX_GAME_PHOTO_ORIGINAL_PIXELS := 4 * 1024 * 1024
const WardrobeCatalog = preload("res://game/core/wardrobe_catalog.gd")
const TimeOfDay = preload("res://game/core/time_of_day.gd")
const TestSaveGuard = preload("res://game/core/test_save_guard.gd")
const IslandEventCatalog = preload("res://game/core/island_event_catalog.gd")
const GameCatalog = preload("res://game/core/game_catalog.gd")
const PostcardStops = preload("res://game/story/postcard_stops.gd")
const RegionalVisit = preload("res://game/story/regional_visit.gd")
const Finale = preload("res://game/story/theatre_finale.gd")
const ClosingParty = preload("res://game/story/closing_party.gd")
const ResidentErrands = preload("res://game/story/resident_errands.gd")
const RegionRoutes = preload("res://game/core/region_routes.gd")
const DEFAULT_APPEARANCE := {
	"skin": "warm", "species": "human", "gender": "neutral",
	"hair": "windswept", "hair_color": "ink", "face": "curious",
}
const PrintStore = preload("res://game/photo/print_store.gd")
const RefitLedger = preload("res://game/combat/refit_ledger.gd")
const BossPhotos = preload("res://game/combat/data/boss_photos.gd")
const FeatureUnlocks = preload("res://game/core/feature_unlocks.gd")
const CombatInput = preload("res://game/combat/combat_input.gd")
const DEFAULT_EQUIPPED := {"outfit": "outfit-tide", "hat": "hat-none"}
const DEFAULT_SETTINGS := {
	"master_volume": 0.7,
	"music_volume": 0.6,
	"sfx_volume": 0.8,
	"ambience_volume": 0.7,
	"reduced_motion": false,
	"soft_flash": false,
	"pad_rumble": true,
	"text_speed": 1.0,
	"assist": false,
	"fullscreen": false,
	"ui_scale": 1.0,
	"time_phase": TimeOfDay.DEFAULT_PHASE,
	"locale": "zh_TW",
	"font_style": "rounded",
	"graphics_quality": RenderQuality.DEFAULT_LEVEL,
	"roaming_thief": true,
	"island_events": true,
	"combat_half_damage": false,
	"combat_long_warning": false,
	"combat_auto_combo": false,
	"combat_intro": true,
	"combat_keys": {},
	"unlock_all": false,
}
const WELCOME_GAME_IDS := [
	"game-001", "game-002", "game-003", "game-004", "game-005", "game-006",
	"game-007", "game-008", "game-009", "game-010", "game-011", "game-012",
]
const ZONES := ["welcome", "harbor", "candy", "nightmarket", "circus", "toy", "garden", "hotel", "sky", "cinema"]
const SUPPORTED_REGIONS := RegionRoutes.ORDER

var photos: Dictionary = {}
var achievements: Dictionary = {}
var quests: Dictionary = {}
var settings: Dictionary = DEFAULT_SETTINGS.duplicate(true)
var visited: Dictionary = {}
var intro_seen := false
var prologue_seen := false
var current_region: String = "welcome"
## Where the walker stood on the island when the game was last saved; INF when unknown.
var player_position := Vector3.INF
var platform_pending_achievements: Array[String] = []
var appearance: Dictionary = DEFAULT_APPEARANCE.duplicate(true)
var equipped: Dictionary = DEFAULT_EQUIPPED.duplicate(true)
var owned_clothes: Array[String] = ["outfit-tide", "outfit-rainvest"]
var coins := 120
var wardrobe_rewarded_games: Array[String] = []
var tutorial_seen_games: Array[String] = []
var attempted_games: Array[String] = []
## Instant map games: id -> {"best": highest score, "medal": 0 to 3}.
var field_records: Dictionary = {}
## {"day": "YYYY-MM-DD", "paid": {game_id: medal}}: the recommended-booth
## medals already paid today; a new day starts empty.
var daily_bonus: Dictionary = {}
## {game_id: {"frame": thumbnail path or "", "replay": JSON of the frozen picture state or ""}}
var fail_stickers: Dictionary = {}
## Stickers the player decorated, newest last, and what became of each ride (PrintStore).
var prints: Array = []
var rides: Dictionary = {}
## Photos the residents asked for (PrintStore.valid_wishes).
var wishes: Dictionary = {}
## Times the roaming thief was caught, 0 to THIEF_CATCH_GOAL.
var thief_catches := 0
## Resident errands by region: the step being worked on (ResidentErrands);
## absent until the host first asks.
var errands: Dictionary = {}
## Districts whose arrival stamp was already shown: {region: true}.
var arrival_stamps: Dictionary = {}
## Which features have opened and been looked at (FeatureUnlocks).
var unlocks: Dictionary = FeatureUnlocks.fresh()
## Parts, film, refits and best fights; every change goes through RefitLedger.
var refit: Dictionary = RefitLedger.fresh()
## The last save did not reach the disk.
var save_trouble := false
## One sentence for the player when the save had to be rescued; main shows it.
var load_news := ""
## Files the last load could not use. The next save moves them aside instead of
## rotating them over a good backup.
var _bad_files: Array[String] = []
var _extra_fields: Dictionary = {}
var _loading := false
var _suppress_changed_save := false
static var _normal_sources := {}
var _game_photo_decoder_invocations := 0
var _game_photo_original_decoder_invocations := 0

func _ready() -> void:
	if not _guard_test_save_path("startup"):
		return
	changed.connect(_on_changed)
	load_progress()

func grant_photo(source_id: String, metadata: Dictionary = {}) -> bool:
	if source_id.is_empty():
		return false
	if photos.has(source_id):
		return false
	photos[source_id] = metadata.duplicate(true)
	changed.emit()
	return true

## The regional card and its visit flag become visible only after one durable write.
func record_region_story_visit(region: String, thumbnail: String, original: String) -> bool:
	var photo_id := RegionalVisit.photo_id(region)
	if photo_id.is_empty() or current_region != region:
		return false
	var had_photo := photos.has(photo_id)
	var prior_visit: Variant = visited.get(region)
	var had_visit: bool = prior_visit == true
	if had_photo and had_visit:
		return true
	if not had_photo:
		if thumbnail.is_empty() or original.is_empty():
			return false
		if _read_game_photo_image(photo_id, thumbnail, {}) == null or _read_game_photo_original_image(photo_id, original) == null:
			return false
		photos[photo_id] = {"story_region": region, "frames": [thumbnail], "original_frames": [original]}
	visited[region] = true
	if not save_progress():
		if not had_photo:
			photos.erase(photo_id)
		if prior_visit == null:
			visited.erase(region)
		else:
			visited[region] = prior_visit
		return false
	var previous_suppression := _suppress_changed_save
	_suppress_changed_save = true
	changed.emit()
	_suppress_changed_save = previous_suppression
	return true

## Only the non-story stops get here. A greeting also commits the visit
## flag, so it uses record_region_story_visit even on the postcard stage.
func record_postcard(id: String, thumbnail: String, original: String) -> bool:
	var stop := PostcardStops.lookup(id)
	if stop.is_empty() or stop.region != current_region or stop.kind == "story":
		return false
	if photos.has(id): return true
	return _store_keepsake(id, {"landmark":stop.anchor}, thumbnail, original)


func record_party_photo(details: Dictionary, thumbnail: String, original: String) -> bool:
	if photos.has(ClosingParty.ID) or not ClosingParty.validate(self, details): return false
	return _store_keepsake(ClosingParty.ID, {"print": details.print, "seat": details.seat}, thumbnail, original)


func record_finale_photo(details: Dictionary, thumbnail: String, original: String) -> bool:
	if photos.has(Finale.ID) or not Finale.validate(self, details): return false
	return _store_keepsake(Finale.ID, {"scenery": details.scenery, "answer": details.answer}, thumbnail, original)


## The best moment of a won boss fight. Every boss has one place: the next win
## puts its picture there instead of the old one.
## `middle` is where in its width the two of them stand, 0 to 1.
func record_boss_photo(boss: String, thumbnail: String, original: String, middle := 0.5) -> bool:
	var id := BossPhotos.id_of(boss)
	return not id.is_empty() and _store_keepsake(id, {"boss": boss, "middle": snappedf(middle, 0.001)}, thumbnail, original)


func _store_keepsake(id: String, record: Dictionary, thumbnail: String, original: String) -> bool:
	if thumbnail.is_empty() or original.is_empty(): return false
	if _read_game_photo_image(id, thumbnail, {}) == null or _read_game_photo_original_image(id, original) == null:
		return false
	record["frames"] = [thumbnail]
	record["original_frames"] = [original]
	var before: Variant = photos.get(id)
	photos[id] = record
	if not save_progress():
		if before == null: photos.erase(id)
		else: photos[id] = before
		return false
	var previous_suppression := _suppress_changed_save
	_suppress_changed_save = true
	changed.emit()
	_suppress_changed_save = previous_suppression
	return true


func errand_step(region: String) -> int:
	return int(errands.get(region, -1))

## Moves an errand from `from_step` (-1 = not asked yet) to the next step with
## one durable write; the last step is finished only by record_errand_photo.
func advance_errand(region: String, from_step: int) -> bool:
	if not ResidentErrands.has(region) or from_step < -1 or from_step >= ResidentErrands.PHOTO_STEP or errand_step(region) != from_step:
		return false
	errands[region] = from_step + 1
	if not save_progress():
		if from_step < 0:
			errands.erase(region)
		else:
			errands[region] = from_step
		return false
	_suppress_changed_save = true
	changed.emit()
	_suppress_changed_save = false
	return true

## The errand photo and the finished errand are saved together, once; a replay
## (photo already kept) changes nothing.
func record_errand_photo(region: String, thumbnail: String, original: String) -> bool:
	var photo_id := ResidentErrands.photo_id(region)
	if photo_id.is_empty() or current_region != region:
		return false
	var had_photo := photos.has(photo_id)
	if had_photo:
		return errand_step(region) == ResidentErrands.DONE
	if errand_step(region) != ResidentErrands.PHOTO_STEP or thumbnail.is_empty() or original.is_empty():
		return false
	if _read_game_photo_image(photo_id, thumbnail, {}) == null or _read_game_photo_original_image(photo_id, original) == null:
		return false
	photos[photo_id] = {"story_errand": region, "frames": [thumbnail], "original_frames": [original]}
	errands[region] = ResidentErrands.DONE
	if not save_progress():
		photos.erase(photo_id)
		errands[region] = ResidentErrands.PHOTO_STEP
		return false
	_suppress_changed_save = true
	changed.emit()
	_suppress_changed_save = false
	return true

func mark_prologue_seen() -> bool:
	if prologue_seen:
		return true
	prologue_seen = true
	if not save_progress():
		prologue_seen = false
		return false
	return true

## A saved position is three finite numbers within the island's reach; anything else is "unknown".
func _loaded_position(value: Variant) -> Vector3:
	if typeof(value) != TYPE_ARRAY or value.size() != 3: return Vector3.INF
	for part: Variant in value:
		if typeof(part) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(part)) or absf(float(part)) > 1000.0: return Vector3.INF
	return Vector3(float(value[0]), float(value[1]), float(value[2]))

func set_current_region(region: String) -> bool:
	if not SUPPORTED_REGIONS.has(region):
		return false
	if current_region == region:
		return true
	var previous := current_region
	current_region = region
	if not save_progress():
		current_region = previous
		return false
	# Main refreshes after replacing the world; changed would save a second time.
	return true

## Record the first arrival in a district. True only the first time, once it
## is saved; the welcome island and unknown regions never get a stamp.
func stamp_arrival(region: String) -> bool:
	if region == "welcome" or not SUPPORTED_REGIONS.has(region) or arrival_stamps.has(region):
		return false
	arrival_stamps[region] = true
	if not save_progress():
		arrival_stamps.erase(region)
		return false
	return true

func has_seen_tutorial(game_id: String) -> bool:
	return _is_rewardable_game_id(game_id) and tutorial_seen_games.has(game_id)

func mark_game_tutorial_seen(game_id: String) -> bool:
	if not _is_rewardable_game_id(game_id):
		return false
	if tutorial_seen_games.has(game_id):
		return true
	tutorial_seen_games.append(game_id)
	if not save_progress():
		tutorial_seen_games.erase(game_id)
		return false
	return true

func has_attempted_game(game_id: String) -> bool:
	return _is_rewardable_game_id(game_id) and attempted_games.has(game_id)

func mark_game_attempted(game_id: String) -> bool:
	if not _is_rewardable_game_id(game_id):
		return false
	if attempted_games.has(game_id):
		return true
	attempted_games.append(game_id)
	if not save_progress():
		attempted_games.erase(game_id)
		return false
	return true

## Keeps the best score and medal of an instant map game. Each medal tier pays
## its coins only the first time it is reached; nothing changes if the save fails.
func record_field_result(id: String, score: int, medal: int, coin_scale := 1) -> Dictionary:
	var previous: Dictionary = field_records.get(id, {})
	var old_best := int(previous.get("best", 0))
	var old_medal := int(previous.get("medal", 0))
	score = clampi(score, 0, MAX_FIELD_SCORE)
	medal = clampi(medal, 0, FIELD_MEDAL_COINS.size())
	var result := {"saved": true, "coins": 0, "best": old_best, "medal": old_medal, "new_best": false}
	if id.is_empty() or (score <= old_best and medal <= old_medal):
		return result
	var gained := 0
	for tier in range(old_medal, medal):
		gained += int(FIELD_MEDAL_COINS[tier]) * maxi(1, coin_scale)
	var previous_coins := coins
	var had_record := field_records.has(id)
	field_records[id] = {"best": maxi(old_best, score), "medal": maxi(old_medal, medal)}
	coins = mini(MAX_COINS, coins + gained)
	if not save_progress():
		coins = previous_coins
		if had_record:
			field_records[id] = previous
		else:
			field_records.erase(id)
		result.saved = false
		return result
	_suppress_changed_save = true
	changed.emit()
	_suppress_changed_save = false
	result.coins = coins - previous_coins
	result.best = maxi(old_best, score)
	result.medal = maxi(old_medal, medal)
	result.new_best = score > old_best
	return result

## Changes the refit ledger through `change` and saves; nothing sticks if the
## save fails. Returns what `change` returned, or null.
## `quiet` skips the island-wide refresh, for changes nothing on screen shows.
func update_refit(change: Callable) -> Variant:
	var before := refit.duplicate(true)
	var outcome: Variant = change.call(refit)
	if not save_progress():
		refit = before
		return null
	_suppress_changed_save = true
	changed.emit()
	_suppress_changed_save = false
	return outcome

## Film and parts earned in games since the last look: x parts, y film.
## Not saved on its own: the claim is worked out from the collection, so if the
## game dies before the next ordinary save it is simply worked out again.
func claim_refit_income() -> Vector2i:
	var devils := 0
	for zone: String in ZONES: devils += devil_count(zone)
	var medals := 0
	var golds := 0
	for id: String in field_records:
		var medal := int(field_records[id].get("medal", 0))
		medals += int(medal >= 1)
		golds += int(medal >= 3)
	var counts := [normal_count(), devils, medals, golds]
	if refit.claimed == counts: return Vector2i.ZERO
	return RefitLedger.claim(refit, counts)

## One more catch of the roaming thief: coins every time, the keepsake stamp
## exactly once on the last catch. Nothing changes if the save fails.
func record_thief_catch() -> Dictionary:
	var result := {"saved": false, "catches": thief_catches, "coins": 0, "rewarded": false}
	if thief_catches >= THIEF_CATCH_GOAL:
		return result
	var previous_coins := coins
	var rewarded := thief_catches + 1 >= THIEF_CATCH_GOAL and not achievements.has(THIEF_ACHIEVEMENT)
	thief_catches += 1
	coins = mini(MAX_COINS, coins + THIEF_CATCH_COINS)
	if rewarded:
		achievements[THIEF_ACHIEVEMENT] = true
	if not save_progress():
		thief_catches -= 1
		coins = previous_coins
		if rewarded:
			achievements.erase(THIEF_ACHIEVEMENT)
		return result
	_suppress_changed_save = true
	changed.emit()
	_suppress_changed_save = false
	if rewarded:
		achievement_unlocked.emit(THIEF_ACHIEVEMENT)
	return {"saved": true, "catches": thief_catches, "coins": coins - previous_coins, "rewarded": rewarded}

## An island event's souvenir sticker, kept once and never spent. It is not a
## game photo, so it never counts toward sticker totals or gates. The frame is
## the player's own shot of the moment (empty when no picture could be taken).
func record_event_sticker(sticker: String, frame_path: String = "", original_path: String = "") -> bool:
	var row := IslandEventCatalog.for_sticker(sticker)
	if row.is_empty() or photos.has(sticker):
		return false
	var record := {"island_event": str(row.id), "frames": [frame_path] if not frame_path.is_empty() else []}
	if not original_path.is_empty():
		record["original_frames"] = [original_path]
	photos[sticker] = record
	if not save_progress():
		photos.erase(sticker)
		return false
	changed.emit()
	return true

## The album photo an other space's finale keeps: the backstage curtain call,
## or 倒倒's selfie of you when the curtain fell early. Neither is a card.
static func rift_photo_id(zone: String, selfie := false) -> String:
	return RiftCatalog.photo_id(zone, selfie)


## Every devil sticker of `zone` is kept: its other space is open.
func rift_open(zone: String) -> bool:
	return devil_count(zone) >= 12


## An other-space finale ended. A curtain call keeps the backstage photo the
## first time (later ones only raise the best score) and pays coins; an early
## curtain keeps 倒倒's selfie once. Nothing changes if the save fails.
func record_rift_result(zone: String, cleared: bool, score: int, medal: int, thumbnail := "", original := "") -> Dictionary:
	var result := {"saved": false, "first": false, "coins": 0, "kept": false}
	if not rift_open(zone):
		return result
	var photo_id := rift_photo_id(zone, not cleared)
	var previous_photo: Variant = photos.get(photo_id)
	var previous_coins := coins
	var first := cleared and previous_photo == null
	if previous_photo == null:
		var record := {"rift": zone, "frames": [thumbnail] if not thumbnail.is_empty() else []}
		if not original.is_empty():
			record["original_frames"] = [original]
		if cleared:
			record["best"] = score
			record["medal"] = medal
		photos[photo_id] = record
		result.kept = true
	elif cleared:
		var updated: Dictionary = (previous_photo as Dictionary).duplicate(true)
		updated["best"] = maxi(int(updated.get("best", 0)), score)
		updated["medal"] = maxi(int(updated.get("medal", 0)), medal)
		photos[photo_id] = updated
	if cleared:
		coins = mini(MAX_COINS, coins + (RIFT_FIRST_COINS if first else RIFT_REPEAT_COINS))
	if not save_progress():
		coins = previous_coins
		if previous_photo == null:
			photos.erase(photo_id)
		else:
			photos[photo_id] = previous_photo
		return result
	_suppress_changed_save = true
	changed.emit()
	_suppress_changed_save = false
	result.saved = true
	result.first = first
	result.coins = coins - previous_coins
	return result


## Pays a recommended booth's medal coins at the daily rate, once per medal
## tier per booth per day; nothing changes if the save fails.
func record_daily_pick_medal(game_id: String, medal: int, day: String) -> Dictionary:
	medal = clampi(medal, 0, FIELD_MEDAL_COINS.size())
	var result := {"saved": true, "coins": 0}
	var same_day := str(daily_bonus.get("day", "")) == day
	var paid: Dictionary = daily_bonus.get("paid", {}) if same_day else {}
	var old_medal := int(paid.get(game_id, 0))
	if game_id.is_empty() or day.is_empty() or medal <= old_medal:
		return result
	var gained := 0
	for tier in range(old_medal, medal):
		gained += int(FIELD_MEDAL_COINS[tier]) * DAILY_PICK_COIN_SCALE
	var previous_bonus := daily_bonus.duplicate(true)
	var previous_coins := coins
	paid = paid.duplicate()
	paid[game_id] = medal
	daily_bonus = {"day": day, "paid": paid}
	coins = mini(MAX_COINS, coins + gained)
	if not save_progress():
		coins = previous_coins
		daily_bonus = previous_bonus
		result.saved = false
		return result
	_suppress_changed_save = true
	changed.emit()
	_suppress_changed_save = false
	result.coins = coins - previous_coins
	return result

## Keeps the first fail moment of an arcade game; later fails change nothing.
func record_fail_sticker(game_id: String, frame_path: String, state: Dictionary) -> bool:
	var definition := GameCatalog.find(game_id)
	if fail_stickers.has(game_id) or fail_stickers.size() >= MAX_FAIL_STICKERS or not bool(definition.get("arcade", false)) or definition.get("id", "") != game_id:
		return false
	if not frame_path.is_empty() and not _valid_fail_frame(frame_path):
		frame_path = ""
	var replay := JSON.stringify(JSON.from_native(state))
	if replay.length() > MAX_FAIL_REPLAY_CHARS:
		replay = ""
	fail_stickers[game_id] = {"frame": frame_path, "replay": replay}
	if not save_progress():
		fail_stickers.erase(game_id)
		return false
	_suppress_changed_save = true
	changed.emit()
	_suppress_changed_save = false
	return true

## Keep a sticker from the machine. `swap` is the place of the one it replaces,
## asked for only when the album is full.
func add_print(record: Dictionary, swap := -1) -> bool:
	var clean := PrintStore.valid_prints([record])
	if clean.is_empty() or (prints.size() >= PrintStore.MAX_PRINTS and (swap < 0 or swap >= prints.size())): return false
	var before := prints.duplicate()
	if prints.size() >= PrintStore.MAX_PRINTS: prints.remove_at(swap)
	prints.append(clean[0])
	if save_progress(): return true
	prints = before
	return false

## Note a finished ride, the extra passenger in its photo, or its sticker going up.
func note_ride(id: String, change: Dictionary) -> bool:
	var before := rides.duplicate(true)
	var row: Dictionary = rides.get(id, {"rides": 0, "pasted": false, "guest": false}).duplicate()
	row.rides = mini(int(row.rides) + int(change.get("rides", 0)), 9999)
	for key: String in ["pasted", "guest"]: row[key] = row[key] or change.get(key) == true
	rides[id] = row
	if save_progress(): return true
	rides = before
	return false

## Somebody told the player which photo they would like, or got it. The coins come
## once, with the photo; nothing changes if the save fails.
## How far the open-ended run of a game got; it lives with the other records.
static func strip_record(game_id: String) -> String:
	return "strip-" + game_id


## The welcome games give their sticker for a lost round too, so having passed one
## is kept on its own. It is no medal: nothing is paid for it.
static func pass_record(game_id: String) -> String:
	return "pass-" + game_id


func has_passed(game_id: String) -> bool:
	var devil: Variant = photos.get(str(GameCatalog.identity(game_id).get("devil_photo_id", "")))
	return field_records.has(pass_record(game_id)) or (devil is Dictionary and bool(devil.get("challenge_earned", false)))


func best_strip(game_id: String) -> int:
	return int(field_records.get(strip_record(game_id), {}).get("best", 0))


func note_wish(person: String, stage: int, frame := "", reward := 0) -> bool:
	if stage <= int(wishes.get(person, {}).get("stage", 0)): return false
	var before := wishes.duplicate(true)
	var had := coins
	wishes[person] = {"stage": stage, "frame": frame}
	coins = mini(MAX_COINS, coins + reward)
	if save_progress():
		if reward > 0: changed.emit()
		return true
	wishes = before
	coins = had
	return false

func ride_whole(id: String) -> bool:
	return bool(rides.get(id, {}).get("pasted", false))

## Photo stickers per zone, which is what opens up stamps in the machine.
func photo_counts() -> Dictionary:
	var counts := {}
	for zone: String in ZONES: counts[zone] = normal_count_for_zone(zone)
	counts["theatre"] = 1 if photos.keys().any(func(key: String) -> bool: return key.begins_with("photo-theatre")) else 0
	return counts

## The picture state saved with a fail sticker, or {} when there is none.
func fail_replay(game_id: String) -> Dictionary:
	var text := str(fail_stickers.get(game_id, {}).get("replay", ""))
	var parsed: Variant = JSON.parse_string(text) if not text.is_empty() else null
	var state: Variant = JSON.to_native(parsed) if parsed != null else null
	return state if state is Dictionary else {}

func _valid_fail_frame(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var length := file.get_length()
	file.close()
	return length >= 45 and length <= MAX_FAIL_FRAME_BYTES

func set_time_phase(value: String) -> bool:
	if not TimeOfDay.phase_ids().has(value):
		return false
	if settings.get("time_phase", TimeOfDay.DEFAULT_PHASE) == value:
		return true
	var previous := str(settings.get("time_phase", TimeOfDay.DEFAULT_PHASE))
	settings["time_phase"] = value
	if not save_progress():
		settings["time_phase"] = previous
		return false
	changed.emit()
	return true

func collect_time_postcard(value: String, frame_path: String, original_path: String = "") -> bool:
	if not TimeOfDay.phase_ids().has(value):
		return false
	if settings.get("time_phase", TimeOfDay.DEFAULT_PHASE) != value or not FileAccess.file_exists(frame_path):
		return false
	var frame := Image.load_from_file(frame_path)
	if frame == null or frame.get_width() != 320 or frame.get_height() != 180:
		return false
	var valid_original := ""
	if not original_path.is_empty():
		if _read_game_photo_original_image(TimeOfDay.postcard_id(value), original_path) == null:
			return false
		valid_original = original_path
	var source_id := TimeOfDay.postcard_id(value)
	if photos.has(source_id):
		return false
	var previous_coins := coins
	coins = mini(clampi(coins, 0, MAX_COINS) + 20, MAX_COINS)
	photos[source_id] = {"time_phase": value, "frames": [frame_path]}
	if not valid_original.is_empty():
		photos[source_id]["original_frames"] = [valid_original]
	var completes_set := true
	for postcard in TimeOfDay.all_postcard_ids():
		if not photos.has(postcard):
			completes_set = false
			break
	var newly_unlocked := completes_set and not achievements.has(TimeOfDay.ACHIEVEMENT_ALL_POSTCARDS)
	if newly_unlocked:
		achievements[TimeOfDay.ACHIEVEMENT_ALL_POSTCARDS] = true
	if not save_progress():
		coins = previous_coins
		photos.erase(source_id)
		if newly_unlocked:
			achievements.erase(TimeOfDay.ACHIEVEMENT_ALL_POSTCARDS)
		return false
	if newly_unlocked:
		achievement_unlocked.emit(TimeOfDay.ACHIEVEMENT_ALL_POSTCARDS)
	changed.emit()
	return true

func complete_game(game_id: String, devil: bool, assisted: bool = false) -> bool:
	var identity := GameCatalog.identity(game_id)
	if identity.is_empty() or identity.id != game_id:
		return false
	var cards := {identity.photo_id: {"game_id": game_id, "assisted": assisted, "devil": false}}
	if devil:
		cards[identity.devil_photo_id] = {"game_id": game_id, "assisted": assisted, "devil": true, "challenge_earned": true}
	return _award_game_cards(identity, cards, devil)

func complete_retake(game_id: String, devil: bool, saved_frames: Array, saved_original_frames: Array) -> bool:
	var identity := GameCatalog.identity(game_id)
	if identity.is_empty() or identity.id != game_id or not has_attempted_game(game_id):
		return false
	var photo_id: String = identity.devil_photo_id if devil else identity.photo_id
	if photos.has(photo_id) or saved_frames.is_empty() or saved_frames.size() > MAX_GAME_PHOTO_FRAMES or saved_original_frames.size() != saved_frames.size():
		return false
	var frames := _validated_game_photo_frames(photo_id, saved_frames)
	var originals := _validated_game_photo_original_frames(photo_id, saved_original_frames)
	if frames.size() != saved_frames.size() or originals.size() != saved_original_frames.size():
		return false
	return _award_game_cards(identity, {photo_id: {"game_id": game_id, "devil": devil, "acquisition_method": "retake", "challenge_earned": false, "frames": frames, "original_frames": originals}}, false)

# Both acquisition paths commit rewards before exposing any success signal.
func _award_game_cards(identity: Dictionary, cards: Dictionary, challenge_earned: bool) -> bool:
	var previous_photos := photos.duplicate(true)
	var previous_achievements := achievements.duplicate(true)
	var previous_coins := coins
	var previous_receipts := wardrobe_rewarded_games.duplicate()
	var previous_pending := platform_pending_achievements.duplicate()
	var game_id: String = identity.id
	if not wardrobe_rewarded_games.has(game_id):
		if not photos.has(identity.photo_id) and not photos.has(identity.devil_photo_id):
			coins = mini(clampi(coins, 0, MAX_COINS) + 40, MAX_COINS)
		wardrobe_rewarded_games.append(game_id)
	for photo_id: String in cards:
		if not photos.has(photo_id):
			photos[photo_id] = cards[photo_id]
	if challenge_earned and photos.get(identity.devil_photo_id) is Dictionary:
		photos[identity.devil_photo_id]["challenge_earned"] = true
	var candidates: Array[String] = [identity.achievement_id]
	if _has_complete_game_set("welcome", false):
		candidates.append("ACH_WELCOME_CLEAR")
	if _has_complete_game_set("welcome", true):
		candidates.append("ACH_WELCOME_DEVILS")
	var all_devils := true
	for zone in ZONES:
		if devil_count(zone) < 12:
			all_devils = false
			break
	if all_devils:
		candidates.append("ACH_ALL_DEVILS")
	var newly_unlocked: Array[String] = []
	for id in candidates:
		if achievements.has(id):
			continue
		achievements[id] = true
		newly_unlocked.append(id)
		# Persist the platform queue with the reward before SteamBridge observes its signal.
		if not platform_pending_achievements.has(id):
			platform_pending_achievements.append(id)
	if photos == previous_photos and wardrobe_rewarded_games == previous_receipts and newly_unlocked.is_empty():
		return true
	if not save_progress():
		photos = previous_photos
		achievements = previous_achievements
		coins = previous_coins
		wardrobe_rewarded_games = previous_receipts
		platform_pending_achievements = previous_pending
		return false
	var previous_suppression := _suppress_changed_save
	_suppress_changed_save = true
	for id in newly_unlocked:
		achievement_unlocked.emit(id)
	changed.emit()
	_suppress_changed_save = previous_suppression
	return true

## Attach saved gameplay captures to cards already granted by complete_game.
## Ordinary and devil records share paths; this method never grants a card.
func attach_welcome_game_photo_frames(game_id: String, saved_frames: Array, include_devil: bool, saved_original_frames: Array = []) -> bool:
	if _welcome_game_number(game_id) == 0:
		return false
	return attach_game_photo_frames(game_id, saved_frames, include_devil, saved_original_frames)

func attach_game_photo_frames(game_id: String, saved_frames: Array, include_devil: bool, saved_original_frames: Array = []) -> bool:
	var identity := GameCatalog.identity(game_id)
	if identity.is_empty() or identity.id != game_id:
		push_warning("Cannot attach gameplay thumbnails for unknown game '%s'." % game_id)
		return false
	var ordinary_id: String = identity.photo_id
	if not photos.has(ordinary_id) or not photos[ordinary_id] is Dictionary:
		push_warning("Cannot attach gameplay thumbnails: collected ordinary photo '%s' is missing." % ordinary_id)
		return false
	var devil_id: String = identity.devil_photo_id
	var targets: Array[String] = []
	for photo_id: String in [ordinary_id, devil_id] if include_devil else [ordinary_id]:
		if photos.get(photo_id) is Dictionary and photos[photo_id].get("acquisition_method", "") != "retake":
			targets.append(photo_id)
	if targets.is_empty():
		return true
	var image_cache: Dictionary = {}
	var valid_frames := _validated_game_photo_frames(ordinary_id, saved_frames, image_cache)
	if valid_frames.is_empty():
		var fallback_id: String = targets[0]
		valid_frames = _validated_game_photo_frames(fallback_id, photos[fallback_id].get("frames", []), image_cache)
	if valid_frames.is_empty():
		push_warning("No readable 320x180 gameplay thumbnails are available for collected photo '%s'." % ordinary_id)
		return false
	var valid_originals := _validated_game_photo_original_frames(ordinary_id, saved_original_frames)
	var previous: Dictionary = {}
	for photo_id in targets:
		previous[photo_id] = photos[photo_id].duplicate(true)
		photos[photo_id]["frames"] = valid_frames.duplicate()
		if not valid_originals.is_empty():
			photos[photo_id]["original_frames"] = valid_originals.duplicate()
	if not save_progress():
		for photo_id in previous:
			photos[photo_id] = previous[photo_id]
		push_error("Could not save gameplay thumbnail paths for '%s'." % ordinary_id)
		return false
	return true

## Add legacy devil-card thumbnails only when their ordinary card has a readable saved image.
## The migration updates existing metadata; it never creates or rewards a card.
func _backfill_legacy_devil_photo_frames() -> bool:
	var changed_any := false
	var image_cache: Dictionary = {}
	for game_number in range(1, 13):
		var devil_id := "photo-welcome-devil-%d" % game_number
		if not photos.has(devil_id) or not photos[devil_id] is Dictionary:
			continue
		var devil_photo: Dictionary = photos[devil_id]
		var ordinary_record: Variant = photos.get("photo-welcome-game-%d" % game_number)
		if devil_photo.get("acquisition_method", "") == "retake" or (ordinary_record is Dictionary and ordinary_record.get("acquisition_method", "") == "retake"):
			continue
		var current_frames := _validated_game_photo_frames(devil_id, devil_photo.get("frames", []), image_cache)
		if not current_frames.is_empty():
			if devil_photo.get("frames", []) != current_frames:
				devil_photo["frames"] = current_frames
				changed_any = true
			if not devil_photo.has("original_frames"):
				var ordinary_with_originals: Variant = photos.get("photo-welcome-game-%d" % game_number, {})
				if ordinary_with_originals is Dictionary:
					var shared_originals := _validated_game_photo_original_frames(devil_id, ordinary_with_originals.get("original_frames", []))
					if not shared_originals.is_empty():
						devil_photo["original_frames"] = shared_originals.duplicate()
						changed_any = true
			continue
		var ordinary_id := "photo-welcome-game-%d" % game_number
		if not photos.has(ordinary_id) or not photos[ordinary_id] is Dictionary:
			if devil_photo.has("frames"):
				devil_photo.erase("frames")
				changed_any = true
			continue
		var ordinary_photo: Dictionary = photos[ordinary_id]
		var source_frames := _validated_game_photo_frames(ordinary_id, ordinary_photo.get("frames", []), image_cache)
		if source_frames.is_empty():
			if devil_photo.has("frames"):
				devil_photo.erase("frames")
				changed_any = true
			continue
		devil_photo["frames"] = source_frames.duplicate()
		var source_originals := _validated_game_photo_original_frames(ordinary_id, ordinary_photo.get("original_frames", []))
		if not source_originals.is_empty():
			devil_photo["original_frames"] = source_originals.duplicate()
		changed_any = true
	return changed_any

func _validated_game_photo_original_frames(photo_id: String, frame_value: Variant) -> Array[String]:
	var valid: Array[String] = []
	if typeof(frame_value) != TYPE_ARRAY:
		if frame_value != null:
			push_warning("Photo '%s' has invalid 'original_frames' data (expected an array)." % photo_id)
		return valid
	if frame_value.size() > MAX_GAME_PHOTO_FRAME_CANDIDATES:
		push_warning("Photo '%s' has more than %d original screenshot entries; remaining entries are not inspected." % [photo_id, MAX_GAME_PHOTO_FRAME_CANDIDATES])
	var seen_paths: Dictionary = {}
	for frame_index in range(mini(frame_value.size(), MAX_GAME_PHOTO_FRAME_CANDIDATES)):
		var candidate: Variant = frame_value[frame_index]
		if typeof(candidate) != TYPE_STRING or str(candidate).strip_edges().is_empty():
			push_warning("Photo '%s' has an invalid original screenshot path value at index %d." % [photo_id, frame_index])
			break
		var path := str(candidate)
		if seen_paths.has(path):
			push_warning("Photo '%s' repeats an original screenshot path; later entries are ignored." % photo_id)
			break
		seen_paths[path] = true
		if valid.size() >= MAX_GAME_PHOTO_FRAMES:
			break
		if _read_game_photo_original_image(photo_id, path) == null:
			break
		valid.append(path)
	return valid

func _read_game_photo_original_image(photo_id: String, path: String) -> Image:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Photo '%s' original screenshot is missing or cannot be opened: '%s'." % [photo_id, path])
		return null
	var file_length := file.get_length()
	if file_length < 45 or file_length > MAX_GAME_PHOTO_FILE_BYTES:
		file.close()
		push_warning("Photo '%s' original screenshot has invalid size (%d bytes; allowed 45..%d)." % [photo_id, file_length, MAX_GAME_PHOTO_FILE_BYTES])
		return null
	var header := file.get_buffer(24)
	var signature := PackedByteArray([137, 80, 78, 71, 13, 10, 26, 10])
	if header.size() != 24 or header.slice(0, 8) != signature or header.slice(12, 16).get_string_from_ascii() != "IHDR" or _thumbnail_u32(header, 8) != 13:
		file.close()
		push_warning("Photo '%s' original screenshot has no standard PNG IHDR header." % photo_id)
		return null
	var width := _thumbnail_u32(header, 16)
	var height := _thumbnail_u32(header, 20)
	if width <= 0 or height <= 0 or width > MAX_GAME_PHOTO_ORIGINAL_PIXELS or height > MAX_GAME_PHOTO_ORIGINAL_PIXELS or width * height > MAX_GAME_PHOTO_ORIGINAL_PIXELS:
		file.close()
		push_warning("Photo '%s' original screenshot dimensions %dx%d exceed the 4-megapixel limit; decoder was not called." % [photo_id, width, height])
		return null
	file.seek(0)
	var png_bytes := file.get_buffer(file_length)
	file.close()
	if png_bytes.size() != file_length:
		push_warning("Photo '%s' original screenshot could not be read completely." % photo_id)
		return null
	var image := Image.new()
	_game_photo_original_decoder_invocations += 1
	var decode_error: Error = image.load_png_from_buffer(png_bytes)
	if decode_error != OK or image.is_empty() or image.get_width() != width or image.get_height() != height:
		push_warning("Photo '%s' original screenshot could not be decoded safely (%s)." % [photo_id, error_string(decode_error)])
		return null
	return image

func _validated_game_photo_frames(photo_id: String, frame_value: Variant, image_cache: Dictionary = {}) -> Array[String]:
	var valid: Array[String] = []
	if typeof(frame_value) != TYPE_ARRAY:
		if frame_value != null:
			push_warning("Photo '%s' has invalid 'frames' data (expected an array)." % photo_id)
		return valid
	if frame_value.size() > MAX_GAME_PHOTO_FRAME_CANDIDATES:
		push_warning("Photo '%s' has %d screenshot entries; only the first %d will be inspected." % [photo_id, frame_value.size(), MAX_GAME_PHOTO_FRAME_CANDIDATES])
	var inspected_count := mini(frame_value.size(), MAX_GAME_PHOTO_FRAME_CANDIDATES)
	var seen_paths: Dictionary = {}
	for frame_index in range(inspected_count):
		var candidate: Variant = frame_value[frame_index]
		if typeof(candidate) != TYPE_STRING or str(candidate).strip_edges().is_empty():
			push_warning("Photo '%s' has an invalid screenshot path value at index %d: %s." % [photo_id, frame_index, str(candidate)])
			continue
		var path := str(candidate)
		if seen_paths.has(path):
			push_warning("Photo '%s' repeats screenshot path at index %d; duplicate ignored: '%s'." % [photo_id, frame_index, path])
			continue
		seen_paths[path] = true
		if valid.size() >= MAX_GAME_PHOTO_FRAMES:
			push_warning("Photo '%s' has more paths after the %d-image limit; remaining entries are not inspected (next: '%s')." % [photo_id, MAX_GAME_PHOTO_FRAMES, path])
			break
		if not FileAccess.file_exists(path):
			push_warning("Photo '%s' screenshot is missing: '%s'." % [photo_id, path])
			continue
		if _read_game_photo_image(photo_id, path, image_cache) == null:
			continue
		valid.append(path)
	return valid

func _read_game_photo_image(photo_id: String, path: String, image_cache: Dictionary) -> Image:
	if image_cache.has(path):
		return image_cache[path] as Image
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Photo '%s' screenshot cannot be opened: '%s'." % [photo_id, path])
		image_cache[path] = null
		return null
	var file_length := file.get_length()
	if file_length < 45 or file_length > MAX_GAME_PHOTO_FILE_BYTES:
		file.close()
		push_warning("Photo '%s' screenshot has invalid size (%d bytes; allowed 45..%d): '%s'." % [photo_id, file_length, MAX_GAME_PHOTO_FILE_BYTES, path])
		image_cache[path] = null
		return null
	var header := file.get_buffer(24)
	var signature := PackedByteArray([137, 80, 78, 71, 13, 10, 26, 10])
	if header.size() != 24 or header.slice(0, 8) != signature or header.slice(12, 16).get_string_from_ascii() != "IHDR" or _thumbnail_u32(header, 8) != 13:
		file.close()
		push_warning("Photo '%s' screenshot has no standard PNG IHDR header: '%s'." % [photo_id, path])
		image_cache[path] = null
		return null
	var width := _thumbnail_u32(header, 16)
	var height := _thumbnail_u32(header, 20)
	if width != 320 or height != 180:
		file.close()
		push_warning("Photo '%s' screenshot has unexpected IHDR dimensions %dx%d at '%s' (expected 320x180); decoder was not called." % [photo_id, width, height, path])
		image_cache[path] = null
		return null
	file.seek(0)
	var png_bytes := file.get_buffer(file_length)
	file.close()
	if png_bytes.size() != file_length:
		push_warning("Photo '%s' screenshot could not be read completely: '%s'." % [photo_id, path])
		image_cache[path] = null
		return null
	var image := Image.new()
	_game_photo_decoder_invocations += 1
	var decode_error: Error = image.load_png_from_buffer(png_bytes)
	if decode_error != OK or image.is_empty():
		push_warning("Photo '%s' screenshot could not be decoded (%s): '%s'." % [photo_id, error_string(decode_error), path])
		image_cache[path] = null
		return null
	if image.get_width() != 320 or image.get_height() != 180:
		push_warning("Photo '%s' decoded to unexpected dimensions %dx%d at '%s'." % [photo_id, image.get_width(), image.get_height(), path])
		image_cache[path] = null
		return null
	image_cache[path] = image
	return image

func _thumbnail_u32(bytes: PackedByteArray, offset: int) -> int:
	return (int(bytes[offset]) << 24) | (int(bytes[offset + 1]) << 16) | (int(bytes[offset + 2]) << 8) | int(bytes[offset + 3])

func set_appearance(key: String, value: String) -> bool:
	var options := WardrobeCatalog.options()
	if not options.has(key):
		return false
	for option: Dictionary in options[key]:
		if option.id == value:
			if appearance.get(key) == value:
				return true
			var previous_appearance := appearance.duplicate(true)
			appearance[key] = value
			if not _save_wardrobe_change():
				appearance = previous_appearance
				return false
			return true
	return false

func set_appearance_batch(values: Dictionary) -> bool:
	var options := WardrobeCatalog.options()
	var updated_appearance := appearance.duplicate(true)
	for key: Variant in values:
		if not options.has(key) or typeof(values[key]) != TYPE_STRING:
			return false
		var valid_value := false
		for option: Dictionary in options[key]:
			if option.id == values[key]:
				valid_value = true
				break
		if not valid_value:
			return false
		updated_appearance[str(key)] = values[key]
	if updated_appearance == appearance:
		return true
	var previous_appearance := appearance
	appearance = updated_appearance
	if not _save_wardrobe_change():
		appearance = previous_appearance
		return false
	return true

func buy_clothing(id: String) -> bool:
	var item := wardrobe_item(id)
	if item.is_empty() or id == "hat-none" or owned_clothes.has(id):
		return false
	var price := int(item.price)
	if coins < price:
		return false
	var previous_coins := coins
	var previous_owned := owned_clothes.duplicate()
	coins -= price
	owned_clothes.append(id)
	if not _save_wardrobe_change():
		coins = previous_coins
		owned_clothes = previous_owned
		return false
	return true

func equip_clothing(id: String) -> bool:
	var item := wardrobe_item(id)
	if item.is_empty() or (id != "hat-none" and not owned_clothes.has(id)):
		return false
	var slot: String = item.slot
	if not equipped.has(slot):
		return false
	if equipped[slot] == id:
		return true
	var previous_equipped := equipped.duplicate(true)
	equipped[slot] = id
	if not _save_wardrobe_change():
		equipped = previous_equipped
		return false
	return true

func _save_wardrobe_change() -> bool:
	if not save_progress():
		return false
	_suppress_changed_save = true
	changed.emit()
	_suppress_changed_save = false
	return true

func wardrobe_item(id: String) -> Dictionary:
	return WardrobeCatalog.item(id)

func wardrobe_items() -> Array:
	var items: Array = []
	for item: Dictionary in WardrobeCatalog.ITEMS:
		items.append(item.duplicate(true))
	return items

func appearance_options() -> Dictionary:
	return WardrobeCatalog.options()

func advance_quest(id: String, step: int) -> void:
	if id.is_empty() or step < 0:
		return
	quests[id] = maxi(int(quests.get(id, 0)), mini(step, 3))
	changed.emit()

func save_progress() -> bool:
	if not _guard_test_save_path("save"):
		return false
	var stored := _write_save()
	var first_trouble := not stored and not save_trouble
	save_trouble = not stored
	if first_trouble: save_failed.emit()
	return stored

func _write_save() -> bool:
	var path := _save_path()
	var directory := path.get_base_dir()
	if not DirAccess.dir_exists_absolute(directory):
		var mkdir_error := DirAccess.make_dir_recursive_absolute(directory)
		if mkdir_error != OK:
			push_error("Cannot create progress directory '%s': %s" % [directory, error_string(mkdir_error)])
			return false
	var safe_settings: Dictionary = DEFAULT_SETTINGS.duplicate(true)
	# Preserve forward-compatible settings while validating every known preference.
	for key: Variant in settings.keys():
		if not DEFAULT_SETTINGS.has(key):
			safe_settings[key] = settings[key]
	for key: Variant in DEFAULT_SETTINGS.keys():
		if not settings.has(key):
			continue
		var value: Variant = settings[key]
		var default_value: Variant = DEFAULT_SETTINGS[key]
		var valid := false
		if key == "locale":
			valid = typeof(value) == TYPE_STRING and _released_locales().has(str(value))
		elif key == "font_style":
			valid = typeof(value) == TYPE_STRING and ["rounded", "readable"].has(value)
		elif key == "graphics_quality":
			valid = typeof(value) == TYPE_STRING and RenderQuality.LEVELS.has(value)
		elif key == "time_phase":
			valid = typeof(value) == TYPE_STRING and TimeOfDay.phase_ids().has(value)
		elif typeof(default_value) == TYPE_BOOL:
			valid = typeof(value) == TYPE_BOOL
		elif key == "combat_keys":
			valid = value is Dictionary and value == CombatInput.clean(value)
		else:
			valid = typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value))
			if valid:
				var minimum := 0.0 if str(key).ends_with("_volume") else (1.0 if str(key) == "ui_scale" else 0.5)
				var maximum := 1.0 if str(key).ends_with("_volume") else (1.25 if str(key) == "ui_scale" else 2.0)
				valid = float(value) >= minimum and float(value) <= maximum
		if valid:
			safe_settings[key] = value
		else:
			push_warning("Invalid setting '%s' before save to %s; using its default." % [str(key), _save_path()])
	var payload := _extra_fields.duplicate(true)
	payload.merge({
		"version": SAVE_VERSION,
		"photos": photos,
		"achievements": achievements,
		"quests": quests,
		"settings": safe_settings,
		"visited": visited,
		"intro_seen": intro_seen,
		"prologue_seen": prologue_seen,
		"current_region": current_region,
		"player_position": [player_position.x, player_position.y, player_position.z] if player_position.is_finite() else [],
		"platform_pending_achievements": platform_pending_achievements,
		"appearance": appearance,
		"equipped": equipped,
		"owned_clothes": owned_clothes,
		"coins": coins,
		"wardrobe_rewarded_games": wardrobe_rewarded_games,
		"tutorial_seen_games": tutorial_seen_games,
		"attempted_games": _validated_attempted_games(attempted_games),
		"field_records": field_records,
		"daily_bonus": daily_bonus,
		"fail_stickers": fail_stickers,
		"prints": prints,
		"rides": rides,
		"wishes": wishes,
		"thief_catches": thief_catches,
		"arrival_stamps": arrival_stamps,
		"refit": refit,
		"errands": errands,
		"unlocks": unlocks,
	}, true)
	var temporary := path + ".tmp"
	if not _write_whole(temporary, JSON.stringify(payload, "\t")):
		return false
	if not _move_bad_files_aside():
		return false
	var backup := path + ".bak"
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(backup):
			var remove_backup_error := DirAccess.remove_absolute(backup)
			if remove_backup_error != OK:
				# A copy marked read-only by hand would stop every later save.
				FileAccess.set_read_only_attribute(backup, false)
				remove_backup_error = DirAccess.remove_absolute(backup)
			if remove_backup_error != OK:
				push_error("Cannot replace progress backup '%s': %s" % [backup, error_string(remove_backup_error)])
				return false
		var backup_error := DirAccess.rename_absolute(path, backup)
		if backup_error != OK:
			push_error("Cannot preserve previous progress at '%s': %s" % [backup, error_string(backup_error)])
			return false
	var commit_error := DirAccess.rename_absolute(temporary, path)
	if commit_error != OK:
		if FileAccess.file_exists(backup):
			DirAccess.rename_absolute(backup, path)
		push_error("Cannot atomically replace progress file '%s': %s" % [path, error_string(commit_error)])
		return false
	return true

## Writes `text` and reads it back: a full disk can cut a file short without an error.
func _write_whole(place: String, text: String) -> bool:
	var file := FileAccess.open(place, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write progress temporary file '%s': %s" % [place, error_string(FileAccess.get_open_error())])
		return false
	var whole := _put_text(file, text)
	file.flush()
	whole = whole and file.get_error() == OK
	file.close()
	if whole and FileAccess.get_file_as_bytes(place) == text.to_utf8_buffer():
		return true
	push_error("Progress temporary file '%s' is incomplete; the previous save is untouched." % place)
	DirAccess.remove_absolute(place)
	return false

## On its own so a check can stand in for a full disk.
func _put_text(file: FileAccess, text: String) -> bool:
	return file.store_string(text)

func _move_bad_files_aside() -> bool:
	for place: String in _bad_files.duplicate():
		if FileAccess.file_exists(place):
			var stamp := Time.get_datetime_string_from_system().replace(":", "").replace("-", "")
			var aside := "%s.broken-%s" % [place, stamp]
			var number := 2
			while FileAccess.file_exists(aside):
				aside = "%s.broken-%s-%d" % [place, stamp, number]
				number += 1
			var error := DirAccess.rename_absolute(place, aside)
			if error != OK:
				push_error("Cannot set damaged progress file '%s' aside: %s" % [place, error_string(error)])
				return false
		_bad_files.erase(place)
	return true

## Reads the save, or the newest older copy that still opens: ".bak" is the save
## before this one, ".old" the one the game was last opened with. ".old" is long
## on the disk by the time power is lost, which the two newest may not be.
func load_progress() -> void:
	if not _guard_test_save_path("load"):
		return
	var path := _save_path()
	var backup := path + ".bak"
	var oldest := path + ".old"
	load_news = ""
	_bad_files = []
	var interrupted := not FileAccess.file_exists(path) and FileAccess.file_exists(backup)
	if not interrupted and not FileAccess.file_exists(path):
		# A rescue that stopped halfway: the damaged files are already aside.
		interrupted = FileAccess.file_exists(oldest) and FileAccess.file_exists(path + ".tmp")
	var expected := interrupted or FileAccess.file_exists(path)
	var payload := {}
	var source := ""
	var hurt: Array[String] = []
	for place: String in [path, backup, oldest]:
		if not expected or not FileAccess.file_exists(place): continue
		var found := _read_save(place)
		if found.is_empty():
			_bad_files.append(place)
			continue
		if source.is_empty():
			source = place
			payload = found
			hurt = _damaged_fields(payload)
			if not hurt.is_empty(): _bad_files.append(place)
		else:
			for key: String in hurt.duplicate():
				if typeof(found.get(key)) == KEPT_TYPES[key]:
					payload[key] = found[key]
					hurt.erase(key)
					load_news = NEWS_REPAIRED
		if hurt.is_empty(): break
	if source == path and not hurt.is_empty(): load_news = NEWS_PARTLY
	if expected and source != path:
		if interrupted:
			push_warning("Progress file '%s' is missing; attempting backup '%s'." % [path, backup])
		else:
			push_error("Invalid progress data at '%s'; attempting backup." % path)
		load_news = NEWS_LOST if source.is_empty() else NEWS_RECOVERED
		if not source.is_empty(): push_warning("Recovered progress from backup '%s'." % source)
	if source.is_empty():
		_reset_memory()
		return
	if source == path and _bad_files.is_empty():
		var copy_error := DirAccess.copy_absolute(path, oldest)
		if copy_error != OK: push_warning("Cannot keep an older copy of the progress at '%s': %s" % [oldest, error_string(copy_error)])
	_apply_save(_validated_payload(payload, source))
	var migrated_frames := _backfill_legacy_devil_photo_frames()
	if migrated_frames and not save_progress():
		push_error("Could not persist legacy gameplay thumbnail migration to '%s'." % path)
	_suppress_changed_save = true
	changed.emit()
	_suppress_changed_save = false

func _damaged_fields(payload: Dictionary) -> Array[String]:
	var found: Array[String] = []
	for key: String in KEPT_TYPES:
		if payload.has(key) and typeof(payload[key]) != KEPT_TYPES[key]: found.append(key)
	return found

## Onboarding lines the player has already had (game/ui/coach.gd). Kept as a plain
## list among the save's extra fields; a damaged one only means a line shows twice.
## Written with the next ordinary save (leaving the game makes one), never on its own.
func has_seen_lesson(id: String) -> bool:
	var seen: Variant = _extra_fields.get("lessons_seen")
	return seen is Array and (seen as Array).has(id)

func lessons_seen() -> Array:
	var seen: Variant = _extra_fields.get("lessons_seen")
	return (seen as Array).duplicate() if seen is Array else []

func mark_lesson_seen(id: String) -> void:
	if has_seen_lesson(id): return
	var seen: Variant = _extra_fields.get("lessons_seen")
	var kept: Array = (seen as Array).duplicate() if seen is Array else []
	kept.append(id)
	_extra_fields["lessons_seen"] = kept

# --- What is open --------------------------------------------------------------------

## The one question every entrance asks: a menu key, a door, a tool of the sticker
## machine, somebody who wants to speak up. Ids are rows of feature_unlocks.json.
func has_feature(id: String) -> bool:
	return FeatureUnlocks.is_open(id, self)

## Rows that have opened since this was last asked, already kept; save when there are any.
func open_features() -> Array[Dictionary]:
	return FeatureUnlocks.note_opened(self)

func feature_is_new(id: String) -> bool:
	return FeatureUnlocks.is_new(id, self)

func mark_feature_seen(id: String) -> void:
	FeatureUnlocks.note_seen(id, self)

func reset_progress() -> void:
	_reset_memory()
	changed.emit()

func set_setting(key: String, value: Variant) -> void:
	if not DEFAULT_SETTINGS.has(key):
		return
	var default_value: Variant = DEFAULT_SETTINGS[key]
	if key == "locale":
		if typeof(value) != TYPE_STRING or not _released_locales().has(str(value)):
			push_warning("Invalid setting 'locale'; using zh_TW.")
			value = "zh_TW"
		settings[key] = value
		_apply_setting(key)
		changed.emit()
		return
	if key == "combat_keys":
		settings[key] = CombatInput.clean(value)
		_apply_setting(key)
		changed.emit()
		return
	if key == "graphics_quality":
		settings[key] = RenderQuality.normalize(value)
		_apply_setting(key)
		changed.emit()
		return
	if key == "font_style":
		if typeof(value) == TYPE_STRING and value == "pixel":
			value = "rounded"
		if typeof(value) != TYPE_STRING or not ["rounded", "readable"].has(value):
			push_warning("Invalid setting 'font_style'; using rounded.")
			value = "rounded"
		settings[key] = value
		_apply_setting(key)
		changed.emit()
		return
	if typeof(default_value) == TYPE_BOOL:
		if typeof(value) != TYPE_BOOL:
			return
		settings[key] = value
	else:
		if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)):
			return
		if key.ends_with("_volume"):
			settings[key] = clampf(float(value), 0.0, 1.0)
		elif key == "ui_scale":
			settings[key] = clampf(float(value), 1.0, 1.25)
		else:
			settings[key] = clampf(float(value), 0.5, 2.0)
	_apply_setting(key)
	changed.emit()

func normal_count() -> int:
	var count := 0
	for source_id in photos:
		if _is_canonical_normal_photo(str(source_id)):
			count += 1
	return count

func normal_count_for_zone(zone: String) -> int:
	var count := 0
	for source_id in photos:
		if _is_canonical_normal_photo(str(source_id), zone):
			count += 1
	return count

func devil_count(zone: String = "welcome") -> int:
	if not ZONES.has(zone):
		return 0
	var count := 0
	for index in range(1, 13):
		if photos.has("photo-%s-devil-%d" % [zone, index]):
			count += 1
	return count

func _unlock(id: String) -> void:
	if achievements.has(id):
		return
	achievements[id] = true
	achievement_unlocked.emit(id)
	changed.emit()

func _welcome_game_number(game_id: String) -> int:
	var index := WELCOME_GAME_IDS.find(game_id)
	return index + 1 if index >= 0 else 0

func _is_rewardable_game_id(game_id: String) -> bool:
	return GameCatalog.identity(game_id).get("id", "") == game_id and not game_id.is_empty()

func _has_complete_game_set(zone: String, devil: bool) -> bool:
	for index in range(1, 13):
		var card_id := "photo-%s-game-%d" % [zone, index]
		if devil:
			card_id = "photo-%s-devil-%d" % [zone, index]
		if not photos.has(card_id):
			return false
	return true

func _is_canonical_normal_photo(source_id: String, only_zone := "") -> bool:
	# Build from playable sources once. The eight premiere acts, demon
	# variants, postcards of the day and misspelled legacy keys never enter.
	if _normal_sources.is_empty():
		for zone in ZONES:
			for game in GameCatalog.definitions(zone):
				var identity := GameCatalog.identity(game.id)
				if not identity.is_empty() and identity.zone == zone:
					_normal_sources[identity.photo_id] = zone
			for id in [RegionalVisit.photo_id(zone), ResidentErrands.photo_id(zone)]:
				if not id.is_empty():
					_normal_sources[id] = zone
			for stop in PostcardStops.for_region(zone):
				_normal_sources[stop.id] = zone
		for suffix in ["explore-1", "explore-2", "explore-3", "story-1", "quest-1", "quest-2"]:
			_normal_sources["photo-welcome-" + suffix] = "welcome"
	var region := str(_normal_sources.get(source_id, ""))
	return not region.is_empty() and (only_zone.is_empty() or only_zone == region)

func _save_path() -> String:
	var override_path := OS.get_environment("SNAPLAND_SAVE_PATH")
	return override_path if not override_path.is_empty() else ProjectSettings.globalize_path(SAVE_FILE)

func _guard_test_save_path(operation: String) -> bool:
	if not _is_test_or_review_launch():
		return true
	var override_path := OS.get_environment("SNAPLAND_SAVE_PATH")
	var error_message := TestSaveGuard.validate_save_path(override_path, OS.get_user_data_dir())
	if error_message.is_empty():
		return true
	push_error("Save isolation guard blocked %s: %s" % [operation, error_message])
	if operation == "startup":
		get_tree().quit(1)
	return false

func _is_test_or_review_launch() -> bool:
	var arguments := OS.get_cmdline_args()
	var user_arguments := OS.get_cmdline_user_args()
	arguments.append_array(user_arguments)
	return TestSaveGuard.is_test_launch(arguments)

func _read_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	# A virus scanner or a sync tool may hold the file for a moment.
	for _attempt in 3:
		if file != null: break
		OS.delay_msec(120)
		file = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Cannot read progress file '%s': %s" % [path, error_string(FileAccess.get_open_error())])
		return {}
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	var parse_error := json.parse(text)
	if parse_error != OK or typeof(json.data) != TYPE_DICTIONARY:
		push_error("Corrupt progress file '%s' at line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return {}
	return json.data

func _validated_payload(payload: Dictionary, path: String) -> Dictionary:
	var result := payload.duplicate(true)
	for key in ["photos", "achievements", "quests", "settings", "visited"]:
		if result.has(key) and typeof(result[key]) != TYPE_DICTIONARY:
			push_error("Invalid '%s' field in progress file '%s'; using defaults for that field." % [key, path])
			result.erase(key)
	if result.has("quests") and typeof(result["quests"]) == TYPE_DICTIONARY:
		var safe_quests: Dictionary = result["quests"]
		for quest_id: Variant in safe_quests.keys():
			if not _valid_quest_step(safe_quests[quest_id]):
				push_error("Invalid quest step for '%s' in progress file '%s'; using default." % [str(quest_id), path])
				safe_quests.erase(quest_id)
	if result.has("settings") and typeof(result["settings"]) == TYPE_DICTIONARY:
		var safe_settings: Dictionary = result["settings"]
		for key: Variant in DEFAULT_SETTINGS.keys():
			if not safe_settings.has(key):
				continue
			var value: Variant = safe_settings[key]
			var default_value: Variant = DEFAULT_SETTINGS[key]
			var valid := typeof(default_value) == TYPE_BOOL and typeof(value) == TYPE_BOOL
			if str(key) == "time_phase":
				valid = typeof(value) == TYPE_STRING and TimeOfDay.phase_ids().has(value)
			if str(key) == "locale":
				valid = typeof(value) == TYPE_STRING and _released_locales().has(str(value))
			if str(key) == "font_style":
				# Saves from before ART-64 stored the old pixel default; it reads as rounded.
				if typeof(value) == TYPE_STRING and value == "pixel":
					value = "rounded"
					safe_settings[key] = value
				valid = typeof(value) == TYPE_STRING and ["rounded", "readable"].has(value)
			if str(key) == "combat_keys":
				# A damaged layout falls back to the standard keys.
				value = CombatInput.clean(value)
				safe_settings[key] = value
				valid = true
			if str(key) == "graphics_quality":
				valid = typeof(value) == TYPE_STRING and RenderQuality.LEVELS.has(value)
			if typeof(default_value) in [TYPE_INT, TYPE_FLOAT]:
				valid = typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value))
				if valid:
					var low := 0.0 if str(key).ends_with("_volume") else 0.5
					var high := 1.0 if str(key).ends_with("_volume") else 2.0
					valid = float(value) >= low and float(value) <= high
			if not valid:
				if str(key) in ["time_phase", "locale", "font_style", "graphics_quality"]:
					push_warning("Invalid setting '%s' in progress file '%s'; using default." % [str(key), path])
				else:
					push_error("Invalid setting '%s' in progress file '%s'; using default." % [str(key), path])
				safe_settings.erase(key)
	if result.has("platform_pending_achievements") and typeof(result["platform_pending_achievements"]) != TYPE_ARRAY:
		push_error("Invalid 'platform_pending_achievements' field in progress file '%s'; using defaults." % path)
		result.erase("platform_pending_achievements")
	for key in ["intro_seen"]:
		if result.has(key) and typeof(result[key]) != TYPE_BOOL:
			push_error("Invalid '%s' field in progress file '%s'; using default." % [key, path])
			result.erase(key)
	if result.has("prologue_seen") and typeof(result["prologue_seen"]) != TYPE_BOOL:
		push_warning("Invalid 'prologue_seen' field in progress file '%s'; treating as already seen." % path)
		result.erase("prologue_seen")
	if result.has("current_region") and (typeof(result["current_region"]) != TYPE_STRING or not SUPPORTED_REGIONS.has(result["current_region"])):
		push_warning("Invalid 'current_region' field in progress file '%s'; using welcome." % path)
		result.erase("current_region")
	if result.has("tutorial_seen_games") and typeof(result["tutorial_seen_games"]) != TYPE_ARRAY:
		push_warning("Invalid 'tutorial_seen_games' field in progress file '%s'; using defaults." % path)
		result.erase("tutorial_seen_games")
	elif result.has("tutorial_seen_games"):
		var safe_tutorial_seen: Array = result["tutorial_seen_games"]
		for game_id: Variant in safe_tutorial_seen.duplicate():
			if typeof(game_id) != TYPE_STRING or not _is_rewardable_game_id(str(game_id)):
				push_warning("Invalid seen tutorial ID '%s' in progress file '%s'; skipping." % [str(game_id), path])
				safe_tutorial_seen.erase(game_id)
	if result.has("appearance"):
		if typeof(result.appearance) != TYPE_DICTIONARY:
			push_warning("Invalid 'appearance' field in progress file '%s'; using wardrobe defaults." % path)
			result.erase("appearance")
		else:
			var safe_appearance: Dictionary = result.appearance
			var options := WardrobeCatalog.options()
			for key: Variant in safe_appearance.keys():
				var valid := false
				if options.has(key) and typeof(safe_appearance[key]) == TYPE_STRING:
					for option: Dictionary in options[key]:
						if option.id == safe_appearance[key]:
							valid = true
							break
				if not valid:
					push_warning("Invalid appearance option '%s' in progress file '%s'; using default." % [str(key), path])
					safe_appearance.erase(key)
	if result.has("equipped") and typeof(result.equipped) == TYPE_DICTIONARY:
		var safe_equipped: Dictionary = result.equipped
		for slot: Variant in safe_equipped.keys():
			if not DEFAULT_EQUIPPED.has(slot):
				push_warning("Invalid wardrobe slot '%s' in progress file '%s'; skipping." % [str(slot), path])
				safe_equipped.erase(slot)
	for key in ["equipped", "owned_clothes"]:
		if result.has(key) and typeof(result[key]) != (TYPE_DICTIONARY if key == "equipped" else TYPE_ARRAY):
			push_warning("Invalid '%s' field in progress file '%s'; using wardrobe defaults." % [key, path])
			result.erase(key)
	if result.has("coins"):
		var saved_coins: Variant = result.coins
		if typeof(saved_coins) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(saved_coins)) or float(saved_coins) < 0.0 or float(saved_coins) > MAX_COINS or floor(float(saved_coins)) != float(saved_coins):
			push_warning("Invalid 'coins' field in progress file '%s'; using default." % path)
			result.erase("coins")
	if result.has("wardrobe_rewarded_games") and typeof(result.wardrobe_rewarded_games) != TYPE_ARRAY:
		push_warning("Invalid 'wardrobe_rewarded_games' field in progress file '%s'; using defaults." % path)
		result.erase("wardrobe_rewarded_games")
	elif result.has("wardrobe_rewarded_games"):
		var safe_rewarded_games: Array = result.wardrobe_rewarded_games
		for game_id: Variant in safe_rewarded_games.duplicate():
			if typeof(game_id) != TYPE_STRING or not _is_rewardable_game_id(str(game_id)):
				push_warning("Invalid completed game reward '%s' in progress file '%s'; skipping." % [str(game_id), path])
				safe_rewarded_games.erase(game_id)
	if result.has("attempted_games"):
		result["attempted_games"] = _validated_attempted_games(result["attempted_games"])
	return result

func _validated_attempted_games(value: Variant) -> Array[String]:
	var valid: Array[String] = []
	if value is Array:
		for definition: Dictionary in GameCatalog.all_definitions():
			if value.has(definition.id):
				valid.append(definition.id)
	return valid

## Ids are kept as saved so a game added or removed later loses nothing;
## only well-formed scores and medals are accepted.
func _validated_field_records(value: Variant) -> Dictionary:
	var valid := {}
	if not value is Dictionary:
		if value != null:
			push_warning("Invalid 'field_records' field in progress file '%s'; using defaults." % _save_path())
		return valid
	for id: Variant in value:
		var record: Variant = value[id]
		var best: Variant = record.get("best") if record is Dictionary else null
		var medal: Variant = record.get("medal") if record is Dictionary else null
		if typeof(id) != TYPE_STRING or str(id).is_empty() or not _valid_whole_number(best, MAX_FIELD_SCORE) or not _valid_whole_number(medal, FIELD_MEDAL_COINS.size()):
			push_warning("Invalid instant game record '%s' in progress file '%s'; skipping." % [str(id), _save_path()])
			continue
		valid[id] = {"best": int(best), "medal": int(medal)}
	return valid

func _validated_daily_bonus(value: Variant) -> Dictionary:
	if value is Dictionary and value.is_empty():
		return {}
	var day: Variant = value.get("day") if value is Dictionary else null
	var paid: Variant = value.get("paid") if value is Dictionary else null
	if typeof(day) != TYPE_STRING or str(day).length() != 10 or not paid is Dictionary:
		push_warning("Invalid 'daily_bonus' field in progress file '%s'; starting today fresh." % _save_path())
		return {}
	var valid := {}
	for id: Variant in paid:
		if typeof(id) == TYPE_STRING and not str(id).is_empty() and _valid_whole_number(paid[id], FIELD_MEDAL_COINS.size()):
			valid[id] = int(paid[id])
	return {"day": day, "paid": valid}

func _validated_fail_stickers(value: Variant) -> Dictionary:
	var valid := {}
	if not value is Dictionary:
		if value != null:
			push_warning("Invalid 'fail_stickers' field in progress file '%s'; using defaults." % _save_path())
		return valid
	for id: Variant in value:
		var record: Variant = value[id]
		var frame: Variant = record.get("frame") if record is Dictionary else null
		var replay: Variant = record.get("replay") if record is Dictionary else null
		if valid.size() >= MAX_FAIL_STICKERS or typeof(id) != TYPE_STRING or typeof(frame) != TYPE_STRING or typeof(replay) != TYPE_STRING or str(replay).length() > MAX_FAIL_REPLAY_CHARS:
			push_warning("Invalid fail sticker '%s' in progress file '%s'; skipping." % [str(id), _save_path()])
			continue
		valid[id] = {"frame": frame, "replay": replay}
	return valid

## Unknown regions are kept so a later errand loses nothing.
func _validated_errands(value: Variant) -> Dictionary:
	var valid := {}
	if not value is Dictionary:
		push_warning("Invalid 'errands' field in progress file '%s'; using defaults." % _save_path())
		return valid
	for region: Variant in value:
		if typeof(region) == TYPE_STRING and not str(region).is_empty() and _valid_whole_number(value[region], ResidentErrands.DONE):
			valid[region] = int(value[region])
		else:
			push_warning("Invalid errand '%s' in progress file '%s'; skipping." % [str(region), _save_path()])
	return valid

func _valid_whole_number(value: Variant, maximum: int) -> bool:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)):
		return false
	return float(value) >= 0.0 and float(value) <= maximum and floor(float(value)) == float(value)

func _apply_save(payload: Dictionary) -> void:
	_loading = true
	_reset_memory()
	for key in payload:
		if key not in ["version", "photos", "achievements", "quests", "settings", "visited", "intro_seen", "prologue_seen", "current_region", "platform_pending_achievements", "appearance", "equipped", "owned_clothes", "coins", "wardrobe_rewarded_games", "tutorial_seen_games", "attempted_games", "field_records", "daily_bonus", "fail_stickers", "prints", "rides", "wishes", "player_position", "thief_catches", "errands", "arrival_stamps", "refit", "unlocks"]:
			_extra_fields[key] = payload[key]
	var loaded_photos: Variant = payload.get("photos", {})
	if typeof(loaded_photos) == TYPE_DICTIONARY:
		for key in loaded_photos:
			photos[str(key)] = _repaired_photo(loaded_photos[key])
	var loaded_achievements: Variant = payload.get("achievements", {})
	if typeof(loaded_achievements) == TYPE_DICTIONARY:
		for key in loaded_achievements:
			if _is_yes(loaded_achievements[key]):
				achievements[str(key)] = true
	var loaded_quests: Variant = payload.get("quests", {})
	if typeof(loaded_quests) == TYPE_DICTIONARY:
		for key in loaded_quests:
			if _valid_quest_step(loaded_quests[key]):
				quests[str(key)] = int(loaded_quests[key])
	var loaded_settings: Variant = payload.get("settings", {})
	if typeof(loaded_settings) == TYPE_DICTIONARY:
		# Prefer the new value when present; migrate saves that used the old binary day/night key.
		if loaded_settings.has("time_phase"):
			settings["time_phase"] = TimeOfDay.normalize(loaded_settings["time_phase"])
		elif loaded_settings.has("day_time"):
			settings["time_phase"] = TimeOfDay.normalize(loaded_settings["day_time"])
		for setting_key: Variant in loaded_settings.keys():
			if setting_key == "day_time":
				continue
			if DEFAULT_SETTINGS.has(setting_key):
				_apply_loaded_setting(str(setting_key), loaded_settings[setting_key])
			else:
				settings[str(setting_key)] = loaded_settings[setting_key]
	var loaded_visited: Variant = payload.get("visited", {})
	if typeof(loaded_visited) == TYPE_DICTIONARY:
		for key in loaded_visited:
			if _is_yes(loaded_visited[key]):
				visited[str(key)] = true
	intro_seen = payload.get("intro_seen", false) == true
	prologue_seen = payload.get("prologue_seen", true) == true
	current_region = payload.get("current_region", "welcome")
	player_position = _loaded_position(payload.get("player_position"))
	var loaded_pending: Variant = payload.get("platform_pending_achievements", [])
	if typeof(loaded_pending) == TYPE_ARRAY:
		for achievement_id in loaded_pending:
			if typeof(achievement_id) == TYPE_STRING and not achievement_id.is_empty() and not platform_pending_achievements.has(achievement_id):
				platform_pending_achievements.append(achievement_id)
	var loaded_appearance: Variant = payload.get("appearance", {})
	if typeof(loaded_appearance) == TYPE_DICTIONARY:
		for key: Variant in loaded_appearance:
			if DEFAULT_APPEARANCE.has(key):
				appearance[str(key)] = loaded_appearance[key]
	var loaded_owned: Variant = payload.get("owned_clothes", [])
	if typeof(loaded_owned) == TYPE_ARRAY:
		if payload.has("owned_clothes"):
			owned_clothes = []
		for item_id: Variant in loaded_owned:
			var id := str(item_id)
			if typeof(item_id) != TYPE_STRING or owned_clothes.has(id) or wardrobe_item(id).is_empty() or id == "hat-none":
				push_warning("Invalid wardrobe item '%s' in field 'owned_clothes' in progress file '%s'; skipping." % [id, _save_path()])
				continue
			owned_clothes.append(id)
	for free_outfit in ["outfit-tide", "outfit-rainvest"]:
		if not owned_clothes.has(free_outfit): owned_clothes.append(free_outfit)
	var loaded_equipped: Variant = payload.get("equipped", {})
	if typeof(loaded_equipped) == TYPE_DICTIONARY:
		for slot: Variant in DEFAULT_EQUIPPED:
			var id := str(loaded_equipped.get(slot, DEFAULT_EQUIPPED[slot]))
			var item := wardrobe_item(id)
			if item.is_empty() or item.slot != slot or (id != "hat-none" and not owned_clothes.has(id)):
				push_warning("Invalid equipped wardrobe item '%s' for slot '%s' in progress file '%s'; using default." % [id, str(slot), _save_path()])
				continue
			equipped[str(slot)] = id
	var loaded_coins: Variant = payload.get("coins", 120)
	if typeof(loaded_coins) in [TYPE_INT, TYPE_FLOAT]:
		coins = int(loaded_coins)
	var loaded_rewarded: Variant = payload.get("wardrobe_rewarded_games", [])
	if typeof(loaded_rewarded) == TYPE_ARRAY:
		for game_id: Variant in loaded_rewarded:
			if typeof(game_id) == TYPE_STRING and _is_rewardable_game_id(game_id) and not wardrobe_rewarded_games.has(game_id):
				wardrobe_rewarded_games.append(game_id)
	var loaded_tutorial_seen: Variant = payload.get("tutorial_seen_games", [])
	if typeof(loaded_tutorial_seen) == TYPE_ARRAY:
		for game_id: Variant in loaded_tutorial_seen:
			if typeof(game_id) == TYPE_STRING and _is_rewardable_game_id(game_id) and not tutorial_seen_games.has(game_id):
				tutorial_seen_games.append(game_id)
	attempted_games = _validated_attempted_games(payload.get("attempted_games", []))
	field_records = _validated_field_records(payload.get("field_records", {}))
	daily_bonus = _validated_daily_bonus(payload.get("daily_bonus", {}))
	fail_stickers = _validated_fail_stickers(payload.get("fail_stickers", {}))
	prints = PrintStore.valid_prints(payload.get("prints", []))
	rides = PrintStore.valid_rides(payload.get("rides", {}))
	wishes = PrintStore.valid_wishes(payload.get("wishes", {}))
	var loaded_catches: Variant = payload.get("thief_catches", 0)
	if _valid_whole_number(loaded_catches, THIEF_CATCH_GOAL):
		thief_catches = int(loaded_catches)
	else:
		push_warning("Invalid 'thief_catches' field in progress file '%s'; starting the thief over." % _save_path())
	errands = _validated_errands(payload.get("errands", {}))
	refit = RefitLedger.validated(payload.get("refit"))
	unlocks = FeatureUnlocks.validated(payload.get("unlocks"), intro_seen or not photos.is_empty())
	var loaded_stamps: Variant = payload.get("arrival_stamps", {})
	if typeof(loaded_stamps) == TYPE_DICTIONARY:
		for key: Variant in loaded_stamps:
			if _is_yes(loaded_stamps[key]) and SUPPORTED_REGIONS.has(str(key)) and str(key) != "welcome":
				arrival_stamps[str(key)] = true
	# A district somebody has walked through needs no first look any more, also in a
	# save from before there were stamps.
	for region: String in visited:
		if region != "welcome" and SUPPORTED_REGIONS.has(region): arrival_stamps[region] = true
	if not payload.has("attempted_games"):
		for definition: Dictionary in GameCatalog.all_definitions():
			var identity := GameCatalog.identity(definition.id)
			if not attempted_games.has(definition.id) and (photos.has(identity.photo_id) or photos.has(identity.devil_photo_id)):
				attempted_games.append(definition.id)
	_loading = false

## A card counts as collected even when its details are damaged.
func _repaired_photo(value: Variant) -> Dictionary:
	if not value is Dictionary: return {}
	var card: Dictionary = value
	for key: String in ["frames", "original_frames"]:
		if card.has(key) and not card[key] is Array: card.erase(key)
	if card.has("acquisition_method") and not card.acquisition_method is String: card.erase("acquisition_method")
	return card

## Only a real true: comparing text or a number with one is a script error, and
## it would stop the load halfway with the rest of the save missing.
func _is_yes(value: Variant) -> bool:
	return value is bool and value

func _apply_loaded_setting(key: String, value: Variant) -> void:
	if not DEFAULT_SETTINGS.has(key):
		return
	var default_value: Variant = DEFAULT_SETTINGS[key]
	if key == "time_phase":
		if typeof(value) == TYPE_STRING and TimeOfDay.phase_ids().has(value):
			settings[key] = value
	elif key == "locale":
		settings[key] = value if typeof(value) == TYPE_STRING and _released_locales().has(str(value)) else "zh_TW"
	elif key == "font_style":
		settings[key] = value if typeof(value) == TYPE_STRING and ["rounded", "readable"].has(value) else "rounded"
	elif key == "combat_keys":
		settings[key] = CombatInput.clean(value)
	elif key == "graphics_quality":
		settings[key] = RenderQuality.normalize(value)
	elif typeof(default_value) == TYPE_BOOL:
		if typeof(value) == TYPE_BOOL:
			settings[key] = value
	else:
		if typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value)):
			settings[key] = clampf(float(value), 0.0, 1.0) if key.ends_with("_volume") else (clampf(float(value), 1.0, 1.25) if key == "ui_scale" else clampf(float(value), 0.5, 2.0))
	_apply_setting(key)

func _valid_quest_step(value: Variant) -> bool:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)):
		return false
	var numeric := float(value)
	return numeric >= 0.0 and numeric <= 3.0 and floor(numeric) == numeric

func _apply_setting(key: String) -> void:
	if key == "locale" and is_instance_valid(get_node_or_null("/root/Localization")):
		get_node("/root/Localization").set_locale(str(settings.get("locale", "zh_TW")))
	if key == "combat_keys": CombatInput.use(settings.combat_keys)
	# AudioDirector combines master and channel gains on each player. Keep the
	# global Master bus at unity so master_volume is applied exactly once.
	if key == "fullscreen" and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func _on_changed() -> void:
	if not _loading and not _suppress_changed_save:
		save_progress()

func _reset_memory() -> void:
	photos = {}
	achievements = {}
	quests = {}
	settings = DEFAULT_SETTINGS.duplicate(true)
	_apply_setting("combat_keys")
	visited = {}
	intro_seen = false
	prologue_seen = false
	current_region = "welcome"
	player_position = Vector3.INF
	platform_pending_achievements = []
	appearance = DEFAULT_APPEARANCE.duplicate(true)
	equipped = DEFAULT_EQUIPPED.duplicate(true)
	owned_clothes = ["outfit-tide", "outfit-rainvest"]
	coins = 120
	wardrobe_rewarded_games = []
	tutorial_seen_games = []
	attempted_games = []
	field_records = {}
	daily_bonus = {}
	fail_stickers = {}
	prints = []
	rides = {}
	wishes = {}
	thief_catches = 0
	arrival_stamps = {}
	refit = RefitLedger.fresh()
	unlocks = FeatureUnlocks.fresh()
	errands = {}
	settings["time_phase"] = TimeOfDay.DEFAULT_PHASE
	_extra_fields = {}

func _released_locales() -> Array:
	var localization := get_node_or_null("/root/Localization")
	if localization != null:
		return localization.available_locales()
	return ["zh_TW"]
