# 實作計畫：CI workflow 改用 Node 24 actions 並清除棄用警告

> **給執行者（For agentic workers）：** 本計畫於 STAGE 1 依遠端 `main` 建立的獨立 worktree 內執行。全案只有 1 個任務（`total_tasks = 1`）：在 3 個 workflow 檔中改 7 行字串，不涉及程式碼或公共 API。任務分級與執行方式的取捨見 §1 D-3 與 §7。步驟以核取方塊（`- [ ]`）追蹤。

- **建立日期**：2026-12-17
- **對應規格**：[`docs/features/2026-12-17-ci-actions-node24-deprecations.md`](../features/2026-12-17-ci-actions-node24-deprecations.md)
- **狀態**：已確認（STAGE 0b，plan-verifier 初審 READY，2026-12-17 使用者確認）

**Goal：** `release.yml`、`android-tag-build.yml`、`pr-check.yml` 只使用 `runs.using: node24` 的 action，並將 `r0adkll/upload-google-play` 的 `track` 改為 `tracks`，讓 release 與 PR check 的 Annotations 不再出現棄用警告。

**Architecture：** 純設定字串變更。只改 6 個 `uses:` 的 major 版本與 1 個 `with:` key，不動步驟、條件、secrets、runner、`flutter-version` 與 Fastlane。

**Tech Stack：** GitHub Actions（`actions/checkout@v7`、`actions/setup-java@v6`、`actions/upload-artifact@v7`、`r0adkll/upload-google-play@v1`）、`gh` CLI（唯讀 `gh api`）、Ruby `yaml`（語法檢查）。

## Global Constraints

- 所有修改都在 STAGE 1 的新 worktree 內進行。3 個 workflow 檔位於 **repo 根目錄**的 `.github/workflows/`（Flutter 專案在 `flutter_restaruant/flutter_restaruant/`）。所有指令先執行 `cd "$(git rev-parse --show-toplevel)"`。
- 基線：遠端 `main` @ `1de837d7`。STAGE 0b 已實查，三個 workflow 檔在遠端 `main` 與 `HEAD` `a681ffc6` 之間沒有差異（`git diff --quiet new-main/main HEAD -- .github/workflows` 結束碼 0），所以 §2 的行號在 worktree 內有效。
- 只改 §2 列出的 7 行；`website.yml` 與其他檔案一律不動（規格 AC-6）。
- `track` 必須以 **rename** 方式改成 `tracks`。不得同時保留兩個 key，否則 `r0adkll/upload-google-play@v1` 會直接 reject（`src/input-validation.ts` `validateTracks`）。
- 依 OQ-2 決議，**不觸發任何 workflow**：不推 tag，也不執行 `workflow_dispatch`。`gh api` 只用 GET。
- 本機 shell 為 zsh，且 `set` builtin 被 alias 掉：驗證指令不得使用 `set -e`、`set -o pipefail` 等寫法。
- 需要逐字證據的 `grep`、`git status`、`git diff` 一律加 `rtk proxy` 前綴，因為環境層會把一般輸出壓縮成摘要（STAGE 0b 實測：`rtk proxy` 會保留原文與結束碼）。
- 3b–3e 的 Ruby 腳本需要 Ruby ≥ 2.7（3b 用到 `Enumerable#filter_map`）。執行前先跑 `ruby -v` 確認；STAGE 0b 本機為 3.2.11。

---

## 1. 設計決策（Trade-offs）

### D-1：目標 major 版本（規格 OQ-1，**決議：A**）

| 方向 | 版本 | 優點 | 缺點 | 結論 |
|---|---|---|---|---|
| **A：最新 major** | `checkout@v7`、`setup-java@v6`、`upload-artifact@v7` | 下次被迫升級的時間最晚；`setup-java` README 已寫明「v1 到 v4 已棄用，請升級到 v6」 | 與 `website.yml` 的 `checkout@v5` 不一致（兩者都是 `node24`）；`setup-java@v6` 改了 cache key（實際影響見 R-2） | **採用**（使用者 2026-12-17 決議） |
| B：最低 `node24` major | `checkout@v5`、`setup-java@v5`、`upload-artifact@v6` | 行為差異最小；與 `website.yml` 一致 | 已不是最新 major，`setup-java@v4` 的前例顯示舊 major 之後也會被標為棄用 | 不採用 |

