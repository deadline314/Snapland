extends RefCounted
## What the onboarding coach can say (game/ui/coach.gd). One line per lesson, at
## most 16 characters, and only when the thing it teaches is possible right now.
##
## `caps` are input_prompts actions printed as key caps before the line.
## `hold` is how long the line stays if the player never does it.

const LONGEST := 16
const TABLE := {
	"move": {"caps": ["move"], "text": "走動", "hold": 14.0},
	"interact": {"caps": ["interact"], "text": "對話、使用眼前的東西", "hold": 10.0},
	"photo": {"caps": ["photo"], "text": "拍一張，存進名冊", "hold": 10.0},
	"map": {"caps": ["map"], "text": "打開地圖，查下一站", "hold": 10.0},
	"menu": {"caps": ["menu"], "text": "相簿、衣櫃、設定", "hold": 8.0},
	"fight": {"caps": ["attack"], "text": "打機台，相片補血", "hold": 10.0},
	"dodge": {"caps": ["dodge"], "text": "亮紅光時閃開", "hold": 10.0},
	"shutter": {"caps": ["shutter"], "text": "快門可以定住牠們", "hold": 10.0},
	"upgrade": {"caps": ["interact"], "text": "用零件換改裝", "hold": 10.0},
	"film": {"caps": [], "text": "底片少，留給大的", "hold": 8.0},
	"gate": {"caps": [], "text": "相片夠了，門才會開", "hold": 8.0},
}


static func has(id: String) -> bool:
	return TABLE.has(id)


static func get_lesson(id: String) -> Dictionary:
	return TABLE.get(id, {})
