// HydroSync Widget Tests
//
// Note: Full widget tests that pump HydroSyncApp require Firebase to be
// initialized first. These tests cover individual widgets in isolation.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hydrosync/main.dart';

void main() {
  testWidgets('ReportCard renders title and description',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReportCard(
            icon: Icons.water_drop,
            title: 'Water Leakage',
            description: 'Report leaking pipes.',
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('Water Leakage'), findsOneWidget);
    expect(find.text('Report leaking pipes.'), findsOneWidget);
    expect(find.byIcon(Icons.water_drop), findsOneWidget);
  });

  testWidgets('ReportCard onTap callback fires', (WidgetTester tester) async {
    bool tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReportCard(
            icon: Icons.warning,
            title: 'Contaminated Water',
            description: 'Dirty water.',
            onTap: () {
              tapped = true;
            },
          ),
        ),
      ),
    );

    await tester.tap(find.byType(InkWell));
    expect(tapped, isTrue);
  });
}
