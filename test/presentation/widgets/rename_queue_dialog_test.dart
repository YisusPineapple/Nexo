import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/presentation/widgets/rename_queue_dialog.dart';

void main() {
  testWidgets(
      'canceling or dismissing with Escape never throws '
      'TextEditingController-after-dispose', (tester) async {
    String? dialogResult = 'unchanged';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                dialogResult = await showRenameQueueDialog(
                  context,
                  initialText: 'Cola 1',
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    // 1. Cancel button flow.
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(dialogResult, isNull);

    // 2. Escape key flow.
    dialogResult = 'unchanged';
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(dialogResult, isNull);

    // 3. Save flow returns edited text.
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Road Trip');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(dialogResult, 'Road Trip');
  });
}
