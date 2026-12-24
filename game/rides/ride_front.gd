extends "res://game/rides/ride_rig.gd"
## What a visitor walks up to: the paved apron, the lit name board over the gate,
## the queue rail and the sticker machine that prints the ride's photos.
const PINK := Color("#d9587f")
const MILK := Color("#e9dccd")
const CYAN := Color("#6fd8e6")

var title := ""
var radius := 5.0
var tint := WARM
## Where the walker boards and where the sticker machine stands, on the ground.
var gate := Vector3(0, 0, 6)
var booth := Vector3(3, 0, 6)
var paved := true
var label: Label3D


func _shape() -> void:
	glow = tint
	heart = gate + Vector3(0, 2.6, -0.4)
	reach = 5.5
	var paint := body(0.45, 0.12, 0.6)
	var s := Kit.Sculpt.new()
	if paved: _apron()
	# The board over the gate: two bulb-studded posts and a swept sign.
	for side: float in [-1.0, 1.0]:
		var foot := gate + Vector3(side * 1.75, 0, -0.75)
		s.tube(foot + Vector3(0, 0.16, 0), 0.32, 0.26, 0.32, DARK, 12)
		s.tube(foot + Vector3(0, 1.55, 0), 0.12, 0.1, 2.7, MILK, 10)
		for ring in 4: s.tube(foot + Vector3(0, 0.75 + ring * 0.6, 0), 0.15, 0.15, 0.1, tint.darkened(0.45), 10)
		s.ball(foot + Vector3(0, 3.05, 0), 0.19, tint)
		bulb_line(self, foot + Vector3(0, 0.6, 0.18), foot + Vector3(0, 2.7, 0.18), 6, WARM, 0.24)
		bulb(self, foot + Vector3(0, 3.05, 0), tint, 0.3 + side * 0.2, 0.9)
		# Queue rail back to the ride.
		for post in 3:
			var at := gate + Vector3(side * 0.95, 0.45, 0.35 - post * 0.75)
			s.tube(at, 0.045, 0.04, 0.9, Color("#a88a4a"), 8)
			s.ball(at + Vector3(0, 0.48, 0), 0.075, Color("#c7a55a"), Color.TRANSPARENT, 8, 5)
		for hop in 2:
			var from := gate + Vector3(side * 0.95, 0.78, 0.35 - hop * 0.75)
			var to := from - Vector3(0, 0, 0.75)
			var mid := (from + to) * 0.5 - Vector3(0, 0.16, 0)
			pipe(s, from, mid, 0.035, PINK.darkened(0.45), 6)
			pipe(s, mid, to, 0.035, PINK.darkened(0.45), 6)
	const PARTS := 9
	for index in PARTS:
		var a := lerpf(-1.0, 1.0, float(index) / PARTS)
		var b := lerpf(-1.0, 1.0, float(index + 1) / PARTS)
		var y := 2.95 + 0.34 * (1.0 - (a + b) * (a + b) * 0.25)
		s.box(gate + Vector3((a + b) * 0.9, y, -0.72), Vector3(3.6 / PARTS + 0.012, 0.74, 0.16), Color("#1c2830"))
		s.box(gate + Vector3((a + b) * 0.9, y + 0.4, -0.7), Vector3(3.6 / PARTS + 0.02, 0.09, 0.24), tint.darkened(0.25))
		s.box(gate + Vector3((a + b) * 0.9, y - 0.4, -0.7), Vector3(3.6 / PARTS + 0.02, 0.09, 0.24), tint.darkened(0.25))
		bulb(self, gate + Vector3((a + b) * 0.9, y + 0.41, -0.56), WARM, index * 0.11, 0.27)
		bulb(self, gate + Vector3((a + b) * 0.9, y - 0.39, -0.56), WARM, 1.0 - index * 0.11, 0.27)
	lids.append(part("Gate", s, paint))
	var machine := Kit.Sculpt.new()
	_machine(machine)
	part("Machine", machine, paint)
	label = Label3D.new()
	label.text = title
	label.font_size = 64
	label.pixel_size = minf(0.0082, 2.9 / maxf(float(title.length()) * 64.0, 1.0))
	label.position = gate + Vector3(0, 3.24, -0.62)
	label.modulate = Color("#fff4dc")
	label.outline_size = 14
	label.outline_modulate = tint.darkened(0.72)
	add_child(label)
	sign_letters(label)
	lids.append(label)


