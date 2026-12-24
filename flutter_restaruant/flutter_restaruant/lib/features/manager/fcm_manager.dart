import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../domain/entities/entities_barrel.dart';
import '../../app/constants/constants_barrel.dart';
import '../utils/utils_barrel.dart';
import '../../app/firebase_options.dart';
import '../../flow/main/view/view_barrel.dart';
import '../../main.dart';
import 'sign_in_manager.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // If you're going to use other Firebase services in the background, such as Firestore,
  // make sure you call `initializeApp` before using other Firebase services.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('Handling a background message ${message.messageId}');
}

class FcmManager {
  static final FcmManager _singleton = FcmManager._internal();

  FcmManager._internal();

  factory FcmManager() => _singleton;

  Future<String> get fcmToken async =>
      await FirebaseMessaging.instance.getToken() ?? '';
  late final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  /// 尚未打開的推播餐廳，由下一個進主頁的頁面取出並清空。
  Tuple2? initialArguments;

  /// 推播資料帶有餐廳時，轉成 [MainPage] 接收的 route arguments，否則為 null。
  Tuple2<RestaurantEntity, dynamic>? _argumentsFrom(Map<String, dynamic> data) {
    final String? storeId = data[Constants.fcmNotificationPayloadKeyStoreId];
    if (storeId == null || storeId.isEmpty) return null;
    return Tuple2<RestaurantEntity, dynamic>(
      RestaurantEntity(id: storeId),
      null,
    );
  }

  void _firebaseMessagingOpenHandler(RemoteMessage message) async {
    debugPrint('Handling a message open: ${message.messageId}');

    final arguments = _argumentsFrom(message.data);
    final signInManager = SignInManager();

    // 未登入也不是訪客，表示正停在登入頁：留在原頁，完成後由它帶著餐廳進主頁。
    // 換頁會讓進行中的登入結果沒有頁面接收，使用者登入成功卻停在登入頁。
    if (!signInManager.isGuest && signInManager.accountDto == null) {
      initialArguments = arguments;
      return;
    }

    unawaited(
      navigatorKey.currentState?.pushNamedAndRemoveUntil(
        MainPage.routeName,
        (route) => false,
        arguments: arguments,
      ),
    );
  }

  void _firebaseForegroundMessagingOpenHandler(
    NotificationResponse? notificationResponse,
  ) async {
    String? payload = notificationResponse?.payload;

    debugPrint('Handling a message open: $payload');

    if (payload == null || payload.isEmpty) {
      return;
    }

    Map<String, dynamic> data =
        const JsonDecoder().convert(payload) as Map<String, dynamic>;
    RemoteMessage message = RemoteMessage(data: data);
    _firebaseMessagingOpenHandler(message);
  }

  void _firebaseMessagingForegroundHandler(RemoteMessage message) {
    debugPrint('Handling a foreground message: ${message.messageId}');

    RemoteNotification? notification = message.notification;
    AndroidNotification? android = message.notification?.android;

    if (notification != null && android != null) {
      // Android app 前判顯示通知
      _flutterLocalNotificationsPlugin
          .show(
            id: notification.hashCode,
            title: notification.title,
            body: notification.body,
            notificationDetails: NotificationDetails(
              android: AndroidNotificationDetails(
                Constants.fcmNotificationChannelId,
                Constants.fcmNotificationChannelName,
                channelDescription: Constants.fcmNotificationChannelDescription,
                icon: android.smallIcon,
                importance: Importance.max,
                priority: Priority.high,
                // other properties...
              ),
            ),
            payload: const JsonEncoder().convert(message.data),
          )
          .onError((error, stackTrace) {
            debugPrint('Handling a foreground message error: $error');
          });
    }
  }

  Future<void> init() async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      // For iOS foreground notification
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
            alert: true,
            badge: true,
            sound: true,
          );
    }

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings(UIConstants.fcmNotificationIcon);
    const DarwinInitializationSettings initializationSettingsIos =
        DarwinInitializationSettings();
    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsIos,
        );

    // Foreground messages opened
    await _flutterLocalNotificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: _firebaseForegroundMessagingOpenHandler,
    );
    // Foreground messages display
    FirebaseMessaging.onMessage.listen(_firebaseMessagingForegroundHandler);

    // Background Message
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    //  A Stream which posts a RemoteMessage when the application is opened from a background state.
    FirebaseMessaging.onMessageOpenedApp.listen(_firebaseMessagingOpenHandler);

    // If the application is opened from a terminated state a Future containing a RemoteMessage will be returned.
    // Once consumed, the RemoteMessage will be returned.
    final message = await FirebaseMessaging.instance.getInitialMessage();
    debugPrint('Handling a init message: $message');
    if (message != null) {
      initialArguments = _argumentsFrom(message.data);
      return;
    }

    // App 在前景時收到的推播以本機通知顯示。關閉 App 後才點它，不會觸發
    // onDidReceiveNotificationResponse，也不在 getInitialMessage 裡。
    final launchDetails = await _flutterLocalNotificationsPlugin
        .getNotificationAppLaunchDetails();
    final payload = launchDetails?.notificationResponse?.payload;
    if (payload != null && payload.isNotEmpty) {
      initialArguments = _argumentsFrom(
        jsonDecode(payload) as Map<String, dynamic>,
      );
    }
  }

  Future<void> requestPermission() async {
    try {
      NotificationSettings settings = await FirebaseMessaging.instance
          .requestPermission(
            alert: true,
            announcement: false,
            badge: true,
            carPlay: false,
            criticalAlert: false,
            provisional: false,
            sound: true,
          );
      debugPrint('User granted permission: ${settings.authorizationStatus}');
    } on Exception catch (e) {
      debugPrint('FCM request fail, ${e.toString()}');
    }
  }
}
