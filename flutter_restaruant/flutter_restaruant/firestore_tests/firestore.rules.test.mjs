import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  arrayRemove,
  arrayUnion,
  collection,
  collectionGroup,
  deleteDoc,
  deleteField,
  doc,
  getDoc,
  getDocs,
  limit,
  query,
  runTransaction,
  serverTimestamp,
  setDoc,
  setLogLevel,
  updateDoc,
  where,
  writeBatch,
} from 'firebase/firestore';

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

// ---- helpers：資料形狀照 App 實際送出的內容（DTO 的 toJson）----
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

const createMap = (db, uid, code = CODE) =>
  runTransaction(db, async (tx) => {
    const inviteRef = doc(db, 'food_map_invites', code);
    if ((await tx.get(inviteRef)).exists()) return null;
    const ref = doc(collection(db, 'food_maps'));
    tx.set(ref, newMap(uid, { invite_code: code }));
    tx.set(inviteRef, invite(ref.id, uid));
    return ref.id;
  });
// 舊版 App 的寫法：送出完整名單。已安裝的版本仍在使用，不可移除。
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
const importItems = (db, uid, ids) =>
  runTransaction(db, async (tx) => {
    const count = (await tx.get(map(db))).data().item_count;
    const snaps = await Promise.all(ids.map((id) => tx.get(item(db, id))));
    const missing = snaps.filter((s) => !s.exists());
    missing.forEach((s) => tx.set(s.ref, newItem(uid, s.id)));
    tx.update(map(db), { item_count: count + missing.length, updated_at_ms: 3 });
  });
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
      讀取他人: () => getDoc(doc(as('alice'), 'users/bob')),
      列出: () => getDocs(collection(as('alice'), 'users')),
      本人讀取: () => getDoc(doc(as('alice'), 'users/alice')),
      本人刪除: () => deleteDoc(doc(as('alice'), 'users/alice')),
      額外欄位: () => setDoc(doc(as('alice'), 'users/alice'), account('alice', { role: 'admin' })),
      uid與本人不符: () => setDoc(doc(as('alice'), 'users/alice'), account('bob')),
    });
  });
});

describe('favors', () => {
  const legacy = { r1: JSON.stringify(restaurant('r1')), 'r-2': JSON.stringify(restaurant('r-2')) };
  const migrate = async (db, n) => {
    const batch = writeBatch(db);
    range(n).forEach((i) => batch.set(doc(db, `favors/alice/items/r${i}`), restaurant(`r${i}`)));
    await batch.commit();
    await setDoc(doc(db, 'favors/alice'), { _migratedAt: serverTimestamp() }, { merge: true });
  };

  test('AC-2 舊版：讀取並整份覆寫', async () => {
    const ref = doc(as('alice'), 'favors/alice');
    await assertSucceeds(setDoc(ref, legacy));
    await assertSucceeds(getDoc(ref));
    await assertSucceeds(setDoc(ref, { ...legacy, _migratedAt: new Date() }));
    await assertSucceeds(setDoc(ref, {}));
  });
  test('AC-3 新版：列出、新增、覆寫、刪除', async () => {
    const db = as('alice');
    const ref = doc(db, 'favors/alice/items/r1');
    const list = () => getDocs(collection(db, 'favors/alice/items'));
    assert.equal((await assertSucceeds(list())).size, 0);
    await assertSucceeds(setDoc(ref, restaurant('r1')));
    await assertSucceeds(setDoc(ref, restaurant('r1')));
    assert.equal((await assertSucceeds(list())).size, 1);
    await assertSucceeds(deleteDoc(ref));
  });
  test('AC-3 一批搬移 500 筆並標記', async () => {
    await seed([['favors/alice', legacy]]);
    await assertSucceeds(migrate(as('alice'), 500));
  });
  test('AC-10 主文件不存在時回傳不存在', async () => {
    assert.equal((await assertSucceeds(getDoc(doc(as('alice'), 'favors/alice')))).exists(), false);
  });
  describe('AC-12', () => {
    beforeEach(() => seed([['favors/bob', legacy], ['favors/bob/items/r1', restaurant('r1')]]));
    denied({
      讀取他人主文件: () => getDoc(doc(as('alice'), 'favors/bob')),
      覆寫他人主文件: () => setDoc(doc(as('alice'), 'favors/bob'), {}),
      列出主文件: () => getDocs(collection(as('alice'), 'favors')),
      本人刪除主文件: () => deleteDoc(doc(as('bob'), 'favors/bob')),
      列出他人最愛: () => getDocs(collection(as('alice'), 'favors/bob/items')),
      讀取他人最愛: () => getDoc(doc(as('alice'), 'favors/bob/items/r1')),
      寫入他人最愛: () => setDoc(doc(as('alice'), 'favors/bob/items/r2'), restaurant('r2')),
      刪除他人最愛: () => deleteDoc(doc(as('alice'), 'favors/bob/items/r1')),
    });
  });
});

