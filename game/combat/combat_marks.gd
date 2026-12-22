extends RefCounted
## The things that are neither hero nor enemy: a flying shot, a floor mark that
## warns and then strikes, and the after-image that draws attacks.


class Shot extends RefCounted:
	var kind := "flash"
	var pos := Vector3.ZERO
	var last := Vector3.ZERO
	var vel := Vector3.ZERO
	var radius := 0.25
	var damage := 8.0
	var push := 3.0
	var heavy := false
	var slow := 0
	var life := 240
	var owner := 0
	## Sent back by the hero: it now hits enemies.
	var turned := false
	var dead := false


class Zone extends RefCounted:
	## circle / ring / lane / row
	var shape := "circle"
	var pos := Vector3.ZERO
	var aim := Vector2.RIGHT
	var radius := 1.0
	var inner := 0.0
	var length := 1.0
	var width := 1.0
	var t := 0
	var warn := 30
	var active := 6
	var damage := 10.0
	var push := 4.0
	var heavy := false
	var owner := 0
	## Follows its owner (and the owner's aim) until this tick.
	var follow := 0
	var hits_all := false
	## Element of a district rule ("press", "spark", "spore"); empty for attacks.
	var kind := ""
	var struck: Array[int] = []
	var dead := false

	func live() -> bool:
		return t >= warn and t < warn + active

	func share() -> float:
		return clampf(float(t) / float(maxi(1, warn)), 0.0, 1.0)

	func holds(point: Vector3, body_radius: float) -> bool:
		var rel := Vector2(point.x - pos.x, point.z - pos.z)
		match shape:
			"circle": return rel.length() <= radius + body_radius * 0.5
			"ring":
				var far := rel.length()
				return far <= radius and far >= inner
			"row": return absf(rel.y) <= width + body_radius * 0.3
			_:
				var along := rel.dot(aim)
				return along >= -0.2 and along <= length + body_radius * 0.5 and absf(rel.cross(aim)) <= width + body_radius * 0.5


class Decoy extends RefCounted:
	var pos := Vector3.ZERO
	var facing := 1
	var life := 150
