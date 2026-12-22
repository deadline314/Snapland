extends RefCounted
## Parts of the broken wheel park: cabins, rim and spokes, roofs that stand out of
## the smog, gangway rails, chalk, screws. sky_scenery decides where they go and
## sky_life hangs the ones that move. One accent only: the sunset orange of the
## cabins, the lamps and the tape. Everything else is steel, concrete or bone.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const STEEL := Color("#66747c")
const DARK := Color("#1d262c")
const PALE := Color("#c3c8c6")
const BONE := Color("#a9aca6")
const RUST := Color("#74432a")
const ORANGE := Color("#dd5f1e")
## Cabin enamel, deeper than the rest so full sun does not bleach it.
const ENAMEL := Color("#c8440c")
const FADED := Color("#a45c38")
const GLASS := Color("#101a21")
## Light, not paint: lamps, beacons and lit windows.
const SUN := Color("#ff8a3c")
const RIM := Color("#a9b3b5")
const CABIN := Vector3(1.3, 1.36, 1.14)

var world: Node3D
var kit: Kit
var cold: ColdKit
## Shaped parts with painted grain: rims, cabin roofs, tilted plates.
var structure: Kit.Sculpt


func _init(owner: Node3D, scenery_kit: Kit, cold_kit: ColdKit, sculpt: Kit.Sculpt) -> void:
	world = owner
	kit = scenery_kit
	cold = cold_kit
	structure = sculpt


## Stable 0..1 value for a number, so a rebuilt park looks the same.
static func scatter(value: float) -> float:
	return fposmod(sin(value * 12.9898 + 4.137) * 43758.5453, 1.0)


# --- Cabins ---------------------------------------------------------------------

## Draws one cabin into `s`, its floor's middle at the origin of `s.frame`.
static func draw_cabin(s: Kit.Sculpt, paint: Color, wrecked := false) -> void:
	var half := CABIN * 0.5
	s.box(Vector3(0, 0.05, 0), Vector3(CABIN.x + 0.06, 0.1, CABIN.z + 0.06), DARK)
	s.box(Vector3(0, 0.33, 0), Vector3(CABIN.x, 0.48, CABIN.z), paint)
	s.box(Vector3(0, 0.56, 0), Vector3(CABIN.x + 0.05, 0.07, CABIN.z + 0.05), PALE.darkened(0.1))
	s.box(Vector3(0, 0.82, 0), Vector3(CABIN.x - 0.1, 0.5, CABIN.z - 0.1), GLASS)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]: s.box(Vector3(x * (half.x - 0.04), 0.82, z * (half.z - 0.04)), Vector3(0.09, 0.52, 0.09), paint.darkened(0.12))
	for x: float in [-0.2, 0.2]: s.box(Vector3(x, 0.82, half.z - 0.03), Vector3(0.05, 0.5, 0.05), paint.darkened(0.12))
	s.box(Vector3(0, 0.33, half.z + 0.012), Vector3(0.42, 0.44, 0.02), paint.lightened(0.10))
	s.box(Vector3(0.14, 0.38, half.z + 0.03), Vector3(0.09, 0.04, 0.03), DARK)
	# Rust runs from every seam.
	for streak in 4:
		var x := -0.5 + streak * 0.33
		s.box(Vector3(x, 0.26 + 0.05 * (streak % 2), half.z + 0.008), Vector3(0.05, 0.3 - 0.06 * (streak % 3), 0.012), RUST)
	if wrecked:
		s.box(Vector3(-0.1, 1.09, 0.08), Vector3(CABIN.x + 0.08, 0.12, CABIN.z + 0.06), PALE.darkened(0.12), Basis(Vector3.BACK, 0.16))
		s.box(Vector3(half.x + 0.3, 0.4, 0.2), Vector3(0.62, 0.86, 0.05), paint.darkened(0.2), Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, 0.2))
	else:
		s.box(Vector3(0, 1.12, 0), Vector3(CABIN.x + 0.12, 0.12, CABIN.z + 0.12), PALE)
		s.box(Vector3(0, 1.23, 0), Vector3(CABIN.x - 0.3, 0.12, CABIN.z - 0.3), PALE.darkened(0.12))
		for x: float in [-0.12, 0.12]: s.box(Vector3(x, 1.32, 0), Vector3(0.06, 0.14, 0.5), DARK)


