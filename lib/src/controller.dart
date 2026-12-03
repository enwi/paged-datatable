part of 'paged_datatable.dart';

typedef Fetcher<K extends Comparable<K>, T> =
    FutureOr<(List<T> resultset, K? nextPageToken)> Function(
      int pageSize,
      SortModel? sortModel,
      FilterModel filterModel,
      K? pageToken,
    );

typedef RowChangeListener<K extends Comparable<K>, T> = void Function(int index, T item);

/// [PagedDataTableController] represents the state of a [PagedDataTable] of type [T], using pagination keys of type [K].
///
/// Is recommended that [T] specifies a custom hashCode and equals method for comparison reasons.
final class PagedDataTableController<K extends Comparable<K>, T> extends FilterBarController {
  // the current dataset that is being displayed
  final List<T> _currentDataset = [];
  T _tableRow(int index) {
    // if (_configuration?.reverse ?? false) {
    //   return _currentDataset[_currentDataset.length - 1 - index];
    // }
    return _currentDataset[index];
  }

  // The list of filters' states
  final Map<String, FilterState> _filtersState = {};

  // it's a map because on not found map will return null, list will throw
  final Map<int, K> _paginationKeys = {};
  // The list of selected row indexes
  final Set<int> _selectedRows = {};
  final GlobalKey<FormState> _filtersFormKey = GlobalKey();
  List<int>? _pageSizes;
  // The function used to fetch items
  Fetcher<K, T>? _fetcher;
  // The list of special listeners which all are functions
  final Map<_ListenerType, dynamic> _listeners = {
    // Callbacks for row change. The key of the map is the row index, the value the list of listeners for the row
    _ListenerType.rowChange: <int, List<RowChangeListener<K, T>>>{},
  };
  PagedDataTableConfiguration? _configuration;

  // If something went wrong when fetching items, this is the latest error
  Object? _currentError;
  // the total items in the current dataset
  int _totalItems = 0;
  int _currentPageSize = 0;
  // The current index of the page, used to lookup token inside _paginationKeys
  int _currentPageIndex = 0;
  // a flag that indicates if there are more pages after the current one
  bool _hasNextPage = false;
  // The current sort model of the table
  SortModel? _currentSortModel;
  TableState _state = TableState.idle;
  // whether the controller was disposed, after which a fetch must not notify its listeners anymore
  bool _disposed = false;
  @override
  TableState get state => _state;
  set state(TableState newValue) {
    _state = newValue;
    notifyListeners();
  }

  FilterModel get filterModel => FilterModel._(_filtersState.map((key, value) => MapEntry(key, value.value)));

  /// A flag that indicates if the dataset has a next page
  bool get hasNextPage => _hasNextPage;

  /// A flag that indicates if the dataset has a previous page
  bool get hasPreviousPage => _currentPageIndex != 0;

  /// The current amount of items that are being displayed on the current page
  int get totalItems => _totalItems;

  /// The current page size
  int get pageSize => _currentPageSize;

  /// Sets the new page size for the table
  set pageSize(int pageSize) {
    _currentPageSize = pageSize;
    refresh(fromStart: true);
    notifyListeners();
  }

  /// The current sort model of the table
  SortModel? get sortModel => _currentSortModel;

  /// The list of selected row indexes
  List<int> get selectedRows => _selectedRows.toList(growable: false);

  /// The list of selected items.
  List<T> get selectedItems => UnmodifiableListView(_selectedRows.map((index) => _currentDataset[index]));

  /// The list of all items
  List<T> get currentDataset => UnmodifiableListView(_currentDataset);

  /// Updates the sort model and refreshes the dataset
  set sortModel(SortModel? sortModel) {
    _currentSortModel = sortModel;
    refresh(fromStart: true);
    notifyListeners();
  }

  /// Swipes the current sort model or sets it to [columnId].
  ///
  /// If the sort model was ascending, it gets changed to descending, and finally it gets changed to null.
  void swipeSortModel([String? columnId]) {
    if (columnId != null && _currentSortModel?.fieldName != columnId) {
      sortModel = SortModel._(fieldName: columnId, descending: false);
      return;
    }

    // Ignore if no sort model
    if (_currentSortModel == null) return;

    if (_currentSortModel!.descending) {
      sortModel = null;
    } else {
      sortModel = SortModel._(fieldName: _currentSortModel!.fieldName, descending: true);
    }
  }

  /// Advances to the next page
  Future<void> nextPage() => _fetch(_currentPageIndex + 1);

  /// Comes back to the previous page
  Future<void> previousPage() => _fetch(_currentPageIndex - 1);

