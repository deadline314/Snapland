extends "res://game/minigames/arcade/arcade_driver.gd"
## What the eight side jobs share: they pay film and parts, never stickers, so
## the score panel must not promise any.


func score_summary(practice: bool) -> Dictionary:
	var summary := super.score_summary(practice)
	summary.rule = "銅牌 %d 分、銀牌 %d 分、金牌 %d 分。第一次拿到獎牌會給底片，第一次拿到金牌會給零件。" % thresholds
	summary.qualification_text = "練習的時候不會給酬勞。" if practice else ""
	return summary
