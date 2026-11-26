import 'models.dart';
import 'result.dart';

class OrderPage {
  OrderPage({required List<Order> items, required this.total})
    : items = List.unmodifiable(items);
  final List<Order> items;
  final int total;
}

abstract interface class OrderHistoryRepository {
  Future<Result<OrderPage>> fetchOrders({
    int page = 1,
    int limit = 20,
    String search = '',
  });
}