## A cabin lying where it fell. `number` is painted on its side.
func wreck(frame: Transform3D, paint: Color, number := "", broken := true) -> void:
	structure.frame = frame
	draw_cabin(structure, paint, broken)
	structure.frame = Transform3D.IDENTITY
	if number.is_empty(): return
	var label: Label3D = world._label(number, frame * Vector3(-0.42, 0.34, CABIN.z * 0.5 + 0.03), 40, PALE)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.basis = frame.basis.orthonormalized()
	label.pixel_size = 0.0068
	label.outline_size = 0
	label.visibility_range_end = 0.0


# --- The wheel ------------------------------------------------------------------

## A stretch of the double rim from `from` to `to` (radians), in the XY plane of
## `s.frame`, with its inner ring, ties and spokes. The last bays at a broken end
## bend out of true.
static func draw_rim(s: Kit.Sculpt, radius: float, from: float, to: float, spokes: bool) -> void:
	var bays := int(absf(to - from) / (TAU / 48.0))
	for depth: float in [-0.46, 0.46]:
		for bay in bays:
			var a0 := lerpf(from, to, float(bay) / bays)
			var a1 := lerpf(from, to, float(bay + 1) / bays)
			var torn := maxf(0.0, 1.0 - minf(bay, bays - 1 - bay) / 2.5)
			var low := Vector3(cos(a0), sin(a0), 0) * radius
			var high := Vector3(cos(a1), sin(a1), 0) * radius
			var middle := (low + high) * 0.5 + Vector3(0, 0, depth + torn * 0.22 * signf(depth))
			var lean := Basis(Vector3.BACK, (a0 + a1) * 0.5 + PI * 0.5 + torn * 0.12 * signf(depth))
			var tone := RIM.darkened(0.16 * scatter(bay * 3.7 + depth)) if scatter(bay * 1.9 + depth) > 0.2 else RUST
			s.box(middle, Vector3(low.distance_to(high) + 0.05, 0.24, 0.16), tone, lean)
			if bay % 4 == 1: s.box(middle + lean * Vector3(0, 0, 0.09 * signf(depth)), Vector3(0.62, 0.15, 0.02), ORANGE, lean)
			s.box(middle * Vector3(0.56, 0.56, 1.0), Vector3(low.distance_to(high) * 0.56 + 0.04, 0.12, 0.09), RIM.darkened(0.3), lean)
			# Lattice between the two rings.
			var inner := Vector3(cos(a1), sin(a1), 0) * radius * 0.86 + Vector3(0, 0, depth)
			for end: Vector3 in [low, high]:
				var brace := inner - (end + Vector3(0, 0, depth))
				s.box((inner + end + Vector3(0, 0, depth)) * 0.5, Vector3(0.05, brace.length(), 0.05), RIM.darkened(0.25), ColdKit._along(brace))
			s.box(Vector3(cos(a0), sin(a0), 0) * radius * 0.86 + Vector3(0, 0, depth), Vector3(low.distance_to(high) * 0.86 + 0.04, 0.1, 0.08), RIM.darkened(0.2), Basis(Vector3.BACK, a0 + PI * 0.5))
	for bay in range(0, bays + 1, 2):
		var angle := lerpf(from, to, float(bay) / bays)
		s.box(Vector3(cos(angle), sin(angle), 0) * radius, Vector3(0.09, 0.09, 1.0), DARK)
	if not spokes: return
	for bay in range(0, bays + 1, 4):
		var angle := lerpf(from, to, float(bay) / bays)
		var out := Vector3(cos(angle), sin(angle), 0)
		var turn := Basis(Vector3.BACK, angle - PI * 0.5)
		for depth: float in [-0.46, 0.46]:
			s.box(out * radius * 0.5 + Vector3(0, 0, depth), Vector3(0.11, radius, 0.09), RIM.darkened(0.1 if bay % 8 == 0 else 0.3), turn)
		var cross := Basis(Vector3.BACK, angle - PI * 0.5) * Basis(Vector3.RIGHT, 0.92 / (radius * 0.5))
		s.box(out * radius * 0.72, Vector3(0.05, radius * 0.5, 0.05), RIM.darkened(0.35), cross)


## A steel member with rivets between two points, textured like the decks.
func beam(from: Vector3, to: Vector3, thick: float, paint := STEEL) -> void:
	kit.surface(cold.material("plates")).add((from + to) * 0.5, Vector3(thick, from.distance_to(to), thick), ColdKit._along(to - from), paint)


