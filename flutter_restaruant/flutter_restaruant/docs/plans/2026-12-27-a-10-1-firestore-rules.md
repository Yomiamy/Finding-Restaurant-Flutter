# 實作計畫：Firestore 規則納入版控並補齊最小權限（A-10.1）

- **日期**：2026-12-27
- **狀態**：✅ 已確認（2026-12-28），Issue #224；§8 依預設執行
- **對應規格**：`docs/features/2026-12-27-a-10-1-firestore-rules.md`
- **基線**：`main` @ `9c1bdf60`
- **執行方式**：見 §9

---

## 0. 實查重點（動工前必讀）

§3 的規則檔與 §5 的測試案例已在暫存目錄用模擬器完整跑過（`@firebase/rules-unit-testing` 6.0.0、`firebase` 13.5.1、`firebase-tools` 15.28.2、Java 21、Firestore 模擬器 1.22.0）：160 個測試全過。逐一刪除規則中每個 `&&` 條件（含行內，共 72 種），66 種有測試失敗，其餘 6 種是刪除後行為不變的等價條件（見 T5 Step 2）。

| # | 發現 | 對計畫的影響 |
| --- | --- | --- |
| 1 | 運算式上限 1,000 在模擬器確實會擋，但**按每筆寫入計算**。加一間餐廳約 100 次、刪一間約 50 次、寫一筆最愛約 12 次 | 最大批次都能通過。正式環境若改以整批合計，超過約 11 間的匯入就會失敗，因此部署後匯入 **50 間**就足以判斷（§6 P-1） |
| 2 | **兩人同時加入同一張地圖，較慢的一方會得到「沒有權限」。** 採用本規則時，第一次會被拒，SDK 不會自動重試，再按一次才成功 | 規則無法避免，App 也不在本次範圍。列為已知風險（§6 P-2）與開放問題（§8 Q-A） |
| 3 | 對已移除的餐廳投票，草稿規則回 `permission-denied` | 改寫投票規則後回 `not-found`，App 會顯示正確的提示（§3.2 第 1 項） |
| 4 | 字串 `size()` 在模擬器以 UTF-16 code unit 計算，與 Dart 的 `String.length` 相同 | 中文與 emoji 不會被誤擋，納入測試。官方文件只寫「字元數」；即使正式環境改以 code point 計算，也只會更寬鬆 |
| 5 | `firebase-tools` 套件內含一個 `.dart` 範本。安裝後，`flutter analyze .` 會掃到並報錯 | `analysis_options.yaml` 必須排除 `firestore_tests/**` |
| 6 | `firebase-tools` 16 起要求 Java 25；15.28.2 要求 Java 21 以上 | 固定 15.28.2，與 `website.yml` 相同 |
| 7 | `@firebase/rules-unit-testing` 6.0.0 要求 Node 24.12 以上 | CI 使用 Node 24 |
| 8 | 模擬器預設埠 8080 被占用時會直接失敗，不會自動換埠 | `firebase.json` 指定 8181 |

---

## 1. Global Constraints

- 除非特別註明，路徑都相對於 App 目錄 `flutter_restaruant/flutter_restaruant/`。
- **不改 App 的 Dart 程式**（`lib/`、`test/`、`pubspec.yaml`）。
- **不部署、不登入 Firebase**。測試只使用 `demo-finding-restaurant`；`demo-` 開頭的專案不會連到任何正式服務。
- repo 為公開：任何檔案、commit 與 PR 都不得寫出線上現行規則的內容或差異。
- 模擬器同一時間只能有一個程序使用 8181 埠，會跑測試的任務不可同時執行。
- 搜尋一律用 `rtk proxy grep`。

---

## 2. 設計決策（Trade-offs）

### D-1：測試工具

| 方案 | 優點 | 缺點 | 結論 |
| --- | --- | --- | --- |
| **A：獨立的 Node 專案，使用官方 `rules-unit-testing` 與 `node:test`** | 執行真正的規則引擎；用戶端 SDK 會送出與 App 相同形式的交易與批次；不需額外的測試框架 | repo 多一個 Node 專案 | **採用** |
| B：用 Dart 整合測試連模擬器 | 直接測到 App 的資料層 | `cloud_firestore` 需要實機或模擬裝置，CI 又慢又不穩 | 不採用 |
| C：`fake_cloud_firestore` 的規則模擬 | 沿用 `flutter test` | 不是真正的規則引擎，測不到運算上限、`getAfter` 與錯誤處理 | 不採用 |

### D-2：地圖加入與退出的規則寫法

| 方案 | 做法 | 結論 |
| --- | --- | --- |
| **A：直接比對整份名單** | 加入：`新名單 == 舊名單.concat([自己])`；退出：`新名單 == 舊名單.removeAll([自己])` | **採用**。一行就排除重複、夾帶、踢人與清空。App 送出的是正規化後的名單（去重、去空白、補上建立者），與 App 自己寫入的資料相符；若原始名單曾被手動改成有重複或缺建立者，加入會被拒 |
| B：沿用草稿的長度與雙向差集 | 每個分支 5 個條件 | 不採用。對 App 寫入的資料結果相同，但較長，也較難逐條驗證 |

### D-3：不做的事

- 不新增 `.firebaserc`。沒有預設專案，少寫 `--project` 就無法部署，可避免誤部署。
- 不做「從 Dart 常數產生規則」的工具，以註解標明來源。
- CI 不快取 npm：這個 job 與 `Analyze & Test` 並行，不會拖慢 PR，而 Actions cache 在 2026-12-17 實查時已超過 10 GB 上限。

