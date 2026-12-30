import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diamond_dream/services/progress_store.dart';
import 'package:diamond_dream/ui/screens/glass_home.dart';
import 'package:diamond_dream/ui/screens/level_select_screen.dart';
import 'package:diamond_dream/ui/widgets/common.dart';

void main() {
  // The backdrop has a continuous particle ticker, so pumpAndSettle never
  // returns; pump a fixed number of frames instead.
  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('title screen backdrop fills the whole phone width', (tester) async {
    const physical = Size(1080, 2400);
    const dpr = 2.75;
    tester.view.physicalSize = physical;
    tester.view.devicePixelRatio = dpr;
    addTearDown(tester.view.reset);

    ProgressStore.instance.reset();
    await tester.pumpWidget(const MaterialApp(home: GlassHomeScreen()));
    await settle(tester);

    final screen = physical / dpr;
    final backdrop = tester.getSize(find.byType(Backdrop));
    expect(backdrop.width, moreOrLessEquals(screen.width, epsilon: 0.5));
    expect(backdrop.height, moreOrLessEquals(screen.height, epsilon: 0.5));

    // The title must sit on the horizontal centre of the screen.
    final title = tester.getCenter(find.text('钻石迷情'));
    expect(title.dx, moreOrLessEquals(screen.width / 2, epsilon: 1.0));
  });
  testWidgets('landscape: title screen and level select fill the full width', (tester) async {
    // 2780x1264 physical @2.75 dpr -> a wide, short landscape window.
    const physical = Size(2780, 1264);
    const dpr = 2.75;
    tester.view.physicalSize = physical;
    tester.view.devicePixelRatio = dpr;
    addTearDown(tester.view.reset);

    final screen = physical / dpr;

    ProgressStore.instance.reset();
    await tester.pumpWidget(const MaterialApp(home: GlassHomeScreen()));
    await settle(tester);

    var backdrop = tester.getSize(find.byType(Backdrop));
    expect(backdrop.width, moreOrLessEquals(screen.width, epsilon: 0.5));
    expect(backdrop.height, moreOrLessEquals(screen.height, epsilon: 0.5));
    var title = tester.getCenter(find.text('钻石迷情'));
    expect(title.dx, moreOrLessEquals(screen.width / 2, epsilon: 1.0));

    // Level select: the star counter is pinned to the right edge of the header.
    ProgressStore.instance.reset();
    await tester.pumpWidget(const MaterialApp(home: LevelSelectScreen()));
    await settle(tester);

    backdrop = tester.getSize(find.byType(Backdrop));
    expect(backdrop.width, moreOrLessEquals(screen.width, epsilon: 0.5));
    expect(backdrop.height, moreOrLessEquals(screen.height, epsilon: 0.5));
    final star = tester.getTopRight(find.byIcon(Icons.star_rounded).first);
    expect(star.dx, greaterThan(screen.width - 80));
    // The chapter tabs row spans the whole width as well.
    final tabRow = tester.getSize(find.byType(ListView).first);
    expect(tabRow.width, moreOrLessEquals(screen.width, epsilon: 0.5));

    // Level tiles must not balloon on a wide screen: phone-sized tiles with
    // a number that is readable relative to the tile.
    final tileNumber = find.descendant(
      of: find.byType(GridView).first,
      matching: find.text('1'),
    );
    expect(tileNumber, findsOneWidget);
    final tile = tester.getSize(
      find.ancestor(of: tileNumber, matching: find.byType(AnimatedContainer)).first,
    );
    expect(tile.width, lessThanOrEqualTo(95));
    final number = tester.widget<Text>(tileNumber);
    expect(number.style!.fontSize!, greaterThanOrEqualTo(24));
  });
}
