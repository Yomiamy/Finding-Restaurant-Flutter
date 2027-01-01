import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_restaruant/domain/domain_barrel.dart';
import 'package:flutter_restaruant/flow/announcement/announcement_barrel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAnnouncementRepository extends Mock
    implements AnnouncementRepository {}

class _Data {
  static const notice = AnnouncementEntity(text: '系統維護中', isBlocking: false);
  static const blocking = AnnouncementEntity(text: '請更新', isBlocking: true);
}

void main() {
  late _MockAnnouncementRepository repo;
  late AnnouncementBloc bloc;

  setUp(() => repo = _MockAnnouncementRepository());

  AnnouncementBloc buildBloc() => bloc = AnnouncementBloc(repository: repo);

  void stubCheck(AnnouncementEntity? result) =>
      when(() => repo.check()).thenAnswer((_) async => result);

  group('AnnouncementBloc 檢查', () {
    blocTest<AnnouncementBloc, AnnouncementState>(
      '檢查結果為 null 時不顯示',
      setUp: () => stubCheck(null),
      build: buildBloc,
      act: (bloc) => bloc.add(const AnnouncementCheckRequested()),
      expect: () => const [
        AnnouncementState(isChecking: true),
        AnnouncementState(),
      ],
    );

    blocTest<AnnouncementBloc, AnnouncementState>(
      '檢查結果有公告時顯示',
      setUp: () => stubCheck(_Data.notice),
      build: buildBloc,
      act: (bloc) => bloc.add(const AnnouncementCheckRequested()),
      expect: () => const [
        AnnouncementState(isChecking: true),
        AnnouncementState(announcement: _Data.notice),
      ],
    );

    for (final (name, result, expected) in const [
      ('仍阻擋', _Data.blocking, AnnouncementState(announcement: _Data.blocking)),
      ('改為公告', _Data.notice, AnnouncementState(announcement: _Data.notice)),
      ('解除', null, AnnouncementState()),
    ]) {
      blocTest<AnnouncementBloc, AnnouncementState>(
        '重新檢查：先進入檢查中，再依結果更新（$name）',
        setUp: () => stubCheck(result),
        build: buildBloc,
        seed: () => const AnnouncementState(announcement: _Data.blocking),
        act: (bloc) => bloc.add(const AnnouncementCheckRequested()),
        expect: () => [
          const AnnouncementState(
            announcement: _Data.blocking,
            isChecking: true,
          ),
          expected,
        ],
      );
    }

    blocTest<AnnouncementBloc, AnnouncementState>(
      '檢查拋出 Error 時解除顯示，錯誤照常往外拋',
      setUp: () => when(
        () => repo.check(),
      ).thenAnswer((_) async => throw StateError('boom')),
      build: buildBloc,
      seed: () => const AnnouncementState(announcement: _Data.blocking),
      act: (bloc) => bloc.add(const AnnouncementCheckRequested()),
      // handler 拋錯時 bloc_test 不會等 expect 的斷言，狀態要在 errors 內檢查。
      errors: () {
        expect(bloc.state, const AnnouncementState());
        return [isA<StateError>()];
      },
    );
  });

  group('AnnouncementBloc 關閉', () {
    blocTest<AnnouncementBloc, AnnouncementState>(
      '關閉公告：隱藏',
      build: buildBloc,
      seed: () => const AnnouncementState(announcement: _Data.notice),
      act: (bloc) => bloc.add(const AnnouncementDismissed()),
      expect: () => const [AnnouncementState()],
    );

    blocTest<AnnouncementBloc, AnnouncementState>(
      '阻擋狀態下收到關閉事件：不變更狀態',
      build: buildBloc,
      seed: () => const AnnouncementState(announcement: _Data.blocking),
      act: (bloc) => bloc.add(const AnnouncementDismissed()),
      expect: () => const <AnnouncementState>[],
    );

    blocTest<AnnouncementBloc, AnnouncementState>(
      '沒有公告時收到關閉事件：不做任何事',
      build: buildBloc,
      act: (bloc) => bloc.add(const AnnouncementDismissed()),
      expect: () => const <AnnouncementState>[],
    );
  });
}
