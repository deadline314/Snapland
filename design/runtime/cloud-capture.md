# 在沒有顯示卡的機器上拍照、錄影

更新：2026-12-24 (MAIN-120)。雲端 session 和 GitHub Actions 都可以用同一個工具拍出遊戲真正的畫面，不用開使用者的電腦。

## 準備機器

```
sudo apt-get install -y mesa-vulkan-drivers xvfb ffmpeg
curl --fail --location --retry 3 --output godot.zip https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip
unzip godot.zip
export GODOT_BIN=$PWD/Godot_v4.7.2-stable_linux.x86_64
```

第一次執行會自動匯入專案，大約一分鐘。

## 拍照

```
python tools/run_cloud_capture.py res://game/review/look_tour.tscn --out build/look --sheet 2 spots=harbor,toy phases=noon,night
```

- 場景後面的 `名稱=內容` 會原封不動交給場景，每個場景認得哪些寫在它的檔案開頭。
- `--sheet 2` 會把這次拍的圖兩張一排拼成 `sheet.jpg`。
- `game/review/` 裡現有的場景大多可以直接用，不用為了雲端改寫。

## 錄影

```
python tools/run_cloud_capture.py res://game/review/park_film.tscn --out build/film --film districts.mp4 --split spots spots=welcome,harbor,candy
python tools/run_cloud_capture.py res://game/review/park_film.tscn --out build/film --film rides.mp4 --split rides show=rides rides=pier_swing,sky_wheel
```

- `--split spots` 把清單每三個切成一段，兩個引擎同時錄，最後照原本的順序接成一支。每蓋好一區，引擎就多吃一些記憶體，所以清單長的時候一定要切，拍照也一樣。16 GB 的機器用預設值就好，記憶體比較小的用 `--jobs 1`。
- 分開跑的引擎共用輸出資料夾，場景另外寫的紀錄檔同名時只會留最後一份。
- 場景印出 `FILM_CUT {"first": 120, "last": 185}` 就只留下這幾格，蓋場景和等待的畫面不會進影片。沒有印的話，從場景打開後全部留下。
- 影片沒有聲音。要檢查聲音請用 `tools/run_sound_review.py`。
- 成品放 `build/` 或暫存資料夾，不要提交進 git。

## 怎麼知道拍到的是真的

工具固定用 forward_plus，影子、景深、燈光、調色都是遊戲自己畫的。打開場景前會先拍一個已知距離的方塊，把距離讀回來對：

- 對得上就照遊戲原本的設定拍。
- 軟體繪圖沒有遊戲用的 2 倍邊緣平滑，深度會變成空的，景深會把整張圖都弄糊。這時改用 4 倍，其他設定都不動。
- 還是對不上，或引擎退回簡化的畫法，就直接失敗並說明原因，不會留下看起來像真的的圖。

## 要多久

在 4 核心、16 GB 記憶體的雲端機器上實測，1280x720：

| 做什麼 | 時間 |
|---|---|
| 一張照片 | 平均 28 秒 (十區白天晚上 20 張共 9 分 23 秒，包含重開引擎和蓋場景) |
| 只拍兩張 | 1 分 40 秒左右，大部分花在開引擎 |
| 一秒影片 (24 格) | 平均 25 秒 (兩個引擎一起錄，56 秒的影片共 23 分 34 秒) |
| 換一台新機器的第一次 | 再加 2 分鐘左右，匯入專案和編譯著色器 |

畫一格大約 0.8 秒，其餘是蓋場景、等燈光穩定和存檔。

## 跟真正的顯示卡差在哪裡

- 邊緣平滑是 4 倍而不是 2 倍，斜線和欄杆會比玩家看到的再順一點。
- 每一格固定前進 1/24 秒，慢慢畫也不會掉格。所以這裡看不出遊戲順不順，流暢度和耗能一定要在真的顯示卡上量。
- 軟體繪圖和各家顯示卡的小數誤差不一樣，影子邊緣、光暈和很遠的細線可能差幾個像素。顏色怪怪的或有閃爍時，先在真的顯示卡上確認再改。
- 顯示卡驅動程式造成的問題，這裡看不到。

拍完一定要自己看過圖。工具只保證畫法是對的，不代表畫面好看，也不代表有人玩過。
