
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth auth;
  final FirebaseFirestore db;

  AuthService(this.auth, this.db);

  bool isValidEmail(String e) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e);

  String? validateLogin({
    required String email,
    required String password,
  }) {
    if (email.isEmpty || password.isEmpty) {
      return 'يرجى إدخال البريد الإلكتروني وكلمة المرور.';
    }

    if (!isValidEmail(email)) {
      return 'يرجى إدخال بريد إلكتروني صحيح.';
    }

    return null;
  }

  String? validateSignup({
    required String name,
    required String email,
    required String password,
    required String confirmPassword,
  }) {
    if ([name, email, password, confirmPassword]
        .any((value) => value.isEmpty)) {
      return 'يرجى تعبئة جميع الحقول.';
    }

    if (!isValidEmail(email)) {
      return 'يرجى إدخال بريد إلكتروني صحيح.';
    }

    if (password.length < 6) {
      return 'يجب أن تتكون كلمة المرور من 6 أحرف على الأقل.';
    }

    if (password != confirmPassword) {
      return 'كلمتا المرور غير متطابقتين.';
    }

    return null;
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    email = email.trim();
    password = password.trim();

    final bad = validateLogin(
      email: email,
      password: password,
    );

    if (bad != null) {
      throw AuthValidationException(bad);
    }

    await auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signup({
    required String name,
    required String email,
    required String password,
    required String confirmPassword,
    required bool spec,
    required String manager,
  }) async {
    name = name.trim();
    email = email.trim();
    password = password.trim();
    confirmPassword = confirmPassword.trim();

    final bad = validateSignup(
      name: name,
      email: email,
      password: password,
      confirmPassword: confirmPassword,
    );

    if (bad != null) {
      throw AuthValidationException(bad);
    }

    final cred = await auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    await db.collection('users').doc(cred.user!.uid).set({
      'name': name,
      'email': email,
      'role': spec ? 'specialist' : 'owner',
      if (!spec) 'manager': manager,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await cred.user!.sendEmailVerification();
  }
}

class AuthValidationException implements Exception {
  final String message;

  AuthValidationException(this.message);

  @override
  String toString() => message;
}
