import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/domain/repositories/repositories_barrel.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_restaruant/flow/notes/notes_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/window_size.dart';

class _MockUgcNoteRepository extends Mock implements UgcNoteRepository {}

class _MockRestaurantDetailRepository extends Mock
    implements RestaurantDetailRepository {}

class _MockFavorRepository extends Mock implements FavorRepository {}

class _CountingNavigatorObserver extends NavigatorObserver {
  int pushCount = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) {
      pushCount++;
    }
    super.didPush(route, previousRoute);
  }
}

class _Data {
  static const UgcNoteEntity videoNote = UgcNoteEntity(
    id: 'note_vid_1',
    title: '15秒直擊炙燒鮭魚握壽司',
    content: '油脂香氣撲鼻！',
    authorName: 'Sushi Lover',
    authorAvatarUrl: '',
    isVideo: true,
    coverUrl: '',
    coverAspectRatio: 1.0,
    imageUrls: [''],
    videoUrl: '',
    videoDurationSec: 15,
    restaurantName: '極上壽司',
    restaurantId: 'biz-sushi',
    createdAtMs: 1700000001000,
  );

  static const UgcNoteEntity photoNote = UgcNoteEntity(
    id: 'note_img_1',
    title: '巷弄裡的手工義大利麵',
    content: '麵體彈牙，醬汁濃郁。',
    authorName: 'Chef Lin',
    authorAvatarUrl: '',
    isVideo: false,
    coverUrl: '',
    coverAspectRatio: 0.8,
    imageUrls: [''],
    videoUrl: '',
    videoDurationSec: 0,
    restaurantName: 'Bella Pasta',
    restaurantId: 'biz-pasta',
    createdAtMs: 1700000002000,
  );

  static const RestaurantDetailEntity sushiDetail = RestaurantDetailEntity(
    id: 'biz-sushi',
    name: '極上壽司 本店',
    rating: 4.8,
    reviewCount: 120,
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

  late _MockUgcNoteRepository mockNoteRepo;
  late _MockRestaurantDetailRepository mockDetailRepo;
  late _MockFavorRepository mockFavorRepo;

  setUp(() async {
    await GetIt.I.reset();
    mockNoteRepo = _MockUgcNoteRepository();
    mockDetailRepo = _MockRestaurantDetailRepository();
    mockFavorRepo = _MockFavorRepository();
    GetIt.I.registerSingleton<RestaurantDetailRepository>(mockDetailRepo);
    GetIt.I.registerSingleton<FavorRepository>(mockFavorRepo);

    when(
      () => mockNoteRepo.fetchNotes(),
    ).thenAnswer((_) async => const [_Data.videoNote, _Data.photoNote]);
    when(
      () => mockDetailRepo.fetchYelpRestaurantDetailInfo('biz-sushi'),
    ).thenAnswer((_) async => _Data.sushiDetail);
    when(() => mockFavorRepo.isFavor(any())).thenAnswer((_) async => false);
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  Widget buildApp(
    NotesFeedBloc bloc, {
    NavigatorObserver? observer,
    bool pushOntoHost = false,
  }) {
    final page = BlocProvider<NotesFeedBloc>.value(
      value: bloc,
      child: const NotesFeedPage(),
    );
    return MaterialApp(
      locale: const Locale('zh', 'TW'),
      localizationsDelegates: delegates,
      supportedLocales: S.delegate.supportedLocales,
      theme: AppThemeData.materialLight,
      navigatorObservers: [if (observer != null) observer],
      routes: {
        NoteDetailPage.routeName: (_) => const Scaffold(body: Text('NoteStub')),
      },
      home: pushOntoHost
          ? Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  key: const Key('open_feed'),
                  onPressed: () => Navigator.of(
                    context,
                  ).push<void>(MaterialPageRoute<void>(builder: (_) => page)),
                  child: const Text('Open Feed'),
                ),
              ),
            )
          : page,
    );
  }

