extends RefCounted
const PaperMotion = preload("res://game/ui/paper_motion.gd")
## Shared look of the interface: the sticker album (ART-128). Menus are pages of
## the player's own album: cream paper, dark brown ink, red tape for the one thing
## being chosen, wine for prices and danger. Everything lies on a dark desk, so
## the pages are the light in the room, and a photograph is the brightest thing
## on the page.
##
## The names are older than the look: INK and PAPER are both the page's ink, GOLD
## is the red tape. Every screen, minigame and test already speaks them.
const INK = Color("#2b2125")
const PAPER = Color("#2b2125")
## Secondary lines: pencil on the same page (5:1 and up).
const TEAL = Color("#66554a")
const DEEP_TEAL = Color("#4b3d39")
const CORAL = Color("#8f1f3a")
const PRICE_INK = Color("#8f1f3a")
const GOLD = Color("#bf352f")
## Words on red tape or on dark ink.
const ON_ACCENT = Color("#fffaf0")
## A page, and the lighter pocket cut into it.
const FRAME = Color("#f4e8cf")
const DEEP = Color("#fffaf0")
## What everything lies on, also for dimming whatever is behind a page.
const SHADE = Color("#0a0d12")
const WOOD = Color("#b2966c")
const BRASS = Color("#bf352f")
## Photo paper and the ink printed on it.
const TICKET = Color("#fffdf8")
const TICKET_INK = Color("#2b2125")
const OUTLINE = Color("#d0bb94")
const SHADOW = Color(0.1, 0.05, 0.02, 0.22)
## Button faces: resting, under the pointer, and refused.
const KEY = Color("#fffaf0")
const KEY_LIT = Color("#ffe2ae")
const KEY_DEAD = Color("#e9dec8")
const DEAD_INK = Color("#6f604e")
const HAIR_LIT = Color("#8a6f4c")
## Strips of tape that hold things on a page.
const TAPES := [Color("#ea8a55"), Color("#4fa79d"), Color("#d8a63e"), Color("#7a5a96")]
const FontProfiles = preload("res://game/ui/font_profiles.gd")
static var FONT: Font = FontProfiles.current_font()
const PAGE: Texture2D = preload("res://assets/ui/photo/page.webp")
const PIXEL_CHECKED = preload("res://assets/ui/pixel-controls/checked.svg")
const PIXEL_UNCHECKED = preload("res://assets/ui/pixel-controls/unchecked.svg")
const PIXEL_CHECKED_DISABLED = preload("res://assets/ui/pixel-controls/checked-disabled.svg")
const PIXEL_UNCHECKED_DISABLED = preload("res://assets/ui/pixel-controls/unchecked-disabled.svg")
const PIXEL_GRABBER = preload("res://assets/ui/pixel-controls/grabber.svg")
const PIXEL_GRABBER_HIGHLIGHT = preload("res://assets/ui/pixel-controls/grabber-highlight.svg")
const PIXEL_GRABBER_DISABLED = preload("res://assets/ui/pixel-controls/grabber-disabled.svg")
static var _reduced_motion := false
static var _text_scale := 1.0
static var _font_style := "rounded"

## "rounded" (default) or "readable"; the old "pixel" setting maps to rounded,
## since pixel type is now a role for pixel signage, not a whole-UI style.
static func set_font_style(style: String) -> void:
	_font_style = "readable" if style == "readable" else "rounded"
	FontProfiles.set_style(_font_style)
	FONT = FontProfiles.current_font()

static func font_style() -> String:
	return _font_style

static func font() -> Font:
	FontProfiles.refresh_context()
	FONT = FontProfiles.current_font()
	return FONT

## Emboldened face for titles, captions and big feedback words.
static func display_font() -> Font:
	return FontProfiles.role_font("display")

## Chunky rounded digits for score, time and counts.
static func numeral_font() -> Font:
	return FontProfiles.role_font("numeral")
