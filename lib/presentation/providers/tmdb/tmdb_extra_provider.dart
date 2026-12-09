import 'package:dio/dio.dart';
import 'package:e301_cinemapedia/config/constants/environment.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef JsonMap = Map<String, dynamic>;
typedef MediaParams = ({String id, String mediaType});
typedef GenreParams = ({String mediaType, int genreId});

final _tmdbDioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      baseUrl: 'https://api.themoviedb.org/3',
      queryParameters: {
        'api_key': Environment.theMovieDbKey,
        'language': 'es-MX',
      },
    ),
  );
});

String _formatPoster(String? path) =>
    (path != null && path.isNotEmpty)
        ? 'https://image.tmdb.org/t/p/w500$path'
        : 'https://via.placeholder.com/500x750?text=Sin+Imagen';

class MediaItem {
  final int id;
  final String title;
  final String overview;
  final String posterPath;
  final String backdropPath;
  final double voteAverage;
  final String mediaType; // 'movie' | 'tv' | 'person'
  final List<String> genres;
  final String subtitle;

  MediaItem({
    required this.id,
    required this.title,
    required this.overview,
    required this.posterPath,
    required this.backdropPath,
    required this.voteAverage,
    required this.mediaType,
    this.genres = const [],
    this.subtitle = '',
  });

  factory MediaItem.fromJson(JsonMap json, {String? forcedType}) {
    final type = forcedType ?? (json['media_type'] as String? ?? (json['title'] != null ? 'movie' : 'tv'));
    final isPerson = type == 'person';

    final genreList = (json['genres'] as List<dynamic>?)
            ?.map((g) => g['name'].toString())
            .toList() ??
        [];

    return MediaItem(
      id: json['id'] ?? 0,
      title: (json['title'] ?? json['name'] ?? 'Sin título').toString(),
      overview: (json['overview'] ?? '').toString(),
      posterPath: _formatPoster(isPerson ? json['profile_path'] : json['poster_path']),
      backdropPath: _formatPoster(json['backdrop_path'] ?? json['poster_path']),
      voteAverage: (json['vote_average'] as num?)?.toDouble() ?? 0.0,
      mediaType: type,
      genres: genreList,
      subtitle: isPerson
          ? (json['known_for_department'] ?? 'Actor / Actriz').toString()
          : (json['release_date'] ?? json['first_air_date'] ?? '').toString(),
    );
  }
}

class TrailerInfo {
  final String key;
  final String name;
  final String site;

  TrailerInfo({required this.key, required this.name, required this.site});

  String get youtubeUrl => 'https://www.youtube.com/watch?v=$key';
}

/// 1. TRÁILER (Película o TV Show)
final trailerProvider = FutureProvider.family<TrailerInfo?, MediaParams>((ref, params) async {
  final dio = ref.watch(_tmdbDioProvider);

  for (final lang in ['es-MX', 'en-US']) {
    final res = await dio.get(
      '/${params.mediaType}/${params.id}/videos',
      queryParameters: {'language': lang},
    );
    final results = (res.data['results'] as List<dynamic>? ?? []);
    final youtubeVideos = results.where((v) => v['site'] == 'YouTube').toList();

    if (youtubeVideos.isNotEmpty) {
      final trailer = youtubeVideos.firstWhere(
        (v) => v['type'] == 'Trailer',
        orElse: () => youtubeVideos.first,
      );
      return TrailerInfo(
        key: trailer['key'],
        name: trailer['name'] ?? 'Tráiler Oficial',
        site: 'YouTube',
      );
    }
  }
  return null;
});

/// 2. PROGRAMAS DE TV (TV Shows)
final tvCategoryProvider = FutureProvider.family<List<MediaItem>, String>((ref, endpoint) async {
  final dio = ref.watch(_tmdbDioProvider);
  final res = await dio.get('/tv/$endpoint');
  final results = res.data['results'] as List<dynamic>? ?? [];
  return results.map((e) => MediaItem.fromJson(e, forcedType: 'tv')).toList();
});

final tvDetailProvider = FutureProvider.family<MediaItem, String>((ref, tvId) async {
  final dio = ref.watch(_tmdbDioProvider);
  final res = await dio.get('/tv/$tvId');
  return MediaItem.fromJson(res.data, forcedType: 'tv');
});

final tvActorsProvider = FutureProvider.family<List<MediaItem>, String>((ref, tvId) async {
  final dio = ref.watch(_tmdbDioProvider);
  final res = await dio.get('/tv/$tvId/credits');
  final cast = res.data['cast'] as List<dynamic>? ?? [];
  return cast.map((c) {
    return MediaItem(
      id: c['id'] ?? 0,
      title: c['name'] ?? '',
      overview: '',
      posterPath: _formatPoster(c['profile_path']),
      backdropPath: '',
      voteAverage: 0,
      mediaType: 'person',
      subtitle: c['character'] ?? '',
    );
  }).toList();
});

/// 3. SUGERENCIAS / RECOMENDACIONES
final trendingSuggestionsProvider = FutureProvider<List<MediaItem>>((ref) async {
  final dio = ref.watch(_tmdbDioProvider);
  final res = await dio.get('/trending/all/day');
  final results = res.data['results'] as List<dynamic>? ?? [];
  return results
      .where((e) => e['media_type'] == 'movie' || e['media_type'] == 'tv')
      .map((e) => MediaItem.fromJson(e))
      .toList();
});

final similarRecommendationsProvider = FutureProvider.family<List<MediaItem>, MediaParams>((ref, params) async {
  final dio = ref.watch(_tmdbDioProvider);
  final res = await dio.get('/${params.mediaType}/${params.id}/recommendations');
  final results = res.data['results'] as List<dynamic>? ?? [];
  return results
      .map((e) => MediaItem.fromJson(e, forcedType: params.mediaType))
      .toList();
});

/// 4. BÚSQUEDA MULTI-CRITERIO (Películas, Actores, Programas TV)
final multiSearchProvider = FutureProvider.family<List<MediaItem>, String>((ref, query) async {
  if (query.trim().isEmpty) return [];
  final dio = ref.watch(_tmdbDioProvider);
  final res = await dio.get('/search/multi', queryParameters: {'query': query.trim()});
  final results = res.data['results'] as List<dynamic>? ?? [];
  return results.map((e) => MediaItem.fromJson(e)).toList();
});

/// 5. CATEGORÍAS / GÉNEROS Y DESCUBRIMIENTO
final genresListProvider = FutureProvider.family<List<JsonMap>, String>((ref, mediaType) async {
  final dio = ref.watch(_tmdbDioProvider);
  final res = await dio.get('/genre/$mediaType/list');
  return List<JsonMap>.from(res.data['genres'] ?? []);
});

final discoverByGenreProvider = FutureProvider.family<List<MediaItem>, GenreParams>((ref, params) async {
  final dio = ref.watch(_tmdbDioProvider);
  final res = await dio.get(
    '/discover/${params.mediaType}',
    queryParameters: {'with_genres': params.genreId, 'sort_by': 'popularity.desc'},
  );
  final results = res.data['results'] as List<dynamic>? ?? [];
  return results
      .map((e) => MediaItem.fromJson(e, forcedType: params.mediaType))
      .toList();
});