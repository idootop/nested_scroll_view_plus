import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nested_scroll_view_plus/nested_scroll_view_plus.dart';

/// A pinned header whose [maxExtent] can change between rebuilds, the same way
/// a `SliverAppBar`'s `expandedHeight` changes when it reacts to the scroll
/// direction. Keeping this widgets-only avoids depending on material.dart.
class _ShrinkingHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _ShrinkingHeaderDelegate(this.maxExtent);

  @override
  double get minExtent => 56.0;

  @override
  final double maxExtent;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return const SizedBox.expand();
  }

  @override
  bool shouldRebuild(_ShrinkingHeaderDelegate oldDelegate) =>
      maxExtent != oldDelegate.maxExtent;
}

void main() {
  testWidgets(
    'OriginalNestedScrollView does not crash when a header shrinks mid-fling',
    (tester) async {
      // Regression test for https://github.com/flutter/flutter/pull/191130:
      // a header sliver that changes extent while a fling is in flight leaves
      // the outer position transiently out of range, which used to trip an
      // assertion in the coordinator's ballistic metrics computation.
      final scrolledDown = ValueNotifier<bool>(false);
      addTearDown(scrolledDown.dispose);
      final key = GlobalKey<NestedScrollViewStatePlus>();

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: NotificationListener<UserScrollNotification>(
            onNotification: (UserScrollNotification notification) {
              switch (notification.direction) {
                case ScrollDirection.forward:
                  scrolledDown.value = false;
                case ScrollDirection.reverse:
                  scrolledDown.value = true;
                case ScrollDirection.idle:
                  break;
              }
              return false;
            },
            child: OriginalNestedScrollView(
              key: key,
              headerSliverBuilder: (context, innerScrolled) => <Widget>[
                OriginalSliverOverlapAbsorber(
                  handle:
                      OriginalNestedScrollView.sliverOverlapAbsorberHandleFor(
                    context,
                  ),
                  sliver: ValueListenableBuilder<bool>(
                    valueListenable: scrolledDown,
                    builder: (context, down, child) {
                      return SliverPersistentHeader(
                        pinned: true,
                        delegate: _ShrinkingHeaderDelegate(
                          down ? 80.0 : 340.0,
                        ),
                      );
                    },
                  ),
                ),
              ],
              body: Builder(
                builder: (context) => CustomScrollView(
                  physics: const ClampingScrollPhysics(),
                  slivers: <Widget>[
                    OriginalSliverOverlapInjector(
                      handle: OriginalNestedScrollView
                          .sliverOverlapAbsorberHandleFor(
                        context,
                      ),
                    ),
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => SizedBox(
                          height: 50.0,
                          child: Text('Item $index'),
                        ),
                        childCount: 40,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      final Finder scrollable = find.byType(OriginalNestedScrollView);

      void expectOuterPositionInRange() {
        final ScrollPosition outer = key.currentState!.outerController.position;
        expect(
          outer.pixels,
          inInclusiveRange(outer.minScrollExtent, outer.maxScrollExtent),
          reason: 'the outer position should settle back within range instead '
              'of staying stuck at a value from before the header resized',
        );
      }

      // Fling down: the header collapses (340 -> 80) while the fling is still
      // carrying the outer position computed from the larger extent.
      await tester.fling(scrollable, const Offset(0, -400), 3000);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      expectOuterPositionInRange();

      // Fling back up: the header re-expands (80 -> 340) under the same
      // conditions.
      await tester.fling(scrollable, const Offset(0, 400), 3000);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      expectOuterPositionInRange();
    },
  );
}
