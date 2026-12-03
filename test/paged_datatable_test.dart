import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:paged_datatable/paged_datatable.dart';

void main() {
  group('ColumnSize', () {
    test('FixedColumnSize reports fixed size and constraints', () {
      const size = FixedColumnSize(120);

      expect(size.calculateConstraints(999), 120);
      expect(size, const FixedColumnSize(120));
      expect(size, isNot(const FixedColumnSize(121)));
    });

    test('FractionalColumnSize reports fraction and constraints', () {
      const size = FractionalColumnSize(0.25);

      expect(size.fraction, closeTo(0.25, 0.0001));
      expect(size.calculateConstraints(400), closeTo(100, 0.0001));
      expect(size, const FractionalColumnSize(0.25));
    });

    test('FractionalColumnSize rejects non-positive values', () {
      expect(() => FractionalColumnSize(0), throwsAssertionError);
      expect(() => FractionalColumnSize(-0.1), throwsAssertionError);
    });

    test('RemainingColumnSize clamps negative widths', () {
      const size = RemainingColumnSize();

      expect(size.calculateConstraints(-50), 0);
      expect(size.calculateConstraints(100), 100);
    });

    test('MaxColumnSize uses max constraints and fractions', () {
      const size = MaxColumnSize(FixedColumnSize(120), FractionalColumnSize(0.5));

      expect(size.fraction, closeTo(0.5, 0.0001));
      expect(size.calculateConstraints(400), closeTo(200, 0.0001));
    });

    test('MaxColumnSize combinations resolve max constraints', () {
      const fixedFixed = MaxColumnSize(FixedColumnSize(80), FixedColumnSize(120));
      const fixedFractional = MaxColumnSize(FixedColumnSize(80), FractionalColumnSize(0.25));
      const fractionalFractional = MaxColumnSize(FractionalColumnSize(0.25), FractionalColumnSize(0.5));
      const fixedRemaining = MaxColumnSize(FixedColumnSize(80), RemainingColumnSize());
      const fractionalRemaining = MaxColumnSize(FractionalColumnSize(0.25), RemainingColumnSize());
      const remainingRemaining = MaxColumnSize(RemainingColumnSize(), RemainingColumnSize());

      expect(fixedFixed.calculateConstraints(500), 120);

      expect(fixedFractional.fraction, closeTo(0.25, 0.0001));
      expect(fixedFractional.calculateConstraints(200), 80);
      expect(fixedFractional.calculateConstraints(400), closeTo(100, 0.0001));

      expect(fractionalFractional.fraction, closeTo(0.5, 0.0001));
      expect(fractionalFractional.calculateConstraints(200), closeTo(100, 0.0001));
      expect(fractionalFractional.calculateConstraints(400), closeTo(200, 0.0001));

      expect(fixedRemaining.fraction, 0);
      expect(fixedRemaining.calculateConstraints(50), 80);
      expect(fixedRemaining.calculateConstraints(200), 200);

      expect(fractionalRemaining.fraction, closeTo(0.25, 0.0001));
      expect(fractionalRemaining.calculateConstraints(0), 0);
      expect(fractionalRemaining.calculateConstraints(100), 100);

      expect(remainingRemaining.fraction, 0);
      expect(remainingRemaining.calculateConstraints(300), 300);
    });

    test('Nested MaxColumnSize resolves max of max', () {
      const nested = MaxColumnSize(
        MaxColumnSize(FixedColumnSize(50), FractionalColumnSize(0.2)),
        MaxColumnSize(RemainingColumnSize(), FixedColumnSize(120)),
      );

      expect(nested.fraction, closeTo(0.2, 0.0001));
      expect(nested.calculateConstraints(100), 120);
      expect(nested.calculateConstraints(400), 400);
    });
  });

  group('_calculateColumnWidth', () {
    testWidgets('resolves fixed, fractional, and remaining sizes', (tester) async {
      const maxWidth = 800.0;

      await tester.pumpWidget(
        _TestHarness(
          width: maxWidth,
          child: PagedDataTable<String, String>(
            columns: [
              TableColumn<String, String>(
                title: const Text('Fixed', key: Key('fixed-title')),
                cellBuilder: _emptyCell,
                size: const FixedColumnSize(100),
              ),
              TableColumn<String, String>(
                title: const Text('Fractional', key: Key('fractional-title')),
                cellBuilder: _emptyCell,
                size: const FractionalColumnSize(0.25),
              ),
              TableColumn<String, String>(
                title: const Text('Remaining', key: Key('remaining-title')),
                cellBuilder: _emptyCell,
                size: const RemainingColumnSize(),
              ),
            ],
            fetcher: _emptyFetcher,
            filterBar: const SizedBox.shrink(),
            footer: const SizedBox.shrink(),
          ),
        ),
      );

      await tester.pump();

      expect(_headerWidthForKey(tester, const Key('fixed-title')), closeTo(100, 0.1));
      expect(_headerWidthForKey(tester, const Key('fractional-title')), closeTo(175, 0.1));
      expect(_headerWidthForKey(tester, const Key('remaining-title')), closeTo(525, 0.1));
    });

    testWidgets('max size honors fixed minimum when remaining is smaller', (tester) async {
      const maxWidth = 200.0;

      await tester.pumpWidget(
        _TestHarness(
          width: maxWidth,
          child: PagedDataTable<String, String>(
            columns: [
              TableColumn<String, String>(
                title: const Text('Max', key: Key('max-title')),
                cellBuilder: _emptyCell,
                size: const MaxColumnSize(RemainingColumnSize(), FixedColumnSize(200)),
              ),
              TableColumn<String, String>(
                title: const Text('Fixed', key: Key('fixed-title-2')),
                cellBuilder: _emptyCell,
                size: const FixedColumnSize(100),
              ),
            ],
            fetcher: _emptyFetcher,
            filterBar: const SizedBox.shrink(),
            footer: const SizedBox.shrink(),
          ),
        ),
      );

      await tester.pump();

      expect(_headerWidthForKey(tester, const Key('max-title')), closeTo(200, 0.1));
      expect(_headerWidthForKey(tester, const Key('fixed-title-2')), closeTo(100, 0.1));
    });

    testWidgets('remaining column clamps to zero when no space left', (tester) async {
      const maxWidth = 200.0;

      await tester.pumpWidget(
        _TestHarness(
          width: maxWidth,
          child: PagedDataTable<String, String>(
            columns: [
              TableColumn<String, String>(
                title: const Text('Fixed', key: Key('fixed-title-3')),
                cellBuilder: _emptyCell,
                size: const FixedColumnSize(250),
              ),
              TableColumn<String, String>(
                title: const Text('Remaining', key: Key('remaining-title-2')),
                cellBuilder: _emptyCell,
                size: const RemainingColumnSize(),
              ),
            ],
            fetcher: _emptyFetcher,
            filterBar: const SizedBox.shrink(),
            footer: const SizedBox.shrink(),
          ),
        ),
      );

      await tester.pump();

      final remainingTitleSize = tester.getSize(find.byKey(const Key('remaining-title-2'), skipOffstage: false));
      expect(remainingTitleSize.width, closeTo(0, 0.1));
    });
  });

  group('Filters', () {
    late int fetches;
    late PagedDataTableController<num, String> controller;

    setUp(() {
      fetches = 0;
      controller = PagedDataTableController<num, String>();
      controller.init(
        columns: null,
        rowBuilder: (_, _, _) => const SizedBox(),
        pageSizes: const [10],
        initialPageSize: 10,
        fetcher: (_, _, _, _) {
          fetches++;
          return (<String>[], null);
        },
        filters: [TextTableFilter(id: 'text', name: 'Text', chipFormatter: (value) => value)],
        config: const PagedDataTableConfiguration(),
      );
    });

    testWidgets('applying the filters after the last value was removed loads the table', (tester) async {
      controller.setFilter('text', 'value');
      await tester.pump();
      fetches = 0;

      controller.setFilter('text', null, apply: false);
      controller.applyFilters();
      await tester.pump();

      expect(fetches, 1);
      expect(controller.filterModel['text'], isNull);
    });

    testWidgets('an emptied text filter removes its value', (tester) async {
      final filter = TextTableFilter(id: 'text', name: 'Text', chipFormatter: (value) => value, initialValue: 'value');
      final state = filter.createState();
      final form = GlobalKey<FormState>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: form,
              child: Builder(builder: (context) => filter.buildPicker(context, state)),
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), '');
      form.currentState!.save();

      expect(state.value, isNull);
    });
  });

  group('Disposal', () {
    PagedDataTableController<num, String> initController(Fetcher<num, String> fetcher) =>
        PagedDataTableController<num, String>()..init(
          columns: null,
          rowBuilder: (_, _, _) => const SizedBox(),
          pageSizes: const [10],
          initialPageSize: 10,
          fetcher: fetcher,
          filters: const [],
          config: const PagedDataTableConfiguration(),
        );

    testWidgets('a fetch that finishes after the controller was disposed is ignored', (tester) async {
      final response = Completer<(List<String>, num?)>();
      final controller = initController((_, _, _, _) => response.future);
      await tester.pump();
      expect(controller.state, TableState.fetching);

      controller.dispose();
      response.complete((['row'], null));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });

    testWidgets('a fetch that fails after the controller was disposed is ignored', (tester) async {
      final response = Completer<(List<String>, num?)>();
      final controller = initController((_, _, _, _) => response.future);
      await tester.pump();

      controller.dispose();
      response.completeError(Exception('offline'));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });

    testWidgets('a fetch that was scheduled before the controller was disposed does not run', (tester) async {
      var fetches = 0;
      final controller = initController((_, _, _, _) {
        fetches++;
        return (<String>[], null);
      });

      controller.dispose();
      await tester.pump();

      expect(fetches, 0);
      expect(tester.takeException(), isNull);
    });
  });

  group('FilterBar layout', () {
    const trailingKey = Key('trailing');
    const centerKey = Key('center');

    Widget filterBar({int buttons = 2, double trailingWidth = 300}) => FilterBar(
      controller: PagedDataTableController<String, String>(),
      theme: FilterBarThemeData(),
      menuButtons: [
        for (var i = 0; i < buttons; i++)
          FilterBarMenuButton(icon: const Icon(Icons.filter_list), menuBuilder: (_) => const SizedBox()),
      ],
      center: const SizedBox.expand(key: centerKey),
      trailing: SizedBox(key: trailingKey, width: trailingWidth, height: 30),
    );

    testWidgets('reports the width of its parts to an intrinsic width', (tester) async {
      await tester.pumpWidget(
        _TestHarness(
          width: 700,
          child: Align(
            alignment: Alignment.topLeft,
            child: IntrinsicWidth(
              child: FilterBar(
                controller: PagedDataTableController<String, String>(),
                theme: FilterBarThemeData(),
                menuButtons: [
                  FilterBarMenuButton(icon: const Icon(Icons.filter_list), menuBuilder: (_) => const SizedBox()),
                ],
                trailing: const SizedBox(key: trailingKey, width: 100, height: 30),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final button = tester.getRect(find.byType(IconButton));
      // the button with the horizontal padding of the theme, followed by the trailing widget, in one line
      expect(tester.getSize(find.byType(FilterBar)), Size(16 + button.width + 16 + 100, 50));
      expect(tester.getRect(find.byKey(trailingKey)).center.dy, button.center.dy);
    });

    testWidgets('places the trailing widget next to the filter buttons if it fits', (tester) async {
      await tester.pumpWidget(
        _TestHarness(
          width: 700,
          child: Align(alignment: Alignment.topLeft, child: filterBar()),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(FilterBar)).height, 50);
      final trailing = tester.getRect(find.byKey(trailingKey));
      final center = tester.getRect(find.byKey(centerKey));
      expect(trailing.right, 700);
      expect(trailing.center.dy, center.center.dy);
      expect(center.right, trailing.left);
    });

    testWidgets('places the trailing widget in a second line if it does not fit next to the filter buttons', (
      tester,
    ) async {
      await tester.pumpWidget(
        _TestHarness(
          width: 400,
          child: Align(alignment: Alignment.topLeft, child: filterBar()),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(FilterBar)).height, 100);
      final trailing = tester.getRect(find.byKey(trailingKey));
      expect(trailing.right, 400);
      expect(trailing.top, greaterThanOrEqualTo(50));
      expect(tester.getRect(find.byKey(centerKey)).bottom, lessThanOrEqualTo(50));
    });

    testWidgets('scrolls a trailing widget that is wider than the bar, and filter buttons that do not fit', (
      tester,
    ) async {
      await tester.pumpWidget(
        _TestHarness(
          width: 200,
          child: Align(alignment: Alignment.topLeft, child: filterBar(buttons: 8, trailingWidth: 600)),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(FilterBar)), const Size(200, 100));
      // the trailing widget is scrolled to its end, and the first filter button is visible
      expect(tester.getRect(find.byKey(trailingKey)).right, 200);
      expect(tester.getRect(find.byIcon(Icons.filter_list).first).left, greaterThanOrEqualTo(0));
    });
  });

  group('DefaultFooter layout', () {
    Widget table(double width) => _TestHarness(
      width: width,
      child: PagedDataTable<String, String>(
        columns: [
          TableColumn<String, String>(
            title: const Text('Column'),
            cellBuilder: _emptyCell,
            size: const RemainingColumnSize(),
          ),
        ],
        fetcher: _emptyFetcher,
        filterBar: const SizedBox.shrink(),
      ),
    );

    testWidgets('keeps the controls at the end of a wide footer', (tester) async {
      await tester.pumpWidget(table(700));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.byType(NavigationButtons<String, String>)).right, 700);
    });

    testWidgets('scrolls the controls on a narrow screen', (tester) async {
      await tester.pumpWidget(table(320));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.byType(NavigationButtons<String, String>)).right, 320);
    });
  });
}

