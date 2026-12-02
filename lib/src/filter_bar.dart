part of 'paged_datatable.dart';

/// The filter bar is displayed above the table header
class FilterBar extends StatelessWidget {
  /// Controller for FilterBar
  final FilterBarController controller;

  /// Theming for FilterBar
  final FilterBarThemeData theme;

  /// All filter bar menu buttons
  final List<FilterBarMenuButton> menuButtons;

  /// Optional leading widget
  final Widget? leading;

  /// Optional center widget, usually [FilterBarChipList]
  final Widget? center;

  /// Optional trailing widget
  final Widget? trailing;

  const FilterBar({
    super.key,
    required this.controller,
    required this.theme,
    required this.menuButtons,
    this.leading,
    this.center,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    Widget child = ListenableBuilder(
      listenable: controller,
      builder: (context, child) {
        return FilterBarLayout(
          lineHeight: theme.filterBarHeight,
          children: [
            /* Leading widget */
            if (leading != null) FilterBarSlot(slot: FilterBarSlotType.leading, child: leading!),

            /* Filter buttons, which can be scrolled if they do not fit */
            FilterBarSlot(
              slot: FilterBarSlotType.buttons,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Container(
                  margin: theme.padding,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ...menuButtons.map(
                        (button) => IconButton(
                          padding: theme.cellPadding,
                          onPressed: controller.isFetching()
                              ? null
                              : () => _showFilterOverlay(
                                  context: context,
                                  theme: theme,
                                  menuBuilder: button.menuBuilder,
                                  onRemoveFilters: button.onRemoveFilters,
                                  onCancelFilters: button.onCancelFilters,
                                  onApplyFilters: button.onApplyFilters,
                                ),
                          tooltip: button.tooltip,
                          icon: button.icon,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            /* Center widget */
            if (center != null) FilterBarSlot(slot: FilterBarSlotType.center, child: center!),

            /* Trailing widget, which can be scrolled if it does not fit in a line of its own */
            if (trailing != null)
              FilterBarSlot(
                slot: FilterBarSlotType.trailing,
                child: SingleChildScrollView(scrollDirection: Axis.horizontal, reverse: true, child: trailing!),
              ),
          ],
        );
      },
    );

    if (theme.chipTheme != null) {
      child = ChipTheme(data: theme.chipTheme!, child: child);
    }

    return child;
  }

  Future<void> _showFilterOverlay({
    required final BuildContext context,
    required final FilterBarThemeData theme,
    required final Widget Function(BuildContext context) menuBuilder,
    final void Function()? onRemoveFilters,
    final void Function()? onCancelFilters,
    final void Function()? onApplyFilters,
  }) {
    final mediaWidth = MediaQuery.of(context).size.width;
    final bool isBottomSheet = mediaWidth < theme.filterDialogBreakpoint;

    if (isBottomSheet) {
      return showModalBottomSheet(
        barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
        context: context,
        builder: (context) => FiltersDialog(
          theme: theme,
          menuBuilder: menuBuilder,
          onRemoveFilters: onRemoveFilters,
          onCancelFilters: onCancelFilters,
          onApplyFilters: onApplyFilters,
          availableWidth: mediaWidth,
          rect: null,
        ),
      );
    }

    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final offset = renderBox.localToGlobal(Offset.zero);
    final rect = RelativeRect.fromLTRB(offset.dx + 10, offset.dy + renderBox.size.height - 10, 0, 0);

    return showDialog(
      context: context,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      builder: (context) => FiltersDialog(
        theme: theme,
        menuBuilder: menuBuilder,
        onRemoveFilters: onRemoveFilters,
        onCancelFilters: onCancelFilters,
        onApplyFilters: onApplyFilters,
        availableWidth: mediaWidth,
        rect: rect,
      ),
    );
  }
}