---

## 3. 規則檔

### 3.1 App 實際送出的內容（逐欄核對）

| 路徑 | 內容 | 規則對應 |
| --- | --- | --- |
| `users/{uid}` | `AccountModel.toJson()`：`uid`、`account`（可為 null）、`type`，三個 key 一定存在。四種登入的 `uid` 都來自 `userCredential.user?.uid` | 不檢查 `account` 的型別 |
| `favors/{uid}/items` | `YelpRestaurantSummaryDto.toJson()`，或舊資料解出的任意 JSON 物件 | 不檢查欄位 |
| `food_maps` 建立 | `FoodMapDto.toJson()`：10 個 key 一定存在且都不是 null。`owner_name` 與 `member_names` 的值來自 `_resolveDisplayName`，必為非空字串 | 逐欄檢查型別；缺少任何一欄就會拒絕 |
| `food_maps` 加入 | 完整的 `member_uids` 陣列、`member_names.<uid>`、`updated_at_ms` | `concat` |
| `food_maps` 退出 | `arrayRemove`、刪除 `member_names.<uid>`、`updated_at_ms` | `removeAll` |
| `food_maps` 更新 | 新增、匯入、移除餐廳送 `item_count` 與 `updated_at_ms`；改短評只送 `updated_at_ms` | 允許只改其中一個 |
| `items` 建立 | `FoodMapItemDto.toJson()`：6 個 key 一定存在，`restaurant` 內可有 null，`votes` 為 `{}` | 逐欄檢查型別，不檢查 `restaurant` 內容 |
| `items` 投票 | `votes.<uid>` 為 `1`、`-1` 或刪除 | 只能動自己的 key |

### 3.2 對草稿（共編地圖計畫 §5）的修正

| # | 草稿 | 修正 | 理由 |
| --- | --- | --- | --- |
| 1 | 對不存在的餐廳投票會發生 evaluation error | 將不存在的文件視為空文件，只放行「只改自己的票」 | 讓 App 收到 `not-found`。不採用 `resource == null \|\| …`：它會放行對不存在文件的任何更新，範圍比需要的大 |
| 2 | 加入與退出各用 5 個條件比對名單 | 改用 `concat` 與 `removeAll` | 見 D-2 |
| 3 | 建立地圖時另查 `item_count is int`；投票時另查 `is int` | 刪除 | 值已限定為 `0`、`1`、`-1`，只差在是否接受 `1.0`；App 讀取時一律 `toInt()`，沒有影響 |
| 4 | 刪除餐廳時先查推薦人、再查建立者 | 對調 | 結果相同。建立者刪除剛被他人移除的餐廳時，不會先發生 evaluation error |
| 5 | 沒有 `users`、`favors`、`ugc_notes` | 補上 | 規格 §3 |

草稿沒有發現越權放行。`member_names[自己] is string`、`updated_at_ms is int` 這類型別檢查必須保留：任何人都能加入地圖，寫入錯誤型別會使所有成員的 App 解析失敗，整張地圖從清單消失。

已知前提：地圖缺 `member_names` 時無法加入，缺 `item_count` 時無法改短評。App 建立地圖時一定寫入這兩欄，只有手動改過的資料才會遇到。

### 3.3 完整內容：`firestore.rules`

