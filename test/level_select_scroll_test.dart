import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diamond_dream/game/levels.dart';
import 'package:diamond_dream/services/progress_store.dart';
import 'package:diamond_dream/ui/screens/level_select_screen.dart';

void main() {
  // The backdrop has a continuous particle ticker, so pumpAndSettle never
  // returns; pump a fixed number of frames instead.
  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    ProgressStore.instance.reset();
    await tester.pumpWidget(const MaterialApp(home: LevelSelectScreen()));
    await settle(tester);
  }

  testWidgets('every chapter and all 100 levels are laid out', (tester) async {
    await pumpScreen(tester);

    for (int ch = 0; ch < LevelCatalog.chapterNames.length; ch++) {
      expect(
        find.text('第 ${ch + 1} 章 · ${LevelCatalog.chapterNames[ch]}'),
        findsOneWidget,
        reason: 'chapter ${ch + 1} header missing',
      );
      expect(find.text(LevelCatalog.chapterSubtitles[ch]), findsOneWidget);
    }
    // 1 unlocked level (id 1) + 99 locked ones, each with a lock glyph.
    expect(find.byIcon(Icons.lock_rounded), findsNWidgets(99));
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('tapping a chapter tab scrolls its levels into view', (tester) async {
    await pumpScreen(tester);

    final tab2 = find.text('2. ${LevelCatalog.chapterNames[1]}');
    expect(tab2, findsOneWidget);
    await tester.tap(tab2);
    await settle(tester);

    final header = find.text('第 2 章 · ${LevelCatalog.chapterNames[1]}');
    final subtitle = find.text(LevelCatalog.chapterSubtitles[1]);
    expect(tester.getTopLeft(header).dy, lessThan(260));
    expect(tester.getTopLeft(header).dy, greaterThan(0));
    expect(tester.getTopLeft(subtitle).dy, greaterThan(0));
    expect(tester.getTopLeft(subtitle).dy, lessThan(500));
    // Chapter 1's section is now off screen.
    expect(
      tester.getTopLeft(find.text('第 1 章 · ${LevelCatalog.chapterNames[0]}')).dy,
      lessThan(0),
    );
  });

  testWidgets('the level list scrolls vertically through the chapters', (tester) async {
    await pumpScreen(tester);

    final before = tester.getTopLeft(find.text('第 1 章 · ${LevelCatalog.chapterNames[0]}')).dy;
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -600));
    await settle(tester);
    final after = tester.getTopLeft(find.text('第 1 章 · ${LevelCatalog.chapterNames[0]}')).dy;
    expect(after, lessThan(before - 200));

    // Some chapter header is on screen and readable.
    final onScreen = <int>[];
    for (int ch = 0; ch < LevelCatalog.chapterNames.length; ch++) {
      final y = tester.getTopLeft(find.text('第 ${ch + 1} 章 · ${LevelCatalog.chapterNames[ch]}')).dy;
      if (y >= 0 && y <= 870) onScreen.add(ch + 1);
    }
    expect(onScreen, isNotEmpty);
  });

  testWidgets('progress beyond chapter 1 opens on that chapter', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    ProgressStore.instance.reset();
    for (int i = 1; i <= 21; i++) {
      // State is updated synchronously; the async save is not awaited in tests.
      ProgressStore.instance.recordResult(i, 1);
    }
    await tester.pumpWidget(const MaterialApp(home: LevelSelectScreen()));
    await settle(tester);

    final h3 = tester.getTopLeft(find.text('第 3 章 · ${LevelCatalog.chapterNames[2]}')).dy;
    expect(h3, lessThan(260));
    expect(find.byIcon(Icons.lock_rounded), findsNWidgets(78));
  });
}
