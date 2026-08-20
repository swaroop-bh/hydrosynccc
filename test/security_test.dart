import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hydrosync/models/report_model.dart';
import 'package:hydrosync/pages/admin_dashboard_page.dart';
import 'package:hydrosync/services/notification_service.dart';

void main() {
  group('Security & Authorization Tests', () {
    test('Report ownership validation check', () {
      final report = Report(
        id: 'report_123',
        userId: 'user_abc',
        userName: 'John Doe',
        userEmail: 'john@example.com',
        problemType: 'Water Leakage',
        description: 'Leaking pipe on main street',
        latitude: 12.9716,
        longitude: 77.5946,
        status: ReportStatus.submitted,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Verify owner matching logic
      expect(report.userId == 'user_abc', isTrue);
      expect(report.userId == 'user_xyz', isFalse);
    });

    test('ReportStatus parser falls back to submitted safely for unknown values', () {
      expect(ReportStatus.fromValue('submitted'), equals(ReportStatus.submitted));
      expect(ReportStatus.fromValue('under_review'), equals(ReportStatus.under_review));
      expect(ReportStatus.fromValue('invalid_status_code'), equals(ReportStatus.submitted));
    });

    test('Notification status change filter test', () {
      final notifService = NotificationService.instance;

      // Same status should NOT notify
      expect(
        notifService.isNotifiableStatusChange(ReportStatus.submitted, ReportStatus.submitted),
        isFalse,
      );

      // Transition to major lifecycle states SHOULD notify
      expect(
        notifService.isNotifiableStatusChange(ReportStatus.submitted, ReportStatus.under_review),
        isTrue,
      );
      expect(
        notifService.isNotifiableStatusChange(ReportStatus.under_review, ReportStatus.assigned),
        isTrue,
      );
      expect(
        notifService.isNotifiableStatusChange(ReportStatus.assigned, ReportStatus.in_progress),
        isTrue,
      );
      expect(
        notifService.isNotifiableStatusChange(ReportStatus.in_progress, ReportStatus.resolved),
        isTrue,
      );
    });

    testWidgets('AdminDashboardPage displays Access Denied when user is unauthorized',
        (WidgetTester tester) async {
      // Render AdminDashboardPage
      await tester.pumpWidget(
        const MaterialApp(
          home: AdminDashboardPage(),
        ),
      );

      await tester.pump(const Duration(milliseconds: 100));

      // Access Denied screen must be displayed for non-admin/unauthenticated user
      expect(find.text('Access Denied'), findsOneWidget);
      expect(find.textContaining('administrator privileges'), findsOneWidget);
    });
  });
}
