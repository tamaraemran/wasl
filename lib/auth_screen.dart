import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'theme.dart';

const authBg = Color(0xFFFBF8F1);
const cardBg = Color(0xFFFFFEFB);
const muted = Color(0xFF746E80);
const fieldBg = Color(0xFFF5F2FA);
const fieldBd = Color(0xFFDCD5EA);
const lavender = Color(0xFFF1ECF8);

class AuthBar extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;
  const AuthBar({super.key, required this.title, this.onBack});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      color: waslPurple,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Row(children: [
              const Text('وصل', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600)),
              const SizedBox(width: 8),
              Image.asset('assets/wasl-mark-white.png', height: 19),
            ]),
          ),
          Expanded(
            child: Text(title, textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
          ),
          SizedBox(
            width: 120,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: onBack == null
                  ? null
                  : IconButton(
                      onPressed: onBack,
                      color: Colors.white,
                      icon: const Icon(Icons.chevron_left_rounded, size: 28),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class AuthCard extends StatelessWidget {
  final List<Widget> children;
  final double width;
  const AuthCard({super.key, required this.children, this.width = 420});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 22),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x0F2A2340), blurRadius: 10, offset: Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }
}

class PurpleButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  const PurpleButton({super.key, required this.text, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(46),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        child: Text(text),
      ),
    );
  }
}

class _Field {
  final String key, label, hint;
  final bool password, ltr;
  const _Field(this.key, this.label, this.hint, {this.password = false, this.ltr = false});
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  String _screen = 'type';
  String _manager = 'self';
  final Map<String, TextEditingController> _c = {};
  final Set<String> _showPw = {};
  String _err = '', _ok = '';
  bool _loading = false;

  TextEditingController _ctl(String k) => _c.putIfAbsent(k, () => TextEditingController());
  String _v(String k) => _ctl(k).text.trim();

  void _go(String s) => setState(() {
        _screen = s;
        _err = '';
        _ok = '';
        for (final c in _c.values) {
          c.clear();
        }
      });