```javascript
rules_version = '2';

// 部署方式與「日後新增欄位」的順序見 docs/manuals/firestore-rules-guide.md。
// 未列出的路徑一律拒絕。
service cloud.firestore {
  match /databases/{database}/documents {
    function isSignedIn() {
      return request.auth != null;
    }

    function isSelf(uid) {
      return isSignedIn() && request.auth.uid == uid;
    }

    function foodMapPath(mapId) {
      return /databases/$(database)/documents/food_maps/$(mapId);
    }

    // 每次登入都會整份覆寫；App 從不讀取。
    match /users/{uid} {
      allow create, update: if isSelf(uid)
        && request.resource.data.keys().hasOnly(['uid', 'account', 'type'])
        && request.resource.data.uid == uid;
    }

    // 主文件不檢查欄位：v1.4.0（含）以前以餐廳 ID 當欄位名稱整份覆寫。
    match /favors/{uid} {
      allow get, create, update: if isSelf(uid);

      match /items/{restaurantId} {
        allow read, write: if isSelf(uid);
      }
    }

    // 內容由 Console 人工建立，Console 不受規則限制。
    match /ugc_notes/{noteId} {
      allow read: if isSignedIn();
    }

    // 不可 list，避免列舉邀請碼。地圖與邀請碼在同一次交易建立，因此用 getAfter。
    match /food_map_invites/{inviteCode} {
      allow get: if isSignedIn();
      allow create: if isSelf(request.resource.data.owner_uid)
        && request.resource.data.keys().hasOnly(['map_id', 'owner_uid'])
        && getAfter(foodMapPath(request.resource.data.map_id)).data.owner_uid == request.auth.uid
        && getAfter(foodMapPath(request.resource.data.map_id)).data.invite_code == inviteCode;
      // 文件已遺失時仍要放行，否則建立者刪不掉地圖。
      allow delete: if isSignedIn()
        && (resource == null || resource.data.owner_uid == request.auth.uid);
    }

    match /food_maps/{mapId} {
      function isMember() {
        return request.auth.uid in resource.data.member_uids;
      }

      function changesOnly(keys) {
        return request.resource.data.diff(resource.data).affectedKeys().hasOnly(keys)
          && request.resource.data.updated_at_ms is int;
      }

      function changesOnlyOwnName() {
        return request.resource.data.member_names.diff(resource.data.member_names)
          .affectedKeys().hasOnly([request.auth.uid]);
      }

      // 加入前就會先讀地圖，因此 get 必須開放給非成員。
      allow get: if isSignedIn();
      allow list: if isSignedIn() && isMember();
      allow delete: if isSelf(resource.data.owner_uid);

      // 長度上限對應 FoodMapEntity 的 maxTitleLength、maxDescriptionLength、inviteCodeLength。
      allow create: if isSelf(request.resource.data.owner_uid)
        && request.resource.data.keys().hasOnly([
          'title', 'description', 'owner_uid', 'owner_name', 'invite_code',
          'member_uids', 'member_names', 'item_count', 'created_at_ms', 'updated_at_ms',
        ])
        && request.resource.data.title is string
        && request.resource.data.title.size() >= 1
        && request.resource.data.title.size() <= 40
        && request.resource.data.description is string
        && request.resource.data.description.size() <= 120
        && request.resource.data.owner_name is string
        && request.resource.data.invite_code is string
        && request.resource.data.invite_code.size() == 8
        && request.resource.data.member_uids == [request.auth.uid]
        && request.resource.data.member_names.keys().hasOnly([request.auth.uid])
        && request.resource.data.member_names[request.auth.uid] is string
        && request.resource.data.item_count == 0
        && request.resource.data.created_at_ms is int
        && request.resource.data.updated_at_ms is int;

      // 成員更新餐廳數與更新時間。
      allow update: if isSignedIn() && isMember()
        && changesOnly(['item_count', 'updated_at_ms'])
        && request.resource.data.item_count is int
        && request.resource.data.item_count >= 0;

      // 非成員加入：名單只能在最後加上自己。
      allow update: if isSignedIn() && !isMember()
        && changesOnly(['member_uids', 'member_names', 'updated_at_ms'])
        && request.resource.data.member_uids == resource.data.member_uids.concat([request.auth.uid])
        && changesOnlyOwnName()
        && request.resource.data.member_names[request.auth.uid] is string;

      // 非建立者退出：名單只能移除自己。
      allow update: if isSignedIn() && isMember()
        && resource.data.owner_uid != request.auth.uid
        && changesOnly(['member_uids', 'member_names', 'updated_at_ms'])
        && request.resource.data.member_uids == resource.data.member_uids.removeAll([request.auth.uid])
        && changesOnlyOwnName()
        && !(request.auth.uid in request.resource.data.member_names);

      match /items/{restaurantId} {
        function foodMap() {
          return get(foodMapPath(mapId)).data;
        }

        function isMapMember() {
          return isSignedIn() && request.auth.uid in foodMap().member_uids;
        }

        function isOwnerOrAdder() {
          return foodMap().owner_uid == request.auth.uid
            || resource.data.added_by_uid == request.auth.uid;
        }

        // 餐廳剛被移除時 resource 為 null，視為空文件，讓 App 收到 not-found 而不是 permission-denied。
        function changesOnlyOwnVote() {
          let before = resource == null ? {} : resource.data;
          let votes = request.resource.data.get('votes', {});
          return request.resource.data.diff(before).affectedKeys().hasOnly(['votes'])
            && votes.diff(before.get('votes', {})).affectedKeys().hasOnly([request.auth.uid])
            && votes.get(request.auth.uid, 1) in [1, -1];
        }

        // 長度上限對應 FoodMapItemEntity.maxNoteLength。
        function hasValidNote() {
          return request.resource.data.note is string
            && request.resource.data.note.size() <= 140;
        }

        allow read: if isMapMember();
        allow delete: if isMapMember() && isOwnerOrAdder();
        allow create: if isMapMember()
          && request.resource.data.keys().hasOnly([
            'restaurant', 'added_by_uid', 'added_by_name', 'note', 'added_at_ms', 'votes',
          ])
          && request.resource.data.restaurant is map
          && request.resource.data.added_by_uid == request.auth.uid
          && request.resource.data.added_by_name is string
          && hasValidNote()
          && request.resource.data.added_at_ms is int
          && request.resource.data.votes == {};
        allow update: if isMapMember() && changesOnlyOwnVote();
        allow update: if isMapMember() && isOwnerOrAdder()
          && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['note'])
          && hasValidNote();
      }
    }
  }
}
```

---

## 4. 檔案異動與任務拓撲

| 檔案 | 異動 | 任務 |
| --- | --- | :---: |
| `firestore.rules` | 新增（§3.3） | T1、T2 |
| `firestore_tests/package.json`、`package-lock.json` | 新增 | T1 |
| `firestore_tests/firestore.rules.test.mjs` | 新增 | T1、T2 |
| `firebase.json` | 加上 `firestore` 與 `emulators`，`flutter` 內容不變 | T1 |
| `.gitignore` | 加上 `firestore_tests/node_modules/`（`*.log` 已被忽略） | T1 |
| `analysis_options.yaml` | `exclude` 加上 `firestore_tests/**` | T1 |
| `Makefile` | 新增 `test_rules` | T1 |
| `../../.github/workflows/pr-check.yml` | 新增並行的 `firestore-rules` job | T3 |
| `docs/manuals/firestore-rules-guide.md` | 新增 | T4 |
| `docs/architecture/file-reference.md` | 補列新檔 | T4 |

