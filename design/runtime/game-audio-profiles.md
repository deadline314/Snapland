# MIC-2：首區十二款小遊戲的聲音身分

> 2026-12-22：配樂與環境聲已由 MIC-6 的自製曲目取代，見 [聲音說明](../../assets/audio/README.md)。以下保留為當時的研究紀錄；各遊戲的回饋短音與結算壓低規則仍有效。

2026-10-23（Asia/Taipei），開始基準 `2e95cc6`，分支 `feature/gracious-archimedes-nmdgcm`。

## 問題

十二款小遊戲原本共用同一首 25 秒嘉年華短循環，命中、失誤與操作也共用同一組介面音。換了玩法，耳朵聽到的卻完全一樣；氣球的風、噴泉的水、號誌桿的金屬與長椅的木頭都沒有聲音上的差別。

## 實際閱讀的不同團隊

| 團隊／來源 | 實際讀到 | 採用 |
|---|---|---|
| Nintendo SPD《節奏天國 Fever》音效總監 Masami Yone，[Kill Screen 訪談](https://www.killscreen.com/how-sound-director-rhythm-heaven-fever-tapped-everything-japanese-weddings-neal-peart-inspiration/) | 團隊沒有做特別的節拍工具，重直覺而非數學；音樂與音效要「留在腦中」；加入玩家自己不易察覺、旁觀者會注意到的小細節。 | 每款以一個可記住的主旋律加上「材質一致」的少量回饋聲，而不是堆疊更多音效。 |
| Mark Sparling《A Short Hike》，[Uppercut 訪談](https://uppercutcrit.com/how-a-short-hike-captures-the-feeling-of-fall/) | 音樂隨地點變化，保留往前走的動力，也刻意放「可以喘口氣的層」；不同區域靠旋律與層次建立身分。 | 解謎類（花壇水路、長椅換位、影子捉迷藏）選安靜、不催促的曲；追逐類選有推進感的曲。 |
| Power Up Audio（Kevin Regamey）《Celeste》對話聲，[TheGamer 整理](https://www.thegamer.com/celeste-sound-designer-reveals-how-the-games-dialogue-audio-was-created/) | 每位角色先給一種合成音色，再依情緒決定音高高低與是否移動、語速快慢。 | 既有角色滴滴聲沿用「每人一種音高與節奏」；本票把同一原則用在每款遊戲的回饋材質。 |
| Kazumi Totaka《動物森友會》時段音樂，[Nintendo World Report](https://nintendoworldreport.com/news/32022/totaka-promises-many-new-songs-for-animal-crossing-3ds) | 早晨平靜、白天較上揚、傍晚低音較多、深夜神秘。 | 島上既有日夜增益保留；小遊戲曲不再額外疊時段處理，避免與島上規則衝突。 |
| Lin 等〈What Features Influence Impact Feel?〉，[arXiv 2208.06155](https://arxiv.org/abs/2208.06155) | 以 Steam 玩家評論排序 16 款動作遊戲，19 項回饋特徵中，停頓、**聲音一致性**與鏡頭最影響打擊感。 | 每款的操作／命中／失誤聲取自同一種材質（布、玻璃、金屬、木），命中聲不比失誤聲更刺耳。 |
| Game Accessibility Guidelines，[分開的音量控制](https://gameaccessibilityguidelines.com/provide-separate-volume-controls-or-mutes-for-effects-speech-and-background-music/) | 聽損常只影響部分頻率，音樂、音效、語音需能分開調整；同時太多聲源會讓認知負擔過重。 | 每款音樂與回饋分別走既有的音樂／音效音量；同源重複閘門保留，不新增同時播放的聲部。 |
| Godot 官方〈[Sync the gameplay with audio and music](https://docs.godotengine.org/en/stable/tutorials/audio/sync_with_audio.html)〉 | 以播放位置加上距上次混音時間、扣掉輸出延遲取得實際聽到的時間；系統時鐘法會慢慢漂移。 | 節拍型遊戲（噴泉、彩帶、合奏）的拍點同步由各自遊戲處理；本票的資料只決定配樂與回饋聲，不宣稱已和節拍對齊。 |

素材頁另見 [CC0 選材比較](cc0-audio-selection.md) 與本票來源截圖。

## 決定

- 每款遊戲有自己的配樂與三種回饋聲（操作、命中、失誤），寫在 `game/data/game_audio.json`。沒有設定或設定錯誤的遊戲安全退回原本共用組，絕不讓壞資料阻止遊戲開始。
- 回饋聲依遊戲的物理材質挑選：氣球用帆布與郵袋、噴泉用玻璃水滴、號誌用金屬、招牌與長椅用木頭、影子劇台用紙偶與扣框。
- 彩帶節拍與迎賓大合奏的聲音和拍點、樂器音色綁定，交由 SG-21／SG-27 在遊戲內處理，暫用共用組。
- 音樂維持既有固定增益策略（約 -23 LUFS、真峰值 ≤ -6 dB），只裁掉頭尾低於 -50 dB 的靜音以利循環。頻譜顯示偏亮的兩首先做保守處理：氣球曲 6 kHz 高頻架降 5 dB，泡泡曲 7 kHz 低通。

| 遊戲 | 配樂（作者） | 操作／命中／失誤 |
|---|---|---|
| 氣球快遞 | Sunflower Valley（isaiah658） | 帆布鼓風／郵袋放下／撞海膽悶響 |
| 風箏穿環 | choco bird's run（Bobjt） | 拉線上揚／撥弦短句／擦環落空 |
| 噴泉跳拍 | Jungle Simple Style 1（Tozan） | 玻璃水滴／彈跳／軟落空 |
| 人潮指揮 | Children's March Theme（Cleyton Kauffman） | 號誌桿／通行雙音／擦撞 |
| 帽子救援 | Rolling Circus（cinameng） | 草地腳步／接住布帽／帽子落地 |
| 花壇水路 | Calm Piano 1（cynicmusic） | 轉木水槽／接通清響／斷開下降 |
| 招牌平衡 | Taking you to the Circus（Pro Sensory） | 木招牌吱嘎／木板穩住／碰撞 |
| 影子捉迷藏 | Exploration Theme（Cleyton Kauffman） | 紙偶翻動／影框扣合／偏離 |
| 泡泡拍貼 | Sandy Seaside 2（Spring Spring） | 吹泡／上揚／破掉 |
| 長椅換位 | Bossa Nova（Joth） | 木棧腳步／坐定／卡住 |

回饋聲來自 Kenney 的 Impact Sounds、RPG Audio、Digital Audio 與 Music Jingles（皆 CC0）。逐檔來源、雜湊、增益與選擇理由在 [catalog](../../assets/audio/cc0/catalog.json)。

## 驗證與界線

1. 授權：每個新來源保存原始頁截圖、頁面雜湊、下載檔雜湊；Kenney 附 ZIP 內的 CC0 文字。Python 檢查所有路由的音檔都有唯一來源記錄、雜湊、無飽和，並檢查每款三種回饋不重複。
2. 程式：Godot 局部測試確認指定遊戲換用自己的曲與回饋、不同遊戲之間會交叉淡入、沒有設定的遊戲退回共用組、離開遊戲後清除遊戲回饋，以及錯誤路徑被拒絕。
3. 原生：在真正 Main 場景經由正式啟動流程依序開啟十二款，錄下主混音並記錄每款實際播放的曲目與回饋聲。雲端機器沒有音效卡，使用 Dummy 驅動混音；高負載時軟體混音時鐘落後牆鐘（305 秒音訊／328 秒事件），因此只用來核對路由與有聲，不拿來對時。
4. 另以出貨檔案、遊戲預設音量離線混出逐款「試聽表」，方便以耳機或喇叭快速比對。**這些都不是試聽**；音色是否合適、是否刺耳、循環接縫與疲勞度仍待人耳驗收。

## 混音控管（2026-11-06）

- 彩帶節拍與迎賓大合奏由遊戲本身的節拍伴奏／樂器演奏取代共用遊戲曲；合奏原本仍在背景播共用嘉年華曲，兩種速度互相干擾，現在與彩帶一樣靜音共用曲。
- 彩帶伴奏原本峰值正規化到 0.82（約 -1.7 dBFS），比其他遊戲配樂大約 6 dB；改為 0.5（約 -6 dBFS），與所有出貨音樂保留的峰值餘裕一致。
- 判定依據採用公開建議：家用主機整體響度 -23 LUFS ±2（GANG IESD、Sony WWS），真峰值不高於 -1 dBTP，響度範圍不超過 20 LU（Sony ASWG）。以 ITU-R BS.1770（ffmpeg ebur128）量測實際引擎錄音：所有音量拉滿時整體 -22.1 LUFS、響度範圍 5.4 LU；每款在連續 12 次命中／失誤加完整結算曲的密集段，真峰值最高 -4.9 dBTP。預設音量（主 0.7、音樂 0.6、音效 0.8）整體 -28.5 LUFS。
- 回饋比該遊戲配樂高出多少（spike）只列為參考：解謎類配樂本來就安靜，同一個回饋聲在那裡看起來「高出」較多，但絕對響度並不大。

## 街機音高與原有四音

2026-12-17。四個編號繼續播放原來的短音。街機發出的旋律、提示與失誤音使用實際音高，短暫疊音要聽得到前一音的尾韻，密集按鍵不能無限制疊加。用隔離的原生音訊輸出驗證音高和音量。人耳試聽另列。

## 2026-12-17 十二款首區混音與實際重試

回聽遊戲 Master 錄音時，第五款跳音及第八款高音旋律會掩蓋結算前幾個低音。第十二款獨奏的示範音也突然大很多。這次用相同預設音量分段比較修改前後，並以一組全音量錄音檢查餘裕。下表的秒數對應新預設音量影片中結算開始，進入遊戲和換曲較早。這是模型對錄音的聽感，真人在喇叭與耳機上的舒適度、空間感與長時疲勞仍待確認。

| 遊戲 | 結算秒數 | 回聽重點 |
| --- | ---: | --- |
| 001 | 4.74 | 跳動的撥奏和短敲擊停在前景，低音結算清楚 |
| 002 | 12.82 | 長音間的點按聲可分，結尾和弦浮出 |
| 003 | 22.66 | 空心長音、敲鐘與失手音反差強，密集段偏亮 |
| 004 | 30.74 | 碎鼓和短銅管之間可以辨認敲擊與結算 |
| 005 | 40.68 | 原本顫動高音和旋律打架，現在能跟完上行音，末段仍能聽到原曲 |
| 006 | 49.13 | 倒數、打點和上滑音有停頓，沒有第二組背景節拍 |
| 007 | 58.05 | 沉低音和點擊分明，獎勵從安靜處接入 |
| 008 | 66.13 | 笛聲退後，不必提高全部音效就能聽到結算的低起音 |
| 009 | 74.30 | 低沉琶音和帶砂聲的回饋分離 |
| 010 | 82.48 | 彈跳音在切分節奏上突出，能聽到和弦收尾 |
| 011 | 90.56 | 乾短和弦在暫停時消失，重試接回，換座伴隨輕敲 |
| 012 | 98.64 | 獨立音高仍清楚，示範不再突然跳大聲。最強 100 ms 均方根由 -15.1 降至 -22.6 dBFS |

[Godot 播放器文件](https://docs.godotengine.org/en/stable/classes/class_audiostreamplayer.html)說明換掉 stream 會停止現有聲音。結算改用獨立單聲部，讓快門及操作另走既有播放器。參考[遊戲聲音側鏈的用途](https://docs.godotengine.org/en/stable/classes/class_audioeffectcompressor.html)，只在頒獎句壓低兩路背景曲。75 ms 進入 0.48 倍，1.93 秒開始回升，460 ms 完全恢復。原曲 2.14 秒後只剩空白尾段。短命中、海浪和自行演奏的節拍不跟著忽大忽小。暫停、離場、靜音及重新進場會同步處理播放狀態。

| 原生錄音 | 結果 |
| --- | --- |
| 預設音量 | 102.075 秒，-28.9 LUFS，響度範圍 6.5 LU，十二段密集音效最高 -12.7 dBTP |
| 全部音量 1.0 | -22.6 LUFS，響度範圍 5.0 LU，密集段最高 -5.8 dBTP |
| 操作片段 | 使用數字鍵完成三桌，按結果畫面的「再玩一次」，以 Esc 暫停、HUD 重試、確認離開。16.72 秒靜音，重新建立 Main 並讀檔，20.62 秒解除。靜音中段兩聲道樣本均為零，彩帶伴奏和合奏獨立靜音段也為零 |

### 重製審閱影片

1. 執行 `python tools/run_native_capture.py res://game/review/booth_soundcheck.tscn --out <全新目錄> --size 1024x640`，可取得 `soundcheck.mjpg`、`soundcheck.wav` 和事件表。實際按鍵路徑用在這一段。
2. 另一個全新目錄執行 `python tools/run_native_capture.py res://game/tests/native_game_audio_review.tscn --out <目錄> --size 1024x640 --timeout 280 -- --audio-review-output=<相同絕對路徑> --review-film`。這一段為十二款各自啟動後觸發真實回饋訊號，並非十二次過關。需要測試所有音量 1.0 時以 `--full-volume` 取代最後一項。執行 `python tools/analyze_mix_capture.py <目錄>` 查量測。
3. 在輸出目錄執行 `ffmpeg -n -f mjpeg -framerate 6 -i soundcheck.mjpg -i soundcheck.wav -c:v libx264 -pix_fmt yuv420p -crf 22 -c:a aac -b:a 128k review.mp4`。十二款片段將兩個輸入改為 `game-audio.mjpg` 和 `game-audio-mix.wav`。影片是原生視窗抽格，時鐘採 [AudioEffectCapture 的取樣數](https://docs.godotengine.org/en/stable/classes/class_audioeffectcapture.html)，聲音錄自 Master，使用 Dummy 輸出不改動系統音量。影片置於本機，不隨遊戲或票檔配送。