class PrintMark extends Control:
	var motif := "ticket"
	var tint := Color("#66554a")
	var ink := Color("#2b2125")
	func _draw() -> void:
		var unit := maxf(1.0,floorf(minf(size.x,size.y)/16.0))
		var left := floorf((size.x-16.0*unit)*0.5)
		var top := floorf((size.y-16.0*unit)*0.5)
		var p := func(x: float,y: float,w: float,h: float,color: Color) -> void:
			var gx := floorf(x*0.5); var gy := floorf(y*0.5)
			var gw := maxf(1.0,floorf(w*0.5)); var gh := maxf(1.0,floorf(h*0.5))
			draw_rect(Rect2(left+gx*unit,top+gy*unit,gw*unit,gh*unit),color)
		match motif:
			"album":
				p.call(4,6,24,21,tint); p.call(7,9,18,15,DEEP)
				p.call(9,20,5,4,GOLD); p.call(14,16,5,8,GOLD); p.call(19,12,4,12,GOLD); p.call(9,11,3,3,ink)
			"map":
				p.call(3,6,8,20,tint); p.call(11,4,10,24,tint); p.call(21,6,8,20,tint)
				p.call(5,9,4,14,DEEP); p.call(13,7,6,18,DEEP); p.call(23,9,4,14,DEEP)
				p.call(6,20,3,3,GOLD); p.call(14,16,4,4,GOLD); p.call(23,10,3,4,GOLD)
			"pin":
				p.call(10,3,12,3,tint); p.call(7,6,18,3,tint); p.call(5,9,22,8,tint)
				p.call(8,17,16,3,tint); p.call(12,20,8,3,tint); p.call(15,23,2,7,tint); p.call(13,11,6,5,GOLD)
			"devil":
				p.call(3,4,5,7,CORAL); p.call(6,7,5,4,tint); p.call(23,7,5,4,tint); p.call(25,4,5,7,CORAL)
				p.call(7,10,18,15,tint); p.call(10,14,3,3,ink); p.call(19,14,3,3,ink); p.call(14,20,5,2,ink)
			"hat":
				p.call(7,14,18,7,tint); p.call(10,8,12,6,tint); p.call(4,23,24,4,GOLD)
			"gear":
				p.call(12,3,8,6,tint); p.call(12,23,8,6,tint); p.call(3,12,6,8,tint); p.call(23,12,6,8,tint)
				p.call(8,8,16,16,tint); p.call(12,12,8,8,DEEP); p.call(14,14,4,4,GOLD)
			"shell":
				p.call(14,3,4,4,tint); p.call(10,7,12,4,tint); p.call(7,11,18,4,tint); p.call(5,15,22,4,tint)
				p.call(8,19,16,4,tint); p.call(12,23,8,3,tint); p.call(14,26,4,3,tint); p.call(15,12,2,8,GOLD)
			_:
				p.call(3,7,26,18,tint); p.call(6,10,20,12,DEEP); p.call(10,9,2,14,tint)
				p.call(17,13,7,7,GOLD); p.call(19,11,3,11,GOLD)

