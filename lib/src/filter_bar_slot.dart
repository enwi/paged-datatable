import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paged_datatable/paged_datatable.dart';
import 'package:paged_datatable/src/filter_bar_layout.dart';

/// The parts of the [FilterBar], see [RenderFilterBarLayout].
enum FilterBarSlotType { leading, buttons, center, trailing }

class FilterBarParentData extends ContainerBoxParentData<RenderBox> {
  FilterBarSlotType? slot;
}

/// Marks [child] as the part [slot] of the [FilterBar].
class FilterBarSlot extends ParentDataWidget<FilterBarParentData> {
  final FilterBarSlotType slot;

  const FilterBarSlot({super.key, required this.slot, required super.child});

  @override
  void applyParentData(RenderObject renderObject) {
    final parentData = renderObject.parentData! as FilterBarParentData;
    if (parentData.slot != slot) {
      parentData.slot = slot;
      renderObject.parent?.markNeedsLayout();
    }
  }

  @override
  Type get debugTypicalAncestorWidgetClass => FilterBarLayout;
}
