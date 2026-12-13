# 實作計畫：套用 Firestore SDK 安全更新（eMudhra 中繼 CA 事件）

> **給執行者（For agentic workers）：** 本計畫於 STAGE 1 依 `origin/main` 建立的獨立 worktree 內執行。3 個任務都觸及多於一個檔案，**不符合派發煞車門檻**（單檔 ≤ 20 行），依 `delegation-and-parallel.md` 分級表委派 `implementer` 實作，每個任務完成後由 `verifier` 做兩階段驗收（spec compliance → code quality）。分級見 §3 各任務標註。任務有先後相依，序列執行。每個任務結束即以 `gen-commit` 提交。步驟以核取方塊（`- [ ]`）追蹤。

- **建立日期**：2026-12-13
- **對應規格**：[`docs/features/2026-12-13-firestore-emudhra-ca-patch.md`](../features/2026-12-13-firestore-emudhra-ca-patch.md)
- **狀態**：✅ READY（STAGE 0b，修訂版 1 已通過獨立 `plan-verifier` 複審，待確認）

**Goal：** 讓 `pubspec.lock` 中所有 FlutterFire 插件與 4 份 SPM `Package.resolved` 都落在修補後的 `firebase-ios-sdk 12.19.3`，並讓 Flutter 最低需求、CI 與 README 一致升到 `3.47.8`。

**Architecture：** 純版本變更。不改 `lib/`、`test/`、原生專案設定（`project.pbxproj`、`Podfile`、`Info.plist`）。

**Tech Stack：** Flutter `3.47.8`（內含 Dart `3.13.7`）、`pubspec.yaml`／`pubspec.lock`、Swift Package Manager `Package.resolved`、GitHub Actions。

## Global Constraints

- 所有修改在 STAGE 1 新 worktree 內進行。
- `environment.sdk` **維持** `'>=3.10.1 <4.0.0'`（OQ-1 定案，見 §1 D-1）。
- 不執行 `flutter pub upgrade`；只改 §2 列出的約束後執行 `flutter pub get`。
- `pubspec.lock` 檔尾 `sdks:`：`dart` 維持 `">=3.13.0 <4.0.0"`；`flutter` 由 `">=3.47.0"` 變為 `">=3.47.8"`，這是本案唯一允許的下限上調。
- 不動 `version: 2.5.0+41`（規格 §4.2-1）。
- `.claude/settings.local.json` 為流程用本地檔，不得 commit。
- Flutter 指令一律使用 `3.47.8`：本機路徑 `/home/claude/sdk/flutter/bin`，執行前 `export PATH=/home/claude/sdk/flutter/bin:$PATH`，並以 `flutter --version` 確認。
- 每個任務以 `gen-commit` 提交後才開始下一個任務；回滾以 commit 為單位，不使用會波及其他任務的 `git checkout --`。

---

## 1. 設計決策（Trade-offs）

### D-1：Dart `environment.sdk` 是否一併調高（OQ-1）

| 方向 | 優點 | 缺點 | 結論 |
|---|---|---|---|
| **A：只調 `environment.flutter` 到 `>=3.47.8`** | 官方指引要求 Android／Windows／Linux 上的 Flutter App 使用 Flutter 3.47.8 以上（內含 Dart 3.13.7），調高 Flutter 下限即同時滿足 Dart 版本要求；不改 language version，`flutter analyze` 維持零問題（PR #204 的 `5f2bd2e` 已實證：analyze 0 issue、765 tests 全綠） | `environment.sdk` 數字看起來比實際需求低 | **採用** |
| **B：`environment.sdk` 也調到 `>=3.13.7`** | 數字與官方指引字面一致 | 會把 package language version 升到 3.13；前次 session 觀測 `flutter analyze` 出現 56 個 issue（重現：`environment.sdk` 改 `'>=3.13.7 <4.0.0'` 後 `flutter pub get && flutter analyze`），等於夾帶一批與安全修補無關的 lint 修正，違反 YAGNI | 不採用 |

README 的 Dart 版本是「要安裝的工具版本」，不是 language version：`pubspec.lock` 已要求 Dart `>=3.13.0`，Flutter 3.47.8 內含 Dart 3.13.7，因此 README 的 Dart 數字改為 `3.13.7`（符合規格 AC-4），`environment.sdk` 仍維持不動。