class _TestHarness extends StatelessWidget {
  final double width;
  final Widget child;

  const _TestHarness({required this.width, required this.child});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      localizationsDelegates: const [
        PagedDataTableLocalization.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')],
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, height: 300, child: child),
        ),
      ),
    );
  }
}

Widget _emptyCell(BuildContext context, String item, int index) => const SizedBox.shrink();

Future<(List<String> resultset, String? nextPageToken)> _emptyFetcher(
  int pageSize,
  SortModel? sortModel,
  FilterModel filterModel,
  String? pageToken,
) {
  return Future.value((<String>[], null));
}

double _headerWidthForKey(WidgetTester tester, Key key) {
  final titleFinder = find.byKey(key, skipOffstage: false);
  final titleElement = tester.element(titleFinder);

  double? width;
  titleElement.visitAncestorElements((ancestor) {
    final widget = ancestor.widget;
    if (widget is SizedBox && widget.width != null) {
      width = widget.width;
      return false;
    }
    return true;
  });

  if (width != null) {
    return width!;
  }

  final sizedBoxes = find.ancestor(of: titleFinder, matching: find.byType(SizedBox));
  if (tester.widgetList(sizedBoxes).isNotEmpty) {
    return tester.getSize(sizedBoxes.first).width;
  }

  return tester.getSize(titleFinder).width;
}
