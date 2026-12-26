# Snapland 工作規範

## 品質與交付
- 先讀適用規範與 pm-ticket。每項工作先開票再實作，使用者指示優先。
- git fetch origin 後，以各 pm 專案 origin/main 最大號 +1 開票；同時檢查当前分支既有號碼，避免自己重用尚未合併的號碼。開票立即 commit 並 push。
- 一需求一票。完成相關局部驗證、截圖放 pm/<專案>/images/，票加 Commit 段落、完成狀態與勾選驗收後逐票 commit/push。
- 使用 feature branch（預設 codex/），結束前 fetch，必要時 rebase origin/main。只移除已交付且確認可移除的舊分支。
- 作者 email 為 stanley890314@gmail.com；commit 訊息不加助理品牌署名或 Co-Authored-By。
- 提交前跑受影響的局部測試，跑一次就好。完整套件只在一大批工作合到 `codex/batch` 分支或 main 的時候由 CI 跑，另外每小時跑一次；一般的工作分支推上去不會跑。
- 不把設計檢查、文件截圖或資料驗證描述成遊戲試玩成功。

## 設計基線
- 單人中心，1–4人同機與P2P可擴充；簡單AI可取得全內容。
- 至少100款基本小遊戲；當前128候選，異空間變體不湊數。
- 十區普通拍貼180開終區，每區12惡魔拍貼開當區異空間。收藏不消耗。
- 物品使用Steam相容固定定義；離線收藏與可交易經濟分開。
- 新增或修改場景、道具、貼圖與影子前先讀 `design/runtime/scene-building-standards.md`，交付前跑 `python tools/run_game_tests.py --only "scene standards tests"`；違規數只能減少。
- 小遊戲場景裡的道具不得用單色方塊、直條或圓形代替，光束與液體用著色器或手繪影格；規則見場景規範 3.1，交付前跑 `python tools/check_flat_props.py` 並看過遊玩、失誤與最忙亂的畫面。
- 寫或改任何玩家看得到的文字前，先讀 `design/07-cold-park/story-bible.md` 的「說話標準」：照台灣人平常講話的方式把話說完整，不省字、不文謅謅。
- 新小遊戲先過 `design/00-principles/simple-fun-minigames.md` 的稽核十問：單一動詞、短回合、失敗好笑，不做多按鈕面板與長教學。

## 使用者會放大、逐格看的地方
- 每樣東西都要答得出「這是什麼、為什麼在這裡」，答不出來就拿掉。站得上去的東西要屬於那個地方，不擋門窗，能進的門遠遠就看得出來。
- 手要真的拿住東西，腳要真的踩在地上。走路用實際走過的距離推進，不用時間推進。兩個人接觸時先畫目標圖，定好誰的手在前面。
- 不用整張圖旋轉、縮放、搖晃來代替動作。閉眼要另外畫一張，不壓扁眼睛。
- 每把武器、每種敵人、每款小遊戲都有自己的個性，好點子不要到處套用。
- 受擊範圍貼合看得到的身體，每一招都躲得掉，任何機關都不能卡關。攻擊預警先用動作和聲音，不用線條和幾何圖形。
- 頭目要跟主角說話；換階段演一小段，看得懂發生什麼事，而且可以跳過。
- 特效少而精，不要過曝。提示一次一條，只說能做什麼。
- 圖上不能有假字，每張放大讀過。會讀錯的句子就改。
- 只修被點名的地方，其他可以的不要動。交件前自己放大看過，自動檢查報 0 項不等於沒問題。
- 風格類的改動先做一個樣本給使用者挑，舊的也放進選項。換音效時一定附上舊的。

## 省 Token
- 少走幾步：能一起跑的指令寫在同一次，改很多地方用一支腳本，只讀要改的那一段，紀錄檔只看錯誤的那幾行。
- 很多張圖拼成一張看，可疑的地方才放大。等結果的時候停下來，不要一直查。
- 省的是重複的步驟，不是該做的事。

## 驗證命令
python tools/verify_design.py --scope park
python tools/verify_design.py --scope games
python tools/verify_design.py --scope story
python tools/verify_design.py --scope items
python tools/verify_design.py --scope links
python tools/verify_design.py --scope all
python -m unittest discover -s tests -v

Godot 執行專案使用 `python tools/run_game_tests.py` 驗證匯入、啟動、核心、小遊戲、劇情、音訊與整合；設定 `GODOT_BIN` 指向 Godot 4.7.2。CI 不允許缺少引擎或測試時安靜略過。直接執行會寫存檔的測試或截圖時，必須提供獨立 `SNAPLAND_SAVE_PATH`，不得使用玩家存檔。

本機原生截圖用 `python tools/run_native_capture.py <場景> --out <資料夾>`：視窗在螢幕外、靜音、低優先權並使用獨立存檔；場景從 `SNAPLAND_CAPTURE_DIR` 取得輸出資料夾。引擎測試預設低優先權，量測時間時設 `SNAPLAND_TEST_PRIORITY=normal`。同時最多執行一個原生截圖。

沒有顯示卡的機器 (雲端 session、GitHub Actions) 用 `python tools/run_cloud_capture.py <場景> --out <資料夾>` 拍照，加 `--film 名稱.mp4` 錄影；準備環境和要多久看 `design/runtime/cloud-capture.md`。成品不提交進 git，流暢度和耗能仍要在真的顯示卡上量。
