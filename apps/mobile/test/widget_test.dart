import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:travel_buddy/models.dart';
import 'package:travel_buddy/theme.dart';
import 'package:travel_buddy/trip_screen.dart';

void main() {
  test('formats a day the same way as the website', () {
    expect(formatDay('2026-11-06'), '6 Nov 2026');
    expect(formatSpan('2026-11-06', '2026-11-09'), '6 Nov – 9 Nov 2026');
    expect(nightsBetween('2026-11-06', '2026-11-09'), 3);
  });

  test('formats whole and fractional amounts', () {
    expect(formatMoney(120000, 'INR'), 'INR 1200');
    expect(formatMoney(150, 'INR'), 'INR 1.50');
  });

  testWidgets('a trip shows the day and the pocket', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: travelTheme(),
        home: TripView(
          detail: TripDetail(
            trip: TripSummary(
              id: '1',
              title: 'Lisbon weekend',
              destination: 'Lisbon',
              startDate: '2026-11-06',
              endDate: '2026-11-09',
              role: 'owner',
              hasCover: false,
            ),
            people: [Person(name: 'Ada Traveler', homeCity: 'Kolkata', role: 'owner')],
            stops: [Stop(day: '2026-11-07', startTime: null, title: 'Time Out Market', location: '', details: '')],
            tickets: const [],
            documents: const [],
            currency: 'INR',
            expenses: const [],
          ),
          day: '2026-11-07',
          onDay: (_) {},
          onBack: () {},
          onPocket: () {},
        ),
      ),
    );
    expect(find.text('Lisbon'), findsOneWidget);
    expect(find.text('Time Out Market'), findsOneWidget);
    expect(find.text('Tickets, papers, money'), findsOneWidget);
  });
}
