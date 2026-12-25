extends RefCounted
## The hero's moves as data. All times are simulation ticks (60 per second),
## distances are metres, speeds metres per second.
##
## startup/active/recovery: the three classic phases of a strike.
## link: first tick a buffered follow-up may start; dodge: first tick a dodge may cancel it.
## chain: which move each button continues into.
## step: [first tick, last tick, top speed] of the forward lunge; soft lock-on
## shortens it so the blow lands at `ideal` metres instead of overshooting.
## reach/depth/height: the hit volume in front of the hero.
## stop: hitstop for both sides; push/lift: launch velocity; poise: balance damage.

const TICKS := 60

const MOVES := {
	"light1": {"pose": "light1", "startup": 5, "active": 3, "recovery": 12, "link": 9, "dodge": 8,
		"chain": {"light": "light2", "heavy": "breaker"}, "step": [1, 7, 7.5], "ideal": 1.05,
		"reach": [-0.3, 1.75], "depth": 0.85, "height": [0.0, 2.3],
		"damage": 7, "poise": 7, "stop": 3, "push": 1.6, "lift": 0.0, "stun": 20, "weight": "light"},
	"light2": {"pose": "light2", "startup": 5, "active": 3, "recovery": 13, "link": 9, "dodge": 8,
		"chain": {"light": "light3", "heavy": "launcher"}, "step": [1, 7, 7.5], "ideal": 1.05,
		"reach": [-0.3, 1.8], "depth": 0.85, "height": [0.0, 2.3],
		"damage": 8, "poise": 8, "stop": 3, "push": 1.8, "lift": 0.0, "stun": 22, "weight": "light"},
	"light3": {"pose": "light3", "startup": 7, "active": 4, "recovery": 18, "link": 17, "dodge": 13,
		"chain": {"heavy": "heavy"}, "step": [2, 10, 9.0], "ideal": 1.15,
		"reach": [-0.3, 2.1], "depth": 0.95, "height": [0.0, 2.3],
		"damage": 13, "poise": 15, "stop": 5, "push": 9.0, "lift": 2.4, "stun": 30, "weight": "heavy"},
	"heavy": {"pose": "heavy", "startup": 8, "active": 4, "recovery": 18, "link": 18, "dodge": 14,
		"chain": {"light": "light1"}, "step": [2, 10, 8.0], "ideal": 1.2,
		"reach": [-0.2, 2.2], "depth": 0.9, "height": [0.0, 2.4],
		"damage": 16, "poise": 24, "stop": 6, "push": 5.5, "lift": 0.0, "stun": 28, "weight": "heavy"},
	"breaker": {"pose": "heavy", "startup": 8, "active": 4, "recovery": 18, "link": 17, "dodge": 14,
		"chain": {"light": "light1"}, "step": [2, 10, 9.0], "ideal": 1.1,
		"reach": [-0.2, 2.1], "depth": 0.9, "height": [0.0, 2.3],
		"damage": 12, "poise": 38, "stop": 6, "push": 3.0, "lift": 0.0, "stun": 34, "weight": "heavy", "breaks": true},
	"launcher": {"pose": "launcher", "startup": 7, "active": 4, "recovery": 20, "link": 14, "dodge": 15,
		"chain": {"light": "chase", "heavy": "heavy"}, "step": [1, 8, 8.0], "ideal": 1.0,
		"reach": [-0.3, 1.8], "depth": 0.9, "height": [0.0, 3.0],
		"damage": 12, "poise": 14, "stop": 6, "push": 0.6, "lift": 10.2, "stun": 40, "weight": "heavy", "launches": true},
	"charge": {"pose": "heavy", "startup": 4, "active": 5, "recovery": 22, "link": 20, "dodge": 16,
		"chain": {"light": "light1"}, "step": [1, 9, 12.0], "ideal": 1.3,
		"reach": [-0.4, 3.0], "depth": 1.15, "height": [0.0, 2.6],
		"damage": 30, "poise": 52, "stop": 8, "push": 10.0, "lift": 4.2, "stun": 40, "weight": "finisher", "breaks": true},
	"dash_slash": {"pose": "dash_slash", "startup": 3, "active": 9, "recovery": 12, "link": 15, "dodge": 14,
		"chain": {"light": "light1", "heavy": "heavy"}, "step": [0, 11, 14.0], "ideal": -1.0,
		"reach": [-1.0, 1.4], "depth": 0.8, "height": [0.0, 2.2],
		"damage": 14, "poise": 14, "stop": 4, "push": 1.0, "lift": 0.0, "stun": 26, "weight": "heavy", "pierces": true},
	"air_light1": {"pose": "air_light", "startup": 4, "active": 3, "recovery": 9, "link": 8, "dodge": 8, "air": true,
		"chain": {"light": "air_light2", "heavy": "slam"}, "step": [0, 5, 5.0], "ideal": 0.9,
		"reach": [-0.4, 1.8], "depth": 0.95, "height": [-0.9, 2.2],
		"damage": 7, "poise": 5, "stop": 4, "push": 0.8, "lift": 4.6, "stun": 30, "weight": "light", "float": 3.0},
	"air_light2": {"pose": "air_light", "startup": 4, "active": 3, "recovery": 10, "link": 9, "dodge": 8, "air": true,
		"chain": {"light": "air_light3", "heavy": "slam"}, "step": [0, 5, 5.0], "ideal": 0.9,
		"reach": [-0.4, 1.8], "depth": 0.95, "height": [-0.9, 2.2],
		"damage": 8, "poise": 5, "stop": 4, "push": 0.8, "lift": 4.4, "stun": 30, "weight": "light", "float": 3.0},
	"air_light3": {"pose": "air_light", "startup": 5, "active": 3, "recovery": 12, "link": 11, "dodge": 9, "air": true,
		"chain": {"heavy": "slam"}, "step": [0, 6, 6.0], "ideal": 0.9,
		"reach": [-0.4, 1.9], "depth": 0.95, "height": [-0.9, 2.4],
		"damage": 10, "poise": 8, "stop": 5, "push": 2.4, "lift": 5.4, "stun": 34, "weight": "heavy", "float": 2.4},
	"slam": {"pose": "air_slam", "startup": 6, "active": 60, "recovery": 16, "link": 10, "dodge": 9, "air": true,
		"chain": {"light": "light1"}, "step": [0, 6, 4.0], "ideal": 0.6,
		"reach": [-1.7, 1.7], "depth": 1.5, "height": [-0.6, 1.9],
		"damage": 20, "poise": 30, "stop": 8, "push": 3.0, "lift": 5.0, "stun": 40, "weight": "finisher", "slams": true, "grounded_ok": true},
	"shutter": {"pose": "shutter", "startup": 4, "active": 2, "recovery": 13, "link": 12, "dodge": 9,
		"chain": {"light": "light1", "heavy": "heavy"}, "step": [0, 0, 0.0], "ideal": 0.0,
		"reach": [-0.4, 5.6], "depth": 1.7, "height": [0.0, 4.0],
		"damage": 3, "poise": 6, "stop": 2, "push": 7.5, "lift": 0.0, "stun": 26, "weight": "flash"},
	"wall_kick": {"pose": "air_light", "startup": 4, "active": 8, "recovery": 8, "link": 12, "dodge": 10, "air": true,
		"chain": {"light": "air_light1", "heavy": "slam"}, "step": [0, 12, 10.0], "ideal": -1.0,
		"reach": [-0.5, 1.6], "depth": 1.0, "height": [-1.2, 2.0],
		"damage": 15, "poise": 22, "stop": 5, "push": 3.0, "lift": 7.5, "stun": 36, "weight": "heavy", "pierces": true, "launches": true},
}

## What each verb teaches; the bench and the first fights read these.
const LESSONS := [
	["light", "輕攻擊，連按三下"], ["heavy", "重攻擊，按住蓄力"], ["dodge", "閃避，攻擊到一半也能用"], ["shutter", "紅光快要滅的時候按快門"],
]

## Button strings the pause card shows.
const COMBOS := [
	["輕 輕 輕", "第三下會把人打退"], ["輕 輕 重", "把人挑起來，再按輕追上去"], ["輕 重", "破防"], ["空中 輕 輕 重", "砸地"],
	["閃避中 輕", "衝刺斬"], ["按住 重", "蓄力"], ["失衡時 重", "拆成零件"], ["失衡時 快門", "拍照救人，拿底片"],
]


static func total(move: Dictionary) -> int:
	return int(move.startup) + int(move.active) + int(move.recovery)
