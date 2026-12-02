import 'package:material_ui/material_ui.dart';
import 'package:paged_datatable/paged_datatable.dart';

class FiltersDialog extends StatelessWidget {
  final FilterBarThemeData theme;
  final Widget Function(BuildContext context) menuBuilder;
  final void Function()? onRemoveFilters;
  final void Function()? onCancelFilters;
  final void Function()? onApplyFilters;
  final double availableWidth;
  final RelativeRect? rect;

  const FiltersDialog({
    super.key,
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
