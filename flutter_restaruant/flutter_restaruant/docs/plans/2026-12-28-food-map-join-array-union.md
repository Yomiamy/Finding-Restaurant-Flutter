# 實作計畫：多人同時加入共編地圖不再被拒絕

- **日期**：2026-12-28
- **規格**：`docs/features/2026-12-28-food-map-join-array-union.md`
- **規模**：S（App 程式 2 行，其餘為測試與文件）
- **實測方式**：本計畫的程式碼已在 PR #225 分支（`fb9f8b5e`）的獨立 clone 執行過，結果見各任務；clone 已刪除

---

## 1. 設計

只改 `joinFoodMapByInviteCode` 交易內寫入 `member_uids` 的值：由完整名單改為 `arrayUnion([uid])`。資料結構、交易、回傳值與方法簽章都不變；`nextUids` 仍用來組回傳的 `FoodMapEntity`。

**為什麼有效**：規則檢查的是寫入後的文件，`arrayUnion` 由伺服器加到最新名單，規則會通過。名單過期改由交易偵測，SDK 收到 `ABORTED` 或 `FAILED_PRECONDITION` 會重新讀取並重試。iOS／macOS（`transaction_runner.cc`）與 Android（`TransactionRunner`）的重試條件相同，而 `permission-denied` 都屬於不重試的錯誤。

### 方案比較

| 方案 | 優點 | 缺點 | 結論 |
| --- | --- | --- | :---: |
| **A. 保留交易＋`arrayUnion`** | 改動最小；回傳值與「已是成員」的判斷都以最新資料為準 | 最多嘗試 5 次，重試前會等待，第一次約 0.5～1.5 秒，之後逐次加長 | ✅ 採用 |
| **B. 不用交易，直接 `update`＋`arrayUnion`** | 沒有重試上限。模擬器 15 人同時加入 5 輪全數成功，每輪不到 0.2 秒 | 見下方 | ❌ |
| **C. A 再調高 `maxAttempts`** | 可容納更多人 | 等待更久，且沒有證據顯示需要 | ❌ |

不採用 B 的理由：

1. **斷線時不會失敗，而是一直等待**（官方標頭檔載明，模擬器實測 8 秒後仍未回應）。畫面會停在送出中，寫入則留在佇列，恢復連線後才生效。交易在離線時會直接失敗。
2. **回傳的地圖可能少了剛加入的人**，要多讀一次才能滿足 AC-6。
3. **同帳號兩台裝置同時加入時結果不穩定**（實測）：名稱相同會重複寫入並改到 `updated_at_ms`，不符合 AC-7。名稱不同時兩種方案都會回 `permission-denied`，不影響選擇。

B 在大量同時加入時確實較好。但邀請碼由人手動輸入，很少有超過 5 人落在同一次讀取到提交之間（推論），因此選 A。日後若收到加入失敗的回報，再改用 B，並補上逾時與重新讀取。

---

## 2. 基底分支（已決定：乙）

| 選項 | 做法 | 影響 |
| --- | --- | --- |
| **甲** | 等 PR #225 合併後，從 `main` 開分支 | 流程最單純，PR 會正常執行 CI |
| **乙（採用）** | 從 `feature/202612/224-firestore-rules-version-control` 開分支，PR base 指向它，#225 合併後改指向 `main` | 可以先做，但 `pr-check.yml` 只在 base 為 `main` 時執行，**改 base 前沒有 CI**；改 base 本身也不會觸發，須再 push 或重開 PR。#225 若再改規則測試，也要跟著 rebase |

使用者於 2026-12-28 選擇乙。分支名稱：`fix/202612/226-food-map-join-array-union`。改 base 前沒有 CI，因此 §4 須在本機全部執行。

---

## 3. 檔案異動與任務

| 任務 | 寫入檔案 | AC | 分級 | 依賴 |
| --- | --- | --- | :---: | :---: |
| **T1** App 改動與單元測試 | `lib/data_layer/datasources/food_map_data_source.dart`（+2 −1）<br>`test/data_layer/datasources/food_map_data_source_test.dart`（+58） | AC-5 ～ AC-7 | 快/便宜 | 無 |
| **T2** 規則測試 | `firestore_tests/firestore.rules.test.mjs`（+49） | AC-1 ～ AC-4 | 快/便宜 | 無 |
| **T3** 更新手冊 `[原地修改]` | `docs/manuals/firestore-rules-guide.md`（1 行） | — | 原地修改 | 無 |

