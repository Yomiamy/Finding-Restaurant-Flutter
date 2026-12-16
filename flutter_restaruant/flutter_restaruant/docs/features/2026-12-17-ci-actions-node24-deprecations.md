# 功能規格：CI workflow 改用 Node 24 actions 並清除棄用警告

- **日期**：2026-12-17
- **狀態**：已確認（STAGE 0a，OQ-1／OQ-2 已於 2026-12-17 決議）
- **需求來源**：`release.yml` run `49609159346`（tag `rc/prod-v2.6.0+42`，2026-12-15，success）的 Annotations；透過 `/gen-dev-workflow` 啟動（`gen-grill` 五項齊備，Q5 已實查）

---

## 1. 背景與問題

### 1.1 現況（實查基線，`main` @ `1de837d7`，workflow 檔與 `HEAD` `a681ffc6` 無差異）

**實際 Annotations**（`gh api repos/<repo>/check-runs/<job>/annotations`）：

| Workflow／run | 等級 | 訊息（節錄） |
| :--- | :--- | :--- |
| `release.yml` / `49609159346` | warning | `Node.js 20 is deprecated. The following actions target Node.js 20 but are being forced to run on Node.js 24: actions/checkout@v4, actions/setup-java@v4.`（連結 GitHub changelog `2025-09-19-deprecation-of-node-20-on-github-actions-runners`） |
| 同上 | warning | `WARNING!! 'track' is deprecated and will be removed in a future release. Please migrate to 'tracks'` |
| 同上 | warning | `setup-java v4 is deprecated and will no longer receive updates. Please migrate to actions/setup-java@v5.` |
| 同上 | notice | `Due to capacity constraints, jobs targeting macOS arm64 runners may experience longer queue times.` |
| `pr-check.yml` / `49849301600` | warning | `Node.js 20 is deprecated. ... forced to run on Node.js 24: actions/checkout@v4.` |
| `android-tag-build.yml` | — | **從未執行過**（`gh run list --workflow "Android Build & Deploy"` 回傳空陣列） |

**三個 workflow 的 action 參照與執行環境**（各 action 於該 ref 的 `action.yml`／`action.yaml` 之 `runs.using`，以 `gh api repos/<owner>/<repo>/contents/action.yml?ref=<ref>` 實查）：

| 位置 | 參照 | `runs.using` | 結論 |
| :--- | :--- | :--- | :--- |
| `release.yml:33` | `actions/checkout@v4` | `node20` | **需升級** |
| `release.yml:149` | `actions/setup-java@v4` | `node20`；`v4.9.1`（2026-08-04）起另輸出 v4 棄用警告 | **需升級** |
| `release.yml:156` | `subosito/flutter-action@v2` | `composite`；子 action 僅 `actions/cache@v5`（`node24`）。`v2` 目前指向 `v2.24.0`（commit `65e58227`），`v2.22.0` 起即用 `actions/cache@v5` | 不需改 |
| `release.yml:208` | `r0adkll/upload-google-play@v1` | `node24`（`v1` 指向 `v1.1.5`，commit `e738b9dd`） | ref 不需改 |
| `release.yml:213` | `track: internal` | — | **改為 `tracks: internal`** |
| `android-tag-build.yml:30` | `actions/checkout@v4` | `node20` | **需升級** |
| `android-tag-build.yml:33` | `actions/setup-java@v4` | `node20` | **需升級** |
| `android-tag-build.yml:40` | `subosito/flutter-action@v2` | 同上（`node24`） | 不需改 |
| `android-tag-build.yml:51` | `ruby/setup-ruby@v1` | `node24` | 不需改 |
| `android-tag-build.yml:134` | `actions/upload-artifact@v4` | `node20` | **需升級**（注意：`v5` **仍是 `node20`**，`v6` 起才是 `node24`） |
| `pr-check.yml:28` | `actions/checkout@v4` | `node20` | **需升級** |
| `pr-check.yml:33` | `subosito/flutter-action@v2` | 同上（`node24`） | 不需改 |

