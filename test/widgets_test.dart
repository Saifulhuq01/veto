import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veto/core/widgets/count_up.dart';
import 'package:veto/core/widgets/veto_button.dart';
import 'package:veto/core/widgets/veto_toggle.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  testWidgets('VetoToggle reports the flipped value', (tester) async {
    bool? got;
    await tester.pumpWidget(_wrap(VetoToggle(value: false, onChanged: (v) => got = v)));
    await tester.tap(find.byType(VetoToggle));
    expect(got, isTrue);
  });

  testWidgets('VetoButton fires once and ignores taps when disabled', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_wrap(VetoButton(label: 'Engage lockdown', onPressed: () => taps++)));
    await tester.tap(find.text('Engage lockdown'));
    expect(taps, 1);

    await tester.pumpWidget(_wrap(const VetoButton(label: 'Off', onPressed: null)));
    await tester.tap(find.text('Off'), warnIfMissed: false);
    expect(taps, 1);
  });

  testWidgets('RollingDigits shows every character of the time', (tester) async {
    await tester.pumpWidget(_wrap(const RollingDigits(text: '24:59', style: TextStyle(fontSize: 40))));
    for (final c in ['2', '4', ':', '5', '9']) {
      expect(find.text(c), findsOneWidget);
    }
    await tester.pumpWidget(_wrap(const RollingDigits(text: '24:58', style: TextStyle(fontSize: 40))));
    await tester.pumpAndSettle();
    expect(find.text('8'), findsOneWidget);
    expect(find.text('9'), findsNothing);
  });

  testWidgets('CountUp lands on its value', (tester) async {
    await tester.pumpWidget(_wrap(const CountUp(value: 42, style: TextStyle())));
    await tester.pumpAndSettle();
    expect(find.text('42'), findsOneWidget);
  });
}