### D-2：其他 FlutterFire 插件的版本約束

`pubspec.lock` 經 `flutter pub get` 已會自然解析到新版，但 `^6.5.6` 這類舊下限仍允許日後解析回釘 `12.19.0` 的舊版（例：`firebase_auth 6.7.0`），與 `cloud_firestore 6.10.2` 的 `12.19.3` 衝突導致 SPM 解析失敗。**把 7 個有原生 iOS 程式碼且釘 `firebase-ios-sdk` 的插件下限都調到釘 `12.19.3` 的版本**，讓約束本身保證一致，不依賴 lock 檔巧合。

已實查（pub cache，`ios/<plugin>/Package.swift` 的 `firebaseSdkVersion`）：

| 插件 | 新下限 | 釘的 iOS SDK |
|---|---|---|
| `cloud_firestore` | `^6.10.2` | `12.19.3` |
| `firebase_core` | `^4.15.2` | `12.19.3` |
| `firebase_auth` | `^6.7.1` | `12.19.3` |
| `firebase_messaging` | `^16.7.1` | `12.19.3` |
| `firebase_analytics` | `^12.6.1` | `12.19.3` |
| `firebase_app_check` | `^0.4.9` | `12.19.3` |
| `firebase_remote_config` | `^6.7.1` | `12.19.3` |

`firebase_ai 4.0.0` 的 `Package.swift` 不依賴 `firebase-ios-sdk`（實查無 `.package(url:)`），不需改。`macos/` 下各插件新版的 `Package.swift` 同樣釘 `12.19.3`。

### D-3：`Package.resolved` 更新方式（OQ-2）

| 方向 | 優點 | 缺點 | 結論 |
|---|---|---|---|
| **A：手改 4 份檔案的 `firebase-ios-sdk` pin（revision + version）** | 本機為 Linux 無 Xcode，唯一可行；diff 最小、可逐字核對 | 需人工保證 revision 正確、相依範圍仍滿足 | **採用**，並以 `git ls-remote` 核對 tag、以 tag 的 `Package.swift` 核對相依範圍 |
| **B：刪掉 `Package.resolved` 交給 Xcode 重新解析** | 由工具產生 | 本機做不到；且會連帶浮動其他套件版本 | 不採用 |

已實查 `firebase-ios-sdk` 12.19.0 → 12.19.3 的 `Package.swift` 差異：`firebaseVersion`、`FirebaseAnalytics` 與 `FirestoreInternal` 二進位 zip URL／checksum（不在 `Package.resolved` 內）、`GoogleAppMeasurement` 需求改為 `"12.19.2" ..< "12.20.0"`。4 份 `Package.resolved` 現已釘 `GoogleAppMeasurement 12.19.2`，滿足新範圍，**只需改 `firebase-ios-sdk` 一個 pin**。

---

## 2. 檔案異動清單

| 檔案 | 任務 | 變更 |
|---|---|---|
| `pubspec.yaml` `environment:` | T1 | `flutter: '>=3.44.1'` → `'>=3.47.8'` |
| `.github/workflows/pr-check.yml:36`、`android-tag-build.yml:42`、`release.yml:158`（repo 根目錄） | T1 | `flutter-version: '3.44.1'` → `'3.47.8'` |
| `README.md`、`README-tw.md`（L70、L86–87） | T1 | Flutter `3.44.1` → `3.47.8`；Dart `3.10.1` → `3.13.7`（工具版本，見 D-1） |
| `pubspec.yaml` `dependencies:` | T2 | §D-2 表中 7 個插件下限 |
| `pubspec.lock` | T2 | `flutter pub get` 產生 |
| `ios/Runner.xcworkspace/xcshareddata/swiftpm/Package.resolved` 等 4 份 | T3 | `firebase-ios-sdk` revision `27eaab39…` → `42cf1417…`，version `12.19.0` → `12.19.3` |

---

## 3. 任務

