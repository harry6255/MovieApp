class AppConstants {
  static const String appName = 'MovieBox';
  static const String appVersion = '1.0.0';
  
  // API Constants (for future use)
  static const String apiKey = 'fd2056e736b8c77ecd601567648bff33';
  static const String baseUrl = 'https://api.themoviedb.org/3';
  static const String imageBaseUrl = 'https://image.tmdb.org/t/p/w500';
  static const String backdropBaseUrl = 'https://image.tmdb.org/t/p/w1280';
  
  // Route Names
  static const String splashRoute = '/splash';
  static const String homeRoute = '/home';
  static const String categoryRoute = '/category';
  static const String searchRoute = '/premium';
  static const String favoritesRoute = '/favorites';
  static const String downloadsRoute = '/downloads';
  static const String profileRoute = '/profile';
  static const String loginRoute = '/login';
  static const String registerRoute = '/register';
  
  // Asset Paths
  static const String appLogo = 'assets/icons/app_logo.png';
  static const String placeholderImage = 'assets/images/placeholder.png';
  
  // UI Constants
  static const double defaultPadding = 16.0;
  static const double smallPadding = 8.0;
  static const double largePadding = 24.0;
  static const double borderRadius = 12.0;
  static const double smallBorderRadius = 8.0;
  static const double largeBorderRadius = 16.0;
  
  // Animation Durations
  static const int splashDelay = 3;
  static const int animationDuration = 300;
  
  // Text Constants
  static const String nowPlaying = 'Now Playing';
  static const String popular = 'Popular';
  static const String upcoming = 'Upcoming';
  static const String topRated = 'Top Rated';
  static const String search = 'Search';
  static const String favorites = 'Favorites';
  static const String profile = 'Profile';
  static const String settings = 'Settings';
  static const String login = 'Login';
  static const String register = 'Register';
  static const String logout = 'Logout';
  static const String about = 'About';
  static const String privacy = 'Privacy Policy';
  static const String terms = 'Terms of Service';
  static const String contact = 'Contact Us';
  
  // Error Messages
  static const String noInternet = 'No internet connection';
  static const String somethingWentWrong = 'Something went wrong';
  static const String noDataFound = 'No data found';
  static const String pleaseTryAgain = 'Please try again';
  
  // Validation Messages
  static const String emailRequired = 'Email is required';
  static const String emailInvalid = 'Please enter a valid email';
  static const String passwordRequired = 'Password is required';
  static const String passwordTooShort = 'Password must be at least 6 characters';
  static const String nameRequired = 'Name is required';
  static const String phoneRequired = 'Phone number is required';
  static const String phoneInvalid = 'Please enter a valid phone number';

}
