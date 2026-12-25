extends "res://game/ui/title_name.gd"
## The title's pictures side by side, each on a sticker's white paper.
const NAME := "SNAPLAND"
const MARGIN := 9.0
const PAPER := Vector2(CELL.x + MARGIN * 2.0, CELL.y + MARGIN + 18.0)

func _ready() -> void:
	size = PAPER * Vector2(8, 1)
	set_process(false)

func _process(_delta: float) -> void:
	pass

func _draw() -> void:
	for index in 8:
		var at := Vector2(PAPER.x * index, 0)
		draw_rect(Rect2(at, PAPER), PHOTO_PAPER)
		_picture(index, at + Vector2.ONE * MARGIN, NAME[index], Transform2D.IDENTITY)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		# The cut edge of the paper, a little darker where it meets the board.
		draw_rect(Rect2(at, PAPER), Color("#cdbfaa"), false, 3.0)
