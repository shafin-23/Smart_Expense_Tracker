import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/firestore_repository.dart';
import 'auth_provider.dart';

class AppPreferences {
  final String profileName;
  final String currency;

  const AppPreferences({
    this.profileName = 'Guest',
    this.currency = 'BDT (৳)',
  });

  static const List<String> supportedCurrencies = [
    'BDT (৳)',
    'USD (\$)',
    'EUR (€)',
    'GBP (£)',
    'INR (₹)',
  ];

  String get currencySymbol {
    switch (currency) {
      case 'USD (\$)':
        return '\$';
      case 'EUR (€)':
        return '€';
      case 'GBP (£)':
        return '£';
      case 'INR (₹)':
        return '₹';
      case 'BDT (৳)':
      default:
        return '৳';
    }
  }

  AppPreferences copyWith({
    String? profileName,
    String? currency,
  }) {
    return AppPreferences(
      profileName: profileName ?? this.profileName,
      currency: currency ?? this.currency,
    );
  }
}

final appPreferencesProvider =
    NotifierProvider<AppPreferencesNotifier, AppPreferences>(
  AppPreferencesNotifier.new,
);

class AppPreferencesNotifier extends Notifier<AppPreferences> {
  @override
  AppPreferences build() {
    final authState = ref.watch(authProvider);
    final initialName = authState.user?.name ?? 'Guest';

    Future.microtask(() => _loadPreferences(authState));

    return AppPreferences(profileName: initialName);
  }

  Future<void> _loadPreferences(AuthState authState) async {
    final prefs = await SharedPreferences.getInstance();
    var name = authState.user?.name ?? prefs.getString('profile_name') ?? 'Guest';
    var currency = prefs.getString('currency') ?? 'BDT (৳)';

    if (authState.isCloudUser) {
      try {
        final cloudProfile =
            await FirestoreRepository().getUserProfile(authState.user!.uid);
        if (cloudProfile != null) {
          final cloudName = (cloudProfile['name'] as String?)?.trim();
          final cloudCurrency = cloudProfile['currency'] as String?;
          if (cloudName != null && cloudName.isNotEmpty) {
            name = cloudName;
          }
          if (cloudCurrency != null &&
              AppPreferences.supportedCurrencies.contains(cloudCurrency)) {
            currency = cloudCurrency;
          }
        }
      } catch (_) {
        // Offline fallback uses cached SharedPreferences values.
      }
    }

    state = AppPreferences(
      profileName: name,
      currency: currency,
    );
  }

  Future<void> updateProfileName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile_name', trimmed);

    final authState = ref.read(authProvider);
    if (authState.isCloudUser) {
      await FirestoreRepository().updateUserPreferences(
        uid: authState.user!.uid,
        name: trimmed,
      );
    }

    ref.read(authProvider.notifier).updateDisplayName(trimmed);
    state = state.copyWith(profileName: trimmed);
  }

  Future<void> updateCurrency(String currency) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currency', currency);

    final authState = ref.read(authProvider);
    if (authState.isCloudUser) {
      await FirestoreRepository().updateUserPreferences(
        uid: authState.user!.uid,
        currency: currency,
      );
    }

    state = state.copyWith(currency: currency);
  }
}
