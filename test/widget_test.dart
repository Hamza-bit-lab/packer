import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pack_and_carry/main.dart';

void main() {
  AuthGate.minSplash = Duration.zero;

  testWidgets('first launch shows onboarding', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});

    await tester.pumpWidget(const PackerApp());
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Send a parcel'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('returning guest sees the browse feed with Log in / Join', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarding_seen': true});
    FlutterSecureStorage.setMockInitialValues({});

    await tester.pumpWidget(const PackerApp());
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Join'), findsOneWidget);
    // Tapping Log in opens the login screen.
    await tester.tap(find.text('Log in'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
  });
}
