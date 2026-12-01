import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_screen.dart';
import 'theme.dart';
import 'link_service.dart';

String statusText(String s) {
  if (s == 'pending') return 'بانتظار القبول';
  if (s == 'accepted') return 'مرتبط';
  return 'مرفوض';
}

Color statusColor(String s) {
  if (s == 'pending') return const Color(0xFFB7852E);
  if (s == 'accepted') return const Color(0xFF3E8E55);
  return const Color(0xFFC8453A);
}

Widget statusChip(String s) => Text(statusText(s),
    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: statusColor(s)));

const _avatarBgs = [Color(0xFFD7E8F7), Color(0xFFFBE3CF), Color(0xFFF8D9E0), Color(0xFFDDEFD9)];

Widget avatar(String name, {double size = 40}) => Container(
      width: size, height: size,
      decoration: BoxDecoration(
        color: _avatarBgs[name.hashCode.abs() % _avatarBgs.length],
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.person_outline_rounded, color: waslPurple, size: size * 0.5),
    );

Widget pill(String t) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: lavender, borderRadius: BorderRadius.circular(6)),
      child: Text(t, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: waslPurple)),
    );

Widget readField(String label, String value) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: waslPurple)),
        const SizedBox(height: 6),
        Container(
          height: 40,
          width: double.infinity,
          alignment: AlignmentDirectional.centerStart,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: fieldBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: fieldBd),
          ),
          child: Text(value.isEmpty ? '—' : value, style: const TextStyle(fontSize: 14, color: waslInk)),
        ),
      ],
    );

Widget sectionCard({required String title, String? tag, required List<Widget> children}) => Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: waslPurple)),
          ),
          if (tag != null) pill(tag),
        ]),
        const SizedBox(height: 14),
        ...children,
      ]),
    );

class OwnerSpecialists extends StatelessWidget {
  final String uid;
  const OwnerSpecialists({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    return Scaffold(
      backgroundColor: authBg,
      body: Column(children: [
        AuthBar(title: 'الحسابات', onBack: () => Navigator.pop(context)),
        Expanded(
          child: StreamBuilder<DocumentSnapshot>(
            stream: db.collection('users').doc(uid).snapshots(),
            builder: (context, us) {
              final me = us.data?.data() as Map<String, dynamic>? ?? {};
              return StreamBuilder<QuerySnapshot>(
                stream: db.collection('links').where('ownerUid', isEqualTo: uid).snapshots(),
                builder: (context, snap) {
                  final docs = snap.data?.docs ?? [];
                  final pending = docs.where((d) => d['status'] == 'pending').toList();
                  final linked = docs.where((d) => d['status'] == 'accepted').toList();
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          sectionCard(title: 'بيانات المستخدم', tag: 'حساب مستخدم', children: [
                            Row(children: [
                              Expanded(child: readField('الاسم الكامل', me['name'] ?? '')),
                              const SizedBox(width: 12),
                              Expanded(
                                child: readField('يدير الحساب',
                                    me['manager'] == 'guardian' ? 'المرافق أو ولي الأمر' : 'المستخدم نفسه'),
                              ),
                            ]),
                            const SizedBox(height: 12),
                            readField('البريد الإلكتروني', me['email'] ?? FirebaseAuth.instance.currentUser?.email ?? ''),
                          ]),
                          sectionCard(title: 'حساب الأخصائي', tag: 'اختياري', children: [
                            if (pending.isEmpty && linked.isEmpty)
                              const Text('لا يوجد أخصائي مرتبط', style: TextStyle(fontSize: 14, color: muted)),
                            ...pending.map((d) => _row(d, pending: true)),
                            ...linked.map((d) => _row(d, pending: false)),
                            const SizedBox(height: 10),
                            const Text(
                              'الأخصائي اختياري. إذا عندك أخصائي يتابعك، أعطه بريدك الإلكتروني، ويوصلك طلبه هنا لتوافق عليه.',
                              style: TextStyle(fontSize: 12, height: 1.6, color: muted),
                            ),
                          ]),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }

  Widget _row(QueryDocumentSnapshot d, {required bool pending}) {
    final name = d['specialistName'] ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: pending ? const Color(0xFFF3EFFA) : fieldBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: pending ? waslPurple : fieldBd),
      ),
      child: Row(children: [
        avatar(name, size: 36),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: waslInk)),
            Text(pending ? 'يطلب الربط بحسابك' : 'مرتبط',
                style: TextStyle(fontSize: 12, color: pending ? waslPurple : const Color(0xFF3E8E55))),
          ]),
        ),
        if (pending) ...[
          SizedBox(
            height: 34,
            child: ElevatedButton(
              onPressed: () async {
               await LinkService(d.reference.firestore).respondToLinkRequest(
               linkId: d.id,
               accept: true,
                );
               },
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(70, 34),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              child: const Text('قبول'),
            ),
          ),
          TextButton(
            onPressed: () async {
             await LinkService(d.reference.firestore).respondToLinkRequest(
             linkId: d.id,
             accept: false,
             );
             },
            style: TextButton.styleFrom(foregroundColor: muted),
            child: const Text('رفض'),
          ),
        ] else
          TextButton(
            onPressed: () => d.reference.delete(),
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFC8453A)),
            child: const Text('إلغاء الربط'),
          ),
      ]),
    );
  }
}
