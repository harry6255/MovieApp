import 'package:flutter/material.dart';
import '../models/movie.dart';
import 'movie_service.dart';
import 'movieDetail.dart';

class FilteredResultsScreen extends StatefulWidget {
  final String category;
  final String? genre;
  final String? country;
  final String? year;
  final String? language;

  const FilteredResultsScreen({
    super.key,
    required this.category,
    this.genre,
    this.country,
    this.year,
    this.language,
  });

  @override
  State<FilteredResultsScreen> createState() => _FilteredResultsScreenState();
}

class _FilteredResultsScreenState extends State<FilteredResultsScreen> {
  bool _isLoading = true;
  List<Movie> _movies = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadFilteredMovies();
  }

  Future<void> _loadFilteredMovies() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final movieService = MovieService();
      final results = await movieService.discoverMovies(
        genre: widget.genre,
        country: widget.country,
        year: widget.year,
        language: widget.language,
      );

      Movie _fromJson(Map<String, dynamic> data) => Movie(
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
      );

      setState(() {
        _movies = results
            .cast<Map<String, dynamic>>()
            .map(_fromJson)
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load movies: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(
          widget.category,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Colors.red,
              ),
            )
          : _errorMessage != null
              ? _buildErrorState()
              : _movies.isEmpty
                  ? _buildEmptyState()
                  : _buildMoviesGrid(),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline,
            size: 48,
            color: Colors.red,
          ),
          const SizedBox(height: 16),
          Text(
            _errorMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadFilteredMovies,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade800,
              foregroundColor: Colors.white,
            ),
            child: const Text('Retry'),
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
          const Icon(
            Icons.movie_filter_outlined,
            size: 48,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          const Text(
            'No movies found with these filters.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 8),
          if (widget.genre != null && widget.genre != 'All')
            Text(
              'Genre: ${widget.genre}',
              style: const TextStyle(color: Colors.grey),
            ),
          if (widget.country != null && widget.country != 'All')
            Text(
              'Country: ${widget.country}',
              style: const TextStyle(color: Colors.grey),
            ),
          if (widget.year != null && widget.year != 'All')
            Text(
              'Year: ${widget.year}',
              style: const TextStyle(color: Colors.grey),
            ),
        ],
      ),
    );
  }

  Widget _buildMoviesGrid() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.65,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: _movies.length,
        itemBuilder: (context, index) => _buildMovieCard(_movies[index]),
      ),
    );
  }

  Widget _buildMovieCard(Movie movie) {
    final imageUrl = MovieService.getImageUrl(movie.posterPath);

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MovieDetailScreen(
            movieId: movie.id,
            heroTag: 'filtered_${movie.id}',
          ),
        ),
      ),
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 4,
              child: imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return Container(
                          color: Colors.grey.shade900,
                          child: const Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.red,
                            ),
                          ),
                        );
                      },
                      errorBuilder: (context, error, stack) => Container(
                        color: Colors.grey.shade900,
                        child: const Icon(
                          Icons.broken_image_rounded,
                          size: 44,
                          color: Colors.white30,
                        ),
                      ),
                    )
                  : Container(
                      color: Colors.grey.shade900,
                      child: const Icon(
                        Icons.movie_rounded,
                        size: 44,
                        color: Colors.white30,
                      ),
                    ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      movie.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                        color: Colors.white,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 13,
                          color: Colors.amber,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          movie.voteAverage.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