## Every plate, key and photo is one of these: flat rectangles on the pixel
## grid. Property names follow StyleBoxFlat on purpose.
class Board extends StyleBox:
	## ENAMEL a key, FRAMED a plate with corner ticks, WELL a slot cut into a
	## plate, PAPER photo stock with punched corners, RING the focus frame.
	enum Kind { ENAMEL, FRAMED, WELL, PAPER, RING }
	## One hairline in canvas units. `physical_scale` keeps it at least one real
	## pixel wide, so a small window never drops half the lines.
	static var hair := 1.0
	@export var kind := Kind.ENAMEL
	@export var bg_color := Color("#f4e8cf")
	@export var border_color := Color("#d0bb94")
	@export var border_width_left := 1
	@export var border_width_top := 1
	@export var border_width_right := 1
	@export var border_width_bottom := 1
	@export var shadow_color := Color(0, 0, 0, 0)
	@export var shadow_size := 0
	@export var shadow_offset := Vector2.ZERO
	## Key travel in pixels: positive is pressed in.
	@export var sink := 0
	## Lit bar down the left edge of a key; zero alpha leaves it off.
	@export var rail := Color(0, 0, 0, 0)
	## Lit bar under the chosen tab.
	@export var underline := Color(0, 0, 0, 0)
	## Tear line of a ticket, in pixels from the left (negative: from the right).
	@export var perforation := 0.0
	## Optional 8 x 8 pixel icon (a GLYPHS key) at the left of a key, drawn with
	## the face so it costs no texture or extra draw call.
	@export var glyph := ""
	@export var glyph_scale := 0

	## Resize the icon in whole pixel steps; 0 hides it. The label moves over to make room.
	func set_glyph_scale(factor: int) -> void:
		if factor==glyph_scale: return
		content_margin_left+=_glyph_room(factor)-_glyph_room(glyph_scale)
		glyph_scale=factor
		emit_changed()

	static func _glyph_room(factor: int) -> float:
		return 8.0*factor+4.0 if factor>0 else 0.0

	func set_border_width_all(width: int) -> void:
		border_width_left=width; border_width_top=width; border_width_right=width; border_width_bottom=width

	func set_border_width(side: Side, width: int) -> void:
		match side:
			SIDE_LEFT: border_width_left=width
			SIDE_TOP: border_width_top=width
			SIDE_RIGHT: border_width_right=width
			SIDE_BOTTOM: border_width_bottom=width

	func get_border_width(side: Side) -> int:
		return [border_width_left,border_width_top,border_width_right,border_width_bottom][side]

	func _get_draw_rect(rect: Rect2) -> Rect2:
		return rect.grow(8.0) if kind==Kind.RING else rect

	func _draw(item: RID, rect: Rect2) -> void:
		var area := Rect2(rect.position.round(),rect.size.round())
		if area.size.x<4.0 or area.size.y<4.0: return
		match kind:
			Kind.RING:
				ring(item,area.grow(3.0),border_color)
			Kind.FRAMED:
				lift(item,area,6.0)
				_rect(item,area,bg_color)
				grain(item,area,bg_color.a)
				outline(item,area,border_color)
			Kind.WELL:
				_rect(item,area,bg_color)
				if border_width_top>0: outline(item,area,border_color)
			Kind.PAPER:
				lift(item,area,4.0)
				_rect(item,area,bg_color)
				if perforation!=0.0:
					var x := area.position.x+(perforation if perforation>0.0 else area.size.x+perforation)
					for y in range(int(area.position.y)+4,int(area.end.y)-4,6):
						_rect(item,Rect2(x,y,2,3),TICKET_INK)
			_:
				var face := Rect2(area.position+Vector2(0,sink),area.size-Vector2(0,sink))
				if sink==0 and bg_color.a>0.5: _rect(item,Rect2(face.position+Vector2(1,2),face.size),SHADOW)
				_rect(item,face,bg_color)
				if border_width_top>0: outline(item,face,border_color)
				if rail.a>0.0: _rect(item,Rect2(face.position,Vector2(4.0,face.size.y)),rail)
				if underline.a>0.0: _rect(item,Rect2(face.position.x,face.end.y-3.0,face.size.x,3.0),underline)
				if glyph_scale>0: _draw_glyph(item,face)

	## The shadow a sheet throws on whatever it lies on.
	static func lift(item: RID, area: Rect2, height: float) -> void:
		for step in 3: _rect(item,Rect2(area.position+Vector2(1.0,height*0.5),area.size).grow(height*(0.7-step*0.3)),Color(0.05,0.02,0.01,0.13))

	## Paper fibre over a flat page, stretched to fit.
	static func grain(item: RID, area: Rect2, strength := 1.0) -> void:
		if PAGE==null or strength<=0.0: return
		RenderingServer.canvas_item_add_texture_rect(item,area,PAGE.get_rid(),false,Color(1,1,1,0.55*strength))

	## Hairline box, drawn as four rects so it stays on the pixel grid.
	static func outline(item: RID, area: Rect2, color: Color, width := 0.0) -> void:
		var line := width if width>0.0 else hair
		_rect(item,Rect2(area.position,Vector2(area.size.x,line)),color)
		_rect(item,Rect2(area.position.x,area.end.y-line,area.size.x,line),color)
		_rect(item,Rect2(area.position.x,area.position.y+line,line,area.size.y-line*2.0),color)
		_rect(item,Rect2(area.end.x-line,area.position.y+line,line,area.size.y-line*2.0),color)

	## Short bright strokes at the four corners: where the plate is screwed on.
	static func ticks(item: RID, area: Rect2, color: Color, reach := 10.0) -> void:
		var line := hair*2.0
		reach=minf(reach,minf(area.size.x,area.size.y)*0.3)
		for corner: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
			var at := area.position+corner*area.size
			_rect(item,Rect2(at-corner*Vector2(reach,line),Vector2(reach,line)),color)
			_rect(item,Rect2(at-corner*Vector2(line,reach),Vector2(line,reach)),color)

	## Four punched holes: this print has been through the register's clip.
	static func punch(item: RID, area: Rect2, hole := DEEP) -> void:
		var bite := clampf(roundf(minf(area.size.x,area.size.y)*0.035),3.0,7.0)
		for corner: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
			var at := area.position+corner*area.size
			_rect(item,Rect2(at-corner*Vector2(bite*2.0,bite),Vector2(bite*2.0,bite)),hole)
			_rect(item,Rect2(at-corner*Vector2(bite,bite*2.0),Vector2(bite,bite*2.0)),hole)

	static func _rect(item: RID, area: Rect2, color: Color) -> void:
		if area.size.x>0.0 and area.size.y>0.0 and color.a>0.0: RenderingServer.canvas_item_add_rect(item,area,color)

	func _draw_glyph(item: RID, face: Rect2) -> void:
		var rows: Array=GLYPHS.get(glyph,[])
		var cell := float(glyph_scale)
		var origin := Vector2(face.position.x+8.0,floorf(face.position.y+(face.size.y-8.0*cell)*0.5))
		for y in rows.size():
			var row: String=rows[y]
			var x := 0
			while x<row.length():
				var run := x
				while run<row.length() and row[run]=="#": run+=1
				if run>x: _rect(item,Rect2(origin+Vector2(x,y)*cell,Vector2(run-x,1)*cell),PAPER)
				x=maxi(run,x+1)

	## Focus: a two-pixel amber frame with heavy corners, outside the key, so it
	## reads on a dark plate, on an amber key and on a photograph alike.
	static func ring(item: RID, area: Rect2, color: Color) -> void:
		outline(item,area,color,maxf(2.0,hair*2.0))
		var bolt := 6.0
		for corner: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
			_rect(item,Rect2(area.position+corner*(area.size-Vector2(bolt,bolt)),Vector2(bolt,bolt)),color)

