extends RefCounted
## Light, haze and colour grade for every region and hour, as one table.
## Each region has a base hour ("day") and only the changes for the others, so
## a region's identity is one row (see design/07-cold-park/art-bible.md).
## Keys match ParkWorld.AIR_KEYS; missing ones fall back to DAY, then to the
## region's own "day".

const DAY := {
	"sky": Color("#6d7c86"), "fog": Color("#76858c"), "fog_density": 0.0028, "ambient": Color("#8fa3ad"), "ambient_energy": 0.79,
	"sun": Color("#dfe6e6"), "sun_energy": 1.35, "glow": 0.10, "saturation": 0.95,
	"shadow_tint": Color("#24404a"), "light_tint": Color("#fbfaf2"), "tint_strength": 0.27, "contrast": 1.14, "vignette": 0.42,
}
const HOURS := {
	"dawn": {"sky": Color("#4d5b69"), "fog": Color("#5f6a74"), "ambient_energy": 0.65, "sun": Color("#e8b48c"), "sun_energy": 0.95, "glow": 0.14},
	"noon": {},
	"dusk": {"sky": Color("#54454a"), "fog": Color("#6a5450"), "ambient": Color("#7d7c8c"), "ambient_energy": 0.61, "sun": Color("#ff9a5e"), "sun_energy": 1.05, "glow": 0.18},
	"night": {"sky": Color("#0b1119"), "fog": Color("#16222c"), "ambient": Color("#4d6a80"), "ambient_energy": 0.56, "sun": Color("#8fb4d8"), "sun_energy": 0.34, "glow": 0.30, "contrast": 1.2, "vignette": 0.5},
}
const REGIONS := {
	# The showroom: the one place still lit for the cameras. Too clean on purpose.
	"welcome": {
		"day": {"sky": Color("#9cc9dc"), "fog": Color("#b9cdd0"), "fog_density": 0.0012, "ambient": Color("#cfd6d2"), "ambient_energy": 0.56, "sun": Color("#fff0cc"), "sun_energy": 1.5,
			"saturation": 1.06, "shadow_tint": Color("#2c4a5c"), "tint_strength": 0.26, "contrast": 1.08, "vignette": 0.26, "glow": 0.08},
		"dawn": {"sky": Color("#8fa6bd"), "fog": Color("#a9b0b8"), "ambient_energy": 0.44, "sun": Color("#ffc796"), "sun_energy": 1.1},
		"dusk": {"sky": Color("#a86f63"), "fog": Color("#a87d70"), "ambient": Color("#8d7dba"), "ambient_energy": 0.47, "shadow_tint": Color("#3b2f68"), "sun": Color("#ff9d62"), "sun_energy": 1.2, "glow": 0.18},
		"night": {"sky": Color("#121c2c"), "fog": Color("#1d2c3c"), "ambient": Color("#6483a3"), "ambient_energy": 0.38, "sun_energy": 0.36, "saturation": 1.0, "glow": 0.3},
	},
	# The island past the upkeep line, between the districts.
	"wilds": {
		"day": {"sky": Color("#65757d"), "fog": Color("#6d7b80"), "fog_density": 0.0034, "ambient": Color("#9fb0b6"), "ambient_energy": 0.86, "sun": Color("#efe6cf"), "sun_energy": 2.05, "saturation": 0.92, "shadow_tint": Color("#223c46")},
		"dusk": {"ambient": Color("#8678ac"), "ambient_energy": 1.16, "shadow_tint": Color("#33295a"), "sun_energy": 1.75, "fog": Color("#4a4148")},
		"night": {"sky": Color("#0a1018"), "fog": Color("#18242e"), "ambient": Color("#6d8ca6"), "ambient_energy": 0.98, "sun_energy": 0.72, "glow": 0.4, "vignette": 0.44},
	},
	"harbor": {
		"day": {"sky": Color("#59686c"), "fog": Color("#61706f"), "fog_density": 0.0048, "ambient": Color("#869a98"), "sun_energy": 1.46, "shadow_tint": Color("#1c3a3a"), "saturation": 0.90},
		# The sun goes down over open water here: violet shadows, still a cold place.
		"dusk": {"sky": Color("#7a4a58"), "fog": Color("#5a4459"), "ambient": Color("#8a7a9e"), "ambient_energy": 0.80, "shadow_tint": Color("#38295a"), "tint_strength": 0.34, "sun": Color("#ff9a66"), "sun_energy": 1.2},
		"night": {"sky": Color("#0c1417"), "fog": Color("#182628"), "ambient": Color("#58747c"), "ambient_energy": 0.70},
	},
	"candy": {
		"day": {"sky": Color("#686a70"), "fog": Color("#7f7a80"), "fog_density": 0.0045, "ambient": Color("#9a9ba3"), "sun_energy": 1.60, "shadow_tint": Color("#2e3340"), "light_tint": Color("#fbf7f2"), "saturation": 1.00},
		"night": {"fog": Color("#271c2a"), "ambient": Color("#5f6478"), "shadow_tint": Color("#231d30")},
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
		"day": {"sky": Color("#5a5557"), "fog": Color("#645b59"), "fog_density": 0.0036, "ambient": Color("#a49b9e"), "ambient_energy": 1.3, "sun": Color("#f2ebdf"), "sun_energy": 2.9, "shadow_tint": Color("#2b1c22"), "saturation": 0.93, "contrast": 1.22, "vignette": 0.46},
		"night": {"sky": Color("#0a080a"), "fog": Color("#17100f"), "ambient": Color("#746d78"), "ambient_energy": 0.98, "sun": Color("#b7c4d6"), "sun_energy": 0.5, "vignette": 0.44},
	},
	"toy": {
		"day": {"sky": Color("#6e6d66"), "fog": Color("#7b786c"), "fog_density": 0.0044, "ambient": Color("#97958a"), "sun": Color("#ece3c8"), "sun_energy": 1.75, "shadow_tint": Color("#2f3430"), "saturation": 0.90},
		"night": {"fog": Color("#2a1d12"), "sky": Color("#120d0a"), "ambient": Color("#8b7869")},
	},
	"garden": {
		"day": {"sky": Color("#2c4038"), "fog": Color("#3c5348"), "fog_density": 0.005, "ambient": Color("#789a88"), "ambient_energy": 0.76, "sun": Color("#cfe0c4"), "sun_energy": 1.38, "shadow_tint": Color("#0f3a30"), "saturation": 1.07, "glow": 0.2},
		"night": {"sky": Color("#04100d"), "fog": Color("#0c2a24"), "ambient": Color("#3f7d6c"), "glow": 0.42, "sun_energy": 0.38},
	},
	"hotel": {
		"day": {"sky": Color("#5b6963"), "fog": Color("#68766e"), "ambient": Color("#93a79a"), "ambient_energy": 0.83, "sun": Color("#dcebdd"), "sun_energy": 1.38, "shadow_tint": Color("#1f3d33"), "light_tint": Color("#f2fff4"), "saturation": 0.84},
		"night": {"ambient": Color("#58786c"), "fog": Color("#13231e"), "sky": Color("#080f0d")},
	},
	# Above the smog: the second bright place, and the only real sunlight.
	"sky": {
		"day": {"sky": Color("#b9c6cb"), "fog": Color("#c9cfcd"), "fog_density": 0.0024, "ambient": Color("#b7c4cc"), "ambient_energy": 0.95, "sun": Color("#ffe2b0"), "sun_energy": 2.20, "shadow_tint": Color("#33526a"), "tint_strength": 0.3, "saturation": 1.10, "contrast": 1.1, "vignette": 0.3},
		"dawn": {"sky": Color("#8d9aa8"), "fog": Color("#a3a7aa"), "fog_density": 0.0024, "ambient": Color("#a9b6c4"), "ambient_energy": 0.84, "sun": Color("#ffc48c"), "sun_energy": 1.95, "saturation": 1.08},
		"dusk": {"sky": Color("#d08450"), "fog": Color("#d8935f"), "sun": Color("#ff9a48"), "sun_energy": 2.75, "ambient": Color("#9c98ae"), "ambient_energy": 0.86},
		# Clear above the smog, so the moon gets through as well.
		"night": {"sky": Color("#131d2a"), "fog": Color("#223142"), "ambient": Color("#7b93ae"), "ambient_energy": 0.92, "sun": Color("#a8c6ea"), "sun_energy": 1.05, "glow": 0.34, "contrast": 1.14, "vignette": 0.4},
	},
	"cinema": {
		"day": {"sky": Color("#45505f"), "fog": Color("#525b66"), "ambient": Color("#94a0b4"), "ambient_energy": 0.98, "sun": Color("#ffe3b8"), "sun_energy": 2.0, "shadow_tint": Color("#1a2a4a"), "saturation": 0.97, "contrast": 1.2},
		"dawn": {"ambient_energy": 0.84},
		"dusk": {"ambient": Color("#84839a"), "ambient_energy": 0.82},
		"night": {"sky": Color("#070a12"), "fog": Color("#111827"), "ambient": Color("#6a7ca4"), "ambient_energy": 1.0, "sun": Color("#a9bfe6"), "sun_energy": 0.5, "vignette": 0.44},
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
	var result := DAY.duplicate()
	result.merge(row.get("day", {}), true)
	var hour: Dictionary = HOURS.get(phase, {}) if region != "nightmarket" else {}
	result.merge(hour, true)
	result.merge(row.get(phase, {}), true)
	return result
