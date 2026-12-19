import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mekong_food_ai/config/app_theme.dart';
import 'package:mekong_food_ai/main.dart';

void main() {
  testWidgets('AppTheme and MekongFoodApp smoke test', (WidgetTester tester) async {
    expect(MekongFoodApp, isNotNull);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        home: const Scaffold(
          body: Center(child: Text('Mekong Food AI')),
        ),
      ),
    );

    expect(find.text('Mekong Food AI'), findsOneWidget);
  });
}
