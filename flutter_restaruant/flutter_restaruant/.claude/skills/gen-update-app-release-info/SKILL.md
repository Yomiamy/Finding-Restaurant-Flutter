---
name: gen-update-app-release-info
description: 當使用者要更新 Flutter App 的發布版本號時使用。負責建立發布分支，並同步更新 pubspec.yaml 的版號 (version 與 version code)、iOS 專案的 project.pbxproj 中的 MARKETING_VERSION 與 CURRENT_PROJECT_VERSION，以及依上一版到本版的差異更新 website/ 官網的版號與新功能介紹。觸發語如「bump app 版號」、「更新 app release 版號」、「gen-update-app-release-info 1.4.0 26」。
---

# Gen Update App Release Info

依使用者指定的新版號與 Version Code，建立 release 分支後，同步更新 Flutter 專案中的 App 版本資訊，確保跨平台 (pubspec.yaml 與 iOS pbxproj) 設定一致，並把上一版到本版之間的新功能同步到 repo 根目錄的 `website/` 官網。

## 觸發與輸入

- 輸入格式：`gen-update-app-release-info <version> [version_code]`，例如 `gen-update-app-release-info 1.4.0 26`。
- 如果使用者沒有指定 `version_code`，請先讀取 `pubspec.yaml` 中當前的 version code，並自動將其遞增 1，再向使用者確認。
- 記正規化後的版號：`$VERSION`（純語意版號，如 `1.4.0`）、`$VERSION_CODE`（純數字版本號，如 `26`）。
- 記當前日期：`$DATE`（`YYYYMM` 格式，如 `202609`），用 `date +%Y%m` 取得。

## 流程

### 1. 建立 Release 分支
在更新任何檔案之前，必須先建立專用的 release 分支，分支命名格式為 `release/$DATE/release-v$VERSION`：
```bash
git checkout -b release/$DATE/release-v$VERSION
```
> **注意**：如果使用者已在預期的 release 分支上則跳過此步驟；若工作區有其他未提交變更，則這些變更會被一併帶入新分支。

### 2. 更新 `pubspec.yaml`
讀取專案根目錄的 `pubspec.yaml`，找到 `version:` 開頭的設定行。
將其替換為新的版本號與 Version Code 組合。
例如：
`version: <舊版號>+<舊VersionCode>` → `version: $VERSION+$VERSION_CODE`

### 3. 更新 iOS `project.pbxproj`
讀取 `ios/Runner.xcodeproj/project.pbxproj`，找到 `CURRENT_PROJECT_VERSION` 與 `MARKETING_VERSION` 的設定行。
此檔案中通常會有多處設定 (對應 Debug, Release, Profile 等環境)，必須**全部更新**。

- `CURRENT_PROJECT_VERSION` 對應 `$VERSION_CODE`
  將 `CURRENT_PROJECT_VERSION = <舊數值>;` 改為 `CURRENT_PROJECT_VERSION = $VERSION_CODE;`
- `MARKETING_VERSION` 對應 `$VERSION`
  將 `MARKETING_VERSION = <舊版號>;` 改為 `MARKETING_VERSION = $VERSION;`

> **注意：** Flutter 在 Android 端會透過 `local.properties` 自動從 `pubspec.yaml` 抓取版本號與 version code，除非使用者有客製化 `android/app/build.gradle` 直接寫死版本號，否則通常無需修改 Android 設定。

### 4. 同步官網 `website/`

官網是 repo 根目錄的 `website/`（Astro 靜態站，`R=$(git rev-parse --show-toplevel)`），文案全部集中在 `website/src/data/site.ts`，分 `en` 與 `zh-tw` 兩份，**兩份都要改且內容對等**。這些變更合併進 main 後，`.github/workflows/website.yml` 會自動部署到 Firebase Hosting。

#### 4.1 決定比較範圍

官網內容的基準點寫在 `footer.versionText` 的 `main @ <sha>`（如 `Baseline main @ 843aaecc · App v2.4.0+40`）。

- `$SITE_SHA`：footer 裡的那個 sha；`$SITE_VERSION`：`SITE_META.appVersion` 的值。
- `$RELEASE_SHA`：本次發布所根據的遠端 main commit。先 `git fetch`，再 `git rev-parse --short "$(git merge-base HEAD 'main@{upstream}')"`（`main@{upstream}` 是遠端追蹤分支，不受本地 main 落後影響）。本步驟在 release PR 合併前執行。
- 比較範圍是 `$SITE_SHA..$RELEASE_SHA`。官網若漏更新過幾版，這個範圍會涵蓋所有漏掉的版本。

#### 4.2 收集要寫進官網的新功能

```bash
git -C "$R" log --oneline --first-parent --grep='Merge pull request' "$SITE_SHA..$RELEASE_SHA"   # 範圍內的 PR
rtk proxy git -C "$R" diff "$SITE_SHA" "$RELEASE_SHA" -- flutter_restaruant/flutter_restaruant/lib/l10n/   # 新增的 UI 文案
git -C "$R" diff --name-status --diff-filter=A "$SITE_SHA" "$RELEASE_SHA" -- flutter_restaruant/flutter_restaruant/lib | grep '_page\.dart'   # App 新增的頁面
git -C "$R" tag --contains <merge-sha> 'rc/prod-v*' | sort -V | head -1   # 該 PR 首次出現的版本；沒有輸出 = 本版 $VERSION
gh pr view <N> --json title,body                                          # 個別 PR 細節
```

