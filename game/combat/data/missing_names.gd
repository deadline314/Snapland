extends RefCounted
## The 312 people missing from the register. Each piece of evidence gives one
## back, always in the same order, so two saves never disagree about who.

const TOTAL := 312
const FAMILY := ["陳", "林", "黃", "張", "李", "王", "吳", "劉", "蔡", "楊", "許", "鄭", "謝", "郭", "洪", "邱", "曾", "廖", "賴", "徐", "周", "葉", "蘇", "莊", "江", "呂"]
const GIVEN := ["阿滿", "志明", "淑芬", "建宏", "美玲", "國華", "麗雲", "文雄", "雅婷", "俊傑", "素貞", "金水", "怡君", "明德", "秀英", "正男", "佩珊", "天賜", "玉蘭", "振東", "惠如", "添丁", "靜宜", "火旺", "寶珠", "信宏"]
const POST := ["洗衣房", "剪票口", "鍋爐間", "摩天輪維修", "糖漿線", "布景組", "夜班清潔", "船工", "氣球攤", "燈光組", "客房部", "配電室", "吉祥物組", "廣播室", "溫室", "票務"]
const NOTE := ["欠 %d 元，制服還沒還", "欠 %d 元，濾芯過期了", "欠 %d 元，床位租給別人了", "欠 %d 元，薪水要扣到明年", "欠 %d 元，船票錢還沒付", "欠 %d 元，家人聯絡不到"]

## What somebody says to the player's face afterwards, by the same number as NOTE.
const SAID := [
	["謝謝你來找我。可是我的制服還沒有還，他們應該還會繼續扣我的錢。", "你有看到我的制服嗎？沒有還的話，他們會再跟我收一次錢。"],
	["外面的空氣好多了。我的濾芯早就過期了，在裡面一直咳嗽。", "我的濾芯過期很久了，可是新的好貴，我一直捨不得換。謝謝你來救我。"],
	["他們把我的床位租給別人了，我還不知道今天晚上要睡哪裡。", "謝謝你。我的床已經有別人在睡了，我先去問朋友可不可以借我住一個晚上。"],
	["我欠的錢還是要還，薪水會扣到明年。不過還是先謝謝你。", "我算過了，薪水要扣到明年才會扣完。等我領到錢，我再請你喝飲料。"],
	["謝謝你救我出來。可是我的船票錢還沒付，不知道他們肯不肯讓我上船。", "你知道現在一張船票多少錢嗎？我上次的還沒有付，不好意思去問。"],
	["你的手機可以借我打一通電話嗎？我家裡的人應該還不知道我在這裡。", "謝謝你。我想先打電話回家，可是我以前背的那個號碼打不通了。"],
]
const WOMEN := ["阿滿", "淑芬", "美玲", "麗雲", "雅婷", "素貞", "怡君", "秀英", "佩珊", "玉蘭", "惠如", "靜宜", "寶珠"]


## {"name", "post", "line", "said", "woman"} for the `index`-th person (0-based).
static func person(index: int) -> Dictionary:
	var at := posmod(index, TOTAL)
	# 26 x 26 pairs walked on a diagonal: 312 steps never repeat a pair.
	var family := at % FAMILY.size()
	var given := (at * 7 + int(at / float(FAMILY.size())) * 3) % GIVEN.size()
	var debt := 8000 + (at * 7919) % 412000
	var post: String = POST[(at * 5 + 3) % POST.size()]
	var note := (at * 11) % NOTE.size()
	return {"name": FAMILY[family] + GIVEN[given], "post": post, "line": "%s，%s" % [post, NOTE[note] % (debt - debt % 100)], "said": SAID[note][int(at / float(NOTE.size())) % SAID[note].size()], "woman": GIVEN[given] in WOMEN}