func _apron() -> void:
	var floor_paint := body(0.75, 0.05, 0.5, "concrete")
	var s := Kit.Sculpt.new()
	const SIDES := 40
	for index in SIDES:
		var a := TAU * index / SIDES
		var b := TAU * (index + 1) / SIDES
		var p := func(angle: float, r: float, y: float) -> Vector3: return Vector3(cos(angle) * r, y, sin(angle) * r)
		var r := radius + 0.55
		s.tri(Vector3(0, 0.13, 0), p.call(a, r, 0.13), p.call(b, r, 0.13), Color("#6d6f6c") if (index / 2) % 2 else Color("#7a7b76"))
		s.quad(p.call(b, r, 0.13), p.call(a, r, 0.13), p.call(a, r + 0.14, 0.0), p.call(b, r + 0.14, 0.0), Color("#8c8a80"))
		if index % 2 == 0: s.quad(p.call(a, r - 0.12, 0.137), p.call(b, r - 0.12, 0.137), p.call(b, r - 0.34, 0.137), p.call(a, r - 0.34, 0.137), tint.darkened(0.3))
	# The path from the lawn to the gate.
	s.box(gate + Vector3(0, 0.06, -0.55), Vector3(4.6, 0.13, 3.0), Color("#77776f"))
	if absf(booth.x - gate.x) > 2.4: s.box(booth + Vector3(0, 0.06, 0.15), Vector3(2.6, 0.13, 2.2), Color("#6f706a"))
	part("Apron", s, floor_paint, null, false)


## A sticker machine: milky pink housing, a striped curtain, a ring light round
## the lens and the slot where the strip comes out.
func _machine(s: Kit.Sculpt) -> void:
	var o := booth
	s.box(o + Vector3(0, 0.12, 0), Vector3(1.9, 0.24, 1.3), DARK)
	s.box(o + Vector3(0, 1.25, -0.42), Vector3(1.8, 2.1, 0.34), MILK)
	for side: float in [-1.0, 1.0]:
		s.box(o + Vector3(side * 0.84, 1.25, 0.05), Vector3(0.14, 2.1, 1.1), PINK)
		s.box(o + Vector3(side * 0.93, 1.25, 0.2), Vector3(0.05, 1.7, 0.5), MILK)
	s.box(o + Vector3(0, 2.38, 0.05), Vector3(1.98, 0.26, 1.34), PINK)
	s.box(o + Vector3(0, 2.56, 0.05), Vector3(1.7, 0.12, 1.1), MILK)
	# Half-drawn curtain over the seat.
	for fold in 5:
		s.tube(o + Vector3(-0.68 + fold * 0.155, 1.5, 0.5 + 0.03 * (fold % 2)), 0.09, 0.08, 1.5, PINK.darkened(0.2) if fold % 2 else MILK, 8)
	s.box(o + Vector3(0.3, 0.5, 0.0), Vector3(0.9, 0.16, 0.5), Color("#3b2a33"))
	# Lens, ring light, screen and print slot on the back wall of the open half.
	s.tube(o + Vector3(0.34, 1.72, -0.2), 0.25, 0.25, 0.08, DARK, 18, Basis(Vector3.RIGHT, PI * 0.5))
	s.tube(o + Vector3(0.34, 1.72, -0.15), 0.12, 0.1, 0.1, Color("#7fb8c9"), 14, Basis(Vector3.RIGHT, PI * 0.5))
	s.box(o + Vector3(0.34, 1.2, -0.22), Vector3(0.7, 0.42, 0.06), Color("#bfeef2"))
	s.box(o + Vector3(1.0, 0.85, 0.3), Vector3(0.06, 0.24, 0.36), DARK)
	# A big shutter button of a crown on top.
	s.tube(o + Vector3(0, 2.72, 0.05), 0.34, 0.3, 0.22, DARK, 16)
	s.tube(o + Vector3(0, 2.86, 0.05), 0.22, 0.2, 0.1, Color("#d8453b"), 16)
	bulb_ring(self, o + Vector3(0.34, 1.72, -0.12), 0.31, 14, Color("#fff3e2"), 0.17, 1.0, Basis(Vector3.RIGHT, PI * 0.5))
	bulb_line(self, o + Vector3(-0.9, 2.38, 0.74), o + Vector3(0.9, 2.38, 0.74), 9, PINK.lightened(0.25), 0.26)
	for side: float in [-1.0, 1.0]: bulb_line(self, o + Vector3(side * 0.93, 0.5, 0.62), o + Vector3(side * 0.93, 2.1, 0.62), 7, CYAN if side > 0.0 else PINK.lightened(0.2), 0.22)
	bulb(self, o + Vector3(0.34, 1.3, 0.1), Color("#ffe6d2"), 0.0, 1.5)
	bulb(self, o + Vector3(0, 2.9, 0.05), Color("#ff6a5c"), 0.5, 0.8)
