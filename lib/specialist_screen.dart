import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_screen.dart';
import 'board_screen.dart';
import 'owner_specialists.dart';
import 'theme.dart';
import 'link_service.dart';

final _db = FirebaseFirestore.instance;

void soon(BuildContext context) => ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('هذه الميزة قريبًا'), duration: Duration(seconds: 1)));

Widget listRow({required Widget child, VoidCallback? onTap, bool hl = false}) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: hl ? const Color(0xFFF3EFFA) : cardBg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: child,
          ),
        ),
      ),
    );

class SpecialistHome extends StatefulWidget {
  final String uid;
  final Map<String, dynamic> me;
  const SpecialistHome({super.key, required this.uid, required this.me});
  @override
  State<SpecialistHome> createState() => _SpecialistHomeState();
}

class _SpecialistHomeState extends State<SpecialistHome> {
  int _tab = 0;
  String _q = '';

  @override
  Widget build(BuildContext context) {
    const titles = ['المستخدمون', 'لوحة الإدارة', 'الملاحظات', 'الحساب'];
    return Scaffold(
      backgroundColor: authBg,
      body: Column(children: [
        AuthBar(title: titles[_tab]),
        Expanded(child: [_users(), _soonTab(Icons.bar_chart_rounded, 'لوحة الإدارة'),
          _soonTab(Icons.sticky_note_2_outlined, 'الملاحظات'), _account()][_tab]),
        _nav(),
      ]),
    );
  }

