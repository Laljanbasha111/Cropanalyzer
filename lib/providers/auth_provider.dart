import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../database/secure_storage_service.dart';
import '../services/firestore_service.dart';
import '../models/user_model.dart';

/// AuthProvider manages user authentication, session, and profile operations.
class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirestoreService _firestoreService = FirestoreService.instance;
  final SecureStorageService _secureStorage = SecureStorageService();

  bool _isLoading = false;
  String? _error;
  UserModel? _currentUser;
  User? _firebaseUser;
  bool _isEmailVerified = false;

  bool get isLoading => _isLoading;
  String? get error => _error;
  UserModel? get currentUser => _currentUser;
  User? get firebaseUser => _firebaseUser;
  bool get isAuthenticated => _firebaseUser != null;
  bool get isEmailVerified => _isEmailVerified;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Login with email and password.
  Future<void> login(String email, String password) async {
    _setLoading(true);
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      _firebaseUser = credential.user;
      await _saveUserToSecureStorage(_firebaseUser!);
      await fetchUserData();
      _isEmailVerified = _firebaseUser!.emailVerified;
      _error = null;
    } on FirebaseAuthException catch (e) {
      _handleFirebaseAuthError(e);
    } catch (e) {
      _handleError(e);
    } finally {
      _setLoading(false);
    }
  }

  /// Register a new user with email and password.
  Future<void> register(String email, String password, String name) async {
    _setLoading(true);
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      _firebaseUser = credential.user;
      await _firebaseUser!.updateDisplayName(name);
      await _firebaseUser!.reload();
      await sendEmailVerification();

      final userModel = UserModel(
        id: _firebaseUser!.uid,
        name: name,
        email: email,
        phone: '',
        role: UserRole.farmer,
        profileImageUrl: '',
        location: '',
        farmSize: 0.0,
        crops: const [],
        language: 'en',
        isVerified: false,
        isPremium: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await createUserDocument(userModel);
      await _saveUserToSecureStorage(_firebaseUser!);
      _currentUser = userModel;
      _error = null;
    } on FirebaseAuthException catch (e) {
      _handleFirebaseAuthError(e);
    } catch (e) {
      _handleError(e);
    } finally {
      _setLoading(false);
    }
  }

  /// Login with Google account.
  Future<void> loginWithGoogle() async {
    _setLoading(true);
    try {
      final googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        _setLoading(false);
        return;
      }
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final userCredential = await _auth.signInWithCredential(credential);
      _firebaseUser = userCredential.user;
      await _saveUserToSecureStorage(_firebaseUser!);
      await fetchUserData();
      _error = null;
    } on FirebaseAuthException catch (e) {
      _handleFirebaseAuthError(e);
    } catch (e) {
      _handleError(e);
    } finally {
      _setLoading(false);
    }
  }

  /// Login with phone number.
  Future<void> loginWithPhone(String phoneNumber) async {
    _setLoading(true);
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          await _auth.signInWithCredential(credential);
          _firebaseUser = _auth.currentUser;
          await _saveUserToSecureStorage(_firebaseUser!);
          await fetchUserData();
        },
        verificationFailed: (FirebaseAuthException e) {
          _handleFirebaseAuthError(e);
        },
        codeSent: (String verificationId, int? resendToken) {
          _secureStorage.write('verification_id', verificationId);
        },
        codeAutoRetrievalTimeout: (String verificationId) {},
      );
      _error = null;
    } catch (e) {
      _handleError(e);
    } finally {
      _setLoading(false);
    }
  }

  /// Verify OTP for phone authentication.
  Future<void> verifyOTP(String verificationId, String otp) async {
    _setLoading(true);
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: otp,
      );
      final userCredential = await _auth.signInWithCredential(credential);
      _firebaseUser = userCredential.user;
      await _saveUserToSecureStorage(_firebaseUser!);
      await fetchUserData();
      _error = null;
    } on FirebaseAuthException catch (e) {
      _handleFirebaseAuthError(e);
    } catch (e) {
      _handleError(e);
    } finally {
      _setLoading(false);
    }
  }

  /// Logout user.
  Future<void> logout() async {
    _setLoading(true);
    try {
      await _auth.signOut();
      await clearSession();
      _firebaseUser = null;
      _currentUser = null;
      _error = null;
    } catch (e) {
      _handleError(e);
    } finally {
      _setLoading(false);
    }
  }

  /// Delete user account.
  Future<void> deleteAccount() async {
    _setLoading(true);
    try {
      await _firebaseUser?.delete();
      await clearSession();
      _firebaseUser = null;
      _currentUser = null;
      _error = null;
    } on FirebaseAuthException catch (e) {
      _handleFirebaseAuthError(e);
    } catch (e) {
      _handleError(e);
    } finally {
      _setLoading(false);
    }
  }

  /// Send password reset email.
  Future<void> sendPasswordResetEmail(String email) async {
    _setLoading(true);
    try {
      await _auth.sendPasswordResetEmail(email: email);
      _error = null;
    } on FirebaseAuthException catch (e) {
      _handleFirebaseAuthError(e);
    } catch (e) {
      _handleError(e);
    } finally {
      _setLoading(false);
    }
  }

  /// Change password using reauthentication.
  Future<void> changePassword(String oldPassword, String newPassword) async {
    _setLoading(true);
    try {
      final user = _auth.currentUser;
      if (user == null || user.email == null) throw Exception('User not logged in');
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: oldPassword,
      );
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
      _error = null;
    } on FirebaseAuthException catch (e) {
      _handleFirebaseAuthError(e);
    } catch (e) {
      _handleError(e);
    } finally {
      _setLoading(false);
    }
  }

  /// Update password directly.
  Future<void> updatePassword(String newPassword) async {
    _setLoading(true);
    try {
      await _auth.currentUser?.updatePassword(newPassword);
      _error = null;
    } on FirebaseAuthException catch (e) {
      _handleFirebaseAuthError(e);
    } catch (e) {
      _handleError(e);
    } finally {
      _setLoading(false);
    }
  }

  /// Send email verification.
  Future<void> sendEmailVerification() async {
    try {
      final user = _auth.currentUser;
      if (user != null && !user.emailVerified) {
        await user.sendEmailVerification();
      }
    } catch (e) {
      _handleError(e);
    }
  }

  /// Check if email is verified.
  Future<void> checkEmailVerified() async {
    await _auth.currentUser?.reload();
    _isEmailVerified = _auth.currentUser?.emailVerified ?? false;
    notifyListeners();
  }

  /// Reload user data.
  Future<void> reloadUser() async {
    await _auth.currentUser?.reload();
    _firebaseUser = _auth.currentUser;
    notifyListeners();
  }

  /// Update Firebase profile.
  Future<void> updateProfile(String name, String? photoUrl) async {
    _setLoading(true);
    try {
      final user = _auth.currentUser;
      if (user != null) {
        await user.updateDisplayName(name);
        if (photoUrl != null) await user.updatePhotoURL(photoUrl);
        await user.reload();
        _firebaseUser = _auth.currentUser;
        await updateUserData({'name': name, 'profileImageUrl': photoUrl});
      }
      _error = null;
    } catch (e) {
      _handleError(e);
    } finally {
      _setLoading(false);
    }
  }

  /// Update Firestore user data.
  Future<void> updateUserData(Map<String, dynamic> data) async {
    if (_firebaseUser == null) return;
    await _firestoreService.updateDocument('users', _firebaseUser!.uid, data);
    await fetchUserData();
  }

  /// Fetch user data from Firestore.
  Future<void> fetchUserData() async {
    if (_firebaseUser == null) return;
    final doc = await _firestoreService.getDocument('users', _firebaseUser!.uid);
    if (doc.exists) {
      _currentUser = UserModel.fromMap(doc.data()!);
    }
    notifyListeners();
  }

  /// Create Firestore user document.
  Future<void> createUserDocument(UserModel user) async {
    await _firestoreService.setDocument('users', user.id, user.toMap());
  }

  /// Check authentication status.
  Future<void> checkAuthStatus() async {
    _firebaseUser = _auth.currentUser;
    if (_firebaseUser != null) {
      await fetchUserData();
      _isEmailVerified = _firebaseUser!.emailVerified;
    }
    notifyListeners();
  }

  /// Auto-login from saved session.
  Future<void> autoLogin() async {
    final user = await _loadUserFromSecureStorage();
    if (user != null) {
      _firebaseUser = _auth.currentUser;
      await fetchUserData();
    }
  }

  /// Save session token.
  Future<void> saveSession() async {
    final token = await _firebaseUser?.getIdToken();
    if (token != null) {
      await _secureStorage.write('auth_token', token);
    }
  }

  /// Clear saved session.
  Future<void> clearSession() async {
    await _secureStorage.clear();
  }

  /// Helper: Set loading state.
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  /// Helper: Handle generic errors.
  void _handleError(dynamic error) {
    _error = error.toString();
    log('AuthProvider Error: $_error');
    _isLoading = false;
    notifyListeners();
  }

  /// Helper: Handle FirebaseAuth errors.
  void _handleFirebaseAuthError(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        _error = 'Invalid email address.';
        break;
      case 'user-disabled':
        _error = 'This account has been disabled.';
        break;
      case 'user-not-found':
        _error = 'No user found with this email.';
        break;
      case 'wrong-password':
        _error = 'Incorrect password.';
        break;
      case 'email-already-in-use':
        _error = 'Email already in use.';
        break;
      case 'weak-password':
        _error = 'Password is too weak.';
        break;
      case 'too-many-requests':
        _error = 'Too many attempts. Try again later.';
        break;
      default:
        _error = error.message ?? 'Authentication error occurred.';
    }
    log('FirebaseAuth Error: ${error.code} - $_error');
    _isLoading = false;
    notifyListeners();
  }

  /// Helper: Save user to secure storage.
  Future<void> _saveUserToSecureStorage(User user) async {
    await _secureStorage.write('user_uid', user.uid);
    await _secureStorage.write('user_email', user.email ?? '');
  }

  /// Helper: Load user from secure storage.
  Future<User?> _loadUserFromSecureStorage() async {
    final uid = await _secureStorage.read('user_uid');
    if (uid != null) {
      _firebaseUser = _auth.currentUser;
      return _firebaseUser;
    }
    return null;
  }
}

