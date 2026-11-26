import 'package:flutter/foundation.dart';

import '../data/models.dart';
import '../data/order_history_repository.dart';
import '../data/result.dart';

class OrderHistoryModel extends ChangeNotifier {
  OrderHistoryModel(this._repository);
  final OrderHistoryRepository _repository;
  static const limit = 20;
  List<Order> _items = const [];
  int _page = 0;
  int _total = 0;
  int _request = 0;
  bool _loading = false;
  bool _loadingMore = false;
  bool _disposed = false;
  String _search = '';
  String? _error;

  List<Order> get items => _items;
  int get total => _total;
  String get search => _search;
  String? get error => _error;
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  bool get hasMore => _items.length < _total;

  Future<void> load({String? search}) async {
    if (_disposed) return;
    _search = search?.trim() ?? _search;
    final request = ++_request;
    _items = const [];
    _page = 0;
    _total = 0;
    _loading = true;
    _loadingMore = false;
    _error = null;
    notifyListeners();
    final result = await _repository.fetchOrders(search: _search, limit: limit);
    if (_disposed || request != _request) return;
    switch (result) {
      case Ok(:final value):
        _items = value.items;
        _total = value.total;
        _page = 1;
      case Err(:final msg):
        _error = msg;
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (_disposed || _loading || _loadingMore || !hasMore) return;
    final request = _request;
    _loadingMore = true;
    _error = null;
    notifyListeners();
    final result = await _repository.fetchOrders(
      page: _page + 1,
      limit: limit,
      search: _search,
    );
    if (_disposed || request != _request) return;
    switch (result) {
      case Ok(:final value):
        final ids = _items.map((o) => o.id).toSet();
        _items = List.unmodifiable([
          ..._items,
          ...value.items.where((o) => ids.add(o.id)),
        ]);
        _total = value.items.isEmpty ? _items.length : value.total;
        _page++;
      case Err(:final msg):
        _error = msg;
    }
    _loadingMore = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