  /// Refreshes the state of the table.
  ///
  /// If [fromStart] is true, it will fetch from the first page. Otherwise, will try to refresh
  /// the current page.
  void refresh({bool fromStart = false}) {
    if (fromStart) {
      _paginationKeys.clear();
      _totalItems = 0;
      _fetch();
    } else {
      _fetch(_currentPageIndex);
    }
  }

  /// Prints a helpful debug string. Only works in debug mode.
  void printDebugString() {
    if (kDebugMode) {
      final buf = StringBuffer();
      buf.writeln("TableController<$T>(");
      buf.writeln("   CurrentPageIndex($_currentPageIndex),");
      buf.writeln("   PaginationKeys(${_paginationKeys.values.join(", ")}),");
      buf.writeln("   Error($_currentError)");
      buf.writeln("   CurrentPageSize($_currentPageSize)");
      buf.writeln("   TotalItems($_totalItems)");
      buf.writeln("   State($_state)");
      buf.writeln(")");

      debugPrint(buf.toString());
    }
  }

  /// Removes the row with [item] from the dataset.
  ///
  /// This will use item to lookup based on its hashcode, so if you don't implement a custom
  /// one, this may not remove anything.
  void removeRow(T item) {
    final index = _currentDataset.indexOf(item);
    removeRowAt(index);
    _notifyOnRowChanged(index);
  }

  /// Removes a row at the specified [index].
  void removeRowAt(int index) {
    if (index >= _totalItems) {
      throw ArgumentError("index cannot be greater than or equals to the total list of items.", "index");
    }

    if (index < 0) {
      throw ArgumentError("index cannot be less than zero.", "index");
    }

    _currentDataset.removeAt(index);
    _totalItems--;
    _notifyOnRowChanged(index);
  }

  /// Inserts [value] in the current dataset at the specified [index]
  void insertAt(int index, T value) {
    _currentDataset.insert(index, value);
    _totalItems++;
    _notifyOnRowChanged(index);
  }

  /// Inserts [value] at the bottom of the current dataset
  void insert(T value) {
    insertAt(_totalItems, value);
    _notifyOnRowChanged(_totalItems);
  }

  /// Insert many [values] at the end of the current dataset
  List<int> insertMany(List<T> values, {bool update = true}) {
    final newIndices = List.generate(values.length, (index) => index + _totalItems);
    _currentDataset.addAll(values);
    _totalItems -= values.length;
    if (update) {
      _notifyRowChangedMany(newIndices);
    }
    return newIndices;
  }

  /// Insert many [values] at the end of the current dataset
  List<int> removeManyAt(List<int> indices, {bool update = true}) {
    // to properly track the indices that we need to remove, we sort the list in ascending order and cumulatively
    // shift all indices other than the first one down by 1
    final sortedIndices = Set<int>.from(indices).toList()..sort();
    for (int i = 1; i < sortedIndices.length; i++) {
      sortedIndices[i] -= i;
    }

    int removedSoFar = 0;
    for (final index in sortedIndices) {
      if (index >= (_totalItems - removedSoFar)) {
        throw ArgumentError("index cannot be greater than or equals to the total list of items.", "index");
      }

      if (index < 0) {
        throw ArgumentError("index cannot be less than zero.", "index");
      }

      _currentDataset.removeAt(index);
      removedSoFar--;
    }

    _totalItems += sortedIndices.length;

    if (update) {
      _notifyRowChangedMany(sortedIndices);
    }
    return sortedIndices;
  }

  /// Replace many [values] at the specified indices
  List<int> replaceMany(Map<int, T> values, {bool update = true}) {
    for (final entry in values.entries) {
      if (entry.key >= _totalItems) {
        throw ArgumentError(
          "Index cannot be greater than or equals to the total size of the current dataset.",
          "index",
        );
      }

      _currentDataset[entry.key] = entry.value;
    }

    if (update) {
      _notifyRowChangedMany(values.keys);
    }

    return values.keys.toList();
  }

  void bulkUpdate({
    List<T> insert = const [],
    List<int> remove = const [],
    Map<int, T> replace = const {},
    bool update = true,
  }) {
    // first we replace
    final replaced = replaceMany(replace, update: false);

    // then we remove
    final removed = removeManyAt(remove, update: false);

    // we need to update replaced indices:
    //    - sort removed and replaced ascending
    //    - all replaced indices lower than the smallest removed one stay the same
    //    - all higher ones are decremented by the index of the next-lowest removed index + 1
    final replacedSorted = Set<int>.from(replaced).toList()..sort();
    final removedSorted = Set<int>.from(removed).toList()..sort();
    final adjustedReplaced = <int>[];
    for (final replacedIndex in replacedSorted) {
      int adjustment = 0;
      for (final removedIndex in removedSorted) {
        if (replacedIndex < removedIndex) {
          break;
        }
        adjustment++;
      }
      adjustedReplaced.add(replacedIndex - adjustment);
    }

    final inserted = insertMany(insert, update: false);
    _notifyRowChangedMany({...adjustedReplaced, ...removed, ...inserted});
  }