  Widget _nav() {
    const items = [
      (Icons.groups_outlined, 'المستخدمون'),
      (Icons.bar_chart_rounded, 'لوحة الإدارة'),
      (Icons.sticky_note_2_outlined, 'الملاحظات'),
      (Icons.account_circle_outlined, 'الحساب'),
    ];
    return Container(
      color: cardBg,
      child: Row(children: [
        for (var i = 0; i < items.length; i++)
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _tab = i),
              child: Container(
                height: 54,
                decoration: BoxDecoration(
                  color: _tab == i ? const Color(0xFFF3EFFA) : null,
                  border: Border(top: BorderSide(color: _tab == i ? waslPurple : const Color(0xFFEDE8F3), width: 2)),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(items[i].$1, size: 20, color: _tab == i ? waslPurple : waslInk),
                  const SizedBox(height: 2),
                  Text(items[i].$2, style: TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w600,
                    color: _tab == i ? waslPurple : waslInk,
                  )),
                ]),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _soonTab(IconData icon, String t) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 62, height: 62,
            decoration: const BoxDecoration(color: lavender, shape: BoxShape.circle),
            child: Icon(icon, color: waslPurple, size: 30),
          ),
          const SizedBox(height: 12),
          Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: waslInk)),
          const SizedBox(height: 4),
          const Text('هذه الميزة قريبًا', style: TextStyle(fontSize: 14, color: muted)),
        ]),
      );

  Widget _account() => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          sectionCard(title: 'بيانات الأخصائي', tag: 'حساب أخصائي', children: [
            Row(children: [
              Expanded(child: readField('الاسم الكامل', widget.me['name'] ?? '')),
              const SizedBox(width: 12),
              Expanded(child: readField('اسم المستخدم', widget.me['username'] ?? '')),
            ]),
            const SizedBox(height: 12),
            readField('البريد الإلكتروني', widget.me['email'] ?? ''),
          ]),
          SizedBox(
            height: 44,
            child: TextButton(
              onPressed: () => FirebaseAuth.instance.signOut(),
              style: TextButton.styleFrom(
                backgroundColor: const Color(0xFFFBD5D5),
                foregroundColor: const Color(0xFFB3261E),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('تسجيل الخروج', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      );

  Widget _users() {
    return StreamBuilder<QuerySnapshot>(
      stream: _db.collection('links').where('specialistUid', isEqualTo: widget.uid).snapshots(),
      builder: (context, snap) {
        final all = snap.data?.docs ?? [];
        final linkedCount = all.where((d) => d['status'] == 'accepted').length;
        final docs = all.where((d) {
        final matchesSearch =
        (d['ownerName'] ?? '').toString().contains(_q);

       if (!matchesSearch) return false;

       if (d['status'] == 'rejected') {
       final hasNewerRequest = all.any((other) {
       if (other.id == d.id ||
           other['ownerUid'] != d['ownerUid']) {
         return false;
        }

       final currentTime = d['createdAt'] as Timestamp?;
       final otherTime = other['createdAt'] as Timestamp?;

       return otherTime != null &&
          (currentTime == null ||
              otherTime.compareTo(currentTime) > 0);
        });

      if (hasNewerRequest) return false;
    }

    return true;
    }).toList();

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('أهلًا ${widget.me['name'] ?? ''}',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: waslPurple)),
                  const SizedBox(height: 2),
                  Text(linkedCount == 0
                      ? 'لا يوجد مستخدمون مرتبطون بحسابك'
                      : 'لديك $linkedCount مستخدمين مرتبطين بحسابك',
                      style: const TextStyle(fontSize: 13, color: muted)),
                ]),
              ),
              SizedBox(
                height: 34,
                child: ElevatedButton.icon(
                  onPressed: () => _request(context),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('ربط حساب جديد'),
                ),
              ),
            ]),
            const SizedBox(height: 16),
            SizedBox(
              height: 40,
              child: TextField(
                onChanged: (v) => setState(() => _q = v.trim()),
                decoration: InputDecoration(
                  hintText: 'ابحث عن الحساب بالاسم',
                  hintStyle: const TextStyle(fontSize: 13, color: Color(0xFFA9A3B5)),
                  prefixIcon: const Icon(Icons.search_rounded, size: 18, color: muted),
                  contentPadding: EdgeInsets.zero,
                  fillColor: cardBg,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE6E1EC)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (all.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Text('اضغط «ربط حساب جديد» وأدخل بريد صاحب الحساب',
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: muted)),
              ),
           ...docs.map((d) {
           final accepted = d['status'] == 'accepted';
           final rejected = d['status'] == 'rejected';
           final name = d['ownerName'] ?? '';

           return listRow(
           onTap: accepted
           ? () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => UserPage(link: d.reference, name: name, ownerUid: d['ownerUid'])))
           : rejected
              ? () => _rejectedDialog(context, d.reference, name)
            : null,
                child: Row(children: [
                  avatar(name),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: waslInk)),
                      statusChip(d['status']),
                    ]),
                  ),
                  const Icon(Icons.chevron_left_rounded, color: waslInk),
                ]),
              );
            }),
          ],
        );
      },
    );
  }
    Future<void> _rejectedDialog(
    BuildContext context,
    DocumentReference link,
    String name,
  ) async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          'طلب ربط مرفوض',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: waslPurple,
          ),
        ),
        content: Text(
          'تم رفض طلب الربط مع $name. '
          'هل ترغب في الاحتفاظ بالطلب أو حذفه نهائيًا؟',
          style: const TextStyle(
            fontSize: 14,
            color: muted,
            height: 1.6,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'الاحتفاظ',
              style: TextStyle(color: waslPurple),
            ),
          ),
          TextButton(
            onPressed: () async {
              await link.delete();

              if (ctx.mounted) {
                Navigator.pop(ctx);
              }
            },
            style: TextButton.styleFrom(
              backgroundColor: const Color(0xFFFBD5D5),
              foregroundColor: const Color(0xFFB3261E),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'حذف نهائي',
              style: TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
  Future<void> _request(BuildContext context) async {
    final email = TextEditingController();
    String msg = '';
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
        Future<void> send() async {
          final result = await LinkService(_db).send(
    email: email.text,
    specialistUid: widget.uid,
    specialistName: widget.me['name'],
  );

  if (!ctx.mounted) return;

  switch (result) {
    case LinkRequestResult.accountNotFound:
      setD(() => msg = 'لا يوجد حساب بهذا البريد');
      return;

    case LinkRequestResult.notOwner:
      setD(() => msg = 'هذا الحساب ليس حساب مستخدم');
      return;

    case LinkRequestResult.alreadyRequested:
      setD(() => msg = 'تم إرسال طلب لهذا الحساب مسبقًا');
      return;

    case LinkRequestResult.sent:
      Navigator.pop(ctx);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم إرسال طلب الربط إلى صاحب الحساب'),
          ),
        );
      }
      return;
  }

        }

        return AlertDialog(
          backgroundColor: cardBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('ربط حساب جديد', style: TextStyle(fontWeight: FontWeight.w600, color: waslPurple)),
          content: SizedBox(
            width: 380,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('أدخل البريد الإلكتروني لصاحب الحساب، ويوصله الطلب ليوافق عليه.',
                  style: TextStyle(fontSize: 14, color: muted, height: 1.6)),
              const SizedBox(height: 14),
              TextField(
                controller: email,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.right,
                decoration: const InputDecoration(hintText: 'example@email.com'),
              ),
              if (msg.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(msg, style: const TextStyle(fontSize: 13, color: Color(0xFFC8453A))),
              ],
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            SizedBox(width: 140, child: PurpleButton(text: 'إرسال الطلب', onPressed: send)),
          ],
        );
      }),
    );
  }
}

class UserPage extends StatelessWidget {
  final DocumentReference link;
  final String name;
  final String ownerUid;
  const UserPage({super.key, required this.link, required this.name, required this.ownerUid});

