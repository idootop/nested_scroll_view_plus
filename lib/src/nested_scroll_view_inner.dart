part of 'nested_scroll_view.dart';

class NestedScrollViewInner extends OriginalNestedScrollView {
  const NestedScrollViewInner({
    super.key,
    super.controller,
    super.scrollDirection = Axis.vertical,
    super.reverse = false,
    super.physics,
    required super.headerSliverBuilder,
    required super.body,
    super.dragStartBehavior = DragStartBehavior.start,
    super.floatHeaderSlivers = false,
    super.clipBehavior = Clip.hardEdge,
    super.restorationId,
    super.scrollBehavior,
    this.pushPinnedHeaderSlivers = false,
  });

  final bool pushPinnedHeaderSlivers;

  static OriginalOverlapAbsorberHandle sliverOverlapAbsorberHandleFor(
    BuildContext context,
  ) {
    final _OriginalInheritedNestedScrollView? target = context
        .dependOnInheritedWidgetOfExactType<
          _OriginalInheritedNestedScrollView
        >();
    assert(
      target != null,
      'OriginalNestedScrollView.sliverOverlapAbsorberHandleFor must be called with a context that contains a OriginalNestedScrollView.',
    );
    return target!.state._absorberHandle;
  }

  @override
  List<Widget> _buildSlivers(
    BuildContext context,
    ScrollController innerController,
    bool bodyIsScrolled,
  ) {
    final headerSlivers = headerSliverBuilder(context, bodyIsScrolled);
    assert(
      headerSlivers.isNotEmpty,
      'headerSliverBuilder must return at least one sliver.',
    );
    // Absorb the first header separately so stretch/overscroll still reaches
    // it, and aggregate the remaining headers in the group.
    //
    // A leading CupertinoSliverRefreshControl is kept completely unwrapped:
    // it rebuilds during layout and asserts if another sliver wraps it, so it
    // has to stay a direct child of the viewport.
    final Widget firstSliver = headerSlivers.first;
    final bool firstIsRefreshControl =
        firstSliver.runtimeType.toString() == 'CupertinoSliverRefreshControl';
    final bool firstOutside =
        firstIsRefreshControl || firstSliver is! SliverPersistentHeader;
    if (firstOutside) {
      headerSlivers.removeAt(0);
    }
    return <Widget>[
      if (firstIsRefreshControl)
        firstSliver
      else if (firstOutside)
        _HeaderSliverWrapper(sliver: firstSliver),
      if (headerSlivers.isNotEmpty) _HeaderSliverGroup(slivers: headerSlivers),
      SliverFillRemaining(
        child: PrimaryScrollController(
          automaticallyInheritForPlatforms: TargetPlatform.values.toSet(),
          controller: innerController,
          child: body,
        ),
      ),
    ];
  }

  @override
  NestedScrollViewStatePlus createState() => NestedScrollViewInnerState();
}

class NestedScrollViewInnerState extends NestedScrollViewStatePlus {
  @override
  void initState() {
    super.initState();
    _coordinator = _NestedScrollCoordinatorInner(
      this,
      widget.controller,
      _handleHasScrolledBodyChanged,
      widget.floatHeaderSlivers,
    );
  }

  @override
  Widget build(BuildContext context) {
    const defaultPhysics = BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    );
    final ScrollPhysics scrollPhysics =
        widget.physics?.applyTo(defaultPhysics) ??
        widget.scrollBehavior
            ?.getScrollPhysics(context)
            .applyTo(defaultPhysics) ??
        defaultPhysics;

    return _OriginalInheritedNestedScrollView(
      state: this,
      child: Builder(
        builder: (BuildContext context) {
          _lastHasScrolledBody = _coordinator!.hasScrolledBody;
          return _OriginalNestedScrollViewCustomScrollView(
            dragStartBehavior: widget.dragStartBehavior,
            scrollDirection: widget.scrollDirection,
            reverse: widget.reverse,
            physics: scrollPhysics,
            scrollBehavior:
                widget.scrollBehavior ??
                ScrollConfiguration.of(context).copyWith(scrollbars: false),
            controller: _coordinator!._outerController,
            slivers: widget._buildSlivers(
              context,
              _coordinator!._innerController,
              _lastHasScrolledBody!,
            ),
            handle: _absorberHandle,
            clipBehavior: widget.clipBehavior,
            restorationId: widget.restorationId,
          );
        },
      ),
    );
  }
}