三個任務的檔案互不重疊，可並行；只有 T2 會啟動模擬器（固定使用 8181 埠，不可同時開兩個）。AC-8 由 §4 驗證。

### T1：App 改動與單元測試

- [ ] **Step 1：加測試。** 檔案開頭加上 `import 'dart:async';`，在 `joinFoodMapByInviteCode & fetchMyFoodMaps` 群組的第一個測試後面加入：

```dart
    test('keeps a member who joins between the read and the write', () async {
      final created = await dataSource.createFoodMap(title: '週末聚餐');
      final mapRef = fakeFirestore.collection('food_maps').doc(created.id);

      // nowMsProvider runs after the transaction reads the map and before it writes.
      final racing = FoodMapDataSource(
        firestore: fakeFirestore,
        uidProvider: () => 'user-b',
        displayNameProvider: () => 'Bob',
        nowMsProvider: () {
          unawaited(
            mapRef.update(<String, dynamic>{
              'member_uids': <String>['user-a', 'user-c'],
              'member_names.user-c': 'Carol',
            }),
          );
          return clockMs += 100;
        },
        logger: Logger(level: Level.off),
      );
      await racing.joinFoodMapByInviteCode(created.inviteCode);

      final data = (await mapRef.get()).data()!;
      expect(data['member_uids'], ['user-a', 'user-c', 'user-b']);
      expect(data['member_names'], {
        'user-a': 'Alice',
        'user-b': 'Bob',
        'user-c': 'Carol',
      });
    });

    test(
      'returns the stored map on first join and writes nothing on rejoin',
      () async {
        final created = await dataSource.createFoodMap(title: '週末聚餐');
        final mapRef = fakeFirestore.collection('food_maps').doc(created.id);
        currentUid = 'user-b';
        currentName = 'Bob';

        final first = await dataSource.joinFoodMapByInviteCode(
          created.inviteCode,
        );
        final stored = await dataSource.fetchFoodMapDetail(created.id);
        expect(first.alreadyMember, isFalse);
        expect(first.map, stored.map);
        expect(first.map.memberUids.last, 'user-b');

        final before = (await mapRef.get()).data();
        final second = await dataSource.joinFoodMapByInviteCode(
          created.inviteCode,
        );
        expect(second.alreadyMember, isTrue);
        expect(second.map, stored.map);
        expect((await mapRef.get()).data(), before);
      },
    );
```

- [ ] **Step 2：確認失敗。** `flutter test test/data_layer/datasources/food_map_data_source_test.dart`
  預期只有第一個新測試失敗（AC-5）：應為 `['user-a', 'user-c', 'user-b']`，實際為 `['user-a', 'user-b']`。第二個（AC-6、AC-7）在改動前就會通過，用來防止改壞。
- [ ] **Step 3：改 App。** `joinFoodMapByInviteCode` 內：

```dart
        // 送出完整名單時，若有人先加入，規則會回 permission-denied，SDK 不會重試。
        tx.update(mapRef, <String, dynamic>{
          'member_uids': FieldValue.arrayUnion(<String>[uid]),
          'member_names.$uid': displayName,
          'updated_at_ms': now,
        });
```

- [ ] **Step 4：重跑 Step 2 的指令**，預期全部通過（已實測）。

### T2：規則測試

- [ ] **Step 1：加入新寫法的 helper。** import 加上 `arrayUnion`。既有的 `joinMap` 與 A-10.1 的 AC-6 測試**保持不變**，只在 `joinMap` 上方加註解；`joinMapUnion` 放在它後面：

```js
// 舊版 App 的寫法：送出完整名單。已安裝的版本仍在使用，不可移除。
const joinMap = (db, uid) => /* 不變 */

// 目前的寫法。afterRead 只在第一次讀取後、提交前執行，用來製造競爭。
const joinMapUnion = (db, uid, afterRead) =>
  runTransaction(db, async (tx) => {
    const uids = (await tx.get(map(db))).data().member_uids;
    await afterRead?.();
    afterRead = undefined;
    if (uids.includes(uid)) return 'already';
    tx.update(map(db), {
      member_uids: arrayUnion(uid),
      [`member_names.${uid}`]: uid,
      updated_at_ms: 2,
    });
    return 'joined';
  });
```

- [ ] **Step 2：在 `AC-6 以邀請碼加入` 後面加入測試。** AC-1、AC-2 以巢狀 hook 讓所有人先讀到同一份名單，再由最後一人開始依序提交，因此順序與結果固定：

