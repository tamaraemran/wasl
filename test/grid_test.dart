
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wasl/board_screen.dart';

// Creates a fake Firestore database for testing.
Future<FakeFirebaseFirestore> makeDb({
  List<String> hidden = const [],
  String status = 'accepted',
  bool addLink = true,
}) async {
  final db = FakeFirebaseFirestore();

  if (addLink) {
    await db.collection('links').add({
      'ownerUid': 'owner1',
      'specialistUid': 'spec1',
      'status': status,
      'hiddenWords': hidden,
    });
  }

  return db;
}

// Displays the BoardScreen using the fake database.
Future<void> pumpBoard(
  WidgetTester tester,
  FakeFirebaseFirestore db,
) async {
  await tester.binding.setSurfaceSize(const Size(1024, 768));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    MaterialApp(
      home: BoardScreen(
        uid: 'owner1',
        name: 'ليان',
        db: db,
      ),
    ),
  );

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

// Opens the food page.
Future<void> openFoodPage(WidgetTester tester) async {
  await tester.tap(find.text('أكل').first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

// Counts empty cells in the communication board.
int emptyCells(WidgetTester tester) {
  final grid = tester.widget<GridView>(
    find.byType(GridView).first,
  );

  final children =
      (grid.childrenDelegate as SliverChildListDelegate).children;

  return children
      .whereType<SizedBox>()
      .where((item) => item.child == null)
      .length;
}

void main() {


  // _grid() Method Tests
  group('_grid() Tests', () {

    // TC-01: Verify that null words are displayed as empty spaces.
    testWidgets('TC-01: Null word displays empty space', (tester) async {
      final db = await makeDb();

      await pumpBoard(tester, db);
      await openFoodPage(tester);

      expect(find.text('موية'), findsOneWidget);
      expect(emptyCells(tester), 12);
    });

    // TC-02: Verify that hidden words are not displayed and their cells remain empty.
    testWidgets('TC-02: Hidden word displays empty space', (tester) async {
      final db = await makeDb(hidden: ['موية']);

      await pumpBoard(tester, db);
      await openFoodPage(tester);

      expect(find.text('موية'), findsNothing);
      expect(find.text('حليب'), findsOneWidget);
      expect(emptyCells(tester), 13);
    });

    // TC-03: Verify that visible words are displayed and clickable.
    testWidgets('TC-03: Visible word is displayed', (tester) async {
      final db = await makeDb();

      await pumpBoard(tester, db);
      await openFoodPage(tester);

      expect(find.text('موية'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('موية'),
          matching: find.byType(InkWell),
        ),
        findsWidgets,
      );

      expect(emptyCells(tester), 12);
    });
  });



  // build() Method Tests- Focus Mode
  group('build() Tests - Focus Mode', () {

    // TC-01: Verify that Focus Mode appears when an accepted link contains hidden words.
    testWidgets(
      'TC-01: Focus Mode appears when accepted link has hidden words',
      (tester) async {
        final db = await makeDb(hidden: ['حليب']);

        await pumpBoard(tester, db);
        await openFoodPage(tester);

        expect(find.text('وضع التركيز'), findsOneWidget);
        expect(find.text('حليب'), findsNothing);
      },
    );
    // TC-02: Verify that Focus Mode does not appear when no specialist link exists.
    testWidgets(
      'TC-02: Focus Mode does not appear when no link exists',
      (tester) async {
        final db = await makeDb(addLink: false);

        await pumpBoard(tester, db);
        await openFoodPage(tester);

        expect(find.text('وضع التركيز'), findsNothing);
        expect(find.text('حليب'), findsOneWidget);
      },
    );
    // TC-03: Verify that pending links do not activate Focus Mode or hide words.
    testWidgets(
      'TC-03: Focus Mode does not appear for pending link',
      (tester) async {
        final db = await makeDb(
          status: 'pending',
          hidden: ['حليب'],
        );

        await pumpBoard(tester, db);
        await openFoodPage(tester);

        expect(find.text('وضع التركيز'), findsNothing);
        expect(find.text('حليب'), findsOneWidget);
      },
    );
    // TC-04: Verify that Focus Mode does not appear when hidden words list is empty.
    testWidgets(
      'TC-04: Focus Mode does not appear when hidden words are empty',
      (tester) async {
        final db = await makeDb(hidden: []);

        await pumpBoard(tester, db);
        await openFoodPage(tester);

        expect(find.text('وضع التركيز'), findsNothing);
        expect(find.text('حليب'), findsOneWidget);
      },
    );
  });
}
