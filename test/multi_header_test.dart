import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nested_scroll_view_plus/nested_scroll_view_plus.dart'
    show OverscrollBehavior;
import 'package:material_ui/material_ui.dart';

import 'test_utils.dart';

void main() {
  group('multiple header slivers', () {
    testWidgets('a scrolling header is part of the outer scroll', (
      tester,
    ) async {
      final view = await TestView.pump(
        tester,
        headerSliverBuilder: (BuildContext context, bool innerScrolled) =>
            <Widget>[
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
              const SliverAppBar(
                pinned: true,
                expandedHeight: expandedHeight,
                title: Text('header'),
              ),
            ],
      );

      // The scrolling header (100) plus the collapsible part of the app bar.
      expect(view.outerMax, 100 + collapsedExtent);

      await view.wheel(100);
      expect(view.outer, 100);
      await view.wheel(100);
      expect(view.outer, 200);
      await view.wheel(100);
      expect(view.outer, 100 + collapsedExtent);
      expect(view.inner, expandedHeight - collapsedExtent);
      expect(view.bodyTop, kToolbarHeight);
    });

    testWidgets('a pinned header before the app bar is accounted for', (
      tester,
    ) async {
      final view = await TestView.pump(
        tester,
        bodyTopMin: kToolbarHeight + 48,
        headerSliverBuilder: (BuildContext context, bool innerScrolled) =>
            <Widget>[
              _pinnedHeader(48),
              const SliverAppBar(
                pinned: true,
                expandedHeight: expandedHeight,
                title: Text('header'),
              ),
            ],
      );

      expect(view.outerMax, collapsedExtent);
      expect(view.bodyTop, expandedHeight + 48);

      await view.wheel(100);
      expect(view.outer, 100);
      await view.wheel(100);
      expect(view.outer, collapsedExtent);
      expect(view.inner, expandedHeight - collapsedExtent);
      expect(view.bodyTop, kToolbarHeight + 48);

      await view.wheel(100);
      expect(view.outer, collapsedExtent);
      expect(view.inner, 100 + expandedHeight - collapsedExtent);
    });

    testWidgets('a pinned header after the app bar is accounted for', (
      tester,
    ) async {
      final view = await TestView.pump(
        tester,
        bodyTopMin: kToolbarHeight + 48,
        headerSliverBuilder: (BuildContext context, bool innerScrolled) =>
            <Widget>[
              const SliverAppBar(
                pinned: true,
                expandedHeight: expandedHeight,
                title: Text('header'),
              ),
              _pinnedHeader(48),
            ],
      );

      expect(view.outerMax, collapsedExtent);
      expect(view.bodyTop, expandedHeight + 48);

      await view.wheel(100);
      expect(view.outer, 100);
      await view.wheel(100);
      expect(view.outer, collapsedExtent);
      expect(view.inner, expandedHeight - collapsedExtent);
      expect(view.bodyTop, kToolbarHeight + 48);

      await view.wheel(100);
      expect(view.outer, collapsedExtent);
      expect(view.inner, 100 + expandedHeight - collapsedExtent);
    });

    testWidgets('two fully pinned headers leave no outer scroll extent', (
      tester,
    ) async {
      final view = await TestView.pump(
        tester,
        bodyTopMin: 48 + 40,
        headerSliverBuilder: (BuildContext context, bool innerScrolled) =>
            <Widget>[_pinnedHeader(48), _pinnedHeader(40)],
      );

      expect(view.outerMax, 0);
      expect(view.bodyTop, 48 + 40);

      await view.wheel(100);
      expect(view.outer, 0);
      expect(view.inner, 100);
      expect(view.bodyTop, 48 + 40);
    });

    testWidgets('a scrolling header before multiple pinned headers', (
      tester,
    ) async {
      final view = await TestView.pump(
        tester,
        bodyTopMin: kToolbarHeight + 48,
        headerSliverBuilder: (BuildContext context, bool innerScrolled) =>
            <Widget>[
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
              const SliverAppBar(
                pinned: true,
                expandedHeight: expandedHeight,
                title: Text('header'),
              ),
              _pinnedHeader(48),
            ],
      );

      expect(view.outerMax, 100 + collapsedExtent);
      expect(view.bodyTop, 100 + expandedHeight + 48);

      await view.wheel(300);
      expect(view.outer, 100 + collapsedExtent);
      expect(view.inner, expandedHeight - collapsedExtent);
      expect(view.bodyTop, kToolbarHeight + 48);

      await view.wheel(100);
      expect(view.inner, 100 + expandedHeight - collapsedExtent);
    });

    testWidgets('stretch keeps multiple pinned headers aligned', (
      tester,
    ) async {
      final view = await TestView.pump(
        tester,
        bodyTopMin: kToolbarHeight + 48,
        headerSliverBuilder: (BuildContext context, bool innerScrolled) =>
            <Widget>[
              const SliverAppBar(
                pinned: true,
                stretch: true,
                expandedHeight: expandedHeight,
                title: Text('header'),
              ),
              _pinnedHeader(48),
            ],
      );

      expect(view.outerMax, collapsedExtent);
      expect(view.bodyTop, expandedHeight + 48);

      // Pulling down only stretches the app bar; it does not misalign the
      // pinned headers.
      await view.drag(100, PointerDeviceKind.touch);
      await view.settle();
      expect(view.outer, 0);
      expect(view.bodyTop, expandedHeight + 48);

      await view.wheel(300);
      expect(view.outer, collapsedExtent);
      expect(view.bodyTop, kToolbarHeight + 48);
    });

    testWidgets('inner overscroll keeps multiple pinned headers aligned', (
      tester,
    ) async {
      final view = await TestView.pump(
        tester,
        behavior: OverscrollBehavior.inner,
        bodyTopMin: kToolbarHeight + 48,
        headerSliverBuilder: (BuildContext context, bool innerScrolled) =>
            <Widget>[
              const SliverAppBar(
                pinned: true,
                expandedHeight: expandedHeight,
                title: Text('header'),
              ),
              _pinnedHeader(48),
            ],
      );

      expect(view.outerMax, collapsedExtent);
      await view.wheel(300);
      expect(view.outer, collapsedExtent);
      expect(view.inner, 300 - collapsedExtent);
      expect(view.bodyTop, kToolbarHeight + 48);
    });
  });
}

Widget _pinnedHeader(double extent) {
  return SliverPersistentHeader(
    pinned: true,
    delegate: _PinnedHeaderDelegate(extent),
  );
}

class _PinnedHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _PinnedHeaderDelegate(this.extent);

  final double extent;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return SizedBox(
      height: extent,
      width: double.infinity,
      child: const ColoredBox(color: Colors.blue),
    );
  }

  @override
  bool shouldRebuild(_PinnedHeaderDelegate oldDelegate) =>
      oldDelegate.extent != extent;
}