class _NestedScrollControllerInner extends _OriginalNestedScrollController {
  _NestedScrollControllerInner(
    super.coordinator, {
    super.initialScrollOffset = 0.0,
    super.debugLabel,
  });

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) {
    return _NestedScrollPositionInner(
      coordinator: coordinator as _NestedScrollCoordinatorInner,
      physics: physics,
      context: context,
      initialPixels: initialScrollOffset,
      oldPosition: oldPosition,
      debugLabel: debugLabel,
    );
  }

  @override
  Iterable<_OriginalNestedScrollPosition> get nestedPositions =>
      kDebugMode ? _debugNestedPositions : _releaseNestedPositions;

  Iterable<_OriginalNestedScrollPosition> get _debugNestedPositions {
    return Iterable.castFrom<ScrollPosition, _OriginalNestedScrollPosition>(
      positions,
    );
  }

  Iterable<_OriginalNestedScrollPosition> get _releaseNestedPositions sync* {
    yield* Iterable.castFrom<ScrollPosition, _OriginalNestedScrollPosition>(
      positions,
    );
  }
}

class _NestedScrollCoordinatorInner extends _OriginalNestedScrollCoordinator {
  _NestedScrollCoordinatorInner(
    super.state,
    super.parent,
    super.onHasScrolledBodyChanged,
    super.floatHeaderSlivers,
  ) {
    final double initialScrollOffset = _parent?.initialScrollOffset ?? 0.0;
    _outerController = _NestedScrollControllerInner(
      this,
      initialScrollOffset: initialScrollOffset,
      debugLabel: 'outer',
    );
    _innerController = _NestedScrollControllerInner(
      this,
      initialScrollOffset: 0.0,
      debugLabel: 'inner',
    );
  }

  // ignore: unused_element
  _OriginalNestedScrollPosition? get _innerPosition {
    if (!_innerController.hasClients ||
        _innerController.nestedPositions.isEmpty) {
      return null;
    }
    _OriginalNestedScrollPosition? innerPosition;
    if (userScrollDirection != ScrollDirection.idle) {
      for (final _OriginalNestedScrollPosition position in _innerPositions) {
        if (innerPosition != null) {
          if (userScrollDirection == ScrollDirection.reverse) {
            if (innerPosition.pixels < position.pixels) continue;
          } else {
            if (innerPosition.pixels > position.pixels) continue;
          }
        }
        innerPosition = position;
      }
    }
    return innerPosition;
  }

  @override
  _OriginalNestedScrollMetrics _getMetrics(
    _OriginalNestedScrollPosition innerPosition,
    double velocity,
  ) {
    // Outer or inner can be queried during layout before applyContentDimensions
    // has finished. Returning degenerate metrics avoids reading null scroll
    // extents; the ballistic activity is recomputed once dimensions arrive.
    if (!_outerPosition!.haveDimensions || !innerPosition.haveDimensions) {
      return _OriginalNestedScrollMetrics(
        minScrollExtent: 0,
        maxScrollExtent: 0,
        pixels: 0,
        viewportDimension: 0,
        axisDirection: _outerPosition!.axisDirection,
        minRange: 0,
        maxRange: 0,
        correctionOffset: 0,
        devicePixelRatio: _outerPosition!.devicePixelRatio,
      );
    }
    final _OriginalNestedScrollPosition outer = _outerPosition!;
    // The body can have an offset while the header is fully or partly
    // expanded; both are off the regular "body only scrolls when collapsed"
    // path and need the anchored ballistic mapping.
    final bool offPath =
        outer.pixels < outer.maxScrollExtent - precisionErrorTolerance &&
        (innerPosition.pixels - innerPosition.minScrollExtent).abs() >
            precisionErrorTolerance;
    _updateBallisticAnchor(innerPosition, offPath);
    return _OriginalNestedScrollMetrics(
      minScrollExtent: offPath
          ? outer.minScrollExtent + innerPosition.minScrollExtent
          : outer.minScrollExtent,
      maxScrollExtent: offPath
          ? outer.maxScrollExtent + innerPosition.maxScrollExtent
          : outer.maxScrollExtent +
                (innerPosition.maxScrollExtent - innerPosition.minScrollExtent),
      pixels: offPath
          ? outer.pixels + innerPosition.pixels
          : unnestOffset(innerPosition.pixels, innerPosition),
      viewportDimension: _outerPosition!.viewportDimension,
      axisDirection: _outerPosition!.axisDirection,
      minRange: 0,
      maxRange: 0,
      correctionOffset: 0,
      devicePixelRatio: _outerPosition!.devicePixelRatio,
    );
  }

