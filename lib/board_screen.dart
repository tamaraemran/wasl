import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'theme.dart';
import 'owner_specialists.dart';

class Word {
  final String label, en, t;
  final String? folder;
  const Word(this.label, this.en, this.t, [this.folder]);
  bool get isFolder => folder != null;
}

Word W(String l, String en, String t) => Word(l, en, t);
Word F(String l, String en, String folder) => Word(l, en, 'f', folder);

const typeColors = {
  'p': Color(0xFFE8894A), // أشخاص وضمائر
  'v': Color(0xFFCF4E91), // أفعال
  'g': Color(0xFF4FA85C), // أماكن وحروف
  'a': Color(0xFF4C8FCB), // صفات
  's': Color(0xFFD9574A), // اجتماعي
  'q': Color(0xFF3B3448), // أسئلة
  'n': Color(0xFFC9973A), // أشياء
  'f': waslPurple, // مجلدات
};
const cellBg = Color(0xFFFFFDF9);
const folderBg = Color(0xFFEEE8F7);
const cols = 9, rows = 5;

final coreRow = <Word?>[
  W('أبغى', 'want', 'v'), W('ما أبغى', 'no', 'v'), W('كمان', 'more', 'a'),
  W('خلاص', 'finish', 'a'), W('زين', 'good', 'a'), W('خايس', 'bad', 'a'),
  W('ساعدني', 'help', 'v'), W('أحب', 'like', 'v'), W('لا', 'no', 's'),
];

List<Word?> page(List<Word?> words) =>
    [...words, ...List<Word?>.filled(36 - words.length, null), ...coreRow];

final homeBoard = <Word?>[
  W('أنا', 'I', 'p'), W('أنت', 'you', 'p'), W('أبغى', 'want', 'v'), W('ما أبغى', 'no', 'v'), W('أحب', 'like', 'v'), W('وين', 'where', 'q'), W('إيش', 'what', 'q'), W('مين', 'who', 'q'), W('وقّف', 'stop', 's'),
  W('هو', 'he', 'p'), W('هي', 'she', 'p'), W('أروح', 'go', 'v'), W('آكل', 'eat', 'v'), W('أشرب', 'drink', 'v'), W('في', 'in', 'g'), W('على', 'on', 'g'), W('زين', 'good', 'a'), W('كمان', 'more', 'a'),
  W('هذا', 'this', 'p'), W('أحتاج', 'need', 'v'), W('ألعب', 'play', 'v'), W('أشوف', 'see', 'v'), W('أسوي', 'make', 'v'), W('فوق', 'up', 'g'), W('تحت', 'down', 'g'), W('خايس', 'bad', 'a'), W('خلاص', 'finish', 'a'),
  F('مشاعر', 'feelings', 'feel'), F('ناس', 'people', 'people'), F('سوالف', 'talk', 'chat'), W('ساعدني', 'help', 'v'), W('أفتح', 'open', 'v'), W('مع', 'with', 'g'), W('من', 'from', 'g'), W('كبير', 'big', 'a'), W('صغير', 'small', 'a'),
  F('أكل', 'food', 'food'), F('أشياء', 'objects', 'things'), F('أماكن', 'places', 'places'), F('أفعال', 'actions', 'actions'), F('وصف', 'adjective', 'describe'), F('مناسبات', 'party', 'occasions'), F('أسئلة', 'question', 'questions'), null, null,
];

