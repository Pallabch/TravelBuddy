import 'package:material_ui/material_ui.dart';
import 'package:travel_buddy/api.dart';
import 'package:travel_buddy/models.dart';
import 'package:travel_buddy/theme.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, required this.api, required this.onSignedIn});

  final TravelApi api;
  final ValueChanged<Traveller> onSignedIn;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  late final TextEditingController _server;
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  String? _error;
  bool _pending = false;
  bool _showServer = false;
  bool _create = false;

  @override
  void initState() {
    super.initState();
    _server = TextEditingController(text: widget.api.baseUrl);
  }

  @override
  void dispose() {
    _server.dispose();
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _pending = true;
      _error = null;
    });
    widget.api.baseUrl = _server.text.trim();
    try {
      if (_create) await widget.api.signUp(_name.text.trim(), _email.text.trim(), _password.text);
      await widget.api.signIn(_email.text.trim(), _password.text);
      final payload = await widget.api.getJson('/api/v1/trips');
      widget.onSignedIn(Traveller.fromJson(payload['user'] as Map<String, dynamic>));
    } on ApiException catch (error) {
      setState(() => _error = error.message);
    } catch (_) {
      setState(() => _error = 'Sign-in did not finish.');
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: ink,
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(24, top + 28, 24, 28),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TRAVEL BUDDY',
                  style: TextStyle(color: stamp, letterSpacing: 1.6, fontSize: 12, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 18),
                Text(
                  'Your trips,\nin your pocket.',
                  style: TextStyle(color: card, fontSize: 36, height: 1.05, fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 12),
                Text('Same account as the website.', style: TextStyle(color: Color(0xFFC9BEAE), fontSize: 16)),
              ],
            ),
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: paper,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                children: [
                  if (_create) ...[
                    TextField(controller: _name, textInputAction: TextInputAction.next, decoration: _field('Name')),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: _field('Email'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    decoration: _field('Password'),
                    onSubmitted: (_) => _pending ? null : _submit(),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => setState(() => _showServer = !_showServer),
                      child: Text(_showServer ? 'Hide server' : 'Different server'),
                    ),
                  ),
                  if (_showServer)
                    TextField(
                      controller: _server,
                      decoration: _field('Server').copyWith(helperText: 'Your computer on Wi-Fi, or the live site.'),
                    ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!, style: const TextStyle(color: stamp)),
                  ],
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _pending ? null : _submit,
                    child: Text(_pending ? 'Signing in' : _create ? 'Create account' : 'Sign in'),
                  ),
                  TextButton(
                    onPressed: _pending ? null : () => setState(() => _create = !_create),
                    child: Text(_create ? 'I already have an account' : 'Create an account'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _field(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: line)),
    );
  }
}
