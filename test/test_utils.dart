import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nested_scroll_view_plus/nested_scroll_view_plus.dart';

const expandedHeight = 200.0;
const collapsedExtent = expandedHeight - kToolbarHeight;
const itemExtent = 50.0;

/// A scrollable body used by most tests. Items are labelled `'$prefix $index'`.
Widget listBody({String prefix = 'item', int childCount = 100, Key? key}) {
  return CustomScrollView(
    key: key,
    physics: const AlwaysScrollableScrollPhysics(),
    slivers: <Widget>[
      SliverFixedExtentList(
        itemExtent: itemExtent,
        delegate: SliverChildBuilderDelegate(
          (BuildContext context, int index) => Text('$prefix $index'),
          childCount: childCount,
        ),
      ),
    ],
  );
}

/// Pumps a [NestedScrollViewPlus] with a pinned app bar and a scrollable body
/// by default, and exposes the values the tests assert on.
class TestView {
  TestView._(this._tester, this._key, this.bodyTopMin);

  final WidgetTester _tester;
  final GlobalKey<NestedScrollViewStatePlus> _key;

  /// The minimum top position of the body viewport, usually the height of the
  /// pinned header(s).
  final double bodyTopMin;

  static Future<TestView> pump(
    WidgetTester tester, {
    OverscrollBehavior behavior = OverscrollBehavior.outer,
    ScrollPhysics? physics,
    List<Widget> Function(BuildContext context, bool innerScrolled)?
    headerSliverBuilder,
    Widget? body,
    Widget Function(Widget home)? homeWrapper,
    double bodyTopMin = kToolbarHeight,
  }) async {
    final key = GlobalKey<NestedScrollViewStatePlus>();
    Widget home = Scaffold(
      body: NestedScrollViewPlus(
        key: key,
        physics: physics,
        overscrollBehavior: behavior,
        headerSliverBuilder:
            headerSliverBuilder ??
            (BuildContext context, bool innerScrolled) => <Widget>[
              const SliverAppBar(
                pinned: true,
                expandedHeight: expandedHeight,
                title: Text('header'),
              ),
            ],
        body: body ?? listBody(),
      ),
    );
    if (homeWrapper != null) {
      home = homeWrapper(home);
    }
    await tester.pumpWidget(MaterialApp(home: home));
    return TestView._(tester, key, bodyTopMin);
  }

  NestedScrollViewStatePlus get state => _key.currentState!;

  ScrollController get _outer => state.outerController;
  ScrollController get _inner => state.innerController;

  double get outer => _outer.offset;
  double get outerMax => _outer.position.maxScrollExtent;

  /// The inner offset. Only valid while a single inner position is attached.
  double get inner => _inner.offset;

  int get innerPositionCount => _inner.positions.length;

  List<double> get innerOffsets => _inner.positions
      .map((ScrollPosition position) => position.pixels)
      .toList();

  double itemTop(int index) =>
      _tester.getTopLeft(find.text('item $index', skipOffstage: false)).dy;

  Offset get center => _tester.getCenter(find.byType(NestedScrollViewPlus));

  double get bodyTop => _tester.getTopLeft(find.byType(CustomScrollView)).dy;

  Iterable<double> get bodyTops => find
      .byType(CustomScrollView)
      .evaluate()
      .map(
        (Element element) =>
            (element.renderObject! as RenderBox).localToGlobal(Offset.zero).dy,
      );

  Future<void> wheel(double dy) async {
    final pointer = TestPointer(1, PointerDeviceKind.mouse)..hover(center);
    await _tester.sendEventToBinding(pointer.scroll(Offset(0, dy)));
    await settle();
  }

  Future<void> drag(double dy, PointerDeviceKind kind) async {
    await _tester.dragFrom(center, Offset(0, dy), kind: kind);
    await settle();
  }

  /// Pumps frames until nothing is scheduled, asserting every frame that the
  /// body stays below the pinned header(s). Uncaught exceptions are reported by
  /// `flutter_test` and already fail the test, so they are not consumed here.
  Future<void> settle() async {
    var frames = 0;
    do {
      await _tester.pump(const Duration(milliseconds: 16));
      for (final double top in bodyTops) {
        expect(top, greaterThanOrEqualTo(bodyTopMin));
      }
      if (++frames > 600) {
        fail('Did not settle in 600 frames.');
      }
    } while (_tester.binding.hasScheduledFrame);
  }
}