## Follows a button's live state and runs one bright line across the key when
## it is reached; between sweeps it draws nothing.
class PixelButtonBevel extends Control:
	const SWEEP_SECONDS := 0.12
	var button: Button
	var pointer_inside := false
	var pointer_down := false
	var keyboard_focus := false
	var current_state := "normal"
	## 0 at the left edge, 1 gone past the right one.
	var sweep := 1.0:
		set(value):
			sweep=value
			queue_redraw()

	func bind(target: Button) -> void:
		button=target
		name="PaperPixelBevel"
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		# Children already draw above their button; stay below later modal siblings.
		z_index=0
		target.mouse_entered.connect(_on_mouse_entered)
		target.mouse_exited.connect(_on_mouse_exited)
		target.button_down.connect(_on_button_down)
		target.button_up.connect(_on_button_up)
		target.focus_entered.connect(_on_focus_entered)
		target.focus_exited.connect(_on_focus_exited)
		_sync_state()

	func _on_mouse_entered() -> void:
		pointer_inside=true
		_scan()
		_sync_state()

	func _on_mouse_exited() -> void:
		pointer_inside=false
		_sync_state()

	func _on_button_down() -> void:
		pointer_down=true
		_sync_state()

	func _on_button_up() -> void:
		pointer_down=false
		_sync_state()

	func _on_focus_entered() -> void:
		keyboard_focus=true
		_scan()
		_sync_state()

	func _on_focus_exited() -> void:
		keyboard_focus=false
		_sync_state()

	func _scan() -> void:
		if button!=null and not button.disabled: PaperMotion.ease_property(self,&"sweep",1.0,SWEEP_SECONDS,0.0,Tween.TRANS_LINEAR,0.0)

	func _sync_state() -> void:
		if button==null or button.disabled:
			current_state="disabled"
		elif pointer_down or button.button_pressed:
			current_state="pressed"
		elif pointer_inside:
			current_state="hover"
		else:
			current_state="normal"

	func _draw() -> void:
		if sweep<=0.0 or sweep>=1.0: return
		var x := roundf(sweep*size.x)
		draw_rect(Rect2(maxf(0.0,x-28.0),0,minf(28.0,x),size.y),Color(PAPER,0.07))
		draw_rect(Rect2(x,0,2,size.y),Color(PAPER,0.55))

static var _style_cache := {}

