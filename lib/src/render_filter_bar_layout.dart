import 'dart:math' as math;
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paged_datatable/paged_datatable.dart';
import 'package:paged_datatable/src/filter_bar_slot.dart';

/// Lays out the leading widget, the filter buttons, the center widget and the trailing widget of the [FilterBar].
///
/// The leading widget, the filter buttons and the trailing widget are laid out at their natural widths. If they fit
/// next to each other, they are placed in one line, with the trailing widget at the end and the center widget in the
/// space between the filter buttons and the trailing widget. Otherwise the trailing widget is placed in a second line,
/// aligned to the end, where it scrolls if it is wider than the bar, and the center widget gets the rest of the first
/// line. The filter buttons scroll if they do not fit next to the leading widget.
class RenderFilterBarLayout extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, FilterBarParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, FilterBarParentData> {
  RenderFilterBarLayout({required double lineHeight}) : _lineHeight = lineHeight;

  double _lineHeight;
  set lineHeight(double value) {
    if (value != _lineHeight) {
      _lineHeight = value;
      markNeedsLayout();
    }
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! FilterBarParentData) {
      child.parentData = FilterBarParentData();
    }
  }

  RenderBox? _childFor(FilterBarSlotType slot) {
    RenderBox? child = firstChild;
    while (child != null) {
      final parentData = child.parentData! as FilterBarParentData;
      if (parentData.slot == slot) {
        return child;
      }
      child = parentData.nextSibling;
    }
    return null;
  }

  @override
  void performLayout() {
    assert(constraints.hasBoundedWidth, 'The FilterBar needs a bounded width.');
    final width = constraints.maxWidth;
    final line = BoxConstraints(maxHeight: _lineHeight);
    final leading = _childFor(FilterBarSlotType.leading);
    final buttons = _childFor(FilterBarSlotType.buttons);
    final center = _childFor(FilterBarSlotType.center);
    final trailing = _childFor(FilterBarSlotType.trailing);

    double layoutChild(RenderBox? child, BoxConstraints childConstraints) {
      if (child == null) {
        return 0.0;
      }
      child.layout(childConstraints, parentUsesSize: true);
      return child.size.width;
    }

    final leadingWidth = layoutChild(leading, line.copyWith(maxWidth: width));
    final buttonsWidth = layoutChild(buttons, line.copyWith(maxWidth: math.max(0.0, width - leadingWidth)));
    final remainingWidth = math.max(0.0, width - leadingWidth - buttonsWidth);

    // the trailing widget scrolls, so it is first laid out without a width limit to find its natural width
    var trailingWidth = layoutChild(trailing, line);
    final twoLines = trailingWidth > remainingWidth;
    if (twoLines) {
      trailingWidth = layoutChild(trailing, line.copyWith(maxWidth: width));
    }

    final centerWidth = twoLines ? remainingWidth : remainingWidth - trailingWidth;
    layoutChild(center, BoxConstraints.tightFor(width: centerWidth).copyWith(maxHeight: _lineHeight));

    void place(RenderBox? child, double dx, double top) {
      if (child != null) {
        (child.parentData! as FilterBarParentData).offset = Offset(dx, top + (_lineHeight - child.size.height) / 2);
      }
    }

    place(leading, 0.0, 0.0);
    place(buttons, leadingWidth, 0.0);
    place(center, leadingWidth + buttonsWidth, 0.0);
    place(trailing, width - trailingWidth, twoLines ? _lineHeight : 0.0);

    size = constraints.constrain(Size(width, twoLines ? 2 * _lineHeight : _lineHeight));
  }

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
