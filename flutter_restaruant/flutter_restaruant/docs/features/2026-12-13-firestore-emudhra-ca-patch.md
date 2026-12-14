# 功能規格：套用 Firestore SDK 安全更新（eMudhra 中繼 CA 事件）

- **日期**：2026-12-13
- **狀態**：草稿（STAGE 0a）
- **需求來源**：Firebase 於 2026-11 月初寄出的安全通知（寄件者 `firebase-noreply@google.com`），官方指引 <https://firebase.google.com/support/guides/compromised-emudhra-intermediate-ca>；透過 `/gen-dev-workflow` 啟動（`gen-grill` 五項齊備，Q5 已實查）

---

## 1. 背景與問題

### 1.1 現況（實查基線，`main` @ `e69cc0a`）

| 項目 | 位置 | 現值 | 官方修補版本 |
| :--- | :--- | :--- | :--- |
| `cloud_firestore` 約束 | `pubspec.yaml` L49 | `^6.7.1` | — |
| `cloud_firestore` 鎖定 | `pubspec.lock` L172–179 | `6.10.0`（**受影響**） | `6.10.2`（或 `7.1.0`） |
| `firebase_core` 鎖定 | `pubspec.lock` | `4.15.0` | 隨 `cloud_firestore` 一併升至對應修補版 |
| 其他 FlutterFire 插件鎖定 | `pubspec.lock` | `firebase_auth 6.7.0`、`firebase_messaging 16.7.0`、`firebase_analytics 12.6.0`、`firebase_app_check 0.4.8`、`firebase_remote_config 6.7.0`（各自的 `Package.swift` 以 `exact:` 釘 `firebase-ios-sdk 12.19.0`） | 須升到釘 `12.19.3` 的修補版，否則 SPM 解析衝突 |
| Apple `firebase-ios-sdk` | `ios/`、`macos/` 共 4 份 `Package.resolved` | `12.19.0`（**受影響**） | `12.19.3` 或 `13.1.1` 以上 |
| Flutter / Dart 工具鏈 | `pubspec.lock` 檔尾 `sdks:` | `flutter >=3.47.0`、`dart >=3.13.0` | Android／Windows／Linux 需 Flutter `>=3.47.8`（Dart `>=3.13.7`） |
| CI Flutter 版本 | `.github/workflows/pr-check.yml:36`、`android-tag-build.yml:42`、`release.yml:158` | `3.44.1` | `3.47.8` |
| README 工具鏈說明 | `README.md`、`README-tw.md` L70、L86–87 | Flutter `3.44.1+`、Dart `3.10.1+` | 與實際最低需求一致 |

補充實查：

- 上架中的 `2.5.0 (41)` 由 `8e4d637 chore(release): bump version to 2.5.0+41` 釋出，之後 `pubspec.lock` 未再變動，故該版即帶 `cloud_firestore 6.10.0` 與 iOS SDK `12.19.0`。
- `docs/` 內無任何涉及本事件的規格、計畫或待辦（`grep -rniE "emudhra|firestore.*security" docs/` 無結果）。
- 原生 Android Firestore SDK 不受影響（官方指引）。
- CI 釘 `3.44.1`，但 `pubspec.lock` 已要求 Flutter `>=3.47.0`，兩者已不一致；`2.5.0` 推定由本機較新 Flutter 建置。

### 1.2 為什麼是問題

原生 Firestore SDK 的 gRPC bundle（iOS／macOS 為 `firebase-ios-sdk`）在編譯期內嵌一份 TLS 根憑證清單（不在 Flutter 本身），其中包含已遭撤銷信任的 eMudhra 中繼 CA。只換伺服器端無法修正：**必須升級 SDK、重新建置並重新上架**，使用者更新 App 後才算修補完成。現行上架版本仍在受影響範圍內。

### 1.3 【核心判斷】

**值得做，且應盡快。**
- **實用性**：官方安全通知、上架版本確認受影響，屬真實風險而非假想需求。
- **最小改動**：停在 `cloud_firestore 6.x` 修補線（`6.10.2`），不跨 major；其他 FlutterFire 插件只做讓 iOS SDK 版本一致所需的 patch 升級，不動業務程式碼。

---

## 2. 使用者故事

### 2.1 故事

身為 FindRestaurant 維護者，我希望 App 所用的 Firestore SDK（Dart 插件與 Apple 原生 SDK）都在官方修補版本以上，且 CI 用同樣修補過的 Flutter 建置，讓下一次上架的版本不再內嵌已遭撤銷的 CA。

### 2.2 需求 brief 摘要（gen-grill 已放行）

- **Q1 問題**：上架版 `2.5.0 (41)` 內嵌受影響的 Firestore SDK。
- **Q2 場景**：任何使用者在 iOS／macOS 上開啟 App 存取 Firestore（收藏、協作地圖等）時，TLS 連線依賴內嵌根憑證清單。
- **Q3 成功標準**：見 §3。
- **Q4 範圍**：見 §4。
- **Q5 既有覆蓋**：未實作（證據見 §1.1）。
- **放行方式**：五項齊備；盤問輪數 0（需求與目標版本均由官方指引背書）。

---

## 3. 驗收條件

### 3.1 可機械驗證（必須全數通過）