describe('ugc_notes', () => {
  beforeEach(() => seed(range(40).map((i) => [`ugc_notes/n${i}`, { title: 't' }])));
  test('AC-4 已登入者列出 40 筆', async () => {
    const notes = query(collection(as('alice'), 'ugc_notes'), limit(40));
    assert.equal((await assertSucceeds(getDocs(notes))).size, 40);
  });
  describe('AC-13', () => denied({
    新增: () => setDoc(doc(as('alice'), 'ugc_notes/x'), { title: 't' }),
    修改: () => updateDoc(doc(as('alice'), 'ugc_notes/n0'), { title: 'x' }),
    刪除: () => deleteDoc(doc(as('alice'), 'ugc_notes/n0')),
  }));
});

describe('food_maps', () => {
  beforeEach(seedSharedMap);

  test('AC-5 同一次交易建立地圖與邀請碼；撞碼時不寫入也不出錯', async () => {
    assert.ok(await assertSucceeds(createMap(as('eve'), 'eve', 'NEWCODE2')));
    assert.equal(await assertSucceeds(createMap(as('eve'), 'eve', CODE)), null);
  });
  test('AC-5 標題與說明的長度上限以 App 的 String.length 為準', async () => {
    const save = (over) => {
      const db = as('eve');
      return setDoc(doc(collection(db, 'food_maps')), newMap('eve', over));
    };
    await assertSucceeds(save({ title: '麵'.repeat(40), description: '麵'.repeat(120) }));
    await assertSucceeds(save({ title: '🍜'.repeat(20), description: '🍜'.repeat(60) }));
    await assertFails(save({ title: 'a'.repeat(41) }));
    await assertFails(save({ title: '' }));
    await assertFails(save({ description: 'a'.repeat(121) }));
  });
  test('AC-6 以邀請碼加入；重複操作不出錯', async () => {
    const db = as('eve');
    const code = await assertSucceeds(getDoc(doc(db, 'food_map_invites', CODE)));
    assert.equal(code.data().map_id, 'm');
    assert.equal(await assertSucceeds(joinMap(db, 'eve')), 'joined');
    assert.equal(await assertSucceeds(joinMap(db, 'eve')), 'already');
  });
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
  test('AC-7 列出自己的地圖、讀取詳情與全部餐廳', async () => {
    const db = as('bob');
    const mine = query(collection(db, 'food_maps'), where('member_uids', 'array-contains', 'bob'));
    assert.equal((await assertSucceeds(getDocs(mine))).size, 1);
    await assertSucceeds(getDoc(map(db)));
    assert.equal((await assertSucceeds(getDocs(collection(db, 'food_maps/m/items')))).size, 2);
  });
  test('AC-9 成員退出', () => assertSucceeds(updateDoc(map(as('bob')), {
    member_uids: arrayRemove('bob'),
    'member_names.bob': deleteField(),
    updated_at_ms: 9,
  })));
  test('AC-9 建立者刪除 500 間餐廳、地圖與已遺失的邀請碼', async () => {
    await seed(range(498).map((i) => [`food_maps/m/items/r${i}`, newItem('bob', `r${i}`)]));
    await env.withSecurityRulesDisabled((ctx) =>
      deleteDoc(doc(ctx.firestore(), 'food_map_invites', CODE)));
    const db = as('alice');
    const items = await getDocs(collection(db, 'food_maps/m/items'));
    assert.equal(items.size, 500);
    const batch = writeBatch(db);
    items.forEach((s) => batch.delete(s.ref));
    await assertSucceeds(batch.commit());
    const last = writeBatch(db);
    last.delete(map(db));
    last.delete(doc(db, 'food_map_invites', CODE));
    await assertSucceeds(last.commit());
  });
  test('AC-9 建立者一併刪除地圖與邀請碼', async () => {
    const db = as('alice');
    const batch = writeBatch(db);
    batch.delete(map(db));
    batch.delete(doc(db, 'food_map_invites', CODE));
    await assertSucceeds(batch.commit());
  });
  test('AC-10 地圖、邀請碼、餐廳不存在時回傳不存在', async () => {
    const db = as('bob');
    for (const path of ['food_maps/none', 'food_map_invites/NONE2345', 'food_maps/m/items/none']) {
      assert.equal((await assertSucceeds(getDoc(doc(db, path)))).exists(), false);
    }
  });

  describe('AC-14', () => {
    const update = (uid, data) => updateDoc(map(as(uid)), { updated_at_ms: 9, ...data });
    const create = (over) => setDoc(doc(as('eve'), 'food_maps/new'), newMap('eve', over));
    denied({
      列出全部: () => getDocs(collection(as('bob'), 'food_maps')),
      列出他人的地圖: () => getDocs(query(collection(as('eve'), 'food_maps'),
        where('member_uids', 'array-contains', 'alice'))),
      成員刪除地圖: () => deleteDoc(map(as('bob'))),
      建立者退出: () => update('alice', {
        member_uids: ['bob', 'carol'], 'member_names.alice': deleteField(),
      }),
      成員改owner_uid: () => update('bob', { owner_uid: 'bob' }),
      成員改invite_code: () => update('bob', { invite_code: 'ZZZZZZZZ' }),
      成員改title: () => update('bob', { title: 'x' }),
      建立者改title: () => update('alice', { title: 'x' }),
      成員把updated_at_ms改成非整數: () => update('bob', { updated_at_ms: 'x' }),
      成員踢人: () => update('bob', {
        member_uids: ['alice', 'bob'], 'member_names.carol': deleteField(),
      }),
      退出時連帶踢人: () => update('bob', {
        member_uids: ['alice'], 'member_names.bob': deleteField(),
      }),
      退出時改他人名稱: () => update('bob', {
        member_uids: ['alice', 'carol'],
        'member_names.bob': deleteField(),
        'member_names.carol': 'x',
      }),
      退出時改標題: () => update('bob', {
        member_uids: ['alice', 'carol'], 'member_names.bob': deleteField(), title: 'x',
      }),
      退出卻留下名稱: () => update('bob', { member_uids: ['alice', 'carol'] }),
      非成員改item_count: () => update('eve', { item_count: 9 }),
      item_count為負: () => update('bob', { item_count: -1 }),
      item_count暴增: () => update('bob', { item_count: 1003 }),
      item_count非整數: () => update('bob', { item_count: 1.5 }),
      替他人加入: () => update('eve', {
        member_uids: ['alice', 'bob', 'carol', 'mallory'], 'member_names.mallory': 'x',
      }),
      加入時多帶一人: () => update('eve', {
        member_uids: ['alice', 'bob', 'carol', 'eve', 'mallory'], 'member_names.eve': 'x',
      }),
      加入時清掉既有成員: () => update('eve', { member_uids: ['eve'], 'member_names.eve': 'x' }),
      加入時重複塞入uid: () => update('eve', {
        member_uids: ['alice', 'bob', 'carol', 'eve', 'eve'], 'member_names.eve': 'x',
      }),
      現任成員重複加入自己: () => update('bob', {
        member_uids: ['alice', 'bob', 'carol', 'bob'], 'member_names.bob': 'x',
      }),
      非成員只改updated_at_ms: () => update('eve', {}),
      加入時改他人名稱: () => update('eve', {
        member_uids: ['alice', 'bob', 'carol', 'eve'],
        'member_names.eve': 'x',
        'member_names.bob': 'x',
      }),
      加入時名稱非字串: () => update('eve', {
        member_uids: ['alice', 'bob', 'carol', 'eve'], 'member_names.eve': 1,
      }),
      加入時名稱過長: () => update('eve', {
        member_uids: ['alice', 'bob', 'carol', 'eve'], 'member_names.eve': 'x'.repeat(257),
      }),
      加入時改標題: () => update('eve', {
        member_uids: ['alice', 'bob', 'carol', 'eve'], 'member_names.eve': 'x', title: 'x',
      }),
      建立時放入他人uid: () => create({ member_uids: ['eve', 'bob'] }),
      建立時放入他人名稱: () => create({ member_names: { eve: 'e', bob: 'b' } }),
      建立時冒用建立者: () => create({ owner_uid: 'bob' }),
      建立時帶額外欄位: () => create({ pinned: true }),
      建立時item_count不為0: () => create({ item_count: 99 }),
      建立時邀請碼長度不是8: () => create({ invite_code: 'ABC' }),
    });
    const wrongTypes = {
      title: ['x'],
      description: [],
      owner_name: 1,
      invite_code: [...CODE],
      member_names: { eve: 1 },
      created_at_ms: 'x',
      updated_at_ms: 'x',
    };
    for (const [field, value] of Object.entries(wrongTypes)) {
      denied({ [`建立時${field}型別錯誤`]: () => create({ [field]: value }) });
    }
  });
});

