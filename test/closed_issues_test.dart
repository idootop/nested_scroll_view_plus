import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nested_scroll_view_plus/nested_scroll_view_plus.dart';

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

  testWidgets(
    'CupertinoSliverRefreshControl bounces back with multiple headers',
    (tester) async {
      var refreshed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(title: const Text('Refresh')),
            body: Column(
              children: <Widget>[
                Container(
                  height: 36,
                  width: double.infinity,
                  color: Colors.black87,
                  alignment: Alignment.center,
                  child: const Text(
                    'Expected body top: 104',
                    style: TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
                Expanded(
                  child: NestedScrollViewPlus(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    headerSliverBuilder:
                        (BuildContext context, bool innerScrolled) => <Widget>[
                          CupertinoSliverRefreshControl(
                            onRefresh: () async {
                              refreshed = true;
                              await Future<void>.delayed(
                                const Duration(seconds: 1),
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Refreshed'),
                                    duration: Duration(milliseconds: 500),
                                  ),
                                );
                              }
                            },
                          ),
                          const SliverAppBar(
                            pinned: true,
                            expandedHeight: expandedHeight,
                            title: Text('header'),
                          ),
                          const SliverPersistentHeader(
                            pinned: true,
                            delegate: _PinnedHeaderDelegate(48),
                          ),
                        ],
                    body: CustomScrollView(
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      slivers: <Widget>[
                        SliverFixedExtentList(
                          itemExtent: 56,
                          delegate: SliverChildBuilderDelegate(
                            (BuildContext context, int index) =>
                                Text('item $index'),
                            childCount: 60,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(NestedScrollViewPlus)),
      );
      await gesture.moveBy(const Offset(0, 300));
      await tester.pump();
      await gesture.up();
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull, reason: 'bounce frame $i');
      }
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(refreshed, isTrue);
    },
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
      child: const ColoredBox(color: Colors.blueGrey),
    );
  }

  @override
  bool shouldRebuild(_PinnedHeaderDelegate oldDelegate) => false;
}
