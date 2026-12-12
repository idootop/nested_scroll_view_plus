import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nested_scroll_view_plus/nested_scroll_view_plus.dart';

import 'test_utils.dart';

void main() {
  testWidgets(
    'inner overscroll stays on the body while switching tabs',
    (tester) async {
      final view = await TestView.pump(
        tester,
        behavior: OverscrollBehavior.inner,
        bodyTopMin: kToolbarHeight + kTextTabBarHeight,
        homeWrapper: (Widget home) =>
            DefaultTabController(length: 2, child: home),
        headerSliverBuilder: (BuildContext context, bool innerScrolled) =>
            <Widget>[
          const SliverAppBar(
            pinned: true,
            expandedHeight: expandedHeight,
            title: Text('header'),
          ),
          const SliverPersistentHeader(
            pinned: true,
            delegate: _PinnedTabBarDelegate(),
          ),
        ],
        body: TabBarView(
          children: <Widget>[
            _bouncingList('a', const PageStorageKey<String>('a')),
            _bouncingList('b', const PageStorageKey<String>('b')),
          ],
        ),
      );

      TabController tabController() =>
          DefaultTabController.of(tester.element(find.byType(TabBar)));

      // Give tab 1 a body offset and restore it under an expanded header.
      await view.wheel(300);
      expect(view.outer, view.outerMax);
      expect(view.inner, 300 - view.outerMax);

      tabController().animateTo(1);
      await tester.pump();
      await view.settle();
      await view.drag(300, PointerDeviceKind.touch);
      tabController().animateTo(0);
      await tester.pump();
      await view.settle();
      expect(view.outer, 0);
      expect(view.bodyTop, expandedHeight + kTextTabBarHeight);

      final double savedInner = view.inner;
      await tester.flingFrom(view.center, const Offset(0, 100), 2500);

      var minOuter = 0.0;
      var sawInnerOverscroll = false;
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (view.outer < minOuter) {
          minOuter = view.outer;
        }
        if (view.inner < -1) {
          sawInnerOverscroll = true;
          // Switch tabs while the body is pulled past its top.
          tabController().animateTo(1);
          await tester.pump();
          break;
        }
      }

      expect(sawInnerOverscroll, isTrue);
      // The inner behavior must not move the header when the body overscrolls.
      expect(minOuter, 0);

      await tester.pump(const Duration(seconds: 1));
      tabController().animateTo(0);
      await tester.pump();
      await view.settle();

      // Switching back must not restore a negative offset or move the header.
      expect(view.outer, 0);
      expect(view.inner, 0);
      expect(view.bodyTop, expandedHeight + kTextTabBarHeight);
      expect(savedInner, greaterThan(0));
      expect(tester.takeException(), isNull);
    },
  );
}

Widget _bouncingList(String prefix, Key key) {
  return CustomScrollView(
    key: key,
    physics: const BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    ),
    slivers: <Widget>[
      SliverFixedExtentList(
        itemExtent: itemExtent,
        delegate: SliverChildBuilderDelegate(
          (BuildContext context, int index) => Text('$prefix $index'),
          childCount: 100,
        ),
      ),
    ],
  );
}

class _PinnedTabBarDelegate extends SliverPersistentHeaderDelegate {
  const _PinnedTabBarDelegate();

  @override
  double get minExtent => kTextTabBarHeight;

  @override
  double get maxExtent => kTextTabBarHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return const Material(
      color: Colors.blueGrey,
      child: TabBar(
        labelColor: Colors.white,
        indicatorColor: Colors.white,
        tabs: <Widget>[Tab(text: 'one'), Tab(text: 'two')],
      ),
    );
  }

  @override
  bool shouldRebuild(_PinnedTabBarDelegate oldDelegate) => false;
}