```text
T1 ──┬─► T2 ──┬─► T5
     ├─► T3 ──┤
     └─► T4 ──┘
```

| 任務 | 內容 | 分級 | 依賴 | 並行 |
| --- | --- | :---: | :---: | --- |
| **T1** | 測試專案、`users`／`favors`／`ugc_notes` 的規則與測試 | 標準 | 無 | — |
| **T2** | 共編地圖的規則與測試 | 標準 | T1 | 可與 T3、T4 並行 |
| **T3** | CI job | 快/便宜 | T1 | 可與 T2、T4 並行 |
| **T4** | 部署與回復手冊、檔案參考表 | 標準 | T1 | 可與 T2、T3 並行 |
| **T5** | 變異驗證與全量回歸，由未參與實作的 `verifier` 執行 | 最強推論 | T2、T3、T4 | — |

T2、T3、T4 的寫入檔案互不重疊，且只有 T2 會啟動模擬器。

---

## 5. 任務

### Task 1：測試專案與本人資料的規則（AC-1 ～ AC-4、AC-10 ～ AC-13、AC-17、AC-19）

- [ ] **Step 1：建立 `firestore_tests/package.json`**，再於該目錄執行 `npm install --ignore-scripts` 產生 `package-lock.json`。

```json
{
  "name": "firestore-rules-tests",
  "private": true,
  "type": "module",
  "engines": { "node": ">=24.12.0" },
  "scripts": {
    "test": "firebase emulators:exec --config ../firebase.json --project demo-finding-restaurant --only firestore \"node --test\""
  },
  "devDependencies": {
    "@firebase/rules-unit-testing": "6.0.0",
    "firebase": "13.5.1",
    "firebase-tools": "15.28.2"
  }
}
```

`--ignore-scripts` 已實測可行，並可避免執行數百個間接相依套件的安裝腳本。

- [ ] **Step 2：設定檔。**

`firebase.json`：在最前面加兩個 key，`"flutter"` 的值逐字保留。

```text
{
  "firestore": { "rules": "firestore.rules" },
  "emulators": { "firestore": { "port": 8181 }, "ui": { "enabled": false } },
  "flutter": <原內容>
}
```

`.gitignore` 在 `# Coverage` 之前加上：

```text
# Firestore rules tests
firestore_tests/node_modules/
```

`analysis_options.yaml` 的 `exclude` 加上 `- "firestore_tests/**"`。

`Makefile`：`.PHONY` 與 `help` 補上 `test_rules`（`Run Firestore rules tests (Node 24.12+, Java 21+)`），並在 `test_coverage` 之後新增：

```makefile
test_rules:
	@cd firestore_tests && npm ci --ignore-scripts && npm test
```

- [ ] **Step 3：建立測試檔的共用部分與本任務的案例。** 資料形狀必須照抄，它們對應 §3.1 的實際內容。

```javascript
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { /* 用到的函式 */ } from 'firebase/firestore';

setLogLevel('silent');

const CODE = 'ABCDEFGH';
let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-finding-restaurant',
    firestore: {
      rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'),
    },
  });
});
beforeEach(() => env.clearFirestore());
after(() => env.cleanup());

// 所有正向案例都以「Email 未驗證」的帳號執行。
const as = (uid) =>
  env.authenticatedContext(uid, { email: `${uid}@e.com`, email_verified: false }).firestore();
const guest = () => env.unauthenticatedContext().firestore();
const seed = (docs) =>
  env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    for (let i = 0; i < docs.length; i += 500) {
      const batch = writeBatch(db);
      docs.slice(i, i + 500).forEach(([path, data]) => batch.set(doc(db, path), data));
      await batch.commit();
    }
  });
const range = (n) => Array.from({ length: n }, (_, i) => i);

const account = (uid, over) => ({ uid, account: `${uid}@e.com`, type: 'MAIL', ...over });
const restaurant = (id) => ({
  id,
  name: '拉麵',
  image_url: 'https://e.com/a.jpg',
  review_count: 10,
  rating: 4.5,
  price: null,
  phone: null,
  distance: 12.5,
  categories: [{ alias: 'ramen', title: 'Ramen' }],
  location: null,
  coordinates: { latitude: 25.1, longitude: 121.5 },
});

// assertFails 只接受 permission-denied，其他錯誤會讓測試失敗。
const denied = (cases) => {
  for (const [name, act] of Object.entries(cases)) {
    test(`拒絕：${name}`, () => assertFails(act()));
  }
};

describe('users', () => {
  for (const acc of ['alice@e.com', '', null]) {
    test(`AC-1 本人建立與覆寫，account=${JSON.stringify(acc)}`, async () => {
      const ref = doc(as('alice'), 'users/alice');
      await assertSucceeds(setDoc(ref, account('alice', { account: acc })));
      await assertSucceeds(setDoc(ref, account('alice', { account: acc, type: 'GOOGLE' })));
    });
  }
  describe('AC-12', () => {
    beforeEach(() => seed([['users/alice', account('alice')], ['users/bob', account('bob')]]));
    denied({
      寫入他人: () => setDoc(doc(as('alice'), 'users/bob'), account('bob')),
      // 其餘見案例表
    });
  });
});
```

