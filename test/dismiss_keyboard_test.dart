import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:office_hr/app.dart';

void main() {
  testWidgets('outside taps dismiss input without blocking button taps', (
    tester,
  ) async {
    var pressed = false;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => DismissKeyboardOnTapOutside(child: child!),
        home: Scaffold(
          body: Column(
            children: [
              const TextField(),
              TextButton(
                onPressed: () => pressed = true,
                child: const Text('Submit'),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.tap(find.text('Submit'));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isFalse);
    expect(pressed, isTrue);
  });
}