## A lattice mast: four chords, rungs and one diagonal a bay on the seen sides.
func lattice(at: Vector3, height: float, width: float, paint := STEEL) -> void:
	var half := width * 0.5
	for x: float in [-half, half]:
		for z: float in [-half, half]: kit.detail.box(at + Vector3(x, height * 0.5, z), Vector3(0.07, height, 0.07), paint)
	var bays := int(height / width)
	for bay in bays:
		var y := (bay + 0.5) * height / bays
		for side: Array in [[Vector3(0, 0, half), Vector3.BACK], [Vector3(half, 0, 0), Vector3.RIGHT]]:
			var turn: Basis = Basis.IDENTITY if side[1] == Vector3.BACK else Basis(Vector3.UP, PI * 0.5)
			var lean := 0.78 if bay % 2 == 0 else -0.78
			kit.detail.box(at + side[0] + Vector3(0, y, 0), Vector3(0.045, width * 1.38, 0.045), paint.darkened(0.2), turn * Basis(Vector3.BACK, lean))
			kit.detail.box(at + side[0] + Vector3(0, y + height / bays * 0.5, 0), Vector3(width, 0.05, 0.05), paint.darkened(0.1), turn)


## The top floors of a building whose street is somewhere under the smog.
func roof(center: Vector2, size: Vector2, top: float, paint := BONE, lit_panes := 0.35) -> void:
	var foot: float = world.SMOG_Y - 0.3
	cold.slab("concrete", Vector3(center.x, (top + foot) * 0.5, center.y), Vector3(size.x, top - foot, size.y), paint.darkened(0.25))
	cold.slab("concrete", Vector3(center.x, top + 0.01, center.y), Vector3(size.x - 0.3, 0.04, size.y - 0.3), paint)
	for side: float in [-0.5, 0.5]:
		cold.slab("concrete", Vector3(center.x, top + 0.14, center.y + side * (size.y - 0.18)), Vector3(size.x, 0.3, 0.18), paint.lightened(0.05))
		cold.slab("concrete", Vector3(center.x + side * (size.x - 0.18), top + 0.14, center.y), Vector3(0.18, 0.3, size.y), paint.lightened(0.05))
	# One row of windows shows above the smog on the side facing the camera.
	var panes := int(size.x / 0.62)
	for pane in panes:
		var at := Vector3(center.x - size.x * 0.5 + (pane + 0.5) * size.x / panes, top - 0.42, center.y + size.y * 0.5 + 0.01)
		if at.y < world.SMOG_Y + 0.2: continue
		kit.detail.box(at, Vector3(0.4, 0.42, 0.03), GLASS)
		if scatter(pane * 7.0 + center.x) < lit_panes: cold.led(at + Vector3(0, 0, 0.02), Vector3(0.32, 0.34, 0.02), SUN.darkened(0.35), Basis.IDENTITY, 0.4 + 0.6 * scatter(pane + center.y))


# --- Runs -----------------------------------------------------------------------

## A handrail along a slope, bent and with bars gone. `reach` runs across the
## slope to the side the posts stand on.
func handrail(from: Vector3, to: Vector3, paint := STEEL, gone := 0.18, height := 0.92) -> void:
	var span := to - from
	var count := maxi(1, int(span.length() / 1.05))
	for index in count + 1:
		var at := from.lerp(to, float(index) / count)
		var chance := scatter(at.x * 3.1 + at.z * 7.7)
		if chance < gone and index > 0 and index < count: continue
		kit.detail.box(at + Vector3(0, height * 0.5, 0), Vector3(0.07, height, 0.07), paint.darkened(0.1), Basis(Vector3.BACK, (chance - 0.5) * 0.14))
	var along := Basis.looking_at(span.normalized(), Vector3.UP)
	for y: float in [height, height * 0.52]:
		var broken := scatter(from.x + to.z + y) < 0.3
		var middle := (from + to) * 0.5 + Vector3(0, y, 0)
		if not broken:
			kit.detail.box(middle, Vector3(0.06, 0.06, span.length()), paint, along)
			continue
		# A length of rail has torn loose and hangs off its last post.
		kit.detail.box(from.lerp(to, 0.27) + Vector3(0, y, 0), Vector3(0.06, 0.06, span.length() * 0.54), paint, along)
		kit.detail.box(from.lerp(to, 0.68) + Vector3(0, y - 0.13, 0), Vector3(0.06, 0.06, span.length() * 0.27), RUST, along * Basis(Vector3.RIGHT, -0.22))
		kit.detail.box(from.lerp(to, 0.91) + Vector3(0, y, 0), Vector3(0.06, 0.06, span.length() * 0.18), paint, along)


