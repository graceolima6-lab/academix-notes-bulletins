import 'package:flutter_test/flutter_test.dart';
import 'package:academix_flutter/main.dart';

void main() {
  testWidgets('AcademixApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const AcademixApp());
    expect(find.text('AcadémiX — Gestion des Notes & Bulletins'), findsOneWidget);
  });
}
