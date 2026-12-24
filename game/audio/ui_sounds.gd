extends Node
## Gives every button in the game the terminal's voice without touching the panels.
## A button may carry the meta "sound" with another id, or "" to stay silent.
const RECENT_MSEC := 160
const BACK_WORDS := ["返回", "關閉", "離開", "取消", "繼續遊戲"]

var director: Node
var _pointer_msec := -100000
var _steer_msec := -100000


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_on_node_added): get_tree().node_added.disconnect(_on_node_added)


## Focus also moves when a panel opens. Only movement the player just made is worth a tick.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion: _pointer_msec = Time.get_ticks_msec()
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"ui_down") or event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"ui_focus_next") or event.is_action_pressed(&"ui_focus_prev"):
			_steer_msec = Time.get_ticks_msec()


func _on_node_added(node: Node) -> void:
	var button := node as BaseButton
	if button == null or button.has_meta(&"_voiced"): return
	button.set_meta(&"_voiced", true)
	button.pressed.connect(_pressed.bind(button))
	button.focus_entered.connect(_moved.bind(button, false))
	button.mouse_entered.connect(_moved.bind(button, true))


func _pressed(button: BaseButton) -> void:
	if not _listening(): return
	var id := str(button.get_meta(&"sound", ""))
	if button.has_meta(&"sound") and id.is_empty(): return
	if id.is_empty(): id = "ui_back" if _is_back(button) else "ui_confirm"
	director.play_sfx(id)


func _moved(button: BaseButton, pointer: bool) -> void:
	if button.disabled or not _listening(): return
	if Time.get_ticks_msec() - (_pointer_msec if pointer else _steer_msec) <= RECENT_MSEC: director.play_sfx("ui_move")


## During play the buttons on a board belong to the minigame, which scores them itself.
## A button that starts the park over leaves with it before its sound is due.
func _listening() -> bool:
	return is_instance_valid(director) and director.is_inside_tree() and not director.is_playing_round()


static func _is_back(button: BaseButton) -> bool:
	if not button is Button: return false
	var caption: String = (button as Button).text
	for word: String in BACK_WORDS:
		if caption.begins_with(word): return true
	return false
