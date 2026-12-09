import 'package:e301_cinemapedia/presentation/providers/tmdb/tmdb_extra_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SearchMultiDelegate extends SearchDelegate<MediaItem?> {
  final WidgetRef ref;

  SearchMultiDelegate(this.ref)
      : super(searchFieldLabel: 'Buscar películas, series o actores...');

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          onPressed: () => query = '',
          icon: const Icon(Icons.clear),
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      onPressed: () => close(context, null),
      icon: const Icon(Icons.arrow_back_ios_new_rounded),
    );
  }

  @override
  Widget buildResults(BuildContext context) => _buildSearchList(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildSearchList(context);

  Widget _buildSearchList(BuildContext context) {
    if (query.trim().isEmpty) {
      return const Center(
        child: Text(
          'Escribe el nombre de una película, serie de TV o actor',
          style: TextStyle(color: Colors.white60),
        ),
      );
    }

    return Consumer(
      builder: (context, ref, _) {
        final searchAsync = ref.watch(multiSearchProvider(query));

        return searchAsync.when(
          loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          error: (err, _) => Center(child: Text('Error en búsqueda: $err')),
          data: (items) {
            if (items.isEmpty) {
              return const Center(child: Text('No se encontraron resultados'));
            }

            return ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final typeLabel = switch (item.mediaType) {
                  'movie' => 'Película',
                  'tv' => 'Programa de TV',
                  'person' => 'Actor / Actriz',
                  _ => item.mediaType,
                };

                return ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      item.posterPath,
                      width: 48,
                      height: 70,
                      fit: BoxFit.cover,
                    ),
                  ),
                  title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                    item.subtitle.isNotEmpty ? '$typeLabel • ${item.subtitle}' : typeLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: item.mediaType != 'person'
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
                            Text(item.voteAverage.toStringAsFixed(1)),
                          ],
                        )
                      : const Icon(Icons.person_outline),
                  onTap: () {
                    if (item.mediaType == 'movie') {
                      close(context, item);
                      context.push('/movie/${item.id}');
                    } else if (item.mediaType == 'tv') {
                      close(context, item);
                      context.push('/tv/${item.id}');
                    }
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}