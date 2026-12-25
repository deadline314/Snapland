# 過場動畫

更新：2026-12-25 (MAIN-126、MAIN-127、ST-32、MAIN-148)。開場、十區的進場和結局的碼頭都是同一個播放器演出來的，用遊戲自己的場景、人物和燈光，沒有影片檔。

## 誰負責什麼

| 檔案 | 做什麼 |
|---|---|
| `game/data/cutscenes.json` | 每一段動畫的分鏡：鏡頭、秒數、燈、設施、人物、台詞、音效 |
| `game/story/cutscene_book.gd` | 讀分鏡、檢查寫錯的地方；欄位的說明也寫在這個檔案最上面 |
| `game/story/cutscene_lens.gd` | 算出鏡頭在每一刻的位置，只有算式 |
| `game/story/cutscene_player.gd` | 照分鏡播放，看完、跳過、被打斷都會收乾淨 |
| `game/story/cutscene_stage.gd` | 動過的東西都由它還原：時段、燈、設施、煙火、臨時演員、遠處的小字 |
| `game/ui/cutscene_view.gd` | 黑邊、字幕、員工證、顯影中的照片、跳過的提示 |
| `game/ui/film_print.gd` | 大張拍貼，進場結尾的那一張也是它 |
| `game/story/film_host.gd` | 決定什麼時候播：新存檔的開場、第一次進到一區、從地圖重看、大合照拍完看外面、兩個結局後面的片尾 |

## 新增一區

在 `cutscenes.json` 加一段 `arrival:<區>`，`"ends": "print"`，8 到 14 秒。不用改程式。`game/tests/test_cutscenes.gd` 會檢查欄位、秒數、音效和人物有沒有寫錯。

- 鏡頭大致往北看 (`yaw` 在 -35 到 35 之間)，因為看板人物和大部分的美術都是朝南畫的。
- 最後一鏡一定是 `"home": true`，它的位置從主角算起，會停在走路的鏡頭上，所以不會硬切。
- 每一區的路線和節奏要不一樣。先拍會動的設施或地標，再拍住在那裡的人或機器的影子。
- 區名會寫在結尾的拍貼上，字幕裡不要再講一次。
- 字幕一秒最多 7 個字，寫太趕的話檢查會說出來。

## 結局的碼頭

大合照拍完按「看外面」，播的是 `ending:pier`。它的鏡頭從開場「靠岸」那一鏡結束的位置開始，`test_cutscenes.gd` 會檢查兩邊的數字一樣，改開場的話這裡也要跟著改。

- `"gone": ["WelcomeFerry"]` 是播這一段的時候先拿走的東西，寫場景裡的節點名字，播完會放回去。
- `"ends": "dark"` 是停在黑畫面，不走回主角身上，之後園區再慢慢亮起來。
- 「船沒有來。」出現之前，至少要有三秒沒有字也沒有人講話。

## 片尾

兩個結局按完最後一下都會播 `ending:credits`。分鏡只有後面的園區，前面的東西由另外三個檔案負責：

| 檔案 | 做什麼 |
|---|---|
| `game/story/credits_roll.gd` | 挑哪幾張拍貼、有誰回來、製作名單、整段多長；只有資料 |
| `game/ui/credits_view.gd` | 畫拍貼、名字和最後那張合照，按住快轉、第二次開始可以跳過 |
| `game/ui/picture_shelf.gd` | 在背景先讀好接下來幾張，用完就放掉 |

- 分鏡寫的秒數是比例，播的時候會照名單的長度一起拉長或縮短。
- 拍貼很多的時候，第一個結局每一區挑兩張，第二個結局每一區挑三張。第一張和最後一張一定有，圖檔不見的會跳過。
- 圖還沒讀好的話，畫面會等它，不會先跑出一張空白的。
- 製作名單只寫專案裡查得到的名字。要加人的話，改 `credits_roll.gd` 的 `MAKERS`。
- 看過的記號放在存檔的 `lessons_seen`，名字是 `credits:` 加上合照的編號。

## 看結果

```
python tools/run_cloud_capture.py res://game/review/cutscene_reel.tscn --out build/cut --sheet 2 film=arrival:harbor moments=0.1,0.5,0.95
python tools/run_cloud_capture.py res://game/review/cutscene_reel.tscn --out build/cut --film harbor.mp4 film=arrival:harbor
```

`moments` 是每一鏡要拍的時間點 (0 到 1)，不寫就是錄影。`shots=0,2` 只看幾鏡，`phase=night` 換時段，`reduced=1` 看減少動態，`book=<檔案>` 可以先看草稿。

## 不能破壞的事

- 動畫給設施的電是暫時的。分鏡裡寫 `{}` 就是回到存檔該有的樣子，動畫結束也會全部還回去，沒有電的園區看完還是沒有電。
- 主角從頭到尾都站在原地。鏡頭看的地方由 `park_world.attention_spot()` 回答，區域、設施、環境音都跟著它，存檔位置不會動。
- 播放的時候 `world.blocked` 是真的，機器、怪盜和島上活動都會停；`main.modal_kind` 是 `film`，選單和走路鍵都打不開東西。
- 近距離拍人的時候，鏡頭到人物中間沒有灰塵；平常離鏡頭 3 公尺內的灰塵也會變透明，不然一粒灰塵就是一大塊。
- 演員和跟他長得一樣的人 (`homecomers.json` 的 `like`)，動畫播放的時候不會坐在設施上。
- 看完和跳過走同一條收尾 (`finish()`)，所以結果一定一樣。
- 開場沒看完就關遊戲，下次會重播。進場一開始播就算看過，關掉遊戲不會重播。
- 減少動態的時候，每一鏡只有一個不動的畫面 (`still` 指定那一刻)，用黑畫面淡入淡出，也不會閃白。