## Orange and bone dashes laid along a line on the floor.
func dashes(from: Vector3, to: Vector3, width := 0.12, dash := 0.5, gap := 0.35, paint := ORANGE) -> void:
	var span := to - from
	var count := int(span.length() / (dash + gap))
	var turn := ColdKit._facing(Vector3(span.x, 0, span.z))
	for index in count:
		var at := from + span.normalized() * ((index + 0.5) * (dash + gap))
		if scatter(at.x * 5.3 + at.z) < 0.14: continue
		kit.detail.box(at + Vector3(0, 0.012, 0), Vector3(dash * (0.7 + 0.3 * scatter(at.z * 3.0)), 0.008, width), paint.darkened(0.2 * scatter(at.x)), turn)


## A dropped screw in its chalk ring, with the fine written beside it.
func screw(at: Vector3, ringed := true) -> void:
	var turn := scatter(at.x * 9.0 + at.z) * TAU
	var lie := Basis(Vector3.UP, turn) * Basis(Vector3.BACK, PI * 0.5)
	kit.detail.tube(at + Vector3(0, 0.035, 0), 0.02, 0.02, 0.17, PALE, 6, lie)
	kit.detail.tube(at + Vector3(0, 0.04, 0) + lie * Vector3(0, 0.09, 0), 0.05, 0.05, 0.035, PALE.darkened(0.25), 6, lie)
	if not ringed: return
	for step in 11:
		var angle := TAU * step / 11.0
		kit.detail.box(at + Vector3(cos(angle) * 0.24, 0.011, sin(angle) * 0.22), Vector3(0.12, 0.006, 0.026), PALE, Basis(Vector3.UP, -angle + PI * 0.5))
	kit.detail.box(at + Vector3(0.44, 0.011, 0.02), Vector3(0.09, 0.006, 0.024), PALE)
	for digit in 4: kit.detail.box(at + Vector3(0.53 + digit * 0.075, 0.011, 0.02), Vector3(0.02 if digit == 0 else 0.05, 0.006, 0.1), PALE.darkened(0.08))


## Flat round of cable or hose.
func coil(at: Vector3, radius := 0.36, paint := DARK, turns := 3) -> void:
	for turn in turns:
		for step in 12:
			var angle := TAU * step / 12.0
			var reach := radius - turn * 0.03
			kit.detail.box(at + Vector3(cos(angle) * reach, 0.05 + turn * 0.07, sin(angle) * reach), Vector3(reach * 0.55, 0.07, 0.08), paint.darkened(0.08 * turn), Basis(Vector3.UP, -angle + PI * 0.5))
	kit.contact(at, radius * 2.6, radius * 2.4)


## Upright gas bottle.
func bottle(at: Vector3, paint := STEEL, height := 1.25) -> void:
	kit.detail.tube(at + Vector3(0, height * 0.46, 0), 0.15, 0.15, height * 0.84, paint, 10)
	kit.detail.ball(at + Vector3(0, height * 0.88, 0), 0.15, paint, Color.TRANSPARENT, 10, 3, 0.8, true)
	kit.detail.tube(at + Vector3(0, height, 0), 0.05, 0.05, 0.12, DARK, 6)
	kit.detail.tube(at + Vector3(0, height * 0.62, 0), 0.156, 0.156, 0.12, ORANGE, 10)
	kit.contact(at, 0.55, 0.5)


## A netting panel from four corners, sagging in the middle.
func net(corners: Array[Vector3], cells := 9, sag := 0.5, paint := ORANGE) -> void:
	for direction in 2:
		for line in cells + 1:
			var share := float(line) / cells
			var from := corners[0].lerp(corners[1], share) if direction == 0 else corners[0].lerp(corners[3], share)
			var to := corners[3].lerp(corners[2], share) if direction == 0 else corners[1].lerp(corners[2], share)
			var last := from
			for step in range(1, 7):
				var along := step / 6.0
				var drop := sag * 4.0 * along * (1.0 - along) * (4.0 * share * (1.0 - share) * 0.8 + 0.2)
				var next := from.lerp(to, along) - Vector3(0, drop, 0)
				if scatter(line * 5.0 + step + direction * 31.0) > 0.08: kit.detail.ribbon(last, next, 0.035, paint.darkened(0.15 * (line % 2)))
				last = next
