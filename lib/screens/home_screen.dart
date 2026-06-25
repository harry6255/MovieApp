import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'dart:async';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/movie.dart';
import '../constants/app_constants.dart';
import '../utils/auth_service.dart';
import 'favorites_screen.dart';
import 'movieDetail.dart';
import 'profile_screen.dart';
import 'filters.dart';
import 'login_screen.dart';
import 'movie_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  final _db = FirebaseFirestore.instance;
  int _currentIndex  = 0;
  int _carouselIndex = 0;
  bool _isLoading    = true;
  String _searchQuery = '';
  late PageController _pageController;
  Timer? _autoScrollTimer;

  List<Movie> _popularMovies  = [];
  List<Movie> _upcomingMovies = [];
  List<Movie> _adminMovies = [];
  List<Map<String, dynamic>> _featuredContent = [];

  final List<String> categories = [
    'Hollywood', 'Bollywood', 'Punjabi', 'Pakistani',
    'Indian Drama', 'Turkish Drama', 'Anime', 'K-Drama', 'Western Drama',
  ];

  final List<List<Color>> _categoryGradients = [
    [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
    [Color(0xFF7C2D12), Color(0xFFEF4444)],
    [Color(0xFF4C1D95), Color(0xFF8B5CF6)],
    [Color(0xFF064E3B), Color(0xFF10B981)],
    [Color(0xFF78350F), Color(0xFFF59E0B)],
    [Color(0xFF1E1B4B), Color(0xFF6366F1)],
    [Color(0xFF831843), Color(0xFFEC4899)],
    [Color(0xFF134E4A), Color(0xFF14B8A6)],
    [Color(0xFF1C1917), Color(0xFF78716C)],
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.92);
    _loadMovies();
    _startAutoScroll();
  }

  void _startAutoScroll() {
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (_pageController.hasClients && _featuredContent.isNotEmpty) {
        final nextPage = (_carouselIndex + 1) % _featuredContent.length;
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  void _loadMovies() async {
    setState(() => _isLoading = true);
    try {
      final movieService = MovieService();
      final results = await Future.wait([
        movieService.fetchPopularMovies(),
        movieService.fetchTopRatedMovies(),
        movieService.fetchPopularMovies(),
        _fetchAdminMovies(),
      ]);

      Movie _fromJson(Map<String, dynamic> data) => Movie(
        id: data['id'],
        title: data['title'] ?? 'Unknown',
        overview: data['overview'] ?? '',
        posterPath: data['poster_path'] ?? '',
        backdropPath: data['backdrop_path'] ?? '',
        voteAverage: (data['vote_average'] ?? 0.0).toDouble(),
        voteCount: data['vote_count'] ?? 0,
        releaseDate: data['release_date'] ?? '',
        genres: [], runtime: 0, cast: [], crew: [], image: '',
      );

      final popularMovies  = results[0].cast<Map<String, dynamic>>().map(_fromJson).toList();
      final topRatedMovies = results[1].cast<Map<String, dynamic>>().map(_fromJson).toList();
      final trendingMovies = results[2].cast<Map<String, dynamic>>().map(_fromJson).toList();

      List<Map<String, dynamic>> featured = [];
      if (trendingMovies.isNotEmpty) {
        final shuffled = List<Movie>.from(trendingMovies)..shuffle(Random());
        final colors = ['0xFF1E3A8A', '0xFF7C2D12', '0xFF14532D', '0xFF6B21A8', '0xFF047857'];
        featured = shuffled.take(5).toList().asMap().entries.map((e) => {
          'title': e.value.title,
          'description': e.value.overview.isNotEmpty ? e.value.overview : 'Now Trending',
          'imageUrl': e.value.backdropPath,
          'backgroundColor': colors[e.key % colors.length],
          'movieId': e.value.id,
        }).toList();
      }

      setState(() {
        _popularMovies  = popularMovies;
        _upcomingMovies = topRatedMovies.take(5).toList();
        _adminMovies    = results[3] as List<Movie>;
        _featuredContent = featured;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading movies: $e');
      setState(() {
        _popularMovies  = [];
        _upcomingMovies = [];
        _featuredContent = [{
          'title': 'Could not load movies',
          'description': 'Check your connection and try again.',
          'imageUrl': '',
          'backgroundColor': '0xFF7F1D1D',
          'movieId': null,
        }];
        _isLoading = false;
      });
    }
  }

  Future<List<Movie>> _fetchAdminMovies() async {
    try {
      final snapshot = await _db.collection('movies').get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        final imageUrl = data['imageUrl'] ?? '';

        return Movie(
          id: doc.id.hashCode,
          title: data['title'] ?? 'Unknown',
          overview: data['description'] ?? '',
          posterPath: imageUrl,
          backdropPath: imageUrl,
          voteAverage: (data['rating'] as num?)?.toDouble() ?? 0.0,
          voteCount: 0,
          releaseDate: '',
          genres: [],
          runtime: 0,
          cast: [],
          crew: [],
          image: imageUrl,
          isAdminMovie: true,
          adminMovieId: doc.id,
        );
      }).toList();
    } catch (e) {
      debugPrint('Error fetching admin movies: $e');
      return [];
    }
  }

  Future<void> _performSignout() async {
    try {
      await AuthService.logout();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const LoginScreen()),
              (route) => false,
        );
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  // ── Search overlay ────────────────────────────────────────────────────────
  void _openSearch() {
    showSearch(context: context, delegate: _MovieSearchDelegate());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _getCurrentScreen(),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _getCurrentScreen() {
    switch (_currentIndex) {
      case 0:  return _buildHomeContent();
      case 1:  return FavoritesScreen(initialSearchQuery: _searchQuery);
      case 2:  return const ProfileScreen();
      default: return _buildHomeContent();
    }
  }

  Widget _buildHomeContent() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          floating: true,
          backgroundColor: isDarkMode ? Colors.transparent : Colors.white,
          elevation: 0,
          expandedHeight: 300,
          flexibleSpace: FlexibleSpaceBar(
            background: _buildFeaturedCarousel(),
          ),
        ),
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionHeader('Categories'),
              _buildCategoriesList(),
              if (!_isLoading && _adminMovies.isNotEmpty) ...[
                _buildSectionHeader('🎬 Featured Movies'),
                _buildMoviesGrid(_adminMovies),
              ],
              _buildSectionHeader('Popular Movies & TV Shows'),
              _isLoading
                  ? _buildLoadingGrid()
                  : _popularMovies.isEmpty
                  ? _buildEmptyState()
                  : _buildMoviesGrid(_popularMovies),
              if (!_isLoading && _upcomingMovies.isNotEmpty) ...[
                _buildSectionHeader('Top Rated'),
                _buildMoviesGrid(_upcomingMovies),
              ],
              SizedBox(height: MediaQuery.of(context).padding.bottom + 100),
            ],
          ),
        ),
      ],
    );
  }

  // ── Carousel with floating search icon ───────────────────────────────────
  Widget _buildFeaturedCarousel() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      children: [
        // Carousel pages
        SizedBox(
          height: 300,
          child: PageView.builder(
            controller: _pageController,
            itemCount: _featuredContent.isEmpty ? 1 : _featuredContent.length,
            onPageChanged: (i) => setState(() => _carouselIndex = i),
            itemBuilder: (context, index) {
              if (_featuredContent.isEmpty) {
                return Container(color: isDarkMode ? Colors.grey.shade900 : Colors.grey.shade200);
              }
              final content  = _featuredContent[index];
              String getFeaturedImageUrl(String? path) {
                if (path == null || path.isEmpty) return '';
                if (path.startsWith('http')) return path;
                return MovieService.getImageUrl(path, size: 'w780');
              }

              final imageUrl = getFeaturedImageUrl(content['imageUrl'] as String?);

              return GestureDetector(
                onTap: () {
                  final movieId = content['movieId'] as int?;
                  if (movieId != null) {
                    Navigator.push(context, MaterialPageRoute(
                      builder: (_) => MovieDetailScreen(
                        movieId: movieId,
                        heroTag: 'carousel_$movieId',
                      ),
                    ));
                  }
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Background image
                      imageUrl.isNotEmpty
                          ? Image.network(imageUrl, fit: BoxFit.cover,
                          loadingBuilder: (_, child, progress) => progress == null
                              ? child
                              : Container(
                            color: isDarkMode ? Colors.grey.shade900 : Colors.grey.shade200,
                            child: const Center(
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.red),
                            ),
                          ),
                          errorBuilder: (_, __, ___) => Container(
                            color: Color(int.parse(content['backgroundColor'] as String)),
                            child: const Icon(Icons.broken_image_rounded,
                                size: 48, color: Colors.white30),
                          ))
                          : Container(
                          color: Color(int.parse(content['backgroundColor'] as String))),
                      // Gradient overlay
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
                          ),
                        ),
                      ),
                      // Title + dots
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(content['title'] as String,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    shadows: [Shadow(color: Colors.black,
                                        blurRadius: 4, offset: Offset(0, 2))])),
                            const SizedBox(height: 8),
                            Text(content['description'] as String,
                                style: const TextStyle(color: Colors.white70, fontSize: 12,
                                    shadows: [Shadow(color: Colors.black,
                                        blurRadius: 4, offset: Offset(0, 2))]),
                                maxLines: 2, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 16),
                            Row(
                              children: List.generate(_featuredContent.length, (i) =>
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 300),
                                    margin: const EdgeInsets.symmetric(horizontal: 3),
                                    width: i == _carouselIndex ? 16 : 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: i == _carouselIndex ? Colors.red : Colors.white38,
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  )),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // ── Floating search icon (top-right) ─────────────────────────────
        Positioned(
          top: 12,
          right: 20,
          child: SafeArea(
            child: GestureDetector(
              onTap: _openSearch,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.55),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.search, color: Colors.white, size: 22),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoriesList() {
    return SizedBox(
      height: 80,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse},
        ),
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppConstants.defaultPadding),
          itemCount: categories.length,
          itemBuilder: (context, index) {
            final gradientColors = _categoryGradients[index % _categoryGradients.length];
            return Padding(
              padding: const EdgeInsets.only(right: 10),
              child: InkWell(
                onTap: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => FiltersScreen(category: categories[index]))),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 100, height: 60,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: LinearGradient(colors: gradientColors,
                        begin: Alignment.topLeft, end: Alignment.bottomRight),
                    boxShadow: [BoxShadow(color: gradientColors.last.withOpacity(0.3),
                        blurRadius: 6, offset: const Offset(0, 3))],
                  ),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: Text(categories[index],
                          textAlign: TextAlign.center, maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
                              color: Colors.white,
                              shadows: [Shadow(color: Colors.black38,
                                  blurRadius: 4, offset: Offset(0, 1))])),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppConstants.defaultPadding, 16,
          AppConstants.defaultPadding, 4),
      child: Text(title,
          style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDarkMode ? Colors.red : Colors.red.shade700)),
    );
  }

  Widget _buildMoviesGrid(List<Movie> movies) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.defaultPadding),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, childAspectRatio: 0.65,
            crossAxisSpacing: 10, mainAxisSpacing: 10),
        itemCount: movies.length,
        itemBuilder: (context, index) => _buildMovieCard(movies[index]),
      ),
    );
  }

  Widget _buildLoadingGrid() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.defaultPadding),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, childAspectRatio: 0.65,
            crossAxisSpacing: 10, mainAxisSpacing: 10),
        itemCount: 6,
        itemBuilder: (_, __) => Container(
            decoration: BoxDecoration(
                color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(16))),
      ),
    );
  }

  Widget _buildEmptyState() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(children: [
          Icon(Icons.movie_filter_outlined, size: 48,
              color: isDarkMode ? Colors.grey : Colors.grey.shade600),
          const SizedBox(height: 12),
          Text('No movies found.\nCheck your connection.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: isDarkMode ? Colors.grey : Colors.grey.shade600)),
        ]),
      ),
    );
  }

  Widget _buildMovieCard(Movie movie) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    String getImageUrl(Movie movie) {
      final path = movie.posterPath;
      if (path.isEmpty) return '';

      if (path.startsWith('http')) {
        return path;
      }
      return MovieService.getImageUrl(path);
    }
    final imageUrl = getImageUrl(movie);
    return GestureDetector(
      onTap: () {
        if (movie.isAdminMovie) {
          Navigator.push(context, MaterialPageRoute(
            builder: (_) => _AdminMovieDetailScreen(
              movieId: movie.adminMovieId!,
              movie: movie,
            ),
          ));
        } else {
          Navigator.push(context, MaterialPageRoute(
            builder: (_) => MovieDetailScreen(
              movieId: movie.id,
              heroTag: 'movie_${movie.id}',
            ),
          ));
        }
      },
      child: Card(
        color: isDarkMode ? Colors.grey.shade900 : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 4,
              child: imageUrl.isNotEmpty
                  ? Image.network(imageUrl, fit: BoxFit.cover, width: double.infinity,
                  loadingBuilder: (_, child, progress) => progress == null
                      ? child
                      : Container(color: isDarkMode ? Colors.grey.shade900 : Colors.grey.shade200,
                      child: const Center(child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.red))),
                  errorBuilder: (_, __, ___) => Container(
                      color: isDarkMode ? Colors.grey.shade900 : Colors.grey.shade200,
                      child: const Icon(Icons.broken_image_rounded,
                          size: 44, color: Colors.white30)))
                  : Container(color: isDarkMode ? Colors.grey.shade900 : Colors.grey.shade200,
                  child: const Icon(Icons.movie_rounded, size: 44, color: Colors.white30)),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(movie.title,
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                            color: isDarkMode ? Colors.white : Colors.black),
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 5),
                    Row(children: [
                      const Icon(Icons.star_rounded, size: 13, color: Colors.amber),
                      const SizedBox(width: 3),
                      Text(movie.voteAverage.toStringAsFixed(1),
                          style: TextStyle(
                              fontSize: 11,
                              color: isDarkMode ? Colors.white70 : Colors.grey.shade600)),
                    ]),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return BottomNavigationBar(
      currentIndex: _currentIndex,
      onTap: (index) => setState(() => _currentIndex = index),
      type: BottomNavigationBarType.fixed,
      selectedItemColor: Colors.red.shade700,
      unselectedItemColor: Colors.grey,
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home),     label: 'Home'),
        BottomNavigationBarItem(icon: Icon(Icons.favorite), label: 'Favorites'),
        BottomNavigationBarItem(icon: Icon(Icons.person),   label: 'Me'),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SEARCH DELEGATE  — searches TMDB, shows results, opens detail + rating sheet
