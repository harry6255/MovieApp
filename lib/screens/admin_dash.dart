import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

const String _tmdbKey  = 'fd2056e736b8c77ecd601567648bff33';
const String _tmdbBase = 'https://api.themoviedb.org/3';

final _db   = FirebaseFirestore.instance;
final _auth = FirebaseAuth.instance;

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _selectedIndex = 0;

  final _pages = const [
    _DashboardTab(),
    _RatingsTab(),
    _UsersTab(),
    _AddMovieTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text('Admin Panel',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.red),
            tooltip: 'Logout',
            onPressed: () async {
              await _auth.signOut();
              if (context.mounted) {
                Navigator.of(context).pushReplacementNamed('/login');
              }
            },
          ),
        ],
      ),
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (i) => setState(() => _selectedIndex = i),
        backgroundColor: const Color(0xFF1A1A1A),
        selectedItemColor: Colors.red,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.star),      label: 'Ratings'),
          BottomNavigationBarItem(icon: Icon(Icons.people),    label: 'Users'),
          BottomNavigationBarItem(icon: Icon(Icons.add_circle), label: 'Add Movie'),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TAB 1 — DASHBOARD
// Real counts: users + ratings from Firestore. Trending from TMDB.
// ─────────────────────────────────────────────────────────────────────────────
class _DashboardTab extends StatefulWidget {
  const _DashboardTab();

  @override
  State<_DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<_DashboardTab> {
  int  _userCount    = 0;
  int  _ratingCount  = 0;
  bool _statsLoading = true;
  List _trending     = [];
  bool _trendLoading = true;
  List<Map<String, dynamic>> _movies = [];  // List of movies from Firestore
  bool _moviesLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchStats();
    _fetchTrending();
    _fetchMovies();
  }

  Future<void> _fetchStats() async {
    try {
      final results = await Future.wait([
        _db.collection('users').get(),
        _db.collection('ratings').get(),
      ]);
      if (mounted) {
        setState(() {
          _userCount   = results[0].size;
          _ratingCount = results[1].size;
          _statsLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _statsLoading = false);
    }
  }

  Future<void> _fetchMovies() async {
    try {
      final snapshot = await _db.collection('movies')
          .orderBy('createdAt', descending: true)
          .get();

      final moviesList = snapshot.docs.map((doc) {
        return {
          'id': doc.id,
          ...doc.data() as Map<String, dynamic>,
        };
      }).toList();

      if (mounted) {
        setState(() {
          _movies = moviesList.cast<Map<String, dynamic>>();
          _moviesLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _moviesLoading = false);
    }
  }
  // DELETE METHOD
  Future<void> _deleteMovie(BuildContext context, Map<String, dynamic> movie) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text('Delete Movie', style: TextStyle(color: Colors.white)),
        content: Text(
          'Delete "${movie['title']}" permanently?',
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _moviesLoading = true);
      try {
        await _db.collection('movies').doc(movie['id']).delete();
        await _fetchMovies();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Movie deleted'), backgroundColor: Colors.red),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
          );
        }
        setState(() => _moviesLoading = false);
      }
    }
  }

