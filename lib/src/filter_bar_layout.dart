import 'package:material_ui/material_ui.dart';
import 'package:paged_datatable/paged_datatable.dart';
import 'package:paged_datatable/src/render_filter_bar_layout.dart';

/// Lays out the parts of the [FilterBar], see [RenderFilterBarLayout].
class FilterBarLayout extends MultiChildRenderObjectWidget {
  final double lineHeight;

  const FilterBarLayout({super.key, required this.lineHeight, required super.children});

  @override
  RenderObject createRenderObject(BuildContext context) => RenderFilterBarLayout(lineHeight: lineHeight);

  @override
  void updateRenderObject(BuildContext context, RenderFilterBarLayout renderObject) {
    renderObject.lineHeight = lineHeight;
  }
}
