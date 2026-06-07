import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _userNameKey = 'lexlonnn_user_name';
const _onboardingKey = 'lexlonnn_onboarding_complete';

/// Manages the user's name and onboarding state.
class UserProvider extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userNameKey);
  }

  /// Sets the user's name and marks onboarding as complete.
  Future<void> setName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userNameKey, name);
    await prefs.setBool(_onboardingKey, true);
    state = AsyncData(name);
  }

  /// Clears the user's name (for testing or reset purposes).
  Future<void> clearName() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userNameKey);
    await prefs.remove(_onboardingKey);
    state = const AsyncData(null);
  }
}

final userProvider = AsyncNotifierProvider<UserProvider, String?>(() {
  return UserProvider();
});
