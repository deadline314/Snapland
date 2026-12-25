extends RefCounted
## The 312 people missing from the register. Each piece of evidence gives one
## back, always in the same order, so two saves never disagree about who.

const TOTAL := 312
const FAMILY := ["陳", "林", "黃", "張", "李", "王", "吳", "劉", "蔡", "楊", "許", "鄭", "謝", "郭", "洪", "邱", "曾", "廖", "賴", "徐", "周", "葉", "蘇", "莊", "江", "呂"]
const GIVEN := ["阿滿", "志明", "淑芬", "建宏", "美玲", "國華", "麗雲", "文雄", "雅婷", "俊傑", "素貞", "金水", "怡君", "明德", "秀英", "正男", "佩珊", "天賜", "玉蘭", "振東", "惠如", "添丁", "靜宜", "火旺", "寶珠", "信宏"]
const POST := ["洗衣房", "剪票口", "鍋爐間", "摩天輪維修", "糖漿線", "布景組", "夜班清潔", "船工", "氣球攤", "燈光組", "客房部", "配電室", "吉祥物組", "廣播室", "溫室", "票務"]
const NOTE := ["欠 %d 元，制服還沒還", "欠 %d 元，濾芯過期了", "欠 %d 元，床位租給別人了", "欠 %d 元，薪水要扣到明年", "欠 %d 元，船票錢還沒付", "欠 %d 元，家人聯絡不到"]


## {"name", "post", "line"} for the `index`-th person (0-based).
static func person(index: int) -> Dictionary:
	var at := posmod(index, TOTAL)
	# 26 x 26 pairs walked on a diagonal: 312 steps never repeat a pair.
	var family := at % FAMILY.size()
	var given := (at * 7 + int(at / float(FAMILY.size())) * 3) % GIVEN.size()
	var debt := 8000 + (at * 7919) % 412000
	var post: String = POST[(at * 5 + 3) % POST.size()]
	return {"name": FAMILY[family] + GIVEN[given], "post": post, "line": "%s，%s" % [post, NOTE[(at * 11) % NOTE.size()] % (debt - debt % 100)]}