```js
  // AC 編號見 docs/features/2026-12-28-food-map-join-array-union.md。
  describe('同時加入', () => {
    const expectMembers = async (added, itemCount = 2) => {
      const data = (await getDoc(map(as('alice')))).data();
      const uids = ['alice', 'bob', 'carol', ...added];
      assert.deepEqual(data.member_uids, uids);
      assert.deepEqual(data.member_names, Object.fromEntries(uids.map((uid) => [uid, uid])));
      assert.equal(data.item_count, itemCount);
    };
    for (const [ac, joiners] of [
      ['AC-1', ['eve', 'frank']],
      ['AC-2', ['eve', 'frank', 'grace', 'heidi', 'ivan']],
    ]) {
      test(`${ac} ${joiners.length} 人讀到同一份名單後先後提交`, async () => {
        const join = async ([uid, ...rest]) => {
          if (!uid) return;
          assert.equal(await joinMapUnion(as(uid), uid, () => join(rest)), 'joined');
        };
        await join(joiners);
        await expectMembers(joiners.toReversed());
      });
    }
    test('AC-3 讀取後有成員更新餐廳數', async () => {
      const addItem = () => updateDoc(map(as('bob')), { item_count: 3, updated_at_ms: 5 });
      assert.equal(await joinMapUnion(as('eve'), 'eve', addItem), 'joined');
      await expectMembers(['eve'], 3);
    });
    test('AC-4 舊版 App 先加入', async () => {
      const oldApp = () => joinMap(as('frank'), 'frank');
      assert.equal(await joinMapUnion(as('eve'), 'eve', oldApp), 'joined');
      await expectMembers(['frank', 'eve']);
    });
  });
```

- [ ] **Step 3：執行 `make test_rules`**，預期 176 項全部通過（原有 172 項）。實測新增約 5 秒，總計約 11 秒。
- [ ] **Step 4：確認測試抓得到問題。** 暫時把 `joinMapUnion` 的 `arrayUnion(uid)` 改成 `[...uids, uid]` 再執行，AC-1、AC-2、AC-4 應以 `permission-denied` 失敗（AC-3 仍會通過，因為名單沒有變）。確認後還原。

### T3：更新手冊 `[原地修改]`

- [ ] `docs/manuals/firestore-rules-guide.md` 第 4 節最後的「已知行為」改為：

```markdown
**已知行為**：兩人幾乎同時加入同一張地圖時，舊版 App 較慢的一方可能看到沒有權限的提示，再按一次即可成功；新版會自動重試，可能多等幾秒。這不是回復的理由。
```

**不需要更新的文件**：`file-reference.md`、`overview.md`（只描述職責，沒有新增檔案），以及 A-10.1 的規格 R-9、計畫 P-2 與 Q-A（當時的決策紀錄，對舊版 App 仍然成立）。

---

## 4. 完成前驗證

在 App 目錄執行，前兩項與第三項可並行：

1. `flutter analyze .`：零 issue（已實測）。
2. `flutter test`：全部通過（已實測，943 項）。
3. `make test_rules`：全部通過。
4. `git diff --numstat <基底>...HEAD`：兩個測試檔的刪除行數為 0，且只有 §3 列出的 4 個檔案與本次的規格、計畫；`firestore.rules` 與既有測試的內容沒有變動（AC-8）。

---

## 5. 風險與回復

| 風險 | 等級 | 對策 |
| --- | :---: | --- |
| 很多人同時加入時等待較久，或用完 5 次嘗試後顯示「操作失敗，請稍後再試」 | 🟡 | 再按一次即可，名單不會出錯。模擬器 5 人同時提交 30 輪全數成功，中位數約 6 秒、最長 11 秒；模擬器鎖定文件的時間較長，正式環境未測 |
| 原生 SDK 只核對過重試條件的程式碼，沒有在裝置上重現競爭 | 🟢 | 發布前以兩台裝置各加入一次，確認一般流程正常（寫進 PR 描述，以免漏做） |
| 有人誤刪舊寫法的 `joinMap`，之後改規則時弄壞舊版 App | 🟢 | helper 已加註解 |

**回復**：還原本 PR 即可。寫入後的文件格式與現況相同，沒有資料需要搬移，規則也不必重新部署。

---

## 6. 執行方式（待使用者選擇）

1. **Subagent-driven（建議）**：T1、T2 並行派發，T3 由主進程修改，最後由 `verifier` 執行 §4。
2. **Parallel session**：建立 worktree 後另開 session，以 `executing-plans` 照本計畫逐項執行。
