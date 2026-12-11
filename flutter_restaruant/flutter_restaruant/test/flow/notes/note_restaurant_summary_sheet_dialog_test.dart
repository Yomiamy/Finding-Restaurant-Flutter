import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/domain/repositories/repositories_barrel.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_restaruant/flow/notes/notes_barrel.dart';
import 'package:flutter_restaruant/flow/restaurant/view/restaurant_detail_page.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/window_size.dart';

class _MockRestaurantDetailRepository extends Mock
    implements RestaurantDetailRepository {}

class _MockFavorRepository extends Mock implements FavorRepository {}

class _Data {
  static const UgcNoteEntity linkedNote = UgcNoteEntity(
    id: 'note_linked',
    title: '一蘭豚骨拉麵初體驗',
    content: '半熟蛋與秘製辣醬必加！',
    authorName: 'Ramen Fan',
    authorAvatarUrl: '',
    isVideo: false,
    coverUrl: '',
    coverAspectRatio: 0.8,
    imageUrls: [''],
    videoUrl: '',
    videoDurationSec: 0,
    restaurantName: '一蘭拉麵',
    restaurantId: 'biz-ichiran',
    createdAtMs: 1700000002000,
  );

  static const RestaurantDetailEntity detail = RestaurantDetailEntity(
    id: 'biz-ichiran',
    name: '一蘭拉麵 台北本店',
    rating: 4.5,
    reviewCount: 328,
    hours: [RestaurantHoursEntity(isOpenNow: true)],
  );
}

void main() {
  const delegates = <LocalizationsDelegate<dynamic>>[
    S.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  late _MockRestaurantDetailRepository mockDetailRepo;
  late _MockFavorRepository mockFavorRepo;

  setUp(() {
    mockDetailRepo = _MockRestaurantDetailRepository();
    mockFavorRepo = _MockFavorRepository();
    when(
      () => mockDetailRepo.fetchYelpRestaurantDetailInfo('biz-ichiran'),
    ).thenAnswer((_) async => _Data.detail);
    when(() => mockFavorRepo.isFavor(any())).thenAnswer((_) async => false);
  });

  Widget buildApp(NoteRestaurantSheetBloc bloc) {
    return MaterialApp(
      locale: const Locale('zh', 'TW'),
      localizationsDelegates: delegates,
      supportedLocales: S.delegate.supportedLocales,
      theme: AppThemeData.materialLight,
      routes: {
        RestaurantDetailPage.routeName: (_) =>
            const Scaffold(body: Text('RestaurantDetailStub')),
      },
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            key: const Key('open_summary_btn'),
            onPressed: () => NoteRestaurantSummarySheet.show(
              context,
              note: _Data.linkedNote,
              bloc: bloc,
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
  }

  testWidgets('expanded（1280）下以無拖曳把手的 Dialog 開啟，點擊進詳情先關閉 Dialog 再 push', (
    tester,
  ) async {
    setWindowSize(tester, kExpandedWindow);
    final bloc = NoteRestaurantSheetBloc(
      repository: mockDetailRepo,
      favorRepository: mockFavorRepo,
      logger: Logger(level: Level.off),
    );
    addTearDown(bloc.close);

    await tester.pumpWidget(buildApp(bloc));
    await tester.tap(find.byKey(const Key('open_summary_btn')));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);

    // AC-11：Dialog 內不顯示 48×4 拖曳把手
    final dragHandleFinder = find.descendant(
      of: find.byType(NoteRestaurantSheetHeader),
      matching: find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.constraints?.maxWidth == ThemeSize.size48 &&
            w.constraints?.maxHeight == ThemeSize.space4,
      ),
    );
    expect(dragHandleFinder, findsNothing);

    await tester.tap(find.byKey(const Key('note_restaurant_sheet_detail_btn')));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsNothing);
    expect(find.text('RestaurantDetailStub'), findsOneWidget);
  });

  testWidgets('compact（390）下維持 BottomSheet 與拖曳把手', (tester) async {
    setWindowSize(tester, kCompactWindow);
    final bloc = NoteRestaurantSheetBloc(
      repository: mockDetailRepo,
      favorRepository: mockFavorRepo,
      logger: Logger(level: Level.off),
    );
    addTearDown(bloc.close);

    await tester.pumpWidget(buildApp(bloc));
    await tester.tap(find.byKey(const Key('open_summary_btn')));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);

    final dragHandleFinder = find.descendant(
      of: find.byType(NoteRestaurantSheetHeader),
      matching: find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.constraints?.maxWidth == ThemeSize.size48 &&
            w.constraints?.maxHeight == ThemeSize.space4,
      ),
    );
    expect(dragHandleFinder, findsOneWidget);
  });
}
