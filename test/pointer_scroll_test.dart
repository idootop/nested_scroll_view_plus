import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nested_scroll_view_plus/nested_scroll_view_plus.dart';

import 'test_utils.dart';

// The package defaults to BouncingScrollPhysics on every platform, so these
// variants only cover platform-specific widget behavior. The scroll physics
// themselves are covered by [_physicsVariants].
const _desktop = TargetPlatformVariant({
  TargetPlatform.windows,
  TargetPlatform.macOS,
});

const _dragDevices = [PointerDeviceKind.touch, PointerDeviceKind.trackpad];

const _physicsVariants = <String, ScrollPhysics?>{
  'default': null,
  'clamping': ClampingScrollPhysics(),
};

void main() {
  for (final physicsVariant in _physicsVariants.entries) {
    group('physics: ${physicsVariant.key}', () {
      for (final behavior in OverscrollBehavior.values) {
        group('$behavior', () {
          testWidgets(
            'mouse wheel down collapses the header, then scrolls the body',
            (tester) async {
              final view = await TestView.pump(
                tester,
                behavior: behavior,
                physics: physicsVariant.value,
              );

              await view.wheel(100);
              expect(view.outer, 100);
              expect(view.inner, 0);

              await view.wheel(100);
              expect(view.outer, collapsedExtent);
              // The body stops under the pinned app bar.
              expect(view.itemTop(0), kToolbarHeight - view.inner);

              final inner = view.inner;
              await view.wheel(100);
              expect(view.outer, collapsedExtent);
              expect(view.inner, inner + 100);
            },
            variant: _desktop,
          );

          testWidgets(
            'mouse wheel up scrolls the body back, then expands the header',
            (tester) async {
              final view = await TestView.pump(
                tester,
                behavior: behavior,
                physics: physicsVariant.value,
              );
              await view.wheel(collapsedExtent);
              await view.wheel(100);
              expect(view.outer, collapsedExtent);
              expect(view.inner, 100);

              await view.wheel(-60);
              expect(view.outer, collapsedExtent);
              expect(view.inner, 40);

              await view.wheel(-100);
              expect(view.outer, collapsedExtent - 60);
              expect(view.inner, 0);

              await view.wheel(-100);
              expect(view.outer, 0);
              expect(view.inner, 0);

              await view.wheel(-100);
              expect(view.outer, 0);
              expect(view.inner, 0);
              expect(view.itemTop(0), expandedHeight);
            },
            variant: _desktop,
          );

          testWidgets(
            'mouse wheel keeps its direction after a drag',
            (tester) async {
              final view = await TestView.pump(
                tester,
                behavior: behavior,
                physics: physicsVariant.value,
              );
              await view.drag(-300, PointerDeviceKind.touch);
              expect(view.outer, collapsedExtent);
              final inner = view.inner;
              expect(inner, greaterThan(0));

              await view.wheel(50);
              expect(view.outer, collapsedExtent);
              expect(view.inner, inner + 50);

              await view.wheel(-50);
              expect(view.outer, collapsedExtent);
              expect(view.inner, inner);
            },
            variant: _desktop,
          );

          testWidgets(
            'mouse wheel step across the collapse point gives the rest to the body',
            (tester) async {
              final view = await TestView.pump(
                tester,
                behavior: behavior,
                physics: physicsVariant.value,
              );
              await view.wheel(100);

              await view.wheel(100);
              expect(view.outer, collapsedExtent);
              expect(view.inner, expandedHeight - collapsedExtent);
              expect(view.itemTop(0), kToolbarHeight - view.inner);
            },
            variant: _desktop,
          );

          testWidgets(
            'mouse wheel up across the collapse point expands the header',
            (tester) async {
              final view = await TestView.pump(
                tester,
                behavior: behavior,
                physics: physicsVariant.value,
              );
              await view.wheel(100);
              await view.wheel(100);

              await view.wheel(-100);
              expect(view.inner, 0);
              expect(view.outer, 100);
              expect(view.itemTop(0), expandedHeight - view.outer);
            },
            variant: _desktop,
          );

          testWidgets(
            'drag across the collapse point gives the rest to the body',
            (tester) async {
              final view = await TestView.pump(
                tester,
                behavior: behavior,
                physics: physicsVariant.value,
              );
              final gesture = await tester.startGesture(view.center);
              for (var i = 0; i < 10; i++) {
                await gesture.moveBy(const Offset(0, -30));
                await view.settle();
              }
              expect(view.outer, collapsedExtent);
              expect(view.inner, greaterThan(0));

              await gesture.up();
              await view.settle();
              expect(view.outer, collapsedExtent);
            },
            variant: _desktop,
          );

          testWidgets(
            'fling across the collapse point gives the rest to the body',
            (tester) async {
              final view = await TestView.pump(
                tester,
                behavior: behavior,
                physics: physicsVariant.value,
              );
              await tester.flingFrom(view.center, const Offset(0, -100), 2000);
              await view.settle();
              expect(view.outer, collapsedExtent);
              expect(view.inner, greaterThan(0));
            },
            variant: _desktop,
          );

          for (final kind in _dragDevices) {
            testWidgets(
              '${kind.name} drag moves the header first, then the body',
              (tester) async {
                final view = await TestView.pump(
                  tester,
                  behavior: behavior,
                  physics: physicsVariant.value,
                );

                await view.drag(-100, kind);
                expect(view.outer, greaterThan(0));
                expect(view.outer, lessThan(collapsedExtent));
                expect(view.inner, 0);

                await view.drag(-300, kind);
                expect(view.outer, collapsedExtent);
                expect(view.inner, greaterThan(0));

                final inner = view.inner;
                await view.drag(100, kind);
                expect(view.outer, collapsedExtent);
                expect(view.inner, lessThan(inner));
                expect(view.inner, greaterThan(0));

                await view.drag(500, kind);
                expect(view.outer, 0);
                expect(view.inner, 0);
              },
              variant: _desktop,
            );
          }
        });
      }
    });
  }
}