STAGE 0b 以 `gh api` 唯讀查證（2026-12-17）：

| 參照 | 指向的 commit | `runs.using` | 本專案使用的 inputs（皆存在且無 `deprecationMessage`） |
|---|---|---|---|
| `actions/checkout@v7` | `3d3c42e5` | `node24` | `ref`、`persist-credentials` |
| `actions/setup-java@v6` | `d1374f8a` | `node24` | `distribution`、`java-version`、`cache` |
| `actions/upload-artifact@v7` | `cf430e03` | `node24` | `name`、`path`、`retention-days` |
| `r0adkll/upload-google-play@v1` | `e738b9dd` | `node24` | `tracks`（另有 `serviceAccountJsonPlainText`、`packageName`、`releaseFiles`、`status`） |
| `subosito/flutter-action@v2`（不改） | `65e58227` | `composite` → 內部只有 `actions/cache@v5`（`node24`） | — |
| `ruby/setup-ruby@v1`（不改） | `d04e0ade` | `node24` | — |

### D-2：`track` 的處理方式

| 方向 | 結果 | 結論 |
|---|---|---|
| **A：把 `track: internal` 改名為 `tracks: internal`** | `main.ts` 以 `split(',').filter(x => x !== '')` 解析成 `['internal']`；不再出現 warning；與現行行為相同 | **採用** |
| B：保留 `track`，另外加上 `tracks` | `validateTracks` 直接 reject（`Cannot set both 'track' and 'tracks'`），上傳步驟失敗 | 不採用 |
| C：不改 | warning 仍在；上游移除 `track` 後會落到預設值 `['production']`，搭配 `status: completed` 就會直接發布到正式軌道 | 不採用 |

### D-3：任務切分與執行方式

全案只改 7 行，每行的舊值與新值都已在 §2 寫明。依 `delegation-and-parallel.md`，派發煞車要求「僅觸及單一檔案」，本案觸及 3 個檔案，**不符合字面門檻**。

| 方向 | 優點 | 缺點 | 結論 |
|---|---|---|---|
| **A：1 個任務 `[快/便宜]`，建議主進程原地執行（§7 方式 1）** | 一次修改、一次驗證、一次暫停；7 行字串替換不值得冷啟動一個 subagent（30–60 秒加數萬 token） | 主進程原地執行偏離了派發煞車「單一檔案」的字面條件，需要使用者在 0b 暫停點同意 | **採用**。分級標 `[快/便宜]`，因為分級表中最接近的是「規格完整、機械性」那一列 |
| B：依檔案拆成 3 個 `[原地修改]` 任務 | 每個任務都符合派發煞車的字面條件 | 7 行改動要走 3 輪 commit／暫停；AC-2、AC-6 是跨檔驗證，仍需在最後統一跑 | 不採用 |
| C：1 個任務，派 `implementer` 加 `verifier` | 完全照標準委派契約 | 委派成本遠高於改動本身 | 列為 §7 方式 2，供使用者選擇 |

---

## 2. 檔案異動清單（old → new）

路徑相對於 repo 根目錄。STAGE 0b 已用 `rtk proxy grep -nE` 確認現行行號與內容（縮排照錄）：

| # | 檔案:行 | 舊 | 新 |
|---|---|---|---|
| 1 | `.github/workflows/release.yml:33` | `        uses: actions/checkout@v4` | `        uses: actions/checkout@v7` |
| 2 | `.github/workflows/release.yml:149` | `        uses: actions/setup-java@v4` | `        uses: actions/setup-java@v6` |
| 3 | `.github/workflows/release.yml:213` | `          track: internal` | `          tracks: internal` |
| 4 | `.github/workflows/android-tag-build.yml:30` | `        uses: actions/checkout@v4` | `        uses: actions/checkout@v7` |
| 5 | `.github/workflows/android-tag-build.yml:33` | `        uses: actions/setup-java@v4` | `        uses: actions/setup-java@v6` |
| 6 | `.github/workflows/android-tag-build.yml:134` | `        uses: actions/upload-artifact@v4` | `        uses: actions/upload-artifact@v7` |
| 7 | `.github/workflows/pr-check.yml:28` | `        uses: actions/checkout@v4` | `        uses: actions/checkout@v7` |

