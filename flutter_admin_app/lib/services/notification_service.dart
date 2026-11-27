import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  static const String _channelId = 'nttf_booksphere_alerts';
  static const String _channelName = 'NTTF BookSphere Alerts';
  static const String _channelDescription = 'Sound and visual notifications for book requests, library alerts, and activities';

  StreamSubscription<QuerySnapshot>? _firestoreNotificationSub;
  final Set<String> _seenNotificationIds = {};
  bool _initialLoadDone = false;

  /// Initialize the notification plugin, configure sound channels, and request permissions
  Future<void> initialize() async {
    if (_isInitialized) return;
    if (kIsWeb) {
      // Android local notification plugin & status bar channels are mobile-only;
      // Firestore notification badges/sheets continue working on Web.
      _isInitialized = true;
      return;
    }

    try {
      const AndroidInitializationSettings androidInitSettings = AndroidInitializationSettings('@drawable/ic_stat_notify');
      const DarwinInitializationSettings iosInitSettings = DarwinInitializationSettings(
        requestSoundPermission: true,
        requestBadgePermission: true,
        requestAlertPermission: true,
      );

      const InitializationSettings initSettings = InitializationSettings(
        android: androidInitSettings,
        iOS: iosInitSettings,
      );

      await _notificationsPlugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          if (kDebugMode) {
            print('[NotificationService] Tapped notification with payload: ${response.payload}');
          }
        },
      );

      // Create high-importance Android Notification Channel with sound & vibration
      final androidImplementation = _notificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (androidImplementation != null) {
        const AndroidNotificationChannel channel = AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDescription,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          showBadge: true,
        );

        await androidImplementation.createNotificationChannel(channel);

        // Request runtime permission for Android 13+ (POST_NOTIFICATIONS)
        final granted = await androidImplementation.requestNotificationsPermission();
        if (kDebugMode) {
          print('[NotificationService] Android Notification Permission Granted: $granted');
        }
      }

      _isInitialized = true;
      if (kDebugMode) {
        print('[NotificationService] ✅ Notification service initialized with sound and status bar support.');
      }

      // Start listening to real-time Firestore notification events
      startFirestoreNotificationListener();
    } catch (e) {
      if (kDebugMode) {
        print('[NotificationService] Initialization error: $e');
      }
    }
  }

  /// Display a heads-up notification in the mobile status bar with sound & vibration
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (kIsWeb) return;
    try {
      final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        icon: '@drawable/ic_stat_notify',
        color: const Color(0xFF0284C7),
        styleInformation: const BigTextStyleInformation(''),
      );

      final NotificationDetails platformDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

      await _notificationsPlugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: platformDetails,
        payload: payload,
      );
    } catch (e) {
      if (kDebugMode) {
        print('[NotificationService] Error showing notification: $e');
      }
    }
  }

  /// Listen to real-time additions in the Firestore notifications collection
  void startFirestoreNotificationListener() {
    _firestoreNotificationSub?.cancel();

    try {
      final firestore = FirebaseFirestore.instance;
      _firestoreNotificationSub = firestore
          .collection('notifications')
          .orderBy('timestamp', descending: true)
          .limit(20)
          .snapshots()
          .listen((snapshot) {
        if (!_initialLoadDone) {
          // Pre-populate existing document IDs so we only alert for newly created incoming messages
          for (var doc in snapshot.docs) {
            _seenNotificationIds.add(doc.id);
          }
          _initialLoadDone = true;
          return;
        }

        for (var change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final doc = change.doc;
            if (!_seenNotificationIds.contains(doc.id)) {
              _seenNotificationIds.add(doc.id);
              final data = doc.data() ?? {};
              final title = data['title']?.toString() ?? 'NTTF BookSphere Alert';
              final message = data['message']?.toString() ?? 'You have a new library notification';

              showNotification(
                id: doc.id.hashCode,
                title: title,
                body: message,
                payload: doc.id,
              );
            }
          }
        }
      }, onError: (err) {
        if (kDebugMode) {
          print('[NotificationService] Firestore listener error: $err');
        }
      });
    } catch (e) {
      if (kDebugMode) {
        print('[NotificationService] Error setting up listener: $e');
      }
    }
  }

  /// Send an instant test notification with sound and mobile status bar display
  Future<void> sendTestNotification() async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: '🔔 NTTF BookSphere Alert',
      body: 'Notifications and alert sounds are active on your Android device!',
      payload: 'test_notification',
    );
  }

  void dispose() {
    _firestoreNotificationSub?.cancel();
  }
}
