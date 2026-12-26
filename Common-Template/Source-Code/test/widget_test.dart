import 'package:accesstrip/app/accessibility_tokens.dart';
import 'package:accesstrip/app/theme.dart';
import 'package:accesstrip/main.dart';
import 'package:accesstrip/state/settings_controller.dart';
import 'package:accesstrip/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('StatusBadge exposes explicit text and semantics label',
      (tester) async {
    final settings = SettingsController();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: settings,
        child: MaterialApp(
          theme: AccessTripTheme.buildLight(highContrast: true),
          home: const Scaffold(
            body: Center(
              child: StatusBadge(
                label: 'Verified',
                icon: Icons.verified_outlined,
                tone: BadgeTone.verified,
                semanticsLabel: 'Verification status: Verified',
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Verified'), findsOneWidget);
    expect(find.bySemanticsLabel('Verification status: Verified'), findsOneWidget);
  });

  testWidgets('AppShell renders 4 bottom tabs and navigates cleanly',
      (tester) async {
    await tester.pumpWidget(const AccessTripApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Explore'), findsOneWidget);
    expect(find.text('Trips'), findsOneWidget);
    expect(find.text('Reviews'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.text('Trips'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Trips & Routes'), findsOneWidget);

    await tester.tap(find.text('Reviews'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Community Reviews'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Settings & Privacy'), findsOneWidget);
  });

  testWidgets('AppShell renders without overflow at 1.8x text scale',
      (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(
          size: Size(412, 915),
          textScaler: TextScaler.linear(1.8),
        ),
        child: AccessTripApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    expect(find.text('AccessTrip'), findsOneWidget);
  });

  testWidgets('Explore touch targets meet 48dp minimum on navigation bar',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(const AccessTripApp());
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });
}