每個舊字串在各自的檔案內都只出現一次，可直接用 Edit 工具做唯一字串替換。行數不增不減。

---

## 3. 任務

> `total_tasks = 1`，預估 3–5 分鐘。沒有可並行的單元。

### Task 1：升級 3 個 workflow 的 action major 版本，並把 `track` 改為 `tracks` `[快/便宜]`

> 分級理由：觸及 3 個檔案，共改 7 行字串，規格完整而且是機械性改動；不涉及程式碼、測試或公共 API。執行方式見 D-3 與 §7。

**Files:**
- Modify：`.github/workflows/release.yml:33,149,213`
- Modify：`.github/workflows/android-tag-build.yml:30,33,134`
- Modify：`.github/workflows/pr-check.yml:28`
- Read-only：`.github/workflows/website.yml`

- [ ] **Step 1：基線**

```bash
cd "$(git rev-parse --show-toplevel)"
git rev-parse HEAD
rtk proxy git status --short
rtk proxy grep -nE 'actions/(checkout|setup-java|upload-artifact)@|^[[:space:]]+tracks?:' \
  .github/workflows/release.yml .github/workflows/android-tag-build.yml .github/workflows/pr-check.yml
```

預期：
- 把 `git rev-parse HEAD` 印出的完整 SHA 記下來，下文稱 `<BASE_SHA>`（回滾用）。不要存成 shell 變數，因為它不會在不同的 Bash 呼叫之間保留。
- `git status --short` 是空的（規格與計畫已在 STAGE 1 commit）。
- grep 的輸出必須與下列 7 行完全一致，否則停下回報（代表行號漂移，§2 必須先更新）：

```
.github/workflows/release.yml:33:        uses: actions/checkout@v4
.github/workflows/release.yml:149:        uses: actions/setup-java@v4
.github/workflows/release.yml:213:          track: internal
.github/workflows/android-tag-build.yml:30:        uses: actions/checkout@v4
.github/workflows/android-tag-build.yml:33:        uses: actions/setup-java@v4
.github/workflows/android-tag-build.yml:134:        uses: actions/upload-artifact@v4
.github/workflows/pr-check.yml:28:        uses: actions/checkout@v4
```

- [ ] **Step 2：修改**

依 §2 逐列替換 7 處，只換版本字串與 `track` → `tracks`，保留原縮排，其他內容不動。

- [ ] **Step 3：驗證（對應規格 AC-1 至 AC-6）**

以下全部在 repo 根目錄執行，每一段都要符合預期才算通過。

**3a. AC-2：舊版參照清零，新版落在原行號**

```bash
rtk proxy grep -nE 'actions/(checkout|setup-java|upload-artifact)@v4|actions/upload-artifact@v5' \
  .github/workflows/{release,android-tag-build,pr-check}.yml; echo "rc=$?"
rtk proxy grep -nE 'actions/(checkout|setup-java|upload-artifact)@|^[[:space:]]+tracks?:' \
  .github/workflows/release.yml .github/workflows/android-tag-build.yml .github/workflows/pr-check.yml
```

預期：第一段沒有任何輸出，且印出 `rc=1`。第二段為 7 行，行號與 Step 1 相同，內容依序是 `checkout@v7`、`setup-java@v6`、`tracks: internal`、`checkout@v7`、`setup-java@v6`、`upload-artifact@v7`、`checkout@v7`。

**3b. AC-1：每個 `uses:` 都是 `node24`（composite 展開一層）**

```bash
using() { local y; y=$(gh api -H "Accept: application/vnd.github.raw" "repos/${1%@*}/contents/action.yml?ref=${1#*@}" 2>/dev/null) || y=$(gh api -H "Accept: application/vnd.github.raw" "repos/${1%@*}/contents/action.yaml?ref=${1#*@}"); printf '%s\n' "$y" | ruby -ryaml -e 'r = YAML.load($stdin.read)["runs"]; puts [ARGV[0], r["using"], *(r["steps"] || []).filter_map { |s| s["uses"] }.uniq].join(" ")' "$1"; }
for ref in $(rtk proxy grep -hoE 'uses: *[^ ]+' .github/workflows/{release,android-tag-build,pr-check}.yml | awk '{print $2}' | sort -u) actions/cache@v5; do using "$ref"; done
```

