extends RefCounted
## Compare painted standing heights, never canvas heights. The hero has 274
## solid rows in a 360-pixel canvas. A raised hand/hat is not a taller actor.
## The design ratios come from npc-motion-regions.json (2.35, 1.75 vs 2.40).
const HERO_CANVAS := 360.0
const HERO_STANDING := 274.0
const HERO_WORLD := 2.4
const CANVAS := Vector2i(320, 460)
const SOLE := 448
const STANDING := {"ticket": 386, "announcer": 294, "imp": 280}
const DESIGN_HEIGHT := {"ticket": 2.35, "announcer": 2.35, "imp": 1.75}


static func pixel_size(role: String) -> float:
	return (HERO_STANDING / HERO_CANVAS) * float(DESIGN_HEIGHT[role]) / float(STANDING[role])


## Scale the same projection for a two-dimensional photo or a stage.
static func stage_height(role: String, hero_canvas_height: float) -> float:
	return roundf(hero_canvas_height * pixel_size(role) * CANVAS.y / HERO_WORLD)