static func theme() -> Theme:
	var result := Theme.new()
	FontProfiles.refresh_context()
	FONT=FontProfiles.current_font()
	result.default_font=FONT
	result.default_font_size=20
	result.set_color("font_color", "Label", INK)
	for kind in ["Button","OptionButton","CheckButton"]:
		var inks := role_inks("secondary")
		for ink_key in inks: result.set_color(ink_key, kind, inks[ink_key])
		for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
			result.set_stylebox(state, kind, role_style("secondary",state))
	# An open list keeps its caption on the dark face it was opened from.
	result.set_stylebox("pressed","OptionButton",role_style("secondary","hover"))
	result.set_color("font_pressed_color","OptionButton",INK)
	# A switch says which way it is thrown with its own lamp, so its row stays quiet.
	for state in ["pressed","hover_pressed"]:
		result.set_stylebox(state,"CheckButton",role_style("secondary","normal" if state=="pressed" else "hover"))
	for ink_key in ["font_pressed_color","font_hover_pressed_color"]: result.set_color(ink_key,"CheckButton",INK)
	result.set_stylebox("panel", "PanelContainer", plaque())
	var groove := box(OUTLINE, 0)
	groove.set_border_width_all(1)
	groove.content_margin_top=4
	groove.content_margin_bottom=4
	result.set_stylebox("slider", "HSlider", groove)
	var filled := box(TEAL, 0)
	filled.bg_color=TEAL
	var filled_lit := box(TEAL, 0)
	filled_lit.bg_color=GOLD
	result.set_stylebox("grabber_area", "HSlider", filled)
	result.set_stylebox("grabber_area_highlight", "HSlider", filled_lit)
	for icon_key in ["checked","unchecked","checked_disabled","unchecked_disabled"]:
		var texture: Texture2D={"checked":PIXEL_CHECKED,"unchecked":PIXEL_UNCHECKED,"checked_disabled":PIXEL_CHECKED_DISABLED,"unchecked_disabled":PIXEL_UNCHECKED_DISABLED}[icon_key]
		result.set_icon(icon_key,"CheckButton",texture)
		result.set_icon(icon_key+"_mirrored","CheckButton",texture)
	for marker in ["checked","radio_checked"]:
		result.set_icon(marker,"PopupMenu",PIXEL_CHECKED)
		result.set_icon(marker+"_disabled","PopupMenu",PIXEL_CHECKED_DISABLED)
	for marker in ["unchecked","radio_unchecked"]:
		result.set_icon(marker,"PopupMenu",PIXEL_UNCHECKED)
		result.set_icon(marker+"_disabled","PopupMenu",PIXEL_UNCHECKED_DISABLED)
	result.set_icon("grabber","HSlider",PIXEL_GRABBER)
	result.set_icon("grabber_highlight","HSlider",PIXEL_GRABBER_HIGHLIGHT)
	result.set_icon("grabber_disabled","HSlider",PIXEL_GRABBER_DISABLED)
	result.set_stylebox("panel","PopupMenu",plaque(FRAME))
	result.set_stylebox("hover","PopupMenu",role_style("primary","normal"))
	result.set_color("font_color","PopupMenu",PAPER)
	result.set_color("font_accelerator_color","PopupMenu",PAPER)
	result.set_color("font_hover_color","PopupMenu",ON_ACCENT)
	result.set_color("font_disabled_color","PopupMenu",DEAD_INK)
	result.set_constant("v_separation","PopupMenu",16)
	result.set_stylebox("panel","TooltipPanel",plaque(FRAME))
	result.set_color("font_color","TooltipLabel",PAPER)
	# Type roles every screen can opt into through theme_type_variation.
	result.set_type_variation(&"TitleLabel", &"Label")
	result.set_font("font", &"TitleLabel", display_font())
	result.set_type_variation(&"NumeralLabel", &"Label")
	result.set_font("font", &"NumeralLabel", numeral_font())
	return result

## Slot cut into a plate; it holds a group of content.
static func box(color: Color, _radius: int) -> Board:
	var style := Board.new()
	style.kind=Board.Kind.WELL
	style.bg_color=DEEP if color==FRAME else color
	style.border_color=OUTLINE
	style.set_border_width_all(0)
	style.content_margin_left=12
	style.content_margin_right=12
	style.content_margin_top=9
	style.content_margin_bottom=9
	return style

## Face of a key. The two trailing arguments date from faces that stood off the
## page; a terminal key is flush, so they are ignored.
static func button_box(color: Color, edge: Color, _depth := 0, _offset := Vector2.ZERO) -> Board:
	var style := Board.new()
	style.bg_color=color
	style.border_color=edge
	style.content_margin_left=14
	style.content_margin_right=14
	style.content_margin_top=9
	style.content_margin_bottom=9
	return style

## Fitting-room mirror frame: a plate the height of a person.
static func fitting_frame(color := FRAME) -> Board:
	var style := signboard(color)
	style.content_margin_left=10
	style.content_margin_right=10
	style.content_margin_top=10
	style.content_margin_bottom=10
	return style

## Red frame shown around whatever holds keyboard or gamepad focus.
static func focus_outline() -> Board:
	if _style_cache.has("focus"): return _style_cache["focus"]
	var style := Board.new()
	style.kind=Board.Kind.RING
	style.bg_color=Color(0, 0, 0, 0)
	style.border_color=GOLD
	style.set_border_width_all(2)
	style.content_margin_left=10
	style.content_margin_right=10
	style.content_margin_top=7
	style.content_margin_bottom=7
	_style_cache["focus"]=style
	return style

