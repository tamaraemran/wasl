
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:wasl/auth_service.dart';

// Simulate Firebase's response to an already registered email.
class SignupMockAuth extends MockFirebaseAuth {
  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (email == 'existing@test.com') {
      throw FirebaseAuthException(
        code: 'email-already-in-use',
      );
    }

    return super.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }
}

void main() {
  late MockFirebaseAuth auth;
  late FakeFirebaseFirestore db;
  late AuthService service;

  setUp(() {
    auth = SignupMockAuth();
    db = FakeFirebaseFirestore();
    service = AuthService(auth, db);
  });

  group('AuthService.signup()', () {

    // TC-01: Successful AAC user registration
    test('TC-01: Register a valid AAC user account', () async {
      await service.signup(
        name: 'Test User',
        email: 'user@test.com',
        password: 'Test123',
        confirmPassword: 'Test123',
        spec: false,
        manager: 'self',
      );

      expect(auth.currentUser, isNotNull);
      expect(auth.currentUser!.email, 'user@test.com');

      final user = await db
          .collection('users')
          .doc(auth.currentUser!.uid)
          .get();

      expect(user.exists, isTrue);
      expect(user.data()!['name'], 'Test User');
      expect(user.data()!['email'], 'user@test.com');
      expect(user.data()!['role'], 'owner');
      expect(user.data()!['manager'], 'self');
    });

    // TC-02: Empty name
    test('TC-02: Register with an empty name', () async {
      await expectLater(
        service.signup(
          name: '',
          email: 'user@test.com',
          password: 'Test123',
          confirmPassword: 'Test123',
          spec: false,
          manager: 'self',
        ),
        throwsA(
          isA<AuthValidationException>().having(
            (e) => e.message,
            'message',
            'يرجى تعبئة جميع الحقول.',
          ),
        ),
      );

      expect(auth.currentUser, isNull);
      expect(
        (await db.collection('users').get()).docs,
        isEmpty,
      );
    });

    // TC-03: Invalid email format
    test('TC-03: Register with an invalid email', () async {
      await expectLater(
        service.signup(
          name: 'Test User',
          email: 'usertest.com',
          password: 'Test123',
          confirmPassword: 'Test123',
          spec: false,
          manager: 'self',
        ),
        throwsA(
          isA<AuthValidationException>().having(
            (e) => e.message,
            'message',
            'يرجى إدخال بريد إلكتروني صحيح.',
          ),
        ),
      );

      expect(auth.currentUser, isNull);
      expect(
        (await db.collection('users').get()).docs,
        isEmpty,
      );
    });

    // TC-04: Already registered email
    test('TC-04: Register with an existing email', () async {
      await expectLater(
        service.signup(
          name: 'Test User',
          email: 'existing@test.com',
          password: 'Test123',
          confirmPassword: 'Test123',
          spec: false,
          manager: 'self',
        ),
        throwsA(
          isA<FirebaseAuthException>().having(
            (e) => e.code,
            'code',
            'email-already-in-use',
          ),
        ),
      );

      expect(auth.currentUser, isNull);
      expect(
        (await db.collection('users').get()).docs,
        isEmpty,
      );
    });

    // TC-05: Empty email
    test('TC-05: Register with an empty email', () async {
      await expectLater(
        service.signup(
          name: 'Test User',
          email: '',
          password: 'Test123',
          confirmPassword: 'Test123',
          spec: false,
          manager: 'self',
        ),
        throwsA(
          isA<AuthValidationException>().having(
            (e) => e.message,
            'message',
            'يرجى تعبئة جميع الحقول.',
          ),
        ),
      );

      expect(auth.currentUser, isNull);
      expect(
        (await db.collection('users').get()).docs,
        isEmpty,
      );
    });

    // TC-06: Password shorter than six characters
    test('TC-06: Register with a short password', () async {
      await expectLater(
        service.signup(
          name: 'Test User',
          email: 'user@test.com',
          password: '12345',
          confirmPassword: '12345',
          spec: false,
          manager: 'self',
        ),
        throwsA(
          isA<AuthValidationException>().having(
            (e) => e.message,
            'message',
            'يجب أن تتكون كلمة المرور من 6 أحرف على الأقل.',
          ),
        ),
      );

      expect(auth.currentUser, isNull);
      expect(
        (await db.collection('users').get()).docs,
        isEmpty,
      );
    });

    // TC-07: Empty password
    test('TC-07: Register with an empty password', () async {
      await expectLater(
        service.signup(
          name: 'Test User',
          email: 'user@test.com',
          password: '',
          confirmPassword: 'Test123',
          spec: false,
          manager: 'self',
        ),
        throwsA(
          isA<AuthValidationException>().having(
            (e) => e.message,
            'message',
            'يرجى تعبئة جميع الحقول.',
          ),
        ),
      );

      expect(auth.currentUser, isNull);
      expect(
        (await db.collection('users').get()).docs,
        isEmpty,
      );
    });

    // TC-08: Password mismatch
    test('TC-08: Register with mismatched passwords', () async {
      await expectLater(
        service.signup(
          name: 'Test User',
          email: 'user@test.com',
          password: 'Test123',
          confirmPassword: 'Test456',
          spec: false,
          manager: 'self',
        ),
        throwsA(
          isA<AuthValidationException>().having(
            (e) => e.message,
            'message',
            'كلمتا المرور غير متطابقتين.',
          ),
        ),
      );

      expect(auth.currentUser, isNull);
      expect(
        (await db.collection('users').get()).docs,
        isEmpty,
      );
    });

    // TC-09: Empty confirm password
    test('TC-09: Register with an empty confirm password', () async {
      await expectLater(
        service.signup(
          name: 'Test User',
          email: 'user@test.com',
          password: 'Test123',
          confirmPassword: '',
          spec: false,
          manager: 'self',
        ),
        throwsA(
          isA<AuthValidationException>().having(
            (e) => e.message,
            'message',
            'يرجى تعبئة جميع الحقول.',
          ),
        ),
      );

      expect(auth.currentUser, isNull);
      expect(
        (await db.collection('users').get()).docs,
        isEmpty,
      );
    });

    // TC-10: Successful specialist registration
    test('TC-10: Register a valid specialist account', () async {
      await service.signup(
        name: 'Test User',
        email: 'user@test.com',
        password: 'Test123',
        confirmPassword: 'Test123',
        spec: true,
        manager: 'self',
      );

      expect(auth.currentUser, isNotNull);
      expect(auth.currentUser!.email, 'user@test.com');

      final user = await db
          .collection('users')
          .doc(auth.currentUser!.uid)
          .get();

      expect(user.exists, isTrue);
      expect(user.data()!['name'], 'Test User');
      expect(user.data()!['email'], 'user@test.com');
      expect(user.data()!['role'], 'specialist');
      expect(user.data()!.containsKey('manager'), isFalse);
    });
  });
}