  // EDIT METHOD (opens a dialog with form)
  Future<void> _editMovie(BuildContext context, Map<String, dynamic> movie) async {
    final titleController = TextEditingController(text: movie['title'] ?? '');
    final descriptionController = TextEditingController(text: movie['description'] ?? '');
    final imageUrlController = TextEditingController(text: movie['imageUrl'] ?? '');
    final castController = TextEditingController(text: (movie['cast'] as List? ?? []).join(', '));
    final ratingController = TextEditingController(text: movie['rating']?.toString() ?? '');

    bool isLoading = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          title: const Text('Edit Movie', style: TextStyle(color: Colors.white)),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _CustomTextFormField(
                    controller: titleController,
                    label: 'Title',
                    hint: 'Movie title',
                    icon: Icons.movie,
                    validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  _CustomTextFormField(
                    controller: descriptionController,
                    label: 'Description',
                    hint: 'Movie description',
                    icon: Icons.description,
                    maxLines: 3,
                    validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  _CustomTextFormField(
                    controller: imageUrlController,
                    label: 'Image URL',
                    hint: 'https://...',
                    icon: Icons.image,
                  ),
                  const SizedBox(height: 12),
                  _CustomTextFormField(
                    controller: castController,
                    label: 'Cast (comma separated)',
                    hint: 'Actor 1, Actor 2',
                    icon: Icons.person,
                  ),
                  const SizedBox(height: 12),
                  _CustomTextFormField(
                    controller: ratingController,
                    label: 'Rating (0-10)',
                    hint: '7.5',
                    icon: Icons.star,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (v) {
                      if (v?.isEmpty ?? true) return 'Required';
                      if (double.tryParse(v!) == null) return 'Invalid number';
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isLoading ? null : () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: isLoading ? null : () async {
                setState(() => isLoading = true);
                try {
                  final rating = double.parse(ratingController.text);
                  if (rating < 0 || rating > 10) throw 'Rating must be 0-10';

                  await _db.collection('movies').doc(movie['id']).update({
                    'title': titleController.text.trim(),
                    'description': descriptionController.text.trim(),
                    'imageUrl': imageUrlController.text.trim(),
                    'cast': castController.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
                    'rating': rating,
                  });

                  await _fetchMovies();
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Movie updated'), backgroundColor: Colors.green),
                    );
                  }
                } catch (e) {
                  setState(() => isLoading = false);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: isLoading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Save', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _fetchTrending() async {
    try {
      final res = await http.get(
        Uri.parse('$_tmdbBase/trending/movie/week?api_key=$_tmdbKey'),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (mounted) {
          setState(() {
            _trending     = (data['results'] as List).take(5).toList();
            _trendLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _trendLoading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _trendLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: Colors.red,
      onRefresh: () async {
        setState(() {
          _statsLoading = true;
          _trendLoading = true;
          _moviesLoading = true;
        });
        await Future.wait([_fetchStats(), _fetchTrending(), _fetchMovies()]);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTitle('Overview'),
            const SizedBox(height: 12),
            _statsLoading
                ? const Center(child: CircularProgressIndicator(color: Colors.red))
                : Row(
              children: [
                _StatCard(label: 'Total Users',   value: '$_userCount',
                    icon: Icons.people, color: Colors.green),
                const SizedBox(width: 12),
                _StatCard(label: 'Total Ratings', value: '$_ratingCount',
                    icon: Icons.star,   color: Colors.amber),
              ],
            ),
            const SizedBox(height: 28),
            const _SectionTitle('Added Movies'),
            const SizedBox(height: 12),

            // Show loading or movie list
            _moviesLoading
                ? const Center(child: CircularProgressIndicator(color: Colors.red))
                : _movies.isEmpty
                ? const Text('No movies added yet',
                style: TextStyle(color: Colors.grey))
                : Column(
              children: _movies.map((movie) => _MovieCard(
                movie: movie,
                onEdit: () => _editMovie(context, movie),
                onDelete: () => _deleteMovie(context, movie),
              )).toList(),
            ),
            const SizedBox(height: 28),
            const _SectionTitle('Trending This Week'),
            const SizedBox(height: 12),
            _trendLoading
                ? const Center(child: CircularProgressIndicator(color: Colors.red))
                : _trending.isEmpty
                ? const Text('Could not load trending movies.',
                style: TextStyle(color: Colors.grey))
                : Column(
              children: _trending.map((m) => _MovieTile(movie: m)).toList(),
            ),

          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TAB 2 — RATINGS
// Shows every rating users have submitted, fetched live from Firestore.
// ─────────────────────────────────────────────────────────────────────────────
class _RatingsTab extends StatelessWidget {
  const _RatingsTab();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: _db
          .collection('ratings')
          .orderBy('ratedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.red));
        }
        if (snapshot.hasError) {
          return Center(
            child: Text('Error: ${snapshot.error}',
                style: const TextStyle(color: Colors.red)),
          );
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.star_border, size: 48, color: Colors.grey),
                SizedBox(height: 12),
                Text('No ratings yet', style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          separatorBuilder: (_, __) =>
          const Divider(color: Color(0xFF2A2A2A), height: 1),
          itemBuilder: (_, i) {
            final data    = docs[i].data() as Map<String, dynamic>;
            final title   = data['title']  ?? 'Unknown Movie';
            final rating  = (data['rating'] as num?)?.toDouble() ?? 0.0;
            final uid     = data['uid']    ?? '';
            final ratedAt = data['ratedAt'] as Timestamp?;
            final dateStr = ratedAt != null
                ? _formatDate(ratedAt.toDate())
                : 'Unknown date';

            return ListTile(
              contentPadding: const EdgeInsets.symmetric(vertical: 6),
              leading: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: _ratingColor(rating).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    rating.toStringAsFixed(1),
                    style: TextStyle(
                      color: _ratingColor(rating),
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
              title: Text(title,
                  style: const TextStyle(color: Colors.white, fontSize: 14,
                      fontWeight: FontWeight.w600)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 2),
                  Text('User: $uid',
                      style: const TextStyle(color: Colors.grey, fontSize: 11),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(dateStr,
                      style: const TextStyle(color: Colors.grey, fontSize: 11)),
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(5, (star) {
                  // Show filled stars up to rating/2 (since rating is /10)
                  return Icon(
                    star < (rating / 2).round() ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 14,
                  );
                }),
              ),
            );
          },
        );
      },
    );
  }

  Color _ratingColor(double r) {
    if (r >= 8) return Colors.green;
    if (r >= 5) return Colors.amber;
    return Colors.red;
  }

  String _formatDate(DateTime d) {
    return '${d.day}/${d.month}/${d.year}';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TAB 3 — USERS  (real-time Firestore stream)
// ─────────────────────────────────────────────────────────────────────────────
class _UsersTab extends StatelessWidget {
  const _UsersTab();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: _db.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.red));
        }
        if (snapshot.hasError) {
          return Center(
            child: Text('Error: ${snapshot.error}',
                style: const TextStyle(color: Colors.red)),
          );
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return const Center(
            child: Text('No users found', style: TextStyle(color: Colors.grey)),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          separatorBuilder: (_, __) =>
          const Divider(color: Color(0xFF2A2A2A), height: 1),
          itemBuilder: (_, i) {
            final data  = docs[i].data() as Map<String, dynamic>;
            final name  = data['name']     ?? data['displayName'] ?? 'Unknown';
            final email = data['email']    ?? '';
            final role  = data['role']     ?? 'user';
            final photo = data['photoURL'] ?? data['avatar'] ?? '';
            final isAdmin = role.toString().toLowerCase() == 'admin';

            return ListTile(
              contentPadding: const EdgeInsets.symmetric(vertical: 6),
              leading: CircleAvatar(
                backgroundColor:
                isAdmin ? Colors.red.shade800 : const Color(0xFF2A2A2A),
                backgroundImage:
                photo.isNotEmpty ? NetworkImage(photo) : null,
                child: photo.isEmpty
                    ? Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                )
                    : null,
              ),
              title: Text(name,
                  style: const TextStyle(color: Colors.white, fontSize: 14)),
              subtitle: Text(email,
                  style: const TextStyle(color: Colors.grey, fontSize: 12)),
              trailing: _RoleBadge(role: role.toString()),
            );
          },
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TAB 4 — ADD MOVIE
// Form to add new movies with all details
// ─────────────────────────────────────────────────────────────────────────────
class _AddMovieTab extends StatefulWidget {
  const _AddMovieTab();

  @override
  State<_AddMovieTab> createState() => _AddMovieTabState();
}

class _AddMovieTabState extends State<_AddMovieTab> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _imageUrlController = TextEditingController();
  final _castController = TextEditingController();
  final _ratingController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _imageUrlController.dispose();
    _castController.dispose();
    _ratingController.dispose();
    super.dispose();
  }

  Future<void> _addMovie() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      final rating = double.parse(_ratingController.text);

      // Validate rating is between 0 and 10
      if (rating < 0 || rating > 10) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Rating must be between 0 and 10'),
              backgroundColor: Colors.red,
            ),
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      // Add movie to Firestore
      await _db.collection('movies').add({
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'imageUrl': _imageUrlController.text.trim(),
        'cast': _castController.text
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(),
        'rating': rating,
        'createdAt': FieldValue.serverTimestamp(),
        'addedBy': _auth.currentUser?.uid ?? 'unknown',
      });

      if (mounted) {
        // Clear form
        _titleController.clear();
        _descriptionController.clear();
        _imageUrlController.clear();
        _castController.clear();
        _ratingController.clear();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Movie added successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTitle('Add New Movie'),
            const SizedBox(height: 24),

            // Movie Title
            _CustomTextFormField(
              controller: _titleController,
              label: 'Movie Title',
              hint: 'Enter movie title',
              icon: Icons.movie,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a movie title';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Description
            _CustomTextFormField(
              controller: _descriptionController,
              label: 'Description',
              hint: 'Enter movie description',
              icon: Icons.description,
              maxLines: 4,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a description';
                }
                if (value.length < 10) {
                  return 'Description must be at least 10 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Image URL
            _CustomTextFormField(
              controller: _imageUrlController,
              label: 'Image URL',
              hint: 'https://example.com/image.jpg',
              icon: Icons.image,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter an image URL';
                }
                if (!value.startsWith('http')) {
                  return 'URL must start with http or https';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Cast (comma-separated)
            _CustomTextFormField(
              controller: _castController,
              label: 'Cast',
              hint: 'Actor 1, Actor 2, Actor 3',
              icon: Icons.person,
              maxLines: 2,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter cast members';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Rating
            _CustomTextFormField(
              controller: _ratingController,
              label: 'Rating (0-10)',
              hint: 'Enter rating from 0 to 10',
              icon: Icons.star,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a rating';
                }
                final rating = double.tryParse(value);
                if (rating == null) {
                  return 'Please enter a valid number';
                }
                return null;
              },
            ),
            const SizedBox(height: 32),

            // Submit Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _addMovie,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  disabledBackgroundColor: Colors.red.shade800,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Text(
                  'Add Movie',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Info message
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade900.withOpacity(0.3),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade700, width: 0.5),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info, color: Colors.blue, size: 20),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Cast should be comma-separated. Rating must be between 0 and 10.',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SHARED WIDGETS
// ─────────────────────────────────────────────────────────────────────────────
class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold));
}

class _StatCard extends StatelessWidget {
  final String   label;
  final String   value;
  final IconData icon;
  final Color    color;

  const _StatCard({
    required this.label, required this.value,
    required this.icon,  required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value,
                      style: const TextStyle(color: Colors.white,
                          fontSize: 22, fontWeight: FontWeight.bold)),
                  Text(label,
                      style: const TextStyle(color: Colors.grey, fontSize: 11),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MovieTile extends StatelessWidget {
  final Map  movie;
  final bool showOverview;
  const _MovieTile({required this.movie, this.showOverview = false});

  @override
  Widget build(BuildContext context) {
    String getImage() {
      if (movie.containsKey('imageUrl') && movie['imageUrl'] != null && movie['imageUrl'].isNotEmpty) {
        return movie['imageUrl'];
      }
      if (movie.containsKey('poster_path') && movie['poster_path'] != null) {
        return 'https://image.tmdb.org/t/p/w92${movie['poster_path']}';
      }

      return '';
    }
    final poster = getImage();
    final rating = (movie['vote_average'] as num?)?.toStringAsFixed(1) ?? 'N/A';
    final year   = (movie['release_date'] ?? '').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: poster != null
                ? Image.network(poster, width: 46, height: 66, fit: BoxFit.cover)
                : Container(width: 46, height: 66, color: Colors.grey.shade800,
                child: const Icon(Icons.movie, color: Colors.grey)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(movie['title'] ?? 'Unknown',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(year.length >= 4 ? year.substring(0, 4) : year,
                    style: const TextStyle(color: Colors.grey, fontSize: 12)),
                if (showOverview && (movie['overview'] ?? '').isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(movie['overview'],
                      style: const TextStyle(color: Colors.grey, fontSize: 11),
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(children: [
            const Icon(Icons.star, color: Colors.amber, size: 14),
            const SizedBox(width: 4),
            Text(rating, style: const TextStyle(color: Colors.amber, fontSize: 13)),
          ]),
        ],
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  final String role;
  const _RoleBadge({required this.role});

  @override
  Widget build(BuildContext context) {
    final isAdmin = role.toLowerCase() == 'admin';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isAdmin ? Colors.red.shade900 : const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(role,
          style: TextStyle(
            color: isAdmin ? Colors.red.shade200 : Colors.grey,
            fontSize: 11, fontWeight: FontWeight.w600,
          )),
    );
  }
}

class _CustomTextFormField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final int maxLines;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;

  const _CustomTextFormField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.maxLines = 1,
    this.keyboardType = TextInputType.text,
    this.validator,
  });



  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(color: Colors.grey),
        hintStyle: const TextStyle(color: Colors.grey),
        prefixIcon: Icon(icon, color: Colors.red),
        errorStyle: const TextStyle(color: Colors.red, fontSize: 12),
        filled: true,
        fillColor: const Color(0xFF1A1A1A),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF2A2A2A)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF2A2A2A), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.red, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
      ),
    );
  }
}

class _MovieCard extends StatelessWidget {
  final Map<String, dynamic> movie;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MovieCard({
    required this.movie,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final poster = movie['imageUrl'] ?? '';
    final rating = (movie['rating'] as num?)?.toStringAsFixed(1) ?? 'N/A';
    final description = movie['description'] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Poster/Image
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: poster.isNotEmpty
                ? Image.network(
              poster,
              width: 60,
              height: 80,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 60,
                height: 80,
                color: Colors.grey.shade800,
                child: const Icon(Icons.broken_image, color: Colors.grey),
              ),
            )
                : Container(
              width: 60,
              height: 80,
              color: Colors.grey.shade800,
              child: const Icon(Icons.movie, color: Colors.grey),
            ),
          ),
          const SizedBox(width: 14),

          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  movie['title'] ?? 'Unknown',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.star, color: Colors.amber, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      rating,
                      style: const TextStyle(color: Colors.amber, fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // Buttons
          Column(
            children: [
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              const SizedBox(height: 8),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}