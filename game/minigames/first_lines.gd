extends RefCounted
## What somebody new is told in the first twelve games, one short line at a time:
## what to press first, then the two things that decide the round. The full lesson
## stays under 玩法與選項 and in the pause menu.

## mode: up to three lines, each [keys and mouse, gamepad].
const LINES := {
	"kite_rings": [["按 ↑ 或 ↓，風箏就會往上或往下飛。", "左搖桿往上或往下推，風箏就會跟著動。"], ["對準風環，按空白鍵往前衝。", "對準風環，按 A 往前衝。"], ["線太緊的時候，按 Shift 收線。", "線太緊的時候，按 X 收線。"]],
	"fountain_timing": [["水柱升到最高的時候，按空白鍵跳。", "水柱升到最高的時候，按 A 跳。"], ["先數三拍，第四拍再跳。", "先數三拍，第四拍再跳。"], ["有一次第三拍沒有聲音，你還是要照樣數。", "有一次第三拍沒有聲音，你還是要照樣數。"]],
	"crowd_traffic": [["按 Q 放左右走的人，按 E 放上下走的人。", "按 ← 放左右走的人，按 → 放上下走的人。"], ["卡片變紅的那一隊快要走掉了，先放他們。", "卡片變紅的那一隊快要走掉了，先放他們。"], ["路口沒有人的時候才會換邊。", "路口沒有人的時候才會換邊。"]],
	"hat_catching": [["按 ← 或 →，跑到帽子會掉下來的地方。", "用左搖桿跑到帽子會掉下來的地方。"], ["帽子到手邊的時候，按空白鍵伸手。", "帽子到手邊的時候，按 A 伸手。"], ["船上的旗子往哪邊飄，帽子就往哪邊飛。", "船上的旗子往哪邊飄，帽子就往哪邊飛。"]],
	"ribbon_rhythm": [["圓圈縮到跟圖示一樣大，就按那個鍵。", "圓圈縮到跟圖示一樣大，就按那個鍵。"], ["要按住的那一拍，等彩帶走完再放開。", "要按住的那一拍，等彩帶走完再放開。"], ["漏掉也沒關係，接著按下一拍就好。", "漏掉也沒關係，接著按下一拍就好。"]],
	"flower_pipes": [["按方向鍵選水管，按空白鍵就會轉。", "用左搖桿選水管，按 A 就會轉。"], ["把水一路接到花床。", "把水一路接到花床。"], ["轉的次數越少，分數就越高。", "轉的次數越少，分數就越高。"]],
	"sign_balance": [["按住 ← 或 → 移動秤錘。", "用左搖桿移動秤錘。"], ["看風旗，把秤錘推去頂住風。", "看風旗，把秤錘推去頂住風。"], ["停在中間有顏色的地方就算過。", "停在中間有顏色的地方就算過。"]],
	"shadow_alignment": [["按方向鍵移動燈，影子就會跟著動。", "用左搖桿移動燈，影子就會跟著動。"], ["燈離紙偶越近，影子就會越大。", "燈離紙偶越近，影子就會越大。"], ["跟牆上的形狀對好之後，按空白鍵拍下來。", "跟牆上的形狀對好之後，按 A 拍下來。"]],
	"bubble_photo": [["按方向鍵移動相框，把人框在裡面。", "用左搖桿移動相框，把人框在裡面。"], ["按住 E 吹泡泡，大到包住全身再放開。", "按住 X 吹泡泡，大到包住全身再放開。"], ["人站好的時候，按空白鍵拍照。", "人站好的時候，按 A 拍照。"]],
	"bench_swap": [["按 1 到 6 選兩個位子，他們就會交換。", "用左搖桿移動，按 A 選兩個位子來交換。"], ["條件全部亮起來，這一桌就過關。", "條件全部亮起來，這一桌就過關。"], ["換的次數有限，先想好再換。", "換的次數有限，先想好再換。"]],
	"melody_memory": [["先聽一次，現在還不用按。", "先聽一次，現在還不用按。"], ["換你的時候，按 1 到 4 照順序敲。", "換你的時候，按 ←、↑、↓、→ 照順序敲。"], ["敲錯會再播一次，不用急。", "敲錯會再播一次，不用急。"]],
}
## These two begin with a count or a tune of their own; the rest wait for the first press.
const NO_WAIT := ["ribbon_rhythm", "melody_memory"]
const WAIT_NOTE := "動了才會開始計時。"
const SECONDS := 5.0
## Where the note stands in each game (its middle and its top edge), clear of what moves.
const TOP := Vector2(640, 102)
const SPOTS := {
	"kite_rings": TOP, "fountain_timing": TOP, "crowd_traffic": TOP, "hat_catching": TOP,
	"ribbon_rhythm": TOP, "flower_pipes": Vector2(156, 258), "shadow_alignment": TOP,
	"bubble_photo": TOP, "bench_swap": TOP, "melody_memory": TOP,
}
## With enlarged words a note can grow over what has to be read all the time. There it
## stands here instead, wide enough for one line: [middle and top edge, width].
const ENLARGED := {"bench_swap": [Vector2(640, 250), 980.0]}
