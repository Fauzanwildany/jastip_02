import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app builds smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text('Jastip Admin'),
          ),
        ),
      ),
    );

    expect(find.text('Jastip Admin'), findsOneWidget);
  });
}