  @override
  double ballisticOffset(double value, _OriginalNestedScrollPosition target) {
    final double? outerStart = _ballisticOuterStart;
    final double? innerStart = _ballisticInnerStart;
    if (outerStart == null || innerStart == null) {
      return super.ballisticOffset(value, target);
    }
    final _OriginalNestedScrollPosition outer = _outerPosition!;
    final double delta = value - (outerStart + innerStart);
    final double outerTarget;
    final double innerTarget;
    if (delta >= 0.0) {
      // Scroll up: clear the body's top overscroll, collapse the header, then
      // scroll the body.
      double remaining = delta;
      double inner = innerStart;
      if (inner < 0.0) {
        final double clear = math.min(-inner, remaining);
        inner += clear;
        remaining -= clear;
      }
      final double outerValue = clampDouble(
        outerStart + remaining,
        outer.minScrollExtent,
        outer.maxScrollExtent,
      );
      remaining -= outerValue - outerStart;
      inner += remaining;
      outerTarget = outerValue;
      innerTarget = inner;
    } else {
      // Scroll down: the body scrolls back first, then the header expands,
      // and only then does the body overscroll at its top.
      double remaining = delta;
      double inner = innerStart + remaining;
      if (inner < 0.0) {
        remaining = inner;
        inner = 0.0;
        final double outerValue = clampDouble(
          outerStart + remaining,
          outer.minScrollExtent,
          outer.maxScrollExtent,
        );
        remaining -= outerValue - outerStart;
        inner += remaining;
        outerTarget = outerValue;
      } else {
        outerTarget = outerStart;
      }
      innerTarget = inner;
    }
    return identical(target, outer) ? outerTarget : innerTarget;
  }

  // inner/outer offset -> coordinator offset
  @override
  double unnestOffset(double value, _OriginalNestedScrollPosition source) {
    if (source.debugLabel == 'outer') {
      return value.clamp(
        _outerPosition!.minScrollExtent,
        _outerPosition!.maxScrollExtent,
      );
    }
    // Outer is scrolling and the body has not scrolled yet. If the body has
    // an offset (for example after restoring a tab), keep it and map from the
    // collapsed end instead of discarding it.
    if (value == source.minScrollExtent &&
        _outerPosition!.maxScrollExtent - _outerPosition!.pixels >
            precisionErrorTolerance &&
        (_outerPosition!.pixels - _outerPosition!.minScrollExtent) >
            precisionErrorTolerance) {
      // coordinator offset = outer.value
      return _outerPosition!.pixels.clamp(
        _outerPosition!.minScrollExtent,
        _outerPosition!.maxScrollExtent,
      );
    }
    // top overscroll
    if (value < source.minScrollExtent) {
      // coordinator offset = inner.min - top overscroll
      final overscroll = source.minScrollExtent - value;
      return _outerPosition!.minScrollExtent - overscroll;
    }
    // inner is scrolling
    // coordinator offset = outer.max + inner offset
    final offset = value - source.minScrollExtent;
    return _outerPosition!.maxScrollExtent + offset;
  }

