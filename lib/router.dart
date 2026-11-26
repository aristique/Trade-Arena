import 'package:go_router/go_router.dart';

import 'data/models.dart';
import 'models/auth_model.dart';
import 'screens/leaderboard_screen.dart';
import 'screens/login_screen.dart';
import 'screens/market_screen.dart';
import 'screens/news_screen.dart';
import 'screens/order_screen.dart';
import 'screens/order_history_screen.dart';
import 'screens/portfolio_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/register_screen.dart';
import 'screens/stock_detail_screen.dart';
import 'widgets/app_shell.dart';

final router = createRouter();

GoRouter createRouter({AuthModel? auth}) => GoRouter(
  initialLocation: '/login',
  refreshListenable: auth,
  redirect: (context, state) {
    if (auth == null) return null;
    final authPage =
        state.matchedLocation == '/login' ||
        state.matchedLocation == '/register';
    if (!auth.isAuthenticated && !authPage) return '/login';
    if (auth.isAuthenticated && authPage) return '/market';
    return null;
  },
  routes: [
    // Вход и регистрация вне вкладок, поэтому на них нет нижней панели
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),

    // Разделы с вкладками. indexedStack хранит стек и прокрутку каждой вкладки
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          AppShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/market',
              builder: (context, state) => const MarketScreen(),
              routes: [_assetRoute()], // /market/a_aapl
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/portfolio',
              builder: (context, state) => const PortfolioScreen(),
              routes: [
                GoRoute(
                  path: 'history',
                  builder: (_, _) => const OrderHistoryScreen(),
                ),
                _assetRoute(),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/news',
              builder: (context, state) => const NewsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/leaderboard',
              builder: (context, state) => const LeaderboardScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              builder: (context, state) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);

// Карточка акции и форма ордера. Подключаются и к рынку, и к портфелю,
// чтобы открываться внутри своей вкладки. Пути относительные, без «/».
GoRoute _assetRoute() {
  return GoRoute(
    path: ':id',
    builder: (context, state) =>
        StockDetailScreen(assetId: state.pathParameters['id']!),
    routes: [
      GoRoute(
        path: 'order', // .../a_aapl/order?side=sell
        builder: (context, state) {
          final side = state.uri.queryParameters['side'] == 'sell'
              ? OrderSide.sell
              : OrderSide.buy;
          return OrderScreen(assetId: state.pathParameters['id']!, side: side);
        },
      ),
    ],
  );
}
