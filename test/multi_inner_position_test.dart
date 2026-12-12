import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_utils.dart';

void main() {
  testWidgets('multiple attached inner positions scroll together', (
    tester,
  ) async {
    final view = await TestView.pump(
      tester,
      body: IndexedStack(
        children: <Widget>[
          listBody(prefix: 'a'),
          listBody(prefix: 'b'),
        ],
      ),
    );

    // Both scroll views inherit the inner controller through the
    // PrimaryScrollController, so the coordinator sees two inner positions.
    expect(view.innerPositionCount, 2);

    await view.wheel(100);
    expect(view.outer, 100);
    expect(view.innerOffsets, <double>[0, 0]);

    await view.wheel(100);
    expect(view.outer, collapsedExtent);
    expect(view.innerOffsets, <double>[56, 56]);
    expect(view.bodyTop, kToolbarHeight);

    await view.wheel(100);
    expect(view.outer, collapsedExtent);
    expect(view.innerOffsets, <double>[156, 156]);
  });

  testWidgets(
    'TabBarView keeps the header collapsed and preserves each tab offset',
    (tester) async {
      final view = await TestView.pump(
        tester,
        bodyTopMin: kToolbarHeight + kTextTabBarHeight,
        homeWrapper: (Widget home) =>
            DefaultTabController(length: 2, child: home),
        headerSliverBuilder: (BuildContext context, bool innerScrolled) =>
            <Widget>[
              const SliverAppBar(
                pinned: true,
                expandedHeight: expandedHeight,
                title: Text('header'),
                bottom: TabBar(
                  tabs: <Widget>[
                    Tab(text: 'one'),
                    Tab(text: 'two'),
                  ],
                ),
              ),
            ],
        body: TabBarView(
          children: <Widget>[
            listBody(prefix: 'a', key: const PageStorageKey<String>('a')),
            listBody(prefix: 'b', key: const PageStorageKey<String>('b')),
          ],
        ),
      );

      // The collapse extent excludes the toolbar and the tab bar.
      expect(
        view.outerMax,
        expandedHeight - kToolbarHeight - kTextTabBarHeight,
      );

      // A single wheel step that crosses the collapse point is split between
      // the outer header and the active inner position.
      await view.wheel(300);
      expect(view.outer, view.outerMax);
      expect(view.inner, 204);

      // While the page transition runs, both tabs are attached to the inner
      // controller. The header must stay collapsed and the body must stay
      // below the pinned app bar.
      await tester.tap(find.byType(Tab).at(1));
      await tester.pump();
      for (var i = 0; i < 20 && view.innerPositionCount < 2; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(view.innerPositionCount, 2);
      expect(view.outer, view.outerMax);

      await view.settle();
      expect(view.innerPositionCount, 1);
      expect(view.outer, view.outerMax);
      expect(view.inner, 0);

      // The second tab scrolls once the transition is over.
      await view.wheel(100);
      expect(view.inner, 100);

      // Switching back restores the first tab's offset via its PageStorageKey.
      await tester.tap(find.byType(Tab).at(0));
      await view.settle();
      expect(view.innerPositionCount, 1);
      expect(view.outer, view.outerMax);
      expect(view.inner, 204);

      await view.wheel(50);
      expect(view.inner, 254);
    },
  );

  testWidgets('expanding the header on one tab keeps the other tab offset', (
    tester,
  ) async {
    final view = await TestView.pump(
      tester,
      bodyTopMin: kToolbarHeight + kTextTabBarHeight,
      homeWrapper: (Widget home) =>
          DefaultTabController(length: 2, child: home),
      headerSliverBuilder: (BuildContext context, bool innerScrolled) =>
          <Widget>[
            const SliverAppBar(
              pinned: true,
              expandedHeight: expandedHeight,
              title: Text('header'),
              bottom: TabBar(
                tabs: <Widget>[
                  Tab(text: 'one'),
                  Tab(text: 'two'),
                ],
              ),
            ),
          ],
      body: TabBarView(
        children: <Widget>[
          listBody(prefix: 'a', key: const PageStorageKey<String>('a')),
          listBody(prefix: 'b', key: const PageStorageKey<String>('b')),
        ],
      ),
    );

    // Scroll the first tab: the header collapses, then the body scrolls.
    await view.wheel(300);
    expect(view.outer, view.outerMax);
    expect(view.inner, 300 - view.outerMax);

    // Switch to the second tab and pull the header back open.
    await tester.tap(find.byType(Tab).at(1));
    await view.settle();
    expect(view.inner, 0);

    await view.drag(300, PointerDeviceKind.touch);
    expect(view.outer, 0);
    expect(view.inner, 0);
    expect(view.bodyTop, expandedHeight);

    // Switching back restores the first tab's offset without touching the
    // header: it stays expanded and the body list is scrolled again.
    await tester.tap(find.byType(Tab).at(0));
    await view.settle();
    expect(view.outer, 0);
    expect(view.inner, 300 - view.outerMax);
    expect(view.bodyTop, expandedHeight);
    expect(
      tester.getTopLeft(find.text('a 5')).dy,
      expandedHeight + 5 * itemExtent - (300 - view.outerMax),
    );

    // A fling must not treat the restored body offset as "the body is at the
    // top": the header keeps collapsing and the body continues from here.
    final savedInner = view.inner;
    await tester.flingFrom(view.center, const Offset(0, -100), 3000);
    await tester.pump();
    expect(view.outer, lessThan(view.outerMax));
    expect(view.inner, greaterThanOrEqualTo(savedInner - 0.01));
    await view.settle();
    expect(view.outer, view.outerMax);
    expect(view.inner, greaterThan(savedInner));
  });

  testWidgets(
    'a downward fling from a restored tab keeps the header expanded',
    (tester) async {
      final view = await TestView.pump(
        tester,
        bodyTopMin: kToolbarHeight + kTextTabBarHeight,
        homeWrapper: (Widget home) =>
            DefaultTabController(length: 2, child: home),
        headerSliverBuilder: (BuildContext context, bool innerScrolled) =>
            <Widget>[
              const SliverAppBar(
                pinned: true,
                expandedHeight: expandedHeight,
                title: Text('header'),
                bottom: TabBar(
                  tabs: <Widget>[
                    Tab(text: 'one'),
                    Tab(text: 'two'),
                  ],
                ),
              ),
            ],
        body: TabBarView(
          children: <Widget>[
            listBody(prefix: 'a', key: const PageStorageKey<String>('a')),
            listBody(prefix: 'b', key: const PageStorageKey<String>('b')),
          ],
        ),
      );

      // Restore tab 1 while the header is expanded.
      await view.wheel(300);
      await tester.tap(find.byType(Tab).at(1));
      await view.settle();
      await view.drag(300, PointerDeviceKind.touch);
      await tester.tap(find.byType(Tab).at(0));
      await view.settle();
      final savedInner = view.inner;
      expect(view.outer, 0);
      expect(savedInner, 300 - view.outerMax);

      // Scrolling the body back to the top must not collapse the header.
      await tester.flingFrom(view.center, const Offset(0, 100), 1500);
      await tester.pump();
      expect(view.outer, 0);
      expect(view.inner, lessThan(savedInner));
      await view.settle();
      expect(view.outer, 0);
      expect(view.inner, lessThan(savedInner));
    },
  );
}