final pages = <String, (String, List<Word?>)>{
  'food': ('أكل', page([
    W('موية', 'water', 'n'), W('حليب', 'milk', 'n'), W('عصير', 'juice', 'n'), W('تمر', 'dates', 'n'), W('رز', 'rice', 'n'), W('دجاج', 'chicken', 'n'), W('خبز', 'bread', 'n'), W('بيض', 'egg', 'n'), W('جبن', 'cheese', 'n'),
    W('تفاح', 'apple', 'n'), W('موز', 'banana', 'n'), W('جزر', 'carrot', 'n'), W('سمك', 'fish', 'n'), W('بيتزا', 'pizza', 'n'), W('برقر', 'hamburger', 'n'), W('شوربة', 'soup', 'n'), W('سلطة', 'salad', 'n'), W('بطاطس', 'chips', 'n'),
    W('بسكوت', 'biscuit', 'n'), W('أوريو', 'cookie', 'n'), W('شوكولاتة', 'chocolate', 'n'), W('آيسكريم', 'ice cream', 'n'), W('كيك', 'cake', 'n'), W('فشار', 'popcorn', 'n'),
  ])),
  'occasions': ('مناسبات', page([
    W('اليوم الوطني', 'flag', 'n'), W('يوم التأسيس', 'castle', 'n'), W('رمضان', 'moon', 'n'), W('العيد', 'party', 'n'), W('عيدية', 'money', 'n'), W('فطور', 'breakfast', 'n'), W('مسجد', 'mosque', 'g'), W('أصلّي', 'pray', 'v'), W('هدية', 'gift', 'n'),
    W('ثوب', 'tunic', 'n'), W('شماغ', 'scarf', 'n'), W('عباية', 'dress', 'n'), W('حجاب', 'headscarf', 'n'), W('نقاب', 'veil', 'n'), W('قهوة', 'coffee', 'n'), W('بخور', 'incense', 'n'), W('عمرة', 'pilgrimage', 'n'), W('زواج', 'wedding', 'n'),
    W('مبروك', 'congratulations', 's'), W('عيدكم مبارك', 'celebrate', 's'),
  ])),
  'feel': ('مشاعر', page([W('فرحان', 'happy', 'a'), W('زعلان', 'sad', 'a'), W('معصب', 'angry', 'a'), W('خايف', 'scared', 'a'), W('تعبان', 'tired', 'a'), W('مستحي', 'shy', 'a'), W('متضايق', 'bored', 'a'), W('يعورني', 'pain', 'a'), W('أحبك', 'love', 'v')])),
  'people': ('ناس', page([W('ماما', 'mother', 'p'), W('بابا', 'father', 'p'), W('أخوي', 'brother', 'p'), W('أختي', 'sister', 'p'), W('جدتي', 'grandmother', 'p'), W('جدي', 'grandfather', 'p'), W('المعلمة', 'teacher', 'p'), W('صاحبي', 'friend', 'p'), W('الدكتور', 'doctor', 'p')])),
  'chat': ('سوالف', page([W('السلام عليكم', 'hello', 's'), W('هلا', 'hi', 's'), W('مع السلامة', 'goodbye', 's'), W('شكرًا', 'thank you', 's'), W('لو سمحت', 'please', 's'), W('آسف', 'sorry', 's'), W('إن شاء الله', 'god willing', 's'), W('الحمدلله', 'praise', 's'), W('كيفك؟', 'how', 'q')])),
  'things': ('أشياء', page([W('لعبة', 'toy', 'n'), W('كورة', 'ball', 'n'), W('آيباد', 'tablet', 'n'), W('تلفزيون', 'television', 'n'), W('كتاب', 'book', 'n'), W('قلم', 'pencil', 'n'), W('شنطة', 'bag', 'n'), W('جوال', 'mobile phone', 'n'), W('كرسي', 'chair', 'n')])),
  'places': ('أماكن', page([W('البيت', 'house', 'g'), W('المدرسة', 'school', 'g'), W('الحمام', 'toilet', 'g'), W('المسجد', 'mosque', 'g'), W('الحديقة', 'park', 'g'), W('البحر', 'beach', 'g'), W('المول', 'shopping center', 'g'), W('المستشفى', 'hospital', 'g'), W('السيارة', 'car', 'g')])),
  'actions': ('أفعال', page([W('أنام', 'sleep', 'v'), W('أغسل', 'wash', 'v'), W('ألبس', 'dress', 'v'), W('أركض', 'run', 'v'), W('أجلس', 'sit', 'v'), W('أرسم', 'draw', 'v'), W('أقرأ', 'read', 'v'), W('أسمع', 'listen', 'v'), W('أتكلم', 'speak', 'v')])),
  'describe': ('وصف', page([W('أحمر', 'red', 'a'), W('أزرق', 'blue', 'a'), W('أخضر', 'green', 'a'), W('أصفر', 'yellow', 'a'), W('حار', 'hot', 'a'), W('بارد', 'cold', 'a'), W('سريع', 'fast', 'a'), W('بطيء', 'slow', 'a'), W('حلو', 'beautiful', 'a')])),
  'questions': ('أسئلة', page([W('وين؟', 'where', 'q'), W('إيش؟', 'what', 'q'), W('مين؟', 'who', 'q'), W('متى؟', 'when', 'q')])),
};

final List<String> kWords = {
  for (final w in [...homeBoard, for (final p in pages.values) ...p.$2])
    if (w != null && !w.isFolder) w.label
}.toList();

final Map<String, String> _imgCache = {};

const boardBg = Color(0xFFEEE9E1);
const barCream = Color(0xFFFBF8F1);