> `using()` 先讀 `action.yml`，失敗時改讀 `action.yaml`（`subosito/flutter-action` 用的是後者）。`gh api` 在 404 時會把錯誤 JSON 印到 stdout，所以必須先把結果存進變數，不可直接 pipe。

預期（STAGE 0b 已對目標 ref 實跑）：

```
actions/checkout@v7 node24
actions/setup-java@v6 node24
actions/upload-artifact@v7 node24
r0adkll/upload-google-play@v1 node24
ruby/setup-ruby@v1 node24
subosito/flutter-action@v2 composite actions/cache@v5
actions/cache@v5 node24
```

通過條件：第二欄沒有 `node20`。若 `composite` 那一行列出 `actions/cache@v5` 以外的 action，將它補進 `for` 迴圈尾端再跑一次。

**3c. AC-4：既有 inputs 在新版仍有效**

```bash
chk() { gh api -H "Accept: application/vnd.github.raw" "repos/${1%@*}/contents/action.yml?ref=${1#*@}" | ruby -ryaml -e 'i = YAML.load($stdin.read)["inputs"]; ARGV[1..].each { |k| puts "#{ARGV[0]} #{k}: #{!i.key?(k) ? "MISSING" : i[k]["deprecationMessage"] ? "DEPRECATED" : "ok"}" }' "$@"; }
chk actions/setup-java@v6 distribution java-version cache
chk actions/checkout@v7 ref persist-credentials
chk actions/upload-artifact@v7 name path retention-days
chk r0adkll/upload-google-play@v1 tracks
```

預期：8 + 1 行，結尾全是 `: ok`，沒有 `MISSING` 或 `DEPRECATED`。

**3d. AC-3：`tracks` 取代 `track`，其餘 `with:` 不變**

```bash
ruby -ryaml -e 'w = YAML.load_file(ARGV[0])["jobs"]["release"]["steps"].find { |s| s["name"] == "Upload to Google Play Internal Testing (prod)" }["with"]; p w.keys; p w.values_at("tracks", "status", "packageName", "releaseFiles")' .github/workflows/release.yml
```

預期：

```
["serviceAccountJsonPlainText", "packageName", "releaseFiles", "tracks", "status"]
["internal", "completed", "com.yomi.flutter_restaruant", "flutter_restaruant/flutter_restaruant/build/app/outputs/bundle/release/*.aab"]
```

鍵列表中不得出現 `track`（基線是 `[..., "track", "status"]`）。`serviceAccountJsonPlainText` 的值由 3f 的 diff 範圍檢查保證不變。

**3e. AC-5：YAML 合法**

```bash
ruby -ryaml -e 'ARGV.each { |f| YAML.load_file(f) }' .github/workflows/release.yml .github/workflows/android-tag-build.yml .github/workflows/pr-check.yml; echo "rc=$?"
```

預期：`rc=0`。

**3f. AC-6：沒有計畫外的變動**

```bash
rtk proxy git status --short
rtk proxy git diff --numstat
rtk proxy git diff --quiet -- .github/workflows/website.yml && echo WEBSITE_UNCHANGED
rtk proxy git diff -U0 -- .github/workflows | rtk proxy grep -E '^[-+][[:space:]]' | sed -E 's/^([-+])[[:space:]]+/\1 /'
```

預期：

```
 M .github/workflows/android-tag-build.yml
 M .github/workflows/pr-check.yml
 M .github/workflows/release.yml
3	3	.github/workflows/android-tag-build.yml
1	1	.github/workflows/pr-check.yml
3	3	.github/workflows/release.yml
WEBSITE_UNCHANGED
- uses: actions/checkout@v4
+ uses: actions/checkout@v7
- uses: actions/setup-java@v4
+ uses: actions/setup-java@v6
- uses: actions/upload-artifact@v4
+ uses: actions/upload-artifact@v7
- uses: actions/checkout@v4
+ uses: actions/checkout@v7
- uses: actions/checkout@v4
+ uses: actions/checkout@v7
- uses: actions/setup-java@v4
+ uses: actions/setup-java@v6
- track: internal
+ tracks: internal
```

`git status --short` 必須恰好是這 3 行 ` M`：`git diff` 看不到 untracked 檔，要靠這一段攔下。`--numstat` 也只能有這 3 行（`.claude/settings.local.json` 已被使用者全域 gitignore 排除，不會出現）。

