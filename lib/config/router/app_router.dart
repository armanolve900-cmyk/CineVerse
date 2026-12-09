import 'package:e301_cinemapedia/presentation/providers/auth/auth_provider.dart';
import 'package:e301_cinemapedia/presentation/screens/auth/login_screen.dart';
import 'package:e301_cinemapedia/presentation/screens/screens.dart';
import 'package:e301_cinemapedia/presentation/screens/tv/tv_show_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/home/0',
    redirect: (context, state) {
      if (authState.isLoading) return null;

      final isLoggedIn = authState.value != null;
      final isLoggingIn = state.matchedLocation == '/login';

      if (!isLoggedIn && !isLoggingIn) return '/login';
      if (isLoggedIn && isLoggingIn) return '/home/0';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        name: LoginScreen.name,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/home/:page',
        name: HomeScreen.name,
        builder: (context, state) {
          final pageIndex = int.tryParse(state.pathParameters['page'] ?? '0') ?? 0;
          return HomeScreen(pageIndex: pageIndex);
        },
      ),
      GoRoute(
        path: '/movie/:id',
        name: MovieScreen.name,
        builder: (context, state) {
          final movieId = state.pathParameters['id'] ?? 'no-id';
          return MovieScreen(movieId: movieId);
        },
      ),
      GoRoute(
       path: '/tv/:id',
       name: TvShowScreen.name,
        builder: (context, state) => TvShowScreen(tvId: state.pathParameters['id'] ?? '0'),
      ),
      GoRoute(
        path: '/',
        redirect: (_, __) => '/home/0',
      ),
    ],
  );
});