class _Corner extends CustomPainter {
  final Color color;
  _Corner(this.color);
  @override
  void paint(Canvas c, Size s) {
    c.drawPath(Path()..moveTo(0, 0)..lineTo(s.width, 0)..lineTo(0, s.height)..close(), Paint()..color = color);
  }
  @override
  bool shouldRepaint(covariant _Corner o) => o.color != color;
}

class BoardScreen extends StatefulWidget {
  final String uid;
  final String name;
  final FirebaseFirestore? db;
  const BoardScreen({super.key, required this.uid, required this.name, this.db});
  @override
  State<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends State<BoardScreen> {
  String _page = 'home';
  final List<Word> _msg = [];

  @override
  void initState() {
    super.initState();
    final ens = {
      for (final w in [...homeBoard, for (final p in pages.values) ...p.$2])
        if (w != null) w.en
    };
    for (final en in ens) {
      _fetch(en);
    }
  }

  Future<void> _fetch(String en) async {
    if (_imgCache.containsKey(en)) return;
    try {
      final r = await http.get(Uri.parse(
          'https://api.arasaac.org/api/pictograms/en/bestsearch/${Uri.encodeComponent(en)}'));
      if (r.statusCode != 200) return;
      final list = jsonDecode(r.body) as List;
      if (list.isEmpty) return;
      final id = list.first['_id'];
      _imgCache[en] = 'https://static.arasaac.org/pictograms/$id/${id}_300.png';
      if (mounted) setState(() {});
    } catch (_) {}
  }

  void _soon() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('هذه الميزة قريبًا'), duration: Duration(seconds: 1)));
  }

  void _tap(Word w) {
    if (w.isFolder) {
      setState(() => _page = w.folder!);
      return;
    }
    setState(() => _msg.add(w));
  }

  void _openAccounts() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => OwnerSpecialists(uid: widget.uid)));
  }

  @override
  Widget build(BuildContext context) {
    final items = _page == 'home' ? homeBoard : pages[_page]!.$2;
    final title = _page == 'home' ? 'الرئيسية' : pages[_page]!.$1;
    return StreamBuilder<QuerySnapshot>(
    stream: (widget.db ?? FirebaseFirestore.instance)
      .collection('links')
      .where('ownerUid', isEqualTo: widget.uid)
      .snapshots(),
      builder: (context, snap) {
        final hidden = <String>{};
        var linked = 0;
        for (final d in snap.data?.docs ?? []) {
          final data = d.data() as Map<String, dynamic>;
          if (data['status'] == 'accepted') {
            linked++;
            hidden.addAll(List<String>.from(data['hiddenWords'] ?? []));
          }
        }
        return Scaffold(
          backgroundColor: boardBg,
          body: SafeArea(
            child: Column(
              children: [
                _messageBar(),
                _titleStrip(title, hidden.isNotEmpty),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: _grid(items, hidden),
                  ),
                ),
                _bottomBar(linked),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _messageBar() {
    return Container(
      height: 96,
      color: barCream,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: _soon,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: _msg.map((w) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: SizedBox(
                    width: 62,
                    child: Column(children: [
                      Expanded(child: _img(w.en)),
                      Text(w.label, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: waslInk)),
                    ]),
                  ),
                )).toList(),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: waslPurple,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() { if (_msg.isNotEmpty) _msg.removeLast(); }),
              onLongPress: () => setState(() => _msg.clear()),
              child: const SizedBox(
                width: 64, height: 54,
                child: Icon(Icons.backspace_outlined, color: Colors.white, size: 24),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _titleStrip(String title, bool focus) {
    return InkWell(
      onTap: _page == 'home' ? null : () => setState(() => _page = 'home'),
      child: Container(
        height: 38,
        color: waslPurple,
        alignment: Alignment.center,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.home_rounded, color: Colors.white, size: 18),
          const SizedBox(width: 6),
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
          if (focus) ...[
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(99)),
              child: const Text('وضع التركيز', style: TextStyle(color: Colors.white, fontSize: 11)),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _bottomBar(int linked) {
    Widget tab(IconData i, VoidCallback onTap) => Expanded(
          child: Material(
            color: waslPurple,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(height: 46, child: Icon(i, color: Colors.white, size: 22)),
            ),
          ),
        );
    return Row(children: [
      tab(Icons.grid_view_rounded, _soon),
      tab(Icons.keyboard_alt_outlined, _soon),
      tab(Icons.home_rounded, () => setState(() => _page = 'home')),
      tab(Icons.edit_outlined, _soon),
      tab(Icons.settings_rounded, () => _openOptions(linked)),
    ]);
  }

  void _openOptions(int linked) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'الخيارات',
      barrierColor: Colors.transparent,
      pageBuilder: (ctx, a1, a2) {
        Widget section(String t) => Container(
              width: double.infinity,
              color: const Color(0xFFECEAF0),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: Text(t, style: const TextStyle(fontSize: 12, color: Color(0xFF8A8494))),
            );
        Widget row(String label, {String value = '', VoidCallback? onTap, bool hl = false}) => Material(
              color: hl ? const Color(0xFFF3EFFA) : const Color(0xFFFFFEFB),
              child: InkWell(
                onTap: onTap ?? _soon,
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: Color(0xFFEFEBF3))),
                  ),
                  child: Row(children: [
                    Expanded(child: Text(label, style: const TextStyle(fontSize: 15, color: waslInk))),
                    if (value.isNotEmpty)
                      Text(value, style: const TextStyle(fontSize: 13, color: Color(0xFF8A8494))),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_left_rounded, size: 18, color: Color(0xFF8A8494)),
                  ]),
                ),
              ),
            );
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 50),
              child: Material(
                elevation: 10,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: SizedBox(
                  width: 300,
                  height: 470,
                  child: Column(children: [
                    Container(
                      height: 44,
                      color: waslPurple,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(children: [
                        const SizedBox(width: 44),
                        const Expanded(
                          child: Text('الخيارات', textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded, color: Colors.white, size: 20),
                        ),
                      ]),
                    ),
                    Expanded(
                      child: ListView(padding: EdgeInsets.zero, children: [
                        Container(
                          color: const Color(0xFFECEAF0),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: InkWell(
                            onTap: _soon,
                            child: const Column(children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: Color(0xFF4FA85C),
                                child: Icon(Icons.help_outline_rounded, color: Colors.white, size: 20),
                              ),
                              SizedBox(height: 6),
                              Text('مساعدة', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: waslInk)),
                            ]),
                          ),
                        ),
                        section('المستخدمون'),
                        row('المستخدم', value: widget.name),
                        row('لوحة الاستخدام', value: 'للمشاهدة'),
                        row('الحسابات',
                            value: linked == 0 ? 'لا يوجد أخصائي مرتبط' : '$linked أخصائي مرتبط',
                            hl: true,
                            onTap: () { Navigator.pop(ctx); _openAccounts(); }),
                        section('خيارات ${widget.name}'),
                        row('المظهر'),
                        row('المفردات'),
                        row('الكلام واللغة'),
                        row('التصريفات'),
                        row('التنبؤ'),
                        section('عام'),
                        row('تسجيل الخروج', onTap: () { Navigator.pop(ctx); FirebaseAuth.instance.signOut(); }),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _grid(List<Word?> items, Set<String> hidden) {
    return LayoutBuilder(builder: (context, c) {
      const gap = 6.0;
      final cw = (c.maxWidth - gap * (cols - 1)) / cols;
      final ch = (c.maxHeight - gap * (rows - 1)) / rows;
      return GridView.count(
        crossAxisCount: cols,
        mainAxisSpacing: gap,
        crossAxisSpacing: gap,
        childAspectRatio: cw / ch,
        physics: const NeverScrollableScrollPhysics(),
        children: items.map((w) {
          if (w == null || hidden.contains(w.label)) return const SizedBox();
          return _cell(w, ch);
        }).toList(),
      );
    });
  }

  Widget _cell(Word w, double h) {
    final color = typeColors[w.t]!;
    return Material(
      color: w.isFolder ? folderBg : cellBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: color, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _tap(w),
        child: Stack(children: [
          if (w.isFolder)
            Positioned(
              top: 0, left: 6,
              child: Container(
                width: 40, height: 6,
                decoration: const BoxDecoration(
                  color: waslPurple,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(3)),
                ),
              ),
            )
          else
            Positioned(top: 0, left: 0, child: CustomPaint(size: const Size(14, 14), painter: _Corner(color))),
          Padding(
            padding: const EdgeInsets.all(6),
            child: Column(children: [
              Text(
                w.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: (h * 0.13).clamp(11, 18),
                  fontWeight: FontWeight.w700,
                  color: waslInk,
                ),
              ),
              const SizedBox(height: 4),
              Expanded(child: _img(w.en)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _img(String en) {
    final url = _imgCache[en];
    if (url == null) {
      return const Icon(Icons.image_outlined, color: Color(0xFFD5D0E0));
    }
    return Image.network(url, fit: BoxFit.contain);
  }
}
