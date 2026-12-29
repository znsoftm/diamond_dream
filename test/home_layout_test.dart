import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diamond_dream/services/progress_store.dart';
import 'package:diamond_dream/ui/screens/home_screen.dart';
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
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await settle(tester);

    final screen = physical / dpr;
    final backdrop = tester.getSize(find.byType(Backdrop));
    expect(backdrop.width, moreOrLessEquals(screen.width, epsilon: 0.5));
    expect(backdrop.height, moreOrLessEquals(screen.height, epsilon: 0.5));

    // The title must sit on the horizontal centre of the screen.
    final title = tester.getCenter(find.text('钻石迷情'));
    expect(title.dx, moreOrLessEquals(screen.width / 2, epsilon: 1.0));
  });
}