| 群組 | 必須成功 | 必須拒絕 |
| --- | --- | --- |
| `users` | **AC-1** 三種 `account` 各執行建立與覆寫 | **AC-12** 寫入他人、讀取他人、列出、本人讀取、本人刪除、額外欄位、`uid` 與本人不符 |
| `favors` 主文件 | **AC-2** 寫入多筆 JSON 字串、讀取、覆寫成含 `_migratedAt` 的內容、覆寫成空文件；**AC-10** 不存在時 `exists()` 為 false | **AC-12** 讀取他人、覆寫他人、列出、本人刪除 |
| `favors/items` | **AC-3** 空清單、新增、覆寫、列出、刪除；一批 500 筆搬移後以 `merge` 寫入 `_migratedAt` | **AC-12** 列出、讀取、寫入、刪除他人的最愛 |
| `ugc_notes` | **AC-4** `limit(40)` 取得 40 筆 | **AC-13** 新增、修改、刪除 |
| 未登入 | — | **AC-11** 對 `users`、`favors`、`favors/items`、`ugc_notes` 各執行 get、list、create、update、delete；以「路徑 → 資料」的表產生，T2 再補三條路徑 |
| 未列出的路徑 | — | **AC-17** 讀與寫 `reports/x`、`users/alice/private/x`、`food_maps/m/comments/x` |

- [ ] **Step 4：確認測試會失敗。** 先建立只有外殼、沒有任何 `allow` 的 `firestore.rules`，執行 `make test_rules`。預期：正向案例全部失敗，負向案例通過。
- [ ] **Step 5：填入 §3.3 的共用函式與 `users`、`favors`、`ugc_notes` 三段**，再執行 `make test_rules`。預期：全部通過。
- [ ] **Step 6：在 `node_modules` 存在的情況下執行 `flutter analyze .`**。預期：零 issue。

**驗收**：`make test_rules` 結束碼為 0；`flutter analyze .` 零 issue；`firebase.json` 的 `flutter` 內容與修改前相同。

### Task 2：共編地圖的規則與測試（AC-5 ～ AC-11、AC-14 ～ AC-16）

- [ ] **Step 1：補上 helper。**

```javascript
const newMap = (uid, over) => ({
  title: '台北拉麵',
  description: '',
  owner_uid: uid,
  owner_name: uid,
  invite_code: CODE,
  member_uids: [uid],
  member_names: { [uid]: uid },
  item_count: 0,
  created_at_ms: 1,
  updated_at_ms: 1,
  ...over,
});
const newItem = (uid, id, over) => ({
  restaurant: restaurant(id),
  added_by_uid: uid,
  added_by_name: uid,
  note: '',
  added_at_ms: 1,
  votes: {},
  ...over,
});
const invite = (mapId, uid) => ({ map_id: mapId, owner_uid: uid });

// alice＝建立者、bob 與 carol＝成員、eve＝非成員；ramen 由 bob 推薦，old 由已退出的 dave 推薦。
const seedSharedMap = () =>
  seed([
    ['food_maps/m', newMap('alice', {
      member_uids: ['alice', 'bob', 'carol'],
      member_names: { alice: 'alice', bob: 'bob', carol: 'carol' },
      item_count: 2,
    })],
    [`food_map_invites/${CODE}`, invite('m', 'alice')],
    ['food_maps/m/items/ramen', newItem('bob', 'ramen', { votes: { carol: 1 } })],
    ['food_maps/m/items/old', newItem('dave', 'old')],
  ]);
const map = (db, id = 'm') => doc(db, 'food_maps', id);
const item = (db, id = 'ramen') => doc(db, 'food_maps/m/items', id);

const joinMap = (db, uid) =>
  runTransaction(db, async (tx) => {
    const uids = (await tx.get(map(db))).data().member_uids;
    if (uids.includes(uid)) return 'already';
    tx.update(map(db), {
      member_uids: [...uids, uid],
      [`member_names.${uid}`]: uid,
      updated_at_ms: 2,
    });
    return 'joined';
  });
// createMap：交易內先讀邀請碼，已存在則回傳 null；否則同時寫入地圖與邀請碼。
// importItems：交易內先讀地圖與每一間餐廳，只寫入不存在的，再更新 item_count 與 updated_at_ms。
```

- [ ] **Step 2：寫正向測試。**

| 測試 | 內容 |
| --- | --- |
| **AC-5** 建立 | `createMap` 成功；撞碼時回傳 null 且不出錯 |
| **AC-5** 長度 | 標題 40 個中文字、20 個 emoji，說明 120 個中文字、60 個 emoji 都成功；標題 41 個英文字母、空標題、說明 121 個英文字母都拒絕 |
| **AC-6** 加入 | 讀邀請碼取得地圖 ID，`joinMap` 得到 `joined`，重複執行得到 `already` |
| **AC-7** 讀取 | 以 `array-contains` 列出自己的地圖、讀取地圖、列出餐廳 |
| **AC-8** 匯入 | 加入 1 間；一次匯入 401 間，其中 1 間已存在，最後 `item_count` 正確 |
| **AC-8** 投票 | 依序送出 `1`、`-1`、刪除、再刪除一次 |
| **AC-8** 短評與移除 | 推薦人與建立者各執行一次：改成 140 個中文字、改成 70 個 emoji、移除餐廳，都在交易內同時更新地圖 |
| **AC-9** 退出 | `arrayRemove`、刪除自己的名稱、更新時間 |
| **AC-9** 刪除地圖 | 一批刪除 500 間餐廳，再刪除地圖與已遺失的邀請碼；另測邀請碼存在的情況 |
| **AC-10** 不存在 | 地圖、邀請碼、成員地圖內的餐廳，`exists()` 都是 false |
| **R-5** | 成員對不存在的餐廳投票與取消投票，錯誤碼都是 `not-found`；非成員得到 `permission-denied` |
| **AC-16 基準** | 地圖與 `invite_code` 相符時可單獨建立邀請碼，證明 AC-16 的負向案例只差一個條件 |

