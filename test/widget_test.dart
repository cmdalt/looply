import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:looply/main.dart';

void main() {
  testWidgets('Smoke test for Smoking Tracker Page', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that the title 'Sigara' is NOT rendered.
    expect(find.text('Sigara'), findsNothing);

    // Verify that the 'NE OLUYOR?' section is NOT rendered.
    expect(find.text('NE OLUYOR?'), findsNothing);

    // Verify that 'Dumansız Süre' label is NOT rendered.
    expect(find.text('Dumansız Süre'), findsNothing);

    // Verify that the timer icon button does NOT exist on the main page.
    expect(find.byIcon(Icons.timer), findsNothing);

    // Verify that 'Hedeflerim' is NOT rendered.
    expect(find.text('Hedeflerim'), findsNothing);
  });

  testWidgets('Navigate to Settings and Add Milestone Page test', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    // Tap on settings button
    final settingsButton = find.byIcon(Icons.edit_rounded);
    expect(settingsButton, findsOneWidget);
    await tester.tap(settingsButton);
    await tester.pumpAndSettle();

    // Verify we are on SettingsPage
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('TARGETS')), findsOneWidget);

    // Find '+' button in the settings page
    final addMilestoneButton = find.byIcon(Icons.add_rounded);
    expect(addMilestoneButton, findsOneWidget);
    await tester.tap(addMilestoneButton);
    await tester.pumpAndSettle();

    // Verify we are on AddMilestonePage
    expect(find.text('Add New Target'), findsOneWidget);
    expect(find.text('Target Title'), findsOneWidget);
    expect(find.text('Duration'), findsOneWidget);
    expect(find.text('Color Selection'), findsOneWidget);

    // Fill in a title
    await tester.enterText(find.widgetWithText(TextField, 'Target Title'), 'TestTarget');
    
    // Tap HEDEFİ EKLE button
    final submitButton = find.text('ADD TARGET');
    expect(submitButton, findsOneWidget);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    // Verify we are back on SettingsPage and the new milestone is present
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('TARGETS')), findsOneWidget);
    expect(find.text('TestTarget'), findsOneWidget);
  });

  testWidgets('Tap on milestone card on main page opens edit dialog in SettingsPage', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    // Verify milestones are displayed on the main page
    expect(find.text('Part 1'), findsOneWidget);

    // Tap on 'Part 1' card
    await tester.tap(find.text('Part 1'));
    await tester.pumpAndSettle();

    // Verify Edit Page is automatically opened for 'Part 1'
    expect(find.text('Edit Target'), findsOneWidget);

    // Verify both back and close buttons are present
    final backButton = find.byIcon(Icons.arrow_back_ios_new_rounded);
    expect(backButton, findsOneWidget);
    final closeButton = find.byIcon(Icons.close_rounded);
    expect(closeButton, findsOneWidget);

    // Tap close button on EditMilestonePage
    await tester.tap(closeButton);
    await tester.pumpAndSettle();

    // Verify we are back on the main page (which contains the settings button)
    expect(find.byIcon(Icons.edit_rounded), findsOneWidget);
  });
}
