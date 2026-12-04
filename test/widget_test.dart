import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oxro_partner/ui/swipe_to_confirm.dart';

void main() {
  testWidgets('Arrival requires a full swipe, not a tap', (tester) async {
    var confirmations = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 320,
            child: SwipeToConfirm(
              label: 'Reached Restaurant',
              onConfirmed: () async {
                confirmations++;
                return true;
              },
            ),
          ),
        ),
      ),
    ));
    final handle = find.byIcon(Icons.double_arrow_rounded);
    expect(handle, findsOneWidget);
    await tester.tap(handle);
    await tester.pumpAndSettle();
    expect(confirmations, 0);
    await tester.drag(handle, const Offset(80, 0));
    await tester.pumpAndSettle();
    expect(confirmations, 0);
    await tester.drag(handle, const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(confirmations, 1);
    expect(find.text('Arrival confirmed'), findsOneWidget);
  });
}
