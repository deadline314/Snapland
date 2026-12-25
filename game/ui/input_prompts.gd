extends RefCounted
## Which device the player last used, and what to print for each action on it.
## Hint lines, onboarding lines and the interact prompt all read from here, so a
## key cap never shows a letter to someone holding a gamepad.
##
## Lines written for the keyboard go through `words()` when they are drawn, and
## labels that stay on screen are set with `tell()`, which says them again when
## the player picks up the other device.

const CAPS := {
	"move": ["WASD", "左搖桿"],
	"interact": ["E", "A"],
	"photo": ["R", "X"],
	"menu": ["Esc", "Menu"],
	"map": ["M", "Menu"],
	"confirm": ["Enter", "A"],
	"back": ["Esc", "B"],
	"attack": ["左鍵", "X"],
	"dodge": ["Space", "A"],
	"shutter": ["Q", "RB"],
	"page": ["Q E", "LB RB"],
	"shelf": ["", "LT RT"],
}
const FOLLOWERS := &"follows_the_keys"
## Remarks about the mouse or the other device, of no use to somebody with a pad.
const CUTS := [
	"按 F 可以跟他揮手",
	"鍵盤或手把都一樣，", "鍵盤或手把的?", "，(直接點|點一下)(畫面)?也可以(?=。)", "(直接點|點一下|按住)畫面也可以。", "點畫面也可以上發條。",
	"，或(直接)?(點它|拖滑軌|點左、中、右的按鈕)", "，也可以(用滑鼠帶|拖滑鼠)", "，用滑鼠也可以", "（手把(按|用) A）", "手把可以用十字鍵或左搖桿。",
	"或手把左右(?=跑)", "（(或|A D 或)手把十字鍵(也可以)?）", "，(也可以)?用( WASD 或)?手把十字鍵(也可以)?", "也可以用 A D 或手把十字鍵。", "按方向鍵，或是(?=轉搖桿)",
]
const ARROWS := [["左、上、右鍵", "←、↑、→"], ["左右(方向)?鍵", "\u0001← →\u0001"], ["左(方向)?鍵", "\u0001←\u0001"], ["右(方向)?鍵", "\u0001→\u0001"], ["上(方向)?鍵", "\u0001↑\u0001"], ["下(方向)?鍵", "\u0001↓\u0001"]]
## Kinds of control a line can name. The stick and the cross do the same in every game,
## so both are called the stick.
const TOKENS := {
	"mouse": "滑鼠\u0001?[←→]|點畫面|畫面|點一下|滑鼠",
	"move": "方向鍵|W A S D|WASD|ASDF|W D S|\\b(?:A ?[、／/]? ?)?D\\b|arrow keys|arrows",
	"a": "(?:手把 ?)?\\bA\\b(?: ?[鈕鍵])?", "x": "手把 ?X\\b(?: ?[鈕鍵])?",
	"stick": "(?:手把的?)?左?搖桿", "cross": "(?:手把的?)?十字鍵|手把方向鍵|手把的四個方向", "any": "手把的任何鈕", "b": "手把 ?B\\b",
	"action": "空白鍵|空白(?= ?/)|\\b(?:Space|Enter|E|P)\\b", "second": "\\bX\\b(?: 鍵)?|\\bShift\\b", "photo": "\\bR\\b", "leave": "\\bEsc\\b", "map": "\\bM\\b",
	"arrow": "[←→↑↓]",
}
const NAMES := {"a": "A", "x": "X", "stick": "左搖桿", "cross": "左搖桿", "any": "任何鈕", "b": "B", "action": "A", "second": "X", "photo": "X", "leave": "B", "map": "Menu", "move": "左搖桿"}
const REMEMBERED := 600

static var pad := false:
	set(value):
		if pad == value: return
		pad = value
		_say_again()
## Number of the pad used last; -1 before any.
static var device := -1
static var _known: Dictionary[String, String] = {}
static var _rules: Dictionary[String, RegEx] = {}