  // coordinator offset -> inner/outer offset
  @override
  double nestOffset(double value, _OriginalNestedScrollPosition target) {
    if (target.debugLabel == 'outer') {
      return clampDouble(
        value,
        _outerPosition!.minScrollExtent,
        _outerPosition!.maxScrollExtent,
      );
    }
    // top overflow
    if (value < _outerPosition!.minScrollExtent) {
      // inner offset = inner.min - top overflow
      final overflow = _outerPosition!.minScrollExtent - value;
      return target.minScrollExtent - overflow;
    }
    final offset = value - _outerPosition!.maxScrollExtent;
    return target.minScrollExtent + offset.clamp(0, double.infinity);
  }

  @override
  void applyUserOffset(double delta) {
    updateUserScrollDirection(
      delta > 0.0 ? ScrollDirection.forward : ScrollDirection.reverse,
    );
    assert(delta != 0.0);
    if (_innerPositions.isEmpty) {
      _outerPosition!.applyFullDragUpdate(delta);
    } else if (delta < 0.0) {
      // ⬆️
      double remainingDelta = delta;
      // apply remaining delta to top overflow inner(clamped) first
      for (final position in _innerPositions) {
        if (position.pixels <
                position
                    .minScrollExtent // top overflow
                    &&
            remainingDelta < 0) {
          remainingDelta = position.applyClampedDragUpdate(remainingDelta);
        }
      }
      // apply remaining delta to outer(clamped)
      if (remainingDelta < 0) {
        remainingDelta = _outerPosition!.applyClampedDragUpdate(remainingDelta);
      }
      // apply remaining delta to inner
      for (final position in _innerPositions) {
        if (remainingDelta < 0) {
          remainingDelta = position.applyFullDragUpdate(remainingDelta);
        }
      }
    } else {
      // ⬇️
      double remainingDelta = delta;
      if (_floatHeaderSlivers) {
        remainingDelta = _outerPosition!.applyClampedDragUpdate(remainingDelta);
      }
      // apply remaining delta to inner(clamped) first
      for (final position in _innerPositions) {
        if (remainingDelta > 0) {
          remainingDelta = position.applyClampedDragUpdate(remainingDelta);
        }
      }
      // apply remaining delta to outer(clamped)
      if (remainingDelta > 0) {
        remainingDelta = _outerPosition!.applyClampedDragUpdate(remainingDelta);
      }
      // apply remaining delta to inner(overflow)
      for (final position in _innerPositions) {
        if (remainingDelta > 0) {
          remainingDelta = position.applyFullDragUpdate(remainingDelta);
        }
      }
    }
  }
}

class _NestedScrollPositionInner extends _OriginalNestedScrollPosition {
  _NestedScrollPositionInner({
    required super.physics,
    required super.context,
    super.initialPixels = 0.0,
    super.oldPosition,
    super.debugLabel,
    required super.coordinator,
  });

  @override
  ScrollActivity createBallisticScrollActivity(
    Simulation? simulation, {
    required _OriginalNestedBallisticScrollActivityMode mode,
    _OriginalNestedScrollMetrics? metrics,
  }) {
    if (simulation == null) return IdleScrollActivity(this);
    switch (mode) {
      case _OriginalNestedBallisticScrollActivityMode.outer:
        return _NestedOuterBallisticScrollActivityInner(
          coordinator,
          this,
          simulation,
          context.vsync,
          activity?.shouldIgnorePointer ?? true,
        );
      case _OriginalNestedBallisticScrollActivityMode.inner:
        return _NestedInnerBallisticScrollActivityInner(
          coordinator,
          this,
          simulation,
          context.vsync,
          activity?.shouldIgnorePointer ?? true,
        );
      case _OriginalNestedBallisticScrollActivityMode.independent:
        return BallisticScrollActivity(
          this,
          simulation,
          context.vsync,
          activity?.shouldIgnorePointer ?? true,
        );
    }
  }
}

class _NestedBallisticScrollActivityInner extends BallisticScrollActivity {
  _NestedBallisticScrollActivityInner(
    this.coordinator,
    super.position,
    super.simulation,
    super.vsync,
    super.shouldIgnorePointer,
  );
  final _OriginalNestedScrollCoordinator coordinator;

