import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_restaruant/api/dto/ai_model_config.dart';
import 'package:flutter_restaruant/data_layer/repositories/repositories_barrel.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockRemoteConfig extends Mock implements FirebaseRemoteConfig {}

class _Data {
  static const text = '系統維護中';
  static const changedText = '系統維護中（12/27）';
  static const notice = AnnouncementEntity(text: text, isBlocking: false);
  static const blocking = AnnouncementEntity(text: text, isBlocking: true);
}

void main() {
  late _MockRemoteConfig rc;
  late AnnouncementRepo repo;

  setUpAll(() {
    registerFallbackValue(
      RemoteConfigSettings(
        fetchTimeout: Duration.zero,
        minimumFetchInterval: Duration.zero,
      ),
    );
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    rc = _MockRemoteConfig();
    when(() => rc.getString(any())).thenReturn('');
    when(() => rc.setConfigSettings(any())).thenAnswer((_) async {});
    when(() => rc.fetchAndActivate()).thenAnswer((_) async => true);
    repo = AnnouncementRepo(config: AiModelConfig(remoteConfig: rc));
  });

  void stubRemote({String text = _Data.text, String blocking = ''}) {
    when(() => rc.getString('announcement_text')).thenReturn(text);
    when(() => rc.getString('announcement_blocking')).thenReturn(blocking);
  }

  void stubFetchFailure() => when(
    () => rc.fetchAndActivate(),
  ).thenThrow(FirebaseException(plugin: 'remote_config'));

  group('AnnouncementRepo 顯示規則', () {
    test('文字空白時回傳 null，旗標為 true 也一樣', () async {
      for (final text in ['', ' \n\t ']) {
        stubRemote(text: text, blocking: 'true');
        expect(await repo.check(), isNull, reason: '"$text"');
      }
    });

    test('有文字、旗標 false 時回傳可關閉的公告', () async {
      stubRemote(blocking: 'false');
      expect(await repo.check(), _Data.notice);
    });

    test('Android、iOS：有文字、旗標 true、抓取成功時回傳阻擋', () async {
      stubRemote(blocking: 'true');
      try {
        for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
          debugDefaultTargetPlatformOverride = platform;
          expect(await repo.check(), _Data.blocking, reason: '$platform');
        }
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    test('macOS：旗標 true 時仍回傳可關閉的公告', () async {
      stubRemote(blocking: 'true');
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        expect(await repo.check(), _Data.notice);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    test('抓取失敗時不阻擋，改回傳可關閉的公告', () async {
      stubRemote(blocking: 'true');
      stubFetchFailure();
      expect(await repo.check(), _Data.notice);
    });

    test('抓取失敗、上次的旗標是阻擋、該文字已關閉過時回傳 null', () async {
      stubRemote(blocking: 'true');
      stubFetchFailure();
      await repo.markDismissed(_Data.text);
      expect(await repo.check(), isNull);
    });

    test('上次是阻擋、這次抓到不阻擋時，不回傳阻擋', () async {
      stubRemote();
      var blocking = 'true';
      when(
        () => rc.getString('announcement_blocking'),
      ).thenAnswer((_) => blocking);
      when(() => rc.fetchAndActivate()).thenAnswer((_) async {
        blocking = 'false';
        return true;
      });

      expect(await repo.check(), _Data.notice);
    });

    test('關閉過的文字回傳 null，文字改變後再次回傳', () async {
      stubRemote();
      await repo.markDismissed(_Data.text);
      expect(await repo.check(), isNull);

      stubRemote(text: _Data.changedText);
      expect(
        await repo.check(),
        const AnnouncementEntity(text: _Data.changedText, isBlocking: false),
      );
    });

    test('阻擋不受關閉紀錄影響', () async {
      stubRemote(blocking: 'true');
      await repo.markDismissed(_Data.text);
      expect(await repo.check(), _Data.blocking);
    });

    test('Firebase 未初始化時回傳 null、不外拋', () async {
      expect(await AnnouncementRepo().check(), isNull);
    });
  });

  group('AnnouncementRepo 合併抓取', () {
    test('進行中重複呼叫只抓一次，兩邊得到相同結果', () async {
      stubRemote();
      final fetch = Completer<bool>();
      when(() => rc.fetchAndActivate()).thenAnswer((_) => fetch.future);

      final first = repo.check();
      final second = repo.check();
      fetch.complete(true);

      expect(await first, _Data.notice);
      expect(await second, _Data.notice);
      verify(() => rc.fetchAndActivate()).called(1);
    });

    test('結束後再次呼叫會重新抓取', () async {
      stubRemote();

      await repo.check();
      await repo.check();

      verify(() => rc.fetchAndActivate()).called(2);
    });

    test('抓取拋 Error 後，下一次呼叫仍會重新抓取', () async {
      stubRemote();
      when(() => rc.fetchAndActivate()).thenThrow(StateError('boom'));
      await expectLater(repo.check(), throwsStateError);

      when(() => rc.fetchAndActivate()).thenAnswer((_) async => true);
      expect(await repo.check(), _Data.notice);
      verify(() => rc.fetchAndActivate()).called(2);
    });
  });
}