> `total_tasks = 3`。T2 的 `flutter pub get` 依賴 T1 的 Flutter 下限（`pubspec.lock` 的 `sdks.flutter` 由此而來），T3 的 pin 依賴 T2 解析出的插件版本，故序列執行。每個任務：implementer 實作 → 跑 `flutter analyze`／`flutter test` → `gen-commit` 提交 → verifier 兩階段驗收 → 暫停等維護者確認。`gen-commit` 拆出多個 commit 時，影響 Dart 端的 commit（`pubspec.yaml`／`pubspec.lock`）須能獨立通過 analyze／test（逐 commit `git checkout <sha>` 驗證後切回工作分支）；只動 CI、README、`Package.resolved` 的 commit 不需另跑。verifier 退件時，以追加修正 commit 處理，不改寫已提交歷史。

### Task 1：Flutter 工具鏈下限升到 3.47.8 `[標準]`

> 分級理由：觸及 7 個檔（`pubspec.yaml`、`pubspec.lock`、3 個 workflow 在 repo 根目錄、2 份 README），需要跨目錄協調，依分級表「觸及多檔」列為標準。

- [ ] **Step 1：基線**：記下 `git rev-parse HEAD`（T1 起點，回滾用）；`flutter --version` 顯示 `3.47.8`／Dart `3.13.7`；`grep -n "flutter:" pubspec.yaml`、`grep -rn "flutter-version" ../../.github/workflows/`、`grep -n "3.44.1" ../../README*.md` 記下現值。
- [ ] **Step 2：修改**：依 §2 改 `pubspec.yaml` `environment.flutter`、3 個 workflow、2 份 README（Flutter 與 Dart 兩個數字）。
- [ ] **Step 3：同步**：連網執行 `flutter pub get`（不可加 `--offline`，否則會依快取解析到其他版本）；`tail -3 pubspec.lock` 應為 `dart: ">=3.13.0 <4.0.0"`、`flutter: ">=3.47.8"`；`git diff pubspec.lock` 除 `sdks.flutter` 外無其他變動。
- [ ] **Step 4：驗證**：`grep -rn "3.44.1" ../../.github ../../README*.md pubspec.yaml` 無結果；`grep -n "3.10.1" ../../README*.md` 無結果；`flutter analyze` → `No issues found!`；`flutter test` 全綠。
- [ ] **Step 5：提交**：`gen-commit`（預期 §4 的 commit 1–3）。記下 T1 最後一個 commit 的 SHA。
- **回滾**：commit 前 `git stash`；commit 後 `git reset --hard <T1 開始前的 HEAD>`（此時尚無其他任務的變更）。

### Task 2：FlutterFire 插件升到釘 `firebase-ios-sdk 12.19.3` 的版本 `[快/便宜]`

> 分級理由：觸及 2 個檔（`pubspec.yaml` 手改 7 行、`pubspec.lock` 由指令產生），規格完整、機械性。

- [ ] **Step 1：修改**：依 §D-2 表改 `pubspec.yaml` 7 個下限（保留行尾註解）。
- [ ] **Step 2：同步**：`flutter pub get`。
- [ ] **Step 3：驗證 lock（AC-1、AC-7）**：
  - `git diff pubspec.lock` 中版本變動只出現在 `cloud_firestore*`、`firebase_*` 系列（含 `*_platform_interface`、`*_web`）；其他 `direct main`／`direct dev` 套件不變；`sdks:` 不變。
- [ ] **Step 4：驗證 iOS SDK 一致（AC-2）**：對 lock 中每個 FlutterFire 插件執行
  ```bash
  PC=${PUB_CACHE:-$HOME/.pub-cache}/hosted/pub.dev
  for p in cloud_firestore firebase_core firebase_auth firebase_messaging firebase_analytics firebase_app_check firebase_remote_config; do
    v=$(awk -v n="  $p:" '$0==n{f=1} f&&/version:/{gsub(/"/,"",$2);print $2;exit}' pubspec.lock)
    for os in ios macos; do
      grep -ho 'firebaseSdkVersion[^"]*"[0-9.]*"' "$PC/$p-$v/$os/$p/Package.swift"
    done
  done | sort | uniq -c
  ```
  預期只有一行：`14 firebaseSdkVersion: Version = "12.19.3"`。
