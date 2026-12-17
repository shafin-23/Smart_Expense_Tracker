import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_profile.dart';
import 'auth_identifier_helper.dart';
import 'firebase_bootstrap.dart';
import 'firestore_repository.dart';

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

class AuthService {
  AuthService({this.repository});

  final FirestoreRepository? repository;

  FirestoreRepository get _repo => repository ?? FirestoreRepository();

  FirebaseAuth get _auth => FirebaseAuth.instance;

  Stream<User?> authStateChanges() {
    if (!FirebaseBootstrap.isReady) {
      return const Stream<User?>.empty();
    }
    return _auth.authStateChanges();
  }

  User? get currentFirebaseUser =>
      FirebaseBootstrap.isReady ? _auth.currentUser : null;

  Future<UserProfile> buildProfileFromUser(User user) async {
    final isSynthetic = AuthIdentifierHelper.isSyntheticPhoneEmail(user.email);
    String? email = isSynthetic ? null : user.email;
    String? phone = isSynthetic
        ? AuthIdentifierHelper.extractPhoneFromSyntheticEmail(user.email)
        : user.phoneNumber;
    String name = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim()
        : (email?.split('@').first ?? phone ?? 'User');

    try {
      final profileData = await _repo.getUserProfile(user.uid);
      if (profileData != null) {
        final storedName = (profileData['name'] as String?)?.trim();
        if (storedName != null && storedName.isNotEmpty) {
          name = storedName;
        }
        email = (profileData['email'] as String?) ?? email;
        phone = (profileData['phone'] as String?) ?? phone;
      }
    } catch (_) {
      // Fall back to FirebaseAuth user metadata if offline.
    }

    return UserProfile(
      uid: user.uid,
      name: name,
      email: email,
      phone: phone,
      isGuest: false,
    );
  }

  Future<UserProfile> signUp({
    required String name,
    required String identifier,
    required String password,
  }) async {
    if (!FirebaseBootstrap.isReady) {
      throw const AuthException(
        'Cloud login requires Firebase setup. Run `flutterfire configure` or use Guest Mode.',
      );
    }

    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw const AuthException('Please enter your name.');
    }

    final isEmailInput = AuthIdentifierHelper.isEmail(identifier);
    final isPhoneInput = AuthIdentifierHelper.isPhone(identifier);
    if (!isEmailInput && !isPhoneInput) {
      throw const AuthException(
        'Please enter a valid email address or phone number.',
      );
    }

    final authEmail = AuthIdentifierHelper.toAuthEmail(identifier);
    final realEmail = isEmailInput ? identifier.trim().toLowerCase() : null;
    final normalizedPhone =
        isPhoneInput ? AuthIdentifierHelper.normalizePhone(identifier) : null;

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: authEmail,
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        throw const AuthException('Could not create account. Please try again.');
      }

      await user.updateDisplayName(trimmedName);

      await _repo.upsertUserProfile(
        uid: user.uid,
        name: trimmedName,
        email: realEmail,
        phone: normalizedPhone,
      );

      return UserProfile(
        uid: user.uid,
        name: trimmedName,
        email: realEmail,
        phone: normalizedPhone,
        isGuest: false,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseError(e, isPhone: isPhoneInput));
    }
  }

  Future<UserProfile> signIn({
    required String identifier,
    required String password,
  }) async {
    if (!FirebaseBootstrap.isReady) {
      throw const AuthException(
        'Cloud login requires Firebase setup. Run `flutterfire configure` or use Guest Mode.',
      );
    }

    final isPhoneInput = AuthIdentifierHelper.isPhone(identifier);
    final authEmail = AuthIdentifierHelper.toAuthEmail(identifier);

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: authEmail,
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        throw const AuthException('Sign-in failed. Please try again.');
      }

      return await buildProfileFromUser(user);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseError(e, isPhone: isPhoneInput));
    }
  }

  Future<void> sendPasswordReset(String identifier) async {
    if (!FirebaseBootstrap.isReady) {
      throw const AuthException(
        'Firebase is not configured yet.',
      );
    }

    final trimmed = identifier.trim();
    if (!AuthIdentifierHelper.isEmail(trimmed)) {
      throw const AuthException(
        'Password reset links can only be sent to a registered email address.',
      );
    }

    try {
      await _auth.sendPasswordResetEmail(email: trimmed.toLowerCase());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseError(e, isPhone: false));
    }
  }

  Future<void> signOut() async {
    if (FirebaseBootstrap.isReady) {
      await _auth.signOut();
    }
  }

  String _mapFirebaseError(FirebaseAuthException e, {required bool isPhone}) {
    switch (e.code) {
      case 'email-already-in-use':
        return isPhone
            ? 'An account with this phone number already exists.'
            : 'An account with this email already exists.';
      case 'invalid-email':
        return 'Please enter a valid email address or phone number.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return isPhone
            ? 'Incorrect phone number or password.'
            : 'Incorrect email or password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No internet connection. Check your network and try again.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