- [ ] **Step 3：寫負向測試。** 每個案例都從合法內容出發，只改一處。

| 群組 | 案例 |
| --- | --- |
| **AC-14** 讀取與刪除 | 列出全部；列出他人的地圖；成員刪除地圖 |
| **AC-14** 成員更新 | 建立者退出；成員改 `owner_uid`、`invite_code`、`title`；建立者改 `title`；成員踢人；退出時連帶踢人、改他人名稱、改標題；退出卻留下名稱；`item_count` 為負、為小數；`updated_at_ms` 非整數；**現任成員重複加入自己** |
| **AC-14** 非成員更新 | 改 `item_count`；替他人加入；加入時多帶一人、清掉既有成員、重複塞入 uid、改他人名稱、改標題、名稱非字串；只改 `updated_at_ms` |
| **AC-14** 建立 | 放入他人 uid、他人名稱；冒用建立者；額外欄位；`item_count` 為 99；邀請碼長度不是 8 |
| **AC-14** 建立時型別錯誤 | `title: ['x']`、`description: []`、`owner_name: 1`、`invite_code` 為 8 個元素的陣列、`member_names: { eve: 1 }`、`created_at_ms: 'x'`、`updated_at_ms: 'x'` |
| **AC-15** 非成員 | 讀取、列出、新增、投票；已退出的推薦人讀取、改短評、移除 |
| **AC-15** 新增 | 冒用推薦人；已帶票數；額外欄位；短評 141 字；`restaurant`、`added_by_name`、`note`（用 `['x']`）、`added_at_ms` 型別錯誤 |
| **AC-15** 更新 | 改或刪他人的票；改自己的票時夾帶他人；票值 `99`、`0`、`'1'`；改 `restaurant`、`added_by_uid`、`added_by_name`；短評 141 字；一般成員改他人短評、移除他人推薦；對已移除的餐廳寫入 `note`、以 `merge` 寫入投票；同一批次先新增、再改成他人推薦；同一批次先刪除、再重建成他人推薦 |
| **AC-16** | 列出；指向他人的地圖；冒用建立者；**替他人的地圖補建遺失的邀請碼**（代碼相符但不是建立者）；與地圖的 `invite_code` 不一致；額外欄位；建立者修改；非建立者刪除 |
| **AC-11** | 在 T1 的路徑表補上 `food_maps`、`food_maps/items`、`food_map_invites`；另加「刪除不存在的邀請碼」 |

- [ ] **Step 4：確認測試會失敗。** 執行 `make test_rules`，預期正向測試全部失敗。
- [ ] **Step 5：填入 §3.3 其餘規則**，再執行 `make test_rules`。預期：全部通過，約 160 個測試，6 秒左右。

**驗收**：`make test_rules` 全部通過；`firestore.rules` 與 §3.3 一致。若需要偏離 §3.3，先回報理由。

### Task 3：CI（AC-18、AC-20）

- [ ] **Step 1：在 `pr-check.yml` 的 `jobs:` 下新增**，`analyze-and-test` 不變：

```yaml
  firestore-rules:
    name: Firestore Rules
    runs-on: ubuntu-latest
    timeout-minutes: 10

    permissions:
      contents: read

    defaults:
      run:
        working-directory: flutter_restaruant/flutter_restaruant/firestore_tests

    steps:
      - name: Checkout repository
        uses: actions/checkout@v7
        with:
          persist-credentials: false

      - name: Set up Node.js
        uses: actions/setup-node@v7
        with:
          node-version: '24'

      - name: Set up Java
        uses: actions/setup-java@v6
        with:
          distribution: 'temurin'
          java-version: '21'

      - name: Install dependencies
        run: npm ci --ignore-scripts

      - name: Run Firestore rules tests
        run: npm test
```

版本依據（2026-12-27 以 `gh api` 查詢最新 release）：`checkout` v7.0.1、`setup-node` v7.2.0、`setup-java` v6.3.0。`checkout@v7` 與 `setup-java@v6` 是 repo 現有用法。`website.yml` 仍使用 `setup-node@v5`，本次不改。

- [ ] **Step 2：驗證**，在 repo 根目錄執行：

```bash
ruby -ryaml -e 'puts YAML.load_file(".github/workflows/pr-check.yml")["jobs"].keys'
rtk proxy grep -rnE "firestore:rules|deploy --only" .github/workflows
```

預期：第一個指令列出兩個 job；第二個指令只有 `website.yml` 的 `deploy --only hosting`。

**驗收**：新 job 不含任何 `secrets`。實際執行結果在 PR 建立後由 CI 紀錄確認。

### Task 4：部署與回復手冊（AC-19、AC-21、AC-22）

- [ ] **Step 1：新增 `docs/manuals/firestore-rules-guide.md`**，內容必須包含下列各節。指令都在 App 目錄執行。

**(1) 本機測試**：需要 Node 24.12 以上與 Java 21 以上，執行 `make test_rules`。首次執行會下載約 130 MB 的模擬器。升級到 `firebase-tools` 16 時，Java 須同時升到 25，CI 也要一起改。