describe('food_maps/items', () => {
  beforeEach(seedSharedMap);

  test('AC-8 加入一間；一次匯入 400 間並略過已存在的', async () => {
    const db = as('carol');
    await assertSucceeds(importItems(db, 'carol', ['new']));
    await assertSucceeds(importItems(db, 'carol', ['ramen', ...range(400).map((i) => `r${i}`)]));
    assert.equal((await getDoc(map(db))).data().item_count, 403);
  });
  for (const [who, uid] of [['建立者', 'alice'], ['推薦人', 'bob'], ['一般成員', 'carol']]) {
    test(`AC-8 ${who}投票、改票、取消投票、沒投過也能取消`, async () => {
      const ref = item(as(uid));
      for (const vote of [1, -1, deleteField(), deleteField()]) {
        await assertSucceeds(updateDoc(ref, { [`votes.${uid}`]: vote }));
      }
    });
  }
  for (const [who, uid] of [['推薦人', 'bob'], ['建立者', 'alice']]) {
    test(`AC-8 ${who}改短評並移除餐廳`, async () => {
      const db = as(uid);
      const withMap = (fn, over) => runTransaction(db, async (tx) => {
        await tx.get(map(db));
        await tx.get(item(db));
        fn(tx);
        tx.update(map(db), { updated_at_ms: 5, ...over });
      });
      await assertSucceeds(withMap((tx) => tx.update(item(db), { note: '麵'.repeat(140) })));
      await assertSucceeds(withMap((tx) => tx.update(item(db), { note: '🍜'.repeat(70) })));
      await assertSucceeds(withMap((tx) => tx.delete(item(db)), { item_count: 0 }));
    });
  }
  test('AC-8 加入沒有評論數的餐廳', () => assertSucceeds(
    setDoc(item(as('carol'), 'new'), newItem('carol', 'new', {
      restaurant: { ...restaurant('new'), review_count: null },
    }))));
  test('R-5 對已移除的餐廳投票得到 not-found', async () => {
    for (const vote of [1, deleteField()]) {
      await assert.rejects(updateDoc(item(as('bob'), 'gone'), { 'votes.bob': vote }), { code: 'not-found' });
    }
    await assertFails(updateDoc(item(as('eve'), 'gone'), { 'votes.eve': 1 }));
  });

  describe('AC-15', () => {
    const create = (uid, over) => setDoc(item(as(uid), 'new'), newItem(uid, 'new', over));
    const update = (uid, data, id) => updateDoc(item(as(uid), id), data);
    denied({
      非成員讀取: () => getDoc(item(as('eve'))),
      非成員列出: () => getDocs(collection(as('eve'), 'food_maps/m/items')),
      非成員新增: () => create('eve'),
      非成員投票: () => update('eve', { 'votes.eve': 1 }),
      已退出的推薦人讀取: () => getDoc(item(as('dave'), 'old')),
      已退出的推薦人改短評: () => update('dave', { note: 'x' }, 'old'),
      已退出的推薦人移除: () => deleteDoc(item(as('dave'), 'old')),
      冒用他人為推薦人: () => create('carol', { added_by_uid: 'bob' }),
      新增時已帶票數: () => create('carol', { votes: { carol: 1 } }),
      新增時帶額外欄位: () => create('carol', { pinned: true }),
      新增時短評過長: () => create('carol', { note: 'a'.repeat(141) }),
      新增時restaurant型別錯誤: () => create('carol', { restaurant: 'x' }),
      新增時review_count為NaN: () =>
        create('carol', { restaurant: { ...restaurant('new'), review_count: NaN } }),
      新增時餐廳ID與文件ID不同: () => create('carol', { restaurant: restaurant('ramen') }),
      新增時餐廳ID前有空白: () =>
        setDoc(item(as('carol'), ' ramen'), newItem('carol', ' ramen')),
      新增時餐廳ID後有全形空白: () =>
        setDoc(item(as('carol'), 'ramen\u3000'), newItem('carol', 'ramen\u3000')),
      新增時added_by_name型別錯誤: () => create('carol', { added_by_name: 1 }),
      新增時note型別錯誤: () => create('carol', { note: ['x'] }),
      新增時added_at_ms型別錯誤: () => create('carol', { added_at_ms: 'x' }),
      改他人的票: () => update('bob', { 'votes.carol': -1 }),
      刪他人的票: () => update('bob', { 'votes.carol': deleteField() }),
      改自己的票時夾帶他人: () => update('bob', { 'votes.bob': 1, 'votes.alice': 1 }),
      票值99: () => update('bob', { 'votes.bob': 99 }),
      票值0: () => update('bob', { 'votes.bob': 0 }),
      票值字串: () => update('bob', { 'votes.bob': '1' }),
      改restaurant: () => update('bob', { restaurant: restaurant('x') }),
      改added_by_uid: () => update('bob', { added_by_uid: 'carol' }),
      改added_by_name: () => update('bob', { added_by_name: 'x' }),
      短評過長: () => update('bob', { note: 'a'.repeat(141) }),
      一般成員改他人短評: () => update('carol', { note: 'x' }),
      一般成員移除他人推薦: () => deleteDoc(item(as('carol'))),
      對已移除的餐廳寫入其他欄位: () => update('bob', { note: 'x' }, 'gone'),
      對已移除的餐廳合併寫入投票: () =>
        setDoc(item(as('bob'), 'gone'), { votes: { bob: 1 } }, { merge: true }),
      同一批次先刪除再重建成他人推薦: () => {
        const db = as('bob');
        const batch = writeBatch(db);
        batch.delete(item(db));
        batch.set(item(db), newItem('carol', 'ramen'));
        return batch.commit();
      },
      同一批次先新增再改成他人推薦: () => {
        const db = as('carol');
        const batch = writeBatch(db);
        batch.set(item(db, 'new'), newItem('carol', 'new'));
        batch.update(item(db, 'new'), { added_by_uid: 'bob', 'votes.bob': 1 });
        return batch.commit();
      },
    });
  });
});

