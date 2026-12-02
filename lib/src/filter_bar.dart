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
        return _FilterBarLayout(
          lineHeight: theme.filterBarHeight,
          children: [
            /* Leading widget */
            if (leading != null) _FilterBarSlot(slot: _FilterBarSlotType.leading, child: leading!),

            /* Filter buttons, which can be scrolled if they do not fit */
            _FilterBarSlot(
              slot: _FilterBarSlotType.buttons,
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
            if (center != null) _FilterBarSlot(slot: _FilterBarSlotType.center, child: center!),

            /* Trailing widget, which can be scrolled if it does not fit in a line of its own */
            if (trailing != null)
              _FilterBarSlot(
                slot: _FilterBarSlotType.trailing,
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
        builder: (context) => _FiltersDialog(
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
      builder: (context) => _FiltersDialog(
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

class _FiltersDialog extends StatelessWidget {
  final FilterBarThemeData theme;
  final Widget Function(BuildContext context) menuBuilder;
  final void Function()? onRemoveFilters;
  final void Function()? onCancelFilters;
  final void Function()? onApplyFilters;
  final double availableWidth;
  final RelativeRect? rect;

  const _FiltersDialog({
    required this.theme,
    required this.menuBuilder,
    this.onRemoveFilters,
    this.onCancelFilters,
    this.onApplyFilters,
    required this.availableWidth,
    this.rect,
  });

  @override
  Widget build(BuildContext context) {
    final localizations = PagedDataTableLocalization.of(context);

    Widget filtersList = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8.0),
      child: menuBuilder.call(context),
    );

    final buttons = Padding(
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          if (onRemoveFilters != null)
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.secondary,
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
              ),
              onPressed: () {
                Navigator.pop(context);
                onRemoveFilters?.call();
              },
              child: Text(localizations.removeAllFiltersButtonText),
            ),

          const Spacer(),

          if (onCancelFilters != null)
            TextButton(
              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20)),
              onPressed: () {
                Navigator.pop(context);
                onCancelFilters?.call();
              },
              child: Text(localizations.cancelFilteringButtonText),
            ),

          if (onApplyFilters != null) ...[
            const SizedBox(width: 10),
            FilledButton(
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20)),
              onPressed: () {
                Navigator.pop(context);
                onApplyFilters?.call();
              },
              child: Text(localizations.applyFilterButtonText),
            ),
          ],
        ],
      ),
    );

    if (rect == null) {
      filtersList = Expanded(child: filtersList);
    }

    Widget child = Material(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(28))),
      elevation: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          filtersList,
          if (onRemoveFilters != null || onCancelFilters != null || onApplyFilters != null) ...[
            const Divider(height: 0),
            buttons,
          ],
        ],
      ),
    );

    if (rect != null) {
      return Stack(
        fit: StackFit.loose,
        children: [
          Positioned(
            top: rect!.top,
            left: rect!.left,
            child: Container(
              width: availableWidth * theme.filterDialogWidthFactor,
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(blurRadius: 3, color: Colors.black54)],
                borderRadius: BorderRadius.all(Radius.circular(28)),
              ),
              child: child,
            ),
          ),
        ],
      );
    }

    return child;
  }
}

/// The parts of the [FilterBar], see [_RenderFilterBarLayout].
enum _FilterBarSlotType { leading, buttons, center, trailing }

class _FilterBarParentData extends ContainerBoxParentData<RenderBox> {
  _FilterBarSlotType? slot;
}

/// Marks [child] as the part [slot] of the [FilterBar].
class _FilterBarSlot extends ParentDataWidget<_FilterBarParentData> {
  final _FilterBarSlotType slot;

  const _FilterBarSlot({required this.slot, required super.child});

  @override
  void applyParentData(RenderObject renderObject) {
    final parentData = renderObject.parentData! as _FilterBarParentData;
    if (parentData.slot != slot) {
      parentData.slot = slot;
      renderObject.parent?.markNeedsLayout();
    }
  }

  @override
  Type get debugTypicalAncestorWidgetClass => _FilterBarLayout;
}

/// Lays out the parts of the [FilterBar], see [_RenderFilterBarLayout].
class _FilterBarLayout extends MultiChildRenderObjectWidget {
  final double lineHeight;

  const _FilterBarLayout({required this.lineHeight, required super.children});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderFilterBarLayout(lineHeight: lineHeight);

  @override
  void updateRenderObject(BuildContext context, _RenderFilterBarLayout renderObject) {
    renderObject.lineHeight = lineHeight;
  }
}

/// Lays out the leading widget, the filter buttons, the center widget and the trailing widget of the [FilterBar].
///
/// The leading widget, the filter buttons and the trailing widget are laid out at their natural widths. If they fit
/// next to each other, they are placed in one line, with the trailing widget at the end and the center widget in the
/// space between the filter buttons and the trailing widget. Otherwise the trailing widget is placed in a second line,
/// aligned to the end, where it scrolls if it is wider than the bar, and the center widget gets the rest of the first
/// line. The filter buttons scroll if they do not fit next to the leading widget.
class _RenderFilterBarLayout extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FilterBarParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FilterBarParentData> {
  _RenderFilterBarLayout({required double lineHeight}) : _lineHeight = lineHeight;

  double _lineHeight;
  set lineHeight(double value) {
    if (value != _lineHeight) {
      _lineHeight = value;
      markNeedsLayout();
    }
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FilterBarParentData) {
      child.parentData = _FilterBarParentData();
    }
  }

  RenderBox? _childFor(_FilterBarSlotType slot) {
    RenderBox? child = firstChild;
    while (child != null) {
      final parentData = child.parentData! as _FilterBarParentData;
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
    final leading = _childFor(_FilterBarSlotType.leading);
    final buttons = _childFor(_FilterBarSlotType.buttons);
    final center = _childFor(_FilterBarSlotType.center);
    final trailing = _childFor(_FilterBarSlotType.trailing);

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
        (child.parentData! as _FilterBarParentData).offset = Offset(dx, top + (_lineHeight - child.size.height) / 2);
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
