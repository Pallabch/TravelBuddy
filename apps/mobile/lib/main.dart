import 'package:material_ui/material_ui.dart';
import 'package:travel_buddy/api.dart';
import 'package:travel_buddy/models.dart';
import 'package:travel_buddy/sign_in_screen.dart';
import 'package:travel_buddy/theme.dart';
import 'package:travel_buddy/trips_screen.dart';

void main() {
  runApp(const TravelBuddyApp());
}

class TravelBuddyApp extends StatelessWidget {
  const TravelBuddyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Travel Buddy',
      debugShowCheckedModeBanner: false,
      theme: travelTheme(),
      home: const Gate(),
    );
  }
}

class Gate extends StatefulWidget {
  const Gate({super.key});

  @override
  State<Gate> createState() => _GateState();
}

class _GateState extends State<Gate> {
  TravelApi? _api;
  Traveller? _user;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final api = await TravelApi.load();
    if (api.cookie.isEmpty) {
      setState(() {
        _api = api;
        _ready = true;
      });
      return;
    }
    try {
      final payload = await api.getJson('/api/v1/trips');
      setState(() {
        _api = api;
        _user = Traveller.fromJson(payload['user'] as Map<String, dynamic>);
        _ready = true;
      });
    } catch (_) {
      await api.clearSession();
      setState(() {
        _api = api;
        _ready = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready || _api == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: stamp)));
    }
    if (_user == null) {
      return SignInScreen(
        api: _api!,
        onSignedIn: (user) => setState(() => _user = user),
      );
    }
    return TripsScreen(
      api: _api!,
      user: _user!,
      onSignedOut: () => setState(() => _user = null),
    );
  }
}
