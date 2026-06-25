import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final GoogleSignIn _googleSignIn = GoogleSignIn();

  static User? get currentUser => _auth.currentUser;

  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  static Future<bool> isLoggedIn() async {
    return _auth.currentUser != null;
  }

  static Future<String?> getUserName() async {
    return _auth.currentUser?.displayName;
  }

  static Future<String?> getUserEmail() async {
    return _auth.currentUser?.email;
  }

  static Future<String?> getUserId() async {
    return _auth.currentUser?.uid;
  }

  static Future<String?> getUserPhoneNumber() async {
    return _auth.currentUser?.phoneNumber;
  }

  static Future<void> logout() async {
    await _auth.signOut();
    await _googleSignIn.signOut();
  }

  // Google Sign In
  static Future<UserCredential?> signInWithGoogle() async {
    try {
      // Ensure Google Sign-In is signed out before starting
      await _googleSignIn.signOut();

      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        print('Google Sign In: User cancelled sign-in');
        return null;
      }

      print('Google Sign In: Got user - ${googleUser.email}');

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      print('Google Sign In: Got authentication tokens');

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      print('Google Sign In: Attempting to sign in with credential');
      final userCredential = await _auth.signInWithCredential(credential);
      print('Google Sign In: Successfully signed in');
      return userCredential;
    } catch (e) {
      print('Google Sign In Error: $e');
      print('Google Sign In Error Type: ${e.runtimeType}');
      return null;
    }
  }

  // Phone Authentication - Send OTP
  static Future<void> sendOTP(
    String phoneNumber,
    Function(String verificationId) onCodeSent,
    Function(String errorMessage) onError,
  ) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (PhoneAuthCredential credential) async {
        await _auth.signInWithCredential(credential);
      },
      verificationFailed: (FirebaseAuthException e) {
        onError(e.message ?? 'Verification failed');
      },
      codeSent: (String verificationId, int? resendToken) {
        onCodeSent(verificationId);
      },
      codeAutoRetrievalTimeout: (String verificationId) {},
      timeout: const Duration(seconds: 60),
    );
  }

  // Phone Authentication - Verify OTP
  static Future<UserCredential?> verifyOTP(
    String verificationId,
    String otpCode,
  ) async {
    try {
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: otpCode,
      );
      return await _auth.signInWithCredential(credential);
    } catch (e) {
      print('OTP Verification Error: $e');
      return null;
    }
  }
}
