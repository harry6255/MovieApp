import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/movie.dart';
import 'movie_service.dart';
import '../utils/auth_service.dart';

class FavoritesScreen extends StatefulWidget {
  final String? initialSearchQuery;

  const FavoritesScreen({super.key, this.initialSearchQuery});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final List<Movie> _favoriteMovies = [];
  late List<Movie> _searchResults = [];
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _genreController = TextEditingController();
  final TextEditingController _ratingController = TextEditingController();
  String _searchQuery = '';
  bool _isSearching = false;
  bool _showApiResults = false;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    if (widget.initialSearchQuery != null && widget.initialSearchQuery!.isNotEmpty) {
      _searchController.text = widget.initialSearchQuery!;
      _searchQuery = widget.initialSearchQuery!;
      _performSearch(widget.initialSearchQuery!);
      _showApiResults = true;
    }
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
  }

  Future<void> _loadFavorites() async {
    try {
      final userId = await AuthService.getUserId();
      if (userId == null) {
        print('User not logged in');
        return;
      }

      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .get();

      setState(() {
        _favoriteMovies.clear();
        _favoriteMovies.addAll(
          snapshot.docs.map((doc) => Movie.fromJson(doc.data() as Map<String, dynamic>)).toList(),
        );
      });
    } catch (e) {
      print('Error loading favorites: $e');
    }
  }

  Future<void> _addMovieToFirestore(Movie movie) async {
    try {
      final userId = await AuthService.getUserId();
      if (userId == null) {
        throw Exception('User not logged in');
      }

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .doc(movie.id.toString())
          .set(movie.toJson());
    } catch (e) {
      throw Exception('Failed to add movie: $e');
    }
  }

  Future<void> _removeMovieFromFirestore(int movieId) async {
    try {
      final userId = await AuthService.getUserId();
      if (userId == null) {
        throw Exception('User not logged in');
      }

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .doc(movieId.toString())
          .delete();
    } catch (e) {
      throw Exception('Failed to remove movie: $e');
    }
  }


  @override
  void dispose() {
    _searchController.dispose();
    _titleController.dispose();
    _genreController.dispose();
    _ratingController.dispose();
    super.dispose();
  }

  List<Movie> get _filteredMovies {
    if (_showApiResults && _searchQuery.isNotEmpty) {
      return _searchResults;
    }

    var movies = _favoriteMovies.where((movie) {
      return movie.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          movie.genres.any((genre) => genre.toLowerCase().contains(_searchQuery.toLowerCase()));
    }).toList();

    // Sort movies alphabetically by title
    movies.sort((a, b) => a.title.compareTo(b.title));

    return movies;
  }

  Future<void> _performSearch(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searchResults.clear();
        _showApiResults = false;
      });
      return;
    }

    setState(() => _isSearching = true);

    try {
      final movieService = MovieService();
      final results = await movieService.searchMovies(query);

      setState(() {
        _searchResults = results.map((data) => Movie(
          id: data['id'],
          title: data['title'] ?? 'Unknown',
          overview: data['overview'] ?? '',
          posterPath: data['poster_path'] ?? '',
          backdropPath: data['backdrop_path'] ?? '',
          voteAverage: (data['vote_average'] ?? 0.0).toDouble(),
          voteCount: data['vote_count'] ?? 0,
          releaseDate: data['release_date'] ?? '',
          genres: [],
          runtime: 0,
          cast: [],
          crew: [],
          image: '',
        )).toList();
        _showApiResults = true;
        _isSearching = false;
      });
    } catch (e) {
      setState(() => _isSearching = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Search failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text(
          'My Favorites',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.red,
        elevation: 0,
        actions: [
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          const SizedBox(height: 16),
          _buildStats(),
          const SizedBox(height: 16),
          Expanded(
            child: _isSearching
                ? const Center(child: CircularProgressIndicator(color: Colors.red))
                : _filteredMovies.isEmpty
                ? _buildEmptyState()
                : _buildMovieList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        controller: _searchController,
        onSubmitted: (value) {
          if (value.isNotEmpty) {
            _performSearch(value);
          }
        },
        decoration: InputDecoration(
          hintText: 'Search movies...',
          hintStyle: TextStyle(color: Colors.grey.shade400),
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          suffixIcon: _showApiResults
              ? IconButton(
            icon: const Icon(Icons.close, color: Colors.grey),
            onPressed: () {
              setState(() {
                _searchController.clear();
                _searchQuery = '';
                _showApiResults = false;
                _searchResults.clear();
              });
            },
          )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade600),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red),
          ),
          filled: true,
          fillColor: Colors.grey.shade800,
        ),
        style: const TextStyle(color: Colors.white),
      ),
    );
  }

  Widget _buildStats() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          if (_showApiResults) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.blue.shade800,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Search Results',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ] else ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.red.shade800,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_favoriteMovies.length} Favorites',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.grey.shade800,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${_filteredMovies.length} Found',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _showApiResults ? Icons.search_off : Icons.favorite_border,
            size: 80,
            color: Colors.grey.shade600,
          ),
          const SizedBox(height: 16),
          Text(
            _showApiResults ? 'No results found' : 'No favorites yet',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _showApiResults
                ? 'Try a different search term'
                : 'Start adding movies to your favorites to see them here',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade500,
            ),
            textAlign: TextAlign.center,
          ),
          if (!_showApiResults) ...[
            const SizedBox(height: 24),
          ],
        ],
      ),
    );
  }

  Widget _buildMovieList() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ListView.builder(
        itemCount: _filteredMovies.length,
        itemBuilder: (context, index) {
          return _buildMovieListItem(_filteredMovies[index]);
        },
      ),
    );
  }

  Widget _buildMovieListItem(Movie movie) {
    final imageUrl = MovieService.getImageUrl(movie.posterPath);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          width: 60,
          height: 90,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: Colors.grey.shade900,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: imageUrl.isNotEmpty
                ? Image.network(
              imageUrl,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (context, error, stack) => Container(
                color: Colors.grey.shade900,
                child: const Icon(
                  Icons.movie,
                  size: 30,
                  color: Colors.white30,
                ),
              ),
            )
                : const Icon(
              Icons.movie,
              size: 30,
              color: Colors.white30,
            ),
          ),
        ),
        title: Text(
          movie.title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              'Genre: ${movie.genres.join(', ')}',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade400,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(
                  Icons.star,
                  size: 14,
                  color: Colors.amber,
                ),
                const SizedBox(width: 2),
                Text(
                  movie.voteAverage.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Release: ${movie.releaseDate}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade400,
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: _showApiResults
            ? IconButton(
          icon: const Icon(Icons.add_circle_outline, color: Colors.green),
          onPressed: () {
            _addToFavorites(movie);
          },
        )
            : IconButton(
          icon: const Icon(Icons.favorite, color: Colors.red),
          onPressed: () {
            _removeFromFavorites(movie);
          },
        ),
      ),
    );
  }

  Future<void> _removeFromFavorites(Movie movie) async {
    try {
      await _removeMovieFromFirestore(movie.id);
      setState(() {
        _favoriteMovies.remove(movie);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Removed "${movie.title}" from favorites'),
          backgroundColor: Colors.red.shade800,
          action: SnackBarAction(
            label: 'Undo',
            textColor: Colors.white,
            onPressed: () async {
              await _addMovieToFirestore(movie);
              setState(() {
                _favoriteMovies.add(movie);
              });
            },
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to remove: $e'),
          backgroundColor: Colors.red.shade800,
        ),
      );
    }
  }

  Future<void> _addToFavorites(Movie movie) async {
    try {
      if (_favoriteMovies.any((m) => m.id == movie.id)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"${movie.title}" is already in favorites'),
            backgroundColor: Colors.orange.shade800,
          ),
        );
        return;
      }

      await _addMovieToFirestore(movie);
      setState(() {
        _favoriteMovies.add(movie);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added "${movie.title}" to favorites'),
          backgroundColor: Colors.green.shade800,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add: $e'),
          backgroundColor: Colors.red.shade800,
        ),
      );
    }
  }


  Future<void> _addMovie() async {
    if (_titleController.text.trim().isEmpty ||
        _genreController.text.trim().isEmpty ||
        _ratingController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final rating = double.tryParse(_ratingController.text);
    if (rating == null || rating < 1 || rating > 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid rating between 1 and 10'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final movie = Movie(
      id: DateTime.now().millisecondsSinceEpoch, // Unique ID
      title: _titleController.text.trim(),
      image: 'https://via.placeholder.com/150', // Added placeholder URL
      overview: 'User added favorite movie',
      posterPath: '',
      backdropPath: '',
      voteAverage: rating,
      voteCount: 1,
      releaseDate: DateTime.now().toString().substring(0, 10),
      genres: [_genreController.text.trim()],
      runtime: 120, // Default runtime
      cast: [],
      crew: [],
    );

    try {
      await _addMovieToFirestore(movie);
      setState(() {
        _favoriteMovies.add(movie);
      });

      Navigator.of(context).pop();
      _clearControllers();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added "${_titleController.text}" to favorites'),
          backgroundColor: Colors.green,
        ),
      );

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _clearControllers() {
    _titleController.clear();
    _genreController.clear();
    _ratingController.clear();
  }
}