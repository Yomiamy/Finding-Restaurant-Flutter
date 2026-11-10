import 'dart:async';
import 'dart:ui' as ui;

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_inspector_kit/flutter_inspector_kit.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:logger/logger.dart';
import 'package:zero_inspector_kit/zero_inspector_kit.dart';

import 'features/component/ad/ad_barrel.dart';
import 'domain/domain_barrel.dart';
import 'flow/announcement/announcement_barrel.dart';
import 'app/di/di_barrel.dart';
import 'app/constants/constants_barrel.dart';
import 'features/foundation/style/style_barrel.dart';
import 'features/utils/utils_barrel.dart';
import 'app/firebase_options.dart';
import 'generated/l10n.dart';
import 'features/manager/manager_barrel.dart';
import 'app/routes/routes_barrel.dart';

// For FCM onMessageOpenedApp to open specific page
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  setupInjection();

  final capabilities = platformCapabilities();

  // AdMob 只有 Android／iOS 原生實作。註冊與 MainPage 的取用讀同一個能力，
  // 不支援的平台兩端一起略過（規格 §5.3）。
  if (capabilities.ads) {
    final initFuture = MobileAds.instance.initialize();
    getIt.registerSingleton<BannerADState>(BannerADState(initFuture));
  }

  try {
    await Future.wait([
      Constants.init(),
      // Firebase Init
      Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform),
      S.load(ui.PlatformDispatcher.instance.locale),
      // 於 runApp 前載入，使 isGuest 可被 UI 同步查詢
      SignInManager().loadPrefs(),
      if (kDebugMode) registerSharedPreferencesSource(),
      if (kDebugMode) initZeroInspector(),
    ]);

    // App Check：驗證請求來自正版 App，保護 Firebase AI（Gemini）等後端配額。
    // debug 用 Debug Provider，需先在 Console 登記裝置的 debug token。
    if (kDebugMode) {
      await FirebaseAppCheck.instance.activate(
        providerApple: const AppleDebugProvider(),
        providerAndroid: const AndroidDebugProvider(),
      );
    } else {
      await FirebaseAppCheck.instance.activate(
        providerApple: releaseAppleAppCheckProvider(),
        providerAndroid: const AndroidPlayIntegrityProvider(),
      );
    }

    // 不阻塞 runApp：這次抓取也帶回 AI 參數與 Yelp token，所以要在此就開始；
    // 公告結果由 AnnouncementBloc 接收。
    unawaited(getIt<AnnouncementRepository>().check());

    // FCM 推播：註冊前景／背景訊息處理。需在 runApp 前完成，
    // 才能讀到「點推播冷啟動」的店家，供 SplashPage 跳頁。
    // 無推播能力的平台略過，initialArguments 恆為 null，SplashPage 走一般分支。
    if (capabilities.pushNotifications) {
      await FcmManager().init();
    }
  } catch (e, st) {
    Logger().e('Initialization failed', error: e, stackTrace: st);
  }

  runApp(
    kDebugMode
        ? ZeroInspectorKit.wrapApp(const FindingRestaruantApp())
        : const FindingRestaruantApp(),
  );
}

/// release 的 `providerApple`。
///
/// 此參數同時作用於 iOS 與 macOS。多數 Mac 不支援 App Attest，macOS 改用
/// 於 activate 時會退回 DeviceCheck 的 provider；iOS 維持 App Attest。
@visibleForTesting
AppleAppCheckProvider releaseAppleAppCheckProvider() =>
    defaultTargetPlatform == TargetPlatform.macOS
    ? const AppleAppAttestWithDeviceCheckFallbackProvider()
    : const AppleAppAttestProvider();

class FindingRestaruantApp extends StatelessWidget {
  const FindingRestaruantApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) => PlatformApp(
    navigatorKey: navigatorKey,
    navigatorObservers: kDebugMode
        ? [
            if (inspector != null) inspector!.navigatorObserver,
            InspectorRouteObserver(),
          ]
        : const [],
    localizationsDelegates: const [
      S.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
    ],
    supportedLocales: S.delegate.supportedLocales,
    debugShowCheckedModeBanner: false,
    onGenerateTitle: (context) => S.of(context).main_page_title,
    routes: routesTable,
    // 不做深色模式（darkTheme 指向同一份 light），系統切深色時 app 外觀
    // 維持不變，避免內容淺色底卻配到深色模式的系統 UI。
    material: (_, __) => MaterialAppData(
      theme: AppThemeData.materialLight,
      darkTheme: AppThemeData.materialLight,
      themeMode: ThemeMode.light,
    ),
    // iOS 走 CupertinoApp 分支，`material:` 不生效。CupertinoApp 自身的
    // brightness 預設會跟隨 MediaQuery.platformBrightnessOf，導致系統深色
    // 模式下狀態列圖示轉白、與淺色內容相衝，故在此明確鎖為 light。
    cupertino: (_, __) => CupertinoAppData(theme: AppThemeData.cupertinoLight),
    // 兩個平台的 Material widget 都靠這層解析到同一份 ThemeData
    // （iOS 沒有 MaterialApp 可繼承，Android 則是與內層 Theme 重疊但無害）。
    // 並在此注入全域 ScaffoldMessenger，確保 iOS/macOS 的 CupertinoApp
    // 分支亦具備 ScaffoldMessenger 祖先，可正常彈出 SnackBar（見 UI-9.2）；
    // 以及全域 AppScrollBehavior，啟用全平台與桌面滑鼠拖曳滾動支援。
    // 公告的 bloc 掛在 Navigator 之上：主頁重建後仍記得這次啟動已關閉過。
    // 第一次被主頁讀取時才建立並檢查，登入頁不顯示公告。
    builder: (context, child) => appRootBuilder(
      context,
      BlocProvider<AnnouncementBloc>(
        create: (_) =>
            AnnouncementBloc(repository: getIt<AnnouncementRepository>())
              ..add(const AnnouncementCheckRequested()),
        child: child ?? const SizedBox.shrink(),
      ),
    ),
  );
}

/// 應用程式根節點包覆器。
///
/// 注入全域 [ScaffoldMessenger] 與透明根 [Scaffold]，確保不論 Material
/// 或 Cupertino 路由皆具備 [Scaffold] 祖先，使 [SnackBar] 正常呈現（見 UI-9.2）；
/// 並以 [AppScrollBehavior] 啟用桌面滑鼠拖曳滾動（見 UI-9.4）。
@visibleForTesting
Widget appRootBuilder(BuildContext context, Widget? child) {
  final scrollable = ScrollConfiguration(
    behavior: const AppScrollBehavior(),
    child: child ?? const SizedBox.shrink(),
  );
  final scaffold = Scaffold(
    backgroundColor: Colors.transparent,
    resizeToAvoidBottomInset: false,
    body: scrollable,
  );
  final messenger = ScaffoldMessenger(
    child: scaffold,
  );
  final theme = Theme(
    data: AppThemeData.materialLight,
    child: messenger,
  );
  final ins = kDebugMode ? inspector : null;
  return ins == null
      ? theme
      : FlutterInspectorMagicalTap(
          onTap: () => ins.openDashboard(),
          child: theme,
        );
}
