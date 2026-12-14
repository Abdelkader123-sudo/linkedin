import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/user_avatar.dart';

void main() {
  test('colors remain stable for the same normalized name', () {
    expect(colorFromName(' Alice '), colorFromName('alice'));
    expect(colorFromName('Alice'), isNot(colorFromName('Bob')));
  });

  testWidgets('shows a bold white uppercase initial and handles empty names', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              UserAvatar(name: '  alice', radius: 24),
              UserAvatar(name: '   '),
            ],
          ),
        ),
      ),
    );

    final avatars = tester.widgetList<CircleAvatar>(find.byType(CircleAvatar));
    expect(avatars.first.radius, 24);
    expect(avatars.first.backgroundColor, colorFromName('  alice'));
    expect(find.text('A'), findsOneWidget);
    expect(find.text('?'), findsOneWidget);

    final initial = tester.widget<Text>(find.text('A'));
    expect(initial.style?.color, Colors.white);
    expect(initial.style?.fontWeight, FontWeight.w800);
  });
}
