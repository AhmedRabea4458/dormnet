import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/features/sessions/presentation/widgets/confirm_session_network_change.dart';
import 'package:dormnet_mini/l10n/generated/app_localizations.dart';

void main() {
  /// Pumps a button that opens the dialog and returns the completer holding
  /// the dialog's result.
  Future<Completer<bool>> open(
    WidgetTester tester, {
    String currentLabel = 'Homeline',
    String nextLabel = 'DormNet',
  }) async {
    final completer = Completer<bool>();

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () async {
                  completer.complete(
                    await confirmSessionNetworkChange(
                      context,
                      currentLabel: currentLabel,
                      nextLabel: nextLabel,
                    ),
                  );
                },
                child: const Text('pick'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('pick'));
    await tester.pumpAndSettle();
    return completer;
  }

  testWidgets('explains that earlier traffic keeps its network', (tester) async {
    await open(tester);

    expect(find.text('Change session network?'), findsOneWidget);
    expect(
      find.text('Traffic measured so far stays recorded as “Homeline”.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'New traffic is recorded as “DormNet”. Monitoring keeps running.',
      ),
      findsOneWidget,
    );
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Change'), findsOneWidget);
  });

  testWidgets('cancelling leaves the change unapplied', (tester) async {
    final result = await open(tester);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(await result.future, isFalse);
    expect(find.text('Change session network?'), findsNothing);
  });

  testWidgets('confirming reports the change', (tester) async {
    final result = await open(tester);

    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();

    expect(await result.future, isTrue);
    expect(find.text('Change session network?'), findsNothing);
  });

  testWidgets('unassigned is named explicitly on both sides', (tester) async {
    await open(tester, currentLabel: 'Unassigned', nextLabel: 'Unassigned');

    expect(
      find.text('Traffic measured so far stays recorded as “Unassigned”.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'New traffic is recorded as “Unassigned”. Monitoring keeps running.',
      ),
      findsOneWidget,
    );
  });
}
