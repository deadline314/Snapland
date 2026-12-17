extends RefCounted
## Drawing board for the traveller's round, dark-soled hiking boots.
## Coordinates in the 280 × 360 drawing, no pivots or animated meshes.
## Each stamp has its own outline, leather grain, toe cap and sole. The
## registration point is inside the ankle opening, not the box centre.
const INK := "#0d0a1e"
const DEFINITIONS := """<defs>
<radialGradient id="leather" cx="68%" cy="53%" r="73%">
 <stop offset="0%" stop-color="#8c4a26"/><stop offset="38%" stop-color="#663520"/>
 <stop offset="76%" stop-color="#4a2520"/><stop offset="100%" stop-color="#301922"/>
</radialGradient>
<linearGradient id="side" x1="0%" y1="40%" x2="85%" y2="42%">
 <stop offset="0%" stop-color="#3c2025"/><stop offset="53%" stop-color="#653922"/>
 <stop offset="100%" stop-color="#4e2a20"/>
</linearGradient>
<linearGradient id="rubber" x1="0%" y1="0%" x2="10%" y2="100%">
 <stop offset="0%" stop-color="#291e33"/><stop offset="100%" stop-color="#141329"/>
</linearGradient>
<linearGradient id="band" x1="0%" y1="100%" x2="15%" y2="0%">
 <stop offset="0%" stop-color="#543024"/><stop offset="47%" stop-color="#79503a"/>
 <stop offset="100%" stop-color="#60402e"/>
</linearGradient>
<radialGradient id="trousers" cx="54%" cy="66%" r="66%">
 <stop offset="0%" stop-color="#fff0cf"/><stop offset="44%" stop-color="#ffe7c1"/>
 <stop offset="72%" stop-color="#f3cca0"/><stop offset="100%" stop-color="#c49572"/>
</radialGradient>
<radialGradient id="shade" cx="48%" cy="66%" r="65%">
 <stop offset="0%" stop-color="#ffe5bd"/><stop offset="53%" stop-color="#f8d7b0"/>
 <stop offset="100%" stop-color="#bf8660"/>
</radialGradient>
<linearGradient id="near_skin" x1="0%" y1="0%" x2="35%" y2="90%">
 <stop offset="0%" stop-color="#009900"/><stop offset="46%" stop-color="#00eb00"/>
 <stop offset="74%" stop-color="#00ff00"/><stop offset="100%" stop-color="#00df00"/>
</linearGradient>
<linearGradient id="far_skin" x1="0%" y1="0%" x2="32%" y2="93%">
 <stop offset="0%" stop-color="#008000"/><stop offset="65%" stop-color="#00e000"/>
 <stop offset="100%" stop-color="#00d200"/>
</linearGradient>
</defs>"""


static func path(d: String, fill: String, pen := "none", width := 1.0) -> String:
	return '<path d="%s" fill="%s" stroke="%s" stroke-width="%.1f" stroke-linejoin="round" stroke-linecap="round"/>' % [d, fill, pen, width]


static func line(d: String, pen := "#341c20", width := 1.6) -> String:
	return path(d, "none", pen, width)


static func _print(outer: String, rubber: String, panel: String, cuff: String, stitch: String, shine: String) -> String:
	return path(outer, "url(#leather)") + path(rubber, "url(#rubber)", "#24172b", 1.7) \
		+ path(panel, "url(#side)", "#4a2420", 1.1) + path(cuff, "url(#band)", "#321720", 1.7) \
		+ line(stitch) + line(shine, "#99512a", 1.65) + line(outer, INK, 4.4)


