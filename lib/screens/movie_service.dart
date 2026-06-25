import 'dart:convert';
import 'package:http/http.dart' as http;

class MovieService {
  final String _token =
      "eyJhbGciOiJIUzI1NiJ9.eyJhdWQiOiJmZDIwNTZlNzM2YjhjNzdlY2Q2MDE1Njc2NDhiZmYzMyIsIm5iZiI6MTc3OTE2NDIwMS45MzUwMDAyLCJzdWIiOiI2YTBiZTQyOWY5MjNkZmU4Yzc0NjZlNGIiLCJzY29wZXMiOlsiYXBpX3JlYWQiXSwidmVyc2lvbiI6MX0.ejxO5km6oFpEYpMQwo3sMIlnZJqNNKg_u4Y6H1XmbJY";

  static const String apiKey = 'fd2056e736b8c77ecd601567648bff33';
  final String _baseUrl = "https://api.themoviedb.org/3";
  static const String _imageBaseUrl = 'https://image.tmdb.org/t/p/';

  Map<String, String> get _headers => {
    'Authorization': 'Bearer $_token',
    'accept': 'application/json',
  };

  static String getImageUrl(String? path, {String size = 'w500'}) {
    if (path == null || path.isEmpty) return '';
    return '$_imageBaseUrl$size$path';
  }

  Future<List<dynamic>> fetchPopularMovies() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/movie/popular?language=en-US&page=1'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      return json.decode(response.body)['results'];
    }
    throw Exception('Failed to load popular movies.');
  }

  Future<List<dynamic>> fetchTopRatedMovies() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/movie/top_rated?language=en-US&page=1'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      return json.decode(response.body)['results'];
    }
    throw Exception('Failed to load top rated movies.');
  }

  Future<Map<String, dynamic>> fetchMovieDetails(int movieId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/movie/$movieId?language=en-US'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    }
    throw Exception('Failed to load movie details for ID: $movieId');
  }

  Future<Map<String, dynamic>> fetchMovieCredits(int movieId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/movie/$movieId/credits?language=en-US'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      return json.decode(response.body); // has 'cast' and 'crew' keys
    }
    throw Exception('Failed to load credits for ID: $movieId');
  }

  Future<List<dynamic>> fetchMovieVideos(int movieId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/movie/$movieId/videos?language=en-US'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final List<dynamic> results = json.decode(response.body)['results'];
      // Return only YouTube trailers
      return results
          .where((v) => v['site'] == 'YouTube' && v['type'] == 'Trailer')
          .toList();
    }
    throw Exception('Failed to load videos for ID: $movieId');
  }

  Future<List<dynamic>> searchMovies(String query) async {
    final encodedQuery = Uri.encodeComponent(query);
    final response = await http.get(
      Uri.parse(
          '$_baseUrl/search/movie?query=$encodedQuery&language=en-US&page=1'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      return json.decode(response.body)['results'];
    }
    throw Exception('Search failed for query: $query');
  }

  Future<List<dynamic>> discoverMovies({String? genre, String? country, String? year, String? language}) async {
    final response = await http.get(
      Uri.parse(
        '$_baseUrl/discover/movie?language=en-US&page=1&sort_by=popularity.desc',
      ),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      return json.decode(response.body)['results'];
    }

    throw Exception('Failed to discover movies');
  }

}