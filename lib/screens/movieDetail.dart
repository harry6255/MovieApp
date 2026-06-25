import 'package:flutter/material.dart';
import 'movie_service.dart';

class MovieDetailScreen extends StatefulWidget {
  final int movieId;
  final String heroTag; // for smooth hero animation from card

  const MovieDetailScreen({
    super.key,
    required this.movieId,
    required this.heroTag,
  });

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  final MovieService _service = MovieService();

  Map<String, dynamic>? _details;
  List<dynamic> _cast = [];
  List<dynamic> _crew = [];
  List<dynamic> _videos = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    try {
      final results = await Future.wait([
        _service.fetchMovieDetails(widget.movieId),
        _service.fetchMovieCredits(widget.movieId),
        _service.fetchMovieVideos(widget.movieId),
      ]);

      final credits = results[1] as Map<String, dynamic>;
      final videosData = results[2] as List<dynamic>;

      setState(() {
        _details = results[0] as Map<String, dynamic>;
        _cast = credits['cast'] ?? [];
        _crew = credits['crew'] ?? [];
        _videos = videosData;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  String get _director {
    final d = _crew.firstWhere(
          (c) => c['job'] == 'Director',
      orElse: () => null,
    );
    return d != null ? d['name'] ?? 'N/A' : 'N/A';
  }

  String _formatRuntime(int? minutes) {
    if (minutes == null || minutes == 0) return 'N/A';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return h > 0 ? '${h}h ${m}m' : '${m}m';
  }

  String _formatMoney(int? amount) {
    if (amount == null || amount == 0) return 'N/A';
    if (amount >= 1000000000) return '\$${(amount / 1000000000).toStringAsFixed(1)}B';
    if (amount >= 1000000) return '\$${(amount / 1000000).toStringAsFixed(1)}M';
    return '\$$amount';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF0F0F0F),
        body: Center(child: CircularProgressIndicator(color: Colors.red)),
      );
    }

    if (_error != null) {
      return Scaffold(
        backgroundColor: const Color(0xFF0F0F0F),
        body: Center(
          child: Text(_error!, style: const TextStyle(color: Colors.white)),
        ),
      );
    }

    final d = _details!;
    final backdropUrl = MovieService.getImageUrl(d['backdrop_path'], size: 'w1280');
    final posterUrl = MovieService.getImageUrl(d['poster_path']);
    final title = d['title'] ?? d['name'] ?? 'Unknown';
    final overview = d['overview'] ?? '';
    final rating = (d['vote_average'] ?? 0.0).toDouble();
    final voteCount = d['vote_count'] ?? 0;
    final releaseDate = d['release_date'] ?? d['first_air_date'] ?? '';
    final year = releaseDate.length >= 4 ? releaseDate.substring(0, 4) : '';
    final runtime = _formatRuntime(d['runtime']);
    final genres = (d['genres'] as List<dynamic>?)
        ?.map((g) => g['name'] as String)
        .toList() ??
        [];
    final tagline = d['tagline'] ?? '';
    final status = d['status'] ?? '';
    final budget = _formatMoney(d['budget']);
    final revenue = _formatMoney(d['revenue']);
    final language = d['original_language']?.toString().toUpperCase() ?? 'N/A';

    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      body: CustomScrollView(
        slivers: [
          // ── Hero Backdrop AppBar ─────────────────────────────
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: const Color(0xFF0F0F0F),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Backdrop image
                  backdropUrl.isNotEmpty
                      ? Image.network(
                    backdropUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        Container(color: Colors.grey.shade900),
                  )
                      : Container(color: Colors.grey.shade900),
                  // Gradient fade to black
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xFF0F0F0F)],
                        stops: [0.4, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Poster + Core Info Row ─────────────────────
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Poster
                      Hero(
                        tag: widget.heroTag,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: posterUrl.isNotEmpty
                              ? Image.network(
                            posterUrl,
                            width: 110,
                            height: 165,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _posterPlaceholder(),
                          )
                              : _posterPlaceholder(),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Title + meta
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                height: 1.2,
                              ),
                            ),
                            if (year.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                year,
                                style: const TextStyle(
                                    color: Colors.white54, fontSize: 14),
                              ),
                            ],
                            const SizedBox(height: 10),
                            // IMDb-style rating badge
                            _RatingBadge(rating: rating, voteCount: voteCount),
                            const SizedBox(height: 10),
                            // Runtime / language chips
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _Chip(label: runtime),
                                _Chip(label: language),
                                if (status.isNotEmpty) _Chip(label: status),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // ── Genres ────────────────────────────────────
                  if (genres.isNotEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: genres
                          .map((g) => _GenreChip(label: g))
                          .toList(),
                    ),

