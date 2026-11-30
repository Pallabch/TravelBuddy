import 'package:material_ui/material_ui.dart';
import 'package:travel_buddy/api.dart';
import 'package:travel_buddy/models.dart';
import 'package:travel_buddy/sign_in_screen.dart';
import 'package:travel_buddy/theme.dart';
import 'package:travel_buddy/trip_screen.dart';
import 'package:travel_buddy/trips_screen.dart';

void main() {
  runApp(const PreviewApp());
}

class PreviewApp extends StatelessWidget {
  const PreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Travel Buddy',
      debugShowCheckedModeBanner: false,
      theme: travelTheme(),
      home: const _SignInThenTrips(),
    );
  }
}

class _SignInThenTrips extends StatelessWidget {
  const _SignInThenTrips();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        SignInScreen(
          api: TravelApi(baseUrl: 'https://travel-buddy-tau-peach.vercel.app'),
          onSignedIn: (_) {},
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: 24,
          child: FilledButton(
            onPressed: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _Sample()));
            },
            child: const Text('Sample trips'),
          ),
        ),
      ],
    );
  }
}

class _Sample extends StatelessWidget {
  const _Sample();

  @override
  Widget build(BuildContext context) {
    final lisbon = _lisbon();
    return TripListPreview(
      name: 'Ada Traveler',
      trips: [lisbon.trip, _bangkok()],
      onOpen: (trip) {
        final detail = trip.id == lisbon.trip.id ? lisbon : _empty(trip);
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => _OpenTrip(detail: detail)));
      },
    );
  }
}

class _OpenTrip extends StatefulWidget {
  const _OpenTrip({required this.detail});

  final TripDetail detail;

  @override
  State<_OpenTrip> createState() => _OpenTripState();
}

class _OpenTripState extends State<_OpenTrip> {
  String? _day;

  @override
  void initState() {
    super.initState();
    _day = widget.detail.stops.isEmpty ? null : widget.detail.stops.first.day;
  }

  @override
  Widget build(BuildContext context) {
    return TripView(
      detail: widget.detail,
      day: _day,
      onDay: (day) => setState(() => _day = day),
      onBack: () => Navigator.of(context).pop(),
      onPocket: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PocketScreen(detail: widget.detail, onOpenFile: (_, __) async {}),
          ),
        );
      },
    );
  }
}

TripSummary _bangkok() {
  return TripSummary(
    id: 'bangkok',
    title: 'Kolkata to Bangkok',
    destination: 'Bangkok',
    startDate: '2026-12-18',
    endDate: '2026-12-22',
    role: 'member',
    hasCover: false,
  );
}

TripDetail _empty(TripSummary trip) {
  return TripDetail(
    trip: trip,
    people: [Person(name: 'Ada Traveler', homeCity: '', role: 'member')],
    stops: const [],
    tickets: const [],
    documents: const [],
    currency: 'INR',
    expenses: const [],
  );
}

TripDetail _lisbon() {
  return TripDetail(
    trip: TripSummary(
      id: 'lisbon',
      title: 'Lisbon weekend',
      destination: 'Lisbon',
      startDate: '2026-11-06',
      endDate: '2026-11-09',
      role: 'owner',
      hasCover: false,
    ),
    people: [
      Person(name: 'Ada Traveler', homeCity: 'Kolkata', role: 'owner'),
      Person(name: 'Pallab Chakraborty', homeCity: 'Kolkata', role: 'owner'),
    ],
    stops: [
      Stop(day: '2026-11-07', startTime: null, title: 'Time Out Market', location: 'Lisbon', details: ''),
      Stop(day: '2026-11-07', startTime: '19:30', title: 'Dinner in Alfama', location: 'Alfama', details: 'Booked under Ada'),
    ],
    tickets: [TripFile(id: 't', name: 'Boarding pass.pdf', description: 'For the flight')],
    documents: [TripFile(id: 'd', name: 'Kolkata-Bangkok-PallabChandrabali.pdf', description: 'This is for flight')],
    currency: 'INR',
    expenses: [ExpenseItem(title: 'Coffee', amountCents: 45000, paidBy: 'Ada', category: '', spentOn: '2026-11-07')],
  );
}
