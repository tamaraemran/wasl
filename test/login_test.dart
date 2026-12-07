import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wasl/auth_service.dart';

class _FakeCred extends Fake implements UserCredential {}

class FakeAuth extends Fake implements FirebaseAuth {
  int calls = 0;
  static const registeredEmail = 'user@test.com';
  static const correctPassword = 'Pass123';

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    calls++;
    if (email == registeredEmail && password == correctPassword) {
      return _FakeCred();
    }
    throw FirebaseAuthException(code: 'invalid-credential');
  }
}

const msgEmpty = 'يرجى إدخال البريد الإلكتروني وكلمة المرور.';
const msgFormat = 'يرجى إدخال بريد إلكتروني صحيح.';

void main() {
  late FakeAuth auth;
  late AuthService service;

  setUp(() {
    auth = FakeAuth();
    service = AuthService(auth, FakeFirebaseFirestore());
  });

  group('login() - BCC', () {
    // TC-01 (Base): registered email + correct password -> login succeeds
    test('TC-01 registered email + correct password', () async {
      await service.login(
        email: FakeAuth.registeredEmail,
        password: FakeAuth.correctPassword,
      );
      expect(auth.calls, 1);
    });

    // TC-02: empty email + correct password -> empty-fields message
    test('TC-02 empty email + correct password', () async {
      await expectLater(
        service.login(email: '', password: FakeAuth.correctPassword),
        throwsA(isA<AuthValidationException>()
            .having((e) => e.message, 'message', msgEmpty)),
      );
      expect(auth.calls, 0);
    });

    // TC-03: unregistered email + any password -> Firebase rejects
    test('TC-03 unregistered email + any password', () async {
      await expectLater(
        service.login(
            email: 'nobody@test.com', password: FakeAuth.correctPassword),
        throwsA(isA<FirebaseAuthException>()
            .having((e) => e.code, 'code', 'invalid-credential')),
      );
      expect(auth.calls, 1);
    });

    // TC-04: invalid email format + correct password -> invalid-email message
    test('TC-04 invalid email format + correct password', () async {
      await expectLater(
        service.login(email: 'user@', password: FakeAuth.correctPassword),
        throwsA(isA<AuthValidationException>()
            .having((e) => e.message, 'message', msgFormat)),
      );
      expect(auth.calls, 0);
    });

    // TC-05: registered email + incorrect password -> Firebase rejects
    test('TC-05 registered email + incorrect password', () async {
      await expectLater(
        service.login(
            email: FakeAuth.registeredEmail, password: 'wrongpass'),
        throwsA(isA<FirebaseAuthException>()
            .having((e) => e.code, 'code', 'invalid-credential')),
      );
      expect(auth.calls, 1);
    });

    // TC-06: registered email + empty password -> empty-fields message
    test('TC-06 registered email + empty password', () async {
      await expectLater(
        service.login(email: FakeAuth.registeredEmail, password: ''),
        throwsA(isA<AuthValidationException>()
            .having((e) => e.message, 'message', msgEmpty)),
      );
      expect(auth.calls, 0);
    });
  });
}