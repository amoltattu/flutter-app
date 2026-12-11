import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_trade/core/storage/app_storage.dart';
import 'package:pulse_trade/features/profile/domain/trader_profile.dart';
import 'package:pulse_trade/features/profile/presentation/profile_controller.dart';

void main() {
  group('ProfileController', () {
    test('seeds default profile, validates edits, and persists across restarts', () {
      final storage = InMemoryStorage();
      final controller = ProfileController(storage);

      expect(controller.profile.name, TraderProfile.defaultProfile.name);
      expect(controller.profile.initials, 'DT');

      expect(
        controller.updateProfile(rawName: '  ', rawEmail: 'a@b.com').success,
        isFalse,
      );
      expect(
        controller.updateProfile(rawName: 'Amol', rawEmail: 'invalid').success,
        isFalse,
      );

      final ok = controller.updateProfile(
        rawName: 'Amol Tattu',
        rawEmail: 'amol@example.com',
      );
      expect(ok.success, isTrue);
      expect(controller.profile.initials, 'AT');

      // Simulate restart
      final restored = ProfileController(storage);
      expect(restored.profile.name, 'Amol Tattu');
      expect(restored.profile.email, 'amol@example.com');
    });

    test('validates sign-up fields, persists registered account, and signs out', () {
      final storage = InMemoryStorage();
      final controller = ProfileController(storage);
      expect(controller.profile.isRegistered, isFalse);
      expect(controller.shouldShowSignUp, isTrue);

      expect(
        controller
            .signUp(
              rawName: 'Amol',
              rawEmail: 'amol@example.com',
              rawPhone: '123',
              rawPassword: 'password1',
            )
            .success,
        isFalse,
      );
      expect(
        controller
            .signUp(
              rawName: 'Amol',
              rawEmail: 'amol@example.com',
              rawPhone: '9876543210',
              rawPassword: '123',
            )
            .success,
        isFalse,
      );

      final res = controller.signUp(
        rawName: 'Amol Tattu',
        rawEmail: 'amol@example.com',
        rawPhone: '9876543210',
        rawPassword: 'secret123',
      );
      expect(res.success, isTrue);
      expect(controller.profile.isRegistered, isTrue);
      expect(controller.shouldShowSignUp, isFalse);
      expect(controller.profile.phone, '9876543210');

      final restored = ProfileController(storage);
      expect(restored.profile.isRegistered, isTrue);
      expect(restored.shouldShowSignUp, isFalse);
      expect(restored.profile.name, 'Amol Tattu');

      restored.signOut();
      expect(restored.profile.isRegistered, isFalse);
      expect(restored.shouldShowSignUp, isTrue);
      expect(restored.profile.name, TraderProfile.defaultProfile.name);

      restored.continueAsDemoGuest();
      expect(restored.shouldShowSignUp, isFalse);
    });
  });
}