                  // ── Tagline ───────────────────────────────────
                  if (tagline.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      '"$tagline"',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: 14,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],

                  // ── Overview ──────────────────────────────────
                  if (overview.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _SectionTitle('Overview'),
                    const SizedBox(height: 8),
                    Text(
                      overview,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        height: 1.6,
                      ),
                    ),
                  ],

                  // ── Details Table ─────────────────────────────
                  const SizedBox(height: 20),
                  _SectionTitle('Details'),
                  const SizedBox(height: 10),
                  _DetailRow('Director', _director),
                  _DetailRow('Budget', budget),
                  _DetailRow('Revenue', revenue),
                  _DetailRow('Release Date', releaseDate),

                  // ── Trailer ───────────────────────────────────
                  if (_videos.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    _SectionTitle('Trailer'),
                    const SizedBox(height: 10),
                    _TrailerCard(video: _videos.first),
                  ],

                  // ── Cast ──────────────────────────────────────
                  if (_cast.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    _SectionTitle('Cast'),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 150,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _cast.take(15).length,
                        itemBuilder: (context, i) =>
                            _CastCard(person: _cast[i]),
                      ),
                    ),
                  ],

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _posterPlaceholder() {
    return Container(
      width: 110,
      height: 165,
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(Icons.movie_rounded, color: Colors.white30, size: 40),
    );
  }
}

// ── Sub-widgets ──────────────────────────────────────────────────────────────

class _RatingBadge extends StatelessWidget {
  final double rating;
  final int voteCount;
  const _RatingBadge({required this.rating, required this.voteCount});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFF5C518), // IMDb yellow
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            children: [
              const Icon(Icons.star_rounded, size: 16, color: Colors.black),
              const SizedBox(width: 4),
              Text(
                rating.toStringAsFixed(1),
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '${(voteCount / 1000).toStringAsFixed(1)}K votes',
          style: const TextStyle(color: Colors.white38, fontSize: 12),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  const _Chip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white60, fontSize: 11),
      ),
    );
  }
}

class _GenreChip extends StatelessWidget {
  final String label;
  const _GenreChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.red.shade900.withOpacity(0.4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.red.shade800, width: 0.8),
      ),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white70, fontSize: 12),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white38, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrailerCard extends StatelessWidget {
  final Map<String, dynamic> video;
  const _TrailerCard({required this.video});

  @override
  Widget build(BuildContext context) {
    final key = video['key'] ?? '';
    final thumbUrl = 'https://img.youtube.com/vi/$key/hqdefault.jpg';

    return GestureDetector(
      onTap: () {
        // You can launch the YouTube URL here using url_launcher package:
        // launchUrl(Uri.parse('https://www.youtube.com/watch?v=$key'));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('YouTube: https://youtube.com/watch?v=$key')),
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Image.network(
              thumbUrl,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 180,
                color: Colors.grey.shade900,
              ),
            ),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.9),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.play_arrow_rounded,
                  color: Colors.white, size: 36),
            ),
          ],
        ),
      ),
    );
  }
}

class _CastCard extends StatelessWidget {
  final Map<String, dynamic> person;
  const _CastCard({required this.person});

  @override
  Widget build(BuildContext context) {
    final photoUrl = MovieService.getImageUrl(person['profile_path']);
    final name = person['name'] ?? '';
    final character = person['character'] ?? '';

    return Container(
      width: 80,
      margin: const EdgeInsets.only(right: 12),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(40),
            child: photoUrl.isNotEmpty
                ? Image.network(
              photoUrl,
              width: 70,
              height: 70,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _avatarPlaceholder(),
            )
                : _avatarPlaceholder(),
          ),
          const SizedBox(height: 6),
          Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 10),
          ),
          Text(
            character,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white38, fontSize: 9),
          ),
        ],
      ),
    );
  }

  Widget _avatarPlaceholder() {
    return Container(
      width: 70,
      height: 70,
      decoration: BoxDecoration(
        color: Colors.grey.shade800,
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.person, color: Colors.white30, size: 32),
    );
  }
}