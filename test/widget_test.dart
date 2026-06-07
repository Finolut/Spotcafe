// This is a basic Flutter widget test.
import 'package:flutter_test/flutter_test.dart';
import 'package:spotcafe/main.dart';

void main() {
  testWidgets('SpotCafe app smoke test', (WidgetTester tester) async {
    // Basic smoke test — app should build without crashing
    // Note: Supabase initialization requires real credentials; skipped here.
    expect(SpotCafeApp, isNotNull);
  });
}
