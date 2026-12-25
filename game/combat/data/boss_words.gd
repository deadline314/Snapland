extends RefCounted
## What a boss says after he has won: one line for each part of his fight, the
## first one for a fight that ended early. Said the way he would say it, and
## never to hurt.

const LOST := {
	"ringmaster": [
		"你才剛上台，後面還有很多節目，等一下再來一次吧。",
		"觀眾已經開始看你了，你下次一定會撐得更久。",
		"剛剛差一點就是你贏了，我嚇出一身汗。"],
	"presser": [
		"我今天還有很多隻熊要做，你先休息一下再來。",
		"你把我的外殼打凹了，我等一下還要上班。",
		"我都快要站不住了，你怎麼先躺下來了？"],
	"director": [
		"這一段先不算，我們從頭再拍一次。",
		"你剛剛那一段演得很好，下次再撐久一點。",
		"就差最後一個鏡頭了，你喝個水，我們再拍一次。"],
	"registrar": [
		"很抱歉，我還沒有找到您的資料，歡迎您再來一次。",
		"您剛剛打得很用力，我這邊有感覺到，謝謝您。",
		"我有一半的資料都亂掉了，請您先休息一下。",
		"我真的快要當機了，請您先不要再打了。"],
}


static func lost(boss: String, phase: int) -> String:
	var lines: Array = LOST.get(boss, [])
	return "" if lines.is_empty() else str(lines[clampi(phase, 0, lines.size() - 1)])
