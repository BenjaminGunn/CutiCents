// Basic widget test for CutiCents app

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cuticents/main.dart';

void main() {
  testWidgets('App smoke test - app starts successfully', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const CutiCentsApp());

    // Verify that the app renders a MaterialApp
    expect(find.byType(MaterialApp), findsOneWidget);

    // Verify that we have a Scaffold (either loading or home screen)
    expect(find.byType(Scaffold), findsOneWidget);
  });
}
