# Movie App

A Flutter-based movie application that allows users to browse, search, rate, and manage their favorite movies using data fetched from the TMDB API. The application integrates Firebase services for authentication, cloud storage, and database management.

## Features

### Authentication

The app supports three authentication methods using Firebase Authentication:

* Email & Password Login/Register
* Google Sign-In
* Phone Number Authentication

### Movie Features

* Browse popular and trending movies
* Search movies by title
* View movie details and ratings
* Rate movies
* View rating history in profile
* Add and remove favorite movies
* Favorites tab for quick access to saved movies
* Personalized movie recommendations

### User Profile

* Upload profile picture from device gallery
* View rating history
* Manage account information
* Switch between Light Theme and Dark Theme

### Animations

* Explicit animations implemented using a carousel slider
* Recommended movies carousel automatically changes every 3 seconds

## APIs Used

### TMDB API

Used to fetch:

* Popular movies
* Trending movies
* Movie details
* Ratings and related movie information

## Firebase Services Used

* Firebase Authentication
* Cloud Firestore
* Firebase Storage
* Firebase Core

Firebase is used for:

* User authentication
* Storing user data
* Saving favorites and ratings
* Profile image storage

## Packages Used

```yaml
provider: ^6.1.1
shared_preferences: ^2.2.2
intl: ^0.18.1
firebase_core: ^4.7.0
firebase_auth: ^6.4.0
firebase_storage: ^13.0.0
cloud_firestore: ^6.3.0
image_picker: ^1.0.7
google_sign_in: ^6.2.1
http: ^1.6.0
```

## State Management

Provider package is used for state management throughout the application.

## Local Storage

Shared Preferences is used to:

* Store theme preferences
* Maintain user settings locally

## Notes

* TMDB API is used as the primary source of movie data.
* Firebase handles authentication, database operations, and storage.
* Admin login is implemented using built-in credentials as required by project specifications.
* The application follows Flutter's modern UI design practices and responsive layouts.

## Getting Started

1. Clone the repository

```bash
git clone https://github.com/your-username/movie_app.git
```

2. Install dependencies

```bash
flutter pub get
```

3. Configure Firebase

* Create a Firebase project
* Add Android configuration files
* Enable Authentication methods
* Configure Firestore Database
* Configure Firebase Storage

4. Run the application

```bash
flutter run
```