依序判定每個 PR：

1. **排除**：錯誤訊息改善、修補、廣告、SDK／相依調整、版號、官網本身的 PR。符合任一項就不寫，即使也符合下一條。
2. **收錄**：PR 在 App（`lib/`）新增一組同前綴的 arb 字串（如 `food_crawl_*`、`food_maps_*`），或新增 `*_page.dart`。

- 功能細節（上限、選項、按鈕名稱）以 arb 字串為準：zh-tw 文案取自 `intl_zh_TW.arb`，en 文案取自 `intl_en.arb`。
- arb diff 要用 `rtk proxy`，否則輸出會被壓縮成摘要。
- 版本標籤取 tag 中的 `x.y.z`（`rc/prod-v2.5.0+41` → `v2.5.0`）。

#### 4.3 修改 `website/src/data/site.ts`（en 與 zh-tw 各一份）

| 欄位 | 改法 |
|------|------|
| `SITE_META.appVersion` | `$VERSION+$VERSION_CODE` |
| `nav.brandSub`、`hero.badge` | 字串中的舊版號換成 `v$VERSION+$VERSION_CODE` |
| `footer.versionText` | sha 換成 `$RELEASE_SHA`，版號同上 |
| `stratum2.cards` | 新功能的 repository 呼叫 Gemini 時帶 `responseSchema`（`rtk grep -rn responseSchema lib/data_layer/repositories/` 確認）→ 新增一張 card，格式照既有 card：`tag`／`title`／`symbol`（該功能 domain entity 的類別名）／`description`／3 條 `bullets`。symbol 與 bullets 是工程向內容，取自 PR body 與實作 |
| `stratum3.evolutionBody` | 其餘新功能 → 每個功能一句，以版本標籤開頭（如 `v2.5.0 adds ...`／`v2.5.0 新增…`），插在最後一句之前（en 以 `Dedicated device screenshots` 開頭；zh-tw 以 `為堅持不捏造假圖原則` 開頭） |
| `stratum3.capabilities` | 新功能在 `PlatformCapabilities` 新增了能力旗標時才新增一列；沿用既有旗標（如 `mapMode`）的功能已由既有列涵蓋 |
| `stratum1.lenses`、`ALLOWED_SCREENSHOTS` | 不動：測試鎖定 6 張已核准截圖，沒有實機截圖不能新增 lens |

每個新功能只寫在 card 或 evolutionBody 其中一處。只改上表的欄位，其他段落保持原樣。

#### 4.4 同步寫死的版號

1. `website/test/` 的測試斷言寫死了版號。用 `rtk proxy grep -rn "$SITE_VERSION" "$R/website/src" "$R/website/test"` 找出所有出現處，全部換成 `$VERSION+$VERSION_CODE`，再跑一次 grep 確認零殘留。
2. 社群分享卡 `public/og-card.png` 圖上印著版號，由 `npm run prepare:assets` 依 `SITE_META.appVersion` 重新產生（它也會重寫 `favicon.png` 與 `screenshots/*.webp`）。在 `npm ci` 裝好鎖定版本的 sharp 後，這個指令是確定性的，改完版號後執行，`website/public/` 下應該只有 `og-card.png` 變更；其他檔案若也變了，用 `git checkout -- <檔案>` 還原。

#### 4.5 驗證（與 CI 相同）

```bash
cd "$R/website" && npm ci && npm run prepare:assets && npm run build && npm test
```

全部通過才算完成。失敗就修 `site.ts`；測試斷言只允許改版號。

### 5. 檢查修改與回報
修改完成後，使用 `git status` 確認是否成功變更了以下檔案：
- `pubspec.yaml`
- `ios/Runner.xcodeproj/project.pbxproj`
- `website/src/data/site.ts`
- `website/test/` 中含版號斷言的測試檔
- `website/public/og-card.png`

向使用者總結以下資訊：
- 新的版本名稱 (Marketing Version): `$VERSION`
- 新的建置號碼 (Version Code): `$VERSION_CODE`
- 分支已切換至：`release/$DATE/release-v$VERSION`
- 已成功同步更新 `pubspec.yaml` 與 `ios/Runner.xcodeproj/project.pbxproj`。
- 官網比較範圍（`$SITE_SHA..$RELEASE_SHA`，涵蓋哪幾版）、寫進官網的新功能清單（各自放在 card 或 evolutionBody）、`npm test` 結果。
- commit 時（走 `gen-commit`）版號與官網分成兩個 commit：`chore(release): bump version to ...` 與 `docs(website): ...`。

## Quick Reference

| 步驟 | 檔案/指令 | 改什麼 |
|------|------|--------|
| 1 | `git checkout -b` | 建立並切換至 `release/$DATE/release-v$VERSION` |
| 2 | `pubspec.yaml` | 更新 `version: $VERSION+$VERSION_CODE` |
| 3 | `ios/.../project.pbxproj` | 將所有 `CURRENT_PROJECT_VERSION` 設為 `$VERSION_CODE`、所有 `MARKETING_VERSION` 設為 `$VERSION` |
| 4 | `website/src/data/site.ts` + `website/test/` + `og-card.png` | 依 footer 的 `main @ <sha>` 到本版 main 的差異更新版號與新功能，`npm ci && npm run prepare:assets && npm run build && npm test` |