- **AC-1：Dart 插件為修補版**：`pubspec.lock` 中 `cloud_firestore` 為 `6.10.2` 以上的 6.x 版本，`firebase_core` 為與之相容的版本。
- **AC-2：所有 FlutterFire 插件釘同一個修補後 iOS SDK**：`pubspec.lock` 鎖定的每個 FlutterFire 插件，其 `ios/<plugin>/Package.swift`（或 `darwin/`）宣告的 `firebase-ios-sdk` 版本皆為 `12.19.3`（或更高的修補版），彼此一致。
- **AC-3：4 份 `Package.resolved` 同步**：`ios/`、`macos/` 的 4 份 `Package.resolved` 中 `firebase-ios-sdk` 為 AC-2 的同一版本（revision 與 tag 對應），其相依（如 `GoogleAppMeasurement`）滿足該版 `Package.swift` 的版本範圍。
- **AC-4：工具鏈最低需求與 CI 一致**：`pubspec.yaml` 的 `environment.flutter` 下限為 `3.47.8`；3 個 workflow 的 `flutter-version` 為 `3.47.8`；README 中英兩份的工具鏈版本與此一致。
- **AC-5：靜態分析零問題**：以 Flutter `3.47.8` 執行 `flutter analyze` 為 `No issues found!`。
- **AC-6：測試全數通過**：以 Flutter `3.47.8` 執行 `flutter test` 全綠（基線 765 個）。
- **AC-7：無計畫外相依變動**：`git diff pubspec.lock` 中，除 FlutterFire 插件及其 `*_platform_interface`／`*_web` 子套件外，其他 `direct main`／`direct dev` 套件版本不變。

### 3.2 需人工驗證（STAGE 4 PR 描述列出，由維護者在 macOS 執行）

- **MV-1**：Xcode 開啟 `ios/Runner.xcworkspace`，Swift Package 解析成功且 `firebase-ios-sdk` 顯示 `12.19.3`。
- **MV-2**：iOS 模擬器或實機啟動 App，收藏讀寫正常。
- **MV-3**：以會建置 iOS 的 tag（`prod-v*`、`prod-ios-v*`、`dev-v*`、`dev-ios-v*`，皆可加 `rc/` 前綴）觸發 `release.yml`，macOS runner 上的 `Build iOS Archive` 步驟成功。只建 Android 的 tag（`prod-android-v*`、`dev-android-v*`）會跳過 iOS Archive，不算通過。

---

## 4. 範圍邊界

### 4.1 In Scope

- `pubspec.yaml`、`pubspec.lock`
- `ios/`、`macos/` 共 4 份 `Package.resolved`
- `.github/workflows/` 3 個檔案的 `flutter-version`
- `README.md`、`README-tw.md` 工具鏈版本

### 4.2 Out of Scope

1. **不改版號、不上架**：版號遞增依本 repo 慣例由獨立的 `chore(release)` commit 處理；送審 App Store／Google Play 由維護者執行。
2. **不升 `cloud_firestore 7.x`**：major 升級另案評估。
3. **不做全面 `flutter pub upgrade`**：只動讓 iOS SDK 版本一致所需的 FlutterFire 插件。
4. **不處理 App Store Connect `ITMS-90725`（iOS 27 SDK 要求）**：另案。
5. **不重用已關閉的 PR #204 與遠端 branch `fix/202612/firestore-security-patch`**：本流程從 `origin/main` 重新開始。
6. **不於本 PR 修改 `docs/brainstorm/` 進度**：依流程於 STAGE 6 同步。

---

## 5. 受影響檔案

| 檔案 | 異動方式 |
| :--- | :--- |
| `pubspec.yaml` | 手改約束 |
| `pubspec.lock` | `flutter pub get` 產生 |
| `ios/Runner.xcworkspace/xcshareddata/swiftpm/Package.resolved` | 手改或 Xcode 解析產生 |
| `ios/Runner.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved` | 同上 |
| `macos/Runner.xcworkspace/xcshareddata/swiftpm/Package.resolved` | 同上 |
| `macos/Runner.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved` | 同上 |
| `.github/workflows/pr-check.yml`、`android-tag-build.yml`、`release.yml`（repo 根目錄） | 手改 |
| `README.md`、`README-tw.md` | 手改 |

---

## 6. 風險

| 風險 | 對策 |
| :--- | :--- |
| 調高 Flutter 下限違反「絕不破壞用戶空間」 | `pubspec.lock` 已要求 `>=3.47.0`，低於此版本本來就無法建置；下限提高到 `3.47.8` 是因為官方指引要求 Android／Windows／Linux 上的 Flutter App 使用此版本以上。受影響的根憑證清單位於原生 SDK 的 gRPC bundle（iOS／macOS 為 `firebase-ios-sdk`），不在 Flutter 本身。終端使用者行為不變 |
| 只升 `cloud_firestore` 造成 SPM 版本衝突 | AC-2 要求全部 FlutterFire 插件釘同一個 iOS SDK 版本 |
| 本機為 Linux，無法實際跑 Xcode 解析 | `Package.resolved` 依 `firebase-ios-sdk` tag 的 `Package.swift` 核對；實機解析列入 MV-1 |
| 調高 Dart `sdk:` 下限會變更 language version，引入新 lint | 交 STAGE 0b 決定是否只調 `environment.flutter`（Flutter 3.47.8 已隱含 Dart 3.13.7） |

---

## 7. 開放問題（交 STAGE 0b planner 決定）

- **OQ-1**：`environment.sdk` 是否一併調高到 `>=3.13.7`，或只調 `environment.flutter`。
- **OQ-2**：`Package.resolved` 以手改（依 tag 核對 revision）或其他方式更新。
