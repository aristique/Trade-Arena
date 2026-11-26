import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../data/order_history_repository.dart';
import '../models/order_history_model.dart';
import '../models/trading_model.dart';
import '../utils/format.dart';
import '../widgets/data_view.dart';

class OrderHistoryScreen extends StatelessWidget {
  const OrderHistoryScreen({super.key});
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) =>
        OrderHistoryModel(context.read<OrderHistoryRepository>())..load(),
    child: const _HistoryContent(),
  );
}

class _HistoryContent extends StatefulWidget {
  const _HistoryContent();
  @override
  State<_HistoryContent> createState() => _HistoryContentState();
}

class _HistoryContentState extends State<_HistoryContent> {
  final _scroll = ScrollController(keepScrollOffset: false);

  Future<void> _load({String? search}) async {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    await context.read<OrderHistoryModel>().load(search: search);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<OrderHistoryModel>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('История ордеров'),
        actions: [
          IconButton(
            tooltip: 'Обновить историю',
            onPressed: () => _load(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Поиск по тикеру или компании',
                prefixIcon: Icon(Icons.search),
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: (query) => _load(search: query),
            ),
          ),
          if (!model.loading)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('Загружено ${model.items.length} из ${model.total}'),
            ),
          Expanded(
            child: model.loading
                ? const Center(child: CircularProgressIndicator())
                : model.error != null && model.items.isEmpty
                ? ErrorView(message: model.error!, onRetry: () => _load())
                : model.items.isEmpty
                ? const Center(child: Text('Ордеры не найдены'))
                : ListView.builder(
                    controller: _scroll,
                    key: const ValueKey('order-history-list'),
                    itemCount: model.items.length + (model.hasMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == model.items.length) {
                        if (model.error != null) {
                          return Column(
                            children: [
                              Text(model.error!),
                              TextButton(
                                onPressed: model.loadMore,
                                child: const Text('Повторить загрузку'),
                              ),
                            ],
                          );
                        }
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (context.mounted) model.loadMore();
                        });
                        return const Padding(
                          padding: EdgeInsets.all(20),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final order = model.items[index];
                      final symbol =
                          context
                              .read<TradingModel>()
                              .byId(order.assetId)
                              ?.symbol ??
                          order.assetId;
                      final status = switch (order.status) {
                        OrderStatus.pending => 'Ожидает',
                        OrderStatus.executed => 'Исполнен',
                        OrderStatus.cancelled => 'Отменён',
                      };
                      return ListTile(
                        key: ValueKey(order.id),
                        title: Text(
                          '${order.side == OrderSide.buy ? 'Покупка' : 'Продажа'} $symbol',
                        ),
                        subtitle: Text(
                          '${order.quantity} шт. · $status · ${formatDateTime(order.createdAt)}',
                        ),
                        trailing: Text(
                          formatMoney(order.executedPrice ?? order.limitPrice!),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
