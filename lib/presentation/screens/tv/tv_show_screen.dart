import 'package:e301_cinemapedia/presentation/providers/auth/auth_provider.dart';
import 'package:e301_cinemapedia/presentation/providers/storage/firestore_provider.dart';
import 'package:e301_cinemapedia/presentation/providers/tmdb/tmdb_extra_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

class TvShowScreen extends ConsumerWidget {
  static const name = 'tv-show-screen';
  final String tvId;

  const TvShowScreen({super.key, required this.tvId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tvAsync = ref.watch(tvDetailProvider(tvId));

    return tvAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('No se pudo cargar el programa: $err')),
      ),
      data: (show) => Scaffold(
        body: CustomScrollView(
          physics: const ClampingScrollPhysics(),
          slivers: [
            _TvSliverAppBar(show: show),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => _TvDetailBody(show: show),
                childCount: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TvSliverAppBar extends ConsumerWidget {
  final MediaItem show;

  const _TvSliverAppBar({required this.show});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = MediaQuery.of(context).size;
    final isFavAsync = ref.watch(isMediaFavoriteProvider((id: show.id.toString(), mediaType: 'tv')));

    return SliverAppBar(
      expandedHeight: size.height * 0.65,
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      actions: [
        IconButton(
          onPressed: () => ref.read(firestoreActionsProvider).toggleMediaFavorite(show),
          icon: isFavAsync.when(
            data: (isFav) => Icon(
              isFav ? Icons.favorite_rounded : Icons.favorite_border,
              color: isFav ? Colors.redAccent : Colors.white,
              size: 28,
            ),
            loading: () => const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            ),
            error: (_, __) => const Icon(Icons.favorite_border, color: Colors.white),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        title: Text(
          show.title,
          style: const TextStyle(fontSize: 19, color: Colors.white),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        background: Stack(
          children: [
            SizedBox.expand(child: Image.network(show.posterPath, fit: BoxFit.cover)),
            const SizedBox.expand(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.transparent, Colors.black87, Colors.black],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.0, 0.88, 1.0],
                  ),
                ),
              ),
            ),
            const SizedBox.expand(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.black87, Colors.transparent],
                    begin: Alignment.topRight,
                    stops: [0.0, 0.35],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TvDetailBody extends ConsumerWidget {
  final MediaItem show;

  const _TvDetailBody({required this.show});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = MediaQuery.of(context).size;
    final textStyle = Theme.of(context).textTheme;
    final trailerAsync = ref.watch(trailerProvider((id: show.id.toString(), mediaType: 'tv')));
    final actorsAsync = ref.watch(tvActorsProvider(show.id.toString()));
    final similarAsync = ref.watch(similarRecommendationsProvider((id: show.id.toString(), mediaType: 'tv')));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.network(show.posterPath, width: size.width * 0.3),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(show.title, style: textStyle.titleLarge),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, color: Colors.amber, size: 18),
                        const SizedBox(width: 4),
                        Text(show.voteAverage.toStringAsFixed(1)),
                        if (show.subtitle.isNotEmpty) ...[
                          const SizedBox(width: 12),
                          Text('Estreno: ${show.subtitle}', style: const TextStyle(color: Colors.white60)),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      show.overview.isNotEmpty ? show.overview : 'Sin sinopsis disponible en español.',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (show.genres.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Wrap(
              spacing: 8,
              children: show.genres
                  .map((g) => Chip(label: Text(g, style: const TextStyle(color: Colors.black87))))
                  .toList(),
            ),
          ),

        // Botón Tráiler
        trailerAsync.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (trailer) {
            if (trailer == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: FilledButton.icon(
                onPressed: () => launchUrl(Uri.parse(trailer.youtubeUrl), mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.play_circle_fill_rounded),
                label: Text('Ver Tráiler: ${trailer.name}', maxLines: 1, overflow: TextOverflow.ellipsis),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  foregroundColor: Colors.white,
                ),
              ),
            );
          },
        ),

        // Reparto
        actorsAsync.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (actors) {
            if (actors.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 12, 12, 4),
                  child: Text('Reparto', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                SizedBox(
                  height: 245,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: actors.length,
                    itemBuilder: (context, index) {
                      final actor = actors[index];
                      return Container(
                        width: 125,
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.network(actor.posterPath, height: 155, width: 125, fit: BoxFit.cover),
                            ),
                            const SizedBox(height: 4),
                            Text(actor.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                            Text(
                              actor.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),

        // Sugerencias similares
        similarAsync.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (similar) {
            if (similar.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 8, 12, 4),
                  child: Text('Series Sugeridas', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                SizedBox(
                  height: 225,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: similar.length,
                    itemBuilder: (context, index) {
                      final item = similar[index];
                      return GestureDetector(
                        onTap: () => context.push('/tv/${item.id}'),
                        child: Container(
                          width: 125,
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Image.network(item.posterPath, height: 165, width: 125, fit: BoxFit.cover),
                              ),
                              const SizedBox(height: 4),
                              Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),

        const Divider(height: 32, indent: 16, endIndent: 16),

        // Comentarios en Firestore
        _TvCommentsSection(tvId: show.id.toString()),

        const SizedBox(height: 60),
      ],
    );
  }
}

class _TvCommentsSection extends ConsumerStatefulWidget {
  final String tvId;
  const _TvCommentsSection({required this.tvId});

  @override
  ConsumerState<_TvCommentsSection> createState() => _TvCommentsSectionState();
}

class _TvCommentsSectionState extends ConsumerState<_TvCommentsSection> {
  final _controller = TextEditingController();
  double _rating = 5.0;
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      await ref.read(firestoreActionsProvider).addComment(
            movieId: widget.tvId,
            text: text,
            rating: _rating,
            mediaType: 'tv',
          );
      _controller.clear();
      setState(() => _rating = 5.0);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final commentsAsync = ref.watch(mediaCommentsProvider((id: widget.tvId, mediaType: 'tv')));
    final currentUser = ref.watch(authStateProvider).value;
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Reseñas del programa', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text('Calificación: '),
              ...List.generate(5, (i) {
                final val = i + 1.0;
                return IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: Icon(val <= _rating ? Icons.star_rounded : Icons.star_border_rounded, color: Colors.amber),
                  onPressed: () => setState(() => _rating = val),
                );
              }),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: InputDecoration(
                    hintText: 'Escribe tu opinión sobre esta serie...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _sending ? null : _send,
                icon: _sending
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send_rounded),
              ),
            ],
          ),
          const SizedBox(height: 16),
          commentsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
            error: (e, _) => Text('Error: $e'),
            data: (comments) {
              if (comments.isEmpty) {
                return const Text('Aún no hay reseñas. ¡Sé el primero en comentar!', style: TextStyle(color: Colors.white60));
              }
              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: comments.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final c = comments[index];
                  final isOwner = currentUser?.uid == c.userId;
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(c.userName, style: const TextStyle(fontWeight: FontWeight.bold))),
                            const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
                            Text(c.rating.toStringAsFixed(0)),
                            if (isOwner)
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                                padding: const EdgeInsets.only(left: 8),
                                constraints: const BoxConstraints(),
                                onPressed: () => ref
                                    .read(firestoreActionsProvider)
                                    .deleteComment(widget.tvId, c.id, mediaType: 'tv'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(c.text),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}