// ─────────────────────────────────────────────────────────────────────────────
class _MovieSearchDelegate extends SearchDelegate<String> {
  final MovieService _service = MovieService();

  @override
  String get searchFieldLabel => 'Search movies...';

  @override
  ThemeData appBarTheme(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Theme.of(context).copyWith(
      appBarTheme: AppBarTheme(
          backgroundColor: isDarkMode ? const Color(0xFF1A1A1A) : Colors.white),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: TextStyle(
            color: isDarkMode ? Colors.grey : Colors.grey.shade600),
        border: InputBorder.none,
      ),
      textTheme: TextTheme(
        titleLarge: TextStyle(
            color: isDarkMode ? Colors.white : Colors.black,
            fontSize: 16),
      ),
    );
  }

  @override
  List<Widget> buildActions(BuildContext context) => [
    if (query.isNotEmpty)
      IconButton(icon: Icon(Icons.clear,
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.grey : Colors.grey.shade600),
          onPressed: () => query = ''),
  ];

  @override
  Widget buildLeading(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return IconButton(
        icon: Icon(Icons.arrow_back,
            color: isDarkMode ? Colors.white : Colors.black),
        onPressed: () => close(context, ''));
  }

  @override
  Widget buildResults(BuildContext context) => _buildSearchResults(context);

  @override
  Widget buildSuggestions(BuildContext context) {
    if (query.trim().isEmpty) {
      return Center(
          child: Text('Type a movie name to search',
              style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.grey : Colors.grey.shade600)));
    }
    return _buildSearchResults(context);
  }

  Widget _buildSearchResults(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    if (query.trim().isEmpty) {
      return Center(
          child: Text('Type a movie name to search',
              style: TextStyle(
                  color: isDarkMode ? Colors.grey : Colors.grey.shade600)));
    }

    return FutureBuilder<List>(
      future: _service.searchMovies(query.trim()),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.red));
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
              child: Text('No results found',
                  style: TextStyle(
                      color: isDarkMode ? Colors.grey : Colors.grey.shade600)));
        }

        final movies = snapshot.data!;
        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: movies.length,
          itemBuilder: (context, index) {
            final m       = movies[index] as Map<String, dynamic>;
            final title   = m['title'] ?? 'Unknown';
            final year    = (m['release_date'] ?? '').toString();
            final rating  = (m['vote_average'] as num?)?.toStringAsFixed(1) ?? 'N/A';
            String? getSearchPosterUrl(Map<String, dynamic> m) {
              if (m.containsKey('imageUrl') && m['imageUrl'] != null && m['imageUrl'].toString().isNotEmpty) {
                final url = m['imageUrl'].toString();
                if (url.startsWith('http')) return url;
              }
              if (m.containsKey('poster_path') && m['poster_path'] != null) {
                return 'https://image.tmdb.org/t/p/w92${m['poster_path']}';
              }
              return null;
            }

            final poster = getSearchPosterUrl(m);
            final movieId = m['id'] as int?;

            return ListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: poster != null
                    ? Image.network(poster, width: 46, height: 66, fit: BoxFit.cover)
                    : Container(width: 46, height: 66,
                    color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
                    child: const Icon(Icons.movie, color: Colors.grey)),
              ),
              title: Text(title,
                  style: TextStyle(
                      color: isDarkMode ? Colors.white : Colors.black,
                      fontWeight: FontWeight.w600)),
              subtitle: Text(
                '${year.length >= 4 ? year.substring(0, 4) : year}  ⭐ $rating',
                style: TextStyle(
                    color: isDarkMode ? Colors.grey : Colors.grey.shade600,
                    fontSize: 12),
              ),
              onTap: () {
                if (movieId != null) {
                  close(context, '');
                  Navigator.push(context, MaterialPageRoute(
                    builder: (_) => _MovieDetailWithRating(movieId: movieId, title: title),
                  ));
                }
              },
            );
          },
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MOVIE DETAIL WRAPPER — shows MovieDetailScreen + rating bottom sheet
// ─────────────────────────────────────────────────────────────────────────────
class _MovieDetailWithRating extends StatefulWidget {
  final int    movieId;
  final String title;

