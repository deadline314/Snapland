# 原角色的步行與服裝

2026-12-17，ART-92。站姿、走路、合照和衣櫃以既有 2D 人物為準。上一版只查鞋底接地、換腳與像素連通，另畫的鞋底齒紋、直褲管及膚色邊緣在走動時與站姿的圓靴差異明顯，部分褲管還有前後層次錯置。現在依[整體角色一致性](character-source-acceptance.md)審查。

## 美術與合成

以八方向的 64 張角色畫稿作定位。畫板上使用原來的圓鞋頭、深色連續鞋底與短褲比例，同一格完整畫好兩側的承重、跨步與遮擋。參考 [Toon Boom 的步行分解](https://learn.toonboom.com/modules/walk-cycle-animation2/topic/walk-analysis) 安排接觸、承重、通過和抬升。兩步共十六個曝光格，慢走和快走相位都沿用[角色實移距離](walk-stride-calibration.md)。Shift 降速，鬆開恢復快走。減少動態會關掉額外的重心搖移。

- `tools/island_avatar/boot_art.gd` 保存各種視角下的繪圖指令與色盤。鞋跟抬起、平踩、腳尖翹起各有自己的輪廓。製作端的 `draw_boardwalk.gd` 決定兩側前後關係、褲口和受力轉移。先畫遠側，再畫近側，避免被遠側褲管蓋過近側膝蓋。
- 在根目錄用 Godot 執行 `--headless --path . --script res://tools/island_avatar/draw_boardwalk.gd`。輸出 128 個 200×92 的配對服裝格與來源指紋。每格對回 280×360 畫布的 (40, 260)，以一比一像素繪製與合成。畫板資料中的透明度 251 表示保留原圖，252 表示透空，253 為膚色亮度，其餘為已畫好的色彩。這是材質資料圖，不可用有損壓縮。
- `game/world/boardwalk_steps.gd` 核對圖集與各格角色指紋。手、外套尖端和褲管使用原畫對應的遮罩。外套各區域只覆蓋一次。缺圖、損壞或角色來源已變更時使用原本的完整角色。快取包含步行服版本，重複播放不再掃描像素。髮型、帽子、相機和臉部沿用相同格的完整人物。遊戲中不裁出腿、鞋子旋轉拼裝或把整個人拉長。

## 連續動作審查

固定倍率錄製原生遊戲場景，用遊戲的鍵盤輸入走路，保留實際角色、陰影和地面。指定空資料夾後執行下列命令。固定時鐘素材用來看姿勢銜接，不用來量測效能。

```sh
python tools/run_native_capture.py res://game/review/actor_reel.tscn heroes staff --out build/motion --size 896x504 --fixed-fps 30
ffmpeg -framerate 30 -f mjpeg -i build/motion/stride.mjpeg -pix_fmt yuv420p -crf 16 build/motion/walk.mp4
python tools/run_native_capture.py res://game/review/island_step.tscn complete --out build/poses --size 1280x720 --fixed-fps 60
```

錄影可改傳 `wardrobe` 查看深膚色、鬈髮、水手帽和長背心，或傳 `arch` 查看拱門。逐格畫面每行先站定，接著十六格移步和一格停步。局部測試以 `boardwalk gait tests` 檢查來源、左右支撐期各六格的鞋底最後三列水平補償、八方向站立高度和腳底、衣襬與回退。此水平數字不涵蓋所有方向與所有地形。