  /// Replaces the element at [index] with [value]
  void replace(int index, T value) {
    if (index >= _totalItems) {
      throw ArgumentError("Index cannot be greater than or equals to the total size of the current dataset.", "index");
    }

    _currentDataset[index] = value;
    _notifyOnRowChanged(index);
  }

  /// Marks a row as selected
  void selectRow(int index) {
    _selectedRows.add(index);
    _notifyOnRowChanged(index);
  }

  /// Marks every row in the current result set as selected
  void selectAllRows() {
    final iterable = Iterable<int>.generate(_totalItems);
    _selectedRows.addAll(iterable);
    _notifyRowChangedMany(iterable);
  }

  /// Unselects every row
  void unselectAllRows() {
    final selectedRows = _selectedRows.toList(growable: false);
    _selectedRows.clear();
    _notifyRowChangedMany(selectedRows);
  }

  /// Unselects a row if was selected before
  void unselectRow(int index) {
    _selectedRows.remove(index);
    _notifyOnRowChanged(index);
  }

  /// Selects or unselects a row
  void toggleRow(int index) {
    if (_selectedRows.contains(index)) {
      _selectedRows.remove(index);
    } else {
      _selectedRows.add(index);
    }
    _notifyOnRowChanged(index);
  }

  /// Registers a callback that gets called when the row at [index] is updated.
  void addRowChangeListener(int index, RowChangeListener<K, T> onRowChange) {
    final listeners = _listeners[_ListenerType.rowChange] as Map<int, List<RowChangeListener<K, T>>>;
    final listenersForIndex = listeners[index] ?? [];
    listenersForIndex.add(onRowChange);
    listeners[index] = listenersForIndex;
  }

  /// Unregisters a row change callback.
  void removeRowChangeListener(int index, RowChangeListener<K, T> rowChangeListener) {
    final listeners = _listeners[_ListenerType.rowChange] as Map<int, List<RowChangeListener<K, T>>>;
    final listenersForIndex = listeners[index];
    if (listenersForIndex == null) return;

    int? toRemove;
    for (int i = 0; i < listenersForIndex.length; i++) {
      if (listenersForIndex[i] == rowChangeListener) {
        toRemove = i;
        break;
      }
    }

    if (toRemove != null) listenersForIndex.removeAt(toRemove);
  }

  /// Removes a filter, changing its value to null.
  void removeFilter(String filterId, {bool apply = true}) {
    final filter = _filtersState[filterId];
    if (filter == null) {
      throw ArgumentError("Filter with id $filterId not found.");
    }

    filter.value = null;
    notifyListeners();

    if (apply) {
      _fetch();
    }
  }