## Page tab: the open page's tab is taped in red, the others stay plain.
static func tab_box(selected: bool) -> Board:
	var style := button_box(GOLD if selected else DEEP, GOLD if selected else OUTLINE)
	style.content_margin_left=10
	style.content_margin_right=10
	return style

## Shared, read-only key faces for one role and state. Roles: secondary,
## primary (the one thing to do here), danger, tab_selected, tab_idle.
static func role_style(role: String, state: String) -> Board:
	var key := role+"/"+state
	if _style_cache.has(key): return _style_cache[key]
	var style: Board
	var lit := state in ["hover","hover_pressed"]
	if state=="focus":
		style=focus_outline()
	elif role=="tab_selected":
		style=tab_box(true)
	elif state=="disabled":
		style=button_box(KEY_DEAD,OUTLINE)
	elif role=="tab_idle":
		style=tab_box(state in ["pressed","hover_pressed"])
		if state=="hover":
			style.bg_color=KEY_LIT
			style.border_color=HAIR_LIT
	elif role=="primary":
		var amber := PAPER if lit else (Color("#96241f") if state=="pressed" else GOLD)
		style=button_box(amber,amber)
	elif role=="danger":
		style=button_box(CORAL if lit or state=="pressed" else KEY, CORAL)
	elif state in ["pressed","hover_pressed"]:
		style=button_box(GOLD,GOLD)
	else:
		style=button_box(KEY_LIT if lit else KEY, HAIR_LIT if lit else OUTLINE)
		if lit: style.rail=GOLD
	if state=="pressed" and role!="tab_selected":
		style.sink=2
		style.content_margin_top+=1
		style.content_margin_bottom-=1
	_style_cache[key]=style
	return style

## Text colours that go with a role's faces: cream on tape, ink on the rest.
static func role_inks(role: String) -> Dictionary:
	var on_dark := PAPER
	var inks := {"font_color":on_dark,"font_focus_color":on_dark,"font_hover_color":on_dark,"font_pressed_color":ON_ACCENT,"font_hover_pressed_color":ON_ACCENT,"font_disabled_color":DEAD_INK}
	match role:
		"primary","tab_selected":
			for ink_key in inks: inks[ink_key]=ON_ACCENT
			if role=="primary": inks["font_disabled_color"]=DEAD_INK
		"danger":
			inks["font_color"]=CORAL
			inks["font_focus_color"]=CORAL
			inks["font_hover_color"]=ON_ACCENT
		"tab_idle":
			inks["font_color"]=TEAL
			inks["font_focus_color"]=TEAL
	return inks

static func set_button_role(button: Button, role: String) -> void:
	_attach_button_bevel(button)
	for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		button.add_theme_stylebox_override(state, role_style(role,state))
	var inks := role_inks(role)
	for ink_key in inks: button.add_theme_color_override(ink_key, inks[ink_key])

## Everyday plate. Asking for the deepest paint gives a slot cut into it instead;
## light colours are old paper stock and mean "a plate".
static func plaque(color := PAPER) -> Board:
	var style := Board.new()
	style.bg_color=DEEP if color==DEEP else FRAME if color==PAPER else color
	style.border_color=OUTLINE
	if color==DEEP:
		style.kind=Board.Kind.WELL
		style.set_border_width_all(1)
	style.content_margin_left=14
	style.content_margin_right=14
	style.content_margin_top=12
	style.content_margin_bottom=12
	return style

## Plate with corner ticks: the outer shell of a menu, dialogue or readout.
static func signboard(color := PAPER, frame := WOOD) -> Board:
	var style := plaque(FRAME)
	style.kind=Board.Kind.FRAMED
	style.bg_color=Color(FRAME if color in [PAPER,DEEP] else color,0.985)
	style.border_color=frame
	return style

## Compact plate for readouts that float over the scene.
static func nameplate(color := FRAME, frame := WOOD) -> Board:
	var style := signboard(color, frame)
	style.content_margin_top=9
	style.content_margin_bottom=9
	return style

## 8 x 8 pixel icons a Board can carry on its face.
const GLYPHS := {
	"score": ["........", "##.#####", "........", "##.#####", "........", "##.#####", "........", "........"],
	"help": ["..####..", ".##..##.", ".....##.", "....##..", "...##...", "........", "...##...", "........"],
	"pause": ["........", ".##..##.", ".##..##.", ".##..##.", ".##..##.", ".##..##.", ".##..##.", "........"],
}