  @override
  Widget build(BuildContext context) {
    Widget menu(String t, {VoidCallback? onTap}) => listRow(
          onTap: onTap ?? () => soon(context),
          child: Row(children: [
            Expanded(child: Text(t, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: waslInk))),
            const Icon(Icons.chevron_left_rounded, color: waslInk),
          ]),
        );
    return Scaffold(
      backgroundColor: authBg,
      body: Column(children: [
        AuthBar(title: 'واجهة المختص', onBack: () => Navigator.pop(context)),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(14)),
                child: Row(children: [
                  avatar(name, size: 46),
                  const SizedBox(width: 12),
                  Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: waslInk)),
                ]),
              ),
              const SizedBox(height: 14),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text('إدارة الحساب', style: TextStyle(fontSize: 12, color: muted)),
                    ),
                    menu('لوحة الإدارة'),
                    menu('الملاحظات المشتركة'),
                    menu('وضع التركيز', onTap: () => Navigator.push(context, MaterialPageRoute(
                        builder: (_) => FocusScreen(link: link, name: name)))),
                    menu('تعديل لوحة المستخدم'),
                    menu('تصدير تقرير التقدم'),
                  ]),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text('المختصون المرتبطون', style: TextStyle(fontSize: 12, color: muted)),
                    ),
                    StreamBuilder<QuerySnapshot>(
                      stream: _db.collection('links').where('ownerUid', isEqualTo: ownerUid).snapshots(),
                      builder: (context, snap) {
                        final docs = (snap.data?.docs ?? []).where((d) => d['status'] == 'accepted').toList();
                        final me = FirebaseAuth.instance.currentUser!.uid;
                        return Column(children: docs.map((d) {
                          final n = d['specialistName'] ?? '';
                          return listRow(
                            child: Row(children: [
                              avatar(n, size: 34),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(d['specialistUid'] == me ? '$n · أنت' : n,
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: waslInk)),
                              ),
                            ]),
                          );
                        }).toList());
                      },
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      height: 42,
                      child: TextButton(
                        onPressed: () async {
                          await link.delete();
                          if (context.mounted) Navigator.pop(context);
                        },
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xFFFBD5D5),
                          foregroundColor: const Color(0xFFB3261E),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('إلغاء ربطي بهذا الحساب', style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ]),
                ),
              ]),
            ],
          ),
        ),
      ]),
    );
  }
}

class FocusScreen extends StatelessWidget {
  final DocumentReference link;
  final String name;
  const FocusScreen({super.key, required this.link, required this.name});

  @override
  Widget build(BuildContext context) {
    final sections = <(String, List<String>)>[
      ('الرئيسية', {for (final w in homeBoard) if (w != null && !w.isFolder) w.label}.toList()),
      for (final p in pages.values)
        (p.$1, {for (final w in p.$2.take(36)) if (w != null) w.label}.toList()),
    ];
    return Scaffold(
      backgroundColor: authBg,
      body: Column(children: [
        AuthBar(title: 'وضع التركيز', onBack: () => Navigator.pop(context)),
        Expanded(
          child: StreamBuilder<DocumentSnapshot>(
            stream: link.snapshots(),
            builder: (context, snap) {
              final data = snap.data?.data() as Map<String, dynamic>?;
              if (data == null) return const Center(child: CircularProgressIndicator());
              final hidden = List<String>.from(data['hiddenWords'] ?? []);
              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('وضع التركيز · $name',
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: waslPurple)),
                        const SizedBox(height: 2),
                        Text(hidden.isEmpty
                            ? 'اضغط على أي كلمة لإخفائها من لوحة المستخدم'
                            : 'مخفي الآن ${hidden.length} كلمة من لوحة المستخدم',
                            style: const TextStyle(fontSize: 13, color: muted)),
                      ]),
                    ),
                    if (hidden.isNotEmpty)
                      SizedBox(
                        width: 170,
                        child: PurpleButton(
                          text: 'إظهار كل الكلمات',
                          onPressed: () => link.update({'hiddenWords': []}),
                        ),
                      ),
                  ]),
                  for (final s in sections) ...[
                    const SizedBox(height: 20),
                    Text(s.$1, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: waslInk)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: s.$2.map((w) {
                        final off = hidden.contains(w);
                        return InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => link.update({
                            'hiddenWords': off ? FieldValue.arrayRemove([w]) : FieldValue.arrayUnion([w]),
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: off ? const Color(0xFFEDEAF1) : cardBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: off ? const Color(0xFFD5D0E0) : const Color(0xFFE3DEEE)),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(off ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                  size: 16, color: off ? muted : waslPurple),
                              const SizedBox(width: 6),
                              Text(w, style: TextStyle(
                                fontSize: 14,
                                color: off ? muted : waslInk,
                                decoration: off ? TextDecoration.lineThrough : null,
                              )),
                            ]),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ]),
    );
  }
}
