# Snapland 聲音

配樂、環境聲、近戰、介面與結算短句全部由本專案離線合成，沒有取樣、外來錄音或他人旋律。只有十款小遊戲的操作、命中、失誤短音來自 Kenney 的 CC0 音效包。

| 用途 | 來源與清單 |
|---|---|
| 十一區、選單、戰鬥、頭目、小遊戲配樂；環境聲 | 自製，[music/manifest.json](music/manifest.json) |
| 近戰、快門、拆解、敵人、介面、拍貼機、共用小遊戲回饋 | 自製，[sfx/manifest.json](sfx/manifest.json) |
| 達成短句、四個旋律音高、角色語音 | 自製，[cc0/catalog.json](cc0/catalog.json) |
| 十款小遊戲的回饋短音 | Kenney（CC0），逐檔來源在 [cc0/catalog.json](cc0/catalog.json) |

自製聲音的授權見 [CC0 聲明](cc0/licenses/generated-tones.txt)，只涵蓋列出的聲音，不延伸至程式、美術或角色。**配樂與環境聲尚未經人耳試聽**，清單的 `human_listening` 在試聽通過前維持 `pending`。

## 配樂與環境聲

`python tools/audio/build_music.py [曲名…]` 合成、編碼並量測；環境聲寫成 `bed:harbor`、遠處單響寫成 `spot:creak`。加 `--draft 資料夾` 只輸出 WAV 試驗，不動清單。達成短句與四個音高用 `python tools/audio/build_phrases.py`。

| 檔案 | 內容 |
|---|---|
| `tools/audio/motif.py` | 全島共用的五音旋律，改這裡每首都會變 |
| `tools/audio/music_regions.py`、`music_combat.py`、`music_games.py` | 逐小節寫好的曲子 |
| `tools/audio/ambience.py` | 環境聲與遠處單響 |
| `tools/audio/score.py` | 環狀混音：殘響、回音、壓縮都繞回開頭，所以循環沒有接縫 |
| `tools/audio/check_score.py` | 列出每段最強的音名，核對和聲有沒有寫錯 |

執行時，曲子與分層寫在 `game/audio/music_book.gd`，各區環境聲寫在 `game/audio/ambience_bed.gd`。

- `audio.play_context("candy")`：區名、`menu`、`game`、`combat`、`boss`。
- `audio.set_fight(緊張度, 是否頭目)`：0 遇敵、1 交手、2 危急，可每幀呼叫；結束時 `audio.end_fight()` 回到所在區。
- `audio.hear_from(玩家位置)`：決定迎賓區音樂壞掉的程度，界線與地面破損共用同一個專案設定。

`tools/prepare_cc0_audio.py --source-dir <來源目錄>` 只處理 Kenney 回饋短音：核對來源雜湊後做固定增益與格式轉換。

## 近戰與介面音效

`python tools/audio/build_sfx.py [音效名]` 由 `tools/audio/sfx_recipes.py` 合成 `sfx/` 內所有檔案並更新清單；同一份配方每次輸出相同位元組。每個聲音分四層：2 毫秒內的敲擊、音高往下掉的身體、被打到的材質、短的水泥空間。各聲音的輕重由配方裡的目標響度決定，執行時的輪播、同時發聲數與搶聲順位在 `game/audio/sound_bank.gd`。

`python tools/audio/inspect_sound.py 輸出.png 檔案…` 印出頻段比例與起音時間並畫出波形與頻譜，沒有喇叭時用它檢查。

戰鬥場景用 `CombatAudio.of(self).play(&"hit_heavy", 敵人位置, 0.8)`；第二個參數也可以是 -1 到 1 的左右位置。
