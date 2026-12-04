import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:wasl/link_service.dart';

void main() {
  late FakeFirebaseFirestore db;
  late LinkService service;

  const specialistUid = 'specialist1';
  const specialistName = 'Test Specialist';
  const specialistEmail = 'specialist@test.com';

  const ownerUid = 'user1';
  const ownerEmail = 'user@test.com';

  setUp(() {
    db = FakeFirebaseFirestore();
    service = LinkService(db);
  });

  // Creates a test account in the fake users collection.
  Future<void> addAccount({
    required String role,
    String uid = ownerUid,
    String email = ownerEmail,
    String name = 'Test User',
  }) async {
    await db.collection('users').doc(uid).set({
      'email': email,
      'name': name,
      'role': role,
    });
  }

  // Calls the actual method under test.
  Future<LinkRequestResult> sendRequest(String email) {
    return service.send(
      email: email,
      specialistUid: specialistUid,
      specialistName: specialistName,
    );
  }

  group('LinkService.send()', () {

    // TC1: Email does not exist.
    test('TC1 - Email does not exist', () async {
      final result = await sendRequest('missing@test.com');

      expect(result, LinkRequestResult.accountNotFound);

      final links = await db.collection('links').get();
      expect(links.docs, isEmpty);
    });

    // TC2: Email exists; incorrect account role.
    test('TC2 - Email exists but role is not user', () async {
      await addAccount(
        role: 'specialist',
        uid: specialistUid,
        email: specialistEmail,
        name: specialistName,
      );

      final result = await sendRequest(specialistEmail);

      expect(result, LinkRequestResult.notOwner);

      final links = await db.collection('links').get();
      expect(links.docs, isEmpty);
    });

    // TC3: User account exists; matching link exists.
    test('TC3 - Matching link already exists', () async {
      await addAccount(role: 'owner');

      await db.collection('links').doc('existingLink').set({
        'specialistUid': specialistUid,
        'ownerUid': ownerUid,
        'status': 'pending',
      });

      final result = await sendRequest(ownerEmail);

      expect(result, LinkRequestResult.alreadyRequested);

      final links = await db.collection('links').get();
      expect(links.docs, hasLength(1));
      expect(links.docs.single.id, 'existingLink');
      expect(links.docs.single.data()['status'], 'pending');
    });

    // TC4: Valid user; no existing link.
    test('TC4 - Valid user and no existing link', () async {
      await addAccount(role: 'owner');

      final result = await sendRequest(ownerEmail);

      expect(result, LinkRequestResult.sent);

      final links = await db.collection('links').get();
      expect(links.docs, hasLength(1));

      final link = links.docs.single.data();

      expect(link['specialistUid'], specialistUid);
      expect(link['specialistName'], specialistName);
      expect(link['ownerUid'], ownerUid);
      expect(link['ownerName'], 'Test User');
      expect(link['status'], 'pending');
      expect(link['hiddenWords'], isEmpty);
      expect(link['createdAt'], isNotNull);
    });

  });



  group('LinkService.respondToLinkRequest()', () {

  const linkId = 'link1';

  // Creates a pending linking request in Fake Firestore.
  Future<void> addPendingRequest() async {
    await db.collection('links').doc(linkId).set({
      'specialistUid': specialistUid,
      'specialistName': specialistName,
      'ownerUid': ownerUid,
      'ownerName': 'Test User',
      'status': 'pending',
      'hiddenWords': [],
    });
  }

  // TC1: Accept a pending linking request.
  test('TC1 - Accept a pending linking request', () async {
    await addPendingRequest();

    await service.respondToLinkRequest(
      linkId: linkId,
      accept: true,
    );

    final link = await db.collection('links').doc(linkId).get();

    expect(link.data()?['status'], 'accepted');
  });

  // TC2: Reject a pending linking request.
  test('TC2 - Reject a pending linking request', () async {
    await addPendingRequest();

    await service.respondToLinkRequest(
      linkId: linkId,
      accept: false,
    );

    final link = await db.collection('links').doc(linkId).get();

    expect(link.data()?['status'], 'rejected');
  });
  test('TC-05: Resend linking request after rejection', () async {
  // Arrange
  await db.collection('users').doc('user1').set({
    'email': 'user@test.com',
    'name': 'Test User',
    'role': 'owner',
  });

  await db.collection('links').doc('link1').set({
    'specialistUid': 'specialist1',
    'specialistName': 'Test Specialist',
    'ownerUid': 'user1',
    'ownerName': 'Test User',
    'status': 'rejected',
    'hiddenWords': [],
  });

  final result = await service.send(
    email: 'user@test.com',
    specialistUid: 'specialist1',
    specialistName: 'Test Specialist',
  );

  expect(result, LinkRequestResult.sent);

  final links = await db.collection('links').get();

  expect(links.docs.length, 2);

  final pendingLinks = links.docs.where(
    (doc) => doc.data()['status'] == 'pending',
  );

  expect(pendingLinks.length, 1);
  expect(pendingLinks.first.data()['ownerUid'], 'user1');
  expect(pendingLinks.first.data()['specialistUid'], 'specialist1');

  final oldRequest =
      await db.collection('links').doc('link1').get();

  expect(oldRequest.data()!['status'], 'rejected');
});

});
}