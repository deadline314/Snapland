extends RefCounted
## Light, haze and colour grade for every region and hour, as one table.
## Each region has a base hour ("day") and only the changes for the others, so
## a region's identity is one row (see design/07-cold-park/art-bible.md).
## Keys match ParkWorld.AIR_KEYS; missing ones fall back to DAY, then to the
## region's own "day".

## The places that stay as they were: rain, sickness, under the ground.
const GLOOMY := ["nightmarket", "hotel", "theatre"]
const GLOOM_DAY := {
	"sky": Color("#6d7c86"), "fog": Color("#76858c"), "fog_density": 0.0028, "ambient": Color("#8fa3ad"), "ambient_energy": 0.79,
	"sun": Color("#dfe6e6"), "sun_energy": 1.35, "glow": 0.10, "saturation": 0.95,
	"shadow_tint": Color("#24404a"), "light_tint": Color("#fbfaf2"), "tint_strength": 0.27, "contrast": 1.14, "vignette": 0.42,
}
const GLOOM_HOURS := {
	"dawn": {"sky": Color("#4d5b69"), "fog": Color("#5f6a74"), "ambient_energy": 0.65, "sun": Color("#e8b48c"), "sun_energy": 0.95, "glow": 0.14},
	"noon": {},
	"dusk": {"sky": Color("#54454a"), "fog": Color("#6a5450"), "ambient": Color("#7d7c8c"), "ambient_energy": 0.61, "sun": Color("#ff9a5e"), "sun_energy": 1.05, "glow": 0.18},
	"night": {"sky": Color("#0b1119"), "fog": Color("#16222c"), "ambient": Color("#4d6a80"), "ambient_energy": 0.56, "sun": Color("#8fb4d8"), "sun_energy": 0.34, "glow": 0.30, "contrast": 1.2, "vignette": 0.5},
}
## Everywhere else: a sunny day out, blue sky and warm light.
const DAY := {"sky": Color("#8fcdf0"), "fog": Color("#bfe0ea"), "ambient": Color("#c4dcea"), "ambient_energy": 0.95, "sun": Color("#fff2cf"), "sun_energy": 2.0, "fog_density": 0.0014, "glow": 0.08, "saturation": 1.16, "shadow_tint": Color("#3a5a8c"), "light_tint": Color("#fffaf0"), "tint_strength": 0.14, "contrast": 1.05, "vignette": 0.18}
const HOURS := {
	"dawn": {"sky": Color("#b9cfe6"), "fog": Color("#f0d2c0"), "ambient": Color("#c2d0ea"), "ambient_energy": 0.98, "sun": Color("#ffe0c0"), "sun_energy": 1.55, "glow": 0.14},
	"noon": {},
	"dusk": {"sky": Color("#f7b070"), "fog": Color("#f2bc8a"), "ambient": Color("#ecc08e"), "ambient_energy": 1.12, "sun": Color("#ffc15c"), "sun_energy": 2.7, "shadow_tint": Color("#6a4a7c"), "glow": 0.2},
	"night": {"sky": Color("#1c2b52"), "fog": Color("#2a3c66"), "ambient": Color("#7f9ad6"), "ambient_energy": 0.85, "sun": Color("#b4ccff"), "sun_energy": 0.6, "shadow_tint": Color("#26366e"), "glow": 0.36, "contrast": 1.08, "vignette": 0.28},
}
const REGIONS := {
	# The plaza, the first thing anybody sees.
	"welcome": {
		"day": {"sky": Color("#86cdf2"), "fog": Color("#c3e2ea"), "ambient": Color("#d4e0e4"), "ambient_energy": 0.62, "sun": Color("#fff0cc"), "sun_energy": 1.65, "fog_density": 0.001, "saturation": 1.14, "shadow_tint": Color("#3a5f8a"), "tint_strength": 0.16, "contrast": 1.04, "vignette": 0.16},
		"dawn": {"sky": Color("#a9c4e4"), "fog": Color("#e4ccc4"), "ambient": Color("#c4d0e8"), "ambient_energy": 0.6, "sun": Color("#ffdcbc"), "sun_energy": 1.3},
		"dusk": {"sky": Color("#f4b27a"), "fog": Color("#eebc94"), "ambient": Color("#eec894"), "ambient_energy": 0.84, "sun": Color("#ffcc78"), "sun_energy": 2.2, "shadow_tint": Color("#5c4478"), "glow": 0.18},
		"night": {"sky": Color("#1a2a50"), "fog": Color("#26385e"), "ambient": Color("#7496c8"), "ambient_energy": 0.48, "sun_energy": 0.44, "saturation": 1.1, "glow": 0.32},
	},
	# The island past the upkeep line, between the districts.
	"wilds": {
		"day": {"sky": Color("#93cdea"), "fog": Color("#cfe8dc"), "ambient": Color("#d6e6dc"), "ambient_energy": 1.0, "sun": Color("#fff0c0"), "sun_energy": 2.5, "saturation": 1.15, "shadow_tint": Color("#35587a")},
		"dusk": {"fog": Color("#f0ba86"), "ambient": Color("#f4cc8c"), "ambient_energy": 1.85, "sun_energy": 4.2},
		"night": {"ambient": Color("#86a4dc"), "ambient_energy": 1.1, "sun_energy": 0.85},
	},
	"harbor": {
		"day": {"sky": Color("#7fcbe6"), "fog": Color("#bfe4e8"), "ambient": Color("#cfe4e4"), "ambient_energy": 1.15, "sun": Color("#fff1cc"), "sun_energy": 2.6, "fog_density": 0.0018, "shadow_tint": Color("#1f6a80"), "saturation": 1.15},
		"dusk": {"sky": Color("#c9707a"), "fog": Color("#b07a92"), "ambient": Color("#a48cc0"), "ambient_energy": 0.95, "sun": Color("#ffa066"), "sun_energy": 1.6, "shadow_tint": Color("#4a3580"), "tint_strength": 0.26},
		"night": {"sky": Color("#14284a"), "fog": Color("#213e5e"), "ambient": Color("#7a9cc4"), "ambient_energy": 0.85},
	},
	"candy": {
		"day": {"sky": Color("#a9d8f2"), "fog": Color("#f6d6e4"), "ambient": Color("#e6d4e4"), "ambient_energy": 1.0, "sun": Color("#fff2e0"), "sun_energy": 1.9, "fog_density": 0.0016, "shadow_tint": Color("#7a4a8c"), "light_tint": Color("#fff8f6"), "saturation": 1.2},
		"dusk": {"sky": Color("#f9ae94"), "ambient": Color("#eab2a8"), "ambient_energy": 0.9},
		"night": {"sky": Color("#2c2352"), "fog": Color("#3e2b5e"), "ambient": Color("#a08cd0"), "ambient_energy": 0.85, "shadow_tint": Color("#3a2a6a")},
	},
	# Always night, always raining, whatever the clock says.
	"nightmarket": {
		"day": {"sky": Color("#0a0c17"), "fog": Color("#1b1a30"), "fog_density": 0.0042, "ambient": Color("#5a6288"), "ambient_energy": 1.22, "sun": Color("#7f9bd8"), "sun_energy": 0.68,
			"glow": 0.42, "saturation": 1.12, "shadow_tint": Color("#1a1c44"), "light_tint": Color("#fff2fa"), "tint_strength": 0.2, "contrast": 1.24, "vignette": 0.5},
		"dawn": {"sky": Color("#0f1220"), "sun": Color("#7f9bd8"), "sun_energy": 0.80, "ambient_energy": 1.28, "glow": 0.38, "fog": Color("#22213a")},
		"dusk": {"sky": Color("#0d0b18"), "sun": Color("#a07fc0"), "sun_energy": 0.68, "ambient_energy": 1.24, "glow": 0.42, "ambient": Color("#4f5480"), "fog": Color("#221a30")},
		"night": {"sky": Color("#070914"), "fog": Color("#17162a"), "ambient": Color("#505a84"), "ambient_energy": 1.16, "sun_energy": 0.59, "glow": 0.46},
	},
	"circus": {
		"day": {"sky": Color("#8ccbee"), "fog": Color("#f8e6c4"), "ambient": Color("#ece6d2"), "ambient_energy": 1.25, "sun": Color("#fff2d0"), "sun_energy": 3.0, "shadow_tint": Color("#5a4a78"), "tint_strength": 0.08, "saturation": 1.2, "contrast": 1.06},
		"night": {"sky": Color("#1e1a40"), "fog": Color("#33264e"), "ambient": Color("#9a8cbc"), "ambient_energy": 1.1, "sun_energy": 0.6},
	},
	"toy": {
		"day": {"sky": Color("#8ecdf0"), "fog": Color("#f2e2b4"), "ambient": Color("#e0dcc8"), "ambient_energy": 0.95, "sun": Color("#ffefc0"), "sun_energy": 2.1, "shadow_tint": Color("#4a5a80"), "saturation": 1.2},
		"night": {"sky": Color("#241f44"), "fog": Color("#4a3a5a"), "ambient": Color("#a898c0"), "ambient_energy": 0.85},
	},
	"garden": {
		"day": {"sky": Color("#9adcc8"), "fog": Color("#d4f0c8"), "ambient": Color("#e4f0cc"), "ambient_energy": 1.45, "sun": Color("#fffbd8"), "sun_energy": 3.2, "fog_density": 0.0008, "shadow_tint": Color("#1c7060"), "saturation": 1.18, "glow": 0.14},
		"night": {"sky": Color("#0a2a2c"), "fog": Color("#14463e"), "ambient": Color("#56a890"), "ambient_energy": 0.8, "sun_energy": 0.45, "glow": 0.42},
	},
	"hotel": {
		"day": {"sky": Color("#5b6963"), "fog": Color("#68766e"), "ambient": Color("#93a79a"), "ambient_energy": 0.83, "sun": Color("#dcebdd"), "sun_energy": 1.38, "shadow_tint": Color("#1f3d33"), "light_tint": Color("#f2fff4"), "saturation": 0.84},
		"night": {"ambient": Color("#58786c"), "fog": Color("#13231e"), "sky": Color("#080f0d")},
	},
	# High up: the brightest sky of all.
	"sky": {
		"day": {"sky": Color("#9cd6f4"), "fog": Color("#dceaf0"), "ambient": Color("#cfe0ec"), "ambient_energy": 1.0, "sun": Color("#ffe8b8"), "sun_energy": 2.3, "fog_density": 0.0014, "shadow_tint": Color("#3c6a9c"), "tint_strength": 0.16, "saturation": 1.18, "vignette": 0.16},
		"dawn": {"sky": Color("#b4c8dc"), "fog": Color("#ead8cc"), "ambient": Color("#c8cfdc"), "ambient_energy": 0.9, "sun": Color("#ffcc98"), "sun_energy": 2.0},
		"dusk": {"sky": Color("#f4a868"), "fog": Color("#f0b47e"), "ambient": Color("#dab8a0"), "ambient_energy": 0.92, "sun": Color("#ffa050"), "sun_energy": 2.75},
		"night": {"sky": Color("#1a2c50"), "fog": Color("#2c4468"), "ambient": Color("#88a4cc"), "ambient_energy": 0.98, "sun": Color("#b4ccf0"), "sun_energy": 1.1, "glow": 0.34},
	},
	"cinema": {
		"day": {"sky": Color("#8cccf2"), "fog": Color("#cfe0ea"), "ambient": Color("#cdd6e6"), "ambient_energy": 1.1, "sun": Color("#ffe9c0"), "sun_energy": 2.3, "shadow_tint": Color("#3a55a0"), "contrast": 1.06},
		"dawn": {"ambient_energy": 0.9},
		"dusk": {"ambient": Color("#dcb49c"), "ambient_energy": 0.98},
		"night": {"sky": Color("#141f48"), "fog": Color("#22305e"), "ambient": Color("#7f98d0"), "ambient_energy": 1.05, "sun_energy": 0.6},
	},
	"theatre": {
		"day": {"sky": Color("#2a2023"), "fog": Color("#37272a"), "fog_density": 0.005, "ambient": Color("#8a7276"), "ambient_energy": 0.8, "sun": Color("#e8cfc6"), "sun_energy": 1.35, "shadow_tint": Color("#3a0f16"), "light_tint": Color("#fff0ea"), "saturation": 0.93, "contrast": 1.24, "vignette": 0.55, "glow": 0.24},
		"dawn": {"ambient": Color("#8d767c"), "ambient_energy": 1.06, "sun_energy": 1.2},
		"dusk": {"ambient_energy": 0.95},
		"night": {"sky": Color("#090405"), "fog": Color("#1c0b0e"), "ambient": Color("#86606a"), "ambient_energy": 1.08},
	},
}


## The whole air for one region at one hour. Region hours win over the shared
## hours, so a region that ignores the clock (the market) only lists its own.
static func air(region: String, phase: String) -> Dictionary:
	var row: Dictionary = REGIONS.get(region, {})
	var gloomy := region in GLOOMY
	var result := (GLOOM_DAY if gloomy else DAY).duplicate()
	result.merge(row.get("day", {}), true)
	var hour: Dictionary = (GLOOM_HOURS if gloomy else HOURS).get(phase, {}) if region != "nightmarket" else {}
	result.merge(hour, true)
	result.merge(row.get(phase, {}), true)
	return result