## Feed every input event through here; true when the device just changed.
static func note(event: InputEvent) -> bool:
	var using_pad := pad
	if (event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		using_pad = true
		device = event.device
	elif event is InputEventKey or event is InputEventMouseButton or (event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length_squared() > 4.0):
		using_pad = false
	if using_pad == pad:
		return false
	pad = using_pad
	return true


## The pad in use was unplugged: show keys again unless another pad is there.
static func forget_pad() -> void:
	device = -1
	pad = not Input.get_connected_joypads().is_empty()


## The line for whoever is playing: keys and mouse, or the gamepad.
static func pick(keys: String, on_pad: String) -> String:
	return on_pad if pad else keys


static func cap(action: String) -> String:
	var pair: Array = CAPS.get(action, [action, action])
	return str(pair[1 if pad else 0])


## A line written for the keyboard, as whoever is playing should read it.
static func words(line: String) -> String:
	if not pad or line.is_empty(): return line
	if not _known.has(line):
		if _known.size() >= REMEMBERED: _known.clear()
		_known[line] = _for_pad(line)
	return _known[line]


## The same for one text of a data row, which may bring its own line for the pad.
static func field(row: Dictionary, key: String, missing := "") -> String:
	return str(row[key + "_pad"]) if pad and row.has(key + "_pad") else words(str(row.get(key, missing)))


## Put a line on a control for as long as it is there, whichever device comes next.
static func tell(control: Node, keys: String, on_pad := "", property := "text") -> void:
	follow(control, func() -> void: control.set(property, words(keys) if on_pad.is_empty() else pick(keys, on_pad)), property)


## Run `say` now and every time the player changes between the keyboard and a pad.
static func follow(node: Node, say: Callable, about := "text") -> void:
	var told: Dictionary = node.get_meta(FOLLOWERS, {})
	told[about] = say
	node.set_meta(FOLLOWERS, told)
	node.add_to_group(FOLLOWERS)
	say.call()


static func _say_again() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null: return
	for node: Node in tree.get_nodes_in_group(FOLLOWERS):
		if node.is_queued_for_deletion(): continue
		for say: Callable in (node.get_meta(FOLLOWERS) as Dictionary).values(): say.call()


static func _for_pad(line: String) -> String:
	for cut: String in CUTS: line = _rule(cut).sub(line, "", true)
	for pair: Array in ARROWS: line = _rule(pair[0]).sub(line, pair[1], true)
	var any := "(?:%s)" % "|".join(TOKENS.values())
	var run := _rule(any + "(?:[ \u0001]*(?:，或|、|或是|或|／|/)?[ \u0001]*" + any + ")*")
	var told := ""
	var at := 0
	for found: RegExMatch in run.search_all(line):
		told += line.substr(at, found.get_start() - at) + _buttons(found.get_string())
		at = found.get_end()
	told += line.substr(at)
	told = _rule("按(\u0001*左搖桿)").sub(told, "推$1", true)
	told = _rule("推(?=\u0001*左搖桿\u0001*推)").sub(told, "用", true)
	told = _rule("(?<=[A-Z])\u0001*，(?=就)").sub(told, "\u0001", true)
	# A soft space (\u0001) only shows between a Chinese letter and a button's name.
	told = _rule("(?<=[^\\s\u0001，。、；：（）「」／！])\u0001+(?=[^\\s\u0001，。、；：（）「」／！])").sub(told, " ", true)
	told = told.replace("\u0001", "")
	return _rule("(?<=[\\x{4e00}-\\x{9fff}]) (?=左搖桿|十字鍵|任何鈕)|(?<=左搖桿|十字鍵|任何鈕) (?=[\\x{4e00}-\\x{9fff}])").sub(told, "", true)


## One mention of a control, often a list ("空白鍵、E 或手把 A 鈕"), as the pad has it.
static func _buttons(mention: String) -> String:
	var kinds: Array[String] = []
	var first := -1
	var last := -1
	var parts: PackedStringArray = []
	for kind: String in TOKENS: parts.append("(?<%s>%s)" % [kind, TOKENS[kind]])
	for token: RegExMatch in _rule("|".join(parts)).search_all(mention):
		var kind: String = TOKENS.keys().filter(func(id: String) -> bool: return token.names.has(id) and not token.get_string(id).is_empty())[0]
		if kind == "arrow":
			if first < 0: first = token.get_start()
			last = token.get_end()
		if not kinds.has(kind): kinds.append(kind)
	if kinds == ["mouse"]: return mention
	var named: Array = kinds.filter(func(kind: String) -> bool: return kind in ["a", "x", "b", "any"])
	if named.is_empty():
		if first >= 0: named.append("arrow")
		else: named = kinds.filter(func(kind: String) -> bool: return kind == "stick" or kind == "cross")
		for kind: String in kinds:
			if kind in ["action", "second", "photo", "leave", "map"] or kind == "stick" and first >= 0: named.append(kind)
		if first < 0 and kinds.has("move") and not (kinds.has("stick") or kinds.has("cross")): named.push_front("move")
	var out: PackedStringArray = []
	for kind: String in named:
		var button: String = mention.substr(first, last - first) if kind == "arrow" else NAMES[kind]
		if not out.has(button): out.append(button)
	return "\u0001" + "\u0001或\u0001".join(out) + "\u0001"


static func _rule(pattern: String) -> RegEx:
	if not _rules.has(pattern): _rules[pattern] = RegEx.create_from_string(pattern)
	return _rules[pattern]