`website.yml` 已用 `actions/checkout@v5`、`actions/setup-node@v5`（皆 `node24`），不在範圍內。

**上游 Node 24 版本線**（`gh api repos/<repo>/releases`）：

| Action | 最低 `node24` major | 之後的 major | 最新版 | 與本專案用法相關的變更 |
| :--- | :--- | :--- | :--- | :--- |
| `actions/checkout` | `v5`（2025-08-11） | `v6`（credentials 改存獨立檔）、`v7`（2026-06-18，ESM；封鎖 `pull_request_target`／`workflow_run` checkout fork PR） | `v7.0.1` | 三個檔案都沒有在 checkout 後做 git 認證操作，也沒有使用 `pull_request_target`／`workflow_run` → 無影響 |
| `actions/setup-java` | `v5`（2025-08-21） | `v6`（2026-08-24，ESM；README 明載 ESM 遷移非使用者面破壞性變更） | `v6.3.0` | `v6` 的 cache key 納入 `gradle.properties`，且設定 `cache` 時自動快取 JDK → 首次執行 cache miss 一次；`zulu`、`temurin` 仍支援 |
| `actions/upload-artifact` | `v6`（2025-12-12） | `v7`（2026-02-26，ESM；新增 `archive` 參數，預設 `true`） | `v7.0.2` | 預設行為不變；無任何 workflow 以 `download-artifact` 取用此 artifact |

`r0adkll/upload-google-play` 的 `track`／`tracks` 行為（`src/input-validation.ts` L65–77，`@v1`）：

- 只設 `track` → 輸出上述 warning，回傳 `[track]`。
- 只設 `tracks`（逗號分隔字串）→ 回傳該陣列，無 warning。
- **兩者同時設定 → 直接 reject**（`Cannot set both 'track' and 'tracks'`）。
- 兩者皆未設 → 預設 `['production']`。

### 1.2 為什麼是問題

1. **Node 20 已棄用**：`checkout@v4`、`setup-java@v4`、`upload-artifact@v4` 目前是被 runner「強制」以 Node 24 執行，這是過渡手段而非這些版本的設計目標。
2. **`setup-java@v4` 不再更新**：上游已明示不再維護 v4。
3. **`track` 有靜默發布到正式軌道的風險（推論）**：`@v1` 是浮動 tag。若上游在後續 `v1.x` 移除 `track` 的讀取邏輯，現行設定會落入預設值 `['production']`；搭配 `status: completed`，等於 prod tag 直接把 AAB 發布到 Google Play 正式軌道，而非 internal testing。改用 `tracks` 可消除這個隱患。
4. **雜訊掩蓋真問題**：每次 release／PR 都有 warning，真正需要關注的警告會被淹沒。

### 1.3 【核心判斷】

**值得做。**
- **實用性**：warning 已實際出現在最近的 release 與 PR check 上，且 `track` 移除後的預設值會造成錯誤發布，屬真實風險。
- **最小改動**：只改 6 個 `uses:` 的版本字串加 1 個 key rename；不動任何建置、簽章、上傳邏輯。已是 `node24` 的 3 個第三方 action（`subosito/flutter-action@v2`、`ruby/setup-ruby@v1`、`r0adkll/upload-google-play@v1`）維持原樣。

---

## 2. 使用者故事

### 2.1 故事

身為 FindRestaurant 維護者，我希望三個 CI workflow 只使用原生支援 Node 24 的 action，且 Google Play 上傳改用新的 `tracks` 參數，讓 release 與 PR check 的 Annotations 不再出現棄用警告，並避免上游移除 `track` 後誤發布到正式軌道。

### 2.2 需求 brief 摘要（gen-grill 已放行）

- **Q1 問題**：`release.yml` run 出現 3 個 warning 與 1 個 notice（見 §1.1）。
- **Q2 場景**：推送 `prod-*`／`dev-*`／`rc/*` tag（`release.yml`）、推送 `rc/android-**` tag 或手動觸發（`android-tag-build.yml`）、PR 與 push 至 `main`（`pr-check.yml`）。
- **Q3 成功標準**：見 §3。
- **Q4 範圍**：見 §4。
- **Q5 既有覆蓋**：未實作（證據見 §1.1）。