- [ ] **Step 5：回歸**：`flutter analyze` → `No issues found!`；`flutter test` 全綠（基線 765）。
- [ ] **Step 6：提交**：`gen-commit`（預期 §4 的 commit 4）。
- **回滾**：commit 前 `git stash && flutter pub get`（只還原 T2 未提交的變更，T1 已在 commit 中）；commit 後 `git reset --hard <T1 最後 commit>` 再 `flutter pub get`。

### Task 3：4 份 `Package.resolved` 改釘 `firebase-ios-sdk 12.19.3` `[標準]`

> 分級理由：觸及 4 個檔（iOS／macOS 各 2 份），需逐檔核對 revision 與相依範圍。

- [ ] **Step 1：核對 tag**：`git ls-remote https://github.com/firebase/firebase-ios-sdk.git refs/tags/12.19.3 refs/tags/12.19.0` 應分別為 `42cf1417c51c5e3bfbae5d3ab89b778f8fdc4bb8`、`27eaab3918e0bf78711cf1abf240577176326432`。
- [ ] **Step 2：修改**：4 份檔案中 `"identity" : "firebase-ios-sdk"` 區塊的 `revision`、`version` 改為 12.19.3 的值；其他 pin 不動。
- [ ] **Step 3：驗證（AC-3）**：
  - 4 份檔案皆為合法 JSON（`python3 -m json.tool` 或 `jq .`）。
  - 4 份檔案中 `firebase-ios-sdk` 的 `revision`、`version` 皆等於 Step 1 核對的 12.19.3 tag（`42cf1417c51c5e3bfbae5d3ab89b778f8fdc4bb8`／`12.19.3`）。
  - `git diff --stat` 每份恰 2 行增 2 行刪。
  - `grep -A6 '"identity" : "googleappmeasurement"'` 版本為 `12.19.2`，落在 12.19.3 要求的 `"12.19.2" ..< "12.20.0"`。
- [ ] **Step 4：提交**：`gen-commit`（預期 §4 的 commit 5）。本任務只動原生 SPM 檔，不影響 Dart 端，analyze／test 結果沿用 T2（STAGE 3 前全案再跑一次）。
- **回滾**：commit 前 `git stash`；commit 後 `git reset --hard <T2 的 commit>`。

> **既有不一致（本案不處理）**：`ios/` 兩份 `Package.resolved` 原本就不同步（`Runner.xcworkspace` 為 `facebook-ios-sdk 18.1.1`、`swift-package-manager-google-mobile-ads 13.9.0`；`Runner.xcodeproj/project.xcworkspace` 為 `18.1.0`、`13.8.0`）。本案只改 `firebase-ios-sdk` pin，不順手對齊。STAGE 4 PR 描述須註明此點，並提醒維護者做 MV-1 時 Xcode 可能改寫這兩份檔，那些變動不要 commit 進本 PR。

---

## 4. Commit 規劃（交 `gen-commit` 執行）

依 `gen-commit`「單檔多意圖」規則，預期分組：

1. `build(env): raise Flutter floor to 3.47.8`（`pubspec.yaml` environment + `pubspec.lock` sdks）
2. `ci: build with Flutter 3.47.8`（3 個 workflow）
3. `docs(readme): update required Flutter version`
4. `build(deps): bump FlutterFire plugins for Firestore security fix`（`pubspec.yaml` dependencies + `pubspec.lock`）
5. `build(ios,macos): pin firebase-ios-sdk 12.19.3 in Package.resolved`

另：規格與本計畫兩份文件依 `branch-worktree-rules.md` 步驟 5，於 STAGE 1 建好 worktree 後先 commit（`docs(...)`）。每個任務結束即執行 `gen-commit`，對應關係：T1 → 1–3、T2 → 4、T3 → 5；實際分組以 `gen-commit` 依 diff 判斷為準。

---

## 5. 最終驗收對照

| 規格 AC | 驗證位置 |
|---|---|
| AC-1、AC-7 | T2 Step 3 |
| AC-2 | T2 Step 4 |
| AC-3 | T3 Step 3 |
| AC-4 | T1 Step 4 |
| AC-5、AC-6 | T1 Step 4、T2 Step 5（T3 不影響 Dart 端，於 STAGE 3 前再跑一次） |
| MV-1～MV-3 | STAGE 4 PR 描述列給維護者 |
