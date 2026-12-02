import 'package:material_ui/material_ui.dart';
import 'package:paged_datatable/paged_datatable.dart';

/// The default footer renderer for [PagedDataTable].
///
/// It renders the [RefreshTable], [PageSizeSelector], [CurrentPage] and [NavigationButtons] widgets.
class DefaultFooter<K extends Comparable<K>, T> extends StatelessWidget {
  /// An additional widget to render at the left of the footer
  final Widget? child;

  const DefaultFooter({this.child, super.key});

  @override
  Widget build(BuildContext context) {
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RefreshTable<K, T>(),
        const VerticalDivider(width: 3, indent: 10, endIndent: 10),
        PageSizeSelector<K, T>(),
        const VerticalDivider(width: 3, indent: 10, endIndent: 10),
        CurrentPage<K, T>(),
        const VerticalDivider(width: 3, indent: 10, endIndent: 10),
        NavigationButtons<K, T>(),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          if (child != null) Expanded(child: child!) else const Spacer(),
          // the controls keep their natural width as long as it fits, and they scroll on narrow screens
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth),
            child: SingleChildScrollView(scrollDirection: Axis.horizontal, reverse: true, child: controls),
          ),
        ],
      ),
    );
  }
}