static func _profile(pose: String) -> Array:
	match pose:
		"reach":
			return [19,51,_print(
				"M4 9 Q5 4 13 5 L31 2 Q36 2 36 8 L36 14 L43 19 C55 15 63 20 64 32 L62 37 Q46 47 27 47 L24 45 L23 49 L10 51 Q6 51 6 47 L5 36 L4 27 L6 20 Z",
				"M6 40 Q35 41 63 29 L63 36 C55 42 39 45 27 47 L23 44 L23 48 L8 50 Z",
				"M6 13 L32 11 L37 23 Q26 25 28 36 L8 39 L5 27 Z",
				"M5 9 Q11 14 23 10 L31 4 L35 10 L31 16 L19 20 L7 19 Z",
				"M8 22 L29 18 M10 31 L18 30 M30 10 L37 11 M30 15 L40 16 M33 20 L41 20 M28 33 Q30 23 37 21",
				"M41 24 Q49 20 54 22 M18 16 L21 15")]
		"lift":
			return [31,55,_print(
				"M18 2 Q23 3 31 8 L42 12 Q46 14 41 21 L40 29 C51 37 49 48 43 54 Q36 57 24 51 L12 42 L12 39 L9 39 Q2 32 3 24 L8 16 L13 12 Z",
				"M6 19 Q11 37 28 45 Q38 50 46 47 L42 54 Q29 56 12 42 L13 39 L9 39 Q2 33 3 24 Z",
				"M14 9 Q22 13 35 17 L31 31 L22 43 Q9 34 8 20 Z",
				"M18 2 Q23 10 32 10 L40 14 L35 20 Q27 19 20 15 L14 11 Z",
				"M16 15 Q23 21 29 22 M13 22 L19 26 M39 16 L33 17 M32 22 L40 22 M32 27 L40 27 M24 40 Q27 33 35 31",
				"M33 35 Q38 36 40 40 M18 11 L23 14")]
		"heel":
			return [25,52,_print(
				"M11 4 Q17 3 25 6 L39 6 Q42 8 40 14 L39 20 L44 26 C57 29 59 40 54 49 Q50 54 35 51 L18 46 L17 43 L13 44 L4 40 L3 34 Q4 23 8 19 L9 10 Z",
				"M4 31 Q23 42 42 43 L55 42 L53 49 Q50 53 37 51 L18 46 L17 43 L13 44 L4 40 Z",
				"M10 11 Q19 17 32 14 L33 28 Q23 31 22 40 L6 32 L5 26 L9 21 Z",
				"M11 4 Q17 8 28 8 L35 7 L37 13 L29 18 L10 14 Z",
				"M8 18 L25 21 M9 28 L16 30 M30 12 L40 13 M31 18 L41 20 M32 24 L43 26 M23 39 Q24 31 34 29",
				"M36 32 Q44 31 48 35 M21 13 L27 13")]
	return [20,50,_print(
		"M6 6 Q9 2 18 4 L30 2 Q35 2 35 9 L36 15 L43 21 C56 21 63 26 63 39 L61 45 Q56 51 36 50 L25 49 L22 47 L20 49 L6 49 Q2 49 3 44 L4 32 L5 24 L7 19 L5 13 Z",
		"M4 38 Q13 39 22 40 Q43 45 62 38 L61 45 Q55 51 35 50 L25 49 L22 47 L20 49 L5 49 Z",
		"M7 14 L29 14 L35 24 Q24 28 24 40 L5 38 L5 28 L8 22 Z",
		"M6 7 Q15 13 25 8 L30 4 L32 12 L27 17 L17 18 L7 16 Z",
		"M8 21 L23 21 M10 33 L17 33 M30 10 L36 12 M28 15 L38 17 M31 20 L40 21 M23 37 Q24 28 32 25",
		"M39 27 Q48 24 53 27 M18 14 L23 13")]


static func _quarter(pose: String) -> Array:
	if pose == "reach":
		return [19,52,_print(
			"M3 10 L8 5 L25 2 L33 4 L35 10 L38 16 Q55 14 59 29 Q62 41 48 46 L30 52 L11 52 Q6 51 6 43 L5 31 Z",
			"M6 43 Q18 33 37 30 Q50 27 58 30 Q60 42 46 46 L27 52 L10 52 Z",
			"M6 12 L28 12 L30 21 Q18 27 14 38 L6 42 L5 32 Z",
			"M5 9 Q14 11 19 7 L29 4 L31 10 L24 15 L10 19 Z",
			"M9 21 L20 18 M19 11 L32 9 M21 15 L35 12 M23 20 L37 17 M16 33 Q18 26 24 24",
			"M29 22 Q37 19 45 21 M13 13 L16 12")]
	if pose == "lift":
		return [25,51,_print(
			"M14 2 L39 8 Q42 12 36 20 L35 26 Q44 29 45 40 Q44 51 33 51 L16 49 L5 44 L2 32 L5 22 L9 12 Z",
			"M3 34 Q21 44 44 41 Q43 51 34 51 L16 49 L5 44 Z",
			"M9 11 L23 16 L26 25 Q14 26 11 37 L4 34 L5 22 Z",
			"M14 3 L36 9 L32 18 Q27 19 10 13 Z",
			"M9 16 L16 19 M21 14 L37 17 M21 20 L35 22 M21 25 L35 27 M13 34 Q16 29 21 29",
			"M24 32 Q31 30 37 34")]
	return [20,50,_print(
		"M7 6 Q11 2 16 4 L32 3 L36 6 L36 15 L40 21 Q55 23 56 38 Q58 48 47 49 L31 50 L13 49 L4 48 L3 41 L3 33 L6 18 Z",
		"M3 38 Q19 45 38 42 Q48 42 55 38 L55 45 L48 49 L30 50 L13 49 L4 48 Z",
		"M7 12 L23 12 L23 24 Q14 25 12 40 L4 38 L4 30 Z",
		"M7 6 Q16 10 18 9 L29 5 L33 11 L26 16 L8 17 Z",
		"M7 21 L18 20 M20 10 L34 11 M19 15 L36 16 M22 20 L38 22 M13 39 Q13 30 23 26",
		"M27 28 Q38 24 44 28 M12 13 L17 13")]


