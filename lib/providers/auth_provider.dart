import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/firebase_bootstrap.dart';

enum AuthStatus {
  loading,
  authenticated,
  guest,
  unauthenticated,
}

class AuthState {
  final AuthStatus status;
  final UserProfile? user;
  final bool firebaseReady;

  const AuthState({
    required this.status,
    this.user,
    required this.firebaseReady,
  });

  bool get isSignedIn =>
      status == AuthStatus.authenticated || status == AuthStatus.guest;

  bool get isCloudUser =>
      status == AuthStatus.authenticated && user != null && !user!.isGuest;

  AuthState copyWith({
    AuthStatus? status,
    UserProfile? user,
    bool clearUser = false,
    bool? firebaseReady,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      firebaseReady: firebaseReady ?? this.firebaseReady,
    );
  }
}

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

class AuthNotifier extends Notifier<AuthState> {
  static const String _guestModeKey = 'guest_mode_enabled';
  static const String _profileNameKey = 'profile_name';

  StreamSubscription<User?>? _authSub;

  @override
  AuthState build() {
    final service = ref.watch(authServiceProvider);
    final isReady = FirebaseBootstrap.isReady;

    if (isReady) {
      _authSub = service.authStateChanges().listen((firebaseUser) async {
        if (firebaseUser != null) {
          final profile = await service.buildProfileFromUser(firebaseUser);
          state = AuthState(
            status: AuthStatus.authenticated,
            user: profile,
            firebaseReady: true,
          );
        } else {
          final prefs = await SharedPreferences.getInstance();
          final guestEnabled = prefs.getBool(_guestModeKey) ?? false;
          if (guestEnabled) {
            final savedName = prefs.getString(_profileNameKey) ?? 'Guest';
            state = AuthState(
              status: AuthStatus.guest,
              user: UserProfile(
                uid: 'guest',
                name: savedName,
                isGuest: true,
              ),
              firebaseReady: true,
            );
          } else {
            state = const AuthState(
              status: AuthStatus.unauthenticated,
              firebaseReady: true,
            );
          }
        }
      });

      ref.onDispose(() {
        _authSub?.cancel();
      });

      final current = service.currentFirebaseUser;
      if (current != null) {
        Future.microtask(() async {
          final profile = await service.buildProfileFromUser(current);
          state = AuthState(
            status: AuthStatus.authenticated,
            user: profile,
            firebaseReady: true,
          );
        });
      } else {
        Future.microtask(_restoreLocalSession);
      }
    } else {
      Future.microtask(_restoreLocalSession);
    }

    return AuthState(
      status: AuthStatus.loading,
      firebaseReady: isReady,
    );
  }

  Future<void> _restoreLocalSession() async {
    final prefs = await SharedPreferences.getInstance();
    final guestEnabled = prefs.getBool(_guestModeKey) ?? false;

    if (state.status == AuthStatus.authenticated) return;

    if (guestEnabled) {
      final savedName = prefs.getString(_profileNameKey) ?? 'Guest';
      state = AuthState(
        status: AuthStatus.guest,
        user: UserProfile(
          uid: 'guest',
          name: savedName,
          isGuest: true,
        ),
        firebaseReady: FirebaseBootstrap.isReady,
      );
    } else {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        firebaseReady: FirebaseBootstrap.isReady,
      );
    }
  }

  Future<void> signIn({
    required String identifier,
    required String password,
  }) async {
    final service = ref.read(authServiceProvider);
    final profile = await service.signIn(
      identifier: identifier,
      password: password,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_guestModeKey, false);

    state = AuthState(
      status: AuthStatus.authenticated,
      user: profile,
      firebaseReady: FirebaseBootstrap.isReady,
    );
  }

  Future<void> signUp({
    required String name,
    required String identifier,
    required String password,
  }) async {
    final service = ref.read(authServiceProvider);
    final profile = await service.signUp(
      name: name,
      identifier: identifier,
      password: password,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_guestModeKey, false);

    state = AuthState(
      status: AuthStatus.authenticated,
      user: profile,
      firebaseReady: FirebaseBootstrap.isReady,
    );
  }

  Future<void> continueAsGuest({String? name}) async {
    final prefs = await SharedPreferences.getInstance();
    final guestName = (name != null && name.trim().isNotEmpty)
        ? name.trim()
        : (prefs.getString(_profileNameKey) ?? 'Guest');

    await prefs.setBool(_guestModeKey, true);
    await prefs.setString(_profileNameKey, guestName);

    state = AuthState(
      status: AuthStatus.guest,
      user: UserProfile(
        uid: 'guest',
        name: guestName,
        isGuest: true,
      ),
      firebaseReady: FirebaseBootstrap.isReady,
    );
  }

  Future<void> sendPasswordReset(String identifier) async {
    await ref.read(authServiceProvider).sendPasswordReset(identifier);
  }

  void updateDisplayName(String name) {
    final current = state.user;
    if (current == null) return;
    state = state.copyWith(user: current.copyWith(name: name));
  }

  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_guestModeKey, false);
    await ref.read(authServiceProvider).signOut();

    state = AuthState(
      status: AuthStatus.unauthenticated,
      firebaseReady: FirebaseBootstrap.isReady,
    );
  }
}