---

## 3. 驗收條件

### 3.1 可機械驗證（必須全數通過）

- **AC-1：沒有任何 `node20` action**：`release.yml`、`android-tag-build.yml`、`pr-check.yml` 中每一個 `uses:` 參照，以 `gh api repos/<owner>/<repo>/contents/action.yml?ref=<ref>`（或 `action.yaml`）讀出的 `runs.using` 為 `node24`；若為 `composite`，其內部所有 `uses:` 也符合同一條件。
- **AC-2：舊版參照清零**：在三個檔案中搜尋 `actions/checkout@v4`、`actions/setup-java@v4`、`actions/upload-artifact@v4`、`actions/upload-artifact@v5`，結果為 0 筆。
- **AC-3：`tracks` 取代 `track`**：`release.yml` 的 `Upload to Google Play Internal Testing (prod)` 步驟含 `tracks: internal`，且不再有 `track:` key；同一步驟其餘 `with:` 鍵（`serviceAccountJsonPlainText`、`packageName`、`releaseFiles`、`status`）與值不變。
- **AC-4：既有輸入在新版仍有效**：升級後的 `actions/setup-java`（`distribution`、`java-version`、`cache`）、`actions/checkout`（`ref`、`persist-credentials`）、`actions/upload-artifact`（`name`、`path`、`retention-days`）在新 ref 的 `action.yml` `inputs` 中都存在，且未標示為 deprecated。
- **AC-5：YAML 合法**：`ruby -ryaml -e 'ARGV.each { |f| YAML.load_file(f) }' .github/workflows/release.yml .github/workflows/android-tag-build.yml .github/workflows/pr-check.yml` 結束碼為 0。
- **AC-6：無計畫外變動**：`git diff --stat` 只涉及上述三個檔案；`git diff` 中所有變更行只限 `uses:` 的版本字串與 `track` → `tracks` 那一行。`website.yml` 不變。

### 3.2 需人工驗證（STAGE 4 PR 描述列出）

- **MV-1（`pr-check.yml`）**：本變更的 PR 觸發 `PR Check`，該 run 的 Annotations 不再出現 `Node.js 20 is deprecated`，且 `Analyze & Test` 成功。
- **MV-2（`release.yml`）**：下一次會建置 prod Android 的正式 release tag（`prod-v*`、`prod-android-v*`，可加 `rc/` 前綴）觸發的 run 中，Annotations 只剩 macOS arm64 的 capacity notice；`Upload to Google Play Internal Testing (prod)` 成功，且新版本出現在 Google Play Console 的 **internal testing** 軌道（不是 production）。不為驗證另外推 tag，搭下一次 release 驗證即可。
- **MV-3（`android-tag-build.yml`）**：此 workflow 沒有任何執行紀錄；依 OQ-2 決議只做靜態驗證（AC-1 至 AC-6），不手動觸發。下一次推送 `rc/android-*` tag 即為首次實測。

---

## 4. 範圍邊界

### 4.1 In Scope

- `.github/workflows/release.yml`：`actions/checkout`、`actions/setup-java` 的版本，`track` → `tracks`
- `.github/workflows/android-tag-build.yml`：`actions/checkout`、`actions/setup-java`、`actions/upload-artifact` 的版本
- `.github/workflows/pr-check.yml`：`actions/checkout` 的版本

### 4.2 Out of Scope

1. **不改建置、簽章、上傳邏輯**：步驟、條件、secrets、`flutter-version`、Fastlane 一律不動。
2. **不改 runner**：macOS arm64 的 notice 只是 GitHub 的容量提示，`runs-on: macos-15` 維持不變。
3. **不改 `website.yml`**：已是 `node24`。
4. **不動已是 `node24` 的第三方 action**：`subosito/flutter-action@v2`、`ruby/setup-ruby@v1`、`r0adkll/upload-google-play@v1` 的 ref 維持原樣。
5. **不導入 commit SHA pinning 或 Dependabot `github-actions` 設定**：需要時另案處理。
6. **不於本 PR 修改 `docs/brainstorm/` 進度**：依流程於 STAGE 6 同步。