  bool _emailOk(String e) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e);

  String _authMsg(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'هذا البريد مستخدم في حساب آخر.';
      case 'invalid-email':
        return 'يرجى إدخال بريد إلكتروني صحيح.';
      case 'weak-password':
        return 'يجب أن تتكون كلمة المرور من 6 أحرف على الأقل.';
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
      default:
        return e.message ?? e.code;
    }
  }

  Future<void> _run(Future<void> Function() job) async {
    setState(() { _loading = true; _err = ''; _ok = ''; });
    try {
      await job();
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _err = _authMsg(e));
    } catch (e) {
      if (mounted) setState(() => _err = e.toString());
    }
    if (mounted) setState(() => _loading = false);
  }

  String? _validateSignup(bool spec) {
    final keys = spec ? ['name', 'user', 'email', 'pw', 'pw2'] : ['name', 'email', 'pw', 'pw2'];
    if (keys.any((k) => _v(k).isEmpty)) return 'يرجى تعبئة جميع الحقول.';
    if (!_emailOk(_v('email'))) return 'يرجى إدخال بريد إلكتروني صحيح.';
    if (_v('pw').length < 6) return 'يجب أن تتكون كلمة المرور من 6 أحرف على الأقل.';
    if (_v('pw') != _v('pw2')) return 'كلمتا المرور غير متطابقتين.';
    return null;
  }

  Future<void> _signup(bool spec) async {
    final bad = _validateSignup(spec);
    if (bad != null) return setState(() => _err = bad);
    await _run(() async {
      final cred = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: _v('email'), password: _v('pw'));
      await FirebaseFirestore.instance.collection('users').doc(cred.user!.uid).set({
        'name': _v('name'),
        'email': _v('email'),
        'role': spec ? 'specialist' : 'owner',
        if (spec) 'username': _v('user'),
        if (!spec) 'manager': _manager,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await cred.user!.sendEmailVerification();
    });
  }

  Future<void> _login() async {
    if (_v('id').isEmpty || _v('pw').isEmpty) {
      return setState(() => _err = 'يرجى إدخال البريد الإلكتروني وكلمة المرور.');
    }
    await _run(() async {
      var email = _v('id');
      if (!email.contains('@')) {
        final q = await FirebaseFirestore.instance.collection('users')
            .where('username', isEqualTo: email).limit(1).get();
        if (q.docs.isEmpty) throw FirebaseAuthException(code: 'user-not-found');
        email = q.docs.first['email'];
      }
      await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: _v('pw'));
    });
  }

  Future<void> _forgot() async {
    if (!_emailOk(_v('email'))) return setState(() => _err = 'يرجى إدخال بريد إلكتروني صحيح.');
    await _run(() async {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: _v('email'));
      if (mounted) setState(() => _ok = 'تم إرسال رابط إعادة التعيين إلى ${_v('email')}');
    });
  }

  @override
  Widget build(BuildContext context) {
    final cfg = {
      'type': ('اختيار نوع الحساب', 'كيف ستستخدم وصل؟', 'اختر نوع الحساب للمتابعة', null),
      'login': ('تسجيل الدخول', 'أهلًا بعودتك', 'سجّل الدخول للمتابعة', 'type'),
      'signup': ('إنشاء حساب', 'إنشاء حساب جديد', 'نرسل لك رابط تأكيد على بريدك الإلكتروني', 'type'),
      'spec': ('إنشاء حساب أخصائي', 'بيانات الأخصائي', 'أدخل بياناتك لإنشاء حساب جديد', 'type'),
      'forgot': ('نسيت كلمة المرور', 'نسيت كلمة المرور؟', 'أدخل بريدك الإلكتروني لإرسال رابط إعادة تعيين كلمة المرور', 'login'),
    }[_screen]!;
    final back = cfg.$4;
    return Scaffold(
      backgroundColor: authBg,
      body: Column(
        children: [
          AuthBar(title: cfg.$1, onBack: back == null ? null : () => _go(back)),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_screen == 'type') ...[
                      Image.asset('assets/wasl-mark.png', width: 200),
                      const SizedBox(height: 12),
                      const Text('وصل', style: TextStyle(fontSize: 40, fontWeight: FontWeight.w600, color: waslPurple, height: 1)),
                      const SizedBox(height: 22),
                    ],
                    Text(cfg.$2, style: TextStyle(
                      fontSize: 30, fontWeight: FontWeight.w600,
                      color: _screen == 'type' ? waslInk : waslPurple,
                    )),
                    const SizedBox(height: 6),
                    Text(cfg.$3, style: const TextStyle(fontSize: 15, color: muted)),
                    if (_screen == 'type') _typePicker() else _form(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _typePicker() {
    Widget card(String title, String sub, IconData icon, Color bd, Color bg, String to) {
      return InkWell(
        onTap: () => _go(to),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: 190,
          padding: const EdgeInsets.fromLTRB(12, 28, 12, 24),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: bd, width: 2),
          ),
          child: Column(children: [
            Container(
              width: 62, height: 62,
              decoration: const BoxDecoration(color: waslPurple, shape: BoxShape.circle),
              child: Icon(icon, color: Colors.white, size: 32),
            ),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: waslInk)),
            const SizedBox(height: 10),
            Text(sub, style: const TextStyle(fontSize: 13, color: muted)),
          ]),
        ),
      );
    }

    return Column(children: [
      const SizedBox(height: 28),
      Row(mainAxisSize: MainAxisSize.min, children: [
        card('مستخدم جديد', 'ابدأ التواصل والتعلم', Icons.chat_bubble_rounded,
            fieldBd, lavender, 'signup'),
        const SizedBox(width: 70),
        card('المختص', 'إدارة حسابات المستخدمين', Icons.medical_services_rounded,
          fieldBd, lavender, 'spec'),
      ]),
      const SizedBox(height: 44),
      TextButton(
        onPressed: () => _go('login'),
        child: const Text('لديك حساب بالفعل؟ سجّل الدخول',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      ),
    ]);
  }

  Widget _form() {
    final fields = <String, List<_Field>>{
      'login': [
        const _Field('id', 'البريد الإلكتروني أو اسم المستخدم', 'example@email.com', ltr: true),
        const _Field('pw', 'كلمة المرور', 'أدخل كلمة المرور', password: true),
      ],
      'signup': [
        const _Field('name', 'اسم المستخدم الظاهر', 'مثال: سارة'),
        const _Field('email', 'البريد الإلكتروني', 'example@email.com', ltr: true),
        const _Field('pw', 'كلمة المرور', '6 أحرف على الأقل', password: true),
        const _Field('pw2', 'تأكيد كلمة المرور', 'أعد إدخال كلمة المرور', password: true),
      ],
      'spec': [
        const _Field('name', 'الاسم الكامل', 'الاسم كما ترغب في ظهوره'),
        const _Field('user', 'اسم المستخدم', 'مثال: user123', ltr: true),
        const _Field('email', 'البريد الإلكتروني', 'example@email.com', ltr: true),
        const _Field('pw', 'كلمة المرور', 'أدخل كلمة المرور', password: true),
        const _Field('pw2', 'تأكيد كلمة المرور', 'أعد إدخال كلمة المرور', password: true),
      ],
      'forgot': [
        const _Field('email', 'البريد الإلكتروني', 'example@email.com', ltr: true),
      ],
    }[_screen]!;

    final btn = {
      'login': 'تسجيل الدخول',
      'signup': 'إنشاء الحساب',
      'spec': 'إنشاء الحساب',
      'forgot': 'إرسال رابط إعادة التعيين',
    }[_screen]!;

    final submit = {
      'login': _login,
      'signup': () => _signup(false),
      'spec': () => _signup(true),
      'forgot': _forgot,
    }[_screen]!;

    final link = {
  'login': ('ليس لديك حساب؟ أنشئ حسابًا', 'type'),
  'signup': ('لديك حساب بالفعل؟ سجّل الدخول', 'login'),
  'spec': ('لديك حساب بالفعل؟ سجّل الدخول', 'login'),
  'forgot': ('العودة إلى تسجيل الدخول', 'login'),
    }[_screen];

    final cardTitle = {'login': 'تسجيل الدخول', 'forgot': 'استعادة الحساب'}[_screen];

    return AuthCard(children: [
      if (_screen == 'signup') ...[
        const SizedBox(height: 6),
        const Text('من سيدير الحساب؟', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: waslPurple)),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _mgr('self', 'أنا المستخدم', 'أدير حسابي بنفسي', Icons.person_rounded)),
              const SizedBox(width: 12),
              Expanded(child: _mgr('guardian', 'مرافق أو ولي أمر', 'أدير الحساب لشخص آخر', Icons.people_rounded)),
            ],
          ),
        ),
        const SizedBox(height: 18),
      ],
      if (cardTitle != null) ...[
        Text(cardTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: waslPurple)),
        const SizedBox(height: 12),
      ],
      for (final f in fields) ...[_input(f), const SizedBox(height: 12)],
      if (_screen == 'login')
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: () => _go('forgot'),
            child: const Text('نسيت كلمة المرور؟', style: TextStyle(fontSize: 13)),
          ),
        ),
      if (_err.isNotEmpty)
        Text(_err, style: const TextStyle(fontSize: 13, color: Color(0xFFC8453A))),
      if (_ok.isNotEmpty)
        Text(_ok, style: const TextStyle(fontSize: 13, color: Color(0xFF3E8E55))),
      const SizedBox(height: 10),
      PurpleButton(text: _loading ? 'لحظة...' : btn, onPressed: _loading ? null : submit),
      if (link != null) ...[
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => _go(link.$2),
          child: Text(link.$1, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        ),
      ],
    ]);
  }

  Widget _mgr(String k, String title, String sub, IconData icon) {
    final on = _manager == k;
    return InkWell(
      onTap: () => setState(() => _manager = k),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: on ? lavender : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: on ? waslPurple : fieldBd, width: 2),
        ),
        child: Row(children: [
          Icon(icon, color: waslPurple, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: waslInk)),
              const SizedBox(height: 4),
              Text(sub, style: const TextStyle(fontSize: 12, color: muted)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _input(_Field f) {
    final hide = f.password && !_showPw.contains(f.key);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(f.label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: waslPurple)),
      const SizedBox(height: 6),
      SizedBox(
        height: 44,
        child: TextField(
          controller: _ctl(f.key),
          obscureText: hide,
          textAlign: TextAlign.right,
          textDirection: f.ltr ? TextDirection.ltr : TextDirection.rtl,
          style: const TextStyle(fontSize: 15),
          decoration: InputDecoration(
            hintText: f.hint,
            hintStyle: const TextStyle(color: Color(0xFFA9A3B5)),
            filled: true,
            fillColor: fieldBg,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: fieldBd),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: waslPurple, width: 1.5),
            ),
            suffixIcon: f.password
                ? IconButton(
                    color: waslPurple,
                    icon: Icon(hide ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                    onPressed: () => setState(() =>
                        _showPw.contains(f.key) ? _showPw.remove(f.key) : _showPw.add(f.key)),
                  )
                : null,
          ),
        ),
      ),
    ]);
  }
}
