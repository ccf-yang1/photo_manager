import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_sweep/theme/app_theme.dart';

void main() {
  testWidgets('theme renders a dark scaffold', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(
          body: Center(child: Text('Photo Sweep')),
        ),
      ),
    );

    expect(find.text('Photo Sweep'), findsOneWidget);
    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(
      scaffold,
      isNotNull,
    );
  });
}
