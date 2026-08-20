import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/report_model.dart';

// ============================================================
// NOTIFICATION SERVICE
// ============================================================

/// Singleton service for managing Firebase Cloud Messaging (FCM) tokens,
/// permissions, and status change notifications.
class NotificationService {
  NotificationService._();

  /// Shared instance of [NotificationService].
  static final NotificationService instance = NotificationService._();

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// Important lifecycle statuses that trigger user notifications.
  static const Set<ReportStatus> _notifiableStatuses = {
    ReportStatus.under_review,
    ReportStatus.assigned,
    ReportStatus.in_progress,
    ReportStatus.resolved,
  };

  /// Initializes FCM, requests permissions, and saves the device token.
  Future<void> initialize() async {
    try {
      // 1. Request notification permissions
      final NotificationSettings settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        // 2. Retrieve initial FCM device token
        final String? token = await _messaging.getToken();
        if (token != null) {
          await saveTokenToCurrentUser(token);
        }

        // 3. Listen for token refreshes
        _messaging.onTokenRefresh.listen((newToken) {
          saveTokenToCurrentUser(newToken);
        });

        // 4. Handle foreground notifications
        FirebaseMessaging.onMessage.listen((RemoteMessage message) {
          debugPrint('Foreground FCM message received: ${message.notification?.title}');
        });
      }
    } catch (e) {
      debugPrint('FCM initialization error: $e');
    }
  }

  /// Saves the FCM device token to the authenticated user's document in Firestore.
  Future<void> saveTokenToCurrentUser(String token) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await _db.collection('users').doc(user.uid).set({
        'fcmToken': token,
        'fcmTokens': FieldValue.arrayUnion([token]),
        'lastTokenUpdate': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving FCM token to Firestore: $e');
    }
  }

  /// Checks whether a status transition requires sending a notification.
  /// Notifies ONLY when status transitions to: Under Review, Assigned, In Progress, or Resolved.
  bool isNotifiableStatusChange(ReportStatus oldStatus, ReportStatus newStatus) {
    if (oldStatus == newStatus) return false;
    return _notifiableStatuses.contains(newStatus);
  }

  /// Dispatches a status change notification record to Firestore for the user.
  /// This record triggers the FCM Cloud Function / push dispatcher and keeps a notification log.
  Future<void> dispatchStatusNotification({
    required Report report,
    required ReportStatus newStatus,
    String? adminComment,
  }) async {
    try {
      final title = 'Report Status Update: ${newStatus.label}';
      final body = 'Your report "${report.problemType}" is now ${newStatus.label}.'
          '${adminComment != null && adminComment.isNotEmpty ? " Note: $adminComment" : ""}';

      // Write notification record to user's notifications subcollection in Firestore
      await _db
          .collection('users')
          .doc(report.userId)
          .collection('notifications')
          .add({
        'reportId': report.id,
        'problemType': report.problemType,
        'status': newStatus.value,
        'statusLabel': newStatus.label,
        'title': title,
        'body': body,
        'adminComment': adminComment,
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
      });

      debugPrint('Status notification dispatched for report ${report.id} -> ${newStatus.label}');
    } catch (e) {
      debugPrint('Error dispatching notification: $e');
    }
  }
}
