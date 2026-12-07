import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reelcircle/core/enums.dart';
import 'package:reelcircle/widgets/episode_progress_ring.dart';
import 'package:reelcircle/widgets/mood_selector.dart';
import 'package:reelcircle/widgets/star_rating.dart';

// Widget tests for the custom components.
void main() {
  Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: Center(child: child)));

  testWidgets('StarRating reports the tapped star and clears on re-tap', (tester) async {
    var rating = 0;
    await tester.pumpWidget(StatefulBuilder(
      builder: (context, setState) => wrap(
        StarRating(rating: rating, size: 40, onChanged: (v) => setState(() => rating = v)),
      ),
    ));

    // Tap the 4th star.
    final topLeft = tester.getTopLeft(find.byType(StarRating));
    await tester.tapAt(topLeft + const Offset(40 * 3.5, 20));
    await tester.pumpAndSettle();
    expect(rating, 4);
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(4));

    // Tapping the same star again clears the rating.
    await tester.tapAt(topLeft + const Offset(40 * 3.5, 20));
    await tester.pumpAndSettle();
    expect(rating, 0);
  });

  testWidgets('read-only StarRating ignores taps', (tester) async {
    await tester.pumpWidget(wrap(const StarRating(rating: 3)));
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(3));
    expect(
      find.descendant(of: find.byType(StarRating), matching: find.byType(GestureDetector)),
      findsNothing,
    );
  });

  testWidgets('EpisodeProgressRing shows watched/total', (tester) async {
    await tester.pumpWidget(wrap(const EpisodeProgressRing(watched: 3, total: 10)));
    await tester.pumpAndSettle();
    expect(find.text('3/10'), findsOneWidget);
  });

  testWidgets('MoodSelector selects a mood and offers "Any"', (tester) async {
    Mood? selected = Mood.chill;
    await tester.pumpWidget(StatefulBuilder(
      builder: (context, setState) => wrap(
        MoodSelector(selected: selected, allowAny: true, onChanged: (m) => setState(() => selected = m)),
      ),
    ));
    await tester.tap(find.text('Scary'));
    await tester.pump();
    expect(selected, Mood.scary);
    await tester.tap(find.text('Any'));
    await tester.pump();
    expect(selected, isNull);
  });
}
