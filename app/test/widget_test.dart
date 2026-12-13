import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mmr_printing/main.dart';

void main() {
  testWidgets('Root URL / redirects cleanly to Welcome for Chrome web',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MmrPrintingApp(initialLocation: '/'));
    await tester.pumpAndSettle();

    expect(find.text('Custom prints made in Tagum'), findsOneWidget);
  });

  testWidgets('Welcome -> Guest -> Home -> Ready-Made Shop flow works',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MmrPrintingApp());
    await tester.pumpAndSettle();

    expect(find.text('Custom prints made in Tagum'), findsOneWidget);
    await tester.ensureVisible(find.text('Continue as Guest'));
    await tester.tap(find.text('Continue as Guest'));
    await tester.pumpAndSettle();

    expect(find.text('What will you print today?'), findsOneWidget);
    expect(find.text('Campus tee'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Browse all'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Browse all'));
    await tester.pumpAndSettle();

    expect(find.text('Ready-made shop'), findsOneWidget);
    expect(find.text('Cyber Ronin Tee'), findsOneWidget);
  });

  testWidgets('New Print 3-step wizard opens quote confirm dialog and chat',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MmrPrintingApp(initialLocation: '/print'));
    await tester.pumpAndSettle();

    expect(find.text('What are you printing?'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Choose a saved design'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Choose a saved design'));
    await tester.pumpAndSettle();

    expect(find.text('Choose a design'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Continue'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Review your quote request'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Draft quote message'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Draft quote message'));
    await tester.pumpAndSettle();

    expect(find.text('Send quote request?'), findsOneWidget);
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();

    expect(find.text('MMR Printing'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('Admin Studio orders and workflow stages render cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MmrPrintingApp(initialLocation: '/admin/orders'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin orders'), findsOneWidget);
    expect(find.text('Apokon Print Studio'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Open proof review'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Open proof review').first);
    await tester.pumpAndSettle();

    expect(find.text('Proof review'), findsOneWidget);
    expect(find.text('Pre-flight checks'), findsOneWidget);
  });
}
