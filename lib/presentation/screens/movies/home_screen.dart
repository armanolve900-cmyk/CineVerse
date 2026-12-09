import 'package:e301_cinemapedia/presentation/providers/movies/initial_loading_provider.dart';
import 'package:e301_cinemapedia/presentation/providers/movies/movies_provider.dart';
import 'package:e301_cinemapedia/presentation/providers/movies/movies_slideshow_provider.dart';
import 'package:e301_cinemapedia/presentation/providers/storage/firestore_provider.dart';
import 'package:e301_cinemapedia/presentation/providers/tmdb/tmdb_extra_provider.dart';
import 'package:e301_cinemapedia/presentation/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class HomeScreen extends StatelessWidget {
  static const name = 'home-screen';
  final int pageIndex;

  const HomeScreen({super.key, required this.pageIndex});

  @override
  Widget build(BuildContext context) {
    final views = <Widget>[
      const _HomeView(),       // 0: Películas + Sugerencias
      const _TvShowsView(),    // 1: Programas de TV
      const _CategoriesView(), // 2: Categorías (Películas / TV)
      const _FavoritesView(),  // 3: Favoritos (Películas / TV)
    ];

    final safeIndex = (pageIndex >= 0 && pageIndex < views.length) ? pageIndex : 0;

    return Scaffold(
      body: views[safeIndex],
      bottomNavigationBar: CustomBottomNavigation(currentIndex: safeIndex),
    );
  }
}

class _HomeView extends ConsumerStatefulWidget {
  const _HomeView();

  @override
  _HomeViewState createState() => _HomeViewState();
}

class _HomeViewState extends ConsumerState<_HomeView> {
  @override
  void initState() {
    super.initState();
    ref.read(nowPlayingMoviesProvider.notifier).loadNextPage();
    ref.read(popularMoviesProvider.notifier).loadNextPage();
    ref.read(topRatedMoviesProvider.notifier).loadNextPage();
    ref.read(upcomingMoviesProvider.notifier).loadNextPage();
  }

  @override
  Widget build(BuildContext context) {
    final initialLoading = ref.watch(initialLoadingProvider);
    if (initialLoading) return const FullScreenLoader();

    final nowPlayingMovies = ref.watch(nowPlayingMoviesProvider);
    final popularMovies = ref.watch(popularMoviesProvider);
    final topRatedMovies = ref.watch(topRatedMoviesProvider);
    final upcomingMovies = ref.watch(upcomingMoviesProvider);
    final slideShowMovies = ref.watch(moviesSlideshowProvider);
    final suggestionsAsync = ref.watch(trendingSuggestionsProvider);

    return CustomScrollView(
      slivers: [
        const SliverAppBar(
          floating: true,
          flexibleSpace: FlexibleSpaceBar(title: CustomAppbar()),
          expandedHeight: 130,
        ),
        SliverList(
          delegate: SliverChildBuilderDelegate((context, index) {
            return Column(
              children: [
                MoviesSlideshow(movies: slideShowMovies),

                // Categoría de Sugerencias (Películas y TV Shows recomendados)
                suggestionsAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (items) => _MediaHorizontalCarousel(
                    title: 'Sugerencias para ti',
                    subtitle: 'Películas y Series',
                    items: items,
                  ),
                ),

                MovieHorizontalListview(
                  movies: nowPlayingMovies,
                  title: 'En Cines',
                  subtitle: 'Hoy',
                  loadNextPage: () => ref.read(nowPlayingMoviesProvider.notifier).loadNextPage(),
                ),
                MovieHorizontalListview(
                  movies: upcomingMovies,
                  title: 'Próximamente',
                  subtitle: 'En este mes',
                  loadNextPage: () => ref.read(upcomingMoviesProvider.notifier).loadNextPage(),
                ),
                MovieHorizontalListview(
                  movies: popularMovies,
                  title: 'Populares',
                  loadNextPage: () => ref.read(popularMoviesProvider.notifier).loadNextPage(),
                ),
                MovieHorizontalListview(
                  movies: topRatedMovies,
                  title: 'Mejor Calificadas',
                  subtitle: 'Desde Siempre',
                  loadNextPage: () => ref.read(topRatedMoviesProvider.notifier).loadNextPage(),
                ),
                const SizedBox(height: 20),
              ],
            );
          }, childCount: 1),
        ),
      ],
    );
  }
}

class _TvShowsView extends ConsumerWidget {
  const _TvShowsView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onAirAsync = ref.watch(tvCategoryProvider('on_the_air'));
    final popularAsync = ref.watch(tvCategoryProvider('popular'));
    final topRatedAsync = ref.watch(tvCategoryProvider('top_rated'));

    return CustomScrollView(
      slivers: [
        const SliverAppBar(
          floating: true,
          flexibleSpace: FlexibleSpaceBar(title: CustomAppbar()),
          expandedHeight: 130,
        ),
        SliverList(
          delegate: SliverChildListDelegate([
            onAirAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              ),
              error: (e, _) => Center(child: Text('Error al cargar series: $e')),
              data: (items) => _MediaHorizontalCarousel(
                title: 'Programas de TV al Aire',
                subtitle: 'En emisión',
                items: items,
              ),
            ),
            popularAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
              data: (items) => _MediaHorizontalCarousel(
                title: 'Series Populares',
                items: items,
              ),
            ),
            topRatedAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
              data: (items) => _MediaHorizontalCarousel(
                title: 'Series Mejor Calificadas',
                items: items,
              ),
            ),
            const SizedBox(height: 24),
          ]),
        ),
      ],
    );
  }
}