---

## 5. 受影響檔案

| 檔案（repo 根目錄） | 異動方式 |
| :--- | :--- |
| `.github/workflows/release.yml` | 手改 2 個 `uses:` 版本與 1 個 key |
| `.github/workflows/android-tag-build.yml` | 手改 3 個 `uses:` 版本 |
| `.github/workflows/pr-check.yml` | 手改 1 個 `uses:` 版本 |

---

## 6. 風險

| 風險 | 對策 |
| :--- | :--- |
| 同時保留 `track` 與加上 `tracks` 會讓上傳步驟直接失敗 | AC-3 要求以 rename 方式處理，`track:` 必須移除 |
| 新 major 的輸入名稱變更導致設定靜默失效 | AC-4 逐一比對新版 `action.yml` 的 `inputs` |
| `setup-java@v6` 改了 cache key 組成，首次執行會 Gradle cache miss 一次 | OQ-1 決議 A，接受此風險。STAGE 0b 實查：Actions cache 依 ref 隔離，每個 release tag 都是新 ref，run `49609159346` 已是 `gradle cache is not found`，因此對 `release.yml` 實際影響為零（見計畫 R-2） |
| `release.yml` 只能靠真實 prod release 驗證（上傳步驟只在 prod Android tag 執行） | MV-2 搭下一次 release 驗證；靜態部分由 AC 覆蓋 |
| 浮動 tag（`@v1`、`@v2`）日後可能被上游改指 | 這是既有行為，不是本變更引入；SHA pinning 列為 Out of Scope |
| `android-tag-build.yml` 從未執行，升級後的實際行為沒有 baseline 可比 | 依 OQ-2 決議只做靜態驗證；下一次推送 `rc/android-*` tag 即為首次實測，失敗時只修 `android-tag-build.yml` 這一個檔（先將 `setup-java` 降回 `@v5`，仍失敗再單獨還原該檔），不 revert 整個 commit |

---

## 7. 開放問題

- **OQ-1：目標 major 版本**。兩種做法 diff 大小相同，都能清除所有警告：
  - **A. 升到最新 major（建議）**：`actions/checkout@v7`、`actions/setup-java@v6`、`actions/upload-artifact@v7`。下次被迫升級的時間最晚；§1.1 已確認 v6／v7 的變更不影響本專案用法。缺點：與 `website.yml` 的 `checkout@v5` 不一致（兩者都是 `node24`，不影響功能）；`setup-java@v6` 首次執行會 cache miss 一次。
  - **B. 升到最低的 `node24` major**：`actions/checkout@v5`（與 `website.yml` 一致）、`actions/setup-java@v5`（照 warning 字面建議）、`actions/upload-artifact@v6`。行為差異最小，但 v5／v6 已不是最新 major，`setup-java@v4` 的前例顯示舊 major 之後也會被標為棄用。
  - **決議：A**（2026-12-17 使用者確認）。目標版本為 `actions/checkout@v7`、`actions/setup-java@v6`、`actions/upload-artifact@v7`。
- **OQ-2：`android-tag-build.yml` 要不要手動觸發驗證**。這個 workflow 從未執行過。手動 `workflow_dispatch`（`deploy_to_firebase: false`）會跑到 checkout、setup-java、setup-ruby、upload-artifact，但會跳過 APK 建置，所以 `upload-artifact` 只會回報找不到檔案。建議只做靜態驗證（AC-1 至 AC-6）。
  - **決議：只做靜態驗證**（2026-12-17 使用者確認）。不手動執行 `workflow_dispatch`，以 AC-1 至 AC-6 驗收；實際行為留待下一次 `rc/android-*` tag。
