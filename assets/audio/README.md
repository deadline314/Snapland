# Snapland CC0 聲音

目前接入的首區聲音見 [素材清單與雜湊](cc0/catalog.json)，選曲比較、原始頁及驗收界線見 [MIC-3 研究](../../design/runtime/cc0-audio-selection.md)。所有執行時音檔和四位角色的合成滴滴聲都有明確 CC0 紀錄；此授權只涵蓋列出的聲音，不延伸至遊戲程式或美術。

| 用途 | 素材／創作者 |
|---|---|
| 碼頭 | Happy Ukelele Island Surfing Theme — Tarush Singhal |
| 遊園 | Apple Cider — Zane Little Music |
| 共用遊戲初始曲 | Carnival Rides — Écrivain |
| 近戰、快門、拆解、敵人、介面與共用小遊戲回饋 | 本專案離線合成，見 [sfx/manifest.json](sfx/manifest.json) |
| 整局完成／任務達成 | Win Jingle — Fupi |
| 碼頭及廣場海浪 | Beach Ocean Waves — jasinski（qubodup 提交） |
| 四個旋律音高／四位角色滴滴聲 | 本專案合成音高與帶泛音的角色短音，[CC0 聲明](cc0/licenses/generated-tones.txt) |

已錄製原生驅動的遊園、十二攤混音、對話及按鍵流程，重現方式見[混音紀錄](../../design/runtime/story-audio-research.md)。一般喇叭及耳機的人耳聽感仍待驗收。

`tools/prepare_cc0_audio.py --source-dir <下載並解壓的來源目錄>` 會先核對來源雜湊，保留原速與整首音樂，以固定增益及格式轉換準備素材。短音用 WAV，音樂用 Ogg Vorbis；細節及 ffmpeg 版本留在清單。

`python game/audio/generate_audio.py` 現在只產生四個原創音高，避免覆蓋精選素材。舊版三首合成 WAV 留作歷史，不再作為背景音樂載入；若要重現歷史輸出，須指定資源目錄之外的 `--legacy-output`。

## 近戰與介面音效

`python tools/audio/build_sfx.py [音效名]` 由 `tools/audio/sfx_recipes.py` 合成 `sfx/` 內所有檔案並更新清單；同一份配方每次輸出相同位元組。每個聲音分四層：2 毫秒內的敲擊、音高往下掉的身體、被打到的材質、短的水泥空間。各聲音的輕重由配方裡的目標響度決定，執行時的輪播、同時發聲數與搶聲順位在 `game/audio/sound_bank.gd`。

`python tools/audio/inspect_sound.py 輸出.png 檔案…` 印出頻段比例與起音時間並畫出波形與頻譜，沒有喇叭時用它檢查。

戰鬥場景用 `CombatAudio.of(self).play(&"hit_heavy", 敵人位置, 0.8)`；第二個參數也可以是 -1 到 1 的左右位置。