describe('food_map_invites', () => {
  beforeEach(async () => {
    await seedSharedMap();
    await seed([['food_maps/evil', newMap('eve', { invite_code: 'EVEEVE22' })]]);
  });
  const create = (code, data) => setDoc(doc(as('eve'), 'food_map_invites', code), data);

  test('基準：指向自己的地圖且代碼一致時可建立', () =>
    assertSucceeds(create('EVEEVE22', invite('evil', 'eve'))));
  describe('AC-16', () => denied({
    列出: () => getDocs(collection(as('alice'), 'food_map_invites')),
    指向他人的地圖: () => create(CODE.replace('A', 'B'), invite('m', 'eve')),
    冒用建立者: () => create('EVEEVE22', invite('evil', 'alice')),
    替他人的地圖補建遺失的邀請碼: async () => {
      await env.withSecurityRulesDisabled((ctx) =>
        deleteDoc(doc(ctx.firestore(), 'food_map_invites', CODE)));
      return create(CODE, invite('m', 'eve'));
    },
    與地圖的invite_code不一致: () => create('OTHER234', invite('evil', 'eve')),
    額外欄位: () => create('EVEEVE22', { ...invite('evil', 'eve'), x: 1 }),
    建立者修改: () => updateDoc(doc(as('alice'), 'food_map_invites', CODE), { map_id: 'evil' }),
    非建立者刪除: () => deleteDoc(doc(as('bob'), 'food_map_invites', CODE)),
  }));
});