  group('NotesFeedPage master-detail（D2-4 / AC-6、AC-9）', () {
    testWidgets(
      'expanded（1280）：點擊卡片於右欄顯示詳情且不 push、無返回鍵，影片切換至圖片釋放播放器，左欄維持 2 欄瀑布流',
      (tester) async {
        setWindowSize(tester, kExpandedWindow);
        final observer = _CountingNavigatorObserver();
        final bloc = NotesFeedBloc(repository: mockNoteRepo);
        addTearDown(bloc.close);

        await tester.pumpWidget(
          buildApp(bloc, observer: observer, pushOntoHost: true),
        );
        await tester.tap(find.byKey(const Key('open_feed')));
        await tester.pumpAndSettle();
        observer.pushCount = 0;

        // 初始未選取顯示佔位文案
        expect(find.text(S.current.master_detail_placeholder), findsOneWidget);

        // 瀑布流維持 2 欄且無 overflow
        final grid = tester.widget<MasonryGridView>(
          find.byKey(const Key('notes_masonry_grid')),
        );
        final gridDelegate =
            grid.gridDelegate
                as SliverSimpleGridDelegateWithFixedCrossAxisCount;
        expect(gridDelegate.crossAxisCount, 2);
        expect(tester.takeException(), isNull);

        // 點擊影片食記
        await tester.tap(find.byKey(const Key('note_card_note_vid_1')));
        await tester.pumpAndSettle();

        expect(observer.pushCount, 0);
        expect(find.byType(NoteDetailPage), findsOneWidget);
        expect(find.byType(NoteVideoPlayer), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(NoteDetailPage),
            matching: find.byIcon(Icons.arrow_back),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(NoteDetailPage),
            matching: find.byType(BackButton),
          ),
          findsNothing,
        );

        // 切換至圖片食記 → NoteVideoPlayer 釋放
        await tester.tap(find.byKey(const Key('note_card_note_img_1')));
        await tester.pumpAndSettle();

        expect(observer.pushCount, 0);
        expect(find.byType(NoteVideoPlayer), findsNothing);
        expect(find.byType(NoteImageCarousel), findsOneWidget);
        expect(find.text(_Data.photoNote.content), findsOneWidget);
      },
    );

    testWidgets('expanded（1280）：點卡片餐廳標籤以 Dialog 開啟摘要面板（B3）', (tester) async {
      setWindowSize(tester, kExpandedWindow);
      final bloc = NotesFeedBloc(repository: mockNoteRepo);
      addTearDown(bloc.close);

      await tester.pumpWidget(buildApp(bloc));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('note_card_restaurant_tag_note_vid_1')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(NoteRestaurantSummarySheet), findsOneWidget);
    });

    testWidgets('跨斷點 1280 → 390 → 1280：保留選取並恢復右欄，不自動 push', (tester) async {
      setWindowSize(tester, kExpandedWindow);
      final observer = _CountingNavigatorObserver();
      final bloc = NotesFeedBloc(repository: mockNoteRepo);
      addTearDown(bloc.close);

      await tester.pumpWidget(buildApp(bloc, observer: observer));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('note_card_note_img_1')));
      await tester.pumpAndSettle();
      expect(find.byType(NoteDetailPage), findsOneWidget);

      // 縮到 390：退回單欄，不自動 push
      setWindowSize(tester, kCompactWindow);
      await tester.pumpAndSettle();
      expect(find.byType(NoteDetailPage), findsNothing);
      expect(observer.pushCount, 0);

      // 拉回 1280：右欄恢復同一篇食記
      setWindowSize(tester, kExpandedWindow);
      await tester.pumpAndSettle();
      expect(find.byType(NoteDetailPage), findsOneWidget);
      expect(find.text(_Data.photoNote.content), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('compact（390）：點擊卡片仍 push NoteDetailPage 路由', (tester) async {
      setWindowSize(tester, kCompactWindow);
      final bloc = NotesFeedBloc(repository: mockNoteRepo);
      addTearDown(bloc.close);

      await tester.pumpWidget(buildApp(bloc));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('note_card_note_img_1')));
      await tester.pumpAndSettle();

      expect(find.text('NoteStub'), findsOneWidget);
    });
  });
}
