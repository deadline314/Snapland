# 敘事、可略過演出與音訊研究

研究日期：2026-10-11。以下是設計參考，不代表 Snapland 已有可遊玩場景或已完成聽感驗收。保存的外部圖片只供內部視覺分析，並非遊戲素材，發行版本不可打包引用。

## 小型探索敘事：《A Short Hike》

官方遊戲頁將體驗描述為沿標記路徑或自行探索，途中遇見其他健行者、發現隱藏寶物並欣賞環境；官方特色亦明確寫出玩家可自行選路、慢慢前進、與遇到的角色交談並互相幫忙。官方 press kit 說明它源於創作者對自然地景與童年森林探索的回憶，並稱原聲帶會隨探索動態推進。對 Snapland 的應用是讓迎賓大道先給清楚目的地，再把可選互動、角色玩笑和拍貼線索放在視線內；不以倒數或錯過懲罰催促玩家。

GDC 的《A Short Hike》事後分享頁說明演講會談小型作品範圍、視覺風格、關卡設計、寫作，以及如何在開始前引導玩家對遊戲建立合適預期。這支持首段簡短交代「這裡可以隨意逛、照片可補拍」，把開場演出重點放在情緒與方向，不用長篇世界觀解說。

圖片：[`reference-images/a-short-hike-trail.gif`](reference-images/a-short-hike-trail.gif)，來源為遊戲官方網站圖像；另存票券參考副本 [`ST-2-reference-short-hike.gif`](../../pm/Snapland-story/images/ST-2-reference-short-hike.gif)。用於觀察路徑、層次與周遭探索氛圍；不是可再散布的 Snapland 資產。

