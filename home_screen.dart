import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'board_screen.dart';
import 'specialist_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, snap) {
        final me = snap.data?.data() as Map<String, dynamic>?;
        if (me == null) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (me['role'] == 'specialist') return SpecialistHome(uid: uid, me: me);
        return BoardScreen(uid: uid, name: me['name'] ?? '');
      },
    );
  }
}
