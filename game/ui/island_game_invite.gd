extends Control
## A short in-world invitation; rules and accessibility choices stay optional.
const Paper = preload("res://game/ui/paper_ui.gd")
const Homecomers = preload("res://game/world/homecomers.gd")
var definition: Dictionary = {}
var start_requested := Callable()
var rules_requested := Callable()
var close_requested := Callable()
## Who this game's sticker brings back, and whether it has.
var person := ""
var person_home := false
## Set once the run without an end is open; `strip_best` is its record.
var strip_requested := Callable()
var strip_best := 0
func _ready() -> void:
	name = "IslandGameInvite"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(Paper.SHADE,0.35)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var dock := MarginContainer.new()
	dock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]: dock.add_theme_constant_override("margin_"+side,24)
	add_child(dock)
	var center := VBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	dock.add_child(center)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(row)
	var panel := PanelContainer.new()
	panel.name = "InviteCard"
	panel.custom_minimum_size = Vector2(590,0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel",Paper.signboard())
	row.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,18)
	panel.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",10)
	margin.add_child(body)
	var category := Paper.label(str(definition.get("attraction_tag","迎賓大道")),16,Paper.TEAL)
	body.add_child(category)
	var title := Paper.label(str(definition.get("name","設施")),36)
	title.name = "InviteTitle"
	title.theme_type_variation = &"TitleLabel"
	body.add_child(title)
	var invitation := Paper.label(str(definition.get("island_invitation",definition.get("goal","來玩一局吧。"))),20)
	invitation.name = "InviteLine"
	invitation.custom_minimum_size.x = 520
	body.add_child(invitation)
	if not person.is_empty(): _add_person(body)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation",12)
	body.add_child(controls)
	var start := Paper.button("開始遊玩",func(): start_requested.call(),controls)
	start.name = "InviteStart"
	start.tooltip_text = "進入這款遊戲"
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Paper.set_button_role(start,"primary")
	if strip_requested.is_valid():
		var strip := Paper.button("不停拍" if strip_best == 0 else "不停拍（%d 格）" % strip_best,func(): strip_requested.call(),controls)
		strip.name = "InviteStrip"
		strip.tooltip_text = "沒有時間上限，會越來越快。三張底片用完就結束。"
	var rules := Paper.button("玩法與選項",func(): rules_requested.call(),controls)
	rules.name = "InviteRules"
	rules.tooltip_text = "可以看規則、練習或開輔助"
	var back := Paper.button("不玩",func(): close_requested.call(),controls)
	back.name = "InviteBack"
	back.tooltip_text = "回到園區"
	start.grab_focus()
	resized.connect(_fit)
	_fit()
## The strip hanging at the booth: one frame of it, with somebody or their shape.
func _add_person(body: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.name = "InvitePerson"
	row.add_theme_constant_override("separation",12)
	body.add_child(row)
	var face := TextureRect.new()
	face.texture = Homecomers.face(person)
	face.custom_minimum_size = Vector2(56,56)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not person_home: face.modulate = Color("#1b2228")
	row.add_child(face)
	var words := "%s已經回來了，這次會陪你一起拍。" % str(Homecomers.person(person).name) if person_home else "這一攤有個人還沒回來。把照片拍清楚，他就回得來。"
	var line := Paper.label(words,18,Paper.GOLD if person_home else Paper.TEAL)
	line.name = "InvitePersonLine"
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(line)
func _fit() -> void:
	var scale_factor := Paper.physical_scale(self)
	Paper.adapt_menu(self,scale_factor)
	var card := find_child("InviteCard",true,false) as PanelContainer
	if card != null: card.custom_minimum_size.x = minf(590/scale_factor,maxf(250,size.x-48/scale_factor))
	var line := find_child("InviteLine",true,false) as Label
	if line != null: line.custom_minimum_size.x = minf(520/scale_factor,maxf(200,size.x-88/scale_factor))