class _CategoriesView extends ConsumerStatefulWidget {
  const _CategoriesView();

  @override
  ConsumerState<_CategoriesView> createState() => _CategoriesViewState();
}

class _CategoriesViewState extends ConsumerState<_CategoriesView> {
  String _selectedType = 'movie';
  int? _selectedGenreId;

  @override
  Widget build(BuildContext context) {
    final genresAsync = ref.watch(genresListProvider(_selectedType));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Categorías'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'movie', label: Text('Películas')),
                ButtonSegment(value: 'tv', label: Text('Series TV')),
              ],
              selected: {_selectedType},
              onSelectionChanged: (val) {
                setState(() {
                  _selectedType = val.first;
                  _selectedGenreId = null;
                });
              },
            ),
          ),
        ],
      ),
      body: genresAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        error: (e, _) => Center(child: Text('Error cargando categorías: $e')),
        data: (genres) {
          if (genres.isEmpty) return const Center(child: Text('Sin categorías disponibles'));
          final activeGenreId = _selectedGenreId ?? (genres.first['id'] as int);
          final discoverAsync = ref.watch(
            discoverByGenreProvider((mediaType: _selectedType, genreId: activeGenreId)),
          );

          return Column(
            children: [
              SizedBox(
                height: 52,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  scrollDirection: Axis.horizontal,
                  itemCount: genres.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final genre = genres[index];
                    final id = genre['id'] as int;
                    final isSelected = id == activeGenreId;
                    return ChoiceChip(
                      label: Text(genre['name'].toString()),
                      selected: isSelected,
                      onSelected: (_) => setState(() => _selectedGenreId = id),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: discoverAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  error: (e, _) => Center(child: Text('Error: $e')),
                  data: (items) => _MediaGrid(items: items),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FavoritesView extends ConsumerWidget {
  const _FavoritesView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoritesAsync = ref.watch(userFavoritesProvider);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Mis Favoritos')),
      body: favoritesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        error: (err, _) => Center(child: Text('Error al cargar favoritos: $err')),
        data: (favorites) {
          if (favorites.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.favorite_border_rounded, size: 64, color: colors.primary),
                  const SizedBox(height: 12),
                  const Text(
                    'Aún no tienes favoritos guardados',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Toca el corazón en cualquier película o serie para guardarla aquí',
                    style: TextStyle(color: Colors.white60),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          final mappedItems = favorites.map((fav) {
            return MediaItem(
              id: (fav['id'] as num?)?.toInt() ?? 0,
              title: fav['title'] as String? ?? '',
              overview: '',
              posterPath: fav['posterPath'] as String? ?? '',
              backdropPath: '',
              voteAverage: (fav['voteAverage'] as num?)?.toDouble() ?? 0.0,
              mediaType: fav['mediaType'] as String? ?? 'movie',
            );
          }).toList();

          return _MediaGrid(items: mappedItems);
        },
      ),
    );
  }
}

class _MediaHorizontalCarousel extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<MediaItem> items;

  const _MediaHorizontalCarousel({
    required this.title,
    this.subtitle,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleLarge;

    return SizedBox(
      height: 335,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Row(
              children: [
                Text(title, style: titleStyle),
                const Spacer(),
                if (subtitle != null)
                  FilledButton.tonal(
                    style: const ButtonStyle(visualDensity: VisualDensity.compact),
                    onPressed: () {},
                    child: Text(subtitle!),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return GestureDetector(
                  onTap: () => context.push(
                    item.mediaType == 'tv' ? '/tv/${item.id}' : '/movie/${item.id}',
                  ),
                  child: Container(
                    width: 145,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Image.network(
                            item.posterPath,
                            width: 145,
                            height: 215,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                        Row(
                          children: [
                            const Icon(Icons.star_half_rounded, color: Colors.amber, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              item.voteAverage.toStringAsFixed(1),
                              style: const TextStyle(color: Colors.amber, fontSize: 12),
                            ),
                            const Spacer(),
                            Text(
                              item.mediaType == 'tv' ? 'TV' : 'Cine',
                              style: const TextStyle(fontSize: 11, color: Colors.white54),
                            ),
                          ],
                        ),
                      ],
                    ),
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

class _MediaGrid extends StatelessWidget {
  final List<MediaItem> items;

  const _MediaGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.60,
        crossAxisSpacing: 10,
        mainAxisSpacing: 12,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return GestureDetector(
          onTap: () => context.push(
            item.mediaType == 'tv' ? '/tv/${item.id}' : '/movie/${item.id}',
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.network(
                    item.posterPath,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: Colors.white12,
                      child: const Icon(Icons.movie_outlined),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              Row(
                children: [
                  const Icon(Icons.star_half_rounded, color: Colors.amber, size: 14),
                  const SizedBox(width: 3),
                  Text(
                    item.voteAverage.toStringAsFixed(1),
                    style: const TextStyle(fontSize: 11, color: Colors.amber),
                  ),
                  const Spacer(),
                  Text(
                    item.mediaType == 'tv' ? 'TV' : 'Cine',
                    style: const TextStyle(fontSize: 10, color: Colors.white54),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}