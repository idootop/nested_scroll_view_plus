import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_utils.dart';

void main() {
  testWidgets(
    'NeverScrollableScrollPhysics disables outer and inner scrolling (#4)',
    (tester) async {
      final view = await TestView.pump(
        tester,
        physics: const NeverScrollableScrollPhysics(),
        body: CustomScrollView(
          physics: const NeverScrollableScrollPhysics(),
          slivers: <Widget>[
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (BuildContext context, int index) =>
                    SizedBox(height: 50, child: Text('item $index')),
                childCount: 100,
              ),
            ),
          ],
        ),
      );

      await view.wheel(100);
      await view.drag(100, PointerDeviceKind.touch);

      expect(view.outer, 0);
      expect(view.inner, 0);
    },
  );

  testWidgets(
    'CupertinoSliverRefreshControl can be used as a header sliver (#8, #11)',
    (tester) async {
      var refreshed = false;
      final view = await TestView.pump(
        tester,
        headerSliverBuilder: (BuildContext context, bool innerScrolled) =>
            <Widget>[
              CupertinoSliverRefreshControl(
                onRefresh: () async {
                  refreshed = true;
                },
              ),
              const SliverAppBar(
                pinned: true,
                expandedHeight: expandedHeight,
                title: Text('header'),
              ),
            ],
      );

      await view.drag(300, PointerDeviceKind.touch);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(tester.takeException(), isNull);
      expect(refreshed, isTrue);
    },
  );

  testWidgets(
    'a fast swipe does not push the outer position past the collapse point (#5)',
    (tester) async {
      final view = await TestView.pump(tester);
      final gesture = await tester.startGesture(view.center);

      // A fast swipe arrives as one large scroll delta: no layout happens
      // between the updates, so the outer position can be pushed past the
      // point where the header is collapsed.
      await gesture.moveBy(const Offset(0, -300));
      await tester.pump();

      expect(view.outer, lessThanOrEqualTo(view.outerMax));
      expect(view.outer, view.outerMax);
      expect(view.inner, 300 - view.outerMax);

      await gesture.up();
      await view.settle();
      expect(view.outer, view.outerMax);
      expect(view.inner, 300 - view.outerMax);
    },
  );
}