  bool tryRemoveFilter(String filterId, {bool apply = true}) {
    try {
      removeFilter(filterId, apply: apply);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Removes all the set filters, changing their values to null.
  void removeFilters({bool apply = true}) {
    _filtersState.forEach((key, value) {
      value.value = null;
    });
    notifyListeners();

    if (apply) {
      _fetch();
    }
  }

  /// Applies the current set filters and loads the table.
  ///
  /// The table is always loaded, also when the last filter value was removed, so that it no longer shows the rows of
  /// the removed filters.
  void applyFilters() {
    notifyListeners();
    _fetch();
  }

  /// Sets filter [filterId]'s value and applies all filters if [apply] is true
  void addFilter<F extends Object>(TableFilter<F> filter, {bool apply = true}) {
    _filtersState[filter.id] = filter.createState();

    if (apply) {
      applyFilters();
    }
  }

  /// Sets filter [filterId]'s value and applies all filters if [apply] is true
  void setFilter(String filterId, dynamic value, {bool apply = true}) {
    final filterState = _filtersState[filterId];
    if (filterState == null) {
      throw ArgumentError("Filter with id $filterId does not exist.", "filterId");
    }

    filterState.value = value;

    if (apply) {
      applyFilters();
    }
  }

  /// This method automatically calls notifyListeners too.
  void _notifyOnRowChanged(int rowIndex) {
    final rowChangeListeners = (_listeners[_ListenerType.rowChange] as Map<int, List<RowChangeListener<K, T>>>);
    final listeners = rowChangeListeners[rowIndex];
    try {
      if (listeners != null) {
        final item = _currentDataset[rowIndex];

        for (final listener in listeners) {
          listener(rowIndex, item);
        }
      }
    } catch (_) {
      listeners?.clear();
      rowChangeListeners.remove(rowIndex);
    } finally {
      notifyListeners();
    }
  }

  /// This method automatically calls notifyListeners too.
  void _notifyRowChangedMany(Iterable<int> indexes) {
    final listeners = (_listeners[_ListenerType.rowChange] as Map<int, List<RowChangeListener<K, T>>>);
    for (final index in indexes) {
      try {
        final listenerGroup = listeners[index];
        if (listenerGroup != null) {
          final value = _currentDataset[index]!;
          for (final listener in listenerGroup) {
            listener(index, value);
          }
        }
      } catch (_) {
        listeners.remove(index);
      }
    }
    notifyListeners();
  }

  /// Initializes the controller filling up properties
  void init({
    required List<ReadOnlyTableColumn>? columns,
    required Widget Function(BuildContext context, T item, int rowIndex)? rowBuilder,
    required List<int>? pageSizes,
    required int initialPageSize,
    required Fetcher<K, T> fetcher,
    required List<TableFilter> filters,
    required PagedDataTableConfiguration config,
  }) {
    if (_configuration != null) return;

    assert(columns != null || rowBuilder != null, "One of columns or rowBuilder must be specified");
    assert(
      !(columns != null && rowBuilder != null),
      "columns and rowBuilder must not both be specified at the same time",
    );
    if (columns != null) {
      assert(columns.isNotEmpty, "columns cannot be empty.");
    }

    _currentPageSize = initialPageSize;
    _pageSizes = pageSizes;
    _configuration = config;
    _fetcher = fetcher;
    _filtersState.addEntries(filters.map((filter) => MapEntry(filter.id, filter.createState())));

    // Schedule a fetch
    Future.microtask(_fetch);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _reset({required List<ReadOnlyTableColumn> columns}) {
    assert(columns.isNotEmpty, "columns cannot be empty.");

    // Schedule a fetch
    Future.microtask(_fetch);
  }

  Future<void> _fetch([int page = 0]) async {
    // a fetch can be scheduled or still running when the table is removed, and its result is then not needed anymore
    if (_disposed) {
      return;
    }

    final returnToState = switch (_state) {
      TableState.idle || TableState.backgroundLoading => _state,
      _ => TableState.idle,
    };

    _state = TableState.fetching;
    _selectedRows.clear();
    notifyListeners();

    if (_fetcher == null) {
      _state = returnToState;
      notifyListeners();
      return;
    }

    try {
      final pageToken = _paginationKeys[page];
      final filterModel = FilterModel._(_filtersState.map((key, value) => MapEntry(key, value.value)));

      var (items, nextPageToken) =
          await _fetcher?.call(_currentPageSize, sortModel, filterModel, pageToken) ?? (<T>[], null);
      if (_disposed) {
        return;
      }

      _hasNextPage = nextPageToken != null;
      _currentPageIndex = page;
      if (nextPageToken != null) {
        _paginationKeys[page + 1] = nextPageToken;
      }

      if (_configuration!.copyItems) {
        items = items.toList();
      }

      /* the following may be more efficient than clearing the list and adding items again */

      _currentDataset.clear();
      _currentDataset.addAll(items);
      // if no items, clear dataset
      // if (items.isEmpty) {
      //   _currentDataset.clear();
      // }

      // // if no items before, just add all
      // else if (_totalItems == 0) {
      //   _currentDataset.addAll(items);
      // }

      // // if now more items than before, replace then add
      // else if (items.length > _totalItems) {
      //   _currentDataset.replaceRange(0, _totalItems - 1, items);
      // }

      // // if now less than items than before, replace and remove
      // else {
      //   _currentDataset.replaceRange(0, items.length - 1, items);
      //   if (items.length < _totalItems) {
      //     _currentDataset.removeRange(items.length, _totalItems - 1);
      //   }
      // }

      _totalItems = items.length;
      _state = returnToState;
      _currentError = null;
      notifyListeners();
    } catch (err, stack) {
      if (_disposed) {
        return;
      }
      debugPrint("An error occurred trying to fetch a page: $err");
      debugPrint(stack.toString());
      _state = TableState.error;
      _currentError = err;
      _totalItems = 0;
      _currentDataset.clear();
      notifyListeners();
    }
  }
}

enum _ListenerType { rowChange }