來源：
- [A Short Hike 官方遊戲頁](https://ashorthike.com/)
- [A Short Hike 官方 press kit](https://ashorthike.com/press/)
- [GDC：Crafting A Tiny Open World: 'A Short Hike' Postmortem](https://www.gdcvault.com/play/1028679/Independent-Games-Summit-Crafting-A)

## 對話步調、略過和重播

Xbox Accessibility Guideline 116 說明，非核心互動的時間限制應可調整或關閉；文字對話可由玩家輸入推進，讓玩家保留閱讀時間。指南以 Ori 與 Dragon Quest XI S 為例，展示文字停留到玩家按鍵前進，以及手動／自動推進選項。將此原則套用到本作：角色台詞由玩家按鍵逐段閱讀，不自動消失；略過只結束演出，不改寫收藏、任務、造訪旗標；對話內容可從露露的相簿重播。對話與主要獎勵流程因此保持分離。

來源：[Microsoft Xbox Accessibility Guideline 116](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/116)

## 節奏音樂與音訊播放

任天堂 Iwata Asks《Rhythm Heaven Fever》訪談中，聲音監督說明他以節奏理論整理歌曲，並特別注意保留原始示範曲的感覺；頁面亦提到音樂、音效等聲音工作。對 Snapland 音訊的應用是每個短遊戲的節奏提示與動作音效都要服務操作意圖，讓可聽回饋和畫面時機一致，不用嘈雜長音替代互動確認。另存一張《Rhythm Heaven Fever》玩法圖片 [`MIC-1-reference-rhythm-game.png`](../../pm/Snapland-music/images/MIC-1-reference-rhythm-game.png) 作為節奏提示的視覺討論參考；圖片來源為第三方遊戲截圖頁，僅作內部參考，不是本作美術素材或音樂驗收證據。

Godot 文件說明 AudioStreamPlayer 適合 UI 與背景音樂，可設定播放匯流排；AudioStreamWAV 可在前進迴圈模式播放。Audio bus 文件建議用 dB 管理混音，約 -6 dB 對應一半振幅，並提醒主匯流排避免超出 0 dB。實作以 0..1 線性設定提供給選項介面，轉成 dB；背景音樂由互斥的兩個播放節點交叉淡化，暫停時同步凍結音樂、環境與音效。

來源：
- [任天堂 Iwata Asks：Rhythm Heaven Fever，第 1 頁](https://iwataasks.nintendo.com/interviews/wii/rhythmheavenfever/0/0/)
- [Rhythm Heaven Fever gameplay reference image source](https://gamefabrique.com/storage/screenshots/wii/rhythm-heaven-fever-09.png)
- [Godot：Audio buses](https://docs.godotengine.org/en/stable/tutorials/audio/audio_buses.html)
- [Godot 4.4：AudioStreamPlayer](https://docs.godotengine.org/en/4.4/classes/class_audiostreamplayer.html)
- [Godot 4.4：AudioStreamWAV](https://docs.godotengine.org/en/4.4/classes/class_audiostreamwav.html)

## 驗收邊界

現行版本使用 [CC0 素材及本作合成聲](../../assets/audio/README.md)。訪談與參考圖供設計討論，聲音取自登錄清單。以下分開記錄音檔、實際執行的遊戲路徑及尚待人耳確認的事項。

## 2026-12-17 原生混音紀錄

用 Windows WASAPI 時鐘錄下 Godot Master 匯流排的 48 kHz、16 位元雙聲道 PCM。擷取前，程式只把該次測試的輸出靜音，保留效果器前端的遊戲訊號。音效測試中按下暫停、在設定把音量拉到零，會另外反映在錄音中。這個方式不會更改作業系統音量，不錄麥克風或其他應用程式。錄音方法參考 [AudioEffectRecord](https://docs.godotengine.org/en/stable/classes/class_audioeffectrecord.html) 與 [匯流排路徑](https://docs.godotengine.org/en/stable/tutorials/audio/audio_buses.html)。

設定 `GODOT_BIN` 後使用 `python tools/run_sound_review.py coast --out D:/review/coast`。將 `coast` 和目的資料夾換成下表對應名稱即可重錄。程式只接受登錄的場景、獨立暫存進度與新的輸出目錄。報告若少了靜音記號、驅動為 Dummy、聲道或取樣率不符、PCM 截斷均會失敗。

| 案例 | 實際執行路徑 | 這次的混音 |
|---|---|---|
| coast | 迎賓碼頭、廣場日夜各一段，對話、靜音及恢復 | 29.707 秒。對話 7 次起音，靜音區間連續 1.173 秒雙聲道為零 |
| controls | 鍵盤換三桌、結算、再玩、暫停、重試、退出、保存靜音、重開、恢復，另驗第 6 與 12 攤 | 36.085 秒。12.66–13.46 秒暫停，16.90–21.02 秒含重開均無聲。兩個節奏攤靜音時亦無聲 |
| games | 依序啟動十二款遊戲，由測試場景送出互動、命中及失手訊號 | 103.221 秒。整段 −29.0 LUFS，響度範圍 6.5 LU。依儲存音量推算全開時最高真峰值 −4.26 dBTP。十二攤均符合局部檢查值 |
| voices | 主角靠岸回話及島上三個對話點，驗證音效關閉與恢復 | 19.808 秒。主角、票票、小角與阿浪合計 51 次短音，結束時還原探索 |

### 音檔回聽筆記

逐段檢視三首音樂和四段遊戲混音，記錄主旋律、節拍與動作音重疊之處。這些描述來自錄音檔。耳機與一般喇叭的長時間舒適度仍交由人耳驗收。

- **碼頭**的撥弦與低鼓錯開，約 20 秒出現短促的泡泡聲，38–46 秒可辨出單獨的撥弦，48–75 秒打擊與管樂增多。76–116 秒金屬節奏和短促人聲感最密，容易蓋過相近音色。對話一開始就壓低伴奏，短音限制同時只發一聲。
- **廣場**開頭的鳥鳴、刷奏和 9 秒附近進來的吉他讓腳步間有空隙。36、66 秒附近退回敲擊，77 秒的哨音和 135 秒的高旋律容易與角色短音重疊。保留短句之間的停頓，靜音時字幕和按鍵仍完整。
- **攤位**的共用曲以短管樂和弦樂起步，約 8 秒有較高哨音，14 秒後變密。迎賓的第 6 與第 12 攤各以玩法節拍為主。後者四次提示之前留出空隙，獎勵樂句獨立播放。錄音中第 5 攤的連續亮音與第 12 攤的最高音適合列為耳機長聽的優先段落。

## 怪盜和後台班底（MIC-5）

島上逐字說話的聲音延續至合照。怪盜是低音、句尾往上挑的短音，露露像相機的兩響，糖姨柔和下行，幕幕說到後面才把聲音抬起來。保留票票、小角、阿浪和主角原有音色。旁白、標點與無字動作不出聲。

合照的字幕一次顯示整行，開口時才有短短幾個音節。切到新一句就停掉尚未播出的音節。換景、換蛋糕位置、重試和同一句重新排版都不用重播。快門、鈴聲和按鈕要有自己的空間。
