# Firestore 規則：測試、部署與回復手冊

`firestore.rules` 是 Firestore 安全規則的唯一來源。CI 只會測試規則，**不會部署**；部署一律由維運者依本手冊手動執行。

除非特別註明，指令都在 App 目錄 `flutter_restaruant/flutter_restaruant/` 執行。

---

## 1. 本機測試

**前置需求**：Node 24.12 以上、Java 21 以上。

```bash
make test_rules
```

- 首次執行會下載約 130 MB 的 Firestore Emulator。
- 測試只使用 `demo-finding-restaurant`；`demo-` 開頭的專案不會連到任何正式服務，也不需要登入。
- Emulator 使用 8181 埠，同一時間只能跑一份測試。
- 升級到 `firebase-tools` 16 時，Java 須同時升到 25，`pr-check.yml` 也要一起改。

---

## 2. 部署前

1. 確認 E-10.2（公告功能）已發布。切到最新且沒有未提交變更的 `main`，確認該 commit 的 `Firestore Rules` 檢查通過，再執行一次 `make test_rules`（後續指令使用它安裝的 Firebase CLI）。
2. **備份**：Firebase Console → Firestore Database → Rules，將線上規則全文存成 `~/firestore-rules-backup/<日期時間>.rules`。
   > ⚠️ repo 為公開。備份與差異都不得放進 repo、PR 或 issue。
3. **比對**：

   ```bash
   diff -u ~/firestore-rules-backup/<檔名> firestore.rules
   ```

   若線上規則有 repo 沒有的路徑，先確認是否仍在使用；確認前不得部署。
4. **試跑**：只檢查規則能否編譯，不會發布規則（CLI 註明仍可能啟用專案所需的 API）。

   ```bash
   ./firestore_tests/node_modules/.bin/firebase login
   ./firestore_tests/node_modules/.bin/firebase deploy --only firestore:rules --project findrestaurant-c80ea --dry-run
   ```

---

## 3. 部署

```bash
./firestore_tests/node_modules/.bin/firebase deploy --only firestore:rules --project findrestaurant-c80ea
```

- 一定要保留 `--only firestore:rules`。
- repo 刻意不設預設專案，少寫 `--project` 就無法部署。
- 部署後不得再從 Console 直接修改規則，否則下次部署會被覆蓋。

**生效時間**：新查詢最久約 1 分鐘，完全生效最久約 10 分鐘。**等 10 分鐘後再開始驗證。**

---

## 4. 部署後驗證

使用測試帳號 A、B，完成後刪除測試資料。

| 路徑 | 操作 | 預期 |
| :--- | :--- | :--- |
| `users` | 以新的 Email 註冊 | Console 出現 `users/{uid}`，有 `uid`、`account`、`type` 三個欄位。App 不會顯示這項寫入的錯誤，必須看 Console |
| `favors`：舊版 | Rules Playground 模擬 `update /favors/{A}`，身分分別為 A 與 B | A 允許，B 拒絕 |
| `favors`：搬移 | 在 Console 為 A 建立 `favors/{A}`，加一個字串欄位 `test-1`，值為 `{"id":"test-1","name":"測試餐廳"}`；重新啟動 App 並打開最愛頁 | 出現「測試餐廳」，主文件多了 `_migratedAt` |
| `favors/items` | 新增與移除最愛，重新啟動 App | 結果保留 |
| `ugc_notes` | 登入後打開探店筆記 | 正常顯示 |
| 地圖：字數 | A 以 40 個中文字的標題建立地圖 | 成功 |
| 地圖：加入 | A 建立地圖，B 以邀請碼加入 | B 的清單出現該地圖 |
| 地圖：編輯 | B 加餐廳、投票、改票、取消投票、改短評 | 都成功，A 重新整理後看得到 |
| 地圖：已移除的餐廳 | B 停在詳情頁，A 移除一間餐廳，B 再對它投票 | B 看到「該餐廳已不存在於地圖中」 |
| **大量匯入** | A 先在 App 內收藏至少 50 間餐廳，再從最愛一次匯入**至少 50 間** | 全部匯入。失敗代表正式環境以整批計算運算上限，**立即回復** |
| 地圖：離開與刪除 | B 退出，A 刪除剛才匯入 50 間的地圖 | Console 中的地圖與邀請碼都已刪除 |
| 越權 | Rules Playground：未登入 `get /ugc_notes/x`；以 B 的身分 `get /favors/{A}` | 都拒絕 |

部署後一天內，查看 Console 的規則評估圖表，確認拒絕次數沒有異常增加。

**已知行為**：兩人幾乎同時加入同一張地圖時，舊版 App 較慢的一方可能看到沒有權限的提示，再按一次即可成功；新版會自動重試，可能多等幾秒，超過 5 人同時加入時仍可能顯示操作失敗，再按一次即可。這不是回復的理由。

---

## 5. 回復

**何時回復**（符合任一項就先回復，再查原因）：

- 等滿 10 分鐘後，驗證清單中任何一項應成功的操作被拒絕。
- 拒絕次數明顯增加，且無法立即說明原因。

**回復步驟**：

1. 將備份全文貼回 Console 的 Rules 並發布。
2. 等 10 分鐘，重跑驗證清單中失敗的項目。
3. 先補上能重現問題的測試，再修正規則並重新部署。

回復期間線上與 repo 不一致，在 issue 註記狀態即可，不要貼出規則內容。

**越權操作沒有被拒絕時**，不要直接回復，因為備份不一定更嚴格：

1. 先比對 Console 的規則與 repo 是否一致；不一致就重新部署，等 10 分鐘後再驗證。
2. 若一致，代表規則有漏洞：補上能重現的測試，修正後重新部署。只有確認備份會拒絕同一操作時，才先回復。
3. 修好後，確認這段期間是否有資料被不當讀取或修改。

---

## 6. 日後新增欄位或集合

1. **先改規則與測試並部署，等 10 分鐘，最後才發布 App。** 順序相反時，新版 App 的寫入會全部被拒。
2. 舊版 App 不會送出新欄位，因此新欄位只能加進 `hasOnly`，型別檢查必須容許缺少：

   ```javascript
   request.resource.data.get('new_field', '') is string
   ```

3. 欄位建立後若還能編輯，也要修改對應的 `allow update` 條件並補測試。只改建立時的 `hasOnly`，之後的編輯仍會被拒。
4. `users` 不能直接照第 2 點新增欄位：App 每次登入都會整份覆寫該文件，舊版 App 一登入就會清掉新欄位。新資料請放在另一個文件或集合。
5. 修改 `FoodMapEntity` 或 `FoodMapItemEntity` 的長度上限時，規則要一起改；放寬上限時同樣先部署規則。