## Photo stock with punched corners; anything printed on it uses TICKET_INK.
static func ticket(perforation := 0.0) -> Board:
	var style := Board.new()
	style.kind=Board.Kind.PAPER
	style.bg_color=TICKET
	style.set_border_width_all(0)
	style.perforation=perforation
	style.content_margin_left=12
	style.content_margin_right=12
	style.content_margin_top=7
	style.content_margin_bottom=8
	return style

## Lit plate behind a value that should catch the eye.
static func badge() -> Board:
	return button_box(GOLD, GOLD)

## Embossed label tape: `alarm` prints on the red reel.
static func dymo(text: String, size := 16, alarm := false) -> Label:
	var result := label(text,size,ON_ACCENT if alarm else PAPER)
	result.autowrap_mode=TextServer.AUTOWRAP_OFF
	result.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	result.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	result.theme_type_variation=&"TitleLabel"
	result.add_theme_color_override("font_color",ON_ACCENT if alarm else PAPER)
	var tape := button_box(CORAL if alarm else KEY_LIT,CORAL if alarm else OUTLINE)
	tape.content_margin_left=8
	tape.content_margin_right=8
	tape.content_margin_top=1
	tape.content_margin_bottom=1
	result.add_theme_stylebox_override("normal",tape)
	return result

## Asset number stamped on a plate, always the same for the same name.
static func serial(key: String) -> String:
	var mixed := absi(key.hash())
	return "%s-%04d-%02d" % [char(65+mixed%26),(mixed/26)%10000,(mixed/260000)%100]

## Root calls this when the saved accessibility option changes. Paper depth itself is static;
## callers can consult reduced_motion() before adding any optional transition.
static func set_reduced_motion(enabled: bool) -> void:
	_reduced_motion=enabled
	PaperMotion.set_reduced(enabled)

static func set_text_scale(value: float) -> void:
	_text_scale=clampf(value,1.0,1.25)

static func text_scale() -> float:
	return _text_scale

static func reduced_motion() -> bool:
	return _reduced_motion

static func motion_duration_seconds(requested_duration: float) -> float:
	return 0.0 if _reduced_motion else maxf(requested_duration, 0.0)

static func label(text: String, size := 20, color := INK) -> Label:
	var result := Label.new()
	result.text=text
	result.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	result.add_theme_font_size_override("font_size", size)
	result.add_theme_color_override("font_color", color)
	result.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	result.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return result

static func section_title(text: String, color := INK) -> Label:
	var result := label(text, 20, color)
	result.theme_type_variation = &"TitleLabel"
	result.custom_minimum_size.y=30
	return result

static func card(parent: Node, color := FRAME, separation := 8) -> VBoxContainer:
	var panel := PanelContainer.new()
	# The plaque is only a backdrop. Keeping its frame out of GUI hit testing lets
	# nested buttons receive real mouse clicks even when the plaque shadow overlaps.
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", box(DEEP, 0))
	parent.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", separation)
	content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_child(content)
	return content

static func divider(parent: Node, color := WOOD) -> HSeparator:
	var result := HSeparator.new()
	result.add_theme_color_override("separator_color", color)
	parent.add_child(result)
	return result

static func icon(motif: String, extent := 28, tint := TEAL) -> Control:
	var result := PrintMark.new()
	result.motif=motif
	result.tint=tint
	result.custom_minimum_size=Vector2(extent, extent)
	result.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return result
static func button(text: String, callback: Callable, parent: Node) -> Button:
	var result := Button.new()
	result.text=text
	result.custom_minimum_size.y=44
	result.add_theme_font_size_override("font_size",20)
	result.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	result.pressed.connect(callback)
	_attach_button_bevel(result)
	parent.add_child(result)
	return result

static func _attach_button_bevel(button: Button) -> void:
	if button==null or button.has_node("PaperPixelBevel"): return
	var bevel := PixelButtonBevel.new()
	button.add_child(bevel)
	bevel.bind(button)
	PaperMotion.attach_button(button)

## How far the interface has been shrunk below its 1280x720 design size, at most 1.
## Menus divide by it to stay readable in small windows; on larger screens they
## simply grow with the picture.
static func physical_scale(control: CanvasItem) -> float:
	var transform := control.get_viewport().get_final_transform()
	var factor := maxf(0.01,minf(transform.x.length(),transform.y.length()))
	Board.hair=ceilf(1.0/factor)
	return minf(1.0,factor)

