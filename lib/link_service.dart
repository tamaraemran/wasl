import 'package:cloud_firestore/cloud_firestore.dart';

enum LinkRequestResult {
  accountNotFound,
  notOwner,
  alreadyRequested,
  sent,
}

class LinkService {
  final FirebaseFirestore db;

  LinkService(this.db);

  Future<LinkRequestResult> send({
    required String email,
    required String specialistUid,
    required String specialistName,
  }) async {
    final e = email.trim();

    final found = await db
        .collection('users')
        .where('email', isEqualTo: e)
        .limit(1)
        .get();

    if (found.docs.isEmpty) {
      return LinkRequestResult.accountNotFound;
    }

    final owner = found.docs.first;

    if (owner['role'] != 'owner') {
      return LinkRequestResult.notOwner;
    }

    final exists = await db
        .collection('links')
        .where('specialistUid', isEqualTo: specialistUid)
        .where('ownerUid', isEqualTo: owner.id)
        .get();

    if (exists.docs.any((doc) =>
    doc.data()['status'] != 'rejected')) {
   return LinkRequestResult.alreadyRequested;
   }

    await db.collection('links').add({
      'specialistUid': specialistUid,
      'specialistName': specialistName,
      'ownerUid': owner.id,
      'ownerName': owner['name'],
      'status': 'pending',
      'hiddenWords': [],
      'createdAt': FieldValue.serverTimestamp(),
    });

    return LinkRequestResult.sent;
  }

  Future<void> respondToLinkRequest({
  required String linkId,
  required bool accept,
}) async {
  final String status;

  if (accept) {
    status = 'accepted';
  } else {
    status = 'rejected';
  }

  await db.collection('links').doc(linkId).update({
    'status': status,
  });
}
}