describe('AC-11 未登入', () => {
  const docs = {
    'users/alice': account('alice'),
    'favors/alice': {},
    'favors/alice/items/r1': restaurant('r1'),
    'ugc_notes/n1': { title: 't' },
    'food_maps/m': newMap('alice'),
    'food_maps/m/items/ramen': newItem('alice', 'ramen'),
    [`food_map_invites/${CODE}`]: invite('m', 'alice'),
  };
  beforeEach(() => seed(Object.entries(docs)));
  denied({ 'delete 不存在的邀請碼': () => deleteDoc(doc(guest(), 'food_map_invites/NONE2345')) });
  for (const [path, data] of Object.entries(docs)) {
    const parent = path.slice(0, path.lastIndexOf('/'));
    denied({
      [`get ${path}`]: () => getDoc(doc(guest(), path)),
      [`list ${parent}`]: () => getDocs(collection(guest(), parent)),
      [`create ${parent}`]: () => setDoc(doc(guest(), `${parent}/new`), data),
      [`update ${path}`]: () => setDoc(doc(guest(), path), data),
      [`delete ${path}`]: () => deleteDoc(doc(guest(), path)),
    });
  }
});

describe('AC-17 未列出的路徑', () => {
  denied({ '跨集合列出 items': () => getDocs(collectionGroup(as('alice'), 'items')) });
  for (const path of ['reports/x', 'users/alice/private/x', 'favors/alice/other/x', 'food_maps/m/comments/x']) {
    denied({
      [`讀 ${path}`]: () => getDoc(doc(as('alice'), path)),
      [`寫 ${path}`]: () => setDoc(doc(as('alice'), path), { a: 1 }),
    });
  }
});
