import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:trade_arena/data/models.dart';
import 'package:trade_arena/data/order_history_repository.dart';
import 'package:trade_arena/data/result.dart';
import 'package:trade_arena/models/order_history_model.dart';

class HistoryRepository implements OrderHistoryRepository {
  HistoryRepository(this.fetch);
  final Future<Result<OrderPage>> Function(int page, String search) fetch;
  @override
  Future<Result<OrderPage>> fetchOrders({
    int page = 1,
    int limit = 20,
    String search = '',
  }) => fetch(page, search);
}

List<Order> orders(int start, int count) => List.generate(
  count,
  (i) => Order(
    id: '${start + i}',
    userId: '1',
    assetId: 'a_tsla',
    side: OrderSide.buy,
    type: OrderType.limit,
    quantity: 1,
    limitPrice: 50,
    fee: .05,
    status: OrderStatus.pending,
    createdAt: DateTime.utc(2026, 11, 27),
  ),
);

void main() {
  test('Страницы добавляются однократно при повторном loadMore', () async {
    final pending = Completer<Result<OrderPage>>();
    var calls = 0;
    final model = OrderHistoryModel(
      HistoryRepository((page, search) async {
        calls++;
        return page == 1
            ? Ok(OrderPage(items: orders(0, 20), total: 23))
            : pending.future;
      }),
    );
    await model.load();
    final first = model.loadMore();
    await model.loadMore();
    expect(calls, 2);
    pending.complete(Ok(OrderPage(items: orders(20, 3), total: 23)));
    await first;
    expect(model.items.length, 23);
    expect(model.hasMore, isFalse);
    expect(() => model.items.clear(), throwsUnsupportedError);
  });
  test('Повторная попытка сохраняет серверный поисковый запрос', () async {
    var fail = true;
    final model = OrderHistoryModel(
      HistoryRepository((page, search) async {
        expect(search, 'AAPL');
        return fail
            ? const Err('Нет сети')
            : Ok(OrderPage(items: orders(0, 3), total: 3));
      }),
    );
    await model.load(search: ' AAPL ');
    expect(model.error, 'Нет сети');
    fail = false;
    await model.load();
    expect(model.items.length, 3);
    expect(model.search, 'AAPL');
  });
  test(
    'Поздний ответ предыдущего поиска не заменяет новый результат',
    () async {
      final old = Completer<Result<OrderPage>>();
      final model = OrderHistoryModel(
        HistoryRepository(
          (page, search) async => search == 'old'
              ? old.future
              : Ok(OrderPage(items: orders(100, 1), total: 1)),
        ),
      );
      final request = model.load(search: 'old');
      await model.load(search: 'new');
      old.complete(Ok(OrderPage(items: orders(0, 20), total: 20)));
      await request;
      expect(model.items.single.id, '100');
    },
  );
  test(
    'Ошибка следующей страницы сохраняет записи и позволяет повторить',
    () async {
      var fail = true;
      final model = OrderHistoryModel(
        HistoryRepository(
          (page, search) async => page == 1
              ? Ok(OrderPage(items: orders(0, 20), total: 23))
              : fail
              ? const Err('Нет сети')
              : Ok(OrderPage(items: orders(20, 3), total: 23)),
        ),
      );
      await model.load();
      await model.loadMore();
      expect(model.items.length, 20);
      expect(model.error, isNotNull);
      fail = false;
      await model.loadMore();
      expect(model.items.length, 23);
      expect(model.error, isNull);
    },
  );
}
