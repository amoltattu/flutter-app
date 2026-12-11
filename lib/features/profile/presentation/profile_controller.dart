import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/storage/app_storage.dart';
import '../domain/trader_profile.dart';

class ProfileUpdateResult {
  const ProfileUpdateResult.ok()
      : success = true,
        error = null;
  const ProfileUpdateResult.fail(this.error) : success = false;

  final bool success;
  final String? error;
}

/// Manages trader profile metadata and account sign-up state persisted across restarts.
class ProfileController extends ChangeNotifier {
  ProfileController(this._storage) {
    _load();
  }

  static const String _profileKey = 'trader_profile_v1';
  static const String _skippedKey = 'onboarding_skipped_v1';

  final AppStorage _storage;
  TraderProfile _profile = TraderProfile.defaultProfile;
  bool _hasSkippedSignUp = false;

  TraderProfile get profile => _profile;

  bool get shouldShowSignUp => !_profile.isRegistered && !_hasSkippedSignUp;

  void _load() {
    _hasSkippedSignUp = (_storage.getInt(_skippedKey) ?? 0) == 1;
    final raw = _storage.getString(_profileKey);
    if (raw == null || raw.isEmpty) {
      _persist();
      return;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _profile = TraderProfile.fromJson(decoded);
      }
    } catch (_) {
      _profile = TraderProfile.defaultProfile;
    }
  }

  Future<void> _persist() {
    return Future.wait([
      _storage.setString(_profileKey, jsonEncode(_profile.toJson())),
      _storage.setInt(_skippedKey, _hasSkippedSignUp ? 1 : 0),
    ]);
  }

  ProfileUpdateResult updateProfile({
    required String rawName,
    required String rawEmail,
  }) {
    final name = rawName.trim();
    final email = rawEmail.trim();
    final error = _validateNameAndEmail(name, email);
    if (error != null) {
      return ProfileUpdateResult.fail(error);
    }

    _profile = _profile.copyWith(name: name, email: email);
    _persist();
    notifyListeners();
    return const ProfileUpdateResult.ok();
  }

  ProfileUpdateResult signUp({
    required String rawName,
    required String rawEmail,
    required String rawPhone,
    required String rawPassword,
  }) {
    final name = rawName.trim();
    final email = rawEmail.trim();
    final phone = rawPhone.replaceAll(RegExp(r'[\s\-+]'), '');

    final basicError = _validateNameAndEmail(name, email);
    if (basicError != null) {
      return ProfileUpdateResult.fail(basicError);
    }
    if (!RegExp(r'^\d{10}$').hasMatch(phone)) {
      return const ProfileUpdateResult.fail(
        'Enter a valid 10-digit mobile number.',
      );
    }
    if (rawPassword.length < 6) {
      return const ProfileUpdateResult.fail(
        'Password must be at least 6 characters.',
      );
    }

    final suffix = (DateTime.now().millisecondsSinceEpoch % 9000 + 1000).toString();
    _profile = TraderProfile(
      name: name,
      clientId: 'PT-NSE-$suffix',
      email: email,
      phone: phone,
      isRegistered: true,
    );
    _hasSkippedSignUp = false;
    _persist();
    notifyListeners();
    return const ProfileUpdateResult.ok();
  }

  void continueAsDemoGuest() {
    _hasSkippedSignUp = true;
    _persist();
    notifyListeners();
  }

  void signOut() {
    _profile = TraderProfile.defaultProfile;
    _hasSkippedSignUp = false;
    _persist();
    notifyListeners();
  }

  String? _validateNameAndEmail(String name, String email) {
    if (name.isEmpty) {
      return 'Name cannot be empty.';
    }
    if (name.length > 40) {
      return 'Name must be 40 characters or fewer.';
    }
    if (email.isEmpty ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Enter a valid email address.';
    }
    return null;
  }
}
