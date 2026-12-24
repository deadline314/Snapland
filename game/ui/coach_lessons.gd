extends RefCounted
## What the onboarding coach can say (game/ui/coach.gd). One line per lesson, at
## most 16 characters, and only when the thing it teaches is possible right now.
##
## `caps` are input_prompts actions printed as key caps before the line.
## `hold` is how long the line stays if the player never does it.

const LONGEST := 16
const TABLE := {
	"move": {"caps": ["move"], "text": "走動", "hold": 14.0},
	"skip": {"caps": ["menu"], "text": "玩過的話，可以跳過引導", "hold": 7.0},
	"interact": {"caps": ["interact"], "text": "跟人說話，或用眼前的東西", "hold": 10.0},
	"photo": {"caps": ["photo"], "text": "拍一張照片，會收進拍貼本", "hold": 10.0},
	"camera": {"caps": ["photo"], "text": "舉起相機，哪裡都能拍", "hold": 10.0},
	"map": {"caps": ["map"], "text": "打開地圖，看下一站在哪", "hold": 10.0},
	"menu": {"caps": ["menu"], "text": "拍貼本、衣櫃、設定", "hold": 8.0},
	"fight": {"caps": ["attack"], "text": "打機台，拿到照片會補血", "hold": 10.0},
	"dodge": {"caps": ["dodge"], "text": "亮紅光的時候要閃開", "hold": 10.0},
	"shutter": {"caps": ["shutter"], "text": "按快門可以把牠們定住", "hold": 10.0},
	"upgrade": {"caps": ["interact"], "text": "可以用零件換改裝", "hold": 10.0},
	"film": {"caps": [], "text": "底片很少，要留給大隻的", "hold": 8.0},
	"gate": {"caps": [], "text": "照片拍夠了，門才會開", "hold": 8.0},
}


static func has(id: String) -> bool:
	return TABLE.has(id)


static func get_lesson(id: String) -> Dictionary:
	return TABLE.get(id, {})
