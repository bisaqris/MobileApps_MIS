import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mis_app/core/utils/form_validation.dart';

void main() {
  testWidgets('showValidationToast appears above a modal bottom sheet',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SizedBox.shrink()),
      ),
    );

    final rootContext = tester.element(find.byType(Scaffold));
    showModalBottomSheet<void>(
      context: rootContext,
      useRootNavigator: true,
      builder: (_) => const SizedBox(height: 300, child: Text('Sheet')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sheet'), findsOneWidget);

    final sheetContext = tester.element(find.text('Sheet'));
    showValidationToast(sheetContext, 'Mohon lengkapi isian wajib.');
    await tester.pump();

    expect(find.text('Mohon lengkapi isian wajib.'), findsOneWidget);

    // Toast entry is on the root overlay, above the modal route.
    expect(find.byType(Overlay).first, findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Mohon lengkapi isian wajib.'), findsNothing);
  });
}