**(2) 部署前**

1. 確認 E-10.2 已發布，且 `main` 的 `Firestore Rules` 檢查通過。
2. 備份：Firebase Console → Firestore → Rules，將線上規則全文存成 `~/firestore-rules-backup/<日期時間>.rules`。**備份與差異都不得放進 repo、PR 或 issue。**
3. 比對：`diff -u ~/firestore-rules-backup/<檔名> firestore.rules`。若線上規則有 repo 沒有的路徑，先確認是否仍在使用，確認前不得部署。
4. 先試跑，只檢查規則能否編譯，不會發布規則（CLI 註明仍可能啟用專案所需的 API）：

```bash
./firestore_tests/node_modules/.bin/firebase login
./firestore_tests/node_modules/.bin/firebase deploy --only firestore:rules --project findrestaurant-c80ea --dry-run
```

**(3) 部署**：同一個指令去掉 `--dry-run`。一定要保留 `--only firestore:rules`。部署後不得再從 Console 直接修改規則，否則下次部署會被覆蓋。

**(4) 生效時間**：新查詢最久約 1 分鐘，完全生效最久約 10 分鐘。等 10 分鐘後再開始驗證。

**(5) 驗證清單**：使用測試帳號 A、B，完成後刪除測試資料。

| 路徑 | 操作 | 預期 |
| --- | --- | --- |
| `users` | 以新的 Email 註冊 | Console 出現 `users/{uid}`，有三個欄位。App 不會顯示這項寫入的錯誤，必須看 Console |
| `favors` 舊版 | Rules Playground 模擬 `update /favors/{A}`，身分分別為 A 與 B | A 允許，B 拒絕 |
| `favors` 搬移 | 在 Console 為 A 建立 `favors/{A}`，加一個字串欄位 `test-1`，值為 `{"id":"test-1","name":"測試餐廳"}`；重新啟動 App 並打開最愛頁 | 出現「測試餐廳」；主文件多了 `_migratedAt` |
| `favors/items` | 新增與移除最愛，重新啟動 App | 結果保留 |
| `ugc_notes` | 登入後打開探店筆記 | 正常顯示 |
| 地圖：加入 | A 建立地圖，B 以邀請碼加入 | B 的清單出現該地圖 |
| 地圖：字數 | A 以 40 個中文字的標題建立地圖 | 成功 |
| 地圖：編輯 | B 加餐廳、投票、改票、取消投票、改短評 | 都成功，A 重新整理後看得到 |
| 地圖：已移除的餐廳 | B 停在詳情頁，A 移除一間餐廳，B 再對它投票 | B 看到「該餐廳已不存在於地圖中」 |
| **大量匯入** | A 從最愛一次匯入 **至少 50 間** | 全部匯入。失敗代表正式環境以整批計算上限，**立即回復** |
| 地圖：離開與刪除 | B 退出，A 刪除剛才匯入 50 間的地圖 | Console 中的地圖與邀請碼都已刪除 |
| 越權 | Rules Playground：未登入 `get /ugc_notes/x`；以 B 的身分 `get /favors/{A}` | 都拒絕 |

部署後一天內，查看 Console 的 Security Rules 評估圖表，確認拒絕次數沒有異常增加。

**(6) 回復**

- **判斷標準**：等滿 10 分鐘後，驗證清單任何一項應成功的操作被拒絕；或拒絕次數明顯增加，且無法立即說明原因。先回復，再查原因。
- **步驟**：將備份全文貼回 Console 的 Rules 並發布，等 10 分鐘，再重跑驗證清單中失敗的項目。
- **之後**：先補上能重現問題的測試，再修正規則並重新部署。回復期間線上與 repo 不一致，在 issue 註記狀態即可，不要貼出規則內容。

**(7) 日後新增欄位或集合**

1. 先改規則與測試，再部署，等 10 分鐘，最後才發布 App。順序相反時，新版 App 的寫入會全部被拒。
2. 舊版 App 不會送出新欄位，因此新欄位只能加進 `hasOnly`，型別檢查必須容許缺少，例如 `request.resource.data.get('new_field', '') is string`。
3. 修改 `FoodMapEntity` 或 `FoodMapItemEntity` 的長度上限時，規則要一起改；放寬上限時同樣先部署規則。

- [ ] **Step 2：`docs/architecture/file-reference.md` 最後新增一節**「10. Firestore 規則與測試（App 目錄根層）」，列出 `firestore.rules`、`firestore_tests/firestore.rules.test.mjs` 與 `docs/manuals/firestore-rules-guide.md` 的職責。

**驗收**：逐項對照 AC-19、AC-21、AC-22；全文沒有線上規則的內容。

### Task 5：變異驗證與全量回歸（AC-18、AC-20、AC-23）

- [ ] **Step 1：變異驗證。** 逐項修改 `firestore.rules`、在 `firestore_tests/` 執行 `npm test`（不必每次重裝相依套件）、確認指定的測試失敗，再還原。下列結果都已在模擬器驗證：

