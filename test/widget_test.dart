import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campus_kart/src/app.dart';
import 'package:campus_kart/src/features/chat/presentation/providers/chat_providers.dart';
import 'package:campus_kart/src/features/chat/presentation/screens/chat_screen.dart';
import 'package:campus_kart/src/features/listings/presentation/screens/listing_detail_screen.dart';

void main() {
  testWidgets('CampusKart login, browse, watchlist, and messaging flow', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // Keep peer auto-reply deterministic in widget tests (no dangling timers)
          simulatePeerReplyProvider.overrideWith((ref) => false),
        ],
        child: const CampusKartApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Verify editorial Login screen elements (no demo bypass button)
    expect(find.text('CampusKart'), findsAtLeast(1));
    expect(find.text('BUEST Verified Student Marketplace'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Quick Demo Access (BUEST Student)'), findsNothing);

    // 2. Sign in via form fields using in-memory test AuthRepository
    final textFields = find.byType(TextFormField);
    await tester.enterText(textFields.at(0), '23ucs102@buest.edu.in');
    await tester.enterText(textFields.at(1), 'testpass123');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    // Verify Home & navigation dock loaded
    expect(find.text('Home'), findsAtLeast(1));
    expect(find.text('Chats'), findsAtLeast(1));
    expect(find.text('My List'), findsAtLeast(1));
    expect(find.text('Account'), findsAtLeast(1));

    // Verify realistic INR campus listing is displayed
    expect(
      find.text('Casio fx-991EX Classwiz Scientific Calculator'),
      findsOneWidget,
    );
    expect(find.text('₹950'), findsOneWidget);

    // 3. Scroll down to find a listing with no pre-seeded chat and open Listing Detail
    final studyLampFinder = find.text(
      'Wipro Garnet Rechargeable LED Study Lamp + Spike Guard',
    );
    await tester.scrollUntilVisible(
      studyLampFinder,
      250.0,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(studyLampFinder);
    await tester.pumpAndSettle();
    await tester.tap(studyLampFinder);
    await tester.pumpAndSettle();

    expect(find.text('Message Seller'), findsOneWidget);
    expect(find.text('Meetup Deal'), findsOneWidget);

    // 4. Tap Message Seller -> creates/opens real chat thread in MockChatRepository
    await tester.tap(find.text('Message Seller'));
    await tester.pumpAndSettle();

    expect(find.text('Kabir Mehta'), findsOneWidget);
    expect(find.text('View Item'), findsOneWidget);

    // Send a real message inside ChatScreen
    await tester.enterText(
      find.byType(TextField),
      'Can we meet at Block B Hostel Gate at 5 PM?',
    );
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();

    expect(
      find.text('Can we meet at Block B Hostel Gate at 5 PM?'),
      findsOneWidget,
    );

    // 5. Go back to Home and switch to Chats tab -> verify new thread appears in Inbox
    await tester.tap(
      find.descendant(
        of: find.byType(ChatScreen),
        matching: find.byIcon(Icons.arrow_back_rounded),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byType(ListingDetailScreen),
        matching: find.byIcon(Icons.arrow_back_rounded),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ListingDetailScreen), findsNothing);

    await tester.tap(find.text('Chats').first);
    await tester.pumpAndSettle();

    expect(find.text('Kabir Mehta'), findsAtLeast(1));
    expect(
      find.text('Can we meet at Block B Hostel Gate at 5 PM?'),
      findsOneWidget,
    );

    // 6. Switch to My List -> verify Active / Reserved / Sold tabs
    await tester.tap(find.text('My List').first);
    await tester.pumpAndSettle();

    expect(find.text('Active'), findsAtLeast(1));
    expect(find.text('Reserved'), findsOneWidget);
    expect(find.text('Sold'), findsOneWidget);

    await tester.tap(find.text('Reserved'));
    await tester.pumpAndSettle();
    expect(
      find.text('BUEST TechFest Official Navy Hoodie (Size L)'),
      findsOneWidget,
    );
  });
}
