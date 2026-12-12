## 4.0.0

**🚨 Breaking Changes**

- The minimum supported Flutter version is now 3.44.0 (Dart 3.12). Stay on the 3.x line if you are on Flutter 3.24–3.43. Flutter 3.44 is the first release with Dart 3.12 (private named parameters) and the standalone `material_ui` package, both of which this release uses.
- The example and test suite now use the standalone [`material_ui`](https://pub.dev/packages/material_ui) and [`cupertino_ui`](https://pub.dev/packages/cupertino_ui) packages. The library itself still only depends on `package:flutter/widgets.dart`, so it keeps working in apps that have not migrated yet.

**✨ Changes**

- Fully synced `OriginalNestedScrollView` with Flutter 3.50.3, including the fling crash fix for a header sliver whose extent changes mid-fling ([flutter/flutter#191130](https://github.com/flutter/flutter/pull/191130)) and the Dart 3.13 private named-parameter initializers.
- Includes all fixes from 3.2.0: the deprecated `package:flutter/material.dart` import was removed, ballistic activities use `ScrollPosition.shouldIgnorePointer`, and the minimum supported Flutter version was corrected to 3.24.

## 3.2.0

- Fixed mouse wheel scrolling: it now scrolls in the correct direction, collapses the header before the body, and no longer trips the `activity!.isScrolling` assertion in debug builds. ([#15](https://github.com/idootop/nested_scroll_view_plus/pull/15) by [@strigePC](https://github.com/strigePC))
- Fixed the body briefly going under a pinned header, and the scroll distance lost when the outer position sprang back, when a wheel step, drag or fling crosses the header collapse point. ([#15](https://github.com/idootop/nested_scroll_view_plus/pull/15) by [@strigePC](https://github.com/strigePC))
- **Behavior change:** while the header is expanded, the outer scroll position's `maxScrollExtent` is now the pinned header collapse extent (`scrollExtent - maxScrollObstructionExtent`), not the full header extent. The remaining scroll is applied to the inner scroll view, so the body stays below pinned headers. ([#15](https://github.com/idootop/nested_scroll_view_plus/pull/15))
- Removed the deprecated `package:flutter/material.dart` import. The library now only depends on `package:flutter/widgets.dart`, so it works both in apps that still use the in-SDK Material library and in apps that have migrated to `package:material_ui`.
- Synced `NestedScrollView` with Flutter 3.50.3, including the fling crash fix for a header sliver whose extent changes mid-fling ([flutter/flutter#191130](https://github.com/flutter/flutter/pull/191130)).
- Adopted `ScrollPosition.shouldIgnorePointer` when creating ballistic activities, so content stays interactive while an overscroll settles ([flutter/flutter#145848](https://github.com/flutter/flutter/pull/145848)).
- Corrected the minimum supported Flutter version to 3.24.0 (Dart 3.5). The previous `>=3.22.0` bound was inaccurate: the code uses `ScrollView.hitTestBehavior`, which was added in Flutter 3.24.

## 3.1.0

- Fixed a crash (`Null check operator used on a null value`) when computing nested scroll metrics before content dimensions are available. ([#14](https://github.com/idootop/nested_scroll_view_plus/pull/14) by [@smihica](https://github.com/smihica))

## 3.0.1

- Synchronized the `NestedScrollView` source code with [Flutter 3.41.0](https://github.com/flutter/flutter/commit/bfb25da29410775d7d10d102167e37b9457eb1d0).

## 3.0.0

- Synchronized the `NestedScrollView` source code with [Flutter 3.27.2](https://github.com/flutter/flutter/pull/160545).
- Added support for `CupertinoSliverRefreshControl` and other loading indicators.
- Increased the minimum supported Flutter version to 3.22.0.

## 2.0.0

**🚨 Breaking Changes**

- Renamed `OverscrollType` to `OverscrollBehavior`.
- Deprecated `OverlapInjector` and `OverlapAbsorber` widgets. It is no longer necessary to wrap header slivers with `OverlapAbsorber`.

**✨ New Features**

- Added support for multiple header slivers. ([#3](https://github.com/idootop/nested_scroll_view_plus/issues/3))
- Enhanced the scroll behavior for a smoother and more seamless experience.
- Synchronized the `NestedScrollView` source code with [Flutter 3.19.0-5.0.pre](https://github.com/flutter/flutter/commit/e5f62cc5a029469f46464a6930075731ce42a94d) for better compatibility and performance.

**🔧 Fixes**

- Corrected the default physics setting for `NestedScrollView`.
- Resolved an issue where `NestedScrollView` was not adhering to user-specified physics settings. ([#4](https://github.com/idootop/nested_scroll_view_plus/issues/4))
- Improved synchronization between inner and outer scroll views. ([#4](https://github.com/idootop/nested_scroll_view_plus/issues/4))

## 1.0.3

- Fixed an issue where the inner scroll view exceeded the boundaries of the header ([issue#4](https://github.com/idootop/nested_scroll_view_plus/issues/4)).
- Corrected behavior of NestedScrollView to ensure it follows the defined physics.
- Synchronized NestedScrollView source code with Flutter version [Flutter 3.19.0-5.0.pre](https://github.com/flutter/flutter/commit/e5f62cc5a029469f46464a6930075731ce42a94d).

## 1.0.2

- Fixed the performLayout of RenderSliverOverlapAbsorberInner

## 1.0.1

- Fixed issue with incorrect calculation of scrollExtend and layoutExtent in RenderSliverOverlapAbsorberOuter ([issue#2](https://github.com/idootop/nested_scroll_view_plus/issues/2))

## 1.0.0

- First release
