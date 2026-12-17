extends RefCounted

## One record drives the park door, album, game session and results. The two
## keepsakes are pairs of title and caption, first the curtain call then the gag.
## Each district's other-space finale: an arcade encounter outside the catalogue
## (design/01-park/other-space.md). `music` borrows a district game's track.
const SHOWS := {
	"welcome": {"id": "rift-welcome", "mode": "reflection_premiere", "arcade": true, "name": "倒影首映照", "zone": "welcome",
		"keepsakes": ["倒影大道 · 後台劇照", "倒影首映照謝幕時留下的劇照。", "倒影大道 · 倒倒的自拍", "倒影首映照時間用完時，倒倒拿你的相機拍的。"],
		"goal": "拍下倒倒的六次亮相", "instructions": "← → 移動取景框，空白鍵快門", "devil_hint": "", "devil": "", "ordinary": "",
		"place": "倒影大道", "music": "game-012", "assist": "輔助進入（預告更長、亮相更久）",
		"intro": "門後是倒影大道，倒倒正在排練首映節目。\n倒影會比本體早一步亮相：跟著倒影找位置，拍下六次亮相。",
		"won": "謝幕成功！", "lost": "帷幕提早落下了", "kept": "後台劇照收進相簿的小惡魔頁了。", "again": "劇團又收下了一組劇照。",
		"fail_kept": "倒倒用你的相機自拍了一張，也收進相簿了。", "retry": "跟著倒影找位置，再演一次吧。"},
	"harbor": {"id": "rift-harbor", "mode": "tide_chase", "arcade": true, "name": "燈塔追潮", "zone": "harbor",
		"keepsakes": ["逆潮港 · 燈塔重亮", "燈塔追潮拿回燈塔燈時留下的照片。", "逆潮港 · 錨錨的明信片", "燈塔追潮時間用完時，錨錨寄來的明信片。"],
		"goal": "勾住錨錨三次，拿回燈塔燈", "instructions": "↑ ↓ 換水道，空白鍵拋繩", "devil_hint": "", "devil": "", "ordinary": "",
		"place": "逆潮港", "music": "game-020", "assist": "輔助進入（逆流拉得慢、木桶漂得慢）",
		"intro": "門後是逆潮港，潮水倒著流，錨錨提著偷來的燈塔燈逃跑。\n換到順流的水道追上牠，追近時拋繩勾住牠。",
		"won": "燈塔燈拿回來了！", "lost": "錨錨開船跑了", "kept": "燈塔重新亮起的照片收進相簿的小惡魔頁了。", "again": "港口又亮了一次。",
		"fail_kept": "錨錨寄來一張你濕透的明信片，也收進相簿了。", "retry": "看清浪花往哪流，挑順流的水道再追一次吧。"},
	"candy": {"id": "rift-candy", "mode": "jelly_shell", "arcade": true, "name": "果凍真身", "zone": "candy",
		"keepsakes": ["反重力糖廠 · 果凍蛋糕", "果凍真身舀滿三個模子時留下的照片。", "反重力糖廠 · 果凍主角", "果凍真身時間用完時，你被做成果凍的照片。"],
		"goal": "從分身裡舀出真的啵啵三次", "instructions": "← → 選果凍，空白鍵舀起", "devil_hint": "", "devil": "", "ordinary": "",
		"place": "反重力糖廠", "music": "game-028", "assist": "輔助進入（真身慢得更明顯、換位更慢）",
		"intro": "門後是反重力糖廠，糖往天花板落。果凍主廚啵啵分裂成好幾個分身換來換去。\\n分身一起抖，只有真身慢半拍：盯住牠，把牠舀進模子裡。",
		"won": "果凍蛋糕完成！", "lost": "被果凍包住了", "kept": "啵啵的果凍蛋糕照收進相簿的小惡魔頁了。", "again": "又做好一個果凍蛋糕。",
		"fail_kept": "你被做成果凍了，這張照片也收進相簿。", "retry": "看誰晃得慢半拍，再舀一次吧。"},
	"nightmarket": {"id": "rift-nightmarket", "mode": "lantern_sneak", "arcade": true, "name": "燈籠捉迷藏", "zone": "nightmarket",
		"keepsakes": ["午夜移動市 · 點亮整條街", "燈籠捉迷藏拍滿三次時留下的照片。", "午夜移動市 · 燈籠主角", "燈籠捉迷藏時間用完時，你被掛成燈籠的照片。"],
		"goal": "躲過燈燈的燈光，從背後拍牠三次", "instructions": "方向鍵移動，空白鍵拍肩", "devil_hint": "", "devil": "", "ordinary": "",
		"place": "午夜移動市", "music": "game-039", "assist": "輔助進入（燈光掃得慢、照到也送得不遠）",
		"intro": "門後是午夜移動市，攤車照著時刻表滑來滑去，燈燈提著燈籠巡夜。\n躲在攤車後面別被燈光照到，繞到牠背後拍拍牠的肩。",
		"won": "燈燈點亮了整條街！", "lost": "被燈籠照個正著", "kept": "整條街亮起來的照片收進相簿的小惡魔頁了。", "again": "夜市又亮了一次。",
		"fail_kept": "你被掛成一盞燈籠了，這張照片也收進相簿。", "retry": "等燈光掃過去再走，躲在攤車的影子裡。"},
	"circus": {"id": "rift-circus", "mode": "mirror_echo", "arcade": true, "name": "鏡中回拍", "zone": "circus",
		"keepsakes": ["鏡背舞台 · 雙人謝幕", "鏡中回拍打下六片鏡片時留下的照片。", "鏡背舞台 · 鏡中主角", "鏡中回拍時間用完時，你被關進鏡子裡的照片。"],
		"goal": "照拍子擺回雙雙的姿勢，打下六片鏡片", "instructions": "方向鍵擺姿勢：左、右、上、蹲", "devil_hint": "", "devil": "", "ordinary": "",
		"place": "鏡背舞台", "music": "game-060", "assist": "輔助進入（鼓聲放慢、拍點寬一點）",
		"intro": "門後是大鏡子的背面，一座只為兩個人亮燈的小舞台。鏡中雜技員雙雙站在鼓台上等你。\n牠在前三拍擺姿勢，你在下一小節的同三拍擺回去。",
		"won": "鏡子碎了，雙雙認輸！", "lost": "被關進鏡子裡了", "kept": "兩人一起謝幕的照片收進相簿的小惡魔頁了。", "again": "又把鏡子打碎了一次。",
		"fail_kept": "你被關進鏡子裡了，這張照片也收進相簿。", "retry": "先看完牠的三拍，換你時跟著鼓聲擺。"},
	"toy": {"id": "rift-toy", "zone": "toy", "arcade": true, "devil_hint": "", "devil": "", "ordinary": "",
		"mode":"windup_freeze", "name":"噠噠停一下", "place":"失拍發條城", "music":"game-062",
		"goal":"趁巨兵定住，走過十二顆星", "instructions":"空白或 A 拍，按住 → 或 ↑ 走",
		"assist":"輔助進入（放慢拍子，沒有假動作）",
		"intro":"噠噠要和你玩木頭人。看鐘面亮出「拍」，用快門定住牠！\n定住才按住方向鍵往前走，看到「停」就放手。",
		"won":"噠噠讓出領隊的位置了！", "lost":"你變成遊行隊伍的禮物了",
		"kept":"巨兵敬禮照收進相簿。", "again":"又趕上一場遊行。", "fail_kept":"禮物車上的你也收進相簿了。", "retry":"抬腳拍，定住走，聽到咔嗒放手。",
		"keepsakes":["失拍發條城 · 敬禮！", "走過十二顆星，和噠噠一起謝幕。", "失拍發條城 · 禮物列車", "沒趕上遊行，被噠噠裝進禮物車。"]},
	"garden": {"id": "rift-garden", "zone": "garden", "arcade": true, "devil_hint": "", "devil": "", "ordinary": "",
		"mode":"moth_watch", "name":"等一朵月光", "place":"夜芽溫室", "music":"game-073",
		"goal":"等蛾蛾停好，拍滿六張月光", "instructions":"左右移燈，空白或 A 短按開花、長按拍照",
		"assist":"輔助進入（停更久，直飛不換花）",
		"intro":"怕閃光的蛾后想看自己的翅膀。把燈移到月牙下，按一下讓花開。\n鬆手等她飛來。等「按住」出現，長按快門直到月環接滿！",
		"won":"蛾蛾認出翅膀上的月亮了！", "lost":"花粉讓女王打了個大噴嚏",
		"kept":"滿月合照收進相簿。", "again":"再拍一晚的月光。", "fail_kept":"一身花粉的照片也收進相簿了。", "retry":"先鬆手，跟著月牙走。看到「按住」再拍。",
		"keepsakes":["夜芽溫室 · 翅上的月光", "六次曝光，翅膀上有一輪滿月。", "夜芽溫室 · 哈啾", "女王一打噴嚏，你就變成了蜜粉球。"]},
	"hotel": {"id": "rift-hotel", "zone": "hotel", "arcade": true, "devil_hint": "", "devil": "", "ordinary": "",
		"mode":"dream_finder", "name":"夢遊勿擾", "place":"夢裡旅館", "music":"game-090",
		"goal":"隔著取景器找回六個好夢", "instructions":"按住空白或 A 觀察，左右選窗，鬆開定格再按拍",
		"assist":"輔助進入（不換窗，定格更久）",
		"intro":"夢夢只在取景器裡現身。按住快門，左右找抱著星枕的房客。\n等她停好，鬆手定格。在燈熄掉前再按一次，偷偷把好夢拍下來。",
		"won":"房客們都睡熟了！", "lost":"今晚換你當房客",
		"kept":"把夢夢的笑臉收進相簿。", "again":"又是個好眠的晚上。", "fail_kept":"一覺到天亮的照片也收進相簿。", "retry":"按住找星枕，鬆開後再按一下。",
		"keepsakes":["夢裡旅館 · 晚安", "六個好夢，沒吵醒一位房客。", "夢裡旅館 · 再睡五分鐘", "枕頭飛來，旅館替你蓋好了被子。"]},
	"sky": {"id": "rift-sky", "zone": "sky", "arcade": true, "devil_hint": "", "devil": "", "ordinary": "",
		"mode":"cloud_momentum", "name":"鯨魚肚子裡的星星", "place":"上下顛倒天", "music":"game-107",
		"goal":"乘上雲船，仰拍鯨鯨的六顆星", "instructions":"左右搭風，看到星框按空白或 A",
		"assist":"輔助進入（滑翔更久、星框更大）",
		"intro":"雲船在風柱裡就會升高。等兩面小旗張開，滑到星星下方。\n船會繼續往上飛！看見「拍」就按快門，掉下來能再飛。",
		"won":"鯨鯨帶你翻過了雲海！", "lost":"小雲船也想學鯨魚噴水",
		"kept":"雲鯨和你的合照收進了相簿。", "again":"星星又亮了一次！", "fail_kept":"雲鬍子攝影師也有一張照片。", "retry":"搭風升起，等旗子打開再橫移。",
		"keepsakes":["上下顛倒天 · 追星", "六顆星星照亮整片雲海。", "上下顛倒天 · 雲鬍子", "小雲船學會了噴水，攝影師多了一把白鬍子。"]},
}


static func point_id(zone: String) -> String:
	return "rift" if zone == "welcome" else zone + ":rift"


static func photo_id(zone: String, selfie := false) -> String:
	return "photo-%s-backstage%s" % [zone, "-selfie" if selfie else ""]