- [ ] **Step 4：提交**

呼叫 `gen-commit`（預期分組見 §4）。本任務不動 `flutter_restaruant/flutter_restaruant/` 下的任何檔案，所以不需要跑 `flutter analyze`／`flutter test`；這兩項由 MV-1 的 PR Check 在 CI 上執行。

- **回滾**：commit 前執行 `git checkout -- .github/workflows/release.yml .github/workflows/android-tag-build.yml .github/workflows/pr-check.yml`（只還原本任務的 3 個檔案）；commit 後、push 前執行 `git reset --hard <BASE_SHA>`（填入 Step 1 記下的 SHA 字面值）；已 push 則用 `git revert <sha>`。

---

## 4. Commit 規劃（交 `gen-commit` 執行）

`release.yml` 同時含兩種意圖，依 `gen-commit` 的「單檔多意圖」規則預期拆成：

1. `ci: upgrade GitHub Actions to Node 24 majors`：§2 第 1、2、4、5、6、7 列
2. `ci(release): migrate upload-google-play track to tracks`：§2 第 3 列

規格與本計畫兩份文件依 `branch-worktree-rules.md` 步驟 5，在 STAGE 1 建好 worktree 後先 commit（`docs(...)`）。實際分組以 `gen-commit` 依 diff 判斷為準。

---

## 5. 驗收對照

| 規格條目 | 驗證位置 |
|---|---|
| AC-1 | T1 Step 3b |
| AC-2 | T1 Step 3a |
| AC-3 | T1 Step 3d（另由 3f 的 diff 範圍佐證其餘鍵值未變） |
| AC-4 | T1 Step 3c |
| AC-5 | T1 Step 3e |
| AC-6 | T1 Step 3f |
| MV-1 | STAGE 4：本 PR 觸發的 `PR Check` 沒有 `Node.js 20 is deprecated`，且 `Analyze & Test` 成功 |
| MV-2 | 下一次 prod Android release tag：Annotations 只剩 macOS capacity notice，AAB 出現在 Play Console 的 **internal testing** 軌道 |
| MV-3 | 依 OQ-2 決議只做靜態驗證（AC-1 至 AC-6）；下一次 `rc/android-*` tag 即為首次實測 |
| 後續事項（必做） | STAGE 4 的 PR 描述列出 R-9（`release.yml` 距離 60 分鐘逾時的餘裕不足），並建議另開 issue |

---

## 6. 風險

