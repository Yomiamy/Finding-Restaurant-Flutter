import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_restaruant/flow/notes/view/note_detail_page.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

class _Data {
  static const UgcNoteEntity videoNote = UgcNoteEntity(
    id: 'note_video',
    title: '拉麵湯頭實拍',
    content: '濃郁豚骨高湯！',
    authorName: 'Chef Lin',
    authorAvatarUrl: '',
    isVideo: true,
    coverUrl: '',
    coverAspectRatio: 0.75,
    imageUrls: [],
    videoUrl: '',
    videoDurationSec: 15,
    restaurantName: '隱家拉麵',
    restaurantId: 'rest-1',
    createdAtMs: 1700000001000,
  );

  static const UgcNoteEntity photoNote = UgcNoteEntity(
    id: 'note_photo',
    title: '手沖咖啡筆記',
    content: '果香明顯、口感乾淨。',
    authorName: 'Coffee Lover',
    authorAvatarUrl: '',
    isVideo: false,
    coverUrl: '',
    coverAspectRatio: 0.8,
    imageUrls: [''],
    videoUrl: '',
    videoDurationSec: 0,
    restaurantName: '巷口咖啡',
    restaurantId: 'rest-2',
    createdAtMs: 1700000002000,
  );
}

void main() {
  const delegates = <LocalizationsDelegate<dynamic>>[
    S.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  group('NoteDetailPage.embedded（D1-4 / AC-6、AC-9）', () {
    testWidgets('置於可 pop 的宿主路由中不顯示返回鍵且正確顯示傳入食記', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'TW'),
          localizationsDelegates: delegates,
          supportedLocales: S.delegate.supportedLocales,
          theme: AppThemeData.materialLight,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                key: const Key('push_host'),
                onPressed: () {
                  Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          NoteDetailPage.embedded(note: _Data.photoNote),
                    ),
                  );
                },
                child: const Text('Push Host'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('push_host')));
      await tester.pumpAndSettle();

      expect(find.text(_Data.photoNote.title), findsOneWidget);
      expect(find.text(_Data.photoNote.content), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsNothing);
      expect(find.byType(BackButton), findsNothing);
    });

    testWidgets('由影片食記切換為圖片食記後釋放 NoteVideoPlayer 並顯示新食記', (tester) async {
      late StateSetter setHostState;
      UgcNoteEntity current = _Data.videoNote;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'TW'),
          localizationsDelegates: delegates,
          supportedLocales: S.delegate.supportedLocales,
          theme: AppThemeData.materialLight,
          home: StatefulBuilder(
            builder: (context, setState) {
              setHostState = setState;
              return NoteDetailPage.embedded(note: current);
            },
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(NoteVideoPlayer), findsOneWidget);
      expect(find.text(_Data.videoNote.title), findsOneWidget);

      setHostState(() => current = _Data.photoNote);
      await tester.pumpAndSettle();

      expect(find.byType(NoteVideoPlayer), findsNothing);
      expect(find.byType(NoteImageCarousel), findsOneWidget);
      expect(find.text(_Data.photoNote.title), findsOneWidget);
    });

    testWidgets('同 id 更新內容時同步標題與內文；僅文字變更保留輪播狀態，媒體變更則重置', (tester) async {
      late StateSetter setHostState;
      const multiPhotoNote = UgcNoteEntity(
        id: 'n-photo',
        title: '舊標題',
        content: '舊內文',
        authorName: 'Bob',
        authorAvatarUrl: '',
        isVideo: false,
        coverUrl: 'https://example.com/1.jpg',
        coverAspectRatio: 1.0,
        imageUrls: ['https://example.com/1.jpg', 'https://example.com/2.jpg'],
        videoUrl: '',
        videoDurationSec: 0,
        restaurantName: '隱家拉麵',
        restaurantId: 'r1',
        createdAtMs: 100,
      );
      UgcNoteEntity current = multiPhotoNote;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'TW'),
          localizationsDelegates: delegates,
          supportedLocales: S.delegate.supportedLocales,
          theme: AppThemeData.materialLight,
          home: StatefulBuilder(
            builder: (context, setState) {
              setHostState = setState;
              return NoteDetailPage.embedded(note: current);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('舊標題'), findsOneWidget);
      final carouselStateBefore = tester.state(find.byType(NoteImageCarousel));

      // 同 id 只改標題與內文：畫面更新但輪播 State 保留
      setHostState(
        () => current = const UgcNoteEntity(
          id: 'n-photo',
          title: '新標題',
          content: '新內文',
          authorName: 'Bob',
          authorAvatarUrl: '',
          isVideo: false,
          coverUrl: 'https://example.com/1.jpg',
          coverAspectRatio: 1.0,
          imageUrls: ['https://example.com/1.jpg', 'https://example.com/2.jpg'],
          videoUrl: '',
          videoDurationSec: 0,
          restaurantName: '隱家拉麵',
          restaurantId: 'r1',
          createdAtMs: 100,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('新標題'), findsOneWidget);
      expect(find.text('新內文'), findsOneWidget);
      expect(
        identical(
          carouselStateBefore,
          tester.state(find.byType(NoteImageCarousel)),
        ),
        isTrue,
      );

      // 媒體圖片變更時重置輪播 State
      setHostState(
        () => current = const UgcNoteEntity(
          id: 'n-photo',
          title: '新標題',
          content: '新內文',
          authorName: 'Bob',
          authorAvatarUrl: '',
          isVideo: false,
          coverUrl: 'https://example.com/3.jpg',
          coverAspectRatio: 1.0,
          imageUrls: ['https://example.com/3.jpg'],
          videoUrl: '',
          videoDurationSec: 0,
          restaurantName: '隱家拉麵',
          restaurantId: 'r1',
          createdAtMs: 100,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        identical(
          carouselStateBefore,
          tester.state(find.byType(NoteImageCarousel)),
        ),
        isFalse,
      );
    });
  });
}
