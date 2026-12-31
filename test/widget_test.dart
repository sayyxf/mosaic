import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mosaic/app.dart';
import 'package:mosaic/core/db/app_database.dart';
import 'package:mosaic/core/db/database_provider.dart';

void main() {
  testWidgets('app starts at onboarding when not onboarded', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const MosaicApp(),
      ),
    );
    // Drift uses real async IO; let it progress outside the fake clock.
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump(const Duration(milliseconds: 300));

    // First onboarding screen (language choice) is visible.
    expect(find.text('Welcome to Mosaic'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
  });

  testWidgets('skip onboarding lands on Home with bottom navigation',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const MosaicApp(),
      ),
    );
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Skip'));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Home'), findsWidgets);
    expect(find.text('Prayer'), findsWidgets);
  });
}