static func _front(pose: String) -> Array:
	if pose == "reach":
		return [22,50,_print(
			"M7 6 L13 2 L24 5 L36 2 L40 7 L39 16 L43 22 Q49 34 44 45 Q42 51 23 50 Q5 51 3 45 Q-1 31 5 23 L8 18 Z",
			"M2 37 Q6 31 24 32 Q41 32 46 37 L44 45 Q41 51 24 50 Q5 51 3 45 Z",
			"M6 15 L12 12 L18 20 L6 28 Z",
			"M7 6 L18 8 L26 8 L37 5 L39 14 Q25 9 8 14 Z",
			"M14 8 Q25 10 31 8 M13 14 Q27 16 34 13 M12 18 Q22 22 34 18 M5 29 Q19 21 40 28",
			"M13 21 Q20 17 31 21 M9 11 L13 10")]
	if pose == "lift":
		return [21,46,_print(
			"M7 4 L17 6 L31 4 L36 7 L36 17 L39 23 Q46 28 43 41 Q42 46 31 46 L10 46 L4 43 Q0 30 5 25 L8 15 Z",
			"M3 36 Q22 43 44 37 L42 43 Q41 46 31 46 L10 46 L5 42 Z",
			"M8 14 L15 12 L13 25 L6 30 Z",
			"M8 6 L17 8 L29 5 L33 9 L34 16 Q26 22 10 17 Z",
			"M15 12 Q22 14 30 12 M15 18 Q25 19 32 17 M13 23 Q22 25 31 23 M10 31 Q21 26 33 31",
			"M13 32 Q20 28 28 32")]
	return [23,49,_print(
		"M6 5 Q13 2 18 5 Q29 7 35 3 Q40 2 39 11 L39 16 Q40 22 47 25 C55 29 56 45 49 48 Q41 51 11 49 Q2 48 2 43 L2 33 Q2 28 6 23 L7 16 Z",
		"M2 38 Q25 44 53 38 Q54 47 48 48 Q35 51 10 49 Q1 49 2 43 Z",
		"M8 12 L14 14 L15 22 L7 30 L5 39 L3 35 Z",
		"M7 5 L18 8 L28 8 L36 5 L38 13 Q30 18 8 15 Z",
		"M15 10 Q23 13 33 10 M15 16 Q25 17 35 16 M18 21 Q25 22 38 20 M12 33 Q24 21 45 30",
		"M21 30 Q27 26 36 29 M9 13 L13 13")]


static func _behind(pose: String, diagonal: bool) -> Array:
	if pose in ["lift", "heel"]:
		return [22,51,_print(
			"M7 7 L13 2 L31 3 Q38 3 38 11 L38 21 Q45 26 44 39 L40 49 L32 52 L13 52 L5 49 Q-1 36 5 23 L8 18 Z",
			"M4 32 Q9 27 21 27 Q36 27 43 32 L44 41 L40 49 L32 52 L13 52 L5 49 Z",
			"M8 14 L36 14 L38 21 Q16 17 6 25 Z",
			"M7 7 Q21 14 37 7 L37 14 Q25 19 7 14 Z",
			"M11 20 Q25 15 32 19", "M15 11 L24 12")]
	if diagonal:
		return [21,49,_print(
			"M6 6 L12 2 L29 5 L35 4 L37 9 L38 15 L43 20 Q56 19 57 31 Q57 40 49 43 L31 49 L10 49 L4 46 L3 36 L5 23 Z",
			"M4 37 L23 40 L35 39 Q50 36 56 29 L55 38 L47 43 L32 49 L10 49 L4 46 Z",
			"M5 17 L31 15 L35 38 Q24 42 4 37 L4 27 Z",
			"M6 6 Q23 13 36 7 L37 15 Q23 21 6 15 Z",
			"M8 21 L27 22 M29 16 L33 27 L34 34 M33 11 L38 12 M35 18 L41 18",
			"M43 25 L48 24 M14 12 L21 13")]
	return [22,48,_print(
		"M7 7 L13 3 L29 4 L36 4 L39 9 L38 18 L42 29 L42 40 L38 46 Q25 50 8 47 L3 43 L2 31 L7 20 Z",
		"M3 36 Q21 42 42 36 L42 42 L38 46 Q25 50 8 47 L3 43 Z",
		"M7 18 L36 16 L39 36 Q18 41 5 36 Z",
		"M8 6 Q24 12 37 6 L38 15 Q23 21 7 15 Z",
		"M10 21 Q22 24 35 20 M11 24 L8 34 M32 24 L34 34",
		"M17 13 L23 13")]


static func stamp(view: int, moment: int) -> Array:
	var pose := "plant"
	if moment in [0, 15]: pose = "reach"
	elif moment in [7, 11, 12]: pose = "heel"
	elif moment in [8, 9, 10]: pose = "lift"
	match view:
		0: return _front(pose)
		1: return _quarter(pose)
		2: return _profile(pose)
		_: return _behind(pose, view == 3)
