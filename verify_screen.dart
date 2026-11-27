import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'auth_screen.dart';
import 'theme.dart';

class VerifyScreen extends StatefulWidget {
  final VoidCallback onVerified;
  const VerifyScreen({super.key, required this.onVerified});
  @override
  State<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends State<VerifyScreen> {
  String _ok = '', _err = '';

  Future<void> _check() async {
    await FirebaseAuth.instance.currentUser!.reload();
    if (FirebaseAuth.instance.currentUser!.emailVerified) {
      widget.onVerified();
    } else {
      setState(() { _err = 'لم يتم التأكيد بعد، افتح الرابط المرسل إلى بريدك.'; _ok = ''; });
    }
  }

  Future<void> _resend() async {
    await FirebaseAuth.instance.currentUser!.sendEmailVerification();
    setState(() { _ok = 'أعدنا إرسال رابط التأكيد'; _err = ''; });
  }

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';
    return Scaffold(
      backgroundColor: authBg,
      body: Column(
        children: [
          AuthBar(title: 'تأكيد البريد', onBack: () => FirebaseAuth.instance.signOut()),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('تحقق من بريدك',
                        style: TextStyle(fontSize: 30, fontWeight: FontWeight.w600, color: waslPurple)),
                    const SizedBox(height: 6),
                    Text('أرسلنا رابط التأكيد إلى $email', style: const TextStyle(fontSize: 15, color: muted)),
                    AuthCard(width: 440, children: [
                      const SizedBox(height: 8),
                      Center(
                        child: Container(
                          width: 62, height: 62,
                          decoration: const BoxDecoration(color: lavender, shape: BoxShape.circle),
                          child: const Icon(Icons.mail_outline_rounded, color: waslPurple, size: 30),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text('افتح بريدك واضغط رابط التأكيد، وبعدها ارجع هنا وكمّل تجهيز الحساب.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 14, height: 1.8, color: muted)),
                      const SizedBox(height: 14),
                      if (_ok.isNotEmpty)
                        Text(_ok, textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 13, color: Color(0xFF3E8E55))),
                      if (_err.isNotEmpty)
                        Text(_err, textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 13, color: Color(0xFFC8453A))),
                      const SizedBox(height: 10),
                      PurpleButton(text: 'أكّدت، كمّل', onPressed: _check),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _resend,
                        child: const Text('أعد إرسال الرابط',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      ),
                    ]),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
