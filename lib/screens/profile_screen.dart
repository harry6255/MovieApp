import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/auth_service.dart';
import 'login_screen.dart';
import '../main.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController  = TextEditingController();
  final _emailController = TextEditingController();
  String? _profileImagePath;

  final _db  = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final userName  = await AuthService.getUserName();
    final userEmail = await AuthService.getUserEmail();
    if (mounted) {
      setState(() {
        _nameController.text  = userName  ?? 'User';
        _emailController.text = userEmail ?? 'user@example.com';
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  // ── Image picker ──────────────────────────────────────────────────────────
  void _showImagePickerDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Change Profile Picture'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.red),
              title: const Text('Choose from Gallery',
                  style: TextStyle(color: Colors.white)),
              onTap: () { Navigator.pop(context); _pickImage(); },
            ),
            if (_profileImagePath != null)
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('Remove Photo',
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _profileImagePath = null);
                },
              ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
        ],
      ),
    );
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked != null && mounted) {
      setState(() => _profileImagePath = picked.path);
    }
  }

  // ── Theme dialog ──────────────────────────────────────────────────────────
  void _showThemeDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Choose Theme'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.light_mode, color: Colors.amber),
              title: const Text('Light Theme'),
              trailing: themeNotifier.value == ThemeMode.light
                  ? const Icon(Icons.check_circle, color: Colors.green)
                  : null,
              onTap: () async {
                themeNotifier.value = ThemeMode.light;
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('theme_mode', 'light');
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.dark_mode, color: Colors.indigo),
              title: const Text('Dark Theme'),
              trailing: themeNotifier.value == ThemeMode.dark
                  ? const Icon(Icons.check_circle, color: Colors.green)
                  : null,
              onTap: () async {
                themeNotifier.value = ThemeMode.dark;
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('theme_mode', 'dark');
                Navigator.pop(context);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
        ],
      ),
    );
  }

  // ── Sign out ──────────────────────────────────────────────────────────────
  void _showSignOutDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              await AuthService.logout();
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (r) => false,
                );
              }
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade800,
                foregroundColor: Colors.white),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDarkMode ? Colors.black : Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Profile',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        backgroundColor: isDarkMode ? Colors.transparent : Colors.white,
        foregroundColor: Colors.red,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProfileHeader(),
            const SizedBox(height: 32),

            // ── Settings section ──────────────────────────────────
            Text('Settings',
                style: TextStyle(
                    color: isDarkMode ? Colors.white : Colors.black,
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _buildThemeButton(isDarkMode),

            const SizedBox(height: 32),

            // ── My Ratings section ────────────────────────────────────
            Text('My Ratings',
                style: TextStyle(
                    color: isDarkMode ? Colors.white : Colors.black,
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _buildMyRatings(isDarkMode),

            const SizedBox(height: 32),
            _buildSignOutButton(isDarkMode),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // ── Profile header ────────────────────────────────────────────────────────
  Widget _buildProfileHeader() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        Center(
          child: GestureDetector(
            onTap: _showImagePickerDialog,
            child: Stack(
              children: [
                Container(
                  width: 120, height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: _profileImagePath == null
                        ? LinearGradient(
                        colors: [Colors.red.shade400, Colors.red.shade800],
                        begin: Alignment.topLeft, end: Alignment.bottomRight)
                        : null,
                  ),
                  child: _profileImagePath != null
                      ? ClipOval(
                      child: Image.file(File(_profileImagePath!),
                          width: 120, height: 120, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                          const Icon(Icons.person, size: 60, color: Colors.white)))
                      : const Icon(Icons.person, size: 60, color: Colors.white),
                ),
                Positioned(
                  bottom: 0, right: 0,
                  child: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: Colors.red.shade800,
                      shape: BoxShape.circle,
                      border: Border.all(color: isDarkMode ? Colors.black : Colors.white, width: 2),
                    ),
                    child: const Icon(Icons.camera_alt, color: Colors.white, size: 18),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(_nameController.text,
            style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: isDarkMode ? Colors.white : Colors.black)),
        const SizedBox(height: 4),
        Text(_emailController.text,
            style: TextStyle(
                fontSize: 14,
                color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600)),
        const SizedBox(height: 6),
        Text('Tap profile picture to change',
            style: TextStyle(
                fontSize: 12,
                color: isDarkMode ? Colors.grey.shade600 : Colors.grey.shade500)),
      ],
    );
  }

  // ── Theme button ──────────────────────────────────────────────────────────
  Widget _buildThemeButton(bool isDarkMode) {
    return Container(
      decoration: BoxDecoration(
        color: isDarkMode ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
        ),
      ),
      child: ListTile(
        leading: Icon(
          isDarkMode ? Icons.dark_mode : Icons.light_mode,
          color: isDarkMode ? Colors.indigo : Colors.amber,
        ),
        title: Text(
          'Theme',
          style: TextStyle(
            color: isDarkMode ? Colors.white : Colors.black,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          isDarkMode ? 'Dark Mode' : 'Light Mode',
          style: TextStyle(
            color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
            fontSize: 12,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: isDarkMode ? Colors.grey.shade600 : Colors.grey.shade400,
        ),
        onTap: _showThemeDialog,
      ),
    );
  }

  Widget _buildMyRatings(bool isDarkMode) {
    final uid = _auth.currentUser?.uid;

    if (uid == null) {
      return Text('Log in to see your ratings.',
          style: TextStyle(color: isDarkMode ? Colors.grey : Colors.grey.shade600));
    }

    return StreamBuilder<QuerySnapshot>(
      stream: _db
          .collection('ratings')
          .where('uid', isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: Colors.red));
        }

        if (snapshot.hasError) {
          // If index not ready yet, show a friendly message
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDarkMode ? const Color(0xFF1A1A1A) : Colors.grey.shade200,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text('Could not load ratings. Try again later.',
                style: TextStyle(
                    color: isDarkMode ? Colors.grey : Colors.grey.shade600)),
          );
        }

        final docs = [...(snapshot.data?.docs ?? [])]
          ..sort((a, b) {
            final aTime = (a.data() as Map)['ratedAt'] as Timestamp?;
            final bTime = (b.data() as Map)['ratedAt'] as Timestamp?;
            if (aTime == null || bTime == null) return 0;
            return bTime.compareTo(aTime);
          });

        if (docs.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDarkMode ? const Color(0xFF1A1A1A) : Colors.grey.shade200,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.star_border,
                    color: isDarkMode ? Colors.grey : Colors.grey.shade600,
                    size: 28),
                const SizedBox(width: 12),
                Text("You haven't rated any movies yet.",
                    style: TextStyle(
                        color: isDarkMode ? Colors.grey : Colors.grey.shade600)),
              ],
            ),
          );
        }

        return Container(
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF1A1A1A) : Colors.grey.shade200,
            borderRadius: BorderRadius.circular(12),
          ),
          // Use a Column so it sits inside the SingleChildScrollView naturally
          child: Column(
            children: docs.asMap().entries.map((entry) {
              final i    = entry.key;
              final data = entry.value.data() as Map<String, dynamic>;
              final isLast = i == docs.length - 1;

              final title   = data['title']  ?? 'Unknown Movie';
              final rating  = (data['rating'] as num?)?.toDouble() ?? 0.0;
              final ratedAt = data['ratedAt'] as Timestamp?;
              final dateStr = ratedAt != null
                  ? _formatDate(ratedAt.toDate())
                  : '';

              return Column(
                children: [
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 6),
                    // Score badge
                    leading: Container(
                      width: 48, height: 48,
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
                        style: TextStyle(
                            color: isDarkMode ? Colors.white : Colors.black,
                            fontWeight: FontWeight.w600, fontSize: 14),
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: dateStr.isNotEmpty
                        ? Text(dateStr,
                        style: TextStyle(
                            color: isDarkMode ? Colors.grey : Colors.grey.shade600,
                            fontSize: 11))
                        : null,
                    // Star row
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(5, (star) => Icon(
                        star < (rating / 2).round()
                            ? Icons.star
                            : Icons.star_border,
                        color: Colors.amber, size: 14,
                      )),
                    ),
                  ),
                  if (!isLast)
                    Divider(
                        color: isDarkMode ? const Color(0xFF2A2A2A) : Colors.grey.shade300,
                        height: 1,
                        indent: 16, endIndent: 16),
                ],
              );
            }).toList(),
          ),
        );
      },
    );
  }

  // ── Sign out button ───────────────────────────────────────────────────────
  Widget _buildSignOutButton(bool isDarkMode) {
    return Container(
      decoration: BoxDecoration(
        color: isDarkMode ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
        ),
      ),
      child: ListTile(
        leading: const Icon(Icons.logout, color: Colors.red),
        title: const Text('Sign Out', style: TextStyle(color: Colors.red)),
        onTap: _showSignOutDialog,
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  Color _ratingColor(double r) {
    if (r >= 8) return Colors.green;
    if (r >= 5) return Colors.amber;
    return Colors.red;
  }

  String _formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';
}