| 類型 | 修改 | 必須失敗的測試 |
| --- | --- | --- |
| 放寬 | `items` 的 delete 去掉 `isOwnerOrAdder()` | 一般成員移除他人推薦 |
| 放寬 | `items` 的 delete 去掉 `isMapMember()` | 已退出的推薦人移除 |
| 放寬 | 邀請碼 create 去掉 `getAfter(…).data.owner_uid` 一行 | 替他人的地圖補建遺失的邀請碼 |
| 放寬 | 退出規則去掉 `owner_uid != request.auth.uid` | 建立者退出 |
| 放寬 | 加入規則去掉 `concat` 一行 | 加入時多帶一人、清掉既有成員、重複塞入 uid |
| 放寬 | `users` 加上 `allow read: if isSelf(uid)` | `users` 本人讀取 |
| 收緊 | `isSignedIn` 加上 `email_verified == true` | AC-1 ～ AC-10 大量失敗 |
| 收緊 | 地圖 get 改為只限成員 | AC-6、AC-10 |
| 收緊 | 標題上限改成 39 | AC-5 長度 |
| 收緊 | `before` 改為直接取 `resource.data` | R-5 |
| 收緊 | 第一個 `getAfter` 改成 `get` | AC-5 建立 |

- [ ] **Step 2：逐條檢查漏網條件。** 逐一刪除規則中每個 `&&` 條件（含行內）並執行測試，每次都必須至少有一個測試失敗。可在暫存目錄寫一次性腳本，用一個模擬器、每個變異各用一個 `demo-` 專案 ID 平行執行，不進 repo。

  例外是 6 處與 `request.auth.uid` 並用的 `isSignedIn()`：`isSelf`、地圖 list、三條地圖 update、`isMapMember`。未登入時取 `.uid` 就會出錯並拒絕，所以刪除後行為不變，不可能有測試失敗。保留它們是為了可讀性。
- [ ] **Step 3：確認 `firestore.rules` 已還原為 §3.3。**
- [ ] **Step 4：全量回歸**：`make test_rules`、`flutter analyze .`（保留 `node_modules`）、`flutter test`，全部通過。
- [ ] **Step 5：檢查異動範圍**：`lib/`、`test/`、`pubspec.yaml` 沒有變更；待提交清單沒有 `node_modules`、`*.log`、規則備份。

---

## 6. 風險

| # | 風險 | 等級 | 對策 |
| --- | --- | :---: | --- |
| **P-1** | 正式環境可能以整批計算運算式上限，匯入、搬移與刪除地圖都會失敗（規格 R-1） | 🔴 | 部署後立即匯入 50 間；失敗就回復。也可先執行 §8 Q-B 的演練 |
| **P-2** | 兩人幾乎同時加入同一張地圖時，較慢的一方會看到「你沒有執行此操作的權限」，再按一次即可成功。原因是 App 送出完整名單，與最新名單不符時規則會先拒絕，SDK 不會重試。短評、移除餐廳，以及兩人同時新增或匯入同一間餐廳，也有相同的競爭；匯入會先逐筆讀取最多 400 份文件，競爭時間較長 | 🟡 | 規則放寬就等於允許踢人，因此接受。加入地圖的部分要根治，需要 App 改用 `arrayUnion`（§8 Q-A） |
| **P-3** | 模擬器與正式環境可能有其他差異，例如 R-5 的 `not-found` | 🟢 | 驗證清單逐項涵蓋 |
| **P-4** | CI 每次下載約 130 MB 的模擬器，下載失敗會讓檢查失敗 | 🟢 | 重跑即可；經常發生時再加入快取 |

**回滾**：合併本 PR 不會改變線上規則，還原 merge commit 即可。線上規則的回復依手冊第 5 節。

---

## 7. 驗收對照

| AC | 任務 | 驗證 |
| --- | :---: | --- |
| AC-1 ～ AC-4 | T1 | 同名測試 |
| AC-5 ～ AC-9 | T2 | 同名測試 |
| AC-10 | T1、T2 | 最愛主文件在 T1，其餘在 T2 |
| AC-11 | T1、T2 | 七條路徑各五種操作 |
| AC-12、AC-13、AC-17 | T1 | 同名測試 |
| AC-14 ～ AC-16 | T2 | 同名測試 |
| AC-18 | T3、T5 | PR 的 CI 紀錄；T5 變異驗證 |
| AC-19 | T1、T4 | `make test_rules`；手冊 (1) |
| AC-20 | T3 | Step 2 的搜尋結果 |
| AC-21 | T4 | 手冊 (2) ～ (5) |
| AC-22 | T4 | 手冊 (2)、(4)、(6) |
| AC-23 | T5 | Step 4、5 |

---

## 8. 開放問題（待使用者決定）

規格 §8 的 Q-1 ～ Q-4 仍待決定，另有兩項：

| 編號 | 問題 | 預設 |
| --- | --- | --- |
| **Q-A** | P-2 是否讓 App 加入地圖時改用 `arrayUnion`？只對更新後的版本有效 | ✅ 已決定（2026-12-28）：本次不改 App，列為批次的下一項，走完整開發流程 |
| **Q-B** | 規格 Q-4 的另一個選項：在同一個 Firebase 專案暫時建立具名資料庫，部署相同規則並實測 400 筆匯入，完成後刪除。可在不影響使用者的情況下確認 P-1，但專案必須是付費方案，且具名資料庫沒有免費額度 | 不做，依部署後驗證 |

---

## 9. 可選執行方式（Execution Options）

1. **Subagent-driven（推薦）**：依 T1 →（T2 ∥ T3 ∥ T4）→ T5 派發；T5 由未參與實作的 `verifier` 執行。
2. **Parallel session**：建立 worktree 後另開 session，以 `executing-plans` 照本計畫逐項執行。適合主對話 context 已偏高時使用。