| # | 風險 | 證據 | 對策 |
|---|---|---|---|
| R-1 | 同時保留 `track` 與 `tracks` 會讓上傳步驟失敗 | `validateTracks` 遇到兩者並存時直接 reject | 以 rename 處理；3d 與 3f 驗證 `track` 已不存在 |
| R-2 | `setup-java@v6` 的 Gradle cache key 加入 `**/gradle.properties`，首次執行會 cache miss | `release.yml` **每次都已經是 miss**：Actions cache 依 ref 隔離，每個 release tag 都是新 ref，而 `main` 上的 `pr-check.yml` 不使用 setup-java，所以沒有可共用的 cache。run `49609159346` 的 log 為 `gradle cache is not found`，現存 cache 也只掛在 `refs/tags/rc/prod-v2.6.0+42` 底下 | 對 `release.yml` 沒有實際影響；`android-tag-build.yml` 沒有基線。不需處理 |
| R-3 | `checkout@v6` 起 credentials 改存到 `$RUNNER_TEMP` 的獨立檔 | 三個檔案沒有任何 `git push`／`commit`／`tag`／`fetch` 步驟；`android/fastlane/Fastfile` 的 lanes 只有 `flutter`、`gradle`、`firebase_app_distribution`，沒有 git action；`pubspec.yaml` 沒有 `git:` 依賴；repo 沒有 `.gitmodules`；也沒有 Docker container action，所以 v2.329.0 runner 的需求不適用（且皆為 GitHub-hosted runner） | 不需處理。`pr-check.yml` 原本就是 `persist-credentials: false`；`release.yml`、`android-tag-build.yml` 維持預設值 `true`，行為不變 |
| R-4 | `checkout@v7` 拒絕在 `pull_request_target`／`workflow_run` 下 checkout fork PR | `pr-check.yml` 用的是 `pull_request`，其他兩個用 `push` tag 與 `workflow_dispatch` | 不受影響 |
| R-5 | `setup-java@v6` 的 Zulu 改用 Azul Metadata API，並新增 checksum 驗證；`android-tag-build.yml` 從未執行過 | 依 OQ-2 決議只做靜態驗證 | 下一次 `rc/android-*` tag 即為首次實測。失敗時只修這一個檔案，不要 revert 整個 commit，否則會連帶退回 `release.yml`、`pr-check.yml`：若問題出在 setup-java，優先只把該檔的 `setup-java` 降到 `@v5`（仍是 `node24`）；否則以 `git checkout <BASE_SHA> -- .github/workflows/android-tag-build.yml` 只還原這一個檔案 |
| R-6 | `setup-java@v6` 在設定 `cache` 時會自動快取 JDK，增加 cache 用量 | repo 的 Actions cache 已用 10.71 GB（11 筆），超過 10 GB 上限，目前靠 LRU 淘汰。`release.yml` 在 macos-15 上是從 runner tool-cache 解析 Temurin 17（log 第 264 行 `Resolved Java 17.0.21+100000002 from tool-cache`）。STAGE 0b 已用 `gh api` 讀 `actions/setup-java@v6`（`d1374f8a`）原始碼驗證：`src/distributions/base-installer.ts` 的 `setupJava()` 在 tool-cache 命中時只印出 L196 的 `Resolved Java ... from tool-cache` 就結束（Temurin 沒有覆寫 `requiresRemoteResolution()`，基底類別在 L360–362 回傳 `false`）；`registerJdk()`（L261–262）只會在 `downloadTool()`（L239）之後呼叫，而 post step 的 `saveJdkCaches()`（`src/jdk-cache.ts`）只上傳已 register 的項目，所以 `release.yml` 不會產生 JDK cache；`android-tag-build.yml` 的 Zulu 需要下載，會多一筆 JDK cache | 只會讓 LRU 淘汰更頻繁，不影響正確性。若要關閉須加上 `cache-jdk: false`，那會超出 AC-6 的範圍，不在本案處理 |
| R-7 | `setup-java@v6` 預設關閉 Java problem matcher | v6 README | 只是少了 annotations，不影響建置結果 |
| R-8 | `upload-artifact@v7` 新增 `archive` 參數 | 預設 `true`，維持壓縮上傳；`if-no-files-found` 預設仍為 `warn`；沒有任何 `download-artifact` 使用這個 artifact | 不受影響 |
| R-9（既有問題，不在本案範圍） | `release.yml` 已逼近 `timeout-minutes: 60` | run `49609159346` 共跑 58 分 24 秒。Play／TestFlight 上傳在 19:39:11 已完成，之後的 post step 存 cache 又花了 138 秒（`Post Setup Flutter` 59 秒、`Post Setup Java` 79 秒）。若在 post step 逾時，上傳其實已成功，但 job 會被標成失敗 | 本案不會讓 post step 明顯變長（v6 只是把 Gradle wrapper 拆成另一筆 cache，JDK 來自 tool-cache）。**必做後續事項**：STAGE 4 的 PR 描述必須列出此問題，並建議另開 issue 處理（例如調高 timeout，或讓 tag 執行時只讀不寫 cache）。本案不修 |

---

## 7. 可選執行方式（Execution Options）

1. **主進程原地執行（推薦）**：STAGE 1 建好 worktree 並 commit 規劃文件後，由主進程依 Task 1 的 Step 1–4 直接修改與驗證，不派發 `implementer`／`verifier`；之後由 STAGE 3 的 `reviewer` 做獨立審查。這偏離了派發煞車「單一檔案」的字面條件（見 D-3），需要使用者在 0b 暫停點同意。
2. **Subagent-driven（照標準委派契約）**：派 `implementer`（快/便宜）執行 Task 1，完成後由 `verifier` 做兩階段驗收（spec compliance → code quality）。可靠度與方式 1 相同，但多一輪 subagent 冷啟動。
3. **獨立乾淨 session（parallel session）**：STAGE 1 建好 worktree 後另開 session，以 `executing-plans` skill 照本計畫逐步執行。適合主 session 的 context 已偏高時使用。
