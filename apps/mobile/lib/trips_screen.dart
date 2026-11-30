import 'package:material_ui/material_ui.dart';
import 'package:travel_buddy/api.dart';
import 'package:travel_buddy/models.dart';
import 'package:travel_buddy/theme.dart';
import 'package:travel_buddy/trip_screen.dart';

class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key, required this.api, required this.user, required this.onSignedOut});

  final TravelApi api;
  final Traveller user;
  final VoidCallback onSignedOut;

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  late Future<List<TripSummary>> _trips;

  @override
  void initState() {
    super.initState();
    _trips = _load();
  }

  Future<List<TripSummary>> _load() async {
    final payload = await widget.api.getJson('/api/v1/trips');
    return (payload['trips'] as List).map((item) => TripSummary.fromJson(item as Map<String, dynamic>)).toList();
  }

  Future<void> _createTrip() async {
    final title = TextEditingController();
    final destination = TextEditingController();
    final start = TextEditingController();
    final end = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New trip'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: title, decoration: const InputDecoration(labelText: 'Title')),
            TextField(controller: destination, decoration: const InputDecoration(labelText: 'Destination')),
            TextField(controller: start, decoration: const InputDecoration(labelText: 'Start (YYYY-MM-DD)')),
            TextField(controller: end, decoration: const InputDecoration(labelText: 'End (YYYY-MM-DD)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Create')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await widget.api.postJson('/api/v1/trips', {
        'title': title.text.trim(),
        'destination': destination.text.trim(),
        'startDate': start.text.trim(),
        'endDate': end.text.trim(),
      });
      setState(() => _trips = _load());
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _search() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => SearchScreen(api: widget.api)));
  }

  Future<void> _profile() async {
    try {
      final payload = await widget.api.getJson('/api/v1/profile');
      final profile = payload['profile'] as Map<String, dynamic>? ?? {};
      if (!mounted) return;
      final home = TextEditingController(text: profile['homeCity'] as String? ?? '');
      final bio = TextEditingController(text: profile['bio'] as String? ?? '');
      final languages = TextEditingController(text: profile['languages'] as String? ?? '');
      final style = TextEditingController(text: profile['travelStyle'] as String? ?? '');
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Profile'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: home, decoration: const InputDecoration(labelText: 'Home city')),
                TextField(controller: bio, decoration: const InputDecoration(labelText: 'Bio')),
                TextField(controller: languages, decoration: const InputDecoration(labelText: 'Languages')),
                TextField(controller: style, decoration: const InputDecoration(labelText: 'Style: relaxed, food, outdoors, cities, mixed')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
          ],
        ),
      );
      if (ok != true) return;
      await widget.api.patchJson('/api/v1/profile', {
        'homeCity': home.text.trim(),
        'bio': bio.text.trim(),
        'languages': languages.text.trim(),
        'travelStyle': style.text.trim(),
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _account() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: line, borderRadius: BorderRadius.circular(4)))),
              const SizedBox(height: 18),
              Text(widget.user.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: ink)),
              const SizedBox(height: 4),
              Text(widget.user.email, style: const TextStyle(color: muted)),
              const SizedBox(height: 20),
              OutlinedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  _profile();
                },
                child: const Text('Edit profile'),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () async {
                  Navigator.of(context).pop();
                  await widget.api.clearSession();
                  widget.onSignedOut();
                },
                child: const Text('Sign out'),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        color: stamp,
        onRefresh: () async {
          setState(() => _trips = _load());
          await _trips;
        },
        child: FutureBuilder<List<TripSummary>>(
          future: _trips,
          builder: (context, snapshot) {
            final trips = snapshot.data ?? [];
            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(child: _Mast(name: widget.user.name, onAccount: _account, onSearch: _search, onCreate: _createTrip)),
                if (snapshot.connectionState != ConnectionState.done)
                  const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator(color: stamp)))
                else if (snapshot.hasError)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(padding: const EdgeInsets.all(24), child: Text('${snapshot.error}')),
                  )
                else if (trips.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('No trips yet. Plan one on the website, and it will show up here.'),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                    sliver: SliverList.separated(
                      itemCount: trips.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        final trip = trips[index];
                        return _TripCard(
                          trip: trip,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => TripScreen(api: widget.api, tripId: trip.id)),
                            );
                          },
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Mast extends StatelessWidget {
  const _Mast({required this.name, required this.onAccount, required this.onSearch, required this.onCreate});

  final String name;
  final VoidCallback onAccount;
  final VoidCallback onSearch;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final first = name.split(' ').first;
    return Container(
      color: ink,
      padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 8, 12, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'TRAVEL BUDDY',
                style: TextStyle(color: Color(0xFFE7B2A8), letterSpacing: 1.5, fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              IconButton(
                onPressed: onSearch,
                icon: const Icon(Icons.search, color: card),
                tooltip: 'Search',
              ),
              IconButton(
                onPressed: onCreate,
                icon: const Icon(Icons.add, color: card),
                tooltip: 'New trip',
              ),
              IconButton(
                onPressed: onAccount,
                icon: const Icon(Icons.person_outline, color: card),
                tooltip: 'Account',
              ),
            ],
          ),
          const Text('Your trips', style: TextStyle(color: card, fontSize: 34, fontWeight: FontWeight.w600, height: 1.05)),
          const SizedBox(height: 6),
          Text(first, style: const TextStyle(color: Color(0xFFC9BEAE), fontSize: 16)),
        ],
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.trip, required this.onTap});

  final TripSummary trip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nights = nightsBetween(trip.startDate, trip.endDate);
    final stay = nights == 1 ? '1 night' : '$nights nights';
    return Material(
      color: card,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: const BoxDecoration(border: Border(left: BorderSide(color: stamp, width: 8))),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      trip.destination,
                      style: const TextStyle(fontSize: 28, height: 1.05, fontWeight: FontWeight.w600, color: ink),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    trip.role == 'owner' ? 'Organizer' : 'Traveler',
                    style: const TextStyle(color: stamp, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(trip.title, style: const TextStyle(color: muted, fontSize: 15)),
              const SizedBox(height: 14),
              const _DashedLine(),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: Text(formatSpan(trip.startDate, trip.endDate), style: const TextStyle(color: ink))),
                  Text(stay, style: const TextStyle(color: muted, fontSize: 13)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TripListPreview extends StatelessWidget {
  const TripListPreview({super.key, required this.name, required this.trips, required this.onOpen});

  final String name;
  final List<TripSummary> trips;
  final ValueChanged<TripSummary> onOpen;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _Mast(name: name, onAccount: () {}, onSearch: () {}, onCreate: () {})),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            sliver: SliverList.separated(
              itemCount: trips.length,
              separatorBuilder: (_, __) => const SizedBox(height: 14),
              itemBuilder: (context, index) {
                final trip = trips[index];
                return _TripCard(trip: trip, onTap: () => onOpen(trip));
              },
            ),
          ),
        ],
      ),
    );
  }
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.api});

  final TravelApi api;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _query = TextEditingController();
  List<Map<String, dynamic>> _people = [];
  List<Map<String, dynamic>> _trips = [];
  String? _error;

  Future<void> _run() async {
    try {
      final payload = await widget.api.getJson('/api/v1/search?q=${Uri.encodeQueryComponent(_query.text.trim())}');
      setState(() {
        _people = (payload['people'] as List? ?? []).cast<Map<String, dynamic>>();
        _trips = (payload['trips'] as List? ?? []).cast<Map<String, dynamic>>();
        _error = null;
      });
    } on ApiException catch (error) {
      setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: paper,
      appBar: AppBar(backgroundColor: paper, foregroundColor: ink, title: const Text('Search')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _query,
            decoration: const InputDecoration(labelText: 'People or trips'),
            onSubmitted: (_) => _run(),
          ),
          if (_error != null) Text(_error!, style: const TextStyle(color: stamp)),
          const SizedBox(height: 16),
          for (final trip in _trips)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(trip['title'] as String? ?? ''),
              subtitle: Text(trip['destination'] as String? ?? ''),
              onTap: () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => TripScreen(api: widget.api, tripId: trip['id'] as String)));
              },
            ),
          for (final person in _people)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(person['name'] as String? ?? ''),
              subtitle: Text(person['homeCity'] as String? ?? ''),
            ),
        ],
      ),
    );
  }
}

class _DashedLine extends StatelessWidget {
  const _DashedLine();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const dash = 5.0;
        const gap = 4.0;
        final count = (constraints.maxWidth / (dash + gap)).floor();
        return Row(
          children: [
            for (var i = 0; i < count; i++)
              Container(
                width: dash,
                height: 1.5,
                margin: const EdgeInsets.only(right: gap),
                color: line,
              ),
          ],
        );
      },
    );
  }
}
