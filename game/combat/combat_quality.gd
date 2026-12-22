extends RefCounted
## What each picture-quality level buys inside the arena. The arena is drawn at
## its own size, so the low level saves fill rate instead of removing the fight.

const PROFILES := {
	"high": {"scale": 1.0, "bits": 520, "bit_budget": 1.0, "mirrors": true, "soft": true, "glow": true, "msaa": Viewport.MSAA_2X},
	"balanced": {"scale": 0.85, "bits": 380, "bit_budget": 0.75, "mirrors": true, "soft": true, "glow": false, "msaa": Viewport.MSAA_DISABLED},
	"low": {"scale": 0.62, "bits": 240, "bit_budget": 0.5, "mirrors": false, "soft": false, "glow": false, "msaa": Viewport.MSAA_DISABLED},
}


static func profile(level: String) -> Dictionary:
	return PROFILES.get(level, PROFILES.high)