static func adapt_menu(node: Node, scale_factor: float) -> void:
	if node is Control:
		var control := node as Control
		if control is Button: _attach_button_bevel(control as Button)
		if not control.has_meta("menu_base_minimum"):
			control.set_meta("menu_base_minimum",control.custom_minimum_size)
		var base: Vector2=control.get_meta("menu_base_minimum")
		if control is Label or control is Button:
			if not control.has_meta("menu_base_font"):
				control.set_meta("menu_base_font",control.get_theme_font_size("font_size"))
			var base_font: int=control.get_meta("menu_base_font")
			var physical_font := maxi(base_font,20 if base_font>=20 else 16)
			control.add_theme_font_size_override("font_size",ceili(float(physical_font)*_text_scale/scale_factor))
		if control is OptionButton:
			var popup: PopupMenu=(control as OptionButton).get_popup()
			var popup_font_size := control.get_theme_font_size("font_size")
			popup.add_theme_font_size_override("font_size",popup_font_size)
			var font_height := control.get_theme_font("font").get_height(popup_font_size)
			popup.add_theme_constant_override("v_separation",ceili(maxf(8.0/scale_factor,44.0/scale_factor-font_height)))
			_prepare_popup_bounds(control as OptionButton)
			if not popup.has_meta("pixel_popup_bounds_connected"):
				popup.set_meta("pixel_popup_bounds_connected",true)
				popup.about_to_popup.connect(_queue_popup_bounds.bind(control))

		if control is Button or control.focus_mode==Control.FOCUS_ALL:
			control.custom_minimum_size=Vector2(maxf(base.x,44.0/scale_factor),maxf(base.y,44.0/scale_factor))
		if control is ScrollContainer:
			control.custom_minimum_size.y=0.0 if control.name=="AdaptiveMenuScroll" else minf(base.y,maxf(120.0,control.get_viewport().get_visible_rect().size.y-250.0/scale_factor))
		if control is GridContainer and control.name=="MinigameStampGrid":
			control.columns=clampi(floori((control.get_viewport().get_visible_rect().size.x*scale_factor-90.0)/245.0),2,4)
	for child in node.get_children(): adapt_menu(child,scale_factor)

static func _prepare_popup_bounds(selector: OptionButton) -> Rect2:
	var bounds := selector.get_viewport().get_visible_rect()
	var inset := 8.0/physical_scale(selector)
	bounds=bounds.grow(-inset)
	selector.get_popup().max_size=Vector2i(bounds.size.floor())
	return bounds

static func _queue_popup_bounds(selector: OptionButton) -> void:
	_prepare_popup_bounds(selector)
	_fit_popup_bounds.call_deferred(selector)

static func _fit_popup_bounds(selector: OptionButton) -> void:
	if not is_instance_valid(selector): return
	var popup := selector.get_popup()
	if not popup.visible: return
	var bounds := _prepare_popup_bounds(selector)
	var target_size := Vector2(popup.size).min(bounds.size)
	var full_height := _popup_full_height(popup)
	# Native popup sizing can already have been truncated by max_size when
	# about_to_popup fires. Restore the complete natural height for short menus;
	# menus taller than the viewport retain Godot's built-in scrolling.
	if full_height <= bounds.size.y:
		target_size.y=full_height
	popup.size=Vector2i(target_size.floor())
	var position := Vector2(popup.position)
	position.x=clampf(position.x,bounds.position.x,bounds.end.x-popup.size.x)
	var below_space := bounds.end.y - position.y
	var above_space := position.y - bounds.position.y
	if full_height <= bounds.size.y and below_space < full_height and above_space >= full_height:
		position.y-=full_height
	position.y=clampf(position.y,bounds.position.y,bounds.end.y-popup.size.y)
	popup.position=Vector2i(position.round())

static func _popup_full_height(popup: PopupMenu) -> float:
	var font := popup.get_theme_font("font")
	var font_size := popup.get_theme_font_size("font_size")
	var row_height := float(font.get_height(font_size)) + float(popup.get_theme_constant("v_separation"))
	var panel := popup.get_theme_stylebox("panel")
	var total := panel.get_minimum_size().y
	for index in range(popup.get_item_count()):
		if popup.is_item_separator(index):
			total += maxf(5.0, float(popup.get_theme_constant("h_separation")))
		else:
			var icon := popup.get_item_icon(index)
			total += maxf(row_height, float(icon.get_height()) + 8.0 if icon != null else row_height)
	return ceilf(total)