  @override
  _OriginalNestedScrollPosition get delegate =>
      super.delegate as _OriginalNestedScrollPosition;

  @override
  void resetActivity() {
    assert(false);
  }

  @override
  void applyNewDimensions() {
    assert(false);
  }

  @override
  bool applyMoveTo(double value) {
    return super.applyMoveTo(coordinator.ballisticOffset(value, delegate));
  }
}

class _NestedOuterBallisticScrollActivityInner
    extends _NestedBallisticScrollActivityInner {
  _NestedOuterBallisticScrollActivityInner(
    super.coordinator,
    super.position,
    super.simulation,
    super.vsync,
    super.shouldIgnorePointer,
  );
  @override
  void resetActivity() {
    delegate.beginActivity(
      coordinator.createOuterBallisticScrollActivity(velocity),
    );
  }

  @override
  void applyNewDimensions() {
    delegate.beginActivity(
      coordinator.createOuterBallisticScrollActivity(velocity),
    );
  }
}

class _NestedInnerBallisticScrollActivityInner
    extends _NestedBallisticScrollActivityInner {
  _NestedInnerBallisticScrollActivityInner(
    super.coordinator,
    super.position,
    super.simulation,
    super.vsync,
    super.shouldIgnorePointer,
  );

  @override
  void resetActivity() {
    delegate.beginActivity(
      coordinator.createInnerBallisticScrollActivity(delegate, velocity),
    );
  }

  @override
  void applyNewDimensions() {
    delegate.beginActivity(
      coordinator.createInnerBallisticScrollActivity(delegate, velocity),
    );
  }
}

@Deprecated(
  'As of version 2.0, wrapping child components with this widget is no longer required. Please remove the wrap from your child components',
)
class SliverOverlapAbsorberInner extends OriginalSliverOverlapAbsorber {
  const SliverOverlapAbsorberInner({
    super.key,
    required super.handle,
    super.sliver,
  });

  @override
  OriginalRenderSliverOverlapAbsorber createRenderObject(BuildContext context) {
    return RenderSliverOverlapAbsorberInner(handle: handle);
  }
}

@Deprecated(
  'As of version 2.0, wrapping child components with this widget is no longer required. Please remove the wrap from your child components',
)
class RenderSliverOverlapAbsorberInner
    extends OriginalRenderSliverOverlapAbsorber {
  RenderSliverOverlapAbsorberInner({required super.handle, super.sliver});

  @override
  void performLayout() {
    assert(
      handle._writers == 1,
      'A OriginalOverlapAbsorberHandle cannot be passed to multiple OriginalRenderSliverOverlapAbsorber objects at the same time.',
    );
    if (child == null) {
      geometry = SliverGeometry.zero;
      return;
    }
    child!.layout(constraints, parentUsesSize: true);
    final SliverGeometry childLayoutGeometry = child!.geometry!;
    final maxExtent = childLayoutGeometry.scrollExtent;
    final minExtent = childLayoutGeometry.maxScrollObstructionExtent;
    // Only the part above the pinned extent scrolls away, so the outer view
    // stops where the header collapses.
    final scrollExtend = maxExtent - minExtent;
    final layoutExtent = childLayoutGeometry.layoutExtent;
    geometry = childLayoutGeometry.copyWith(
      scrollExtent: scrollExtend,
      layoutExtent: layoutExtent,
    );
    handle._setExtents(0, 0);
  }
}

@Deprecated(
  'No longer needed as of v2.0. Remove the Injector widget from atop your scroll views.',
)
class SliverOverlapInjectorInner extends OriginalSliverOverlapInjector {
  const SliverOverlapInjectorInner({
    super.key,
    required super.handle,
    super.sliver,
  });

  @override
  OriginalRenderSliverOverlapInjector createRenderObject(BuildContext context) {
    return RenderSliverOverlapInjectorInner(handle: handle);
  }
}

@Deprecated(
  'No longer needed as of v2.0. Remove the Injector widget from atop your scroll views.',
)
class RenderSliverOverlapInjectorInner
    extends OriginalRenderSliverOverlapInjector {
  RenderSliverOverlapInjectorInner({required super.handle});
}
