import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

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

    testWidgets(
      'multiple pinned headers keep the body below the last app bar',
      (tester) async {
        final view = await TestView.pump(
          tester,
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

        // The leading pinned header (48) plus the collapsible part of the app
        // bar; the app bar itself is absorbed because it is the last sliver.
        expect(view.outerMax, 48 + collapsedExtent);

        await view.wheel(100);
        expect(view.outer, 100);
        await view.wheel(100);
        expect(view.outer, 48 + collapsedExtent);
        expect(view.inner, 200 - (48 + collapsedExtent));
        expect(view.bodyTop, kToolbarHeight);

        await view.wheel(100);
        expect(view.outer, 48 + collapsedExtent);
        expect(view.inner, 108);
      },
    );

    testWidgets(
      'a pinned header that is not last does not reduce the outer scroll extent',
      (tester) async {
        // Known limitation: only the last header sliver is wrapped in an
        // overlap absorber, so a pinned header placed after the app bar does
        // not shrink the outer scroll extent. The body is offset by the last
        // header's min extent (48), not by the app bar plus the tab bar.
        final view = await TestView.pump(
          tester,
          bodyTopMin: 48,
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

        // The app bar keeps its full scroll extent because it is not absorbed.
        expect(view.outerMax, expandedHeight);

        await view.wheel(100);
        expect(view.outer, 100);
        await view.wheel(100);
        expect(view.outer, expandedHeight);
        expect(view.inner, 0);
        expect(view.bodyTop, 48);

        await view.wheel(100);
        expect(view.outer, expandedHeight);
        expect(view.inner, 100);
      },
    );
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