  const _MovieDetailWithRating({required this.movieId, required this.title});

  @override
  State<_MovieDetailWithRating> createState() => _MovieDetailWithRatingState();
}

class _MovieDetailWithRatingState extends State<_MovieDetailWithRating> {
  double   _userRating    = 5.0;
  double?  _savedRating;
  bool     _loadingRating = true;

  final _db   = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();
    _loadExistingRating();
  }

  Future<void> _loadExistingRating() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) { setState(() => _loadingRating = false); return; }

    try {
      final doc = await _db
          .collection('ratings')
          .doc('${uid}_${widget.movieId}')
          .get();

      if (doc.exists && mounted) {
        final r = (doc.data()?['rating'] as num?)?.toDouble();
        setState(() {
          _savedRating = r;
          _userRating  = r ?? 5.0;
          _loadingRating = false;
        });
      } else {
        setState(() => _loadingRating = false);
      }
    } catch (_) {
      setState(() => _loadingRating = false);
    }
  }

  Future<void> _saveRating() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please log in to rate movies.')));
      return;
    }

    try {
      await _db
          .collection('ratings')
          .doc('${uid}_${widget.movieId}')
          .set({
        'uid':      uid,
        'movieId':  widget.movieId,
        'title':    widget.title,
        'rating':   _userRating,
        'ratedAt':  FieldValue.serverTimestamp(),
      });

      setState(() => _savedRating = _userRating);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(
              'Rated "${widget.title}" ${_userRating.toStringAsFixed(1)}/10')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error saving rating: $e')));
      }
    }
  }

  void _openRatingSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4,
                  decoration: BoxDecoration(color: Colors.grey.shade700,
                      borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 20),

              Text('Rate "${widget.title}"',
                  style: const TextStyle(color: Colors.white, fontSize: 16,
                      fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center),
              const SizedBox(height: 24),

              Text(
                _userRating.toStringAsFixed(1),
                style: const TextStyle(color: Colors.red, fontSize: 48,
                    fontWeight: FontWeight.bold),
              ),
              const Text('/ 10', style: TextStyle(color: Colors.grey, fontSize: 16)),
              const SizedBox(height: 12),

              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: Colors.red,
                  inactiveTrackColor: Colors.grey.shade800,
                  thumbColor: Colors.red,
                  overlayColor: Colors.red.withOpacity(0.2),
                  trackHeight: 4,
                ),
                child: Slider(
                  value: _userRating,
                  min: 1,
                  max: 10,
                  divisions: 18,
                  onChanged: (v) {
                    setSheet(() => _userRating = v);
                    setState(() => _userRating = v);
                  },
                ),
              ),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text('1', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  Text('10', style: TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _saveRating,
                  child: const Text('Save Rating',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          MovieDetailScreen(
            movieId: widget.movieId,
            heroTag: 'search_${widget.movieId}',
          ),

          Positioned(
            bottom: 24,
            right: 20,
            child: _loadingRating
                ? const SizedBox.shrink()
                : FloatingActionButton.extended(
              onPressed: _openRatingSheet,
              backgroundColor: Colors.red,
              icon: const Icon(Icons.star),
              label: Text(
                _savedRating != null
                    ? 'Your rating: ${_savedRating!.toStringAsFixed(1)}'
                    : 'Rate this movie',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ADMIN MOVIE DETAIL SCREEN
// ─────────────────────────────────────────────────────────────────────────────
class _AdminMovieDetailScreen extends StatefulWidget {
  final String movieId;
  final Movie movie;

  const _AdminMovieDetailScreen({
    required this.movieId,
    required this.movie,
  });

  @override
  State<_AdminMovieDetailScreen> createState() => _AdminMovieDetailScreenState();
}

class _AdminMovieDetailScreenState extends State<_AdminMovieDetailScreen> {
  double _userRating = 5.0;
  double? _savedRating;
  bool _loadingRating = true;

  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();
    _loadExistingRating();
  }

  Future<void> _loadExistingRating() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      setState(() => _loadingRating = false);
      return;
    }

    try {
      final doc = await _db
          .collection('ratings')
          .doc('${uid}_${widget.movieId}')
          .get();

      if (doc.exists && mounted) {
        final r = (doc.data()?['rating'] as num?)?.toDouble();
        setState(() {
          _savedRating = r;
          _userRating = r ?? 5.0;
          _loadingRating = false;
        });
      } else {
        setState(() => _loadingRating = false);
      }
    } catch (_) {
      setState(() => _loadingRating = false);
    }
  }

  Future<void> _saveRating() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please log in to rate movies.'))
      );
      return;
    }

    try {
      await _db
          .collection('ratings')
          .doc('${uid}_${widget.movieId}')
          .set({
        'uid': uid,
        'movieId': widget.movieId,
        'title': widget.movie.title,
        'rating': _userRating,
        'ratedAt': FieldValue.serverTimestamp(),
      });

      setState(() => _savedRating = _userRating);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(
                    'Rated "${widget.movie.title}" ${_userRating.toStringAsFixed(1)}/10'
                )
            )
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error saving rating: $e'))
        );
      }
    }
  }

  void _openRatingSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))
      ),
      builder: (_) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: Colors.grey.shade700,
                      borderRadius: BorderRadius.circular(2)
                  )
              ),
              const SizedBox(height: 20),
              Text(
                'Rate "${widget.movie.title}"',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Text(
                _userRating.toStringAsFixed(1),
                style: const TextStyle(
                    color: Colors.red,
                    fontSize: 48,
                    fontWeight: FontWeight.bold
                ),
              ),
              const Text('/ 10', style: TextStyle(color: Colors.grey, fontSize: 16)),
              const SizedBox(height: 12),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: Colors.red,
                  inactiveTrackColor: Colors.grey.shade800,
                  thumbColor: Colors.red,
                  overlayColor: Colors.red.withOpacity(0.2),
                  trackHeight: 4,
                ),
                child: Slider(
                  value: _userRating,
                  min: 1,
                  max: 10,
                  divisions: 18,
                  onChanged: (v) {
                    setSheet(() => _userRating = v);
                    setState(() => _userRating = v);
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text('1', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  Text('10', style: TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)
                    ),
                  ),
                  onPressed: _saveRating,
                  child: const Text(
                      'Save Rating',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF0A0A0A) : Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: isDarkMode ? const Color(0xFF1A1A1A) : Colors.white,
        title: Text(
          widget.movie.title,
          style: TextStyle(
              color: isDarkMode ? Colors.white : Colors.black),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back,
              color: isDarkMode ? Colors.white : Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Movie Poster
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: widget.movie.posterPath.isNotEmpty
                  ? Image.network(
                widget.movie.posterPath,
                height: 300,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 300,
                  color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade300,
                  child: Icon(Icons.broken_image,
                      size: 64,
                      color: isDarkMode ? Colors.grey : Colors.grey.shade600),
                ),
              )
                  : Container(
                height: 300,
                color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade300,
                child: Icon(Icons.movie,
                    size: 64,
                    color: isDarkMode ? Colors.grey : Colors.grey.shade600),
              ),
            ),
            const SizedBox(height: 16),

            // Rating
            Row(
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 24),
                const SizedBox(width: 8),
                Text(
                  widget.movie.voteAverage.toStringAsFixed(1),
                  style: TextStyle(
                    color: isDarkMode ? Colors.white : Colors.black,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 16),
                if (!_loadingRating)
                  ElevatedButton.icon(
                    onPressed: _openRatingSheet,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    icon: const Icon(Icons.star, color: Colors.white, size: 16),
                    label: Text(
                      _savedRating != null
                          ? 'Your Rating: ${_savedRating!.toStringAsFixed(1)}'
                          : 'Rate',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            // Description
            Text(
              'Description',
              style: TextStyle(
                color: isDarkMode ? Colors.white : Colors.black,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.movie.overview,
              style: TextStyle(
                  color: isDarkMode ? Colors.grey : Colors.grey.shade600,
                  fontSize: 14),
            ),
            const SizedBox(height: 16),

            // Cast
            if (widget.movie.cast.isNotEmpty) ...[
              Text(
                'Cast',
                style: TextStyle(
                  color: isDarkMode ? Colors.white : Colors.black,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: widget.movie.cast.map((actor) {
                  return Chip(
                    label: Text(
                      actor.toString(),
                      style: const TextStyle(color: Colors.white),
                    ),
                    backgroundColor: isDarkMode
                        ? Colors.grey.shade800
                        : Colors.grey.shade300,
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    );
  }
}