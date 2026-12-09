import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e301_cinemapedia/domain/entities/movie.dart';
import 'package:e301_cinemapedia/presentation/providers/auth/auth_provider.dart';
import 'package:e301_cinemapedia/presentation/providers/tmdb/tmdb_extra_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef JsonMap = Map<String, dynamic>;
typedef FavoriteKey = ({String id, String mediaType});
typedef CommentsKey = ({String id, String mediaType});

class MovieComment {
  final String id;
  final String userId;
  final String userName;
  final String text;
  final double rating;
  final DateTime? createdAt;

  MovieComment({
    required this.id,
    required this.userId,
    required this.userName,
    required this.text,
    required this.rating,
    this.createdAt,
  });

  factory MovieComment.fromFirestore(DocumentSnapshot<JsonMap> doc) {
    final data = doc.data() ?? {};
    return MovieComment(
      id: doc.id,
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? 'Usuario',
      text: data['text'] ?? '',
      rating: (data['rating'] as num?)?.toDouble() ?? 5.0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// Favorito en tiempo real para Películas (compatibilidad con MovieScreen)
final isFavoriteProvider = StreamProvider.family<bool, int>((ref, movieId) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(false);

  return ref
      .watch(firestoreProvider)
      .collection('users')
      .doc(user.uid)
      .collection('favorites')
      .doc(movieId.toString())
      .snapshots()
      .map((doc) => doc.exists);
});

/// Favorito en tiempo real para Películas o Programas de TV
final isMediaFavoriteProvider = StreamProvider.family<bool, FavoriteKey>((ref, key) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(false);

  final docId = key.mediaType == 'movie' ? key.id : '${key.mediaType}_${key.id}';

  return ref
      .watch(firestoreProvider)
      .collection('users')
      .doc(user.uid)
      .collection('favorites')
      .doc(docId)
      .snapshots()
      .map((doc) => doc.exists);
});

/// Lista en tiempo real de todas las películas y series favoritas del usuario
final userFavoritesProvider = StreamProvider<List<JsonMap>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);

  return ref
      .watch(firestoreProvider)
      .collection('users')
      .doc(user.uid)
      .collection('favorites')
      .orderBy('addedAt', descending: true)
      .snapshots()
      .map((snap) => snap.docs.map((d) => d.data()).toList());
});

/// Comentarios en tiempo real para Películas
final movieCommentsProvider = StreamProvider.family<List<MovieComment>, String>((ref, movieId) {
  return ref
      .watch(firestoreProvider)
      .collection('movies')
      .doc(movieId)
      .collection('comments')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) => snap.docs.map(MovieComment.fromFirestore).toList());
});

/// Comentarios en tiempo real para Películas o Programas de TV
final mediaCommentsProvider = StreamProvider.family<List<MovieComment>, CommentsKey>((ref, key) {
  final rootCollection = key.mediaType == 'tv' ? 'tv_shows' : 'movies';

  return ref
      .watch(firestoreProvider)
      .collection(rootCollection)
      .doc(key.id)
      .collection('comments')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) => snap.docs.map(MovieComment.fromFirestore).toList());
});

class FirestoreActions {
  final Ref _ref;
  FirestoreActions(this._ref);

  Future<void> toggleFavorite(Movie movie) async {
    await toggleMediaFavorite(
      MediaItem(
        id: movie.id,
        title: movie.title,
        overview: movie.overview,
        posterPath: movie.posterPath,
        backdropPath: movie.backdropPath,
        voteAverage: movie.voteAverage,
        mediaType: 'movie',
      ),
    );
  }

  Future<void> toggleMediaFavorite(MediaItem item) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final docId = item.mediaType == 'movie' ? item.id.toString() : '${item.mediaType}_${item.id}';

    final docRef = _ref
        .read(firestoreProvider)
        .collection('users')
        .doc(user.uid)
        .collection('favorites')
        .doc(docId);

    final snapshot = await docRef.get();
    if (snapshot.exists) {
      await docRef.delete();
    } else {
      await docRef.set({
        'id': item.id,
        'title': item.title,
        'posterPath': item.posterPath,
        'voteAverage': item.voteAverage,
        'mediaType': item.mediaType,
        'addedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> addComment({
    required String movieId,
    required String text,
    double rating = 5.0,
    String mediaType = 'movie',
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null || text.trim().isEmpty) return;

    final rootCollection = mediaType == 'tv' ? 'tv_shows' : 'movies';

    await _ref
        .read(firestoreProvider)
        .collection(rootCollection)
        .doc(movieId)
        .collection('comments')
        .add({
      'userId': user.uid,
      'userName': (user.displayName != null && user.displayName!.isNotEmpty)
          ? user.displayName
          : (user.email?.split('@').first ?? 'Cinéfilo'),
      'text': text.trim(),
      'rating': rating,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteComment(String movieId, String commentId, {String mediaType = 'movie'}) async {
    final rootCollection = mediaType == 'tv' ? 'tv_shows' : 'movies';

    await _ref
        .read(firestoreProvider)
        .collection(rootCollection)
        .doc(movieId)
        .collection('comments')
        .doc(commentId)
        .delete();
  }
}

final firestoreActionsProvider = Provider<FirestoreActions>((ref) => FirestoreActions(ref));